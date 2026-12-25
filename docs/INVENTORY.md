# What is inside, and what it touches: Oriel 1.0.0-rc7

Everything the packages contain, everything Oriel reads, writes or downloads on your computer, and everything that was fetched to make this release. If you find something that is not here, it is a mistake in this page.

## 1. On your computer

### Where it is installed

| Package | Goes to | Needs an administrator |
|---|---|---|
| `Oriel-…-windows-x64-setup.exe` | `%LOCALAPPDATA%\Programs\Oriel` (or the folder you choose), a Start-menu entry, *Installed apps* | no |
| `oriel_…_amd64.deb` | `/opt/oriel`, the command `oriel`, a menu entry | yes, as for every .deb |
| `Oriel-…-x86_64.AppImage` | nowhere: it runs from the file | no |

No service, no driver, nothing that starts by itself.

### What it writes

Oriel's own folder is `~/.local/share/Oriel` on Linux and `%APPDATA%\Oriel` on Windows (*Preferences* has a button that shows it). It is the same whichever package you use, so your settings and library stay when you change to another version.

| What | Where in it | When |
|---|---|---|
| Settings and the recent projects | `settings.json` | always |
| Logs | `logs/` | always |
| Compiled shaders | `shader_cache/`, `vulkan/` | always; safe to delete |
| Your library: everything downloaded or added | `library/` | when you get the library, or add your own models and skies |
| Small pictures of models, materials and the online sources; search results | `cache/` | as you look at them; safe to delete |
| Render jobs: the scene as it is handed to Eevee or Cycles, the engine's progress and log (the last six) | `cache/render_jobs/` | when you render, use *Photoreal* in the view, or bake a walkthrough's light; safe to delete |
| The certificate with which a headset's browser opens a walkthrough (self-signed, made here) | `cache/web_certificate/` | the first time you show a walkthrough to a headset or a phone |
| BlendKit's Client, and your BlendKit login | `tools/blendkit/` | only when you connect to BlendKit |

Your projects are in `Documents/Oriel Projects` unless you choose another folder; a project holds its own renders, films, walkthroughs and imported files. The AppImage adds a menu entry only when you ask (`--install-shortcut`).

### What it downloads, and only when you ask

| What | From | When |
|---|---|---|
| The asset library: scanned materials, photographed skies, furniture and plants (CC0) | api.polyhaven.com, dl.polyhaven.org, cdn.polyhaven.com, ambientcg.com | *Get the library*, or single things on the *Online* page. About 700 MB for the standard library; the program says the size first |
| BlendKit's Client 1.13.6 (GPL-2.0), checked against its fingerprint; then what you search for and pick | github.com/BlenderKit; blendkit.com | *Connect to BlendKit* |
| Places, buildings and roads (ODbL); ground heights; aerial photographs | openstreetmap.org; elevation-tiles-prod on AWS; USGS and EOX | *Site context*, by address |

Nothing else goes out: no updates, no statistics, no account except the BlendKit one you may make yourself. A walkthrough you show to a headset or a phone is served by your own computer to your own network, until you stop it.

### Removing it

- Windows: *Settings > Apps > Installed apps > Oriel > Uninstall*. Then, if you like, delete `%APPDATA%\Oriel`.
- Debian, Ubuntu: `sudo apt remove oriel`. Then, if you like, `rm -r ~/.local/share/Oriel`.
- AppImage: `./Oriel-….AppImage --remove-shortcut` if you added the menu entry, then delete the file and `~/.local/share/Oriel`.

Your projects are never touched.

## 2. Inside each package

The three packages hold the same folder. The exact size and SHA-256 of each package is in the `.sha256` file beside it.

