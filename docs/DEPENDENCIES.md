# What Oriel uses

All of it comes with Oriel, in `engine/` and `tools/` beside the program. *Tools > What Oriel Uses…* shows each one and its version. One that is missing takes only its own feature with it.

| Program | For | Version here | Licence |
|---|---|---|---|
| Blender as a Python module, with Python 3.13 | Eevee and Cycles; `.blend`, USD, Alembic, STL and PLY files | 5.2.6 LTS | GPL-3.0-or-later |
| IfcOpenShell | IFC building models | 0.9.0 | LGPL-3.0-or-later |
| Assimp | Collada, 3DS and others | assimp-py 1.2.0 | BSD-3-Clause |
| PDFium | PDF pages as floor plans | pypdfium2 5.16.0 | BSD-3-Clause |
| FFmpeg | films (MP4), live video on screens | 8.1.3 | GPL-3.0-or-later |
| Real-ESRGAN | making a finished picture larger | 0.2.5.0 | BSD-3-Clause |
| LibreDWG (`dwg2dxf`) | DWG drawings, up to the 2018 format | 0.15 | GPL-3.0-or-later |

Each runs as a program of its own; Oriel itself is MIT. Their sources, and the exact builds, are named in [THIRD_PARTY_NOTICES.md](../THIRD_PARTY_NOTICES.md) and beside each of them.

Three more it can use, if you like:

| Program | For | Get it |
|---|---|---|
| ODA File Converter | reads more of the newest DWG files than LibreDWG; used instead when it is installed | opendesign.com (free, not open source) |
| Your own Blender | for `.blend` files, instead of the engine inside | blender.org; set its place in *Preferences* |
| An OpenXR runtime | walking through a project on a headset | WiVRn (Meta Quest and others), Monado, SteamVR: [VR_WALKTHROUGH.md](VR_WALKTHROUGH.md) |

**The internet** is used only for what you ask for: the asset library, BlendKit, and the real neighbourhood from OpenStreetMap. Everything else works offline.

Run from the source, or in the Godot editor, Oriel looks for the same programs in `build/` (made by `tools/build_engine.sh` and `tools/build_tools.sh`), then on the computer.
