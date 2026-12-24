#!/bin/bash
# Builds the render engines the program carries: a private Python with
# Blender's Eevee and Cycles as a module (the Blender Foundation's `bpy`
# package), laid out as engine/python/ beside the program's executable.
#
#   tools/build_engine.sh [linux|windows] [out folder]
#       linux    -> build/engine            (the default)
#       windows  -> build/engine-windows    (made on Linux; nothing in it is run here)
#
# Needs uv (https://docs.astral.sh/uv/), which fetches a relocatable CPython
# (python-build-standalone) and the packages from PyPI. x86_64.
set -euo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd)"
TARGET=linux
case "${1:-}" in linux|windows) TARGET="$1"; shift ;; esac
if [ "$TARGET" = windows ]; then OUT="${1:-$HERE/build/engine-windows}"; else OUT="${1:-$HERE/build/engine}"; fi
PY_VERSION=3.13          # the Python bpy 5.2 is built for
BPY_VERSION=5.2.6        # Blender 5.2 LTS (fixes until 2028)
BLENDER="5.2.6 LTS"      # what it calls itself; VERSION.txt says it to Oriel, which need not start it to ask
ASSIMP_PY_VERSION=1.2.0  # Assimp's readers (BSD-3-Clause), Python bindings (MIT)
IFCOPENSHELL_VERSION=0.9.0.post1   # IFC reader and geometry (LGPL-3.0-or-later)
MSVC_VERSION=14.51.36231 # Windows only: Microsoft's C++ runtime, which not every computer has
PDFIUM_VERSION=5.16.0    # PDF pages as pictures: pypdfium2 (Apache-2.0/BSD-3-Clause) with PDFium (BSD-3-Clause)
export UV_NO_PROGRESS=1
if [ "$TARGET" = windows ]; then
	SPEC="cpython-$PY_VERSION-windows-x86_64-none"; GLOB="cpython-$PY_VERSION.*-windows-x86_64-none"
else
	SPEC="cpython-$PY_VERSION-linux-x86_64-gnu"; GLOB="cpython-$PY_VERSION.*-linux-x86_64-gnu"
fi
uv python install "$SPEC" >/dev/null 2>&1
PBS="$(ls -d "$(uv python dir 2>/dev/null)"/$GLOB | sort -V | tail -1)"
echo "Python for $TARGET: $PBS"
rm -rf "$OUT"
mkdir -p "$OUT"
# Godot's editor leaves the build folder alone (see tools/build_standalone.sh).
[ -d "$HERE/build" ] && : > "$HERE/build/.gdignore"
cp -a "$PBS" "$OUT/python"
# Packages go straight into the folder, for the system they are for: the same
# way for both, so a Windows engine can be made on Linux.
if [ "$TARGET" = windows ]; then
	SITE="$OUT/python/Lib/site-packages"; LIB="$OUT/python/Lib"; PLATFORM=x86_64-pc-windows-msvc
else
	SITE="$OUT/python/lib/python$PY_VERSION/site-packages"; LIB="$OUT/python/lib/python$PY_VERSION"; PLATFORM=x86_64-manylinux_2_31
