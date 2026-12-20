#!/usr/bin/env bash
#
# matrix-lockscreen — установка оверрайда локскрина.
#
# Копирует системный пакет оболочки org.kde.plasma.desktop в
# ~/.local/share/plasma/shells/ (пользовательский оверрайд имеет приоритет),
# накладывает наши QML-файлы и патчит LockScreenUi.qml:
#   - вставляет MatrixRain первым ребёнком корневого Item (фон локскрина);
#   - скрывает WallpaperFader (обои заменяет дождь).
#
set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SYS="/usr/share/plasma/shells/org.kde.plasma.desktop"
OVR="$HOME/.local/share/plasma/shells/org.kde.plasma.desktop"
DST="$OVR/contents/lockscreen"

if [ ! -d "$SYS" ]; then
    echo "ERROR: системный пакет не найден: $SYS" >&2
    exit 1
fi

echo "== matrix-lockscreen: установка =="

# 1. Сохраняем существующий сгенерированный конфиг: в нём лежат
#    настройки пользователя (шрифт, размер, кириллица и т.д.), а не
#    значения по умолчанию из репозитория. Без этого перестановка
#    сбрасывала бы настройки локскрина.
OLD_CONFIG=""
if [ -f "$DST/MatrixConfig.qml" ]; then
    OLD_CONFIG="$(mktemp)"
    cp "$DST/MatrixConfig.qml" "$OLD_CONFIG"
fi

# Свежая полная копия системного пакета (оверрайд = приоритетный пакет).
rm -rf "$OVR"
cp -r "$SYS" "$OVR"

# 2. Накладываем наши файлы.
cp "$SRC/contents/lockscreen/MatrixRain.qml" "$DST/"
if [ -n "$OLD_CONFIG" ]; then
    cp "$OLD_CONFIG" "$DST/MatrixConfig.qml"
    rm -f "$OLD_CONFIG"
else
    cp "$SRC/contents/lockscreen/MatrixConfig.qml" "$DST/"
fi

# 2a. Объявляем наш синглтон в qmldir каталога — без этого same-directory
#     резолв отдаёт имя типа, а не экземпляр синглтона (ср. PasswordSync).
echo "singleton MatrixConfig 1.0 MatrixConfig.qml" >> "$DST/qmldir"

# 3. Патчим LockScreenUi.qml.
#    3a. MatrixRain первым ребёнком корневого Item (нижний слой стекинга).
sed -i '/^Item {$/a\    MatrixRain { anchors.fill: parent }' "$DST/LockScreenUi.qml"
#    3b. Прячем обои (их рисует WallpaperFader) — фон заменяет дождь.
sed -i 's/^\([[:space:]]*\)WallpaperFader {$/\1WallpaperFader { visible: false/' "$DST/LockScreenUi.qml"
#    3c. Прячем часы локскрина и их тень: экран остаётся «чистым» дождём,
#    как в оригинальном скринсейвере (время по-прежнему видно на рабочем
#    столе после разблокировки).
sed -i 's/^\([[:space:]]*\)visible: y > 0 && config.alwaysShowClock$/\1visible: false/' "$DST/LockScreenUi.qml"
sed -i 's/^\([[:space:]]*\)visible: !lockScreenUi.softwareRendering && config.alwaysShowClock$/\1visible: false/' "$DST/LockScreenUi.qml"

echo "Установлено: $OVR"
echo "Настройки: приложение matrix-settings (меню приложений)."
echo "Проверка: заблокируйте экран (Meta+L)."