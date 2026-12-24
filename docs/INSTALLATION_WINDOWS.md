# Installing on Windows 10 and 11

> **Not yet tried on Windows by its makers.** The installer is made on Linux, from Godot's official Windows program, the Blender Foundation's Windows engine and the Windows builds of the other parts. Please tell us what you find (*Help > About > Copy diagnostics*). `.github/workflows/packages.yml` installs it on a real Windows and runs its self-test and a Cycles render whenever a release is published.

## Install

Run `Oriel-1.0.0-rc7-windows-x64-setup.exe`. No administrator is needed: it goes to `%LOCALAPPDATA%\Programs\Oriel`, or where you choose (a folder of its own: in one that holds other things, it makes one), and needs about 1.8 GB. Everything is inside: the render engines, FFmpeg, the enlarger, the PDF and DWG readers, Microsoft's C++ runtime.

It is not code-signed, so SmartScreen may say that it does not know it: *More info > Run anyway*.

- A newer version installs over the older one.
- *Settings > Apps > Oriel* uninstalls it. Your projects, library and settings (`%APPDATA%\Oriel`) stay.
- Without a word, for many computers: `Oriel-1.0.0-rc7-windows-x64-setup.exe /S`, with `/D=C:\Programs\Oriel` last for another place.

## The graphics card

A card with Vulkan 1.2 and a current driver from NVIDIA, AMD or Intel. *Tools > Graphics Card…* says what Oriel is using.

- **NVIDIA**: Cycles renders with OptiX (RTX cards) or CUDA; driver 535 or newer.
- **AMD** (RX 5000 and newer): Cycles renders with HIP, which AMD's driver brings.
- **Intel Arc**: Cycles renders with oneAPI, which Intel's driver brings.
- A laptop with two cards: *Windows Settings > Display > Graphics*, add `Oriel.exe`, *High performance*.

## Check it

In PowerShell; it ends with `GENESIS_SMOKE RESULT PASS`:

```powershell
& "$env:LOCALAPPDATA\Programs\Oriel\Oriel.console.exe" --headless -- --smoke --expect-library
```

`Oriel.console.exe` is the same program with its messages in the terminal, for commands like this one.

The first *Show it on a headset or a phone* makes Windows ask whether Python may use the network: that is Oriel's own small web server. Allow it on private networks.
