# Puts a runnable Larp folder together from this checkout: a LarpCity v1.2.4 package with the play
# fork's files (play\overlay) copied over it. play\README.md says what the fork changes.
#
#   play\make-package.ps1 -Out D:\Games\Larp           the release's package, with this checkout's overlay
#   play\make-package.ps1 -Out D:\Games\Larp -Build    also builds larp.exe and the replacement shaders
#                                                      from this checkout and puts them in the folder
#
#   -Base <zip>   the package zip to start from: this fork's, or LarpCity's larp-v1.2.4-windows-FULL.zip.
#                 Without it, the zip of the release named by -Release is downloaded to target\play-package
#                 and checked against the SHA-256 GitHub lists for it.
#   -Build        needs Rust, the Visual Studio 2022 C++ Build Tools and a Windows SDK with dxc.exe.
#   -Zip <file>   also writes the folder as a zip, under the last part of -Out (the release uses Larp).
#
# -Out has to be new or empty, and outside this checkout: larp refuses to keep its cache, saves and logs
# under a folder that has the .larp-root marker. To move on from a folder you already play from, make a
# new one here and run its update-from-old-folder.cmd, which brings the saves, settings and cache over.
param(
    [Parameter(Mandatory = $true)][string]$Out,
    [string]$Base,
    [switch]$Build,
    [string]$Zip,
    [string]$Release = 'Mersal108/larp@v1.2.4-play.1'
)
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$work = Join-Path $repo 'target\play-package'
$forkRepo, $tag = $Release -split '@', 2
$Out = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Out)

for ($d = $Out; $d; $d = Split-Path -Parent $d) {
    if (Test-Path -LiteralPath (Join-Path $d '.larp-root')) { throw "$Out is inside the checkout $d; larp does not run from there" }
}
if ((Test-Path -LiteralPath $Out) -and (Get-ChildItem -LiteralPath $Out -Force | Select-Object -First 1)) {
    throw "$Out is not empty"
}

if (-not $Base) {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $asset = (Invoke-RestMethod "https://api.github.com/repos/$forkRepo/releases/tags/$tag").assets |
        Where-Object { $_.name -like '*.zip' -and $_.name -notlike '*UPDATE*' } | Select-Object -First 1
    if (-not $asset) { throw "release $Release has no package zip" }
    if ($asset.digest -notmatch '^sha256:[0-9a-f]{64}$') { throw "GitHub lists no SHA-256 for $($asset.name)" }
    New-Item -ItemType Directory -Force $work | Out-Null
    $Base = Join-Path $work $asset.name
    $sha = { 'sha256:' + (Get-FileHash -LiteralPath $Base -Algorithm SHA256).Hash.ToLowerInvariant() }
    if (-not (Test-Path -LiteralPath $Base) -or (& $sha) -ne $asset.digest) {
        Write-Host "downloading $($asset.name) ($([math]::Round($asset.size / 1MB)) MB) from $Release"
        $ProgressPreference = 'SilentlyContinue'
        Invoke-WebRequest $asset.browser_download_url -OutFile $Base -UseBasicParsing
        if ((& $sha) -ne $asset.digest) {
            Remove-Item -LiteralPath $Base
            throw "$($asset.name): the download does not have the SHA-256 GitHub lists ($($asset.digest))"
        }
    }
}
if (-not (Test-Path -LiteralPath $Base -PathType Leaf)) { throw "-Base is a package zip; $Base is not a file" }

$from = Join-Path $work 'base'
if (Test-Path -LiteralPath $from) { Remove-Item -LiteralPath $from -Recurse -Force }
Expand-Archive -LiteralPath $Base -DestinationPath $from
if (Test-Path -LiteralPath (Join-Path $from 'Larp\bin\larp.exe')) { $from = Join-Path $from 'Larp' }
if (-not (Test-Path -LiteralPath (Join-Path $from 'bin\D3D12\D3D12Core.dll'))) {
    throw "$Base is not a full package: no bin\D3D12\D3D12Core.dll in it"
}

$exeNote = 'the exe of ' + (Split-Path -Leaf $Base) + ', unchanged'
if ($Build) {
    Push-Location $repo
    try {
        & cargo build --release -p larp
        if ($LASTEXITCODE) { throw "cargo build failed (exit $LASTEXITCODE)" }
    } finally { Pop-Location }
    $exeNote = 'built with -Build from this checkout, as were the files of bin\shader-replace'
}

New-Item -ItemType Directory -Force $Out | Out-Null
Copy-Item (Join-Path $from '*') $Out -Recurse
if ($Build) {
    Copy-Item -LiteralPath (Join-Path $repo 'target\release\larp.exe') (Join-Path $Out 'bin\larp.exe') -Force
    Remove-Item -LiteralPath (Join-Path $Out 'bin\shader-replace') -Recurse -Force
    Copy-Item -LiteralPath (Join-Path $repo 'target\shader-replace') (Join-Path $Out 'bin\shader-replace') -Recurse
}
Copy-Item (Join-Path $PSScriptRoot 'overlay\*') $Out -Recurse -Force

$commit = $null
if (Get-Command git -ErrorAction SilentlyContinue) {
    $commit = (& git -C $repo rev-parse HEAD)
    if ($commit -and (& git -C $repo status --porcelain --untracked-files=no)) { $commit += ' with uncommitted changes' }
}
if (-not $commit) { $commit = 'unknown (not a git checkout)' }
$exeSha = (Get-FileHash -LiteralPath (Join-Path $Out 'bin\larp.exe') -Algorithm SHA256).Hash
@(
    "LarpCity v1.2.4 play fork ($tag) - Windows NVIDIA - not an official LarpCity build"
    'Official LarpCity builds come only from https://github.com/larpcity/larp/releases. This package is from the fork https://github.com/Mersal108/larp (see README-PLAY-FORK.txt).'
    "Fork commit: $commit"
    "larp.exe: $exeNote"
    "larp.exe SHA-256: $exeSha"
    'Shader Cache Impact: as LarpCity v1.2.4 (FULL vs v1.2.3: the first start rebuilds the shader cache once)'
) | Set-Content -LiteralPath (Join-Path $Out 'BUILD.txt') -Encoding ASCII

Write-Host "package: $Out"
Write-Host "larp.exe: $exeNote (SHA-256 $exeSha)"
if ($Zip) {
    $Zip = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Zip)
    if (Test-Path -LiteralPath $Zip) { Remove-Item -LiteralPath $Zip }
    & tar.exe -a -c -f $Zip -C (Split-Path -Parent $Out) (Split-Path -Leaf $Out)
    if ($LASTEXITCODE) { throw "tar.exe could not write $Zip (exit $LASTEXITCODE)" }
    Write-Host "zip: $Zip (SHA-256 $((Get-FileHash -LiteralPath $Zip -Algorithm SHA256).Hash))"
}
Write-Host 'next: run configure.cmd in that folder once and pick your game folder, then series-s.cmd or series-x.cmd (README.txt, README-PLAY-FORK.txt)'
