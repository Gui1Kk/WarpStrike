# Removes everything WarpStrike, FrameWarp and ReShade put into CS2, for when testing is over.
# Run it after every test session, before the account is used for anything else.
#
#   powershell -ExecutionPolicy Bypass -File scripts\uninstall-all.ps1
#   powershell -ExecutionPolicy Bypass -File scripts\uninstall-all.ps1 -Yes        # don't ask before deleting
#   powershell -ExecutionPolicy Bypass -File scripts\uninstall-all.ps1 -KeepReShade # remove only FrameWarp and WarpStrike
#   powershell -ExecutionPolicy Bypass -File scripts\uninstall-all.ps1 -CS2Dir "D:\SteamLibrary\steamapps\common\Counter-Strike Global Offensive"
#
# Order:
#   1. FrameWarp's own uninstaller (tools\install.ps1 -Uninstall), when ReShade is still active, so it can
#      undo exactly what it recorded.
#   2. Deletes a fixed list of names, and nothing else:
#        game\bin\win64: FrameWarp.addon64, FrameWarp\, reshade-shaders\Shaders\XPAR.fx and XPAR.addonfx,
#                        and ReShade's dxgi.dll (only if the file really is ReShade), ReShade.ini, ReShade.log,
#                        ReShadePreset.ini and reshade-shaders\
#        game\csgo\cfg:  warpstrike_test.cfg
#        the game root:  warpstrike_disabled\ (where scripts\toggle-reshade.ps1 -Off parks the files)
#   3. Checks that nothing is left and reminds you of the steps only you can do in Steam.
param(
    [string]$CS2Dir,
    [string]$SteamPath,
    [switch]$Yes,
    [switch]$KeepReShade
)
$ErrorActionPreference = "Stop"
. "$PSScriptRoot\common.ps1"
$repo = Split-Path -Parent $PSScriptRoot

Write-Step "Finding CS2"
$bin = Find-CS2BinDir $CS2Dir $SteamPath
if (-not $bin) { throw "cs2.exe not found. Pass the CS2 folder with -CS2Dir." }
Write-Ok $bin
if (Test-CS2Running) { throw "CS2 is running. Close it first." }

$gameRoot = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $bin))   # ...\Counter-Strike Global Offensive
$cfgFile = Join-Path (Split-Path -Parent (Split-Path -Parent $bin)) "csgo\cfg\warpstrike_test.cfg"
$parking = Join-Path $gameRoot "warpstrike_disabled"
$dxgi = Join-Path $bin "dxgi.dll"

# 1. FrameWarp's uninstaller needs ReShade in place to find its folder; it is optional here.
$fwInstaller = Join-Path $repo "upstream\FrameWarp\tools\install.ps1"
if ((Test-Path (Join-Path $bin "FrameWarp.addon64")) -and (Test-IsReShade $dxgi) -and (Test-Path $fwInstaller)) {
    Write-Step "Running FrameWarp's uninstaller"
    & $fwInstaller -GameDir $bin -Uninstall -NoCvar
}

# 2. The fixed list.
$targets = @(
    (Join-Path $bin "FrameWarp.addon64"),
    (Join-Path $bin "FrameWarp"),
    (Join-Path $bin "reshade-shaders\Shaders\XPAR.fx"),
    (Join-Path $bin "reshade-shaders\Shaders\XPAR.addonfx"),
    $cfgFile,
    $parking
)
if (-not $KeepReShade) {
    if (Test-IsReShade $dxgi) { $targets += $dxgi }
    elseif (Test-Path $dxgi) { Write-Warn "dxgi.dll in $bin is not ReShade's, so it stays. Check where it came from." }
    $targets += @(
        (Join-Path $bin "ReShade.ini"),
        (Join-Path $bin "ReShade.log"),
        (Join-Path $bin "ReShadePreset.ini"),
        (Join-Path $bin "reshade-shaders")
    )
}
$found = @($targets | Where-Object { Test-Path -LiteralPath $_ })

if ($found.Count -eq 0) {
    Write-Step "Nothing to remove"
} else {
    Write-Step "These will be deleted"
    foreach ($p in $found) { Write-Host "    $p" }
    if (-not $Yes) {
        $answer = (Read-Host "Delete them? Type YES to confirm").Trim()
        if ($answer -notmatch '^YES$') { Write-Host "Nothing changed."; return }
    }
    foreach ($p in $found) {
        Remove-Item -LiteralPath $p -Recurse -Force
        Write-Ok "Removed $p"
    }
}

# 3. Check and remind.
Write-Step "Checking"
$left = @()
foreach ($name in @("FrameWarp.addon64", "FrameWarp")) {
    if (Test-Path (Join-Path $bin $name)) { $left += $name }
}
if (Test-IsReShade $dxgi) { $left += "dxgi.dll (ReShade)" }
if ($left.Count) {
    Write-Warn "Still in ${bin}: $($left -join ', '). Do not start CS2 without -insecure -dev."
    if ($KeepReShade) { Write-Host "    (-KeepReShade was used, so ReShade stays on purpose.)" }
} else {
    Write-Ok "Nothing from ReShade, FrameWarp or WarpStrike is left in $bin."
}

Write-Host ""
Write-Host "Two steps only you can do, in Steam:" -ForegroundColor Yellow
Write-Host "  1. Remove -insecure -dev from CS2's launch options (CS2 > Properties > General)."
Write-Host "  2. Verify the game files (CS2 > Properties > Installed Files > Verify integrity of game files)."
Write-Host ""
Write-Host "Even after this, the account's safety is not guaranteed. See DISCLAIMER.md."
