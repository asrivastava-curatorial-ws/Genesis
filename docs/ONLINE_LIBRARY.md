# The online library

*Build > Objects > Get more* brings models, materials and skies from three free libraries into **your own library**, where every project can use them:

| Source | What | Licence | Account |
|---|---|---|---|
| **BlendKit** (blendkit.com, formerly BlenderKit) | tens of thousands of models, materials and skies; many free, more for subscribers | royalty-free or CC0, shown with each asset | a free BlendKit account to download |
| **Poly Haven** (polyhaven.com) | skies (HDRIs), scanned materials, models | CC0 (public domain); powered by Poly Haven | none |
| **ambientCG** (ambientcg.com) | materials, skies, some thirty models (fruit, bread, a tree stump) | CC0 | none |

Choose where from and what, search (or leave the search empty to see the most popular), pick one, choose a size (1k, 2k, 4k) and **Download to my library**. Then:

- a **model** is under *Objects*, kind *Your own*, in its category, ready to place. The search there also knows what a thing is called: "couch" finds the sofas;
- a **material** is among the materials in the tray, projected in world space at its real size;
- a **sky** is in the list of skies under *Light*.

What Oriel does with a model on the way in:

- a file with **several versions of one thing** side by side (five ferns, a bin both new and rusty) becomes as many models, each standing where you put it. Plants that came together are painted together, mixed, as they grow;
- **a tree of a million triangles and more** is made light by the built-in engine: two leaves in five, a little larger, with fewer triangles each. From where people stand it looks the same, and a scene can have dozens of them;
- **glass** is made real glass, also where the file only names it so, and leaves are cut out along their edge, so they throw shadows.

Each one carries its licence record (source, author, licence, attribution if needed) beside it, as every asset in Oriel does.

## BlendKit

BlendKit works through its own small **Client** program, the one its Godot, Blender and other add-ons use. The first time you press **Connect to BlendKit**, Oriel downloads the Client (about 25 MB) from BlendKit's own release on GitHub, checks it against its fingerprint, and keeps it in `~/.local/share/Oriel/tools/blendkit/`. **Log in** opens BlendKit's login page in your browser; when you are logged in there, Oriel notices. *Free only* (on by default) shows the free assets.

Models come as glTF files BlendKit makes for Godot. Materials and skies come as Blender files: Oriel's built-in Blender engine turns a material into its pictures (colour, roughness, normal) and a sky into an `.hdr`.

## The whole library in one click

*The whole library in one click…* (also *Tools > Asset Library…*) gets a library that was **chosen by hand**, or all there is: skies for every time of day, the materials buildings and sites are made of, furniture, lamps, plants, trees and the small things that make a room look lived in. The list is `addons/genesis/data/starter_pack.json`; each size has what the smaller ones have, and more.

| Size | Skies | Materials | Models | To fetch | On the disk |
|---|---|---|---|---|---|
| *A taste* (`small`) | 4 | 18 | 42 | 170 MB | 250 MB |
| *Standard* (`standard`) | 16 | 64 | 150 | 1.6 GB | 2.4 GB |
| *Large* (`large`) | 32 | 223 | 266 | 5.7 GB | 8 GB |
| *Everything* (`everything`) | all | all | all | about 30 GB | about 32 GB |

On a computer with a graphics card it takes less: the materials' pictures are kept the way the card reads them, half the size.

A thing longer than 60 cm comes with 2k pictures, a smaller one with 1k, which is as fine on it.

It is fetched while you work, four things at a time; the bar along the bottom says how far it is. *Pause* stops it, and it carries on from there, another day too. *Everything* is whatever the sources have by then.

With BlendKit connected and logged in, the standard and large sizes also get BlendKit's best free models (sofas, chairs, tables, beds, desks, kitchens, plants, trees, lamps, cars) and materials: modern sofas, beds and kitchens are what Poly Haven has least of.

### From a terminal

The same library, without opening Oriel (for a computer that is left to download overnight, or a slow line):

```bash
oriel --get-assets --size standard                               # the .deb; or ./Oriel-1.0.0-rc7-x86_64.AppImage --get-assets …
oriel --get-assets --size everything                             # for a night
oriel --get-assets --list                                        # what it would get, nothing downloaded
oriel --get-assets --only skies --size large
```

