# Installing on Linux

For 64-bit Intel and AMD computers with glibc 2.31 or newer (Ubuntu 20.04, Debian 11 and later). Tested on Ubuntu 24.04, the base of Kubuntu 24.04, without a graphics card.

Everything is inside both packages: the render engines, FFmpeg, the enlarger, the PDF and DWG readers. They take about 2 GB.

## Debian, Ubuntu, Kubuntu, Mint: the .deb

```bash
sudo apt install ./oriel_1.0.0-rc7_amd64.deb     # and the few system libraries it uses
oriel                                            # or from the applications menu
sudo apt remove oriel                            # to take it away again
```

It goes to `/opt/oriel`. A newer version installs over it.

## Any distribution: the AppImage

One file; nothing is installed and no administrator is needed.

```bash
chmod +x Oriel-1.0.0-rc7-x86_64.AppImage
./Oriel-1.0.0-rc7-x86_64.AppImage
./Oriel-1.0.0-rc7-x86_64.AppImage "$HOME/Documents/Oriel Projects/Museum hall"   # with a project open
./Oriel-1.0.0-rc7-x86_64.AppImage --install-shortcut                             # into the applications menu
./Oriel-1.0.0-rc7-x86_64.AppImage --remove-shortcut
```

If it says FUSE is missing: `sudo apt install fuse3`, or add `--appimage-extract-and-run`.

## The graphics card

Oriel draws with Vulkan 1.2, and falls back to OpenGL where there is none. *Tools > Graphics Card…* says what it is using.

- **NVIDIA**: `sudo ubuntu-drivers install`, then restart. Cycles renders with OptiX (RTX cards) or CUDA; driver 535 or newer. Films are encoded on the card.
- **AMD**: Mesa draws the view (`sudo apt install mesa-vulkan-drivers`). For Cycles on the card, AMD's HIP runtime: `sudo apt install libamdhip64-dev`, or from AMD (ROCm).
- **Intel Arc**: Mesa, and for Cycles `sudo apt install intel-opencl-icd libze1`.
- **None** (a server, a virtual machine): the processor draws everything. It works, slowly.

## Check it

`oriel --headless -- --smoke --expect-library` ends with `GENESIS_SMOKE RESULT PASS`.

Settings, logs and your library are in `~/.local/share/Oriel/`. A headset: [VR_WALKTHROUGH.md](VR_WALKTHROUGH.md).
