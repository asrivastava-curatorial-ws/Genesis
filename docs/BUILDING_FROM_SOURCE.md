# Building from source

Everything is made on Linux (Ubuntu 24.04 here), the Windows installer too.

## What you need

```bash
sudo apt install curl unzip zip python3 python3-pil librsvg2-bin nsis gcc make pandoc xvfb
curl -LsSf https://astral.sh/uv/install.sh | sh        # uv fetches Python and Blender's module

# Godot 4.7.2 and its export templates
curl -L -o godot.zip https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_linux.x86_64.zip
unzip godot.zip -d ~/tools/godot
curl -L -o templates.tpz https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz
mkdir -p ~/.local/share/godot/export_templates/4.7.2.stable
unzip -j templates.tpz 'templates/*' -d ~/.local/share/godot/export_templates/4.7.2.stable
echo "GODOT=$HOME/tools/godot/Godot_v4.7.2-stable_linux.x86_64" | tee tests/local.env
```

## Run it and test it

```bash
$HOME/tools/godot/Godot_v4.7.2-stable_linux.x86_64 --path . --import     # once
$HOME/tools/godot/Godot_v4.7.2-stable_linux.x86_64 --path .
bash tests/run_app_tests.sh        # every suite without a display, about 7 minutes
```

## The parts

```bash
bash tools/build_engine.sh linux          # build/engine: Blender 5.2 LTS as a module, with its own Python
bash tools/build_engine.sh windows        # build/engine-windows
bash tools/build_tools.sh linux           # build/tools: FFmpeg, Real-ESRGAN, LibreDWG (built from its source)
bash tools/build_tools.sh windows         # build/tools-windows
bash tools/fetch_demo_assets.sh           # the Interiors demo's rooms, skies and surfaces (needs node, npm)
bash tools/build_standalone.sh linux windows    # build/linux, build/windows; the Linux one tests itself
ORIEL_DEMO_ROOMS=$PWD/genesis_data/external/demo_rooms ORIEL_DEMO_LIBRARY=~/.local/share/Oriel/library build/linux/Oriel.x86_64 -- --make-demos ~/oriel-demos
python3 tools/build_manual.py             # build/manual: the manual as one page
```

Every download is checked against a fingerprint. `DOWNLOADS=<folder>` keeps them between builds.

## The packages

```bash
bash tools/build_appimage.sh ~/oriel-demos             # build/Oriel-<version>-x86_64.AppImage
bash tools/build_deb.sh ~/oriel-demos                  # build/oriel_<version>_amd64.deb
bash tools/build_windows_installer.sh ~/oriel-demos    # build/Oriel-<version>-windows-x64-setup.exe
```

Each wraps the same folder, which `tools/lay_out.sh` puts together, and writes its `.sha256`. `.github/workflows/packages.yml` installs all three on GitHub's Windows and Ubuntu computers when a release is published, and runs the self-test and a check of everything inside.

The version is `VERSION` in `app/core/app.gd`; `export_presets.cfg` has it once more as four numbers, for Windows.

## Smaller things

- The icons are Lucide's: `npm pack lucide-static@1.67.0`, unpacked, then `python3 tools/make_icons.py package`.
- A picture of every page and dialog: `Oriel -- --ui-tour "<project folder>" <out folder>` (needs a display; `--only pages,dialogs` for some).
- Every library the Windows folders need, found in them or in Windows: `python3 tools/check_windows_dlls.py build/engine-windows build/tools-windows build/windows` (needs `pefile`).
- A check of everything that comes along, and of the way from a new project to a finished picture: `Oriel -- --check report.txt`. (Its folders have names in Devanagari and Kannada on purpose.)
- The viewer of web walkthroughs is kept built in the repository; `bash tools/build_web_viewer.sh` builds it again (node, npm).
- The older downloaded library (54 plant species, scanned materials): `python3 tools/setup.py`, then build again.
- The Godot editor plugin still works: open the folder in the Godot 4.7.2 editor. Its tests: `bash tests/run_all.sh` (needs a graphics card).
