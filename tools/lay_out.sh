#!/bin/bash
# Lays out everything Oriel is made of in one folder, as it is on a user's
# computer. The AppImage, the .deb and the Windows installer are each this
# folder in a wrapping of their own.
#
#   tools/lay_out.sh <linux|windows> <folder> [demos folder]
#
#   Oriel.x86_64 or Oriel.exe, Oriel.pck   the program (tools/build_standalone.sh)
#   engine/    Eevee and Cycles: Blender as a Python module, with its own Python (tools/build_engine.sh)
#   tools/     FFmpeg, Real-ESRGAN, LibreDWG (tools/build_tools.sh)
#   docs/      the manual and the guides
#   demos/     the demo projects, copied out when they are opened
#   licences/  Oriel's licence, everyone else's, and what is inside (INVENTORY.md)
#
# Files are linked rather than copied where the disk allows it.
set -euo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd)"
FOR="${1:?linux or windows}"; OUT="${2:?folder}"; DEMOS="${3:-}"
B="$HERE/build"
if [ "$FOR" = windows ]; then
	PROGRAM="$B/windows/Oriel.exe"; ENGINE="$B/engine-windows"; TOOLS="$B/tools-windows"; PYTHON=python/python.exe; FFMPEG=ffmpeg/ffmpeg.exe
else
	PROGRAM="$B/linux/Oriel.x86_64"; ENGINE="$B/engine"; TOOLS="$B/tools"; PYTHON=python/bin/python3; FFMPEG=ffmpeg/ffmpeg
fi
[ -f "$PROGRAM" ] || { echo "Build the program first: tools/build_standalone.sh $FOR"; exit 1; }
[ -e "$ENGINE/$PYTHON" ] || { echo "Build the engines first: tools/build_engine.sh $FOR"; exit 1; }
[ -e "$TOOLS/$FFMPEG" ] || { echo "Fetch the tools first: tools/build_tools.sh $FOR"; exit 1; }
put() { cp -al "$1" "$2" 2>/dev/null || cp -a "$1" "$2"; }

rm -rf "$OUT"
mkdir -p "$OUT/docs" "$OUT/licences"
cp "$PROGRAM" "$(dirname "$PROGRAM")/Oriel.pck" "$OUT/"
chmod +x "$OUT/$(basename "$PROGRAM")"
# The same program with its messages in the terminal, for commands (Windows shows none of a window's).
[ "$FOR" = windows ] && cp "$B/windows/Oriel.console.exe" "$OUT/"
put "$ENGINE" "$OUT/engine"
put "$TOOLS" "$OUT/tools"
cp "$HERE"/docs/*.md "$OUT/docs/"
for f in Oriel-Manual.html Oriel-Manual.pdf; do
	[ -f "$B/manual/$f" ] && cp "$B/manual/$f" "$OUT/docs/"
done
[ -d "$HERE/docs/screenshots" ] && cp -r "$HERE/docs/screenshots" "$OUT/docs/"
if [ -n "$DEMOS" ] && [ -d "$DEMOS" ]; then
	mkdir -p "$OUT/demos"
	for d in "$DEMOS"/*/; do
		[ -f "$d/genesis.project.json" ] || continue
		cp -r "$d" "$OUT/demos/"
	done
fi
for f in README.md LICENSE THIRD_PARTY_NOTICES.md CHANGELOG.md docs/INVENTORY.md; do
	cp "$HERE/$f" "$OUT/licences/"
done
cp "$HERE/app/ui/fonts/OFL.txt" "$OUT/licences/JetBrainsMono-OFL.txt"
[ -f "$HERE/app/ui/fonts/Inter-OFL.txt" ] && cp "$HERE/app/ui/fonts/Inter-OFL.txt" "$OUT/licences/"
# The script that fetches the asset library without the program open (docs/ASSET_LIBRARY.md).
cp "$HERE/tools/oriel_assets.py" "$HERE/addons/genesis/data/starter_pack.json" "$OUT/tools/"
echo "$FOR: $(du -sh "$OUT" | cut -f1) in $OUT"