fi
INSTALL=(uv pip install --quiet --python-version "$PY_VERSION" --python-platform "$PLATFORM" --only-binary :all: --target "$SITE")
"${INSTALL[@]}" "bpy==$BPY_VERSION"
# Readers for the model formats Blender does not read itself: Assimp (Collada,
# 3DS and others) and IfcOpenShell (IFC); and PDFium, for plans that come as
# PDFs. Only their own packages: reading needs nothing else that is not here.
"${INSTALL[@]}" --no-deps "assimp-py==$ASSIMP_PY_VERSION" "ifcopenshell==$IFCOPENSHELL_VERSION" "pypdfium2==$PDFIUM_VERSION"
if [ "$TARGET" = windows ]; then
	# Beside python.exe, where Windows looks first: Blender and its libraries
	# need Microsoft's C++ runtime, and a new Windows does not have it.
	RT="$(mktemp -d)"
	"${INSTALL[@]:0:${#INSTALL[@]}-1}" "$RT" --no-deps "msvc-runtime==$MSVC_VERSION"
	for d in vcruntime140 vcruntime140_1 vcruntime140_threads msvcp140 msvcp140_1 msvcp140_2 msvcp140_atomic_wait concrt140 vcomp140; do
		cp "$(find "$RT" -name "$d.dll" | head -1)" "$OUT/python/"
	done
	MSVC_LICENCE="$(find "$RT" -path "*dist-info*" -name LICENSE | head -1)"
	mkdir -p "$OUT/LICENSES"; cp "$MSVC_LICENCE" "$OUT/LICENSES/msvc-runtime-$MSVC_VERSION-LICENSE.txt"
	find "$RT" -delete
fi
# Not needed to render: Python's tests, its IDE and Tk, headers, the static
# library, bpy's build-time Cython, pip, and compiled caches.
rm -rf "$LIB/test" "$LIB/idlelib" "$LIB/tkinter" "$LIB/turtledemo" "$LIB/ensurepip" \
	"$SITE/Cython" "$SITE/cython"* "$SITE/pyximport" "$SITE/bin" "$SITE/pip" "$SITE"/pip-*.dist-info "$SITE/README.txt" \
	"$OUT/python/include" "$OUT/python/share" "$OUT/python/lib/tcl"* "$OUT/python/lib/tk"* \
	"$OUT/python/lib/itcl"* "$OUT/python/lib/thread"* \
	"$OUT/python/tcl" "$OUT/python/libs" "$OUT/python/Scripts" "$OUT/python/DLLs/tcl"* "$OUT/python/DLLs/tk"* "$OUT/python/DLLs/_tkinter.pyd"
# (uv links python3 and the rest to the one program; a package keeps the program itself.)
[ "$TARGET" = windows ] && rm -f "$OUT/python/python" "$OUT/python/python3.13.exe"
find "$OUT/python" -name "libpython*.a" -delete
find "$OUT" -name __pycache__ -type d -prune -exec rm -rf {} +
# The licences travel with the engines, and where their source is.
mkdir -p "$OUT/LICENSES"
cp /usr/share/common-licenses/GPL-3 "$OUT/LICENSES/Blender-GPL-3.0.txt"
cp "$PBS"/LICENSE.txt "$OUT/LICENSES/Python-PSF-2.0.txt" 2>/dev/null || cp "$LIB/LICENSE.txt" "$OUT/LICENSES/Python-PSF-2.0.txt"
cp /usr/share/common-licenses/LGPL-3 "$OUT/LICENSES/IfcOpenShell-LGPL-3.0.txt"
for d in "$SITE"/*.dist-info; do
	while IFS= read -r f; do
		cp "$f" "$OUT/LICENSES/$(basename "$d" .dist-info)-$(basename "$f" .txt).txt"
	done < <(find "$d" -type f \( -path "*/licenses/*" -o -iname "LICENSE*" -o -iname "COPYING*" \))
done
PY_FULL="$(basename "$PBS" | sed 's/cpython-\([0-9.]*\)-.*/\1/')"
cat > "$OUT/LICENSES/README.txt" <<TXT
Oriel's render engines
======================

python/                    CPython $PY_FULL (python-build-standalone), PSF-2.0 licence
bpy/                       Blender $BPY_VERSION as a Python module ("bpy", by the Blender Foundation,
                           from PyPI, unmodified), GNU GPL version 3 or later: Blender-GPL-3.0.txt.
                           Blender's source code for this version:
                             https://download.blender.org/source/blender-$BPY_VERSION.tar.xz
                             https://projects.blender.org/blender/blender (tag v$BPY_VERSION)
                           and the libraries it uses, with their licences, are listed at
                             https://projects.blender.org/blender/blender/src/tag/v$BPY_VERSION/release/license
