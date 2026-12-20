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
# -FrameWarpDir: an extracted FrameWarp release (the folder with FrameWarp.addon64 and XPAR.addonfx).
#                Without it, the build from scripts\build.ps1 is used (upstream\FrameWarp\build\Release).
#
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
if (-not $bin) { throw "cs2.exe not found. Pass the CS2 folder with -CS2Dir." }
Write-Ok $bin

if (Test-CS2Running) { throw "CS2 is running. Close it first." }

. "$PSScriptRoot\storage.ps1"
$layout = Get-Layout $bin
if (Test-Path -LiteralPath (Get-StorePath $layout)) { throw "Installation parked. Use -On instead." }
Write-Step "Checking ReShade"
$dxgi = Join-Path $bin "dxgi.dll"
if (-not (Test-IsReShade $dxgi)) {
    throw "ReShade (dxgi.dll) not found in $bin. Install ReShade WITH FULL ADD-ON SUPPORT for cs2.exe, choosing DirectX 10/11/12. Select Standard effects. See docs\INSTALL.md."
}
if (!(Test-Path -LiteralPath (Split-Path -Parent $layout.Shader) -PathType Container)) {
    throw "Missing reshade-shaders\Shaders. Check the Standard effects package in ReShade setup."
}
$rsVersion = (Get-Item -LiteralPath $dxgi).VersionInfo.ProductVersion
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
        if ($hasInsecure -and $hasDev) { Write-Ok "Both launch options found." }
        else { Write-Warn "Launch options incomplete. Add both before starting CS2 with ReShade." }
        if ($o.LaunchOptions -notmatch '(^|\s)-windowed(\s|$)' -or $o.LaunchOptions -notmatch '(^|\s)-noborder(\s|$)') {
            Write-Warn "Check Fullscreen Windowed in Video settings or add -windowed -noborder."
        }
    }
}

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
Write-Warn "Confirm full add-on support separately. Follow docs\TESTING.md and docs\INSTALL.md for removal."
