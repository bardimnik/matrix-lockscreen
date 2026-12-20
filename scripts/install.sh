#!/usr/bin/env bash
#
# matrix-plasma-lockscreen — установка пакета Plasma/Shell.
#
# Устанавливает пакет org.bardimnik.matrix в
# ~/.local/share/plasma/shells/ (полная копия системного пакета
# org.kde.plasma.desktop + наши файлы) и выбирает его записью
# [Shell] ShellPackage=org.bardimnik.matrix в plasmashellrc
# (через kwriteconfig6). Гритер (kscreenlocker_greet) грузит локскрин
# по этому ключу; настройки пакета (config.qml/config.xml) появляются
# в «Системных параметрах» → «Экран входа в системе» → «Внешний вид»
# и хранятся в kscreenlockerrc [Greeter][LnF].
#
# Патч LockScreenUi.qml:
#   - вставляет MatrixRain первым ребёнком корневого Item (фон локскрина)
#     с привязками amount/density/speed/hue/random/smooth к config.*;
#   - скрывает WallpaperFader и часы локскрина.
#
set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SYS="/usr/share/plasma/shells/org.kde.plasma.desktop"
PKG_ID="org.bardimnik.matrix"
DST_ROOT="$HOME/.local/share/plasma/shells/$PKG_ID"
DST="$DST_ROOT/contents/lockscreen"

if [ ! -d "$SYS" ]; then
    echo "ERROR: системный пакет не найден: $SYS" >&2
    exit 1
fi

echo "== matrix-plasma-lockscreen: установка пакета $PKG_ID =="

# 1. Убираем legacy-оверрайд и старую обёртку настроек, если они есть.
rm -rf "$HOME/.local/share/plasma/shells/org.kde.plasma.desktop"
rm -f "$HOME/.local/bin/matrix-plasma-settings"

# 2. Свежая полная копия системного пакета (LockScreenUi.qml ссылается
#    на соседние файлы — минимальный набор не грузится).
rm -rf "$DST_ROOT"
cp -r "$SYS" "$DST_ROOT"

# 3. metadata.json под наш идентификатор. X-Plasma-APIVersion сохраняется:
#    без него гритер откатится на системный пакет (verifyPackageApi).
python3 - "$DST_ROOT/metadata.json" "$PKG_ID" <<'PY'
import json, sys
path, pkg_id = sys.argv[1], sys.argv[2]
with open(path, encoding="utf-8") as f:
    meta = json.load(f)
plugin = meta["KPlugin"]
plugin["Id"] = pkg_id
plugin["Name"] = "Matrix"
plugin["Description"] = "Matrix rain lockscreen"
# Локализованные имена/описания системного пакета к нам не относятся.
for key in list(plugin):
    if key.startswith("Name[") or key.startswith("Description["):
        del plugin[key]
plugin.setdefault("Version", "1.0")
with open(path, "w", encoding="utf-8") as f:
    json.dump(meta, f, ensure_ascii=False, indent=4)
    f.write("\n")
PY

# 4. Накладываем наши файлы поверх копии.
cp "$SRC/contents/lockscreen/MatrixRain.qml" "$DST/"
cp "$SRC/contents/lockscreen/config.qml" "$DST/"
cp "$SRC/contents/lockscreen/config.xml" "$DST/"

# 5. Патчим LockScreenUi.qml: MatrixRain первым ребёнком корневого Item,
#    со значениями из config (fallback на дефолты, если ключ отсутствует).
python3 - "$DST/LockScreenUi.qml" <<'PY'
import re, sys
path = sys.argv[1]
src = open(path, encoding="utf-8").read()
assert "MatrixRain" not in src, "MatrixRain уже вставлен"
block = (
    "    MatrixRain {\n"
    "        anchors.fill: parent\n"
    "        amount: config.amount !== undefined ? config.amount : 26\n"
    "        density: config.density !== undefined ? config.density : 30\n"
    "        speed: config.speed !== undefined ? config.speed : 6\n"
    "        hue: config.hue !== undefined ? config.hue : 85\n"
    "        random: config.random !== undefined ? config.random : false\n"
    "        smooth: config.smooth !== undefined ? config.smooth : true\n"
    "    }\n"
)
src, n = re.subn(r"^Item \{$", "Item {\n" + block.rstrip("\n"), src, count=1, flags=re.M)
assert n == 1, "не найден корневой Item {"
open(path, "w", encoding="utf-8").write(src)
PY

# 5b. Прячем обои (их рисует WallpaperFader) — фон заменяет дождь.
sed -i 's/^\([[:space:]]*\)WallpaperFader {$/\1WallpaperFader { visible: false/' "$DST/LockScreenUi.qml"
# 5c. Прячем часы локскрина и их тень: экран остаётся «чистым» дождём.
sed -i 's/^\([[:space:]]*\)visible: y > 0 && config.alwaysShowClock$/\1visible: false/' "$DST/LockScreenUi.qml"
sed -i 's/^\([[:space:]]*\)visible: !lockScreenUi.softwareRendering && config.alwaysShowClock$/\1visible: false/' "$DST/LockScreenUi.qml"

# 6. Выбираем наш пакет локскрина.
kwriteconfig6 --file plasmashellrc --group Shell --key ShellPackage "$PKG_ID"

echo "Установлено: $DST_ROOT"
echo "ShellPackage=$PKG_ID записан в plasmashellrc."
echo "Настройки: «Системные параметры» → «Экран входа в системе» → «Внешний вид»."
echo "Проверка: заблокируйте экран (Meta+L)."
