#include "MatrixSettingsBackend.h"

#include <QDir>
#include <QFile>
#include <QFontDatabase>
#include <QGuiApplication>
#include <QProcess>
#include <QRegularExpression>
#include <QStandardPaths>
#include <QStyleHints>
#include <QTextStream>

namespace {
constexpr int kAmountMin = 1;
constexpr int kDensityMin = 5;
constexpr int kDensityMax = 50;
constexpr int kSpeedMin = 1;
constexpr int kSpeedMax = 10;
constexpr int kHueMin = 1;
constexpr int kHueMax = 255;
constexpr int kFontSizeMin = 8;
constexpr int kFontSizeMax = 32;

// Длины палитр глифов. Держать в синхроне со строками latinGlyphs/
// cyrillicGlyphs в MatrixRain.qml: латиница 26+26+10=62, кириллица
// 33+33+10=76, плюс общий набор спецсимволов kSymbolGlyphCount.
constexpr int kLatinGlyphCount = 62;
constexpr int kCyrillicGlyphCount = 76;
constexpr int kSymbolGlyphCount = 28;
} // namespace

int MatrixSettingsBackend::maxGlyphAmount() const
{
    return (m_cyrillic ? kCyrillicGlyphCount : kLatinGlyphCount) + kSymbolGlyphCount;
}

MatrixSettingsBackend::MatrixSettingsBackend(QObject *parent, bool readOnly)
    : QObject(parent)
    , m_settings(QStringLiteral("matrix-lockscreen"),
                 QStringLiteral("matrix-settings"))
{
    // Сначала дефолты, затем сохранённые значения, затем (если сохранённых
    // нет и это не режим только для чтения) миграция из старого конфига
    // после переименования проекта, затем (если и того нет) импорт из
    // установленного оверрайда. Заставка (readOnly) — только QSettings.
    if (!readOnly && !m_settings.contains(QStringLiteral("General/amount")))
        migrateLegacySettings();
    m_settings.beginGroup(QStringLiteral("General"));
    if (m_settings.contains(QStringLiteral("amount"))) {
        m_amount = m_settings.value(QStringLiteral("amount"), m_amount).toInt();
        m_density = m_settings.value(QStringLiteral("density"), m_density).toInt();
        m_speed = m_settings.value(QStringLiteral("speed"), m_speed).toInt();
        m_hue = m_settings.value(QStringLiteral("hue"), m_hue).toInt();
        m_random = m_settings.value(QStringLiteral("random"), m_random).toBool();
        m_smooth = m_settings.value(QStringLiteral("smooth"), m_smooth).toBool();
    }
    // Шрифт, размер и кириллица читаются независимо от amount:
    // в старых конфигах их просто нет, остаются значения по умолчанию.
    const QString savedFont = m_settings.value(QStringLiteral("fontFamily"), m_fontFamily).toString().trimmed();
    m_fontFamily = savedFont.isEmpty() ? QStringLiteral("monospace") : savedFont;
    m_fontSize = qBound(kFontSizeMin, kFontSizeMax, m_settings.value(QStringLiteral("fontSize"), m_fontSize).toInt());
    m_cyrillic = m_settings.value(QStringLiteral("cyrillic"), m_cyrillic).toBool();
    // Тема читается внутри группы, как остальные ключи: старый конфиг
    // без ключа получает "system". Только для окна настроек: заставка
    // (readOnly) темами не управляется.
    if (!readOnly) {
        setTheme(m_settings.value(QStringLiteral("theme"), m_theme).toString());
        // «Как в системе»: следить за системной схемой (KDE при автопереключении
        // переписывает kdeglobals; Qt поднимает colorSchemeChanged).
        connect(QGuiApplication::styleHints(), &QStyleHints::colorSchemeChanged,
                this, [this](Qt::ColorScheme) { applyTheme(); });
    }
    m_settings.endGroup();
    // Старый конфиг мог сохранить amount для более длинной палитры
    // (например, при включённой кириллице) — зажимаем под активную.
    m_amount = qBound(kAmountMin, maxGlyphAmount(), m_amount);
    if (!readOnly)
        applyTheme();

    refreshInstalled();
    if (!readOnly && !m_settings.contains(QStringLiteral("General/amount")) && m_isInstalled) {
        importFromOverrideConfig();
    }
}

QString MatrixSettingsBackend::overrideLockScreenDir() const
{
    return QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation)
        + QStringLiteral("/plasma/shells/org.kde.plasma.desktop/contents/lockscreen");
}

QString MatrixSettingsBackend::stagedScriptsDir() const
{
    return QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation)
        + QStringLiteral("/matrix-lockscreen/scripts");
}

