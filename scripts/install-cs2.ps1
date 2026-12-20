# Installs FrameWarp into CS2 (game\bin\win64), next to ReShade, and copies the WarpStrike test config.
#
#   powershell -ExecutionPolicy Bypass -File scripts\install-cs2.ps1
#   powershell -ExecutionPolicy Bypass -File scripts\install-cs2.ps1 -FrameWarpDir "C:\Downloads\FrameWarp-2.5.0"
#   powershell -ExecutionPolicy Bypass -File scripts\install-cs2.ps1 -CS2Dir "D:\SteamLibrary\steamapps\common\Counter-Strike Global Offensive"
#   powershell -ExecutionPolicy Bypass -File scripts\install-cs2.ps1 -Uninstall
#
# Before installing, it shows the risk notice (DISCLAIMER.md) and asks you to type YES.
# -AcceptRisk skips that question, for when you have already read and accepted it.
#
# If ReShade is missing next to cs2.exe, it offers to download the official installer (full add-on
# support) from https://reshade.me, checks its signature and opens it for cs2.exe. You finish it.
#
# -FrameWarpDir: an extracted FrameWarp release (the folder with FrameWarp.addon64 and XPAR.addonfx).
#                Without it, the build from scripts\build.ps1 is used (upstream\FrameWarp\build\Release).
#
param(
    [string]$FrameWarpDir,
    [string]$CS2Dir,
    [string]$SteamPath,
    [switch]$Uninstall,
    [switch]$NoConfig,   # don't copy cfg\warpstrike_test.cfg into CS2
    [switch]$AcceptRisk, # don't ask: you have read DISCLAIMER.md and accept it
    [string]$ReShadeSetup, # an already downloaded ReShade_Setup_<version>_Addon.exe to use instead of downloading
    [switch]$NoReShadeDownload # never offer to download ReShade; just stop and explain
)
$ErrorActionPreference = "Stop"
. "$PSScriptRoot\common.ps1"
$repo = Split-Path -Parent $PSScriptRoot

# Any other failure: one clear line, no stack trace. Copies made before the failure are rolled back below.
trap {
    Write-Host ""
    Write-Host "    XX  $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "    Stopped. Anything this script had copied was removed again; nothing else was changed."
    exit 1
}

if ($Uninstall) {
    & "$PSScriptRoot\uninstall-all.ps1" -CS2Dir $CS2Dir -SteamPath $SteamPath -KeepReShade
    return
}
Write-Host ""
Write-Host "WarpStrike risk notice (full text: DISCLAIMER.md)" -ForegroundColor Yellow
Write-Host "  - Start CS2 with this installed ONLY with the launch options: -insecure -dev"
Write-Host "  - Use a disposable test account with nothing of value, offline with bots only."
Write-Host "  - Uninstall after testing (scripts\uninstall-all.ps1), before using the account to play."
Write-Host "  - Even then, the account's safety is NOT guaranteed. No liability for any loss: you have been warned."
if (-not $AcceptRisk) {
    $answer = (Read-Host "Type YES in uppercase to accept and continue").Trim()
    if ($answer -cnotmatch '^YES$') { Write-Host "Installation cancelled. Expected uppercase YES. Nothing changed."; return }
}

Write-Step "Finding CS2"
$bin = Find-CS2BinDir $CS2Dir $SteamPath
if (-not $bin) {
    Stop-WithSteps "cs2.exe not found in the Steam libraries this PC can read." @(
        "Check that CS2 is installed and its drive is connected.",
        "Or pass the CS2 folder: -CS2Dir ""D:\SteamLibrary\steamapps\common\Counter-Strike Global Offensive""")
}
Write-Ok $bin

if (Test-CS2Running) { Stop-WithSteps "CS2 is running." @("Close CS2, then run this script again.") }

. "$PSScriptRoot\storage.ps1"
$layout = Get-Layout $bin
if (Test-Path -LiteralPath (Get-StorePath $layout)) { throw "Installation parked. Use -On instead." }
Write-Step "Checking ReShade"
. "$PSScriptRoot\reshade-setup.ps1"
$dxgi = Join-Path $bin "dxgi.dll"
$shaders = Join-Path $bin "reshade-shaders\Shaders"
$reshadeSteps = @(
    "Download ReShade WITH FULL ADD-ON SUPPORT from https://reshade.me (the lower button).",
    "Run it and pick $bin\cs2.exe.",
    "API: Microsoft DirectX 10/11/12. Effect packages: Standard effects.",
    "Run this script again. Full steps: docs\INSTALL.md, section 1.")
