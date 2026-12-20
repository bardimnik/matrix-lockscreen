# Дизайн: отдельное приложение Matrix Settings (C++/QtQuick)

Дата: 2026-12-20. Статус: на утверждении.

## Назначение и зачем

Сейчас настройки — QML-окно `settings/MatrixSettings.qml`, запускаемое
обёрткой из терминала: нет записи в меню приложений, предпросмотра нет,
конфиг пишется через XHR `file://` с переменными окружения. Цель: настоящее
отдельное приложение `matrix-plasma-settings` на C++/QtQuick, которое:

- меняет те же шесть настроек (amount, density, speed, hue, random, smooth);
- показывает живой предпросмотр дождя (меняется от слайдеров сразу);
- устанавливает/снимает оверрайд и управляет включением заставки;
- при установке переносит текущие настройки в оверрайд, при выключении
  настройки сохраняются в файле приложения.

## Цели

- Приложение запускается из меню приложений (`.desktop`), без терминала
  и без XHR-костыля.
- Предпросмотр: `MatrixRain` в окне приложения, свойства связаны со
  слайдерами/чекбоксами напрямую.
- Сохранение: кнопкой «Сохранить» (решение автора дизайна — как в старом
  окне; закрытие без сохранения отбрасывает изменения).
- Включение/отключение заставки = наличие оверрайда: включить —
  `scripts/install.sh`, выключить — `scripts/uninstall.sh`.
- Настройки приложения хранятся в `QSettings`
  (`~/.config/matrix-plasma-lockscreen/matrix-plasma-settings.conf`).
  Свойства бэкенда — это область редактирования: слайдеры и предпросмотр
  связаны с ними напрямую, поэтому предпросмотр показывает именно
  несохранённые значения. Любое действие, применяющее значения к
  локскрину («Сохранить» и «Включить заставку»), сначала пишет их в
  `QSettings`. «Сбросить» меняет только область редактирования, пока
  не нажата «Сохранить».
  При сохранении, если оверрайд установлен, приложение перегенерирует
  `MatrixConfig.qml` в каталоге оверрайда (`QFile`, не XHR) — значения
  вступят в силу при следующей блокировке. При установке сначала
  запускается `install.sh`, затем туда же пишется сгенерированный
  `MatrixConfig.qml` из текущих значений области редактирования.
- Первый запуск: если в `QSettings` ещё нет сохранённых значений, а
  оверрайд установлен, начальные значения импортируются из его
  `MatrixConfig.qml` (парсинг `property int/bool`, как в старом окне).
  После первого «Сохранить»/«Включить» `QSettings` становится
  единственным источником истины.
- Сборка: CMake + Qt 6 (Quick, QuickControls2, Qml), `qt_add_qml_module`.
  Установка приложения: `scripts/install-app.sh` (cmake configure/build/
  install с префиксом `~/.local`); бинарь — `~/.local/bin/matrix-plasma-settings`,
  QML-модуль — в `~/.local/lib/qt6/qml/`, `.desktop` — в
  `~/.local/share/applications/`, скрипты оверрайда — в
  `~/.local/share/matrix-plasma-lockscreen/scripts/`.

## Не-цели

- Заставка загрузки (splash), KCM-страница, пакет `Plasma/Shell` — не делаем.
- Настройка `escOnly` — не применяется на локскрине, из приложения убрана.
- AUR-пакет, авто-переприменение — отложено.
- Предпросмотр не должен трогать конфиг: до «Сохранить» ничего не пишется.

## Ограничения

- Идентификатор, пути, команды — только латиница; русский текст — кириллицей,
  без иероглифов (AGENTS.md).
- Диапазоны/дефолты (апстрим `src/main.h`): amount 1-26 (26), density 5-50
  (30), speed 1-10 (6), hue 1-255 (85), random false, smooth true.
- `MatrixRain.qml` один на оба мира: в гритере свойства берутся из
  синглтона `MatrixConfig`, в приложении — явными привязками к элементам
  управления (явное присваивание перекрывает дефолтную привязку к синглтону).
- `install.sh` копирует `MatrixConfig.qml` из исходников репозитория, поэтому
  перенос настроек приложения делается отдельным перезаписыванием файла
  после завершения `install.sh`, а не правкой скрипта.
- Скрипты оверрайда ищутся от `QStandardPaths::GenericDataLocation` /
  `matrix-plasma-lockscreen/scripts/`; если не найдены — статус об ошибке,
  без падения приложения.

## Подходы

1. **C++/QtQuick (выбран).** Настоящее приложение, `QFile`/`QSettings`/
   `QProcess`, `.desktop`. Работа: CMake, бэкенд, QML-окно.
2. Чистый QML (`qml6` + `.desktop`). Меньше работы, но XHR-костыль и
   переменные окружения остаются. Отклонено пользователем.
