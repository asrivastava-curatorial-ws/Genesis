# Oriel

**Import your building. Make it beautiful.** A free, open alternative to Lumion, D5 and V-Ray for architects, exhibition makers and event designers, on Windows and Linux.

![Oriel: modes along the top, steps down the left, a large 3D view with a tray of pictures under it, and the scene on the right](docs/screenshots/02_workspace.jpg)

Bring in a building, put it in its surroundings, light it with a click, dress it with materials, plants, people, furniture and exhibits, and make stills, 360° panoramas, films, live show run-throughs, and walkthroughs that open from a link or in a headset.

- **Real-time** (Godot): what the 3D view shows, in seconds.
- **Photoreal**: Blender's **Eevee and Cycles are inside**, on your graphics card (OptiX, CUDA, HIP, oneAPI) or the processor. Blender itself is not needed.
- **Everything else is inside too**: FFmpeg for films, Real-ESRGAN to enlarge pictures, readers for PDF and DWG. Nothing else to install.
- **A library in one click**: photographed materials, skies and models from **Poly Haven** and **ambientCG** (CC0), fetched while you work; **BlendKit** with a free account.
- **For beginners**: first steps on the screen, projects that begin with a room, an exhibition hall or a stage, and a search (Ctrl+K) that finds every command and setting.

Oriel is built on the [Genesis](https://github.com/Utopian-Academy/Genesis) editor plugin by Utopian Academy (MIT), turned into a program of its own on the Godot engine: no Godot editor is needed.

> **Release candidate 1.0.0-rc7.** Made and tested on Linux without a graphics card; not yet run on Windows by its makers. See [what was not tried](docs/KNOWN_LIMITATIONS.md) and [what is new](CHANGELOG.md).

## Get it

| | File | |
|---|---|---|
| Windows 10, 11 | `Oriel-1.0.0-rc7-windows-x64-setup.exe` | run it; no administrator needed ([more](docs/INSTALLATION_WINDOWS.md)) |
| Ubuntu, Debian, Mint | `oriel_1.0.0-rc7_amd64.deb` | `sudo apt install ./oriel_1.0.0-rc7_amd64.deb` ([more](docs/INSTALLATION_LINUX.md)) |
| Any Linux | `Oriel-1.0.0-rc7-x86_64.AppImage` | `chmod +x`, then run it |

**Then [START_HERE.md](START_HERE.md)**: the first ten minutes, where things are, and a check of your computer. The whole manual is one page, `Oriel-Manual.html`, which *Help > Documentation* opens.

## What it makes

A room made of the asset library that Oriel gets for you (all CC0), rendered by Cycles inside the program: the *Reading room* demo.

![Reading room: a leather chair by the window, sun on the parquet, trees outside](docs/screenshots/demo_reading_room.jpg)

| | |
|---|---|
| ![Reading room: the coffee table](docs/screenshots/demo_reading_room_table.jpg) | ![Reading room, evening](docs/screenshots/demo_reading_room_evening.jpg) |

The Interiors demo, rendered the same way (Draft quality, on two processor cores):

| | |
|---|---|
| ![Interiors demo: the living room](docs/screenshots/demo_interiors_living_room.jpg) | ![Interiors demo: the kitchen](docs/screenshots/demo_interiors_kitchen.jpg) |
| ![Interiors demo: the bedroom](docs/screenshots/demo_interiors_bedroom.jpg) | ![Interiors demo: the bathroom](docs/screenshots/demo_interiors_bathroom.jpg) |

The rooms are by Jay-Artist and Wig42 (CC BY 3.0), SlykDrako and Mareck (CC0), from Benedikt Bitterli's *Rendering Resources*.

Two of the beginnings a new project can have, the hall with Cycles and the stage in real time:

| | |
|---|---|
| ![An exhibition hall: plinths, glass cases, panels and spotlights](docs/screenshots/template_hall.jpg) | ![A stage at night: LED wall, truss and moving heads](docs/screenshots/template_stage.jpg) |

The other demos, in real time, and the living room as a web walkthrough:

| | |
|---|---|
| ![Architecture demo, daylight](docs/screenshots/demo_architecture_day.jpg) | ![Event production demo, photo pit](docs/screenshots/demo_event_photo_pit.jpg) |
| ![The web walkthrough of the living room in a browser](docs/screenshots/11_web_walkthrough.jpg) | ![The same walkthrough in VR, both eyes, in Meta's headset emulator](docs/screenshots/14_web_vr.jpg) |

## What it does

| | |
|---|---|
| **Build** | |
| Import | GLB, glTF, FBX, OBJ, .blend, IFC, USD, Collada, 3DS, STL, PLY, Alembic, brought in again whenever the file changes; floor plans from images and PDFs at true scale; DXF and DWG drawings with their layers; real neighbourhoods from OpenStreetMap; large scenes kept light. |
| Objects | 295 CC0 models with it; **a library of realistic ones in one click, or in ready-made packs**; BlendKit; your own. Click where a thing goes, or drag it there. |
| Materials | Drag one onto a surface. Real sizes, tiles and grout, layers, weathering, true relief, glass and wax. |
| Light | Ten moods in one click; the real sun of any place and date; your own HDRI skies; volumetric clouds; rain, snow, wind, puddles, seasons. |
| Nature | Painted plants, avenues and woods from one line, terrain, water. |
| Exhibits | Plinths, glass cases, panels, kiosks, barriers; LED walls with planning reports, truss, stages, line arrays, moving heads, crowds, effects; cues, GO and live video. |
| **Photo** | Saved views, plans and sections; styles shown on your own view; one *Render* button with time estimates; before and after; ×2 enlargement; panoramas and virtual tours; passes and EXR with Cryptomatte; a light mixer; the design in a photograph of the site. |
| **Film** | Fly-throughs, people and traffic on the move, time-lapse, phasing, a timeline with keys, transitions, titles, music. |
| **Share** | Web walkthroughs with baked light, hotspots, materials to choose from and VR; a walk on the screen or a headset. |

Undo for everything, projects that move between Windows and Linux, backups, autosave and recovery.

## What's free about it

Everything. Oriel's code is MIT and the bundled models are CC0. The programs that come with it run beside it under their own licences: Blender, FFmpeg and LibreDWG (GPL 3 or later), IfcOpenShell (LGPL), Real-ESRGAN, Assimp and PDFium (BSD). OpenStreetMap data is ODbL ("© OpenStreetMap contributors"). See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) and [docs/ASSET_LICENSING.md](docs/ASSET_LICENSING.md).

## For developers

[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) and [docs/BUILDING_FROM_SOURCE.md](docs/BUILDING_FROM_SOURCE.md): all three packages are made on Linux with one script each. Tests: `bash tests/run_app_tests.sh` (no display needed).

## Credits

Genesis was created by Utopian Academy. Oriel is the standalone edition of that work, under the same MIT licence.
