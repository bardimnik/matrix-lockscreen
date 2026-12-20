#!/usr/bin/env bash
#
# matrix-plasma-lockscreen — установка оверрайда локскрина.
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

echo "== matrix-plasma-lockscreen: установка =="

# 1. Свежая полная копия системного пакета (оверрайд = приоритетный пакет).
rm -rf "$OVR"
cp -r "$SYS" "$OVR"

# 2. Накладываем наши файлы.
cp "$SRC/contents/lockscreen/MatrixRain.qml" "$DST/"
cp "$SRC/contents/lockscreen/MatrixConfig.qml" "$DST/"
cp "$SRC/settings/MatrixSettings.qml" "$DST/"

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

# 4. Обёртка окна настроек в ~/.local/bin.
mkdir -p "$HOME/.local/bin"
cp "$SRC/scripts/matrix-plasma-settings" "$HOME/.local/bin/matrix-plasma-settings"
chmod +x "$HOME/.local/bin/matrix-plasma-settings"

echo "Установлено: $OVR"
echo "Окно настроек: matrix-plasma-settings"
echo "Проверка: заблокируйте экран (Meta+L)."