#!/bin/bash
# Fetches the free programs that come with Oriel, so that nothing else has to
# be installed: FFmpeg (films, live video), Real-ESRGAN (making pictures
# larger) and LibreDWG's dwg2dxf (DWG drawings).
#
#   tools/build_tools.sh [linux|windows] [out folder]
#       linux    -> build/tools            (the default)
#       windows  -> build/tools-windows    (made on Linux; nothing in it is run here)
#
# Every download is checked against the fingerprint written here. LibreDWG
# gives no Linux program, so it is built from its source (gcc, make; four
# minutes or so); DOWNLOADS says where the downloads are kept between builds.
set -euo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd)"
TARGET=linux
case "${1:-}" in linux|windows) TARGET="$1"; shift ;; esac
if [ "$TARGET" = windows ]; then OUT="${1:-$HERE/build/tools-windows}"; else OUT="${1:-$HERE/build/tools}"; fi
DOWNLOADS="${DOWNLOADS:-$HERE/build/downloads}"
mkdir -p "$DOWNLOADS" "$HERE/build"
: > "$HERE/build/.gdignore"

FFMPEG_RELEASE=https://github.com/BtbN/FFmpeg-Builds/releases/download/autobuild-2026-11-30-12-45
FFMPEG_LINUX=ffmpeg-n8.1.3-1018-g945159fc5b-linux64-gpl-8.1.tar.xz
FFMPEG_LINUX_SHA=3bd3f0fbc19de29dc1ab395ca8539cd4f202d6a95be6a7ff7a8e2ddb966f92da
FFMPEG_WINDOWS=ffmpeg-n8.1.3-1018-g945159fc5b-win64-gpl-8.1.zip
FFMPEG_WINDOWS_SHA=69f58130894c67902d03a475cc3faec8ed621118f803b32a954d430035762264
ESRGAN_RELEASE=https://github.com/xinntao/Real-ESRGAN/releases/download/v0.2.5.0
ESRGAN_LINUX=realesrgan-ncnn-vulkan-20220424-ubuntu.zip
ESRGAN_LINUX_SHA=e5aa6eb131234b87c0c51f82b89390f5e3e642b7b70f2b9bbe95b6a285a40c96
ESRGAN_WINDOWS=realesrgan-ncnn-vulkan-20220424-windows.zip
ESRGAN_WINDOWS_SHA=abc02804e17982a3be33675e4d471e91ea374e65b70167abc09e31acb412802d
DWG_VERSION=0.15
DWG_RELEASE=https://github.com/LibreDWG/libredwg/releases/download/$DWG_VERSION
DWG_LINUX=libredwg-$DWG_VERSION.tar.xz
DWG_LINUX_SHA=fa24ad4798fcb68ac3432bc6658f037a58d094bde764fa2ca32d86a25266b48d
DWG_WINDOWS=libredwg-$DWG_VERSION-win64.zip
DWG_WINDOWS_SHA=d1470a554df855d6adc6423e6e6dc564ff1ac64506d552c34816ce6b454e23da

# fetch <address> <name> <sha256>
fetch() {
	local f="$DOWNLOADS/$2"
	if [ ! -f "$f" ] || ! echo "$3  $f" | sha256sum -c --quiet - 2>/dev/null; then
		echo "Fetching $2..." >&2
		curl -fsSL --retry 3 -o "$f.part" "$1/$2"
		mv "$f.part" "$f"
	fi
	echo "$3  $f" | sha256sum -c --quiet - || { echo "$2 does not match its fingerprint." >&2; exit 1; }
}

WORK="$(mktemp -d)"
trap 'find "$WORK" -mindepth 1 -delete; rmdir "$WORK"' EXIT
rm -rf "$OUT"
mkdir -p "$OUT/ffmpeg" "$OUT/realesrgan/models" "$OUT/libredwg"

# ---------------------------------------------------------------- FFmpeg
if [ "$TARGET" = windows ]; then
	fetch "$FFMPEG_RELEASE" "$FFMPEG_WINDOWS" "$FFMPEG_WINDOWS_SHA"
	unzip -q "$DOWNLOADS/$FFMPEG_WINDOWS" '*/bin/ffmpeg.exe' '*/LICENSE.txt' -d "$WORK/ff"
	cp "$WORK"/ff/*/bin/ffmpeg.exe "$OUT/ffmpeg/"
	FF_BUILD="${FFMPEG_WINDOWS%.zip}"
else
	fetch "$FFMPEG_RELEASE" "$FFMPEG_LINUX" "$FFMPEG_LINUX_SHA"
	mkdir -p "$WORK/ff"
	tar xJf "$DOWNLOADS/$FFMPEG_LINUX" -C "$WORK/ff" --wildcards '*/bin/ffmpeg' '*/LICENSE.txt'
	cp "$WORK"/ff/*/bin/ffmpeg "$OUT/ffmpeg/"
	FF_BUILD="${FFMPEG_LINUX%.tar.xz}"
fi
cp "$WORK"/ff/*/LICENSE.txt "$OUT/ffmpeg/LICENSE.txt"
cat > "$OUT/ffmpeg/README.txt" <<TXT
FFmpeg, built by github.com/BtbN/FFmpeg-Builds ($FF_BUILD), unmodified.
GNU General Public License version 3 or later: LICENSE.txt. It carries x264, x265 and other libraries.
Source: https://github.com/FFmpeg/FFmpeg (commit 945159fc5b), and the scripts and library versions of the
build: https://github.com/BtbN/FFmpeg-Builds (tag ${FFMPEG_RELEASE##*/})
Oriel runs it as a separate program.
TXT

