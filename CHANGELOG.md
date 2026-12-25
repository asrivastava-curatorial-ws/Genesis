# Changelog

## 1.0.0-rc7 (Oriel)

A new interface, made for people opening such a program for the first time; everything inside, on Windows and Linux; and the graphics card put to work. Every feature of rc6 is kept, and rc6 projects open unchanged.

### A new interface
- **A large 3D view, with everything round it in reach**: four modes along the top (*Build*, *Photo*, *Film*, *Share*), their steps with names down the left, a tray of large pictures under the view, tools floating over it, the scene and its properties on the right. In the spirit of today's visualisation programs; a design of Oriel's own.
- **Colours that can be read.** Three palettes (*Night*, *High contrast*, *Day*), larger words, JetBrains Mono or Inter. On Night, words stand 14 to 1 against their ground, and the quietest hints 6.7 to 1 (WCAG asks for 4.5). Each kind of thing has its colour in the scene list.
- **What is used seldom is folded away**, one click off; *Show every setting* unfolds it all.
- **Render is one button**: *Quick look*, *Presentation* or *Print*, with about how long it will take on this computer. Go on working while it renders; the picture opens over the view, with **before and after**, ×2 enlargement and *Save a copy* (PNG, JPG, WebP).
- **Search (Ctrl+K)**: every command, page, setting, mood, object and model by name, and it lights up where a setting is.
- **Click a surface, then a material**, or drag the material onto it. **Click a mood** for the light: ten of them, each one step to undo. **Styles are shown on your own view.**
- *Tab* leaves only the 3D view.
- **A scene opens on its first saved view**: a room from inside, not a box in a field.

### For beginners
- **First steps**: five things to do, on a card that ticks itself and shows where to click.
- **Projects that begin with something**: an empty site, a room, an exhibition hall, a stage.
- **Exhibits**: plinths, glass cases, wall panels that hang where you point, standing panels, kiosks, rope barriers and benches, beside the stages, screens and lights that were there; 35 pieces in one catalogue, with pictures.

### Realistic assets, in one go
- *Tools > Asset Library…* gets **a library chosen by hand**, looked at piece by piece: furniture, lamps, plants, trees, the small things that make a room look lived in, the materials buildings are made of, skies. *A taste* (170 MB), *Standard* (1.6 GB: 150 models, 64 materials, 16 skies), *Large* (5.7 GB: 266 models, 223 materials, 32 skies), or everything Poly Haven and ambientCG have. All CC0, fetched while you work, four things at a time; it pauses, and carries on after a break or a restart.
- **Packs**: a library in one `.zip`. *Add a pack…* brings one or several in, *Save as a pack…* writes yours. **Five ready-made packs** with the *Large* size's models and materials are on the release page.
- **What comes in is right**: plants and trees with their leaves cut out and light coming through them; trees of millions of triangles made light; glass that is glass; five ferns in one file as five ferns; things at their real size, and a course of bricks 8 cm high.
- **The search knows what a thing is called**: "couch" finds the sofas. Plants that belong together are painted together.
- Materials and models are made ready beside the program, which no longer stands still meanwhile. The library can live on another disk.
- **The *Reading room* demo**: a furnished room with a garden, by day and in the evening, made of nothing but this library.
- `--get-assets` does the same from a terminal.

### Rendering
- **Soft highlights** (*Light*): a window seen from inside stays a view, a lamp keeps its shape, as on film; in the 3D view, Eevee, Cycles and web walkthroughs.
- **Scenes full of 2k pictures reach the engine in a fraction of the time and memory**: each picture is packed by itself, and kept from one render to the next. Three trees and a sofa took 8 s to hand over and take 0.7 s the second time; a room of sixty models that ran out of 8 GB now fits.
- Leaves and curtains let light through in Cycles and Eevee.

### Ready for the graphics card
- Oriel finds the card, sets the 3D view to suit it, and tells what is in the way when it cannot use it. *Time it* compares the card with the processor.
- **Photoreal pictures are denoised on the card too**; until now that was left to the processor.
- **The scene's pictures take a quarter of the room on the card**: a compressor of Oriel's own (BC7) runs on the card itself a moment after the scene opens. A picture where it would show is left alone.
- **Films are encoded on the card** where that works (NVIDIA, AMD, Intel), and beside the program: it no longer stands still while a film is put together.