$shaderSteps = @(
    "Run the ReShade installer again and pick cs2.exe.",
    "Choose Update or Modify, and on the effect packages page select Standard effects.",
    "Run this script again.")

# ReShade under another proxy name (an earlier version of this script used --api d3d11, which
# installs it as d3d11.dll). FrameWarp expects dxgi.dll, and ReShade Setup treats any of these as an
# existing installation and only offers to update it under the same name.
$otherNames = @('d3d11.dll','d3d10.dll','d3d12.dll','d3d9.dll','opengl32.dll')
$other = @($otherNames | ForEach-Object { Join-Path $bin $_ } | Where-Object { Test-IsReShade $_ })
if (-not (Test-PathQuiet $dxgi -File) -and $other.Count) {
    Write-Warn "ReShade is installed as $((($other | ForEach-Object { [IO.Path]::GetFileName($_) }) -join ', ')) instead of dxgi.dll. WarpStrike needs dxgi.dll."
    $answer = (Read-Host "    Type YES to delete that ReShade copy and install ReShade as dxgi.dll").Trim()
    if ($answer -cnotmatch '^YES$') {
        Stop-WithSteps "ReShade is installed under the wrong name." @(
            "Run the ReShade installer, pick cs2.exe and choose Uninstall ReShade and effects, or delete $($other -join ', ').",
            "Run this script again.")
    }
    foreach ($f in $other) { Assert-LocalPath $f; [IO.File]::Delete($f); Write-Ok "Deleted $f" }
}
if ((Test-PathQuiet $dxgi -File) -and -not (Test-IsReShade $dxgi)) {
    Stop-WithSteps "The dxgi.dll next to cs2.exe is not ReShade's. Another overlay or mod may have put it there." (@(
        "Check what $dxgi belongs to and remove that mod with its own uninstaller.") + $reshadeSteps)
}
$missing = if (-not (Test-PathQuiet $dxgi -File)) { "dxgi" } elseif (-not (Test-PathQuiet $shaders -Folder)) { "shaders" } else { $null }
if ($missing) {
    if ($missing -eq "dxgi") { Write-Warn "ReShade isn't installed for CS2 yet: there is no dxgi.dll next to cs2.exe." }
    else { Write-Warn "ReShade is installed, but its shader folder is missing: $shaders." }
    $opened = $false
    if (-not $NoReShadeDownload -or $ReShadeSetup) {
        $opened = Invoke-ReShadeInstaller -Bin $bin -SetupPath $ReShadeSetup -Modify:($missing -eq "shaders")
    }
    if (-not $opened) {
        if ($missing -eq "dxgi") { Stop-WithSteps "ReShade must be installed before WarpStrike." $reshadeSteps }
        Stop-WithSteps "ReShade's shader folder is missing." $shaderSteps
    }
    Write-Step "Checking ReShade again"
    if (-not (Test-PathQuiet $dxgi -File)) {
        if (@($otherNames | Where-Object { Test-IsReShade (Join-Path $bin $_) }).Count) {
            Stop-WithSteps "ReShade was installed under another name, not dxgi.dll (an API other than DirectX 10/11/12 was picked)." @(
                "Run this script again: it offers to remove that copy and reinstall ReShade as dxgi.dll.")
        }
        Stop-WithSteps "Still no dxgi.dll next to cs2.exe: the ReShade installer closed before it finished for CS2." (@(
            "Run this script again and go through the installer until its last page, then click Finish.",
            "If it showed an error, note it: 'access denied' means CS2's folder needs administrator rights.") + $reshadeSteps)
    }
    if (-not (Test-IsReShade $dxgi)) {
        Stop-WithSteps "The dxgi.dll next to cs2.exe is not ReShade's." $reshadeSteps
    }
    if (-not (Test-PathQuiet $shaders -Folder)) {
        Stop-WithSteps "ReShade is installed, but $shaders is still missing (Standard effects not selected)." $shaderSteps
    }
}
$rsVersion = (Get-Item -LiteralPath $dxgi).VersionInfo.ProductVersion
Write-Ok "ReShade $rsVersion"
if ($rsVersion -and $rsVersion -notmatch '^6\.') { Write-Warn "FrameWarp needs ReShade 6.x." }

