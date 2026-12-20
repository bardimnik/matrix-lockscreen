# Matrix Settings App Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Отдельное C++/QtQuick-приложение `matrix-plasma-settings` с живым предпросмотром дождя, шестью настройками и включением/установкой оверрайда.

**Architecture:** `MatrixSettingsBackend` (QObject, `QSettings` + генерация `MatrixConfig.qml` + `QProcess` на скрипты) + `Main.qml` (предпросмотр `MatrixRain`, слайдеры связаны с бэкендом напрямую). Сборка CMake + `qt_add_qml_module`, установка в `~/.local` через `scripts/install-app.sh`.

**Tech Stack:** C++17, Qt 6.12 (Quick, QuickControls2, Qml), CMake 4.5, bash.

**Spec:** `docs/superpowers/specs/2026-12-20-matrix-settings-app-design.md`

## Global Constraints

- Дефолты/диапазоны (апстрим `src/main.h`): amount 1-26 (26), density 5-50 (30), speed 1-10 (6), hue 1-255 (85), random false, smooth true.
- Пути, команды, идентификаторы — только латиница; подписи UI — кириллицей, без иероглифов.
- Свойства бэкенда — область редактирования; «Сохранить» и «Включить» пишут в `QSettings`; «Сбросить» — только область редактирования.
- Первый запуск при пустом `QSettings` импортирует значения из `MatrixConfig.qml` установленного оверрайда.
- `install-app.sh` стажирует `scripts/` и `contents/` в `~/.local/share/matrix-plasma-lockscreen/` (иначе `install.sh` не найдёт `contents/lockscreen/`).
- `install.sh`/`uninstall.sh` управляют только оверрайдом: без обёртки `matrix-plasma-settings` и без удаления бинаря приложения.
- `escOnly` не существует в приложении.

## Review Focus

- `install.sh` из стажировки не находит `contents/` → включение из приложения падает после удаления оверрайда. Тест: Task 3, шаг 4 (включение через установленный бинарь).
- `uninstall.sh` удаляет `~/.local/bin/matrix-plasma-settings` → приложение само себя стирает. Тест: Task 3, шаг 3 (grep по скриптам + цикл включения/выключения).
- Слайдер изменён, но не сохранён, затем «Включить» → должны уйти текущие значения области редактирования и попасть в `QSettings`. Тест: Task 3, шаг 4 (проверка сгенерированного `MatrixConfig.qml` после включения).
- Первый запуск с установленным оверрайдом и пустым `QSettings` → значения импортируются, а не сбрасываются к дефолтам. Тест: Task 2, шаг 5 (с чистым `XDG_CONFIG_HOME` headless-запуск + чтение свойств через QML-консоль не нужен: проверка по умолчанию через `strings`/статус — вместо этого: запуск с `XDG_CONFIG_HOME=/tmp/empty` и ручная проверка в Task 4; автоматический тест: `grep` импорта в коде + headless без падений).

---

### Task 1: Бэкенд MatrixSettingsBackend

**Files:**
- Create: `app/MatrixSettingsBackend.h`, `app/MatrixSettingsBackend.cpp`

**Interfaces:**
- Produces (Q_PROPERTY, NOTIFY): `int amount/density/speed/hue`, `bool random/smooth`, `bool isInstalled`, `bool busy`; `Q_INVOKABLE void saveSettings()`, `Q_INVOKABLE void resetToDefaults()`, `Q_INVOKABLE void setEnabled(bool)`; `signal void statusMessage(const QString &message)`.
- Private: `QSettings m_settings` (org `matrix-plasma-lockscreen`, app `matrix-plasma-settings`); `overrideLockScreenDir()`, `stagedScriptsDir()` (от `QStandardPaths::GenericDataLocation`); `persistToQSettings()`, `writeGeneratedConfig()`, `importFromOverrideConfig()`, `runScript(const QString &name, bool enable)`.

- [ ] **Step 1:** `MatrixSettingsBackend.h` — объявление выше, сеттеры с clamp по диапазонам, `Q_OBJECT`.
- [ ] **Step 2:** Конструктор: дефолты → `m_settings` (группа `General`, ключи `amount` и т.д.); если `!m_settings.contains("General/amount")` и оверрайд установлен — `importFromOverrideConfig()` (regex `property\s+int\s+(\w+):\s*(\d+)` / `property\s+bool\s+(\w+):\s*(true|false)`, как в старом окне); `refreshInstalled()`.
- [ ] **Step 3:** `saveSettings()` — `persistToQSettings()`; если установлен — `writeGeneratedConfig()` (формат старого `MatrixConfig.qml` без `escOnly`); сигнал `statusMessage` с результатом.
- [ ] **Step 4:** `resetToDefaults()` — присваивает дефолты свойствам, без записи в `QSettings`.
- [ ] **Step 5:** `setEnabled(bool)` — `busy=true`; `QProcess` на `stagedScriptsDir()/install.sh` или `uninstall.sh` (проверка существования скрипта → статус об ошибке); `finished` → `busy=false`, `refreshInstalled()`, при включении и успехе — `persistToQSettings()` + `writeGeneratedConfig()`, статус из stdout/stderr.
- [ ] **Step 6:** `writeGeneratedConfig()` — `QFile` в `overrideLockScreenDir()/MatrixConfig.qml`, атомарно не требуется; возврат `bool`, ошибка → статус.
- [ ] **Step 7:** Компиляция бэкенда отдельно не нужна — проверка в Task 2 при сборке всего приложения.