### Everything inside
- **FFmpeg, Real-ESRGAN, a PDF reader (PDFium) and a DWG reader (LibreDWG)** come with Oriel, beside Blender's engines (5.2.6 LTS). DWG needs nothing else any more; files from R14 to 2018 were read.
- *Tools > What Oriel Uses… > Try them all*, or `Oriel -- --check`: renders, encodes, enlarges and reads something with each part, and says what works on this computer. From a terminal it also makes a project and renders its first picture.
- The engines start in a third of the time (their Python is compiled beforehand), and Oriel opens without starting any of them.

### Windows, Debian and Ubuntu
- **A Windows installer** that needs no administrator, with Microsoft's C++ runtime inside; **a .deb** for Debian, Ubuntu and Mint; the AppImage as before. All three are made on Linux, from one lay-out.
- A workflow for GitHub that installs all three on real Windows and Ubuntu computers when a release is published, and tests them there.

### Fixes
- **Settings that were forgotten**: the chosen renderer, quality, device and the engine's place were not kept from one start to the next.
- **ambientCG, met for the first time for real**: every material came out 2 m wide, whatever its size in life, and pictures twice as wide as high (half the bricks and planks) came out squashed; its skies and models could not be fetched at all.
- An `.obj` file's normal and roughness maps were left out.
- A library's materials went into a project as references to the library, not as copies: such a project was not complete on another computer.
- The program could stand still for good while materials were being made, and would not close while the library was being worked on.
- A mood or a page changed by *Undo* went on showing the old values.
- Haze and bounced light were left out when several light settings were set at once.
- The first click on a surface did not pick it on the Materials page.
- On Windows the engine's own log would have stopped every render (found by reading Python's and Godot's sources, not by running it), and the live photoreal view could miss a change.
- A project moved to another folder or computer kept the old paths in all scenes but the first: plans and photographs in the others were not found.
- Models, drawings, films and projects may have names in Devanagari, Kannada or any other script, on Windows too; a film could not be made in a project with a % in its name.
- Closing with a project open, and stopping an engine, left error messages in the log. Opening a menu for the second time counted as a problem in the bar along the bottom: a slip in Godot 4.7.2's released programs, now noted once in the log.
- The Interiors demo no longer names a file of the computer it was made on, and *Building* no longer says that it watches the library's trees.
- Cards and hints no longer lie under the mouse while something is being placed or drawn.

