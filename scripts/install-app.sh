#!/usr/bin/env bash
#
# matrix-lockscreen — установка приложения настроек
# matrix-settings (C++/QtQuick).
#
# Собирает app/ с префиксом ~/.local и стажирует scripts/ и contents/
# в ~/.local/share/matrix-lockscreen/ — стажировка contents/
# обязательна: scripts/install.sh берёт MatrixRain.qml/MatrixConfig.qml
# из родителя своего каталога, и включение заставки из приложения
# должно работать из установленного дерева, а не только из репозитория.
set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PREFIX="$HOME/.local"
STAGE="$PREFIX/share/matrix-lockscreen"

echo "== matrix-lockscreen: установка приложения =="

cmake -S "$SRC/app" -B "$SRC/build/app" \
    -DCMAKE_INSTALL_PREFIX="$PREFIX" \
    -DCMAKE_BUILD_TYPE=Release
cmake --build "$SRC/build/app"
cmake --install "$SRC/build/app"

# Чистка артефактов прежнего имени (matrix-plasma-lockscreen):
# иначе в меню приложений остаётся второй «Matrix Settings»
# на уже несуществующий бинарь.
rm -f "$PREFIX/share/applications/matrix-plasma-settings.desktop" \
      "$PREFIX/bin/matrix-plasma-settings"
rm -rf "$PREFIX/share/matrix-plasma-lockscreen"

rm -rf "$STAGE/scripts" "$STAGE/contents"
mkdir -p "$STAGE"
cp -r "$SRC/scripts" "$SRC/contents" "$STAGE/"
chmod +x "$STAGE/scripts"/*.sh

echo "Приложение: $PREFIX/bin/matrix-settings"
echo "Полноэкранная заставка: $PREFIX/bin/matrix-screensaver"
echo "Стажировка: $STAGE"
echo "Запуск: меню приложений -> Настройки -> Matrix Settings"
echo "Заставка по умолчанию выключена: включите её в окне приложения."