Write-Step "Checking launch options"
$opts = @(Get-CS2LaunchOptions $SteamPath)
if ($opts.Count -eq 0) {
    Write-Warn "Couldn't read CS2's launch options. Make sure they include -insecure -dev before starting the game."
} else {
    $unsafe = @()
    # One line per Steam account on this PC. Only the test account needs these options;
    # the others must simply never start CS2 while WarpStrike is installed.
    foreach ($o in $opts) {
        $who = if ($o.Name) { "Steam account '$($o.Name)' ($($o.User))" } else { "Steam account $($o.User)" }
        $shown = if ($o.LaunchOptions.Trim()) { $o.LaunchOptions.Trim() } else { "(none)" }
        $lacking = @('-insecure','-dev','-windowed','-noborder' | Where-Object { $o.LaunchOptions -notmatch "(^|\s)$([regex]::Escape($_))(\s|$)" })
        if (-not $lacking.Count) { Write-Ok "${who}: $shown" }
        elseif ($lacking -contains '-insecure' -or $lacking -contains '-dev') {
            Write-Warn "${who}: $shown  -> missing $($lacking -join ' ')."
            $unsafe += $who
        } else {
            Write-Warn "${who}: $shown  -> missing $($lacking -join ' ') (or set Fullscreen Windowed in Video settings)."
        }
    }
    Write-Host "    Use the account that shows OK for testing."
    if ($unsafe.Count) {
        Write-Host ""
        Write-Host "    ReShade and FrameWarp sit in CS2's game folder, so they load for EVERY Steam account on this PC," -ForegroundColor Red
        Write-Host "    whatever its launch options. Don't start CS2 on $($unsafe -join ', ') until you have run" -ForegroundColor Red
        Write-Host "    scripts\toggle-reshade.ps1 -Off (moves it all out) or scripts\uninstall-all.ps1 -Purge. Launch options don't protect them." -ForegroundColor Red
    }
}

Write-Step "Finding FrameWarp"
if (-not $FrameWarpDir -and -not (Test-PathQuiet "$repo\upstream\FrameWarp\build\Release\FrameWarp.addon64" -File)) {
    Stop-WithSteps "No FrameWarp to install: you didn't pass -FrameWarpDir, and this checkout has no build in upstream\FrameWarp\build\Release." @(
        "Path A, stock FrameWarp 2.5.0 (fastest, no WarpStrike patches): download https://github.com/xPoiler/Reshade-Asynchronous-Reprojection/releases/download/v2.5.0/FrameWarp-2.5.0.zip",
        "Extract it, for example to C:\WarpStrike\FrameWarp-2.5.0, then run: .\scripts\install-cs2.ps1 -FrameWarpDir C:\WarpStrike\FrameWarp-2.5.0",
        "Path B, with WarpStrike's patches (needs Visual Studio 2022 with C++ and CMake 3.24+): .\scripts\build.ps1 -CheckTools, then .\scripts\build.ps1, then .\scripts\install-cs2.ps1",
        "Details: docs\INSTALL.md, steps 2A and 2B. ReShade stays installed; nothing else changed.")
}
# Windows' "Extract All" nests the zip's own FrameWarp-x.y.z folder one level deeper: accept that.
if ($FrameWarpDir -and -not (Test-PathQuiet (Join-Path $FrameWarpDir "FrameWarp.addon64") -File)) {
    $nested = @(Get-ChildItem -LiteralPath $FrameWarpDir -Directory -ErrorAction SilentlyContinue |
        Where-Object { Test-PathQuiet (Join-Path $_.FullName "FrameWarp.addon64") -File })
    if ($nested.Count -eq 1) { $FrameWarpDir = $nested[0].FullName }
}
if ($FrameWarpDir -and -not (Test-PathQuiet (Join-Path $FrameWarpDir "FrameWarp.addon64") -File)) {
    Stop-WithSteps "No FrameWarp.addon64 in $FrameWarpDir." @(
        "Pass the folder that holds FrameWarp.addon64, XPAR.addonfx and FrameWarp\FrameWarpPresenter.exe.",
        "For the 2.5.0 zip that is the FrameWarp-2.5.0 folder inside it.")
}
Write-Ok $(if ($FrameWarpDir) { $FrameWarpDir } else { "$repo\upstream\FrameWarp\build\Release" })