### Tests
- New suites: the interface (67 checks: contrast, every menu entry and key, every page's width, templates, moods, exhibits, the first steps, the search, settings that last) and the library (59 checks against a stand-in server with breaks, pauses and a source that is away; packs; what comes in). With the others, 792 checks and a tour of 58 without a display, now in a profile of their own; .blend and FBX are tested with the engine that comes with Oriel.
- From the built program: six end-to-end launches (63 steps) and the seventeen lab checks (262 checks), all passed, on a computer without a graphics card.

## 1.0.0-rc6 (Oriel)

Walkthroughs for the web and for headsets, as Shapespark makes them, and rooms that look like rooms. Every feature of rc5 is kept, and rc5 projects open unchanged.

### Web walkthroughs (the new *Web* page)
- **A project written out as a folder that any browser opens**: a client walks through the design from a link, on a computer, a phone or a tablet, and **in VR in a headset's own browser** (WebXR: a Meta Quest, without a cable and without installing anything). Plain files, no account and no service: put the folder on any web server. Guide: `docs/WEB_WALKTHROUGH.md`.
- **Baked light**: Cycles works out once how light falls and bounces, and the walkthrough keeps it. Walls, floors and other large plain shapes get lightmaps; furniture and fittings get their light at their corners; the pictures are cleaned of noise with Open Image Denoise. Faces modelled inside out are baked on the side that shows. Three qualities (draft, good, high), or no baking at all (*as it is*, written in seconds).
- **Moving about**: click or tap the floor to walk there, W A S D, drag to look; *Orbit* and *Plan* views; every saved camera is a view to go to; a tour from view to view, from the start or when the screen is left alone. The visitor is a body: walls stop them and stairs carry them up. In a headset: point, pull the trigger and let go to be there; the left stick walks, the right turns 30° at a time, A and B step through the views.
- **Things a visitor can open and change**: hotspots (a title, a note, a picture or a film, a web address, a view to jump to), **materials to choose from** on a surface, **alternatives** (one of several objects shown at a time), a sound in the background.
- **A plan in the corner**, **measuring** between two points, a link that opens at the very spot (*Copy a link to where I am*), and a line for a page of your own (`?embed`).
- **The eye adjusts to the light**, as a camera on automatic; and **reflections of the room**: the viewer looks round from each saved view when the page opens, so a polished floor reflects its room and not the open sky.
- **Showing it**: *Open it in the browser* serves it on this computer; *Show it on a headset or a phone* serves it to your network over https, with a certificate of Oriel's own making (VR needs https); the folder has a small server of its own (`python3 serve.py`).
- From the command line: `Oriel -- --write-web <project> [--scene name] [--light as-it-is|draft|good|high] [--to folder]`.

### Rooms
- **Interiors demo**: five furnished rooms (a living room, a kitchen, a bedroom, a bathroom, a hall with a staircase), lit, with cameras, hotspots and the Web page set up. The rooms are by Jay-Artist, Wig42, SlykDrako and Mareck (CC BY 3.0 and CC0; `CREDITS.txt` in the demo). The demos on the Start page now have pictures.
- **Light bounces (for rooms)** (Environment page): in the 3D view, light goes on from surface to surface, and what glows lights what is near it. A scene up to about 40 m across gets voxel light, worked out from the scene in a second or a few when it opens and after it changes; a wider scene gets Godot's SDFGI. At one exposure the view of the Interiors demo's rooms came within 7 % of Cycles' brightness in three of them, 16 % below in the bedroom, brighter in the hall. `docs/ENVIRONMENT.md` says what to know.
- **Exposure** goes up to +5 EV (a room lit by daylight alone wants about +3).
- **Four photographed skies and six scanned surfaces** come with the program (Poly Haven and ambientCG, CC0): plaster, a wood floor, dark wood, terrazzo, marble tiles, copper.
- A model's pictures are kept inside its file as WebP: photographs with a little loss, small swatches of colour without any.

### Fixes
- **A material changed on one surface of a model made the scene file hold the whole model.** Outside Godot's editor a model marked as changed inside was written into the scene with every part in full, shapes and all: 23 MB of text for the living room, and as many megabytes as the model has for a building. A scene now keeps only what it changed inside a model (a material, a part hidden, a note on a part), as one list; the living room's scene is 7 KB. Scenes saved before are put right when they are next opened and saved.
- A model that is a single shape lost a material put on it when the scene was saved (its shape is lent out while the scene is written, and the material went with it), and its pictures were left out of the packing above. Both are kept now.
- A material choice put on a part of a model (Web page) was lost on saving unless something else in the model had been changed; it now marks the model as changed inside, as a material does. A model that comes in again from its source (*Live link*) stays marked.
- Web walkthroughs: *T* stopped the tour and started it again at once; jumping to a view while the tour was gliding let the glide carry on; a click on a floor that has materials to choose from opened the choice but did not walk there.
- Baked light: a solid made inside out (a box whose faces all face inwards) came out dark, as only light that reached exactly nothing was baked again from the other side. Such shapes are now found by the volume their faces enclose and baked the right way round.
- Godot's editor imported nothing at all once the render engines had been built into `build/` (they carry `.blend` files, and the editor stops at one it cannot open). The build and release folders are now marked for it to leave alone.

### Tests
- The headless suites grew from 572 checks to 652 (projects 187, modules 245): what a scene keeps inside a model, light that bounces, the web walkthrough's settings, folders, hotspots, choices, alternatives, packing and certificate.
- A lab check for web walkthroughs (`web`): a room built with the program's tools, written with its light as it is and baked, served by Oriel over http and https, and walked through in Chromium and in Meta's headset emulator (IWER) standing in for a Quest 3: 101 checks (18 on writing, baking and serving it, 40 walking through it with its light as it is, 43 with its light baked, each in the browser and the headset).
- `tests/web/walkthrough_check.cjs` walks through any walkthrough in a browser and in the emulated headset; the sample walkthrough of the living room passed all 32 of its checks (19 in the browser, 13 in the emulated headset).
- From the rc6 AppImage: rc5's sixteen lab checks and the web check, all seventeen passing (262 checks), and the six end-to-end launches (63 steps, all passed).

## 1.0.0-rc5 (Oriel)

What Lumion, D5 and V-Ray users would miss, added. Every feature of rc4 is kept, and rc4 projects open unchanged.

### Bringing models in
- **IFC, USD (usd, usda, usdc, usdz), Collada (DAE), 3DS, STL, PLY, Alembic** and a dozen older formats, beside GLB, glTF, FBX, OBJ and .blend. The built-in engine converts them: USD, Alembic, PLY and STL through Blender's own readers; IFC through IfcOpenShell, every element its own object under its storey, in the model's colours; Collada, 3DS and the others through Assimp. One file filter for every kind of model.
- **Heavy models get lighter versions of themselves** as they come in (levels of detail), which the 3D view draws when the model is small on the screen.

### Light
- **Lumens and kelvin** on every light: *Output (lumens)* and *Colour temp (K)* in Properties, for plain lights as for the set's fixtures.
- **IES files**: a manufacturer's photometric file on a fixture shapes its beam in all three renderers (Cycles from the file itself, Eevee as a cone from the file's angles, real-time as a projected pattern).
- **Light mixer** (Render page, Cycles): after the render, change how bright each group of lights is and its colour (the sun, the sky, what glows, each group of lamps) in about half a second, graded exactly as the render. Save the mix as a picture, or put it onto the scene's lamps as one undo step.
- **More passes**: occlusion, diffuse, reflection, emission and colour beside depth, normals, ID, mask and clay, from Eevee and Cycles; and **one multilayer EXR** with all of them and Cryptomatte.
- **Caustics** (Render page, Cycles): solid glass and water gather light into bright patterns where their shadows fall.

