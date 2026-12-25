# Start here: Oriel 1.0.0-rc7

Oriel is free architectural, exhibition and event visualisation. It is a program of its own (no Godot editor, no Blender to install) and renders in real time, or photoreal with Blender's Eevee and Cycles, which are inside.

> **This is a release candidate, not 1.0.0.** New in rc7:
>
> - **A new interface.** A large 3D view; four modes along the top (*Build*, *Photo*, *Film*, *Share*); steps with names down the left; a tray of large pictures under the view. Brighter colours, larger words, and what is used seldom is folded away.
> - **For beginners.** *First steps* on the screen, projects that begin with a room, an exhibition hall or a stage, light in one click, *Render* as one button, and a search (Ctrl+K) that finds every command, setting and object.
> - **For your graphics card.** Oriel finds it, sets the quality to suit it, renders and denoises on it, and tells you when something is in the way.
> - **The whole asset library in one click**, fetched while you work.
> - **Windows and Linux**, each with everything inside: the engines, FFmpeg, the enlarger, and readers for PDF and DWG. There is nothing else to install.
>
> What is still open is in [docs/KNOWN_LIMITATIONS.md](docs/KNOWN_LIMITATIONS.md): most of all, this release was made and tested on a computer **without** a graphics card and **without** Windows. Everything that is inside, and everything it writes on your computer, is in [docs/INVENTORY.md](docs/INVENTORY.md).

## 1. Install it

**Windows 10 or 11.** Run `Oriel-1.0.0-rc7-windows-x64-setup.exe`. No administrator is needed. It is not code-signed, so SmartScreen may say that it does not know it: *More info > Run anyway*.

**Ubuntu, Kubuntu, Debian, Mint:**

```bash
sudo apt install ./oriel_1.0.0-rc7_amd64.deb
oriel
```

**Any other Linux** (or without installing):

```bash
chmod +x Oriel-1.0.0-rc7-x86_64.AppImage
./Oriel-1.0.0-rc7-x86_64.AppImage                      # start it
./Oriel-1.0.0-rc7-x86_64.AppImage --install-shortcut   # optional: add it to the applications menu
```

To check a download first: `sha256sum -c <file>.sha256`.

**The graphics card.** The bar along the bottom shows its name, or *No graphics card*: click it (or *Tools > Graphics Card…*). It says which card Oriel is using, for the 3D view and for each renderer, and what to do when it is not using the one you have. *Time it* renders the same small picture on the card and on the processor.

## 2. Your first ten minutes

![The start screen](docs/screenshots/01_start.jpg)

1. **Begin.** Choose a demo at the bottom of the start screen, or *New project* and one of its beginnings: *Empty site*, *Room*, *Exhibition hall* or *Stage*.
2. **Follow the First steps card** in the corner of the 3D view. It ticks each step by itself, and *Show me* lights up what to press. *Guide*, at the bottom left, brings it back.
3. **Look around.** Hold the right mouse button and move the mouse; W A S D walk meanwhile. The wheel goes nearer. **F** brings what is selected into view, **Home** everything.
4. **Put something in.** *Objects*: pick a picture from the tray, then click where it goes. **R** turns it, **Shift+click** puts down another, **Esc** stops. Or drag it from the tray.
5. **Change a surface.** *Materials*: click a wall, then a material, or drag the material onto the wall.
6. **Choose the light.** *Light*: click a mood in the tray (morning, golden hour, mist, snow, night…), then change what you like.
7. **Keep a view.** *Photo > Views > Save this view*. *Style* gives it a look.
8. **Render.** The *Render* button, top right (F12): *Quick look*, *Presentation* or *Print*. The picture opens over the 3D view, with before and after, *Enlarge* and *Save a copy*.

![The workspace: modes along the top, steps down the left, the 3D view with the tray under it, the scene and its properties on the right](docs/screenshots/02_workspace.jpg)

Everything can be undone (**Ctrl+Z**). Oriel keeps unsaved work every few minutes, and the last five saved versions.

## 3. The library

*Objects > Get more > The whole library in one click…* (also *Tools > Asset Library…*) fetches skies, photographed materials and models from Poly Haven and ambientCG, all CC0: free for any use. Choose a size from *A taste* (170 MB) to *Everything* (about 30 GB), and go on working; it can be paused, and carries on the next time too. *Standard* (1.6 GB) is what most projects want: 150 pieces of furniture, lamps, plants, trees and small things, 64 materials, 16 skies.

Without internet, or to have it all at once: **ready-made packs** on the release page, brought in with *Add a pack…*. The *Reading room* on the start screen is made of nothing else.

BlendKit's furniture and trees (a free account) are under *One thing at a time* on the same page. Your own models: *Objects > Add models of your own*. More in [docs/ASSET_LIBRARY.md](docs/ASSET_LIBRARY.md) and [docs/ONLINE_LIBRARY.md](docs/ONLINE_LIBRARY.md).

## 4. Where things are

