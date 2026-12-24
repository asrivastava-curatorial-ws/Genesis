#!/bin/bash
# Packs Oriel for Windows into one installer: build/Oriel-<version>-windows-x64-setup.exe
#
#   tools/build_windows_installer.sh [demos folder]
#
# Made on Linux. Needs what tools/lay_out.sh needs (for windows), makensis
# (sudo apt install nsis), rsvg-convert (librsvg2-bin) and python3 with Pillow.
set -euo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd)"
DEMOS="${1:-}"
VERSION="$(sed -n 's/^const VERSION := "\(.*\)"/\1/p' "$HERE/app/core/app.gd")"
# 1.0.0-rc7 is 1.0.0.7 to Windows, which only has numbers.
NUMBERS="$(echo "$VERSION" | sed 's/-rc/./')"; case "$NUMBERS" in *.*.*.*) ;; *) NUMBERS="$NUMBERS.0" ;; esac
W="$HERE/build/setup"
OUT="$HERE/build/Oriel-$VERSION-windows-x64-setup.exe"
rm -rf "$W"
mkdir -p "$W"
"$HERE/tools/lay_out.sh" windows "$W/Oriel" "$DEMOS"
# Windows' old limit of 260 letters to a path: the longest here must leave room for where it is installed.
LONGEST="$(cd "$W/Oriel" && find . -type f | awk '{ if (length($0) > m) m = length($0) } END { print m - 2 }')"
echo "Longest path inside: $LONGEST letters"
[ "$LONGEST" -lt 190 ] || { echo "Too long for Windows."; exit 1; }
cp "$HERE/app/assets/icon.ico" "$W/oriel.ico"
rsvg-convert -w 360 -h 360 "$HERE/app/assets/icon.svg" -o "$W/icon.png"
python3 - "$W/icon.png" "$W/side.bmp" <<'PY'
import sys
from PIL import Image
side = Image.new("RGB", (164, 314), (13, 17, 23))
icon = Image.open(sys.argv[1]).convert("RGBA").resize((96, 96), Image.LANCZOS)
side.paste(icon, (34, 60), icon)
side.save(sys.argv[2])
PY
{ cat "$HERE/LICENSE"; printf '\n\nWhat comes with Oriel runs beside it as programs of their own, under their own licences: Blender'"'"'s engines, FFmpeg and LibreDWG (GNU GPL 3 or later), IfcOpenShell (GNU LGPL 3 or later), Real-ESRGAN, Assimp and PDFium (BSD 3-Clause), and others. Their texts, and where their source code is, are in the folders licences, engine\\LICENSES and tools.\n'; } | sed 's/\r*$/\r/' > "$W/licence.txt"
KB="$(du -sk --apparent-size "$W/Oriel" | cut -f1)"
rm -f "$OUT"
makensis -V2 -DVERSION="$VERSION" -DNUMBERS="$NUMBERS" -DSOURCE="$W/Oriel" -DOUT="$OUT" -DICON="$W/oriel.ico" -DSIDE="$W/side.bmp" \
	-DLICENCE="$W/licence.txt" -DSIZE_KB="$KB" -DSIZE_GB="$(awk "BEGIN { printf \"%.1f\", $KB / 1048576 }")" "$HERE/packaging/oriel.nsi"
rm -rf "$W"
ls -la "$OUT"
(cd "$(dirname "$OUT")" && sha256sum "$(basename "$OUT")") | tee "$OUT.sha256"