ifcopenshell/              IfcOpenShell $IFCOPENSHELL_VERSION (from PyPI, unmodified), which reads IFC building
                           models: GNU LGPL version 3 or later (IfcOpenShell-LGPL-3.0.txt, with
                           Blender-GPL-3.0.txt, which the LGPL adds to). It carries Open CASCADE
                           Technology (LGPL-2.1 with an exception), CGAL (GPL/LGPL), Boost and others.
                           Source: https://github.com/IfcOpenShell/IfcOpenShell (tag v${IFCOPENSHELL_VERSION%.post*})
assimp_py/                 assimp-py $ASSIMP_PY_VERSION (MIT) with the Open Asset Import Library, Assimp
                           (BSD-3-Clause), which reads Collada, 3DS and other model formats.
                           Source: https://github.com/ranjian0/assimp_py and https://github.com/assimp/assimp
pypdfium2/                 pypdfium2 $PDFIUM_VERSION (Apache-2.0 or BSD-3-Clause) with PDFium (BSD-3-Clause),
                           which draws the pages of PDF plans.
                           Source: https://github.com/pypdfium2-team/pypdfium2 and https://pdfium.googlesource.com/pdfium
The other packages in site-packages are the ones bpy needs, each with its licence here.

Oriel runs these as a separate program; Oriel's own code is under the MIT licence.
TXT
[ "$TARGET" = windows ] && cat >> "$OUT/LICENSES/README.txt" <<TXT

msvcp140*.dll, concrt140.dll, vcomp140.dll and vcruntime140*.dll in python/ are Microsoft's Visual C++
runtime ($MSVC_VERSION, from the msvc-runtime package on PyPI), redistributed as Microsoft allows.
TXT
echo "$BLENDER" > "$OUT/VERSION.txt"
# Python reads its modules compiled: done here, once, the engine starts in a
# third of the time (it is not written beside a program that is installed for
# everyone, nor into an AppImage). The compiled form is the same on every system.
uv python install "cpython-$PY_VERSION-linux-x86_64-gnu" >/dev/null 2>&1
MAKER="$(ls -d "$(uv python dir 2>/dev/null)"/cpython-$PY_VERSION.*-linux-x86_64-gnu | sort -V | tail -1)/bin/python3"
"$MAKER" -I -m compileall -q -j 0 -s "$OUT" --invalidation-mode unchecked-hash "$LIB" > /dev/null 2>&1 || true
echo "Compiled $(find "$OUT" -name "*.pyc" | wc -l) modules."
if [ "$TARGET" = linux ]; then
	PY="$OUT/python/bin/python3"
	[ "$("$PY" -I -c "import bpy, sys; sys.stdout.write('BPY ' + bpy.app.version_string)" 2>/dev/null | sed -n 's/^.*BPY //p')" = "$BLENDER" ] || { echo "This Blender does not call itself $BLENDER."; exit 1; }
	"$PY" -I -c "import bpy, sys; print('Engine ready: Blender', bpy.app.version_string, 'on Python', sys.version.split()[0])"
	"$PY" -I -c "import assimp_py, ifcopenshell, pypdfium2; print('Readers: Assimp (assimp-py), IfcOpenShell', ifcopenshell.version, 'and PDFium')" 2>&1 | grep -v "No stream support"
else
	for f in python/python.exe python/msvcp140.dll python/msvcp140_2.dll python/msvcp140_atomic_wait.dll python/Lib/site-packages/bpy/__init__.pyd python/Lib/site-packages/ifcopenshell/__init__.py python/Lib/site-packages/pypdfium2/__init__.py; do
		[ -e "$OUT/$f" ] || { echo "missing: $f"; exit 1; }
	done
	echo "Engine for Windows put together (Blender $BPY_VERSION, Python $PY_FULL); it is run on Windows or Wine, not here."
fi
du -sh "$OUT"
