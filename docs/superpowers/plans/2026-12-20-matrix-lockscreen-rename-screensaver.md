# Переименование в matrix-lockscreen и полноэкранная заставка — план реализации

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Переименовать проект `matrix-plasma-lockscreen` в `matrix-lockscreen` везде (код, пути, конфиги, GitHub) и добавить полноэкранную заставку `matrix-screensaver` для DE без QML-оверрайда локскрина.

**Architecture:** Один QML-модуль `MatrixSettings` с общим `MatrixRain.qml`, два C++-бинаря на одном бэкенде `MatrixSettingsBackend`: `matrix-settings` (окно настроек, `Main.qml`) и `matrix-screensaver` (fullscreen, `Screensaver.qml`). Plasma-оверрайд локскрина остаётся отдельным бэкендом через `scripts/install.sh`/`uninstall.sh`.

**Tech Stack:** Qt 6 (Quick, QuickControls2, Qml), C++17, CMake 3.21+, Qt Quick QML, bash.

**Spec:** `docs/superpowers/specs/2026-12-20-matrix-lockscreen-rename-screensaver-design.md`

## Global Constraints

- Идентификаторы, пути, команды, имена файлов — только латиница; подписи UI — кириллицей, без иероглифов.
- Диапазоны/дефолты: amount 1–26 (26), density 5–50 (30), speed 1–10 (6), hue 1–255 (85), random false, smooth true.
- Новые имена: проект/организация `matrix-lockscreen`; бинари `matrix-settings`, `matrix-screensaver`; QML-модуль `MatrixSettings`; стажировка `~/.local/share/matrix-lockscreen/`; конфиг `~/.config/matrix-lockscreen/matrix-settings.conf` (QSettings `("matrix-lockscreen", "matrix-settings")`).
- `MatrixRain.qml` — один файл на три мира; в приложении и заставке его свойства задаются привязками к `settingsBackend`, в локскрине — значениями синглтона `MatrixConfig`.
- `install.sh`/`uninstall.sh` управляют только Plasma-оверрайдом; заставка не зависит от них и ничего не пишет в файлы.
- Идентификатор оболочки `org.kde.plasma.desktop` и содержимое апстрима (`src/`, `glyph.bmp`) не переименовываются.

## Review Focus

- Миграция: если новый `QSettings` уже содержит `General/amount`, миграция из старого конфига не запускается (приоритет нового); если новый конфиг отсутствует, а старый есть — значения копируются и сразу сохраняются в новый `QSettings`, оверрайд не трогается. Тест: Task 2, Step 6.
- Выход из заставки по мыши не должен срабатывать мгновенно при появлении окна: первое событие `positionChanged` только запоминает позицию, последующие — выход. Тест: Task 2, Step 7 (ручной).
- Два бинаря содержат QML-модуль с одним URI `MatrixSettings` (каждый — свою копию файлов); `loadFromModule` должен находить модуль в каждом из них. Тест: Task 2, Step 5 (оба headless).
- После переименования `gh repo rename` не должен менять историю: `git log` и remotes (`upstream` — апстрим) сохраняются. Тест: Task 3, Step 2.
- `MatrixRain` в заставке читает значения только из `QSettings` через бэкенд; при пустом конфиге — дефолты, как в окне настроек. Тест: Task 2, Step 5.

---

### Task 1: Механическое переименование в коде, скриптах и документации

**Files:**
- Modify: `app/CMakeLists.txt`, `app/main.cpp`, `app/MatrixSettingsBackend.cpp`, `app/qml/Main.qml`
- Rename: `app/matrix-plasma-settings.desktop.in` → `app/matrix-settings.desktop.in` (через `git mv`)
- Modify: `scripts/install-app.sh`, `scripts/install.sh`, `scripts/uninstall.sh`
- Modify: `contents/lockscreen/MatrixConfig.qml` (только строка комментария со старым именем приложения), `README.md`, `TODO.md`
- Modify (только имена в тексте): `contents/lockscreen/MatrixRain.qml` — только если grep найдёт `matrix-plasma` (проверено: нет, правок не требуется)

**Interfaces:**
- Produces: бинарь `matrix-settings` (CMake-target и `install(TARGETS …)`), QML-модуль `MatrixSettings` (`URI MatrixSettings`, `loadFromModule("MatrixSettings", "Main")`), `QSettings("matrix-lockscreen", "matrix-settings")`, стажировка `~/.local/share/matrix-lockscreen/`, `.desktop` с `Exec=@CMAKE_INSTALL_PREFIX@/bin/matrix-settings`.