void MatrixSettingsBackend::setTheme(const QString &value)
{
    QString t = value.trimmed().toLower();
    if (t != QLatin1String("light") && t != QLatin1String("dark"))
        t = QStringLiteral("system");
    if (t != m_theme) {
        m_theme = t;
        applyTheme();
        Q_EMIT themeChanged();
    }
}

// Переключает схему приложения (только окно настроек, не заставка).
// Тёмность считает C++ (effectiveDark), а перекраску контролов делает
// стиль Material по свойству theme (см. Main.qml): Fusion на этой
// платформе не следует за палитрой приложения.
void MatrixSettingsBackend::applyTheme()
{
    QStyleHints *hints = QGuiApplication::styleHints();
    if (m_theme == QLatin1String("light"))
        hints->setColorScheme(Qt::ColorScheme::Light);
    else if (m_theme == QLatin1String("dark"))
        hints->setColorScheme(Qt::ColorScheme::Dark);
    else
        hints->unsetColorScheme();

    bool dark;
    if (m_theme == QLatin1String("light"))
        dark = false;
    else if (m_theme == QLatin1String("dark"))
        dark = true;
    else
        dark = (hints->colorScheme() == Qt::ColorScheme::Dark);

    if (dark != m_effectiveDark) {
        m_effectiveDark = dark;
        Q_EMIT effectiveDarkChanged();
    }
}

void MatrixSettingsBackend::refreshInstalled()
{
    const bool installed = QDir(overrideLockScreenDir()).exists();
    if (installed != m_isInstalled) {
        m_isInstalled = installed;
        Q_EMIT installedChanged();
    }
}

void MatrixSettingsBackend::setAmount(int value)
{
    value = qBound(kAmountMin, maxGlyphAmount(), value);
    if (value != m_amount) {
        m_amount = value;
        Q_EMIT amountChanged();
    }
}

void MatrixSettingsBackend::setDensity(int value)
{
    value = qBound(kDensityMin, kDensityMax, value);
    if (value != m_density) {
        m_density = value;
        Q_EMIT densityChanged();
    }
}

void MatrixSettingsBackend::setSpeed(int value)
{
    value = qBound(kSpeedMin, kSpeedMax, value);
    if (value != m_speed) {
        m_speed = value;
        Q_EMIT speedChanged();
    }
}

void MatrixSettingsBackend::setHue(int value)
{
    value = qBound(kHueMin, kHueMax, value);
    if (value != m_hue) {
        m_hue = value;
        Q_EMIT hueChanged();
    }
}

void MatrixSettingsBackend::setRandom(bool value)
{
    if (value != m_random) {
        m_random = value;
        Q_EMIT randomChanged();
    }
}

void MatrixSettingsBackend::setSmooth(bool value)
{
    if (value != m_smooth) {
        m_smooth = value;
        Q_EMIT smoothChanged();
    }
}

void MatrixSettingsBackend::setFontFamily(const QString &value)
{
    const QString family = value.trimmed();
    const QString normalized = family.isEmpty() ? QStringLiteral("monospace") : family;
    if (normalized != m_fontFamily) {
        m_fontFamily = normalized;
        Q_EMIT fontFamilyChanged();
    }
}

void MatrixSettingsBackend::setFontSize(int value)
{
    value = qBound(kFontSizeMin, kFontSizeMax, value);
    if (value != m_fontSize) {
        m_fontSize = value;
        Q_EMIT fontSizeChanged();
    }
}

void MatrixSettingsBackend::setCyrillic(bool value)
{
    if (value != m_cyrillic) {
        m_cyrillic = value;
        Q_EMIT cyrillicChanged();
        Q_EMIT maxGlyphAmountChanged();
        // При выключенной кириллице палитра короче: amount должен
        // остаться в диапазоне активной палитры.
        const int clamped = qBound(kAmountMin, maxGlyphAmount(), m_amount);
        if (clamped != m_amount) {
            m_amount = clamped;
            Q_EMIT amountChanged();
        }
    }
}

QStringList MatrixSettingsBackend::monospaceFontFamilies() const
{
    QFontDatabase db;
    QStringList families;
    for (const QString &family : db.families()) {
        if (db.isFixedPitch(family))
            families.append(family);
    }
    if (!families.contains(QStringLiteral("monospace")))
        families.prepend(QStringLiteral("monospace"));
    // Текущий шрифт (например, импортированный из оверрайда) — в список,
    // даже если он не моноширинный по базе: иначе комбобокс не найдёт его.
    if (!m_fontFamily.isEmpty() && !families.contains(m_fontFamily))
        families.append(m_fontFamily);
    return families;
}

