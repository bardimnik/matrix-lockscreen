# Matrix Lockscreen Package Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Перевести проект с оверрайда системного пакета на собственный пакет `Plasma/Shell` `org.bardimnik.matrix` с нативной страницей настроек в Системных параметрах.

**Architecture:** `install.sh` копирует системный пакет `org.kde.plasma.desktop`, переписывает `metadata.json` под наш ID, накладывает `MatrixRain.qml` + `config.qml` + `config.xml`, патчит `LockScreenUi.qml` (дождь первым ребёнком с привязками `config.*`, обои и часы скрыты) и пишет `[Shell] ShellPackage` через `kwriteconfig6`. KCM `kcm_screenlocker` рендерит наш `config.qml`; значения хранятся в `kscreenlockerrc` `[Greeter][LnF]`, гритер отдаёт их как контекстное свойство `config`.

**Tech Stack:** QML (Qt Quick Controls 2, Kirigami), KF6 KPackage/KConfigPropertyMap, bash + python3 (патч JSON/QML), `kwriteconfig6`.

**Spec:** `docs/superpowers/specs/2026-12-18-matrix-lockscreen-package-design.md`

## Global Constraints

- ID пакета: `org.bardimnik.matrix`; `metadata.json` обязан нести `"X-Plasma-APIVersion": "2"`.
- Пути, команды, идентификаторы — только латиница; подписи UI — кириллицей, без иероглифов.
- Дефолты (апстрим `src/main.h`): amount 26 (1-26), density 30 (5-50), speed 6 (1-10), hue 85 (1-255), random false, smooth true.
- Полная копия системного `contents/lockscreen/` обязательна (минимальный набор не грузится).
- Смена глобальной темы может перезаписать `ShellPackage` — лечение: повторный `install.sh`.

## Review Focus

- `config` отсутствует/ключ не задан → привязки в `LockScreenUi.qml` дают `undefined`. Защита: тернарные fallback-дефолты в патче. Тест: Task 3, шаг 4.
- `kwriteconfig6 --file plasmashellrc` пишет не в `~/.config/plasmashellrc` → проверка `grep ShellPackage ~/.config/plasmashellrc` в Task 4.
- `config.qml` с alias-свойствами `cfg_*` не загружается в KCM → `qml6` headless-проверка парсинга в Task 2.
- Старый оверрайд `org.kde.plasma.desktop` остаётся в `~/.local/share/plasma/shells/` и перекрывает выбор пакета → `install.sh`/`uninstall.sh` удаляют и его. Тест: Task 4, шаг 4.

---

### Task 1: MatrixRain с голыми свойствами

**Files:**
- Modify: `contents/lockscreen/MatrixRain.qml:30-40`

**Interfaces:**
- Produces: `MatrixRain` с свойствами `amount: int`, `density: int`, `speed: int`, `hue: int`, `random: bool`, `smooth: bool` (дефолты выше). Без `escOnly`, без `MatrixConfig`.

- [ ] **Step 1:** Заменить блок свойств на голые дефолты; обновить шапку-комментарий (источник — `config` из гритера, привязки вставляет патч `LockScreenUi.qml`).
- [ ] **Step 2:** `grep -n MatrixConfig contents/lockscreen/MatrixRain.qml` — пусто.
- [ ] **Step 3:** Commit: `feat: MatrixRain читает настройки из свойств, не из синглтона`.

### Task 2: config.xml и config.qml для KCM

**Files:**
- Create: `contents/lockscreen/config.xml`, `contents/lockscreen/config.qml`

**Interfaces:**
- Consumes: дефолты/диапазоны из Global Constraints.
- Produces: записи `General/{amount,density,speed,hue,random,smooth}`; `config.qml` с `cfg_*` + `cfg_*Default` (паттерн системного `config.qml`, `twinFormLayouts: parentLayout`, alias на QQC2-элементы, `KCM.SettingHighlighter`).

- [ ] **Step 1:** `config.xml` — `<kcfgfile name=""/>`, `<group name="General">`, Int/Bool записи с `<default>`.
- [ ] **Step 2:** `config.qml` — `Kirigami.FormLayout`, 4 слайдера (from/to/stepSize), 2 чекбокса, русскоязычные `Kirigami.FormData.label`.
- [ ] **Step 3:** Проверка парсинга: `QT_QPA_PLATFORM=offscreen qml6 contents/lockscreen/config.qml` (может ругнуться на отсутствие `parentLayout` — приемлемо; главное — нет синтаксических ошибок типов/импортов).
- [ ] **Step 4:** Commit: `feat: config.qml/config.xml — страница настроек в Системных параметрах`.

