# Known limitations (1.0.0-rc7)

What does not work, what is not included, and what was not tried.

## Not tried by its makers

This release was made and tested on one computer: Ubuntu 24.04, two processor cores, 8 GB, no graphics card, and a network that reaches only a few sites. So these are waiting for a first real run:

- **A real graphics card.** The 3D view, Eevee and the enlarger ran in software, Cycles on the processor. Finding the card, rendering and denoising on it (OptiX, CUDA, HIP, oneAPI), encoding films on it, the smaller pictures in its memory, and all speeds, are written from the makers' documentation and tried only as far as software goes. *Tools > Graphics Card…* and *Tools > What Oriel Uses… > Try them all* tell what works on yours.
- **Windows.** The program, the engines and the tools are the official Windows builds of their projects, put together on Linux; every library they need was checked to be inside, and the installer's contents were read back. None of it has been run on Windows. `.github/workflows/packages.yml` does that when a release is published.
- **Part of the asset sources, live.** Poly Haven was fetched from for real: all 266 chosen models, 163 materials and 16 skies, turned into library items and looked at. ambientCG answered with its list, but its files come from an address that could not be reached; nor could the small pictures of the *Get more* page. BlendKit's search was refused by the network. Those were tried with local stand-ins that answer as the sites do.
- **OpenStreetMap, live**: address search, map download, elevation and aerial photographs. A map file was brought in.
- **A headset.** Walking in VR ran against Monado's simulated headset, the web walkthrough against Meta's headset emulator.
- **A desktop's own file dialogs, and dropping files from a file manager.** The program's part of both was tested. If your desktop's dialog misbehaves, switch it off in *Preferences*.
- **OBS, vMix, capture cards and real show controllers.** SRT, UDP and OSC were tested with FFmpeg and with messages of our own.

## The interface

- It is in English, with one interface size at a time for the whole window (50 to 300 %).
- The 3D view wants a window of 1100 × 680 or more; below that, fold a panel away (Ctrl+B, Ctrl+E).
- Changing the colours or the typeface with a project open draws the workspace again; an open fold may close.

## The library

- 295 models come with Oriel, simple ones among them (the trees are stand-ins), and 14 materials it draws itself. Photographed materials and better trees come with *The whole library in one click* and BlendKit.
- The sizes given are estimates. *Everything* is thousands of downloads, and takes hours.
- Poly Haven has few modern sofas and beds, no kitchens and few cars; BlendKit (a free account) has many.
- Very large trees (a million triangles and more) are made lighter as they come in: from close by, their leaves are larger than in life.
- BlendKit's procedural materials (no pictures) become their flat colour.
- Scenes that use the older downloaded library (`tools/setup.py`) open with stand-ins where it is missing; saving keeps every reference.

## Rendering with Eevee and Cycles

- **Not carried over**: particles (falling rain and snow, sparks, confetti, flames), decals, the inside of custom shaders (shown by their colour and picture), the solid fill of a cut. Views matched to a site photograph render in real time.
- **In a photoreal film**, plants stand still in the wind, video on LED walls stays at its first frame, and volumetric clouds do not drift.
- **NVIDIA's DLSS denoiser** (Blender 5.3) works only in Blender's own window; Oriel uses OpenImageDenoise, on the card.
- **IES files**: Cycles shapes the beam from the file; Eevee shows a cone from its angles.
- **Light patterns from glass and water** come from the sun and lamps through ponds, pools and *Solid glass*, not from the sea or off mirrors.
- **The light mixer** needs Cycles; lamps are mixed by group or by name.
- One render at a time; there is no queue. A stopped photoreal film carries on where it stopped.
- A photoreal render is a second program beside Oriel. Without a graphics card, everything it would hold is in the computer's own memory: 16 GB to work in comfort. A room of sixty models with 2k pictures took 4.6 GB in Oriel and 3.4 GB in Cycles.

## The 3D view

- **Light bounces**: a wall thinner than the cubes the light is worked out in (6 to 16 cm) lets a little through; a closed room lit by lamps wants *Sky light* turned down.
- **Relief** shows its depth where a material uses the model's own texture coordinates; otherwise by its normal map. Cycles moves the surface.
- **Volumetric clouds** cast no shadows on the ground.
- **Photoreal in the view** is a picture laid over it; each change hands the whole scene to the engine again.
- **Large scenes**: no streaming of parts in and out, and nothing hidden behind walls is skipped. A city block is practical, a city is not.

## Films

- One picture track, one soundtrack, titles as plain words. Keys move places, lights, lenses, the sun and the weather, not materials; six ways of easing, no curve editor.
- What travels on a path starts again from the beginning at its end; there is no "walk once and stop".
- Nothing avoids anything else: traffic keeps to its lanes and distance, and does not stop at junctions. Walkers walk paths; they do not act.

## Walkthroughs

- **No meetings**: several visitors seeing each other would need a server.
- **Nothing moves** in a web walkthrough: people, traffic, trees, falling rain and snow stand still or are left out.
- Baked light is of the moment it was baked. *Good* and *High* want a graphics card.
- iPhones and iPads show walkthroughs, without VR (Apple's choice).

## Files

- **No live sync plugins** for SketchUp, Revit, Rhino, Archicad or Blender. *Follow the file* is the nearest thing: export again and the model is replaced within a couple of seconds, keeping its place, its materials and what was put under it.
- A `.blend` saved by a Blender newer than 5.2 may need that Blender installed.
- The largest picture is 16384 pixels on a side.
- **DWG** is read by LibreDWG: files of seven AutoCAD formats, R14 to 2018, were read alike; proprietary objects (Civil 3D, Architecture) are left out. The ODA File Converter, when installed, is used instead.
- **IFC** comes in as shapes and colours under their storeys, without its property data.
- 3MF, LWO, ASE, X, OFF, AC and MS3D go through the same reader as Collada, and were not tried with files of their own.
- **Set pieces**: all weights, powers and rigging figures are estimates for planning, not approvals.

## The installers

- Not code-signed: Windows SmartScreen asks once.
- No automatic updates: install the newer version over the older.
- For 64-bit Intel and AMD computers only.
