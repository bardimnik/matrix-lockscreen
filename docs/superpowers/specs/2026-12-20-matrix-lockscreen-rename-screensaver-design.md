# Дизайн: переименование в matrix-lockscreen и полноэкранная заставка

Дата: 2026-12-20. Статус: на утверждении.

## Назначение и зачем

Проект сейчас называется `matrix-plasma-lockscreen`, хотя цель —
матричная заставка не только для KDE Plasma, а для GNOME, XFCE и
других окружений. Переименование убирает привязку к Plasma из имени
проекта, бинарей и путей, а полноэкранная заставка даёт DE без
QML-оверрайда локскрина (GNOME, XFCE) общий способ запуска эффекта.

## Цели

- Имя проекта везде: `matrix-lockscreen`. Локальная директория,
  GitHub-репозиторий `bardimnik/matrix-lockscreen`, бинарь
  `matrix-settings`, QML-модуль `MatrixSettings`, организация
  `matrix-lockscreen`, стажировка `~/.local/share/matrix-lockscreen/`,
  конфиг `~/.config/matrix-lockscreen/matrix-settings.conf`.
- Полноэкранная заставка `matrix-screensaver`: тот же `MatrixRain`,
  те же шесть настроек (из `QSettings` приложения настроек), без
  элементов управления, с выходом по нажатию клавиши/клику мыши.
- Plasma-оверрайд локскрина сохраняется как один из бэкендов и
  по-прежнему ставится `scripts/install.sh` из приложения настроек.
- Старые настройки не теряются: при первом запуске после
  переименования значения мигрируют из старого
  `~/.config/matrix-plasma-lockscreen/matrix-plasma-settings.conf`
  (и, как раньше, при пустом новом конфиге — из установленного
  оверрайда `MatrixConfig.qml`).

## Не-цели

- Переписывание локскринов GNOME/XFCE изнутри (оболочка GNOME
  не отдаёт свой локскрин внешним приложениям; XFCE — аналогично).
  Для них заставка — полноэкранное приложение по простою, а не
  замена диалога ввода пароля.
- Пакет для дистрибутивов (AUR/`.deb`/Flatpak) — следующий этап,
  после переименования и заставки.
- Смена идентификатора оболочки Plasma `org.kde.plasma.desktop` —
  это id системного пакета, он не переименовывается.
- Смена имён исходников апстрима (`src/`, `glyph.bmp`) — это
  форк `henrypp/matrix`, его содержимое не трогаем.

## Ограничения

- Идентификаторы, пути, команды — только латиница; подписи UI —
  кириллицей, без иероглифов (AGENTS.md).
- Диапазоны/дефолты (апстрим `src/main.h`): amount 1-26 (26),
  density 5-50 (30), speed 1-10 (6), hue 1-255 (85), random false,
  smooth true.
- `MatrixRain.qml` один на три мира: локскрин Plasma (синглтон
  `MatrixConfig`), окно настроек и полноэкранная заставка
  (явные привязки к бэкенду). Заставка читает только `QSettings`,
  ничего не пишет в файлы.
- `install.sh`/`uninstall.sh` по-прежнему управляют только
  Plasma-оверрайдом; полноэкранная заставка не зависит от них.
- Заставка запускается как отдельный процесс; выход по активности
  пользователя — её единственный механизм «пробуждения» (пароль
  при этом не спрашивается: это заставка по простою, а не локскрин).

## Подходы

1. **Переименование + полноэкранная заставка (выбран).** Один
   QML-модуль, два исполняемых файла: `matrix-settings` (окно
   настроек) и `matrix-screensaver` (fullscreen `MatrixRain`).
   Plasma-оверрайд остаётся отдельным бэкендом. Работа: глобальное
   переименование, второй `main`, `Screensaver.qml`, миграция
   настроек, перестановка.
2. Только переименование. Меньше работы, но GNOME/XFCE по-прежнему
   без способа запустить эффект. Отклонено пользователем.
