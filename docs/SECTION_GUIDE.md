# Every page, step by step

Four modes run along the top of the window: **Build**, **Photo**, **Film** and **Share**. Each has its steps down the left; pressing a step opens its page beside it, and many bring a **tray** of pictures under the 3D view. Pressing the open step again folds its page away.

- A page acts on the open scene, and mostly on what is selected.
- Everything can be undone with **Ctrl+Z**.
- What is used seldom is folded: click a heading to open it. *Edit > Preferences > Show every setting* opens them all.
- **Ctrl+K** finds a page, a setting or an object by name and lights it up.

# Build

## Import

![The Import page](screenshots/page_import.jpg)

**Building.** *Bring in a building…* (Ctrl+I), or drop the file on the 3D view: GLB, glTF, FBX and OBJ come in directly; `.blend`, IFC, USD, Collada (DAE), 3DS, STL, PLY and Alembic through the built-in engine. Say what unit it was made in and which way is up. With *Follow the file* ticked, exporting again from SketchUp, Revit, Rhino, Archicad or Blender brings the new version into the same place, with the position, the materials and the things you gave it here. See [IMPORTING_MODELS.md](IMPORTING_MODELS.md).

- **The real neighbourhood** brings in the buildings, roads, parks and water round an address from OpenStreetMap, on the real ground, with an aerial photograph if you like. It needs the internet; *Bring in an OpenStreetMap file…* does it from a saved map. Pictures that show it carry "© OpenStreetMap contributors". See [GEOGRAPHIC_CONTEXT.md](GEOGRAPHIC_CONTEXT.md).
- **Measure**: click two points; the dimension stays in the scene.
- **Make a heavy scene lighter**: *Count the scene* says how many triangles and pictures it holds and what is heaviest; *Show selection as boxes* draws heavy things as boxes while you work (every render shows them in full); *Lighten the project's models* gives them simpler versions for when they are small on the screen. See [PERFORMANCE.md](PERFORMANCE.md).
- **Layers**: put things on a named layer to show or hide them together.
- **Other scenes in this project**: day and night, option A and option B.

**Drawings.** *Bring in a plan…* lays an image or a PDF page on the ground; *Set its scale: click two points*, type the real distance, *Apply*. For a PDF, choose the sheet's scale first. *Bring in a CAD drawing…* reads DXF, DWG, or a PDF plotted from CAD as real lines, with their layers: tick a layer to show it, and *Walls* raises its lines into walls. See [CAD_AND_PLANS.md](CAD_AND_PLANS.md).

## Objects

![Objects, with the library in the tray](screenshots/page_objects.jpg)

**My library.** Choose a kind, or search in the tray. Pick a picture, then click where it goes: a see-through copy follows the mouse and stands on whatever is under it. **R** turns it, **Shift+click** puts down another, **Esc** stops. Or drag it from the tray. *Recent* has what you used last.

- **Add models of your own**: a model file, its name, kind, unit and licence. It joins a library every project can use; a project that uses it keeps a copy.
- **Place many along a line**: bollards, lamp posts, chairs, every so many metres.

**Get more.** *The whole library in one click…* fetches skies, materials and models from Poly Haven and ambientCG (CC0) while you work. *One thing at a time* searches them and BlendKit (a free account): pick one, choose its *Size*, *Download to my library*. See [ASSET_LIBRARY.md](ASSET_LIBRARY.md) and [ONLINE_LIBRARY.md](ONLINE_LIBRARY.md).

## Materials

Click a surface in the 3D view, then a material in the tray; or drag the material onto the surface.

- **Adjust it**: colour, roughness, metallic, opacity, pattern size, *Weathering*, *Relief* (Cycles really moves the surface), *Light inside* (wax, leaves, marble) and *Solid glass* (vases, not window panes).
- **Your own image**: a photo or a texture at its real size; normal, roughness and height maps beside it come too.
- **Tiles and grout**: real tiles at real sizes, with their joints.
- **Layers of material**: plaster over brick, moss in the joints, streaks of damp.

See [MATERIALS.md](MATERIALS.md).

## Light

![Light in one click](screenshots/page_light.jpg)

Click a mood in the tray: morning, midday, golden hour, soft light, after rain, rain, snow, mist, blue hour, night. Then change *Time of day*, *Sun direction* and *Brightness of the picture*. *Light bounces (for rooms)* lights a room from its windows, as Cycles does.

- **Sky and clouds**: a drawn sky or a photographed one, how cloudy, *Clouds with depth*, and *Add a sky image…* for a 360° panorama of your own.
- **Weather and season**: rain or snow, wet surfaces, puddles, lying snow, wind and its direction, the season.
- **The real sun of a place**: where the sun really stands, by place, date and hour.
- **Strength and haze**: the sun, the sky, distance haze, and *Stage haze* that shows the beams of lamps.

See [ENVIRONMENT.md](ENVIRONMENT.md).

## Nature

Pick a plant in the tray, *Start painting*, and drag on the ground; **Shift** takes plants away. *Brush* also raises, lowers, smooths and paints the ground. **Rows and fills** draws an avenue, a hedge, parked cars, a wood or a crowd along or inside a line. **Terrain and water**: ground to shape, a pond, a pool, a river, the sea. See [LANDSCAPE.md](LANDSCAPE.md).

## Exhibits

![Pieces for exhibitions and events](screenshots/page_exhibits.jpg)