# ----------------------------------------------------------- Real-ESRGAN
if [ "$TARGET" = windows ]; then Z="$ESRGAN_WINDOWS"; S="$ESRGAN_WINDOWS_SHA"; else Z="$ESRGAN_LINUX"; S="$ESRGAN_LINUX_SHA"; fi
fetch "$ESRGAN_RELEASE" "$Z" "$S"
unzip -q "$DOWNLOADS/$Z" -d "$WORK/esr"
cp "$WORK/esr/models/realesrgan-x4plus.bin" "$WORK/esr/models/realesrgan-x4plus.param" "$OUT/realesrgan/models/"
if [ "$TARGET" = windows ]; then
	cp "$WORK/esr/realesrgan-ncnn-vulkan.exe" "$WORK/esr/vcomp140.dll" "$OUT/realesrgan/"
else
	cp "$WORK/esr/realesrgan-ncnn-vulkan" "$OUT/realesrgan/"
	chmod +x "$OUT/realesrgan/realesrgan-ncnn-vulkan"
fi
cat > "$OUT/realesrgan/LICENSE.txt" <<'TXT'
Real-ESRGAN v0.2.5.0 (realesrgan-ncnn-vulkan, model realesrgan-x4plus), unmodified.
https://github.com/xinntao/Real-ESRGAN and https://github.com/xinntao/Real-ESRGAN-ncnn-vulkan

BSD 3-Clause License

Copyright (c) 2021, Xintao Wang
All rights reserved.

Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions are met:

1. Redistributions of source code must retain the above copyright notice, this
   list of conditions and the following disclaimer.

2. Redistributions in binary form must reproduce the above copyright notice,
   this list of conditions and the following disclaimer in the documentation
   and/or other materials provided with the distribution.

3. Neither the name of the copyright holder nor the names of its
   contributors may be used to endorse or promote products derived from
   this software without specific prior written permission.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE
FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL
DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR
SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER
CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY,
OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

It carries ncnn (BSD 3-Clause, Tencent, https://github.com/Tencent/ncnn), realsr-ncnn-vulkan (MIT, nihui),
stb and libwebp; on Windows also Microsoft's OpenMP runtime (vcomp140.dll).
TXT

# -------------------------------------------------------------- LibreDWG
if [ "$TARGET" = windows ]; then
	fetch "$DWG_RELEASE" "$DWG_WINDOWS" "$DWG_WINDOWS_SHA"
	unzip -q "$DOWNLOADS/$DWG_WINDOWS" dwg2dxf.exe libredwg-0.dll libiconv-2.dll -d "$OUT/libredwg"
	HOW="its own Windows build, unmodified; with GNU libiconv (LGPL-2.1 or later)"
else
	fetch "$DWG_RELEASE" "$DWG_LINUX" "$DWG_LINUX_SHA"
	BUILT="$DOWNLOADS/dwg2dxf-$DWG_VERSION-x86_64"
	if [ ! -x "$BUILT" ]; then
		echo "Building LibreDWG's dwg2dxf..." >&2
		tar xJf "$DOWNLOADS/$DWG_LINUX" -C "$WORK"
		( cd "$WORK/libredwg-$DWG_VERSION"
		  ./configure --disable-bindings --disable-python --disable-shared --enable-static --disable-dependency-tracking \
			--disable-werror --disable-docs CFLAGS="-O2 -w -DNDEBUG" LDFLAGS="-static"
		  make -C src -j"$(nproc)"
		  make -C programs dwg2dxf LDFLAGS="-all-static" ) > "$DOWNLOADS/libredwg_build.txt" 2>&1 || { tail -20 "$DOWNLOADS/libredwg_build.txt"; exit 1; }
		strip -o "$BUILT" "$WORK/libredwg-$DWG_VERSION/programs/dwg2dxf"
	fi
	cp "$BUILT" "$OUT/libredwg/dwg2dxf"
	HOW="built from its source, unmodified, as one self-contained program (tools/build_tools.sh)"
fi
cp /usr/share/common-licenses/GPL-3 "$OUT/libredwg/LICENSE.txt"
cat > "$OUT/libredwg/README.txt" <<TXT
dwg2dxf of GNU LibreDWG $DWG_VERSION: $HOW.
GNU General Public License version 3 or later: LICENSE.txt.
Source: $DWG_RELEASE/libredwg-$DWG_VERSION.tar.xz
Oriel runs it as a separate program.
TXT

if [ "$TARGET" = linux ]; then
	"$OUT/ffmpeg/ffmpeg" -hide_banner -version | head -1
	"$OUT/libredwg/dwg2dxf" --version
	"$OUT/realesrgan/realesrgan-ncnn-vulkan" -h 2>&1 | head -1 || true
fi
du -sh "$OUT"/* | sed 's/^/  /'
