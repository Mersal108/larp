LarpCity v1.2.4 - play fork package (Windows NVIDIA) - GPL-3.0-or-later
======================================================================

This is NOT an official LarpCity build. It comes from the fork
https://github.com/Mersal108/larp . Official LarpCity builds come only
from https://github.com/larpcity/larp/releases .

It is the LarpCity v1.2.4 package with a few changes to how the game is
started. README.txt (LarpCity's own) still applies: read it for the
install steps, updating and controls. No game files are in this package.

WHAT THE FORK CHANGED
---------------------
In the release's zip, bin\larp.exe and bin\shader-replace are LarpCity
v1.2.4's, byte for byte. BUILD.txt says which exe this folder holds and
its SHA-256. The fork changed one file and added two:

- bin\launch.ps1, one marked block:
    * LARP_D3D12_DRED=1: after a GPU "device removed" crash, play.log
      names the command and the address it stopped at (small CPU cost).
    * LARP_DISPLAY_MODE=borderless: starts in borderless fullscreen
      (Alt+Enter toggles it).
    * 6 shader compile workers, not 4, on a PC with 16 GB of RAM and 8 or
      more logical processors. Every other PC keeps larp's own count.
      If RAM runs out during the first start, delete that line.
  Delete the whole block to get LarpCity's own launcher back.
- 2-Fix-NVIDIA-ShaderHeap-RunAsAdmin.bat: sets the NVIDIA driver's
  shader heap for larp.exe (step 3 of README.txt) from a double-click.
  Right-click it, "Run as administrator", once. A driver update can set
  the heap back to 512 MiB: run it again after one.
- This file.

BLOCKY SUN SHADOWS (NVIDIA)
---------------------------
LarpCity lists them as a known issue that v1.2.4 does not fix. This fork
does not change any shader code, so it does not fix them either.

PROBLEMS
--------
First delete the fork's block in bin\launch.ps1 and try again. If the
problem is still there, it is LarpCity's: see README.txt for how to
report it. If it is gone, the fork's block caused it: leave it out.