- [ ] **Step 1: Переименовать `.desktop.in` и заменить имена в `app/`**

Run: `git mv app/matrix-plasma-settings.desktop.in app/matrix-settings.desktop.in`
Then in `app/CMakeLists.txt`: `project(matrix-plasma-settings CXX)` → `project(matrix-lockscreen CXX)`; target `matrix-plasma-settings` → `matrix-settings` (оба `qt_add_executable`/`qt_add_qml_module`/`target_link_libraries`/`install`); `URI MatrixPlasmaSettings` → `URI MatrixSettings`; `configure_file(matrix-plasma-settings.desktop.in …)` → `matrix-settings.desktop.in` / `matrix-settings.desktop`.
In `app/main.cpp`: `setApplicationName("matrix-settings")`, `setOrganizationName("matrix-lockscreen")`, `loadFromModule("MatrixSettings", "Main")`.
In `app/qml/Main.qml`: `import MatrixPlasmaSettings` → `import MatrixSettings`.
In `app/MatrixSettingsBackend.cpp`: `m_settings("matrix-plasma-lockscreen", "matrix-plasma-settings")` → `("matrix-lockscreen", "matrix-settings")`; `stagedScriptsDir()` суффикс `/matrix-plasma-lockscreen/scripts` → `/matrix-lockscreen/scripts`; комментарий в `writeGeneratedConfig()` «приложением matrix-plasma-settings» → `matrix-settings`.
In `app/matrix-settings.desktop.in`: `Exec=…/bin/matrix-plasma-settings` → `…/bin/matrix-settings`; Comment: «для Plasma» оставить (это Plasma-специфика).

- [ ] **Step 2: Переименовать в скриптах и тексте**

`scripts/install-app.sh`: `STAGE="$PREFIX/share/matrix-plasma-lockscreen"` → `matrix-lockscreen`; все строки `matrix-plasma-lockscreen`/`matrix-plasma-settings` → `matrix-lockscreen`/`matrix-settings`; финальный echo «Приложение: …/bin/matrix-settings».
`scripts/install.sh`: echo-заголовок и строка 49 «приложение matrix-settings»; `scripts/uninstall.sh`: заголовок и строка 18 «Приложение matrix-settings не удаляется».
`contents/lockscreen/MatrixConfig.qml`: комментарий «Приложение matrix-plasma-settings» → `matrix-settings`.
`README.md` / `TODO.md`: `matrix-plasma-lockscreen` → `matrix-lockscreen`, `matrix-plasma-settings` → `matrix-settings`, пути конфига `~/.config/matrix-plasma-lockscreen/matrix-plasma-settings.conf` → `~/.config/matrix-lockscreen/matrix-settings.conf`. Не трогать: `org.kde.plasma.desktop`, упоминания Plasma как окружения.

- [ ] **Step 3: Проверка — grep и сборка**

Run: `grep -rn "matrix-plasma\|MatrixPlasma" app/ scripts/ contents/ README.md TODO.md` — Expected: пустой вывод.
Run: `rm -rf build/app && cmake -S app -B build/app -DCMAKE_INSTALL_PREFIX=$HOME/.local -DCMAKE_BUILD_TYPE=Release && cmake --build build/app` — Expected: `Built target matrix-settings`.
Run: `QT_QPA_PLATFORM=offscreen timeout 5 ./build/app/matrix-settings` — Expected: код выхода 124 (таймаут, окно открыто), в выводе нет QML-ошибок/warnings.

- [ ] **Step 4: Commit**

```bash
git add -A
git commit -m "refactor: переименование проекта в matrix-lockscreen"
```

---

### Task 2: Полноэкранная заставка `matrix-screensaver` и миграция настроек

**Files:**
- Create: `app/qml/Screensaver.qml`, `app/main_screensaver.cpp`
- Modify: `app/CMakeLists.txt` (второй бинарь + `Screensaver.qml` во второй модуль), `app/MatrixSettingsBackend.h` / `app/MatrixSettingsBackend.cpp` (миграция)

**Interfaces:**
- Consumes: `MatrixSettingsBackend` — те же Q_PROPERTY `amount/density/speed/hue/random/smooth` и контекст-свойство `settingsBackend`; `MatrixRain` — те же шесть свойств.
- Produces: бинарь `matrix-screensaver`, загружающий `Screensaver` из модуля `MatrixSettings`; приватный метод `void migrateLegacySettings()` в бэкенде (возвращает `bool` — см. Step 2).

- [ ] **Step 1: `app/qml/Screensaver.qml`**

