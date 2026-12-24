#!/bin/bash
# The walkthrough on a headset: Monado's stand-in headset (no real one here), on a display of its own.
#   lab_walk_xr.sh              from the source tree
#   ORIEL_BIN=/path/to/Oriel.x86_64 lab_walk_xr.sh    the built program
# Needs Monado: sudo apt install monado-service libopenxr1-monado
. "$(dirname "$0")/lab_env.sh"
OUT=$LAB/walk_xr
command -v monado-service > /dev/null || { echo "Monado is not installed."; exit 1; }
SCREEN=:97
export DISPLAY=$SCREEN XDG_RUNTIME_DIR=$S/xr/run
mkdir -p "$S/xr/run"; chmod 700 "$S/xr/run"
# A display of its own (nothing of it may hold this script's output open).
setsid Xvfb $SCREEN -screen 0 1600x900x24 > "$S/xr/xvfb.log" 2>&1 < /dev/null &
XVFB=$!
for i in $(seq 1 40); do [ -S /tmp/.X11-unix/X${SCREEN#:} ] && break; sleep 0.25; done
rm -f "$S/xr/run/monado.pid" "$S/xr/run/monado_comp_ipc" "$S/xr/keys"
# Monado wants something on its standard input (it watches it for a key).
mkfifo "$S/xr/keys"
sleep 900 > "$S/xr/keys" &
KEYS=$!
DUMMY_ENABLE=true XRT_COMPOSITOR_FORCE_XCB=1 XRT_COMPOSITOR_XCB_FULLSCREEN=0 XRT_LOG=warn setsid monado-service > "$S/xr/monado.log" 2>&1 < "$S/xr/keys" &
MONADO=$!
for i in $(seq 1 60); do [ -S "$S/xr/run/monado_comp_ipc" ] && break; sleep 0.25; done
sleep 3
rm -rf "$OUT" "$LAB/prof_walkxr"; mkdir -p "$OUT" "$LAB/prof_walkxr"
cp -r "$DEMOS/architecture" "$OUT/project"
XR_RUNTIME_JSON=/usr/share/openxr/1/openxr_monado.json XDG_DATA_HOME=$LAB/prof_walkxr XDG_CONFIG_HOME=$LAB/prof_walkxr \
	timeout 400 "${RUN[@]}" --resolution 1280x720 --xr-mode on -- \
	--walk "$OUT/project" --vr --script "$G/tests/dev/lab.gd" walk "$OUT" vr > "$OUT/log.txt" 2>&1
echo "lab walk on a headset: exit $?"
grep -E "^LAB|SCRIPT ERROR|Parse Error|ORIEL_SCRIPT|OpenXR: Running|walking on the headset" "$OUT/log.txt" | cut -c1-260
# The stand-in headset and its display are put away again.
kill $MONADO $KEYS $XVFB 2>/dev/null
exit 0
