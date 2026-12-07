# The play fork: LarpCity v1.2.4 with one PC's launch setup

This branch (`play`) is [LarpCity](https://github.com/larpcity/larp) at tag `v1.2.4` (Windows, NVIDIA) with the launcher changes one PC plays with, packed so that another PC gets the same setup from one zip.

It is **not an official LarpCity build**. Official builds come only from [larpcity/larp releases](https://github.com/larpcity/larp/releases). No game files are in this repository or in its release: you need your own copy of the game.

## What is different from LarpCity v1.2.4

No Rust code and no shader is changed. In the release's zip, `bin\larp.exe` and `bin\shader-replace\` are LarpCity v1.2.4's files, byte for byte (exe SHA-256 `81C91BD9CB52651537B29D1D1E05B83B15B553514357D7AD21EEED4DB2C8F897`, the value LarpCity's own `BUILD.txt` gives). The fork's files are in [`play/overlay`](overlay) and are copied over the package:

| File | What the fork does |
|---|---|
| `bin\launch.ps1` | Adds 17 lines to LarpCity's launcher: one marked block and a line that prints the worker count. The block sets `LARP_D3D12_DRED=1` (after a GPU device-removed crash the log names the command and the address it stopped at, small CPU cost), `LARP_DISPLAY_MODE=borderless` (starts in borderless fullscreen), and 6 shader compile workers on a PC with 16 GB of RAM and 8 or more logical processors, where larp picks 4. Every other PC keeps larp's own worker count. Delete the block to get LarpCity's launcher back. |
| `2-Fix-NVIDIA-ShaderHeap-RunAsAdmin.bat` | New in the package root. LarpCity's helper from `docs/launchers`, with its title and closing text changed to fit this package. It sets the NVIDIA driver's shader heap for `larp.exe` to 2048 or 1024 MiB. |
| `README-PLAY-FORK.txt` | New. Says the above inside the package. |
| `BUILD.txt` | Written by `make-package.ps1`: names the fork, its commit and the exe. |

### Blocky sun shadows on NVIDIA are not fixed

LarpCity's v1.2.4 release notes list blocky sun shadows on NVIDIA as a known issue that the release does not fix. This fork changes no shader code, so it does not fix them either.

v1.2.4 does contain two earlier LarpCity fixes in that area, which a v1.2.0 build lacks: `3782be1c` (in v1.2.1 and later, exact 32-lane forms for reflection, probe and shadow compute passes that were approximated before) and `3a4c0c78` (in v1.2.2 and later, static samplers made in one fixed order on Windows NVIDIA). Whether they remove the square blocks on the PC this setup comes from has not been confirmed on screen.

## Run it

For an NVIDIA card on Windows 10 or 11. With an AMD Radeon card, use LarpCity's own `-amd` release instead.

1. Download `larp-v1.2.4-play.1-windows-nvidia.zip` from this fork's [Releases](https://github.com/Mersal108/larp/releases) page. The release notes give its SHA-256; compare with `Get-FileHash .\larp-v1.2.4-play.1-windows-nvidia.zip -Algorithm SHA256`.
2. Extract it anywhere outside the game's folder. You get a `Larp` folder.
3. Run `configure.cmd` once and pick your game folder (the one with `game_scarlett_master.exe`).
4. Right-click `2-Fix-NVIDIA-ShaderHeap-RunAsAdmin.bat`, choose **Run as administrator**, and pick your card's memory size. Without it the driver's default heap of 512 MiB can end a session with device-removed `0x887A0005`. A driver update can set the heap back to 512 MiB, so run it again after one.
5. Start `series-s.cmd` (Xbox Series S profile, LarpCity recommends it for cards with 6 to 12 GB of memory) or `series-x.cmd`.
6. Let the first start finish. It compiles about 89,000 pipelines while the game waits on its start screen; that is not a hang. Later starts reuse the cache.

`README.txt` in the package is LarpCity's own and covers updating, controls and reporting.

**You already have a LarpCity v1.2.4 folder:** copy `bin\launch.ps1` and `2-Fix-NVIDIA-ShaderHeap-RunAsAdmin.bat` from the zip (or from [`play/overlay`](overlay)) into it. Nothing else differs.

**You have an older Larp folder:** extract the zip into a new, empty folder and run `update-from-old-folder.cmd` there. It brings your saves, settings and cache over.

## From a clone

```powershell
git clone https://github.com/Mersal108/larp.git
cd larp
powershell -ExecutionPolicy Bypass -File play\make-package.ps1 -Out D:\Games\Larp
```

`make-package.ps1` downloads the release's zip, checks it against the SHA-256 GitHub lists for it, extracts it to `-Out` and copies `play\overlay` from your checkout over it. No Rust is needed for this. `-Out` has to be a new or empty folder outside the checkout: larp refuses to keep its cache, saves and logs under a folder that has the `.larp-root` marker.

To also build the program yourself, add `-Build`:

```powershell
powershell -ExecutionPolicy Bypass -File play\make-package.ps1 -Out D:\Games\Larp -Build
```

This runs `cargo build --release -p larp` and puts your `target\release\larp.exe` and `target\shader-replace\` into the folder. It needs Rust (`stable`), the Visual Studio 2022 C++ Build Tools and a Windows 10/11 SDK with `dxc.exe`. A self-built exe shows `LarpCity dev` in the window title. The compiled replacement shaders depend on your `dxc` version: with the SDK on the PC this setup comes from, 174 of the 243 files differ in bytes from LarpCity's. That combination has not been run in the game.

`-Base <zip>` starts from a zip you already have (this fork's, or LarpCity's `larp-v1.2.4-windows-FULL.zip`) without downloading. `-Zip <file>` also writes the folder as a zip; the release's zip was made with `-Base larp-v1.2.4-windows-FULL.zip -Out ...\Larp -Zip ...`.

## Measured on the PC this setup comes from

Ryzen 5 9600X (12 threads), 16 GB RAM, RTX 5060 Ti 16 GB, 2560x1440. The first two rows are from driver 621.47 and a self-built exe of the same commit (`00af3db5`), not the official exe that is in the zip. The last row is from the build used before it (LarpCity v1.2.0 plus 7 commits, driver 617.14).

| What | Result |
|---|---|
| First start, all pipelines compiled anew | About 45 minutes: the first 1,900 or so heavy compute pipelines at about one a second on 4 workers, then the other 87,100 in 26 minutes on 6 workers. No errors. |
| Workers that fit in 16 GB | 6. With 8, RAM ran out; each worker more cost about 0.9 GB. |
| Shader heap at the driver's default 512 MiB | One session ended with `0x887A0005` after about an hour. At 2048 MiB a 91-minute session ended cleanly. |

## With an AI coding agent

[`install-prompt.md`](install-prompt.md) is a prompt to paste into an agent such as Claude Code on the PC where the game should run. It installs this package, sets it up and watches the first start.

## License and credits

GPL-3.0-or-later, as LarpCity ([LICENSE](../LICENSE)). All of the program is LarpCity's work and that of the projects it builds on; see the [credits in the main README](../README.md#credits-contributors--license). Changes in this fork were made on 2026-12-07.
