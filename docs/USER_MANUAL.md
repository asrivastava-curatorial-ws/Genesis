# User manual

Oriel is a desktop program for showing buildings and events before they exist: bring a model in, put it in its surroundings, light and dress it, and make stills, panoramas, films and live show run-throughs.

## The window

![The workspace](screenshots/02_workspace.jpg)

- **Along the top**: the menus; the four modes, *Build*, *Photo*, *Film* and *Share*; undo, redo, save and search (Ctrl+K); and the **Render** button.
- **Down the left**: the steps of the mode, in the order people work, each with its page beside it. Press the open step again to fold its page away. *Guide*, at the bottom, brings the first steps back.
- **In the middle**: the 3D view, with its tools floating over it, and under it a **tray** of pictures to pick from: models, materials, moods, saved views, styles, exhibits. The timeline (Ctrl+T) and the console (Ctrl+J) open under that.
- **On the right**: everything in the scene, and the properties of what is selected.
- **Along the bottom**: the project; whether it is saved (click to save); what is selected; a hint for what you are doing; the graphics card; warnings (click for the console).

**Tab** leaves only the 3D view. The dividers can be dragged, and the layout is remembered; *Preferences > Reset the window layout* puts it back.

**Colours and size.** *Edit > Preferences*: *Night*, *High contrast* or *Day*; JetBrains Mono or Inter; larger or smaller; and *Show every setting*, with nothing folded away.

**Choosing files and folders.** Wherever Oriel asks for a file or a folder it uses your desktop's own dialog (KDE's on Kubuntu), with its bookmarks. Each kind of file opens where you last picked one of that kind. Fields that hold a path have *Browse…* beside them and a button that shows the file in the file manager, and a file dropped on the window while such a field is showing goes into it. Preferences > *Use this computer's own file dialogs* switches to Oriel's own, which has favourites and recent folders.

## Chapters

| Chapter | What it covers |
|---|---|
| [Every page, step by step](SECTION_GUIDE.md) | what is on each page, in the order people work |
| [Projects](PROJECT_MANAGEMENT.md) | making, opening, saving, backups, recovery, moving a project, old Genesis projects |
| [The scene editor](SCENE_EDITOR.md) | the 3D view, selecting, moving, the scene tree, properties, undo |
| [Importing models](IMPORTING_MODELS.md) | GLB, glTF, FBX, OBJ, Blender, IFC, USD, Collada, 3DS, STL, PLY, Alembic; brought in again when the file changes |
| [Plans and CAD](CAD_AND_PLANS.md) | floor plans, PDF, DXF, DWG, scale, snapping |
| [Asset library](ASSET_LIBRARY.md) | the bundled models, placing them, the whole library in one click, your own models |
| [Materials](MATERIALS.md) | presets, images as materials, tiles, weathering, relief, light inside, solid glass, layers |
| [Light and weather](ENVIRONMENT.md) | light in one click, sun, real sun, sky (and your own HDRI skies), haze, weather, wind, wet, puddles, snow, volumetric clouds |
| [Nature](LANDSCAPE.md) | painting plants, terrain, rows and fills (avenues, woods, crowds) |
| [Geographic context](GEOGRAPHIC_CONTEXT.md) | real neighbourhoods from OpenStreetMap, by address or from a saved map file |
| [Views and styles](CAMERAS.md) | saved views, plans, sections, elevations, styles |
| [Photo matching](PHOTO_MATCHING.md) | the design in a photograph of the site |
| [Rendering](RENDERING.md) | real-time, Eevee and Cycles; stills, quality, passes and EXR, the light mixer, caustics, photoreal in the 3D view |
| [Panoramas](PANORAMA.md) | 360° images and virtual tours |
| [Making a picture larger](AI_UPSCALING.md) | Real-ESRGAN |
| [Films](MOVIE_AND_ANIMATION.md) | fly-throughs, stills, time-lapse, keys and the timeline, transitions, titles, sound, traffic, people walking, MP4 |
| [Web walkthroughs](WEB_WALKTHROUGH.md) | a folder any browser opens, a headset's too |
| [Walking through](VR_WALKTHROUGH.md) | the project from inside, on the screen or on a VR headset |
| [Exhibitions and events](SET_EVENT_PRODUCTION.md) | plinths, cases, panels, stages, LED walls, truss, sound, lights, crowds, effects |
| [Running the event](SHOW_EVENT_OPERATION.md) | live video, cues, GO, OSC |

Also: [What Oriel uses](DEPENDENCIES.md), [Troubleshooting](TROUBLESHOOTING.md), [Performance](PERFORMANCE.md), [Known limitations](KNOWN_LIMITATIONS.md).
