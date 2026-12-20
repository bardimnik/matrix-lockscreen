#!/usr/bin/env bash
#
# matrix-plasma-lockscreen — удаление пакета Plasma/Shell.
#
# Удаляет пакет org.bardimnik.matrix из ~/.local/share/plasma/shells/,
# ключ [Shell] ShellPackage из plasmashellrc (локскрин вернётся к
# системному org.kde.plasma.desktop) и legacy-артефакты прежней схемы
# оверрайда, если они остались.
#
set -euo pipefail

PKG_ID="org.bardimnik.matrix"
DST_ROOT="$HOME/.local/share/plasma/shells/$PKG_ID"

echo "== matrix-plasma-lockscreen: удаление =="

if [ -d "$DST_ROOT" ]; then
    rm -rf "$DST_ROOT"
    echo "Пакет удалён: $DST_ROOT"
else
    echo "Пакет не установлен: $DST_ROOT"
fi

rm -rf "$HOME/.local/share/plasma/shells/org.kde.plasma.desktop"
rm -f "$HOME/.local/bin/matrix-plasma-settings"

kwriteconfig6 --file plasmashellrc --group Shell --key ShellPackage --delete
echo "ShellPackage удалён из plasmashellrc — локскрин снова системный."
echo "Чтобы применить изменение, выполите перелогин или перезапуск sddm-plasma."
