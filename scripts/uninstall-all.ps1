# Remove only verified WarpStrike copies. ReShade is managed separately.
param([string]$CS2Dir, [string]$SteamPath, [switch]$Yes, [switch]$KeepReShade, [switch]$Purge, [switch]$Preview)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\common.ps1"
. "$PSScriptRoot\storage.ps1"

# What is still next to cs2.exe, and in the per-user folders FrameWarp and ReShade may use, after a removal.
function Show-Leftovers([string]$Bin) {
    Write-Step 'What is left'
    $names = @('dxgi.dll','ReShade.ini','ReShade2.ini','ReShadePreset.ini','ReShade.log','reshade-shaders','ReShadeCache',
               'reshade-cache','FrameWarp','FrameWarp.addon64','ReprojectionDiagnostics.addon64')
    $left = @($names | ForEach-Object { Join-Path $Bin $_ } | Where-Object { Test-PathQuiet $_ })
    $left += @(Get-ChildItem -LiteralPath $Bin -Force -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -match '\.(addon64|addonfx)$' -and $left -notcontains $_.FullName } | ForEach-Object FullName)
    $shots = @(Get-ChildItem -LiteralPath $Bin -File -Force -ErrorAction SilentlyContinue | Where-Object { $_.Extension -in '.png','.jpg','.jpeg','.bmp' })
    if ($left.Count) {
        Write-Warn 'Still next to cs2.exe:'
        foreach ($p in $left) { Write-Host "      $p" }
        if ($left -contains (Join-Path $Bin 'dxgi.dll')) { Write-Warn 'dxgi.dll is still there, so ReShade still loads. Do not start CS2 on a normal account yet.' }
    } else {
        Write-Ok 'No ReShade or WarpStrike files left next to cs2.exe.'
    }
    if ($shots.Count) { Write-Warn "$($shots.Count) picture file(s) next to cs2.exe (ReShade screenshots go there). Not touched: move or delete them yourself." }
    $fwLocal = if ($env:LOCALAPPDATA) { Join-Path $env:LOCALAPPDATA 'FrameWarp' } else { $null }
    if ($fwLocal -and (Test-PathQuiet $fwLocal -Folder)) { Write-Warn "FrameWarp data outside the game: $fwLocal (logs and shader cache). -Purge offers to delete it." }
    $rsTemp = Join-Path ([IO.Path]::GetTempPath()) 'ReShade'
    if (Test-PathQuiet $rsTemp -Folder) { Write-Warn "ReShade's shared shader cache: $rsTemp. Other games may use it; delete it yourself if you want." }
}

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
    # FrameWarp output_effects.cpp creates a second ReShade instance for the presenter.
    # Its DLL must match the receipt-verified loader in this inventory (active or parked).
    $loader = $items | Where-Object Relative -eq 'game\bin\win64\dxgi.dll'
    $prefix = 'game\bin\win64\FrameWarp\'
    foreach ($entry in $items) {
        if ($entry.Hash -eq 'DIR') { continue }
        $path = Join-Path $root $entry.Relative
        if ((Get-Item -LiteralPath $path -Force).IsReadOnly) { throw "Review read-only file: $path" }
        if (!$entry.Relative.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)) { continue }
        $name = $entry.Relative.Substring($prefix.Length)
        if ($name -eq 'ReShade64.dll') {
            if ($entry.Hash -ne $loader.Hash) { throw "Presenter DLL differs from verified ReShade loader: $path" }
            continue
        }
        if ($name -in 'FrameWarpPresenter.exe','ReShade.ini','ReShadePreset.ini','ReShade.log') { continue }
        if ($name -notmatch '^(profiles\\(cs2|default)\.txt|(?:logs|captures|recordings|shadercache)\\.+)$') {
            throw "Unexpected FrameWarp file. Preserve it separately before purge: $path"
        }
    }
    if ($Preview) { return }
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
    Write-Ok 'Listed installation removed.'
    $fwLocal = if ($env:LOCALAPPDATA) { Join-Path $env:LOCALAPPDATA 'FrameWarp' } else { $null }
    if ($fwLocal -and (Test-PathQuiet $fwLocal -Folder)) {
        Write-Step 'FrameWarp data outside the game folder'
        $extra = @(Get-ChildItem -LiteralPath $fwLocal -Recurse -Force -ErrorAction SilentlyContinue)
        foreach ($i in $extra) { Write-Host "      $($i.FullName)" }
        Write-Warn 'This folder holds FrameWarp logs and shader caches for every game it ran in, not only CS2.'
        if (@($extra | Where-Object { $_.Attributes -band [IO.FileAttributes]::ReparsePoint }).Count) {
            Write-Warn "$fwLocal contains a link or junction. Not deleting it; review it yourself."
        } elseif ((Read-Host "Type PURGE to delete $fwLocal too, or press Enter to keep it") -ceq 'PURGE') {
            Assert-LocalPath $fwLocal
            [IO.Directory]::Delete($fwLocal, $true)
            Write-Ok "Deleted $fwLocal"
        }
    }
    Show-Leftovers $bin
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
Write-Ok 'Verified WarpStrike copies removed.'
Show-Leftovers $bin
if (!$KeepReShade) {
    Write-Warn 'This standard removal leaves ReShade in place. To remove ReShade and its settings too, run: scripts\uninstall-all.ps1 -Purge'
    Write-Warn 'Or uninstall ReShade with its own installer. See docs\INSTALL.md before using the account to play.'
}
