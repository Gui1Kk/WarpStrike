# Moves ReShade and FrameWarp out of CS2's folder (-Off) and back (-On), or shows what is there (-Status).
# This is for pauses between test sessions. When testing is over, or before the account is used to play,
# run scripts\uninstall-all.ps1 instead: it deletes everything, the parked files included.
#
#   powershell -ExecutionPolicy Bypass -File scripts\toggle-reshade.ps1 -Status
#   powershell -ExecutionPolicy Bypass -File scripts\toggle-reshade.ps1 -Off
#   powershell -ExecutionPolicy Bypass -File scripts\toggle-reshade.ps1 -On
#
# The files go to <CS2>\game\bin\win64\..\..\..\warpstrike_disabled (outside the folder the game loads from).
# ReShade.ini, ReShade.log and reshade-shaders stay: nothing loads them without dxgi.dll.
param(
    [switch]$On,
    [switch]$Off,
    [switch]$Status,
    [string]$CS2Dir,
    [string]$SteamPath
)
$ErrorActionPreference = "Stop"
. "$PSScriptRoot\common.ps1"

if ((@($On, $Off, $Status) | Where-Object { $_ }).Count -ne 1) { throw "Pass exactly one of -On, -Off or -Status." }

$bin = Find-CS2BinDir $CS2Dir $SteamPath
if (-not $bin) { throw "cs2.exe not found. Pass the CS2 folder with -CS2Dir." }
$gameRoot = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $bin))   # ...\Counter-Strike Global Offensive
$parking = Join-Path $gameRoot "warpstrike_disabled"

# What makes CS2 load ReShade or FrameWarp. dxgi.dll only counts when it is ReShade's.
$items = @("dxgi.dll", "FrameWarp.addon64", "FrameWarp")

function Show-State {
    $active = @()
    foreach ($name in $items) {
        $p = Join-Path $bin $name
        if (Test-Path $p) {
            if ($name -eq "dxgi.dll" -and -not (Test-IsReShade $p)) { continue }
            $active += $name
        }
    }
    $parked = @($items | Where-Object { Test-Path (Join-Path $parking $_) })
    if ($active.Count) { Write-Warn "ACTIVE in ${bin}: $($active -join ', ')  ->  only start CS2 with -insecure -dev" }
    else { Write-Ok "Nothing from ReShade or FrameWarp is active in $bin." }
    if ($parked.Count) { Write-Host "    Parked in ${parking}: $($parked -join ', ')" }
    return $active.Count
}

if ($Status) { Show-State | Out-Null; return }
if (Test-CS2Running) { throw "CS2 is running. Close it first." }

if ($Off) {
    New-Item -ItemType Directory -Force $parking | Out-Null
    foreach ($name in $items) {
        $src = Join-Path $bin $name
        if (-not (Test-Path $src)) { continue }
        if ($name -eq "dxgi.dll" -and -not (Test-IsReShade $src)) { continue }
        $dst = Join-Path $parking $name
        if (Test-Path $dst) { Remove-Item -Recurse -Force $dst }
        Move-Item $src $dst
        Write-Ok "Moved $name"
    }
    if ((Show-State) -gt 0) { throw "Something is still active. Check the folder before playing." }
    Write-Host "Files are parked, not deleted. Before playing on this account: scripts\uninstall-all.ps1, then remove -insecure -dev."
} else {
    foreach ($name in $items) {
        $src = Join-Path $parking $name
        if (-not (Test-Path $src)) { continue }
        $dst = Join-Path $bin $name
        if (Test-Path $dst) { throw "$dst already exists; not overwriting it." }
        Move-Item $src $dst
        Write-Ok "Restored $name"
    }
    Show-State | Out-Null
    Write-Host "Start CS2 with -insecure -dev only."
}
