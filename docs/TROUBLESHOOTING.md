# Troubleshooting

**Where is the log?** Help > Show the Log Folder (`~/.local/share/Oriel/logs/`, `%APPDATA%\Oriel\logs\`). The Console panel shows the same, live; *Copy* puts it on the clipboard. Help > About > *Copy diagnostics* gives the program, engine, OS, CPU and GPU.

**Is everything working on my computer?** *Tools > What Oriel Uses… > Try them all* renders with Cycles and Eevee, encodes a film, enlarges a picture and reads a PDF and a DWG, and says what worked; *Copy as text* puts the report on the clipboard. From a terminal: `oriel -- --check report.txt` (Windows: `& "$env:LOCALAPPDATA\Programs\Oriel\Oriel.console.exe" -- --check report.txt`). `--headless -- --smoke` tests the program itself: it makes and deletes a project of its own and ends with `RESULT PASS` or the checks that failed.

**It is slow, or it says "No graphics card".** *Tools > Graphics Card…* says what Oriel is using and what to do. Usually the card's driver is missing; on a laptop with two cards, Windows may have given Oriel the smaller one (*Settings > Display > Graphics*, add `Oriel.exe`, *High performance*).

**It will not start / a black window.** Usually the graphics driver: Oriel needs Vulkan 1.2. Check `vulkaninfo --summary` (Linux) or update the GPU driver (Windows). Without a GPU, Mesa's lavapipe works (slowly).

**The settings file could not be read.** It was kept as `settings.json.bad` and defaults are used; nothing else is lost.

**Files are missing when a project opens.** File > Find Missing Files… and choose a folder to search.

**My own model or sky is not in the list.** Close and open the project. Your library is in `~/.local/share/Oriel/library/` (Linux) or `%APPDATA%\Oriel\library\` (Windows); a model needs its `.license.json` beside it to be listed.

**A model looks too big, too small, or lying down.** Bring it in again with the right unit and *Up is Z* (CAD and SketchUp exports).

**A .blend will not come in.** Oriel's built-in engine reads `.blend` files saved by Blender 5.2 or older; a file from a newer Blender may need that Blender installed (set its place in *Preferences*). With Ubuntu's Blender package, the message may say its glTF exporter needs numpy: `sudo apt install python3-numpy`, or use Blender from blender.org.

**A scene opened with "things this scene uses are not on this computer".** Usually the downloaded library (photographed skies, scanned materials, the plant library), which this build does not include. The scene opens with stand-ins where it can (bundled trees and shrubs, Oriel's own sky, drawn material textures) and empty markers for other models. The Console lists every missing file. Saving keeps the references, so nothing is lost: install the library (`tools/setup.py`, then build again) or put the missing files back, and they return. For files of the project's own, use File > Find Missing Files….

**Unsaved work after a crash.** Open the project; Oriel offers it.

**Show cues from outside do nothing.** Preferences > tick *Take show cues from outside*, check the port, and that the scene has a cue list with cues.

**The 3D view is slow in a large scene.** *Build > Import > Make a heavy scene lighter > Count the scene* says what is heaviest. Show heavy things you are not working on as boxes (*Show selection as boxes*; renders still show them in full), give models brought in with an older version their lighter versions (*Lighten the project's models*), and lower *Preferences > 3D view quality*. See [PERFORMANCE.md](PERFORMANCE.md).

**Nothing shows in the headset.** An OpenXR runtime must be running, with the headset connected to it, before *View > Walk Through on a Headset (VR)* is chosen: WiVRn, or SteamVR with ALVR, for a Meta Quest. Oriel says "No headset answered" and walks on the screen instead when there is none. See [VR_WALKTHROUGH.md](VR_WALKTHROUGH.md).

**Photoreal in the view shows nothing, or "Handing the scene to the engine…" for a long time.** The engine is reading the scene: a large scene takes as long as the start of a render. The words at the top of the 3D view say what it is doing; a failure is said there too, and in the Console.

**A model in IFC, USD, Collada or 3DS does not come in.** These are converted by the built-in engine, which comes with Oriel; a copy built from source without the engine (`tools/build_engine.sh`) reads GLB, glTF, FBX and OBJ only, and says so.

**The library stopped half-way.** *Tools > Asset Library… > Carry on* goes on where it stopped; nothing is fetched twice. If a source cannot be reached, a firewall or a proxy may be in the way: `api.polyhaven.com`, `dl.polyhaven.org` and `ambientcg.com` have to be allowed.

**Windows says it protected my PC.** The installer is not code-signed. *More info > Run anyway*, after checking its SHA-256 if you like: `Get-FileHash Oriel-…-setup.exe`.

**A film's keys do nothing.** Keys play when the film's time moves: drag in the timeline's ruler, or press Play. An object with keys is where its keys say at that time; move it and press *Key it* (K) again to change a key, or it goes back when the time moves.

