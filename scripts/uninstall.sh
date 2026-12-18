#!/usr/bin/env bash
#
# matrix-plasma-lockscreen — удаление оверрайда.
#
set -euo pipefail

OVR="$HOME/.local/share/plasma/shells/org.kde.plasma.desktop"

echo "== matrix-plasma-lockscreen: удаление =="

if [ -d "$OVR" ]; then
    rm -rf "$OVR"
    echo "Оверрайд удалён: $OVR"
else
    echo "Оверрайд не установлен: $OVR"
fi

rm -f "$HOME/.local/bin/matrix-plasma-settings"
echo "Обёртка настроек удалена."
echo "Чтобы применить изменение, выполите перелогин или перезапуск sddm-plasma."