### Weather and sky
- **Wind**: trees, plants and grass sway in the view and in films; *Wind* and *Wind from* on the Environment page.
- **Wet surfaces, Puddles, Snow lying**: over the whole design, the same in the three renderers.
- **Volumetric clouds**: clouds with depth, lit from where the sun is and carried by the wind; Eevee and Cycles show the same clouds.

### Materials
- **Relief**: a height map moves the surface in and out (brick joints, cobbles, bark): Cycles moves the surface itself (true displacement), Eevee shades it as if moved, and the 3D view shows depth where the material is laid by the model's own texture coordinates. Without a height map the heights are worked out from the normal map. Height maps come with downloaded materials and with your own images.
- **Light inside** (wax, marble, skin, leaves, snow) and **Solid glass (bends light)** for a vase, a bottle, a glass block.
- **Layers**: one material over another where a mask says: plaster in patches over brick, moss in the joints, bare metal on the raised parts, streaks of damp, speckles. Up to four layers, each with how much, pattern size, soft edge, thickness and tint. Joints and raised parts are found from the first layer's normal map, however softly it is drawn, and only where that layer still shows. The same in the three renderers.

### Films
- **Keyframes and a timeline** under the 3D view (View > Timeline, Ctrl+T): *Key the selection* (K) records where things are, how they are turned and how large; a light's brightness and colour; a camera's lens. *Key…* records the sun, the sky, the weather, or whether the selection shows. Keys can be dragged, eased (Smooth, Linear, Glide, Ease in, Ease out, Hold) and removed.
- **The film as an edit** (Movie page, *The edit*): each shot comes in with a Cut, a Dissolve, Through black or Through white; **titles** on the picture, placed and timed on the timeline; a **soundtrack** with its volume; a fade to black at the end. Real-time, Eevee and Cycles films are finished the same way.
- **Traffic** (Movie page, *Draw traffic*): draw a road; vehicles of the kind chosen (or people walking) travel along it in lanes, both ways if wanted, keeping their distance.

### Populating a scene
- **Rows and fills** (Landscape page, *Draw a spread*): an avenue of trees, lamp posts down a street, cars parked along a kerb; or a wood, a crowd in a square, filling the line drawn. What is spread, how far apart, how much out of line, sizes and facing are in Properties; the spread follows the ground.

### Seeing the result
- **Cycles (or Eevee) in the 3D view** (View > Cycles in the View, F10; Eevee, Shift+F10; the *Cycles* switch on the tool bar): the engine's picture of the view is laid over it and gets finer while the view is left alone. Turning the view or changing the scene starts it again.
- **Walk through the project** on this screen (F9) or **on a headset** (Shift+F9), through OpenXR: walk with the left stick, turn with the right, point and let go to jump there, fly, step from camera to camera. Meta Quest headsets connect through a streamer on the computer (WiVRn, or ALVR with SteamVR).

### Large scenes
- **Count the scene** (Scene page, *A large scene*): triangles, objects, shapes, lights, materials, megabytes of pictures, what the 3D view is drawing, and the heaviest things.
- **Show selection as boxes**: heavy things as plain boxes in the 3D view while you work around them; every render shows them in full.
- **Lighten the project's models**: levels of detail for the models a project already keeps.
- **Large projects open with the window alive**: a project whose own models and pictures come to 48 MB or more is read in the background, with how far it has got.
- **Eevee and Cycles are handed each shape once**: a model placed two hundred times is written, read and held in memory once, and its pictures (a normal map twenty materials share) once. Draft and Good renders pack the pictures small. A street of library cars and trees went from 235 MB to 12 MB.

