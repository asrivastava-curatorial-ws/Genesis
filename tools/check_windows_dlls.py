#!/usr/bin/env python3
"""Looks for libraries that a Windows folder needs and does not have.

    python3 tools/check_windows_dlls.py build/engine-windows build/tools-windows build/windows

Every program and library in the folder names the libraries it loads. Each of
those has to be in the folder too, or be a part of Windows itself (10 or newer).
Prints the ones that are neither, and who asks for them; the exit code is how
many of those are not a graphics driver's. Runs anywhere; needs pefile
(pip install pefile).
"""
import os
import sys

import pefile

WINDOWS = set("""kernel32 user32 gdi32 shell32 ole32 oleaut32 advapi32 shlwapi ws2_32 crypt32 bcrypt version winmm imm32
setupapi cfgmgr32 dwmapi dxgi d3d11 d3d12 opengl32 comctl32 comdlg32 mpr dbghelp rpcrt4 secur32 iphlpapi msvcrt ntdll
psapi userenv wldap32 normaliz uxtheme powrprof avrt mf mfplat mfreadwrite propsys ncrypt dnsapi netapi32 shcore wintrust
mfuuid avicap32 dsound ddraw d3d9 msacm32 dwrite d2d1 hid msimg32 bcryptprimitives cabinet msi pdh wsock32 winhttp
wininet gdiplus ucrtbase usp10 uiautomationcore""".split())
# These come with a graphics card's driver; who loads them does without when there is none.
DRIVERS = ("vulkan-1", "nvcuda", "nvml", "opencl", "ze_loader", "amdhip64", "sycl", "ur_", "pi_", "cudart", "nvrtc")


def libraries(path):
    pe = pefile.PE(path, fast_load=True)
    pe.parse_data_directories([pefile.DIRECTORY_ENTRY["IMAGE_DIRECTORY_ENTRY_IMPORT"]])
    for entry in getattr(pe, "DIRECTORY_ENTRY_IMPORT", []):
        yield entry.dll.decode("ascii", "replace").lower()


def main():
    missing = 0
    for root in sys.argv[1:]:
        files = [os.path.join(d, f) for d, _, fs in os.walk(root) for f in fs if f.lower().endswith((".dll", ".pyd", ".exe"))]
        have = {os.path.basename(f).lower() for f in files}
        wanted = {}
        for f in files:
            try:
                for lib in libraries(f):
                    wanted.setdefault(lib, []).append(os.path.relpath(f, root))
            except pefile.PEFormatError:
                pass
        gone = {n: w for n, w in wanted.items() if n not in have and os.path.splitext(n)[0] not in WINDOWS and not n.startswith("api-ms-win")}
        print("%s: %d programs and libraries, asking for %d" % (root, len(files), len(wanted)))
        for n in sorted(gone):
            driver = n.startswith(DRIVERS)
            missing += not driver
            print("  %s %s  <- %s%s" % ("a driver's:" if driver else "MISSING:", n, ", ".join(sorted(gone[n])[:3]), " and more" if len(gone[n]) > 3 else ""))
    print("Nothing is missing." if not missing else "%d missing." % missing)
    return missing


if __name__ == "__main__":
    sys.exit(main())