**Pieces.** Choose a kind, pick a picture in the tray and click where it goes. Wall panels hang on the wall you point at. Change sizes, colours and pictures under Properties.

- *Exhibition*: plinth, glass case, wall panel, standing panel, kiosk, rope barrier, bench. Panels and kiosks show a picture of yours.
- *Stage*: LED wall, deck, truss, goalpost, circle truss, flying screen, at real sizes.
- *Lights*: moving heads, washes, downlights, bulbs, area lights and strips; colour, lumens, dimmer, beam, pan and tilt under Properties. *Moving spot* and *LED wash* follow real fixtures.
- *Sound*, *Effects* (fire, smoke, confetti, sparks…) and *People* (crowds, by people per m²).
- **What is selected** gives an LED wall's size in pixels, pitch, weight, power and data, and writes its pixel map. These are **estimates for planning**: check them against the maker's data.

**Show.** *Live video on the screens*: pick LED walls, choose a source (SRT, RTMP, UDP, a window, a display, a capture card, a file, an address) and *Show it*. *Cues*: set the look, *Record*; **GO** fades to the next. A cue can also send a command to Deckboy, or by OSC or UDP, and cues can be taken from outside (*Preferences*): `/genesis/go`, `/genesis/back`, `/genesis/cue <n>`. See [SHOW_EVENT_OPERATION.md](SHOW_EVENT_OPERATION.md).

# Photo

## Views

Move the 3D view until it looks right, then *Save this view* (also the first card in the tray). Click a view to go to it; select it to change its *Lens* and *Cut away nearer than*, which hides a wall in front of it. **Plans and sections** makes views that cut the building open. **Put it in a photo of the site** (with a view selected) sets the design into a photograph: match the horizon and the camera height. See [CAMERAS.md](CAMERAS.md) and [PHOTO_MATCHING.md](PHOTO_MATCHING.md).

## Style

![Styles, each drawn on your own view](screenshots/page_style.jpg)

A style belongs to a view. Click one in the tray: natural, crisp daylight, cinematic, black and white, pencil sketch, watercolour, clay model and more, each shown on your own view. Then change *Light and colour*, *Lens*, *One colour* (the rest goes grey), *Sharpness and grain*, *Drawn and painted*, a *Title* or a *Logo*. **Keep this style** saves it for other views.

## Render

The **Render** button, top right (F12), has what most pictures need: *Quick look* (as the 3D view shows it, in seconds), *Presentation* and *Print* (photoreal, with Cycles or Eevee, and about how long it will take on this computer). Go on working while it renders. The picture opens over the 3D view: *Before / after* compares it with the last one of the same view, *Enlarge* doubles it, *Save a copy* writes PNG, JPG or WebP.

This page has everything:

- *Renderer*: *Real-time*, *Eevee* (fast, photoreal) or *Cycles* (path traced, the most real); the *View*, the *Size* (HD to 8K) and the *Quality*. *Light patterns from glass and water* are caustics, with Cycles.
- **All the way round (360°)**: a panorama, in stereo for headsets, or a virtual tour of every view.
- **Sun study and passes**: the shadows at 9, 12 and 15 o'clock; depth, normals, masks and more as separate pictures, in one EXR with Cryptomatte.
- **Light mixer**: change each group of lights after the render (Cycles).
- **Make it larger (AI)**: ×2 or ×4, on this computer.

See [RENDERING.md](RENDERING.md), [PANORAMA.md](PANORAMA.md) and [AI_UPSCALING.md](AI_UPSCALING.md). **Photoreal**, over the 3D view (F10), shows Cycles or Eevee in the view while you work.

# Film

![The Film page, with the timeline](screenshots/page_film.jpg)

**Fly through your views**: pick two or more saved views, set the *Length*, *Add this shot*. *Play* shows the film; *Render the film* makes the MP4, with the renderer chosen under *Photo > Render*. A film that was stopped carries on where it stopped.

- **Transitions and music**: cuts, dissolves, fades, a soundtrack.
- **Circle round something**, **Time-lapse of the sun**.
- **People and traffic on the move**: *Draw a path* (click points, Enter), select what should travel and the path, *Put selection on it*. Walkers walk in step with the ground they cover. *Draw traffic* fills a road.
- **Build it up in phases**: things that rise, grow or appear one after another.

The **timeline** (*View > Timeline*, Ctrl+T) has the shots and titles, and moves anything by keys: *Key it* (K) at two moments. See [MOVIE_AND_ANIMATION.md](MOVIE_AND_ANIMATION.md).

# Share

**Walkthrough.** *Write the web walkthrough* makes a folder that any browser opens, and a headset's browser in VR: give it a *Title*, and choose *Light* (*As it is* takes seconds; *Baked* is lit by Cycles, in minutes to hours, once). *Open it in the browser*; *Show it on a headset or a phone* serves it to your Wi-Fi. Put the folder on any web server to share it.

- **What visitors can use**: a plan, measuring, VR, the tour, and how it starts.
- **Hotspots**: a note, a picture, a film, a link.
- **Materials to choose from** and **Alternatives**: finishes and furniture the visitor can try.
- **Sound**.

See [WEB_WALKTHROUGH.md](WEB_WALKTHROUGH.md). To walk through it yourself: *View > Walk Through on This Screen* (F9) or *on a Headset (VR)* (Shift+F9): [VR_WALKTHROUGH.md](VR_WALKTHROUGH.md).
