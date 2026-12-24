#!/bin/bash
# Packs Oriel for Linux into one AppImage: build/Oriel-<version>-x86_64.AppImage
#
#   tools/build_appimage.sh [demos folder]
#
# Needs what tools/lay_out.sh needs, rsvg-convert (librsvg2-bin) for the icon,
# and two files from github.com/AppImage (MIT licence), which it fetches:
# appimagetool and the type 2 runtime. APPIMAGETOOL and APPIMAGE_RUNTIME say
# where they are when they are here already.
set -euo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd)"
DEMOS="${1:-}"
VERSION="$(sed -n 's/^const VERSION := "\(.*\)"/\1/p' "$HERE/app/core/app.gd")"
APPDIR="$HERE/build/AppDir"
OUT="$HERE/build/Oriel-$VERSION-x86_64.AppImage"
DOWNLOADS="${DOWNLOADS:-$HERE/build/downloads}"
mkdir -p "$DOWNLOADS"
TOOL="${APPIMAGETOOL:-$DOWNLOADS/appimagetool-x86_64.AppImage}"
RUNTIME="${APPIMAGE_RUNTIME:-$DOWNLOADS/runtime-x86_64}"
[ -f "$TOOL" ] || curl -fsSL --retry 3 -o "$TOOL" https://github.com/AppImage/appimagetool/releases/download/continuous/appimagetool-x86_64.AppImage
[ -f "$RUNTIME" ] || curl -fsSL --retry 3 -o "$RUNTIME" https://github.com/AppImage/type2-runtime/releases/download/continuous/runtime-x86_64
chmod +x "$TOOL"

rm -rf "$APPDIR"
LIB="$APPDIR/usr/lib/oriel"
mkdir -p "$APPDIR/usr/lib" "$APPDIR/usr/share/applications" "$APPDIR/usr/share/icons/hicolor/256x256/apps" \
	"$APPDIR/usr/share/icons/hicolor/scalable/apps" "$APPDIR/usr/share/metainfo"
"$HERE/tools/lay_out.sh" linux "$LIB" "$DEMOS"

cat > "$APPDIR/AppRun" <<'EOF'
#!/bin/sh
# Starts Oriel from inside the AppImage.
#   ./Oriel-<version>-x86_64.AppImage                    start Oriel
#   ./Oriel-<version>-x86_64.AppImage "/path/to/project" start it with a project open
#   ./Oriel-<version>-x86_64.AppImage --install-shortcut add it to the applications menu
#   ./Oriel-<version>-x86_64.AppImage --remove-shortcut  take it off the menu again
#   ./Oriel-<version>-x86_64.AppImage --get-assets ...   fetch the asset library without opening it (--get-assets --help)
HERE="$(dirname "$(readlink -f "$0")")"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
APPS="$DATA/applications"
ICONS="$DATA/icons/hicolor/256x256/apps"
case "${1:-}" in
	--install-shortcut)
		if [ -z "${APPIMAGE:-}" ]; then echo "Run this from the AppImage file itself."; exit 1; fi
		mkdir -p "$APPS" "$ICONS"
		cp "$HERE/oriel.png" "$ICONS/oriel.png"
		sed "s|^Exec=.*|Exec=\"$APPIMAGE\" %F|" "$HERE/oriel.desktop" > "$APPS/oriel.desktop"
		update-desktop-database "$APPS" >/dev/null 2>&1 || true
		echo "Added Oriel to the applications menu:"
		echo "  $APPS/oriel.desktop"
		echo "  $ICONS/oriel.png"
		echo "If you move the AppImage, run --install-shortcut again."
		exit 0 ;;
	--remove-shortcut)
		rm -f "$APPS/oriel.desktop" "$ICONS/oriel.png"
		update-desktop-database "$APPS" >/dev/null 2>&1 || true
		echo "Removed Oriel from the applications menu."
		exit 0 ;;
	--get-assets)
		shift
		exec "$HERE/usr/lib/oriel/engine/python/bin/python3" -I "$HERE/usr/lib/oriel/tools/oriel_assets.py" "$@" ;;
esac
exec "$HERE/usr/lib/oriel/Oriel.x86_64" "$@"
EOF
chmod +x "$APPDIR/AppRun"
{ cat "$HERE/packaging/oriel.desktop"; echo "X-AppImage-Version=$VERSION"; } > "$APPDIR/oriel.desktop"
cp "$APPDIR/oriel.desktop" "$APPDIR/usr/share/applications/"
rsvg-convert -w 256 -h 256 "$HERE/app/assets/icon.svg" -o "$APPDIR/oriel.png"
cp "$APPDIR/oriel.png" "$APPDIR/usr/share/icons/hicolor/256x256/apps/oriel.png"
cp "$HERE/app/assets/icon.svg" "$APPDIR/usr/share/icons/hicolor/scalable/apps/oriel.svg"
ln -sf oriel.png "$APPDIR/.DirIcon"
sed "s/@VERSION@/$VERSION/; s/@DATE@/$(date -u +%Y-%m-%d)/" "$HERE/packaging/oriel.metainfo.xml" > "$APPDIR/usr/share/metainfo/io.github.utopian_academy.oriel.metainfo.xml"

rm -f "$OUT"
# appimagetool is itself an AppImage; where FUSE is missing it unpacks itself.
ARCH=x86_64 APPIMAGE_EXTRACT_AND_RUN=1 "$TOOL" --no-appstream --runtime-file "$RUNTIME" --comp zstd "$APPDIR" "$OUT"
chmod +x "$OUT"
rm -rf "$APPDIR"
ls -la "$OUT"
# The checksum names the file alone, so `sha256sum -c` works wherever the two are saved.
(cd "$(dirname "$OUT")" && sha256sum "$(basename "$OUT")") | tee "$OUT.sha256"
