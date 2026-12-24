#!/bin/bash
# Runs a lab check:  lab.sh <check> [engines...]
#   from the source tree, with the engines of build/engine; or, with
#   ORIEL_BIN=/path/to/Oriel-<version>-x86_64.AppImage, from the built program with its own engines.
. "$(dirname "$0")/lab_env.sh"
CHECK="$1"; shift
OUT=$LAB/$CHECK
rm -rf "$OUT" "$LAB/prof_$CHECK"; mkdir -p "$OUT" "$LAB/prof_$CHECK"
# Inside a memory limit where the system lets one be set, so that a check that runs away is
# stopped rather than the machine (8 GB): 6000 MiB, or ORIEL_LAB_MIB (the large scene's Eevee
# render in software needs more: the engine alone holds 4 GB of five million triangles, beside
# the program drawing them in software too).
MIB="${ORIEL_LAB_MIB:-6000}"
CG=/sys/fs/cgroup/memory/lab$MIB
if [ -w /sys/fs/cgroup/memory ]; then
	mkdir -p "$CG" && echo $((MIB*1024*1024)) > "$CG/memory.limit_in_bytes" && echo $$ > "$CG/cgroup.procs"
fi
export XDG_DATA_HOME=$LAB/prof_$CHECK XDG_CONFIG_HOME=$LAB/prof_$CHECK ORIEL_LAB_FIXTURES=$G/tests/app/fixtures
timeout 3000 xvfb-run -a -s "-screen 0 1600x900x24" "${RUN[@]}" --resolution 1600x900 -- \
	--script "$G/tests/dev/lab.gd" "$CHECK" "$OUT" "$@" > "$OUT/log.txt" 2>&1
echo "lab $CHECK exit $?"
grep -E "^LAB|SCRIPT ERROR|Parse Error|ORIEL_SCRIPT" "$OUT/log.txt" | cut -c1-260