### Fixes
- A model that is a single shape (its top node the mesh itself, as a glTF file written by Godot is) was written into the scene file a second time, as text, whenever the scene was saved: a scene with fourteen heavy models of that kind grew to 105 MB and took twenty seconds to open. The shape now stays in the model's own file. Scenes saved before are put right when they are next opened and saved, and a re-exported model of this kind (live link) is no longer shadowed by the old copy in the scene.
- Cycles: lamp-lit scenes were noisy because every surface spent most of its light samples on the lights that only light stage haze. Those lights are now made only where there is haze, and light only the haze.
- The small preview of a camera (Cameras, Look and Movie pages) showed the 3D view's grid; it now shows what the camera will render.
- Clicking in the 3D view tests only what the view draws.

### Tests
- A lab (`tests/dev/lab.gd`, run by `--script`): scenes built with the program's own tools, rendered by the three renderers and measured: model formats, IES beams, the light mixer, haze, weather, wind, relief and light inside, caustics, clouds, the walk-through (on Monado's stand-in headset too), a film with keys, a dissolve, a title and sound, layered materials, a street with a spread and traffic, the live view, a five-million-triangle scene. Run from the source and again from the AppImage itself (`reports/LAB_RESULTS.md`).
- The headless suites grew from 419 checks to 572; the module suite alone tripled, to 186.

## 1.0.0-rc4 (Oriel)

Photoreal rendering built in, an online library, and a new name. Every feature of rc3 is kept.

### The name
- **Oriel** (an oriel is a bay window that lets light in from three sides): a free, open alternative to Lumion, D5 and V-Ray. It was called Genesis Community up to rc3 and is built on Genesis by Utopian Academy.
- New icon, window title, desktop entry and AppImage name (`Oriel-1.0.0-rc4-x86_64.AppImage`). The user's folder is now `~/.local/share/Oriel`; the first start copies the settings, the own library and the downloaded tools from the old `Genesis` folder (which is left as it was). New projects go to `~/Documents/Oriel Projects`. Projects keep their format, so rc3 projects open unchanged.