void MatrixSettingsBackend::persistToQSettings()
{
    m_settings.beginGroup(QStringLiteral("General"));
    m_settings.setValue(QStringLiteral("amount"), m_amount);
    m_settings.setValue(QStringLiteral("density"), m_density);
    m_settings.setValue(QStringLiteral("speed"), m_speed);
    m_settings.setValue(QStringLiteral("hue"), m_hue);
    m_settings.setValue(QStringLiteral("random"), m_random);
    m_settings.setValue(QStringLiteral("smooth"), m_smooth);
    m_settings.setValue(QStringLiteral("fontFamily"), m_fontFamily);
    m_settings.setValue(QStringLiteral("fontSize"), m_fontSize);
    m_settings.setValue(QStringLiteral("cyrillic"), m_cyrillic);
    m_settings.setValue(QStringLiteral("theme"), m_theme);
    m_settings.endGroup();
    m_settings.sync();
}

bool MatrixSettingsBackend::writeGeneratedConfig()
{
    const QString path = overrideLockScreenDir() + QStringLiteral("/MatrixConfig.qml");
    QFile file(path);
    if (!file.open(QIODevice::WriteOnly | QIODevice::Text | QIODevice::Truncate)) {
        Q_EMIT statusMessage(QStringLiteral("Не удалось записать %1: %2").arg(path, file.errorString()));
        return false;
    }
    QTextStream out(&file);
    out << QStringLiteral("pragma Singleton\nimport QtQuick\n\n/*\n")
        << QStringLiteral("    MatrixConfig — сгенерировано приложением matrix-settings.\n")
        << QStringLiteral("    Значения вступят в силу при следующей блокировке экрана.\n*/\n")
        << QStringLiteral("QtObject {\n")
        << QStringLiteral("    property int amount: %1       // число глифов в палитре (максимум %2)\n").arg(m_amount).arg(maxGlyphAmount())
        << QStringLiteral("    property int density: %1      // плотность дождя (5-50)\n").arg(m_density)
        << QStringLiteral("    property int speed: %1        // скорость падения (1-10)\n").arg(m_speed)
        << QStringLiteral("    property int hue: %1          // тон «дождя» (1-255)\n").arg(m_hue)
        << QStringLiteral("    property bool random: %1   // случайные цвета\n").arg(m_random ? "true" : "false")
        << QStringLiteral("    property bool smooth: %1    // плавная смена тона\n").arg(m_smooth ? "true" : "false")
        << QStringLiteral("    property string fontFamily: %1 // моноширинное семейство шрифта\n")
               .arg(QStringLiteral("\"") + m_fontFamily.replace('\\', QStringLiteral("\\\\")).replace('"', QStringLiteral("\\\"")) + QStringLiteral("\""))
        << QStringLiteral("    property int fontSize: %1       // размер глифа в px (8-32)\n").arg(m_fontSize)
        << QStringLiteral("    property bool cyrillic: %1  // кириллическая палитра глифов\n").arg(m_cyrillic ? "true" : "false")
        << QStringLiteral("    property bool escOnly: false  // закрывать только по Esc (паритет с апстримом)\n")
        << QStringLiteral("}\n");
    out.flush();
    file.close();
    return true;
}