`--get-assets` runs `oriel_assets.py` with Oriel's own Python, so nothing needs installing. From the source, it is `python3 tools/oriel_assets.py` (Python 3.8 or newer, standard library only, Linux, Windows or macOS). Oriel adds what the script downloaded to the library the next time it starts. BlendKit's assets need its Client and a login, so they come through that page. On Windows: `& "$env:LOCALAPPDATA\Programs\Oriel\engine\python\python.exe" "$env:LOCALAPPDATA\Programs\Oriel\tools\oriel_assets.py" --size standard`.

## Ready-made packs

Five packs with the *Large* size's 266 models and 223 materials, and 16 skies, ready to use, are on [Oriel's release page](https://github.com/asrivastava-curatorial-ws/Genesis/releases) for computers that cannot reach the sources, or to have it all at once. Each works by itself: *Tools > Asset Library… > Add a pack…* takes one, or all of them at once. All CC0.

| Pack | What is in it | Size |
|---|---|---|
| `Oriel-Assets-1-Furniture-and-Lamps.zip` | 98 models: sofas, chairs, tables, desks, shelves, cupboards, lamps | 295 MB |
| `Oriel-Assets-2-Small-Things.zip` | 124 models: pictures, vases, books, clocks, tools, crates, street furniture | 278 MB |
| `Oriel-Assets-3-Garden.zip` | 44 models, 131 with their versions: trees, shrubs, flowers, potted plants, rocks, gates, roller shutters | 400 MB |
| `Oriel-Assets-4-Materials-and-Skies.zip` | 64 materials at 2k, 16 skies: the *Standard* size's | 233 MB |
| `Oriel-Assets-5-More-Materials.zip` | 159 more materials at 2k | 413 MB |

The first four are the ones to begin with. A material takes about 28 MB in the library once Oriel has made it (half that with a graphics card), so the two packs of materials want 6 GB of room.

```bash
gh release download v1.0.0-rc7 -R asrivastava-curatorial-ws/Genesis -p 'Oriel-Assets-*.zip'
mkdir -p ~/.local/share/Oriel/library
for p in Oriel-Assets-*.zip; do unzip -nq "$p" -d ~/.local/share/Oriel/library; done    # or Add a pack…
```

## Packs of your own: a library in one file

For computers without internet, for colleagues, or to offer for download: *Tools > Asset Library… > Save as a pack…* writes your library as a single `.zip`, and *Add a pack…* brings one or several in, in the background, on Linux or Windows.

- What the library has already is left as it is, and what came in a pack is not fetched again later.
- Only what may be passed on goes into a pack: what is CC0, under a Creative Commons licence that allows it, or your own work. BlendKit's models stay out.
- A pack holds the library's own folders, so it may as well be unpacked into the library folder by hand; Oriel takes it up when it starts next:

```bash
unzip -n My-library.zip -d ~/.local/share/Oriel/library                         # Linux
tar -xf My-library.zip -C "$env:APPDATA\Oriel\library"                          # Windows (PowerShell; make the folder first)
```

- From a pack comes only what a library is made of: a model with a program inside it, or a file for another folder, is left out.

## Your downloads are safe

- **Nothing half-written is ever used.** Every file is written as `name.part`, and becomes `name` only when it is whole and matches the checksum the source publishes (Poly Haven's MD5s, BlendKit's Client fingerprint).
- **A stop loses nothing.** Press *Pause* or *Stop*, close Oriel, lose the connection, or press Ctrl+C in the script: what was downloaded stays, and the next try carries on from where it stopped (HTTP ranges), file by file and asset by asset.
- **Server limits are waited out.** When a server says "too many requests" (HTTP 429) or "busy" (503), Oriel waits as long as it asks, says so, and carries on; a source that cannot be reached at all is left for the next run instead of holding everything up.
- **Nothing is downloaded twice.** What is already here and checks out is kept.
- **A record of everything**: `library/online/manifest.json` lists every asset with its source, licence, author, files and state (complete, or unfinished and why). It is written to a new file and then moved into place, with the previous one kept as `manifest.json.bak`, so a crash or a full disk never leaves it broken.
- **The disk is kept free**: once Oriel has made a material or a model of what it fetched, the originals are let go. (The skies are used as they are.)

The library is `~/.local/share/Oriel/library/` (Windows: `%APPDATA%\Oriel\library`). *Tools > Asset Library…* can keep it on another disk, and opens its folder. To move it to another computer, copy the folder.