```qml
import QtQuick
import MatrixSettings

Window {
    id: root
    visible: true
    visibility: Window.FullScreen
    flags: Qt.Window | Qt.WindowStaysOnTopHint
    color: "black"
    focus: true

    MatrixRain {
        anchors.fill: parent
        amount: settingsBackend.amount
        density: settingsBackend.density
        speed: settingsBackend.speed
        hue: settingsBackend.hue
        random: settingsBackend.random
        smooth: settingsBackend.smooth
    }

    MouseArea {
        id: exitArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.BlankCursor
        property point lastPos: Qt.point(-1, -1)
        onClicked: Qt.quit()
        onPositionChanged: (mouse) => {
            if (lastPos.x >= 0 && (mouse.x !== lastPos.x || mouse.y !== lastPos.y))
                Qt.quit()
            lastPos = Qt.point(mouse.x, mouse.y)
        }
    }

    Keys.onPressed: Qt.quit()
    Component.onCompleted: root.forceActiveFocus()
}
```

- [ ] **Step 2: Миграция в `MatrixSettingsBackend`**

Header: добавить приватный `bool migrateLegacySettings();` рядом с `importFromOverrideConfig()`.
Constructor: перед блоком чтения `m_settings` вставить:
```cpp
if (!m_settings.contains(QStringLiteral("General/amount")))
    migrateLegacySettings();
```
(остальной порядок — как есть: чтение нового `QSettings`, затем `refreshInstalled()` и импорт из оверрайда при отсутствии `General/amount`).
Реализация:
```cpp
bool MatrixSettingsBackend::migrateLegacySettings()
{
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
    persistToQSettings(); // только QSettings, оверрайд не трогаем
    return true;
}
```

- [ ] **Step 3: `app/main_screensaver.cpp`** — копия `app/main.cpp` с тремя различиями: `setApplicationName("matrix-screensaver")`, `setOrganizationName("matrix-lockscreen")`, `loadFromModule("MatrixSettings", "Screensaver")`.

- [ ] **Step 4: `app/CMakeLists.txt` — второй бинарь**

После существующего `install(TARGETS matrix-settings …)` добавить:
```cmake
qt_add_executable(matrix-screensaver
    MatrixSettingsBackend.h
    MatrixSettingsBackend.cpp
    main_screensaver.cpp
)

qt_add_qml_module(matrix-screensaver
    URI MatrixSettings
    VERSION 1.0
    QML_FILES
        qml/Screensaver.qml
        qml/MatrixRain.qml
        qml/MatrixConfig.qml
    RESOURCE_PREFIX /qt/qml/
)

target_link_libraries(matrix-screensaver PRIVATE
    Qt6::Quick
    Qt6::QuickControls2
    Qt6::Qml
)

install(TARGETS matrix-screensaver DESTINATION bin)
```
(Каждый бинарь несёт свою копию модуля с одним URI — как в существующем паттерне; `MatrixConfig.qml` уже помечен `QT_QML_SINGLETON_TYPE` для обоих через общий `set_source_files_properties`.)

- [ ] **Step 5: Сборка и headless-проверка обоих бинарей**

Run: `rm -rf build/app && cmake -S app -B build/app -DCMAKE_INSTALL_PREFIX=$HOME/.local -DCMAKE_BUILD_TYPE=Release && cmake --build build/app` — Expected: оба target built.
Run: `QT_QPA_PLATFORM=offscreen timeout 5 ./build/app/matrix-settings` и `QT_QPA_PLATFORM=offscreen timeout 5 ./build/app/matrix-screensaver` — Expected: оба с кодом 124, без QML-ошибок/warnings.

- [ ] **Step 6: Проверка миграции (конфиги с бэкапом)**

Run:
```bash
cp -a ~/.config/matrix-lockscreen ~/.config/matrix-lockscreen.bak 2>/dev/null || true
cp -a ~/.config/matrix-plasma-lockscreen ~/.config/matrix-plasma-lockscreen.bak 2>/dev/null || true
rm -rf ~/.config/matrix-lockscreen
mkdir -p ~/.config/matrix-plasma-lockscreen
printf '[General]\namount=7\ndensity=11\nspeed=3\nhue=200\nrandom=true\nsmooth=false\n' > ~/.config/matrix-plasma-lockscreen/matrix-plasma-settings.conf
QT_QPA_PLATFORM=offscreen timeout 5 ./build/app/matrix-settings; echo "exit:$?"
cat ~/.config/matrix-lockscreen/matrix-settings.conf
rm -rf ~/.config/matrix-lockscreen ~/.config/matrix-plasma-lockscreen
[ -d ~/.config/matrix-lockscreen.bak ] && mv ~/.config/matrix-lockscreen.bak ~/.config/matrix-lockscreen
[ -d ~/.config/matrix-plasma-lockscreen.bak ] && mv ~/.config/matrix-plasma-lockscreen.bak ~/.config/matrix-plasma-lockscreen
```
Expected: `exit:124`; новый конфиг содержит `amount=7`, `density=11`, `speed=3`, `hue=200`, `random=true`, `smooth=false`. После команды бэкапы возвращены.