3. Локскрины всех DE изнутри (GNOME Shell extension, XFCE-хуки).
   Максимальный охват, но три разных мира, JS вместо QML, высокий
   риск поломки при обновлениях DE. Отложено за рамки этапа.

## Как (компоненты)

- **Переименование (механическое, `git mv` + find/replace по
  `app/`, `scripts/`, `README.md`, `TODO.md`, комментариям):**
  `matrix-plasma-settings` → `matrix-settings` (бинарь, `.desktop.in`,
  `project()` в CMake, заголовки), `MatrixPlasmaSettings` →
  `MatrixSettings` (URI модуля, `loadFromModule`, `import` в
  `Main.qml`), `matrix-plasma-lockscreen` → `matrix-lockscreen`
  (организация, стажировка, комментарии), `matrix-plasma-settings.conf`
  → `matrix-settings.conf` (app name в `QSettings`).
  GitHub: `gh repo rename matrix-lockscreen`, `git remote set-url`
  origin; локальная директория переименовывается последним шагом,
  после коммита.
- **`app/qml/Screensaver.qml`** — `Window`: `visibility: Window.FullScreen`,
  `flags: Qt.Window | Qt.WindowStaysOnTopHint`, курсор скрыт
  (`MouseArea`/`CursorShape`), `MatrixRain { anchors.fill: parent }`
  с привязками к `settingsBackend` (только чтение). Выход по
  `Keys.onPressed` / `MouseArea.onClicked` и по движению мыши
  (`MouseArea` с `hoverEnabled` + таймер бездействия 1 с после
  первого движения? — см. «Оставлено строителю»). Статус-строки
  и кнопок нет.
- **`app/main_screensaver.cpp`** — как `main.cpp`, но загружает
  `Screensaver` из того же модуля и создаёт тот же бэкенд
  (только чтение свойств при старте).
- **`app/CMakeLists.txt`** — второй `qt_add_executable(matrix-screensaver
  MatrixSettingsBackend.* main_screensaver.cpp)`, тот же QML-модуль,
  `install(TARGETS matrix-settings matrix-screensaver)`,
  `.desktop` только для `matrix-settings`.
- **Миграция настроек** — в конструкторе бэкенда: если в новом
  `QSettings` нет `General/amount`, а в старом (`matrix-plasma-lockscreen`
  / `matrix-plasma-settings`) есть — значения копируются в новый
  (без записи в оверрайд). Дальше приоритет: новый `QSettings` →
  импорт из оверрайда → дефолты.
- **`scripts/install-app.sh`** — стажировка в
  `~/.local/share/matrix-lockscreen/`; подсказка упоминает и
  `matrix-screensaver`.
- **Документация** — README: разделы «Приложение настроек» и
  «Полноэкранная заставка» (запуск вручную, указание бинаря в
  настройках заставки DE, Plasma — через оверрайд), TODO — пункт 10.

## Проверка

1. `gh repo view bardimnik/matrix-lockscreen` — репозиторий
   переименован, `origin` ведёт на новое имя, `git push` работает.
2. `scripts/install-app.sh` — оба бинаря, модуль, `.desktop` и
   стажировка на месте; `grep -ri "plasma" app/ scripts/` — только
   Plasma-специфичные места (`org.kde.plasma.desktop`,
   `kscreenlocker_greet` в комментариях).
3. Headless: оба бинаря под `QT_QPA_PLATFORM=offscreen` выходят
   по таймауту без QML-ошибок.
4. Миграция: с заранее созданным старым конфигом новый бинарь
   показывает его значения (проверка через `QSettings`-файл после
   запуска/сохранения в ручном тесте).
5. Ручной тест заставки (пользователь): запуск → fullscreen,
   курсор скрыт, дождь виден; клавиша/клик → окно закрылось.
6. Оверрайд: `install.sh` + гритер headless без fallback, как раньше.

## Оставлено строителю

- Точный механизм выхода по движению мыши (первое движение
  сразу или после порога) — не менять семантику клавиши/клика.
- Формулировки подсказок в `install-app.sh` и README.