3. Python/PyQt. Отклонён: дождь и настройки уже на QML.

## Как (компоненты)

- `app/CMakeLists.txt` — исполняемый `matrix-plasma-settings`, QML-модуль
  с `app/qml/Main.qml`, `contents/lockscreen/MatrixRain.qml`,
  `contents/lockscreen/MatrixConfig.qml` (синглтон по `pragma Singleton`).
- `app/main.cpp` — `QQmlApplicationEngine`, регистрирует бэкенд как
  контекстное свойство `settingsBackend`, загружает модуль.
- `app/MatrixSettingsBackend.{h,cpp}` — `QObject`:
  - свойства `amount/density/speed/hue/random/smooth` — область
    редактирования (загружаются из `QSettings` при старте; если в
    `QSettings` пусто, а оверрайд установлен — импортируются из его
    `MatrixConfig.qml`), `isInstalled` (существует каталог оверрайда),
    сигнал `installedChanged`;
  - `saveSettings()` — пишет `QSettings`; если оверрайд установлен —
    генерирует `MatrixConfig.qml` (тот же формат, что старый `MatrixConfig.qml`)
    в `~/.local/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen/`;
  - `resetToDefaults()` — значения по умолчанию (без записи, пока не нажмут
    «Сохранить»);
  - `setEnabled(bool)` — `QProcess` запускает `install.sh` / `uninstall.sh`
    (из стажировки `~/.local/share/matrix-plasma-lockscreen/scripts/`),
    по завершении обновляет `isInstalled` и показывает статус (stdout/stderr
    скрипта — в статус-строку); при включении после успеха — значения
    области редактирования пишутся в `QSettings`, а затем
    сгенерированный `MatrixConfig.qml` — в оверрайд (перенос настроек).
  - `statusMessage` — сигнал для QML (сообщения об успехе/ошибке).
- `app/qml/Main.qml` — окно Qt Quick Controls 2: предпросмотр `MatrixRain`
  (привязки `amount: amountSlider.value` и т.д., `anchors.fill` в области
  предпросмотра), шесть элементов управления, чекбокс «Включить заставку»
  (связан с `settingsBackend.isInstalled`, `onToggled` → `setEnabled`),
  кнопки «Сохранить» и «Сбросить к значениям по умолчанию».
- `app/matrix-plasma-settings.desktop` — `Type=Application`, `Categories=Settings;`,
  `Icon=preferences-desktop-screensaver`, `Exec=matrix-plasma-settings`.
- `scripts/install-app.sh` — `cmake -S app -B build/app
  -DCMAKE_INSTALL_PREFIX=$HOME/.local -DCMAKE_BUILD_TYPE=Release`,
  `cmake --build`, `cmake --install`, копирование `scripts/` и
  `contents/` в `~/.local/share/matrix-plasma-lockscreen/`.
  Стажировка `contents/` обязательна: `install.sh` берёт исходники из
  родителя своего каталога (`scripts/../contents/lockscreen/`) — без
  неё включение из установленного приложения падало бы после удаления
  оверрайда.
- `scripts/install.sh` больше не копирует обёртку
  `scripts/matrix-plasma-settings` и не устанавливает её в `~/.local/bin`;
  `scripts/uninstall.sh` больше не удаляет `~/.local/bin/matrix-plasma-settings`
  (это теперь бинарь приложения). Оба скрипта управляют только оверрайдом.
- Старый `settings/MatrixSettings.qml` и `scripts/matrix-plasma-settings`
  удаляются; `scripts/install.sh` перестаёт их копировать/устанавливать
  (оверрайд остаётся тем же: `MatrixRain` + `MatrixConfig` + патч `LockScreenUi.qml`).

## Проверка

1. `scripts/install-app.sh` — бинарь, QML-модуль, `.desktop` и скрипты на месте;
   приложение открывается из меню.
2. Двигать слайдеры — предпросмотр меняется сразу; «Сохранить» → в
   `QSettings` значения; если оверрайд установлен, `MatrixConfig.qml`
   в оверрайде обновлён.
3. «Включить заставку» → оверрайд установлен, Meta+L — дождь с сохранёнными
   значениями; выключить → оверрайд снят, системный локскрин вернулся,
   настройки приложения остались.
4. `uninstall.sh` оверрайда и `install.sh` по-прежнему работают без приложения.
5. Headless-проверка QML: `QT_QPA_PLATFORM=offscreen` запуск бинаря без
   падений (окно не интерактивно, но движок и модуль грузятся).

## Открытые вопросы (решения автора дизайна)

- Сохранение — только кнопкой «Сохранить» (не при закрытии).
- Иконка — системная `preferences-desktop-screensaver` (свой PNG не рисуем).
- `escOnly` убран из приложения.
