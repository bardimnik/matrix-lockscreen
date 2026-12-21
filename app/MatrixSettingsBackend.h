#pragma once

#include <QObject>
#include <QSettings>
#include <QString>

// Бэкенд приложения настроек «матричного дождя».
//
// Свойства amount/density/speed/hue/random/smooth, fontFamily, fontSize,
// cyrillic и theme — область редактирования:
// QML связывает с ними слайдеры и предпросмотр напрямую. В QSettings они
// пишутся только при «Сохранить» или при включении заставки. Если оверрайд
// установлен, значения дополнительно материализуются в MatrixConfig.qml
// каталога локскрина (тот же формат, что и исходный синглтон).
class MatrixSettingsBackend : public QObject
{
    Q_OBJECT
    Q_PROPERTY(int amount READ amount WRITE setAmount NOTIFY amountChanged)
    Q_PROPERTY(int density READ density WRITE setDensity NOTIFY densityChanged)
    Q_PROPERTY(int speed READ speed WRITE setSpeed NOTIFY speedChanged)
    Q_PROPERTY(int hue READ hue WRITE setHue NOTIFY hueChanged)
    Q_PROPERTY(bool random READ random WRITE setRandom NOTIFY randomChanged)
    Q_PROPERTY(bool smooth READ smooth WRITE setSmooth NOTIFY smoothChanged)
    Q_PROPERTY(QString fontFamily READ fontFamily WRITE setFontFamily NOTIFY fontFamilyChanged)
    Q_PROPERTY(int fontSize READ fontSize WRITE setFontSize NOTIFY fontSizeChanged)
    Q_PROPERTY(bool cyrillic READ cyrillic WRITE setCyrillic NOTIFY cyrillicChanged)
    // Тема окна настроек: "system" (по умолчанию), "light" или "dark".
    // Только хром приложения; в MatrixConfig.qml не попадает.
    Q_PROPERTY(QString theme READ theme WRITE setTheme NOTIFY themeChanged)
    // Итоговая тёмность: для "system" — система, иначе выбор пользователя.
    Q_PROPERTY(bool effectiveDark READ effectiveDark NOTIFY effectiveDarkChanged)
    // Максимум настройки «Глифы»: длина активной палитры глифов
    // (латиница короче кириллицы). Держать в синхроне с палитрами
    // в MatrixRain.qml.
    Q_PROPERTY(int maxGlyphAmount READ maxGlyphAmount NOTIFY maxGlyphAmountChanged)
    Q_PROPERTY(bool isInstalled READ isInstalled NOTIFY installedChanged)
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)

public:
    // readOnly — для полноэкранной заставки: только чтение QSettings,
    // без миграции из старого конфига и без импорта из оверрайда.
    explicit MatrixSettingsBackend(QObject *parent = nullptr, bool readOnly = false);

    int amount() const { return m_amount; }
    int density() const { return m_density; }
    int speed() const { return m_speed; }
    int hue() const { return m_hue; }
    bool random() const { return m_random; }
    bool smooth() const { return m_smooth; }
    QString fontFamily() const { return m_fontFamily; }
    int fontSize() const { return m_fontSize; }
    bool cyrillic() const { return m_cyrillic; }
    QString theme() const { return m_theme; }
    bool effectiveDark() const { return m_effectiveDark; }
    int maxGlyphAmount() const;
    bool isInstalled() const { return m_isInstalled; }
    bool busy() const { return m_busy; }

    void setAmount(int value);
    void setDensity(int value);
    void setSpeed(int value);
    void setHue(int value);
    void setRandom(bool value);
    void setSmooth(bool value);
    void setFontFamily(const QString &value);
    void setFontSize(int value);
    void setCyrillic(bool value);
    void setTheme(const QString &value);

    // Моноширинные семейства шрифтов системы (QFontDatabase, fixed pitch),
    // плюс общее «monospace» первым. Для выпадающего списка в Main.qml.
    Q_INVOKABLE QStringList monospaceFontFamilies() const;

    Q_INVOKABLE void saveSettings();
    Q_INVOKABLE void resetToDefaults();
    Q_INVOKABLE void setEnabled(bool enabled);

Q_SIGNALS:
    void amountChanged();
    void densityChanged();
    void speedChanged();
    void hueChanged();
    void randomChanged();
    void smoothChanged();
    void fontFamilyChanged();
    void fontSizeChanged();
    void cyrillicChanged();
    void themeChanged();
    void effectiveDarkChanged();
    void maxGlyphAmountChanged();
    void installedChanged();
    void busyChanged();
    void statusMessage(const QString &message);

private:
    QString overrideLockScreenDir() const;
    QString stagedScriptsDir() const;
    void refreshInstalled();
    void persistToQSettings();
    bool writeGeneratedConfig();
    void importFromOverrideConfig();
    bool migrateLegacySettings();
    void runScript(const QString &name, bool enable);
    void applyTheme();

    QSettings m_settings;
    int m_amount = 26;
    int m_density = 30;
    int m_speed = 6;
    int m_hue = 85;
    bool m_random = false;
    bool m_smooth = true;
    QString m_fontFamily = QStringLiteral("monospace");
    int m_fontSize = 12;
    bool m_cyrillic = false;
    QString m_theme = QStringLiteral("system");
    bool m_effectiveDark = true;
    bool m_isInstalled = false;
    bool m_busy = false;
};