### Task 2: Окно Main.qml, main.cpp и CMake-сборка

**Files:**
- Create: `app/CMakeLists.txt`, `app/main.cpp`, `app/qml/Main.qml`, `app/matrix-plasma-settings.desktop`

**Interfaces:**
- Consumes: Task 1 (`settingsBackend` контекст).
- Produces: бинарь `matrix-plasma-settings` и QML-модуль `MatrixPlasmaSettings` (`MatrixRain`, `MatrixConfig` синглтон, `Main.qml`).

- [ ] **Step 1:** `CMakeLists.txt`: `cmake_minimum_required(VERSION 3.21)`, `project(matrix-plasma-settings CXX)`, `find_package(Qt6 REQUIRED COMPONENTS Quick QuickControls2 Qml)`, `qt_add_qml_module(matrix-plasma-settings URI MatrixPlasmaSettings VERSION 1.0 QML_FILES qml/Main.qml ../contents/lockscreen/MatrixRain.qml ../contents/lockscreen/MatrixConfig.qml SOURCES MatrixSettingsBackend.h MatrixSettingsBackend.cpp main.cpp RESOURCE_PREFIX /qt/qml/)`, `qt_add_executable(matrix-plasma-settings)` + `target_link_libraries(... Qt6::Quick Qt6::QuickControls2 Qt6::Qml)`, `install(FILES matrix-plasma-settings.desktop DESTINATION share/applications)`.
- [ ] **Step 2:** `main.cpp` — `QGuiApplication`, `QQmlApplicationEngine`, `engine.rootContext()->setContextProperty("settingsBackend", &backend)`, `engine.loadFromModule("MatrixPlasmaSettings", "Main")`, проверка `rootObjects().isEmpty()` → `return -1`.
- [ ] **Step 3:** `Main.qml` — `Window` 720×560; область предпросмотра: `MatrixRain { anchors.fill: parent; amount: settingsBackend.amount; density: ...; speed: ...; hue: ...; random: ...; smooth: ... }`; четыре `QQC2.Slider` (value ↔ свойство бэкенда через `onValueChanged`), два чекбокса; чекбокс «Включить заставку» (`checked: settingsBackend.isInstalled`, `onToggled: settingsBackend.setEnabled(checked)`, `enabled: !settingsBackend.busy`); кнопки «Сохранить» и «Сбросить к значениям по умолчанию»; `Connections` на `statusMessage` → `statusLabel.text`.
- [ ] **Step 4:** `matrix-plasma-settings.desktop` — `Name=Matrix Settings`, `Exec=matrix-plasma-settings`, `Icon=preferences-desktop-screensaver`, `Type=Application`, `Categories=Settings;Utility;`, `Terminal=false`.
- [ ] **Step 5:** Сборка: `cmake -S app -B build/app -DCMAKE_INSTALL_PREFIX=$HOME/.local -DCMAKE_BUILD_TYPE=Release && cmake --build build/app -v` — без ошибок; `QT_QPA_PLATFORM=offscreen timeout 5 build/app/matrix-plasma-settings` — выход по таймауту (124) без падений движка/синглтона.
- [ ] **Step 6:** Commit: `feat: приложение Matrix Settings на C++/QtQuick (бэкенд + окно + предпросмотр)`.

### Task 3: install-app.sh и чистка старых скриптов

**Files:**
- Create: `scripts/install-app.sh`; Modify: `scripts/install.sh` (убрать строки 32 и блок 4), `scripts/uninstall.sh` (убрать строку 18); Delete: `settings/MatrixSettings.qml`, `scripts/matrix-plasma-settings`.

- [ ] **Step 1:** `install-app.sh`: cmake configure/build/install с префиксом `~/.local`; затем `rm -rf ~/.local/share/matrix-plasma-lockscreen/{scripts,contents}` и `cp -r scripts contents ~/.local/share/matrix-plasma-lockscreen/`; вывод подсказки о запуске из меню.
- [ ] **Step 2:** `install.sh`: убрать `cp ... settings/MatrixSettings.qml` и блок копирования обёртки (шаг 4); `uninstall.sh`: убрать `rm -f ~/.local/bin/matrix-plasma-settings`. `git rm` старого окна и обёртки.
- [ ] **Step 3:** `bash -n` всех трёх скриптов; `grep -rn "MatrixSettings.qml\|matrix-plasma-settings" scripts/ contents/` — только упоминания в комментариях оверрайда (если остались — убрать).
- [ ] **Step 4:** `./scripts/install-app.sh` → бинарь, QML-модуль, `.desktop`, стажировка на месте; `QT_QPA_PLATFORM=offscreen timeout 5 ~/.local/bin/matrix-plasma-settings` — без падений.
- [ ] **Step 5:** Ручная проверка цикла (пользователь): включить → оверрайд установлен, `MatrixConfig.qml` содержит изменённые значения; выключить → оверрайд снят, бинарь на месте, настройки в `QSettings` сохранены.
- [ ] **Step 6:** Commit: `feat: install-app.sh и удаление XHR-окна настроек`.

### Task 4: Документация и финальная проверка

**Files:**
- Modify: `README.md`, `TODO.md`

- [ ] **Step 1:** README: раздел «Приложение настроек» (сборка/установка `install-app.sh`, запуск из меню), установка оверрайда без приложения, удаление старого окна.
- [ ] **Step 2:** TODO: пункты 8 (откат пакета) и 9 (приложение).
- [ ] **Step 3:** `git status` чистый после коммита; `git push origin master`.
