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
# -FrameWarpDir: an extracted FrameWarp release (the folder with FrameWarp.addon64 and install.ps1).
#                Without it, the build from scripts\build.ps1 is used (upstream\FrameWarp\build\Release).
#
# The copying itself is done by FrameWarp's own installer (tools\install.ps1), which records what it
# changed so -Uninstall reverts exactly that. This script finds CS2, checks ReShade and -insecure -dev first.
param(
    [string]$FrameWarpDir,
    [string]$CS2Dir,
    [string]$SteamPath,
    [switch]$Uninstall,
    [switch]$NoConfig,   # don't copy cfg\warpstrike_test.cfg into CS2
    [switch]$AcceptRisk  # don't ask: you have read DISCLAIMER.md and accept it
)
$ErrorActionPreference = "Stop"
. "$PSScriptRoot\common.ps1"
$repo = Split-Path -Parent $PSScriptRoot

if (-not $Uninstall) {
    Write-Host ""
    Write-Host "WarpStrike risk notice (full text: DISCLAIMER.md)" -ForegroundColor Yellow
    Write-Host "  - Start CS2 with this installed ONLY with the launch options: -insecure -dev"
    Write-Host "  - Use a disposable test account with nothing of value, offline with bots only."
    Write-Host "  - Uninstall after testing (scripts\uninstall-all.ps1), before using the account to play."
    Write-Host "  - Even then, the account's safety is NOT guaranteed. No liability for any loss: you have been warned."
    if (-not $AcceptRisk) {
        $answer = (Read-Host "Type YES to accept and continue").Trim()
        if ($answer -notmatch '^YES$') { Write-Host "Nothing changed."; return }
    }
}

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
    Write-Host "ReShade itself is still installed. To remove everything, run scripts\uninstall-all.ps1."
    return
}

Write-Step "Checking ReShade"
$dxgi = Join-Path $bin "dxgi.dll"
if (-not (Test-IsReShade $dxgi)) {
    throw "ReShade (dxgi.dll) not found in $bin. Install ReShade WITH FULL ADD-ON SUPPORT for cs2.exe, choosing DirectX 10/11/12. See docs\INSTALL.md."
}
$rsVersion = (Get-Item $dxgi).VersionInfo.ProductVersion
Write-Ok "ReShade $rsVersion"
if ($rsVersion -and $rsVersion -notmatch '^6\.') { Write-Warn "FrameWarp needs ReShade 6.x." }

Write-Step "Checking launch options"
$opts = @(Get-CS2LaunchOptions $SteamPath)
if ($opts.Count -eq 0) {
    Write-Warn "Couldn't read CS2's launch options. Make sure they include -insecure -dev before starting the game."
} else {
    foreach ($o in $opts) {
        $hasInsecure = $o.LaunchOptions -match '(^|\s)-insecure(\s|$)'
        $hasDev = $o.LaunchOptions -match '(^|\s)-dev(\s|$)'
        if ($hasInsecure -and $hasDev) { Write-Ok "Steam user $($o.User): $($o.LaunchOptions)" }
        else { Write-Warn "Steam user $($o.User) is missing -insecure -dev: '$($o.LaunchOptions)'. Add both before starting CS2 with ReShade." }
        if ($o.LaunchOptions -notmatch '(^|\s)-windowed(\s|$)' -or $o.LaunchOptions -notmatch '(^|\s)-noborder(\s|$)') {
            Write-Warn "Steam user $($o.User): add -windowed -noborder too, so CS2 starts in Fullscreen Windowed (or set it in Settings > Video)."
        }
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
Write-Host "Done. Next: docs\TESTING.md. Start CS2 with -insecure -dev, a local map with bots, then Home > Add-ons > XPAR."
Write-Host "When testing is over: scripts\uninstall-all.ps1, then remove -insecure -dev and verify the game files in Steam."
