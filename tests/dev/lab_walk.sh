#!/bin/bash
# The walkthrough on the architecture demo:  lab_walk.sh [vr]
#   from the source tree, or with ORIEL_BIN=/path/to/the AppImage from the built program.
. "$(dirname "$0")/lab_env.sh"
OUT=$LAB/walk${1:+_$1}
rm -rf "$OUT" "$LAB/prof_walk"; mkdir -p "$OUT" "$LAB/prof_walk"
cp -r "$DEMOS/architecture" "$OUT/project"
export XDG_DATA_HOME=$LAB/prof_walk XDG_CONFIG_HOME=$LAB/prof_walk
XR=""; VR=""
[ "${1:-}" = "vr" ] && XR="--xr-mode on" && VR="--vr"
timeout 600 xvfb-run -a -s "-screen 0 1600x900x24" "${RUN[@]}" --resolution 1280x720 $XR -- \
	--walk "$OUT/project" $VR --script "$G/tests/dev/lab.gd" walk "$OUT" ${1:-} > "$OUT/log.txt" 2>&1
echo "lab walk exit $?"
grep -E "^LAB|SCRIPT ERROR|Parse Error|ORIEL_SCRIPT|OpenXR|openxr" "$OUT/log.txt" | cut -c1-260
