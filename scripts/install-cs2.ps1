# Installs FrameWarp into CS2 (game\bin\win64), next to ReShade, and copies the WarpStrike test config.
#
#   powershell -ExecutionPolicy Bypass -File scripts\install-cs2.ps1
#   powershell -ExecutionPolicy Bypass -File scripts\install-cs2.ps1 -FrameWarpDir "C:\Downloads\FrameWarp-2.5.0"
#   powershell -ExecutionPolicy Bypass -File scripts\install-cs2.ps1 -CS2Dir "D:\SteamLibrary\steamapps\common\Counter-Strike Global Offensive"
#   powershell -ExecutionPolicy Bypass -File scripts\install-cs2.ps1 -Uninstall
#
# -FrameWarpDir: an extracted FrameWarp release (the folder with FrameWarp.addon64 and install.ps1).
#                Without it, the build from scripts\build.ps1 is used (upstream\FrameWarp\build\Release).
#
# The copying itself is done by FrameWarp's own installer (tools\install.ps1), which records what it
# changed so -Uninstall reverts exactly that. This script finds CS2, checks ReShade and -insecure first.
param(
    [string]$FrameWarpDir,
    [string]$CS2Dir,
    [string]$SteamPath,
    [switch]$Uninstall,
    [switch]$NoConfig    # don't copy cfg\warpstrike_test.cfg into CS2
)
$ErrorActionPreference = "Stop"
. "$PSScriptRoot\common.ps1"
$repo = Split-Path -Parent $PSScriptRoot

Write-Step "Finding CS2"
$bin = Find-CS2BinDir $CS2Dir $SteamPath
if (-not $bin) { throw "cs2.exe not found. Pass the CS2 folder with -CS2Dir." }
Write-Ok $bin

if (Test-CS2Running) { throw "CS2 is running. Close it first." }

# FrameWarp's installer: from a release folder, or from the source tree after scripts\build.ps1.
if ($FrameWarpDir) {
    $installer = Join-Path $FrameWarpDir "install.ps1"
    if (-not (Test-Path (Join-Path $FrameWarpDir "FrameWarp.addon64"))) { throw "FrameWarp.addon64 not found in $FrameWarpDir." }
} else {
    $installer = Join-Path $repo "upstream\FrameWarp\tools\install.ps1"
    $built = Join-Path $repo "upstream\FrameWarp\build\Release\FrameWarp.addon64"
    if (-not $Uninstall -and -not (Test-Path $built)) {
        throw "No build found ($built). Run scripts\build.ps1 first, or pass -FrameWarpDir with an extracted FrameWarp release."
    }
}
if (-not (Test-Path $installer)) { throw "FrameWarp installer not found: $installer (did you clone with --recursive?)" }

if ($Uninstall) {
    Write-Step "Removing FrameWarp from CS2"
    & $installer -GameDir $bin -Uninstall -NoCvar
    $cfg = Join-Path (Split-Path -Parent (Split-Path -Parent $bin)) "csgo\cfg\warpstrike_test.cfg"
    if (Test-Path $cfg) { Remove-Item -Force $cfg; Write-Ok "Removed $cfg" }
    Write-Host ""
    Write-Host "ReShade itself is still installed. Remove it with the ReShade installer, or move it aside with scripts\toggle-reshade.ps1 -Off."
    return
}

Write-Step "Checking ReShade"
$dxgi = Join-Path $bin "dxgi.dll"
if (-not (Test-IsReShade $dxgi)) {
    throw "ReShade (dxgi.dll) not found in $bin. Install ReShade WITH FULL ADD-ON SUPPORT for cs2.exe, choosing DirectX 10/11/12. See docs\INSTALL.pt-BR.md."
}
$rsVersion = (Get-Item $dxgi).VersionInfo.ProductVersion
Write-Ok "ReShade $rsVersion"
if ($rsVersion -and $rsVersion -notmatch '^6\.') { Write-Warn "FrameWarp needs ReShade 6.x." }

Write-Step "Checking launch options"
$opts = @(Get-CS2LaunchOptions $SteamPath)
if ($opts.Count -eq 0) {
    Write-Warn "Couldn't read CS2's launch options. Make sure they include -insecure before starting the game."
} else {
    foreach ($o in $opts) {
        if ($o.LaunchOptions -match '(^|\s)-insecure(\s|$)') { Write-Ok "Steam user $($o.User): $($o.LaunchOptions)" }
        else { Write-Warn "Steam user $($o.User) has NO -insecure: '$($o.LaunchOptions)'. Add it before starting CS2 with ReShade." }
    }
}

Write-Step "Installing FrameWarp"
& $installer -GameDir $bin -NoCvar

if (-not $NoConfig) {
    Write-Step "Copying the test config"
    $cfgDir = Join-Path (Split-Path -Parent (Split-Path -Parent $bin)) "csgo\cfg"
    if (Test-Path $cfgDir) {
        Copy-Item -Force (Join-Path $repo "cfg\warpstrike_test.cfg") $cfgDir
        Write-Ok "$cfgDir\warpstrike_test.cfg (run it in the console with: exec warpstrike_test)"
    } else {
        Write-Warn "CS2's cfg folder not found at $cfgDir; copy cfg\warpstrike_test.cfg there yourself."
    }
}

Write-Host ""
Write-Host "Done. Next: docs\TESTING.pt-BR.md. Start CS2 with -insecure, a local map with bots, then Home > Add-ons > XPAR."
Write-Host "Before normal play: scripts\toggle-reshade.ps1 -Off, and remove -insecure."
