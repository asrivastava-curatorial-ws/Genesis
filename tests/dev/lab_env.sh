# Where the lab works; read by the lab scripts.
#   ORIEL_BIN    the built program (or an AppImage) to test; without it, the source is run with Godot
#   GODOT        Godot 4.7.2, for the source (or in tests/local.env)
#   LAB_OUT      where the pictures and results go (build/lab)
#   ORIEL_DEMOS  the demo projects, for the walkthrough (those of the last AppImage)
G="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
[ -f "$G/tests/local.env" ] && . "$G/tests/local.env"
GODOT="${GODOT:-godot}"
S="${LAB_OUT:-$G/build/lab}"
DEMOS="${ORIEL_DEMOS:-$G/build/AppDir/usr/lib/oriel/demos}"
LAB=$S/source; [ -n "${ORIEL_BIN:-}" ] && LAB=$S/built
mkdir -p "$LAB"
if [ -n "${ORIEL_BIN:-}" ]; then
	unset ORIEL_ENGINE
	RUN=("$ORIEL_BIN")
else
	export ORIEL_ENGINE="$G/build/engine/python/bin/python3"
	RUN=("$GODOT" --path "$G")
fi
