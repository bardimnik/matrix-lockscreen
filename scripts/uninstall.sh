#!/usr/bin/env bash
#
# matrix-lockscreen — удаление оверрайда.
#
set -euo pipefail

OVR="$HOME/.local/share/plasma/shells/org.kde.plasma.desktop"

echo "== matrix-lockscreen: удаление =="

if [ -d "$OVR" ]; then
    rm -rf "$OVR"
    echo "Оверрайд удалён: $OVR"
else
    echo "Оверрайд не установлен: $OVR"
fi

echo "Приложение matrix-settings не удаляется (это отдельное приложение)."
echo "Чтобы применить изменение, выполните перелогин или перезапуск sddm-plasma."