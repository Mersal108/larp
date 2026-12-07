# Task: install the play fork's LarpCity package on this PC, then start the game

You are on a Windows PC that should run a console game through LarpCity ("larp"), a Rust compatibility layer that translates the console's shaders and runs the title on D3D12. Install the package of the fork https://github.com/Mersal108/larp (release `v1.2.4-play.1`), set it up and start the game. Everything you need is in this message.

The user wants this done, not investigated. Make reasonable assumptions, run no test loops, and ask only for the things only they can do (marked **ask the user**).

## What the package is

- LarpCity v1.2.4 for Windows with an NVIDIA card. `bin\larp.exe` (SHA-256 `81C91BD9CB52651537B29D1D1E05B83B15B553514357D7AD21EEED4DB2C8F897`) and `bin\shader-replace\` are LarpCity's official files, unchanged. It is not an official LarpCity build; those come only from https://github.com/larpcity/larp/releases.
- The fork adds a block to `bin\launch.ps1` (device-removed diagnostics, borderless fullscreen, 6 shader compile workers on a 16 GB PC with 8 or more logical processors) and `2-Fix-NVIDIA-ShaderHeap-RunAsAdmin.bat`.
- **Blocky sun shadows on NVIDIA are not fixed.** LarpCity's v1.2.4 notes list them as a known issue. v1.2.4 has two earlier fixes in that area that a v1.2.0 build lacks (`3782be1c`, exact 32-lane forms for shadow, reflection and probe compute passes; `3a4c0c78`, static samplers in one fixed order on Windows NVIDIA). Do not tell the user the squares will be gone.
- Tried on the PC this setup comes from, without effect, do not repeat: `shadow_soft_shadows = low` (removes nearly all sun shadows), `LARP_NVIDIA_SHADOW_REPLACE=o3`, Series X instead of Series S.

## Steps

`<PKG>` is the playable package folder: the one holding `series-s.cmd`, `series-x.cmd`, `configure.cmd`, `bin\larp.exe`, and after the first start `cache\` and `data\`.

### 1. Look first

- Find `<PKG>`. If a quick search does not find it, **ask the user** where it is, or whether the game has ever been set up on this PC.
- Card and driver: `Get-CimInstance Win32_VideoController | Select-Object Name, DriverVersion`. **If the card is an AMD Radeon, stop and tell the user:** this package is for NVIDIA; AMD uses LarpCity's `v1.2.4-amd` pre-release.
- If there is a package, read `<PKG>\BUILD.txt`. If its first line names the play fork `v1.2.4-play.1`, skip to step 4.
- The game must not be running: `tasklist /FI "IMAGENAME eq larp.exe"`. If it is, **ask the user** to close it with Alt+F4 or the window's close button.

### 2. Back up (skip on a PC with no package yet)

```powershell
$pkg = '<PKG>'
New-Item -ItemType Directory -Force "$pkg\backups\bin-before-play", "$pkg\backups\data-before-play" | Out-Null
Copy-Item "$pkg\bin\larp.exe", "$pkg\bin\launch.ps1", "$pkg\BUILD.txt" "$pkg\backups\bin-before-play\"
Copy-Item "$pkg\data\*" "$pkg\backups\data-before-play\" -Recurse
```

`data\` holds the saves and settings (under one folder named after the title's id: `saves`, `storage` and `settings.ini`; `saves` and `storage` always travel together).

### 3. Install

```powershell
gh release download v1.2.4-play.1 -R Mersal108/larp -p "*.zip" -D <empty scratch folder>
# without gh: https://github.com/Mersal108/larp/releases/download/v1.2.4-play.1/larp-v1.2.4-play.1-windows-nvidia.zip
Get-FileHash <zip> -Algorithm SHA256     # compare with the SHA-256 in the release notes
Expand-Archive <zip> -DestinationPath <scratch folder>\new     # gives <scratch folder>\new\Larp
```

- **No package on this PC:** move `<scratch folder>\new\Larp` to where the user wants it (not inside the game's folder, not inside a checkout of the larp source). That folder is `<PKG>`. Then **ask the user** to run `configure.cmd` once and pick their game folder (the one containing `game_scarlett_master.exe`). It writes `game-dir.txt`.
- **Existing package, LarpCity v1.2.0 or later:** copy the new files over it. The zip holds no saves, cache, `game-dir.txt` or `controls.ini`, so those stay; `options.ini` is left out because the user may have edited it.

  ```powershell
  Get-ChildItem '<scratch folder>\new\Larp' | Where-Object Name -ne 'options.ini' | Copy-Item -Destination '<PKG>' -Recurse -Force
  ```

  If the old `bin\launch.ps1` (now in the backup) had lines of the user's own, add them again below the fork's block.
- **Existing package older than v1.2.0:** keep it as it is. Put the new `Larp` folder beside it under another name and **ask the user** to run `update-from-old-folder.cmd` in the new folder and to choose Copy when it asks. The new folder is `<PKG>` from here on.

### 4. NVIDIA shader heap

```powershell
& "<PKG>\bin\larp.exe" nv-profile            # shows the current value; no admin needed
```

If it is not 2048 MiB (1024 on a card with 8 to 10 GB), **ask the user** to right-click `<PKG>\2-Fix-NVIDIA-ShaderHeap-RunAsAdmin.bat`, choose "Run as administrator" and pick their card's size. Your shell is not elevated. Then run the line above again to check. The default 512 MiB can end a session with device-removed `0x887A0005`, and a driver update can set it back to 512.

### 5. Start the game

**Before starting, tell the user how long the first start takes.** A new `larp.exe` (and a new NVIDIA driver) compiles all of about 89,000 pipelines anew. The window opens and the game sits on its start screen at 60 fps with 11 draws per frame; input is held until the compile is done. This is normal, not a hang, and the window must stay open. Measured on a Ryzen 5 9600X with 16 GB RAM and an RTX 5060 Ti 16 GB: about 20 minutes for the first 1,900 or so heavy compute pipelines on 4 workers, then 26 minutes for the other 87,100 on 6 workers, arriving in bursts. Say "about 45 minutes on similar hardware, less with more cores and RAM". Later starts reuse the cache.

The user can double-click `<PKG>\series-s.cmd` (Xbox Series S profile, LarpCity recommends it for cards with 6 to 12 GB) or `<PKG>\series-x.cmd` (Series X). The profile does not change the compile time. If the user has no preference, use Series S.

To start it yourself, use PowerShell and the absolute path. A bare file name with a working directory did not start it:

```powershell
Start-Process -FilePath "cmd.exe" -ArgumentList '/c', '"<PKG>\series-s.cmd"' -PassThru
```

That runs `bin\launch.ps1 -SeriesS`, which starts `bin\larp.exe run "<game folder>\game_scarlett_master.exe" --execute --console series-s -- -skipToIIS`.

Watch `<PKG>\logs\play.log.err` (UTC timestamps, ANSI colour codes; it is merged into `play.log` when the game exits). Wait in the background; do not block on long sleeps.

```powershell
Get-Content "<PKG>\logs\play.log.err" -Tail 80 | Select-String 'being made' | Select-Object -Last 1
```

The periodic fps line ends with `(N being made)`. The compile is finished at `(0 being made)`. Then tell the user the game is ready and to press Start.

Lines that show a healthy start:

```
shader replacements: folder read ... usable=86 ... refused=0
static samplers: made first, in a fixed order (NVIDIA) samplers=25
host device: wave lanes min=32 max=32
host pipeline workers: started workers=<n> ...
```

The `static samplers` line shows that a v1.2.2 or later exe is running. For real failures search for `Z +ERROR |device removed|removed the device|device hung|panicked`. Do not search for `0x887A`: a harmless `[advisor]` line about the shader heap contains it. These warnings appear at every start and can be ignored: `rpcrt4.dll` refused, no `controls.ini`, `SDL3.dll` not found, title slots past 606,782 read null.

### 6. Report to the user

- What is installed (`BUILD.txt`, the exe's SHA-256) and where the backups are.
- The shader heap value and the worker count from the `host pipeline workers` line.
- Whether the compile finished, how long it took, and any error lines.
- That the square shadows are a known open issue in LarpCity v1.2.4 and may still be there.

## Rules

- Never delete or scan `<PKG>\cache` (deleting forces a full recompile; a recursive scan takes minutes).
- Do not change `settings.ini`, shadow settings or the NVIDIA driver.
- The user starts playing as soon as the window responds. Do not send keys or clicks to the game window.
- The game closes cleanly only on a real Alt+F4 or the close button. If you must end it from a script, kill `larp.exe`, and only after checking that nothing under `<PKG>\data` was written in the last few seconds.
- To roll back: with the game closed, copy `larp.exe` and `launch.ps1` from `<PKG>\backups\bin-before-play\` back to `<PKG>\bin\`. Expect another full recompile if the exe changes.
- Do not file issues or pull requests with LarpCity for this fork's changes. For a LarpCity problem, read its `AGENTS.md` first.

## If the user says the squares are still there

Do not start changing settings. LarpCity's v1.2.4 notes name three pull requests that target them and still need in-game testing: `#2586`, `#2206`, `#521`. A newer LarpCity release may carry them: check https://github.com/larpcity/larp/releases first.

Three further leads come from reading the code on the PC this setup comes from. None is tested:

1. `shaders/replace/191ecaed66eea3b1.compute.hlsl` lines 185 and 186 read and write the tile flag word through `RWBuffer<float4>` although the view is `R32_UINT` (LarpCity commits `1903165` and `11db1ac` fixed the same kind of bug elsewhere).
2. On NVIDIA the host view heap holds 1,000,000 views, so title slots past 606,782 of 1,245,184 read null (`crates/larp-gpu/src/descriptor/host.rs`).
3. A diagnostics build (`cargo build --release -p larp --features diagnostics`, then `LARP_CAPTURE=<folder>` and a file named `now` in that folder) writes every render target of one frame as PNG, which shows the pass the squares come from. Start with this one.