| Part | Linux | Windows | What it is |
|---|---|---|---|
| `Oriel.x86_64` / `Oriel.exe` | 74 MB | 109 MB | the program: Godot 4.7.2's official export template (on Windows with Oriel's icon and version; `Oriel.console.exe` is the same with its messages in the terminal) |
| `Oriel.pck` | 217 MB | 217 MB | Oriel itself: its scripts and shaders, interface, model library, materials, skies, and the viewer of web walkthroughs |
| `engine/` | 1.3 GB | 0.9 GB | Eevee and Cycles: Blender 5.2.6 LTS as a Python module, with its own Python; readers for IFC, Collada, 3DS and PDF; every licence in `engine/LICENSES/` |
| `tools/` | 243 MB | 244 MB | FFmpeg, Real-ESRGAN, LibreDWG, each with its licence; `oriel_assets.py` and `starter_pack.json`, which fetch the library without the program |
| `demos/` | @DEMOS@ | @DEMOS@ | four demo projects; opening one copies it into your projects folder |
| `docs/` | about 25 MB | about 25 MB | the manual (HTML and PDF) and the guides |
| `licences/` | 0.3 MB | 0.3 MB | Oriel's licence, THIRD_PARTY_NOTICES, the change log, this page, the fonts' licences |

Versions and licences:

| Part | Version | Licence |
|---|---|---|
| Oriel: program, scripts, shaders, the Blender-side scripts, manual, templates, Architecture and Event demos | 1.0.0-rc7 | MIT |
| Reading room demo: furniture, lamps, plants, trees, small things, materials, the sky | Poly Haven, December 2026 | CC0-1.0: `CREDITS.txt` in the demo names their makers |
| Godot Engine runtime | 4.7.2-stable | MIT, with its components' licences |
| Model library: 295 models, each with its licence record | as in rc2 | CC0-1.0 |
| Eight drawn material presets; six scanned surfaces (ambientCG); four photographed skies (Poly Haven) | | CC0-1.0 |
| Interiors demo: five furnished rooms by Jay-Artist and Wig42 (CC BY 3.0), SlykDrako and Mareck (CC0) | from Benedikt Bitterli's *Rendering Resources* | CC BY 3.0, CC0-1.0: `CREDITS.txt` in the demo |
| Web viewer: three.js 0.187.0, three-mesh-bvh 0.9.18 | | MIT |
| Inter 4.001; JetBrains Mono 2.304 | | OFL-1.1 |
| 169 Lucide icons | 1.67.0 | ISC, MIT |
| Blender's engines, importers and exporters (`bpy`) | 5.2.6 LTS | GPL-3.0-or-later |
| CPython (python-build-standalone) | 3.13.14 | PSF-2.0 |
| IfcOpenShell | 0.9.0.post1 | LGPL-3.0-or-later |
| Assimp (assimp-py) | 1.2.0 | BSD-3-Clause, MIT |
| PDFium (pypdfium2) | 5.16.0 | BSD-3-Clause, Apache-2.0 |
| numpy 2.5.5, zstandard 0.26.0, requests 2.34.2, urllib3 2.8.1, idna 3.22, certifi 2026.11.20, charset-normalizer 3.5.3, attrs 26.1.0, cattrs 26.2.1, typing_extensions 4.16.0 | as listed | BSD-3-Clause, Apache-2.0, MIT, MPL-2.0, PSF-2.0 |
| Microsoft Visual C++ runtime (Windows only) | 14.51.36231 | Microsoft's redistribution terms |
| FFmpeg (BtbN's GPL build) | n8.1.3-1018-g945159fc5b | GPL-3.0-or-later |
| Real-ESRGAN (ncnn-vulkan) with the model realesrgan-x4plus | 0.2.5.0 | BSD-3-Clause |
| LibreDWG's `dwg2dxf` | 0.15 | GPL-3.0-or-later |
| AppImage type 2 runtime (AppImage only) | continuous build | MIT |

Each program in `engine/` and `tools/` runs as a separate process; Oriel's own code links to none of them. Where the source of each is: [THIRD_PARTY_NOTICES.md](../THIRD_PARTY_NOTICES.md).

## 3. Fetched to make this release

On the build machine, never on yours. The build scripts name every file and check it.

| What | From | SHA-256 |
|---|---|---|
| FFmpeg, Linux: `ffmpeg-n8.1.3-1018-g945159fc5b-linux64-gpl-8.1.tar.xz` | github.com/BtbN/FFmpeg-Builds, autobuild-2026-11-30-12-45 | `3bd3f0fbc19de29dc1ab395ca8539cd4f202d6a95be6a7ff7a8e2ddb966f92da` |
| FFmpeg, Windows: `ffmpeg-n8.1.3-1018-g945159fc5b-win64-gpl-8.1.zip` | the same | `69f58130894c67902d03a475cc3faec8ed621118f803b32a954d430035762264` |
| Real-ESRGAN, Linux: `realesrgan-ncnn-vulkan-20220424-ubuntu.zip` | github.com/xinntao/Real-ESRGAN, v0.2.5.0 | `e5aa6eb131234b87c0c51f82b89390f5e3e642b7b70f2b9bbe95b6a285a40c96` |
| Real-ESRGAN, Windows: `realesrgan-ncnn-vulkan-20220424-windows.zip` | the same | `abc02804e17982a3be33675e4d471e91ea374e65b70167abc09e31acb412802d` |
| LibreDWG, source (built here for Linux): `libredwg-0.15.tar.xz` | github.com/LibreDWG/libredwg, 0.15 | `fa24ad4798fcb68ac3432bc6658f037a58d094bde764fa2ca32d86a25266b48d` |
| LibreDWG, Windows: `libredwg-0.15-win64.zip` | the same | `d1470a554df855d6adc6423e6e6dc564ff1ac64506d552c34816ce6b454e23da` |
| Blender: `bpy-5.2.6-cp313-cp313-manylinux_2_28_x86_64.whl` | PyPI, by uv, which checks PyPI's fingerprints | `8b84fe817b768d90c6065fdb89d6010807e50094b90d6ced3cb863b9567f7cbf` |
| Blender: `bpy-5.2.6-cp313-cp313-win_amd64.whl` | the same | `347073d1b52e2103d699334912a03c9bbe5f3eb8543096d89ade308d4e6eeda4` |
| IfcOpenShell 0.9.0.post1, Linux and Windows | the same | `c4dd9b3a8aa8a4e61787e841698bbdd1d7509a4fda10153390bdc136334c8bcc`, `04ba0f0eaf956cc9accf5e3f9ade3427ec9c6728350b5bbc2cab417273cf7b78` |
| assimp-py 1.2.0, Linux and Windows | the same | `f5fd4bac4559f3853ef4914f8c10b682b8adb2212820f462eeddd82e6ec2e119`, `d043e1b4ef1d2ed5ffab8fb34e66119063eff6abe4289efd408ec5462ba0be78` |
| pypdfium2 5.16.0, Linux and Windows | the same | `0e3db86fab2a61f32fee081bad893fd7935bf2ff48f1dadd4d38d53d27058e75`, `20b6c37a2e88c2f8a446f4c64fa782fb55851202026bff743583be7ea7be47dc` |
| msvc-runtime 14.51.36231 (Windows) | the same | `f3c3ac4f733a774f6ae209567e533bfde6f72dc1c10977733bfe09ce01e5b624` |
| The other Python packages listed above | the same | PyPI's |
| CPython 3.13.14, Linux and Windows builds | github.com/astral-sh/python-build-standalone, by uv | checked by uv |
| Godot 4.7.2, the editor and its export templates | github.com/godotengine/godot-builds, 4.7.2-stable | |
| Inter 4.001 | github.com/rsms/inter | |
| appimagetool and the type 2 runtime | github.com/AppImage, continuous builds | |

From earlier releases, unchanged: JetBrains Mono 2.304, Lucide 1.67.0, three.js 0.187.0 and three-mesh-bvh 0.9.18 (npm, `tools/web_viewer/package-lock.json`), the five rooms, four skies and six surfaces of the Interiors demo (`tools/fetch_demo_assets.sh` has each address and SHA-256), and the 295 models ([ASSET_LICENSING.md](ASSET_LICENSING.md)).

**Used to build and test, and not shipped:** uv, gcc and make (LibreDWG), NSIS 3.09 (the Windows installer), 7-Zip, lintian, desktop-file-utils and AppStream's checker, pefile, ImageMagick, pandoc and Chromium through Playwright (the manual, the web viewer's tests), esbuild, glTF-Transform, IWER (a stand-in headset for the web walkthrough), Monado (a stand-in OpenXR headset), Xvfb, and Mesa's software Vulkan and OpenGL.

**The build machine:** a cloud workspace with Ubuntu 24.04, two processor cores, 8 GB of memory and no graphics card. Its network does not reach polyhaven.com, ambientcg.com or OpenStreetMap, so those downloads were tested against stand-ins on the same machine.