| To do this | Go here |
|---|---|
| Bring in a building (GLB, glTF, FBX, OBJ, .blend, IFC, USD, Collada, 3DS, STL, PLY, Alembic) | *Build > Import*, or drop the file on the 3D view |
| Build on a floor plan or a DXF or DWG drawing | *Build > Import > Drawings* |
| The real streets and houses around it | *Build > Import > The real neighbourhood* |
| Plinths, glass cases, panels, kiosks, barriers | *Build > Exhibits* |
| Stages, truss, LED walls, light and sound rigs, crowds; cues and live video | *Build > Exhibits*, and its *Show* tab |
| Rain, snow, wind, puddles, seasons; the real sun of a place | *Build > Light*, in its folded sections |
| Trees, hedges, avenues, terrain, water | *Build > Nature* |
| See Eevee or Cycles in the 3D view while working | *Photoreal*, over the 3D view (F10) |
| Every render setting, 360° pictures, passes, the light mixer | *Photo > Render* |
| Put the design into a photograph of the site | *Photo > Views*, with a view selected |
| Fly-throughs with people and traffic, titles, music | *Film* |
| A walkthrough people open from a link, or in a headset | *Share* |
| Walk through it yourself, on the screen or in VR | *View > Walk Through…* (F9, Shift+F9) |
| Find anything else | **Ctrl+K**, and type what you want |

Lighter colours, higher contrast, larger words, another typeface, or every setting shown: *Edit > Preferences*.

[docs/SECTION_GUIDE.md](docs/SECTION_GUIDE.md) goes through every page. All guides are listed in [docs/USER_MANUAL.md](docs/USER_MANUAL.md), and *Help > Documentation* opens them.

What the demos' views give:

| | |
|---|---|
| ![Daylight](docs/screenshots/demo_architecture_day.jpg) | ![Night: blue hour, lights on](docs/screenshots/demo_architecture_night.jpg) |
| ![Interior](docs/screenshots/demo_architecture_interior.jpg) | ![Concert, photo pit](docs/screenshots/demo_event_photo_pit.jpg) |

## 5. Coming from rc6

Your projects, settings and library are used as they are. The pages have new places:

| rc6 | rc7 |
|---|---|
| Scene, Plans | *Build > Import* (tabs *Building* and *Drawings*) |
| Assets, Online | *Build > Objects* (tabs *My library* and *Get more*) |
| Materials | *Build > Materials* |
| Environment | *Build > Light* |
| Landscape | *Build > Nature* |
| Set, Show | *Build > Exhibits* (tabs *Pieces* and *Show*) |
| Cameras, Look, Render | *Photo > Views, Style, Render* |
| Movie | *Film* |
| Web | *Share > Walkthrough* |

## 6. Check that it works on your computer

A self-test of about 20 seconds. It makes a project in a folder of its own, fills it, saves it, opens it again and deletes it; your projects and settings are not touched. It ends with `GENESIS_SMOKE RESULT PASS`.

```bash
oriel --headless -- --smoke --expect-library                                     # the .deb
./Oriel-1.0.0-rc7-x86_64.AppImage --headless -- --smoke --expect-library         # the AppImage
```

```powershell
& "$env:LOCALAPPDATA\Programs\Oriel\Oriel.console.exe" --headless -- --smoke --expect-library   # Windows
```

The full test, with real rendering, is in six launches (a few minutes each with a graphics card):

```bash
for phase in build verify views media walk photoreal; do oriel -- --e2e $phase ~/oriel-e2e; done
cat ~/oriel-e2e/E2E_RESULTS_*.md
```

If something is wrong: *Help > About > Copy diagnostics*, and [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md).

## 7. Where Oriel keeps things

`~/.local/share/Oriel/` on Linux, `%APPDATA%\Oriel\` on Windows:

| What | In it |
|---|---|
| Settings and recent projects | `settings.json` |
| Logs (*Help > Show the Log Folder*) | `logs/` |
| Your library, and the record of what was downloaded | `library/`, `library/online/manifest.json` (the library can be moved: *Tools > Asset Library…*) |
| BlendKit's Client and login | `tools/blendkit/` |
| Render jobs, previews (safe to delete) | `cache/` |

Projects are folders, in `Oriel Projects` unless you choose: `genesis.project.json`, `scenes/`, `assets/`, `data/`, `renders/` and `backups/`. Copy or move one to any computer, Windows or Linux. See [docs/PROJECT_FORMAT.md](docs/PROJECT_FORMAT.md).

**To uninstall:** Windows: *Settings > Apps > Oriel*. Debian and Ubuntu: `sudo apt remove oriel`. The AppImage: `--remove-shortcut`, then delete the file. Your projects and the folder above stay until you delete them.

## 8. The source, the tests and building it

[docs/BUILDING_FROM_SOURCE.md](docs/BUILDING_FROM_SOURCE.md) has it all: one script for each part, and all of it is made on Linux, the Windows installer too.