void MatrixSettingsBackend::importFromOverrideConfig()
{
    QFile file(overrideLockScreenDir() + QStringLiteral("/MatrixConfig.qml"));
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) {
        return;
    }
    const QString text = QString::fromUtf8(file.readAll());
    const QRegularExpression intRe(QStringLiteral(R"(property\s+int\s+(\w+):\s*(\d+))"));
    const QRegularExpression boolRe(QStringLiteral(R"(property\s+bool\s+(\w+):\s*(true|false))"));
    QRegularExpressionMatchIterator it = intRe.globalMatch(text);
    while (it.hasNext()) {
        const QRegularExpressionMatch m = it.next();
        const QString key = m.captured(1);
        const int value = m.captured(2).toInt();
        if (key == QLatin1String("amount")) setAmount(value);
        else if (key == QLatin1String("density")) setDensity(value);
        else if (key == QLatin1String("speed")) setSpeed(value);
        else if (key == QLatin1String("hue")) setHue(value);
        else if (key == QLatin1String("fontSize")) setFontSize(value);
    }
    it = boolRe.globalMatch(text);
    while (it.hasNext()) {
        const QRegularExpressionMatch m = it.next();
        const bool value = m.captured(2) == QLatin1String("true");
        if (m.captured(1) == QLatin1String("random")) setRandom(value);
        else if (m.captured(1) == QLatin1String("smooth")) setSmooth(value);
        else if (m.captured(1) == QLatin1String("cyrillic")) setCyrillic(value);
    }
    // Строковые свойства: fontFamily. Экранированные \" и \\ возвращаем.
    const QRegularExpression stringRe(QStringLiteral(R"RE(property\s+string\s+(\w+):\s*"((?:\\.|[^"\\])*)")RE"));
    it = stringRe.globalMatch(text);
    while (it.hasNext()) {
        const QRegularExpressionMatch m = it.next();
        QString value = m.captured(2);
        value.replace(QStringLiteral("\\\""), QStringLiteral("\""));
        value.replace(QStringLiteral("\\\\"), QStringLiteral("\\"));
        if (m.captured(1) == QLatin1String("fontFamily")) setFontFamily(value);
    }
}

bool MatrixSettingsBackend::migrateLegacySettings()
{
    // Старый конфиг (до переименования проекта): organization
    // matrix-plasma-lockscreen, app matrix-plasma-settings. Значения
    // копируются только в новый QSettings — оверрайд не трогаем.
    QSettings legacy(QStringLiteral("matrix-plasma-lockscreen"),
                     QStringLiteral("matrix-plasma-settings"));
    legacy.beginGroup(QStringLiteral("General"));
    if (!legacy.contains(QStringLiteral("amount"))) {
        legacy.endGroup();
        return false;
    }
    setAmount(legacy.value(QStringLiteral("amount"), 26).toInt());
    setDensity(legacy.value(QStringLiteral("density"), 30).toInt());
    setSpeed(legacy.value(QStringLiteral("speed"), 6).toInt());
    setHue(legacy.value(QStringLiteral("hue"), 85).toInt());
    setRandom(legacy.value(QStringLiteral("random"), false).toBool());
    setSmooth(legacy.value(QStringLiteral("smooth"), true).toBool());
    legacy.endGroup();
    persistToQSettings();
    return true;
}

void MatrixSettingsBackend::saveSettings()
{
    persistToQSettings();
    if (m_isInstalled) {
        if (!writeGeneratedConfig()) {
            return;
        }
        Q_EMIT statusMessage(QStringLiteral("Сохранено. Значения вступят в силу при следующей блокировке экрана."));
    } else {
        Q_EMIT statusMessage(QStringLiteral("Сохранено в файле приложения. Включите заставку, чтобы применить к локскрину."));
    }
}

void MatrixSettingsBackend::resetToDefaults()
{
    setAmount(26);
    setDensity(30);
    setSpeed(6);
    setHue(85);
    setRandom(false);
    setSmooth(true);
    setFontFamily(QStringLiteral("monospace"));
    setFontSize(12);
    setCyrillic(false);
    setTheme(QStringLiteral("system"));
    Q_EMIT statusMessage(QStringLiteral("Значения по умолчанию (ещё не сохранены)."));
}

void MatrixSettingsBackend::runScript(const QString &name, bool enable)
{
    const QString path = stagedScriptsDir() + QStringLiteral("/") + name;
    if (!QFile::exists(path)) {
        Q_EMIT statusMessage(QStringLiteral("Скрипт не найден: %1. Установите приложение через scripts/install-app.sh.").arg(path));
        return;
    }
    m_busy = true;
    Q_EMIT busyChanged();

    auto *process = new QProcess(this);
    process->setProcessChannelMode(QProcess::MergedChannels);
    // finished и errorOccurred могут сработать оба: второй обработчик не
    // должен тронуть уже запланированный на удаление процесс.
    bool *done = new bool(false);
    connect(process, &QProcess::finished, this, [this, process, enable, done](int exitCode) {
        if (*done) {
            delete done;
            return;
        }
        *done = true;
        const QString output = QString::fromUtf8(process->readAllStandardOutput()).trimmed();
        process->deleteLater();
        delete done;
        m_busy = false;
        Q_EMIT busyChanged();
        refreshInstalled();
        if (exitCode == 0) {
            if (enable) {
                // Применяем текущие значения области редактирования.
                persistToQSettings();
                if (!writeGeneratedConfig()) {
                    return;
                }
                Q_EMIT statusMessage(QStringLiteral("Заставка включена. Значения перенесены в оверрайд."));
            } else {
                Q_EMIT statusMessage(QStringLiteral("Заставка выключена. Настройки сохранены в файле приложения."));
            }
            if (!output.isEmpty()) {
                Q_EMIT statusMessage(output);
            }
        } else {
            Q_EMIT statusMessage(QStringLiteral("Скрипт завершился с ошибкой (%1). %2").arg(exitCode).arg(output));
        }
    });
    connect(process, &QProcess::errorOccurred, this, [this, process, done](QProcess::ProcessError error) {
        if (*done) {
            delete done;
            return;
        }
        *done = true;
        process->deleteLater();
        delete done;
        m_busy = false;
        Q_EMIT busyChanged();
        Q_EMIT statusMessage(QStringLiteral("Не удалось запустить скрипт (%1).").arg(static_cast<int>(error)));
    });
    process->start(QStringLiteral("/bin/bash"), {path});
}

void MatrixSettingsBackend::setEnabled(bool enabled)
{
    if (enabled == m_isInstalled) {
        return;
    }
    runScript(enabled ? QStringLiteral("install.sh") : QStringLiteral("uninstall.sh"), enabled);
}
