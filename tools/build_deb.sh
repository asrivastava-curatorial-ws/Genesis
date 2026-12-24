#!/bin/bash
# Packs Oriel for Debian, Ubuntu and their relatives: build/oriel_<version>_amd64.deb
#
#   tools/build_deb.sh [demos folder]
#
# Needs what tools/lay_out.sh needs, dpkg-deb, and rsvg-convert (librsvg2-bin).
# Installed with `sudo apt install ./oriel_<version>_amd64.deb`, which also
# fetches the few system libraries it uses; it goes to /opt/oriel, with an
# entry in the applications menu and the command `oriel`.
set -euo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd)"
DEMOS="${1:-}"
VERSION="$(sed -n 's/^const VERSION := "\(.*\)"/\1/p' "$HERE/app/core/app.gd")"
# Debian's way of saying that a candidate comes before the release: 1.0.0~rc7.
DEB_VERSION="${VERSION/-rc/~rc}"
ROOT="$HERE/build/deb"
OUT="$HERE/build/oriel_${VERSION}_amd64.deb"
rm -rf "$ROOT"
mkdir -p "$ROOT/DEBIAN" "$ROOT/opt" "$ROOT/usr/bin" "$ROOT/usr/share/applications" "$ROOT/usr/share/icons/hicolor/256x256/apps" \
	"$ROOT/usr/share/icons/hicolor/scalable/apps" "$ROOT/usr/share/metainfo" "$ROOT/usr/share/doc/oriel"
"$HERE/tools/lay_out.sh" linux "$ROOT/opt/oriel" "$DEMOS"
sed 's|^@HERE@$|LIB=/opt/oriel|' "$HERE/packaging/oriel.sh" > "$ROOT/usr/bin/oriel"
chmod 755 "$ROOT/usr/bin/oriel"
cp "$HERE/packaging/oriel.desktop" "$ROOT/usr/share/applications/"
rsvg-convert -w 256 -h 256 "$HERE/app/assets/icon.svg" -o "$ROOT/usr/share/icons/hicolor/256x256/apps/oriel.png"
cp "$HERE/app/assets/icon.svg" "$ROOT/usr/share/icons/hicolor/scalable/apps/oriel.svg"
sed "s/@VERSION@/$VERSION/; s/@DATE@/$(date -u +%Y-%m-%d)/" "$HERE/packaging/oriel.metainfo.xml" > "$ROOT/usr/share/metainfo/io.github.utopian_academy.oriel.metainfo.xml"
cat > "$ROOT/usr/share/doc/oriel/copyright" <<EOF
Oriel is free software under the MIT licence: /opt/oriel/licences/LICENSE.
What comes with it, and under which licence each part is:
/opt/oriel/licences/THIRD_PARTY_NOTICES.md, /opt/oriel/engine/LICENSES and
the LICENSE.txt files in /opt/oriel/tools.
EOF
cat > "$ROOT/DEBIAN/control" <<EOF
Package: oriel
Version: $DEB_VERSION
Section: graphics
Priority: optional
Architecture: amd64
Maintainer: The Oriel contributors <asrivastava-curatorial-ws@users.noreply.github.com>
Installed-Size: $(du -sk "$ROOT" | cut -f1)
Depends: libc6 (>= 2.31), libstdc++6, libgcc-s1, libgomp1, libx11-6, libxext6, libxi6, libxrender1, libxfixes3, libxcursor1, libxinerama1, libxrandr2, libxkbcommon0, libsm6, libice6, libgl1, libegl1, libvulkan1, libuuid1, libbsd0, libfontconfig1
Recommends: mesa-vulkan-drivers, libpulse0, libasound2t64 | libasound2, libwayland-client0, libwayland-cursor0, libwayland-egl1, libdecor-0-0, libudev1, libdbus-1-3, xdg-utils, zenity | kdialog
Suggests: libopenxr-loader1
Homepage: https://github.com/asrivastava-curatorial-ws/Genesis
Description: Free architectural and event visualisation
 Bring in a building, set it in its site and its light, dress it with people,
 trees, furniture and exhibits, and render stills, panoramas, films and web
 walkthroughs, in real time or photoreal with Blender's Eevee and Cycles,
 which are inside. Nothing else has to be installed.
EOF
cat > "$ROOT/DEBIAN/postinst" <<'EOF'
#!/bin/sh
set -e
if [ "$1" = configure ]; then
	command -v update-desktop-database >/dev/null && update-desktop-database -q /usr/share/applications || true
	command -v gtk-update-icon-cache >/dev/null && gtk-update-icon-cache -q -t -f /usr/share/icons/hicolor || true
fi
EOF
sed 's/= configure/= remove/' "$ROOT/DEBIAN/postinst" > "$ROOT/DEBIAN/postrm"
chmod 755 "$ROOT/DEBIAN/postinst" "$ROOT/DEBIAN/postrm"
( cd "$ROOT" && find opt usr -type f -print0 | sort -z | xargs -0 md5sum > DEBIAN/md5sums )
rm -f "$OUT"
dpkg-deb --root-owner-group -Zxz -z6 --threads-max="$(nproc)" --build "$ROOT" "$OUT"
rm -rf "$ROOT"
ls -la "$OUT"
(cd "$(dirname "$OUT")" && sha256sum "$(basename "$OUT")") | tee "$OUT.sha256"
