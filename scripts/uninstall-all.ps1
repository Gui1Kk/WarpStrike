# Remove only verified WarpStrike copies. ReShade is managed separately.
param([string]$CS2Dir, [string]$SteamPath, [switch]$Yes, [switch]$KeepReShade, [switch]$Purge, [switch]$Preview)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\common.ps1"
. "$PSScriptRoot\storage.ps1"

$bin = Find-CS2BinDir $CS2Dir $SteamPath
if (!$bin) { throw 'CS2 folder not found.' }
if (Test-CS2Running) { throw 'Close CS2 first.' }
$layout = Get-Layout $bin
$store = Get-StorePath $layout
$parked = Test-Path -LiteralPath $store
if ($parked -and (Test-Path -LiteralPath $layout.Receipt)) { throw 'Conflicting installation and storage.' }
if ($Purge) {
    if ($KeepReShade -or $Yes) { throw 'Purge requires interactive review. Omit -KeepReShade and -Yes.' }
    if ($parked) {
        $root = "$store\files"
        $items = @(Get-ParkedInventory $store)
    } else {
        $root = [IO.Path]::GetDirectoryName($layout.Receipt)
        $items = @(Get-Inventory $layout)
    }
    Write-Step 'Permanent removal plan'
    Write-Warn 'Includes local ReShade settings, presets, effects, FrameWarp logs, captures and local caches.'
    Write-Warn 'Review the list. Back up personal settings and effects before confirming.'
    foreach ($item in $items) { Write-Host (Join-Path $root $item.Relative) }
    if ($parked) { Write-Host "$store\inventory.txt" }
    if ($Preview) { return }
    foreach ($entry in $items) {
        if ($entry.Hash -eq 'DIR') { continue }
        $path = Join-Path $root $entry.Relative
        if ((Get-Item -LiteralPath $path -Force).IsReadOnly) { throw "Review read-only file: $path" }
        if ($entry.Relative -match '^game\\bin\\win64\\FrameWarp\\' -and
            $entry.Relative -notmatch '\\(FrameWarpPresenter\.exe|profiles\\(cs2|default)\.txt|(?:logs|captures|recordings|shadercache)\\.+)$') {
            throw "Unexpected FrameWarp file. Preserve it separately before purge: $path"
        }
    }
    if ((Read-Host 'Type PURGE to permanently delete the listed installation') -cne 'PURGE') {
        Write-Host 'Nothing changed.'
        return
    }
    if (Test-CS2Running) { throw 'Close CS2 first.' }
    $now = if ($parked) { Get-ParkedInventory $store } else { Get-Inventory $layout }
    if ((Get-Snapshot $now) -cne (Get-Snapshot $items)) { throw 'Inventory changed. Nothing deleted.' }
    foreach ($item in $items) {
        if ($item.Hash -eq 'DIR') { continue }
        $path = Join-Path $root $item.Relative
        Assert-LocalPath $path
        if ((Get-FileHash -LiteralPath $path).Hash -ne $item.Hash) { throw "Changed file: $path" }
        [IO.File]::Delete($path)
    }
    foreach ($dir in ($items | Where-Object Hash -eq 'DIR' | Sort-Object { $_.Relative.Length } -Descending)) {
        $path = Join-Path $root $dir.Relative
        Assert-LocalPath $path
        [IO.Directory]::Delete($path,$false)
    }
    if ($parked) { Remove-StoreMetadata $store }
    Write-Ok 'Listed installation removed. Shared caches and external locations were not touched.'
    return
}
if ($parked) { throw 'Installation parked. Restore with -On for standard removal, or review -Purge -Preview.' }
$files = @(Get-VerifiedFiles $layout)
$loader = $files | Where-Object Key -eq Loader
if ($loader -and $loader.Path -eq $loader.Parked) {
    throw 'ReShade is parked. Restore the verified files with toggle-reshade.ps1 -On before removal.'
}
$owned = @($files | Where-Object Key -ne Loader)
$receiptHash = (Get-FileHash -LiteralPath $layout.Receipt).Hash
Write-Step 'Verified files to remove'
foreach ($file in $owned) { Write-Host $file.Path }
Write-Host $layout.Receipt
Write-Warn 'ReShade, presets, user files and directories stay in place.'
if ($Preview) { return }
if (!$Yes -and (Read-Host 'Type YES to confirm') -cne 'YES') {
    Write-Host 'Nothing changed.'
    return
}
if (Test-CS2Running) { throw 'Close CS2 first.' }
foreach ($file in $owned) {
    Assert-LocalPath $file.Path
    if ((Get-FileHash -LiteralPath $file.Path).Hash -ne $file.Hash) {
        throw "Changed since confirmation: $($file.Path)"
    }
    [IO.File]::Delete($file.Path)
}
Assert-LocalPath $layout.Receipt
if ((Get-FileHash -LiteralPath $layout.Receipt).Hash -ne $receiptHash) { throw 'Receipt changed.' }
[IO.File]::Delete($layout.Receipt)
Write-Ok 'Verified WarpStrike copies removed. Inspect remaining files manually.'
if (!$KeepReShade) {
    Write-Warn 'Use the ReShade installer separately to remove ReShade. See docs\INSTALL.md before further use.'
}