- [ ] **Step 7: Ручной тест заставки (пользователь)**

Запустить `~/.local/bin/matrix-screensaver` (после Task 3) или `./build/app/matrix-screensaver` под Wayland: fullscreen, курсор скрыт, дождь виден; нажатие клавиши или клик — окно закрылось; медленное движение мыши — окно закрылось не мгновенно при старте, а после первого движения.

- [ ] **Step 8: Commit**

```bash
git add -A
git commit -m "feat: полноэкранная заставка matrix-screensaver и миграция настроек"
```

---

### Task 3: GitHub, локальная директория, установка и документация

**Files:**
- Modify: `README.md` (секция «Полноэкранная заставка»), `TODO.md` (пункт 10)

**Interfaces:**
- Consumes: результаты Tasks 1–2.

- [ ] **Step 1: Переименовать репозиторий и remote**

Run (из текущей директории, до переезда локального каталога):
```bash
gh repo rename matrix-lockscreen
git remote set-url origin https://github.com/bardimnik/matrix-lockscreen.git
git push origin master   # убеждаемся, что push по новому URL работает
```
Expected: `gh repo view bardimnik/matrix-lockscreen` показывает новый репозиторий; `git remote -v` — origin на `matrix-lockscreen`, upstream без изменений (`henrypp/matrix`); `git log --oneline -3` — история цела.

- [ ] **Step 2: Переименовать локальную директорию**

Run: `cd /home/bardimnik/Проекты && mv matrix-plasma-lockscreen matrix-lockscreen` — далее работать только из `/home/bardimnik/Проекты/matrix-lockscreen`. Проверить: `git status -sb` — `## master...origin/master`, без изменений (переезд каталога репозитория git не замечает).

- [ ] **Step 3: Документация**

`README.md`: заголовок `# matrix-lockscreen`; в описании убрать привязку к Plasma как единственной цели («для Plasma и других окружений»); добавить секцию «Полноэкранная заставка»: бинарь `matrix-screensaver`, запуск вручную, указание пути к нему в настройках заставки по простою DE (GNOME/XFCE), что заставка не спрашивает пароль; секция приложения — бинарь `matrix-settings`, конфиг по новому пути. `TODO.md`: добавить `- [x] 10. Переименование в matrix-lockscreen + полноэкранная заставка (план docs/superpowers/plans/2026-12-20-matrix-lockscreen-rename-screensaver.md)`.

- [ ] **Step 4: Полная установка и проверки**

Run: `./scripts/install-app.sh` — Expected: оба бинаря в `~/.local/bin/`, `.desktop` в `~/.local/share/applications/`, стажировка `~/.local/share/matrix-lockscreen/` с `scripts/` и `contents/`.
Run: `grep -ri "matrix-plasma\|MatrixPlasma" . --exclude-dir=.git --exclude-dir=build --exclude-dir=src` — Expected: пустой вывод.
Run: `QT_QPA_PLATFORM=offscreen timeout 5 ~/.local/bin/matrix-settings` и `~/.local/bin/matrix-screensaver` — Expected: оба 124, без QML-ошибок.
Run: `./scripts/install.sh && QT_QPA_PLATFORM=offscreen timeout 6 /usr/lib/kscreenlocker_greet >/dev/null 2>&1; journalctl --user --since "15 seconds ago" --no-pager -o cat | grep -iE "falling back|Failed to load lockscreen"` — Expected: пустой вывод (гритер загружает оверрайд без fallback).

- [ ] **Step 5: Commit и push**

```bash
git add -A
git commit -m "docs: README/TODO для matrix-lockscreen и заставки"
git push origin master
```

---

## Self-Review

- Покрытие спецификации: переименование (Task 1 + 3), заставка (Task 2), миграция (Task 2, Step 2), Plasma-оверрайд сохранён (Task 3, Step 4), пакеты дистрибутивов — явно не-цель этапа, остаются следующим этапом.
- Интерфейсы согласованы: `MatrixSettings` URI, `settingsBackend`, имена бинарей и конфига одинаковы во всех задачах.
- Review Focus закрыт тестами Tasks 2 и 3.
