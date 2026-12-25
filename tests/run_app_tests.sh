#!/bin/bash
# Tests of the standalone application: headless unit checks of its core (services,
# host layer, scenes, projects, the Genesis panel), then a scripted tour of the
# whole program from its main scene (app/smoke.gd). No editor, no GPU.
set -u
HERE="$(cd "$(dirname "$0")/.." && pwd)"
[ -f "$HERE/tests/local.env" ] && . "$HERE/tests/local.env"
GODOT="${GODOT:-godot}"
# The built Eevee and Cycles engine, when it has been built (tools/build_engine.sh).
[ -x "$HERE/build/engine/python/bin/python3" ] && export ORIEL_ENGINE="${ORIEL_ENGINE:-$HERE/build/engine/python/bin/python3}"
# The programs that come with Oriel, when they have been fetched (tools/build_tools.sh).
[ -d "$HERE/build/tools" ] && export ORIEL_TOOLS="${ORIEL_TOOLS:-$HERE/build/tools}"
TMP="$(mktemp -d)"
# A profile of their own: nothing of yours is read or changed, and nothing is left over from the last time.
PROFILE="$(mktemp -d)"
export XDG_DATA_HOME="$PROFILE/data" XDG_CONFIG_HOME="$PROFILE/config" XDG_CACHE_HOME="$PROFILE/cache"
cp -r "$HERE/project.godot" "$HERE/addons" "$HERE/app" "$TMP/"
[ -f "$HERE/LICENSE" ] && cp "$HERE/LICENSE" "$TMP/"
mkdir -p "$TMP/tests" && cp -r "$HERE/tests/app" "$TMP/tests/"
# Some checks use the shipped asset library; link it rather than copy 140 MB.
for d in genesis_assets genesis_data; do [ -d "$HERE/$d" ] && ln -s "$HERE/$d" "$TMP/$d"; done
# What this checkout has imported already need not be done again (minutes, for the library).
[ -d "$HERE/.godot/imported" ] && cp -a "$HERE/.godot" "$TMP/.godot"
"$GODOT" --headless --path "$TMP" --import > "$TMP/import.txt" 2>&1
# Waits until the stand-in server at port $1 answers.
up() { for _ in $(seq 1 100); do curl -s -o /dev/null --max-time 2 "http://127.0.0.1:$1/" && return; sleep 0.2; done; echo "the stand-in server does not answer"; }
timeout 240 "$GODOT" --headless --path "$TMP" -s res://tests/app/app_tests.gd > "$TMP/log.txt" 2>&1
code=$?
grep -E "APP_TEST|SCRIPT ERROR|Parse Error" "$TMP/log.txt"
echo "unit tests exit $code"
timeout 240 "$GODOT" --headless --path "$TMP" -s res://tests/app/editor_tests.gd > "$TMP/edit.txt" 2>&1
edit=$?
grep -E "EDIT_TEST|SCRIPT ERROR|Parse Error" "$TMP/edit.txt"
echo "editor tests exit $edit"
[ $edit -ne 0 ] && tail -25 "$TMP/edit.txt"
timeout 240 "$GODOT" --headless --path "$TMP" -s res://tests/app/project_tests.gd > "$TMP/proj.txt" 2>&1
proj=$?
grep -E "PROJECT_TEST|SCRIPT ERROR|Parse Error" "$TMP/proj.txt"
echo "project tests exit $proj"
[ $proj -ne 0 ] && tail -25 "$TMP/proj.txt"
timeout 240 "$GODOT" --headless --path "$TMP" -s res://tests/app/modules_tests.gd > "$TMP/mod.txt" 2>&1
mod=$?
grep -E "MODULE_TEST|SCRIPT ERROR|Parse Error" "$TMP/mod.txt"
echo "module tests exit $mod"
[ $mod -ne 0 ] && tail -25 "$TMP/mod.txt"
# The online library, against a local stand-in for Poly Haven.
PORT=$((20000 + RANDOM % 20000))
python3 "$HERE/tests/make_online_fixtures.py" "$TMP/mock" $PORT > /dev/null
python3 "$HERE/tests/mock_server.py" "$TMP/mock" $PORT > /dev/null 2>&1 &
MOCK=$!
up $PORT
ORIEL_STARTER_PACK="$HERE/tests/fixtures/starter_pack.json" ORIEL_POLYHAVEN_API=http://127.0.0.1:$PORT/ph ORIEL_POLYHAVEN_THUMBS=http://127.0.0.1:$PORT/files \
	timeout 240 "$GODOT" --headless --path "$TMP" -s res://tests/app/online_tests.gd > "$TMP/online.txt" 2>&1
online=$?
kill $MOCK 2>/dev/null
grep -E "ONLINE_TEST|SCRIPT ERROR|Parse Error" "$TMP/online.txt"
echo "online tests exit $online"
[ $online -ne 0 ] && tail -25 "$TMP/online.txt"
# The whole library in one click, against stand-ins for both of its sources.
PORT=$((20000 + RANDOM % 20000))
python3 "$HERE/tests/make_online_fixtures.py" "$TMP/mock2" $PORT many > /dev/null
python3 "$HERE/tests/mock_server.py" "$TMP/mock2" $PORT 0.15 > /dev/null 2>&1 &
MOCK=$!
up $PORT
ORIEL_STARTER_PACK="$HERE/tests/fixtures/starter_pack.json" ORIEL_POLYHAVEN_API=http://127.0.0.1:$PORT/ph ORIEL_POLYHAVEN_THUMBS=http://127.0.0.1:$PORT/files ORIEL_AMBIENTCG_API=http://127.0.0.1:$PORT/acg/assets \
	timeout 300 "$GODOT" --headless --path "$TMP" -s res://tests/app/library_tests.gd > "$TMP/library.txt" 2>&1
library=$?
kill $MOCK 2>/dev/null
grep -E "LIBRARY_TEST|SCRIPT ERROR|Parse Error" "$TMP/library.txt"
echo "library tests exit $library"
[ $library -ne 0 ] && tail -25 "$TMP/library.txt"
# The interface: colours, menus, steps, templates, moods, exhibits, first steps, search, layout.
timeout 300 "$GODOT" --headless --path "$TMP" -- --script "$TMP/tests/app/interface_tests.gd" > "$TMP/interface.txt" 2>&1
interface=$?
grep -E "INTERFACE_TEST|SCRIPT ERROR|Parse Error" "$TMP/interface.txt"
echo "interface tests exit $interface"
[ $interface -ne 0 ] && tail -25 "$TMP/interface.txt"
timeout 200 "$GODOT" --headless --path "$TMP" -- --smoke > "$TMP/smoke.txt" 2>&1
smoke=$?
grep -E "GENESIS_SMOKE|SCRIPT ERROR|Parse Error" "$TMP/smoke.txt"
echo "smoke exit $smoke"
[ $smoke -ne 0 ] && tail -25 "$TMP/smoke.txt"
[ $code -ne 0 ] && tail -25 "$TMP/log.txt"
rm -rf "$TMP" "$PROFILE"
[ $code -eq 0 ] && [ $edit -eq 0 ] && [ $proj -eq 0 ] && [ $mod -eq 0 ] && [ $online -eq 0 ] && [ $library -eq 0 ] && [ $interface -eq 0 ] && [ $smoke -eq 0 ]