Write-Step "Checking destinations"
$source = if ($FrameWarpDir) { (Resolve-Path -LiteralPath $FrameWarpDir).Path } else { "$repo\upstream\FrameWarp\build\Release" }
$inputs = [ordered]@{
    Addon = "$source\FrameWarp.addon64"
    Presenter = "$source\FrameWarp\FrameWarpPresenter.exe"
    Shader = "$source\XPAR.addonfx"
}
if (!$FrameWarpDir) { $inputs.Shader = "$repo\upstream\FrameWarp\shaders\XPAR.addonfx" }
if (!$NoConfig) { $inputs.Config = "$repo\cfg\warpstrike_test.cfg" }
foreach ($p in @($layout.Receipt, "$bin\FrameWarp\FrameWarpPresenter.dll", "$bin\reshade-shaders\Shaders\XPAR.fx",
                 "$bin\ReprojectionDiagnostics.addon64", "$bin\FrameWarp.addon64")) {
    if (Test-Path -LiteralPath $p) { throw "Existing installation or collision: $p" }
}
foreach ($leaf in 'dxgi.dll','FrameWarp','FrameWarpPresenter.exe','FrameWarp.addon64') {
    if (Test-Path -LiteralPath (Join-Path $layout.Park $leaf)) { throw "Review parked files first: $leaf" }
}
$hashes = [ordered]@{ Loader = (Get-FileHash -LiteralPath $layout.Loader).Hash }
foreach ($key in $inputs.Keys) {
    $dest = $layout[$key]
    if (Test-Path -LiteralPath $dest) { throw "Refusing to replace $dest" }
    if ($key -ne 'Presenter' -and !(Test-Path -LiteralPath ([IO.Path]::GetDirectoryName($dest)) -PathType Container)) {
        throw "Missing destination folder for $dest"
    }
    if (!(Test-Path -LiteralPath $inputs[$key] -PathType Leaf)) { throw "Missing $($inputs[$key])" }
    $hashes[$key] = (Get-FileHash -LiteralPath $inputs[$key]).Hash
}

# Never overwrite a destination. On failure roll back only completed copies.
$created = @()
try {
    [void][IO.Directory]::CreateDirectory("$bin\FrameWarp")
    foreach ($key in $inputs.Keys) {
        $dest = $layout[$key]
        Assert-LocalPath $dest
        [IO.File]::Copy([IO.Path]::GetFullPath($inputs[$key]), $dest, $false)
        $created += $key
        if ((Get-FileHash -LiteralPath $dest).Hash -ne $hashes[$key]) { throw "Copy changed: $dest" }
    }
    $json = @{Schema='WarpStrike/1'; Hashes=$hashes} | ConvertTo-Json
    $stream = [IO.File]::Open($layout.Receipt, 'CreateNew','Write','None')
    try {
        $bytes = [Text.Encoding]::UTF8.GetBytes($json)
        $stream.Write($bytes,0,$bytes.Length)
    } finally { $stream.Dispose() }
} catch {
    foreach ($key in $created) {
        Assert-LocalPath $layout[$key]
        if ((Get-FileHash -LiteralPath $layout[$key]).Hash -eq $hashes[$key]) {
            [IO.File]::Delete($layout[$key])
        }
    }
    throw
}
Write-Ok "Installed. Receipt: $($layout.Receipt)"
Write-Warn "ReShade and FrameWarp now load for every Steam account on this PC. Start CS2 only on the test account, with -insecure -dev,"
Write-Warn "Before any other account starts CS2: scripts\toggle-reshade.ps1 -Off, or scripts\uninstall-all.ps1 -Purge."
Write-Warn "Confirm full add-on support separately. Follow docs\TESTING.md and docs\INSTALL.md for removal."