### Eevee and Cycles, built in
- **Three renderers on the Render page**: Real-time (as before), **Eevee** and **Cycles**, Blender 5.2 LTS's render engines. They come inside the AppImage (Blender as a Python module, with its own Python): nothing to install, Blender is never shown, and renders run in the background with progress, time left and **Stop**.
- **Everything carries over**: models and materials (with Oriel's world-space mapping, normal maps, glass that lets the sun in, emission), water, painted ground, aerial imagery, copies (as instances), lights at the brightness the editor shows, area lights as true area lights, stage haze with beams, the cloud sky or the photo sky, fog with aerial perspective, the camera (2-point perspective, depth of field, exposure) and texts.
- **Graded like the editor**: the engine's picture is finished with Godot's own tone curves (ACES, AgX, Filmic, Reinhard), exposure, glow and adjustments, then the camera's look (grading, styles, titles, logos) goes on as on every render. On the architecture demo the three renderers match in brightness to within a few per cent.
- **Stills, every camera, sun studies, passes, 360° panoramas (stereo too), virtual tours and films** all go through the chosen renderer. Passes: depth, normals, object ID, mask and clay. Eevee's 360° is stitched from six views; Cycles uses its panoramic camera.
- **Films resume**: frames rendered are kept when a film is stopped, and a re-run carries on from the first missing frame (a changed film starts again). Moving objects, flying screens, build-up phasing and a time-lapse sun move in the photoreal film as in the real-time one.
- **`.blend` files without Blender**: the built-in engine reads them when no Blender is installed, or when the installed one fails (as Ubuntu's Blender 4.0 does without numpy).
- Quality in plain words: Draft, Good, High, Best (Eevee 16 to 256 samples, with baked indirect light for High and Best; Cycles 32 to 1536 samples with adaptive sampling and the OpenImageDenoise denoiser). Cycles uses the graphics card (OptiX/CUDA, HIP, oneAPI) when there is one.

### The online library
- **Online page**: search **BlendKit** (through BlendKit's own Client, downloaded on first use and checked against its fingerprint; login in the browser; free only, or more with a subscription), **Poly Haven** and **ambientCG**, with thumbnails; download models (into the library, in their category), materials (presets in world space at their real size) and skies, each with its licence record.
- **Starter pack**: the most useful free skies, materials and models in one go (small, standard or large), stoppable and resumable. With BlendKit logged in, its best free models and materials come too.
- **`oriel_assets.py`**: the same starter pack from a terminal (`--get-assets` from the AppImage, using Oriel's own Python); standard library only, for Linux, Windows and macOS.
- **Safe downloads**: `.part` files that become real only when whole and matching the published checksum; resume after a stop or a dropped connection; servers' "too many requests" waited out; nothing downloaded twice; a manifest of every asset written atomically with a backup.

### Fixes
- Names with `$`, quotes, backquotes or backslashes (a project called "Tower $5M", say) now reach FFmpeg, Blender, the PDF tools and the DWG converter exactly as written. On Linux, Godot starts outside programs through the shell, and the shell read those characters, so a film could be written to the wrong file.

### Tests
- `online_tests.gd`: the online library against a local stand-in for Poly Haven (22 checks); `--photoreal` test mode; a new end-to-end phase (`--e2e photoreal`): Eevee and Cycles stills, a sun study, passes, 360°s, stopping a render, stopping and resuming a film, from the built program with its own engines.

## 1.0.0-rc3 (Genesis Community)

A professional interface. Every feature of rc2 is kept; what changed is how the program looks and how it is used.

### The look
- **GitHub Dark Default, as VSCodium shows it**: the exact colours of the GitHub VS Code theme 6.3.5 (computed from GitHub's Primer colour tokens 7.10.0) for every panel, menu, dialog, list, field, button and tooltip.
- **JetBrains Mono** as the one typeface (OFL), bundled.
- **Icons throughout** (Lucide, ISC), sharp at any interface size: the tool bar, the pages, the scene tree, buttons, notifications and dialogs.
- **Title bar** with the project and scene; **tool bar** of icons (Select, Move, Turn, Resize; Local, Snap; Frame, Ortho, Grid; Add; Undo, Redo, Save), each with its keys in its tooltip; switches show whether they are on.
- **Activity bar**: the twelve pages switch from a strip of icons on the right edge (as VSCodium's side bar), instead of a grid of twelve buttons that took a sixth of the panel. Each page has a header saying what it is for.
- **Status bar** as in VSCodium, every item a button: the scene; saved or not (click to save); the tool (click for the next); the selection (click to frame it); perspective or orthographic (click to switch); warnings and errors (click for the console).
- **Start screen** laid out like VSCodium's welcome page, with recent projects as cards and **Try a demo**: a copy of a bundled demo opens in your projects folder.
- **Dialogs** restyled: the main button of a dialog is green, a button that removes or discards is red. Preferences grouped (Interface, Files and folders, Other programs, Show control, Window and logs). *Tools > Other Programs…* (was *Dependencies…*) shows each program as a card.
- Notifications as cards with an icon for their kind; the 3D view's notes and labels on dark cards; the move/turn/resize handles in GitHub's red, green and blue.

### Easier to use
- **Placing models with the mouse.** On *Assets*, click a model and press *Place …* (or double-click it), then click where it goes: a see-through copy follows the mouse and stands on whatever is under it (ground, floor, terrace, table). **R** turns it (Shift+R the other way, or Ctrl+wheel), **Shift+click** places another, **Esc** or a right click stops. Or drag the model from the grid into the 3D view. A model file dropped from the file manager onto the 3D view lands where it is dropped.
- **The asset grid** shows pictures of whole models (a tree with its leaves, not just its trunk), with the name under each and the licence of the one picked.
- **Choosing files and folders**: one picker everywhere. It is your desktop's own dialog (KDE's on Kubuntu) where there is one, else Oriel's, with favourites (home, documents, desktop, downloads, pictures, videos, the project, your library) and recent folders. Each kind of file opens where the last one of that kind was picked. Fields that hold a path have *Browse…*, a button to show the file in the file manager, a warning when nothing is there, and take a file dropped on the window. Preferences can switch to Oriel's own dialog.
- **Scene tree**: an icon for each kind of thing, and an eye (show or hide) and a padlock (lock) at the end of each row instead of two columns of tick boxes; the number of objects at the top.
- **Properties**: the selected object's name and kind at the top, settings in sections that fold (and stay folded from one object to the next), in plain words (*Brightness*, *Reach*, *Beam angle*, *Field of view*... not the engine's names). Oriel's own objects too, with units and a tooltip saying what each setting does: an LED wall's *Curve (°)*, a light's *Output (lumens)*, a path's *Speed (m/s)* and *Round corners*.
- **Paths read as paths**: messages and pages show files relative to the project (`renders/Main_Exterior.png`) or the home folder (`~/…`), not as full system paths.
- **Keyboard and Mouse** (Help, or F1) is a reference card: every mouse action and every command with its keys, the keys drawn as keys.
- **Frame Everything** (View, or Home) frames the design, not the 400 m lawn it stands on.

### Developer leftovers removed
- Properties no longer list Oriel's own bookkeeping (import options, file times, file hashes); an *About* section says which library a model is from, the file it was brought in from and its licence.
- The console is out of the way until it is wanted (Ctrl+J, View > Console, or the counts in the status bar).
- Engine class names are gone from tooltips and properties; undo steps read "Undo: Place Bench", not "Undo: Oriel: place Bench".

### Packaging
- **One AppImage for Linux**, with the manual and the two demo projects inside. `--install-shortcut` adds it to the applications menu; `--remove-shortcut` takes it off. [docs/INVENTORY.md](docs/INVENTORY.md) lists everything it contains and everything it writes on the computer.

### Fixed
- The Movie page's *Show the renders folder* opened the program's own folder, not the project's renders.
- Tree thumbnails lost their leaves (the level of detail for a small picture dropped them).
- Oriel's own file picker always opened in the program's folder and showed no favourites: a method of Godot's with the same name was called instead of Oriel's. It now opens where that kind of file was last picked, else in the open project, with the usual places as favourites. A test checks it, and another that no Oriel method is hidden by one of Godot's.
- The *New project* and *Bring in a model* dialogs could grow to the height of the screen, with their buttons out of sight.
- Pages no longer widen the side panel as you switch between them: long button labels are shorter (the detail is in their tooltips) and rows of buttons wrap.
- The Show page's empty lists say what goes in them, instead of showing blank boxes.
- Warnings about files missing from a scene name the file, not its internal path.
- Closing Oriel could crash on the way out (with a real renderer): the theme's fonts and the icons were let go after the renderer had shut down. A thumbnail still being drawn as the program closed also held its model and the undo history past the end. Both are released in time now, and every end-to-end launch is checked for a clean exit.

## 1.0.0-rc2 (Genesis Community)

### New
- **Paths for moving objects, drawn in the 3D view.** *Movie > Draw a path*: click points on the ground, a deck or a roof, Enter to finish. Drag a point to move it, Ctrl+click the line to add one, right-click to remove one, Backspace while drawing takes back the last; *Add points to it* carries on from the end. Curved or straight (*Smooth*), speed and direction in the Properties panel; every change is one undo step. Paths are drawn over the view and picked by clicking their line. This replaces the straight 20 m line of rc1.
- **Walkthroughs with people walking.** Walkers from *Assets > People* put on a path walk along it, their stride matched to the ground they cover, in the preview and in the rendered film. The end-to-end test has a launch for it, *walk*, that draws a path with the tool, puts two walkers on it from the Movie page, renders an MP4 and checks in the frames that they move and step.
- **Still shots**: a shot from one saved camera holds that view.
- **Your own walkers**: a character of your own walks along a path if its model has a walk animation (called *walk*, with *walk* in its name, or its only one, as Mixamo characters come).
- **Your own library of models**: *Assets > Add a model…* (GLB, glTF, FBX, OBJ; .blend with Blender) with its name, category, unit, up axis and licence (your own work, CC0, CC BY, CC BY-SA or another), kept in your user data folder for every project. Your plants, trees and grass can be painted on the Landscape page. A project that uses one gets its own copy. *Remove it* and *Open your library folder*.
- **Your own skies**: *Environment > Add a sky image…* takes a 360° panorama (HDR, JPG, PNG, WebP), finds the sun in it and lights the scene from there.
- **Material presets in the build**: asphalt, brick, concrete, glass, grass, metal, stone and wood, drawn by `tools/make_materials.gd` (CC0, no internet needed). The build draws them when they are missing.
- **Scenes that use files not on this computer open anyway.** A missing model is an empty marker in its place; missing plants, a photographed sky and scanned textures from the downloaded library show stand-ins (bundled trees and shrubs, Oriel's own sky, the drawn preset textures). Saving and autosave keep every reference, and stand-ins are never saved, so the files come back when they are installed. Importing an old plugin project reports what its scenes use that is not here.
- The demo pavilion has a plaza path with three walkers, a plaza camera and a sample film (`renders/samples/main_film.mp4`).
- **Site context from a saved map file**: *Scene > Bring in an OpenStreetMap file…* takes a `map.osm` exported from openstreetmap.org (or any extract), for computers that cannot reach the map services.

### Tested for the first time
- The end-to-end test now runs in five launches (build, verify, views, media, walk). New: a site from an OpenStreetMap file, a material preset kept after relaunch, a sun study made from the Render page, render passes, a virtual tour and a stereo 360.
- `.blend` import through Blender (Ubuntu's 4.0.2) and FBX (written by Blender): a 2 m bench comes in 2 m, in the suites and the end-to-end test.
- PDF plans: CAD PDFs read as lines at scale, and drawings as pictures through Poppler at scale.
- Outgoing show commands (OSC, text, TCP) to real listeners; live video on screens from a video file, an MPEG-TS stream over UDP and an SRT stream.
- Photo match: a site photo behind the design at the photo's horizon and camera height, rendered and composited (end-to-end).
- Bringing in the original Genesis repository as an old plugin project: its three scenes open, render and save without losing a reference.

### Fixed
- A scene referring to any file that was not on the computer could not be opened ("not a scene Oriel can read").
- Blender's glTF exporter failing for want of numpy (Ubuntu's Blender package) gave an unhelpful error; it now says what to install.
- A photographed sky whose file was missing turned the scene's sky empty when the time of day changed; the sky is now left as it is.
- The Scene page said Blender was not set up when the program had found it on its own.
- The self-test left the measured sun of its test sky in the user's cache.

## 1.0.0-rc1 (Genesis Community)

The Genesis editor plugin as a standalone desktop application.

### New
- A program of its own: project manager, workspace with menus, tool bar, scene tree, properties, 3D view, console, notifications, preferences; layout remembered.
- 3D view: orbit, pan, zoom, fly; frame selection or everything; views from above, the front and the side; orthographic; look through a saved camera; grid; axis indicator.
- Selecting by clicking, Ctrl+click and box; move, turn and resize handles with axis and plane constraints, local or world, snapping; whole drags undoable.
- Scene tree: rename, duplicate, delete, group, ungroup, drag to reorder and reparent, show/hide, lock, search.
- Properties for every object, including every setting of Oriel set pieces.
- Undo and redo for everything, named in the Edit menu.
- Projects as portable folders: manifest (format 1), backups of the last five saves, autosave and recovery, moved projects keep working, finding missing files, importing old plugin projects.
- Importing models without the editor: glTF/GLB, FBX, OBJ (+MTL), .blend via Blender; unit and up-axis settings; live link that keeps the user's changes.
- Images as materials without the editor.
- Thumbnails for models and materials without the editor.
- Render quality levels: Preview, Standard, High, Maximum.
- Show cues from outside: OSC and plain UDP text.
- Dependency manager (FFmpeg, Blender, Real-ESRGAN, Poppler, ODA File Converter).
- Launchers for Linux and Windows, desktop shortcuts.
- Two demonstration projects, built and rendered by the program itself (`--make-demos`, `--render-samples`): a museum pavilion with daylight, golden-hour and night scenes, and a concert stage with four show cues.
- Documentation: START_HERE.md, a section-by-section guide to the Oriel panel, 30 topic pages, and the whole manual as one HTML page and PDF (`tools/build_manual.py`, Help > Documentation); third-party notices; asset licensing table.
- Automated tests: 283 headless checks, a smoke tour of the built program (it runs on throwaway settings and leaves nothing behind), and a three-launch end-to-end test with real rendering.

### Changed
- Oriel code reaches its surroundings through one host layer (`GnHost`); the editor plugin keeps working through the same layer.
- Files Oriel writes go to the project folder (standalone) or `res://` (plugin), through `GnPaths`.
- LED wall reports say their figures are planning estimates.
- The real-ESRGAN upscaler installs per user, not inside the project.

### Fixed
- Several crashes on exit with a real renderer (render resources held in static variables, the open scene never freed).
- Undo history objects leaking on every use.
- Library listing and placement failing in built programs.
- Messages in the panel named the editor's panels (Inspector, Output, Godot's path tool) inside the standalone program.
- Folders holding only hidden files counted as empty, and clean-up left hidden folders behind.
- Live link brought every linked model in again after a project was copied or unzipped (new file times, same files); it now compares the contents.
- The recent-projects list was written only when the program closed normally; it is now written at once.
- The Properties panel showed the engine's own empty headings (Process, Thread Group...) above a set piece's settings.
- Markers of lights and cameras just outside the 3D view were drawn over the panels around it.