### Task 3: install.sh под пакетный вариант

**Files:**
- Modify: `scripts/install.sh` (полная перепись)

**Interfaces:**
- Consumes: Task 1-2. Produces: `~/.local/share/plasma/shells/org.bardimnik.matrix/` + `[Shell] ShellPackage=org.bardimnik.matrix` в `plasmashellrc`.

- [ ] **Step 1:** Копия системного пакета в новый каталог; удалить legacy-оверрайд `org.kde.plasma.desktop` и старую обёртку `~/.local/bin/matrix-plasma-settings`.
- [ ] **Step 2:** `metadata.json` через python3: `KPlugin.Id`, `Name: "Matrix"`, `Description`, убрать локализованные `Name[*]`/`Description[*]`; `X-Plasma-APIVersion` сохранить.
- [ ] **Step 3:** Накладываем `MatrixRain.qml`, `config.qml`, `config.xml`; патч `LockScreenUi.qml` (python3): после первой строки `Item {` вставить `MatrixRain { anchors.fill: parent; amount/density/speed/hue/random/smooth: config.* !== undefined ? config.* : <дефолт> }`; sed-скрытия WallpaperFader и двух `visible:` часов — как в старой версии.
- [ ] **Step 4:** `kwriteconfig6 --file plasmashellrc --group Shell --key ShellPackage org.bardimnik.matrix`; echo подсказок.
- [ ] **Step 5:** `bash -n scripts/install.sh`; запуск `./scripts/install.sh`; проверка: `python3 -m json.tool ~/.local/share/plasma/shells/org.bardimnik.matrix/metadata.json`, `grep ShellPackage ~/.config/plasmashellrc`, `grep -A8 MatrixRain ~/.local/share/plasma/shells/org.bardimnik.matrix/contents/lockscreen/LockScreenUi.qml`.
- [ ] **Step 6:** Headless-проверка гритера: `QT_QPA_PLATFORM=offscreen timeout 6 /usr/lib/kscreenlocker_greet` + `journalctl --user --since "15 seconds ago"` — без «falling back to default/built-in locker».
- [ ] **Step 7:** Commit: `feat: install.sh устанавливает пакет org.bardimnik.matrix и выбирает его через ShellPackage`.

### Task 4: uninstall.sh + чистка мёртвых файлов

**Files:**
- Modify: `scripts/uninstall.sh`; Delete: `contents/lockscreen/MatrixConfig.qml`, `settings/MatrixSettings.qml`, `scripts/matrix-plasma-settings`.

- [ ] **Step 1:** `uninstall.sh`: `rm -rf` нового пакета и legacy-оверрайда, обёртки; `kwriteconfig6 --file plasmashellrc --group Shell --key ShellPackage --delete`.
- [ ] **Step 2:** `git rm` трёх мёртвых файлов; `grep -rn MatrixConfig --exclude-dir=.git .` — пусто (кроме docs/истории).
- [ ] **Step 3:** Запуск `./scripts/uninstall.sh`; проверка: каталога нет, `grep ShellPackage ~/.config/plasmashellrc` — пусто. Затем `./scripts/install.sh` повторно (идемпотентность).
- [ ] **Step 4:** Commit: `feat: uninstall.sh снимает пакет и ShellPackage; удалён XHR-костыль`.

### Task 5: Документация и живой тест

**Files:**
- Modify: `README.md`, `TODO.md`

- [ ] **Step 1:** README: схема пакета, установка/удаление, страница настроек, риск перезаписи `ShellPackage`, удаление XHR-окна. TODO: отметить пакетный вариант.
- [ ] **Step 2:** Живой тест (пользователь): Системные параметры → Экран входа в системе → Внешний вид — видны слайдеры; Meta+L — дождь с изменёнными значениями; `kscreenlockerrc` содержит `[Greeter][LnF]`; пароль принимает.
- [ ] **Step 3:** Commit + push: `docs: пакетная схема и нативная страница настроек`.
