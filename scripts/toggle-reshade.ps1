# Reversible storage between offline tests. Never launch the game here.
param([switch]$On, [switch]$Off, [switch]$Status, [string]$CS2Dir, [string]$SteamPath)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\common.ps1"
. "$PSScriptRoot\storage.ps1"

if (@($On,$Off,$Status | Where-Object { $_ }).Count -ne 1) { throw 'Choose -On, -Off or -Status.' }
$bin = Find-CS2BinDir $CS2Dir $SteamPath
if (!$bin) { throw 'CS2 folder not found.' }
$layout = Get-Layout $bin
$store = Get-StorePath $layout
$game = [IO.Path]::GetDirectoryName($layout.Receipt)
$active = Test-Path -LiteralPath $layout.Receipt
$parked = Test-Path -LiteralPath $store
if ($active -and $parked) { throw "Conflicting installation and storage. Review $store" }
if ($Status) {
    Write-Host "Installation receipt present=$active storage present=$parked"
    Write-Host "Storage: $store"
    if ($active) { $items = @(Get-Inventory $layout) }
    elseif ($parked) { $items = @(Get-ParkedInventory $store) }
    else { Write-Warn 'No managed installation. Review any legacy files manually.'; return }
    Write-Host "Verified inventory entries: $($items.Count)"
    Write-Warn 'This check does not establish account safety.'
    return
}
if (Test-CS2Running) { throw 'Close CS2 first.' }
if ($Off) {
    if ($parked) { [void](Get-ParkedInventory $store); Write-Ok 'Already parked.'; return }
    $items = @(Get-Inventory $layout)
    Move-Inventory $items $game "$store\files" $store -Off
    Write-Ok "Stored $($items.Count) entries in $store. Keep this folder for -On."
} else {
    if ($active) {
        # One-time restoration of the three files parked by the old script.
        $verified = @(Get-VerifiedFiles $layout)
        $old = @($verified | Where-Object { $_.Path -eq $_.Parked })
        if (!$old.Count) { [void](Get-Inventory $layout); Write-Ok 'Already active.'; return }
        foreach ($file in $old) { [IO.File]::Move($file.Path,$file.Live) }
        Write-Ok 'Restored legacy files. The next -Off uses external storage.'
        return
    }
    if (!$parked) { throw 'No parked installation found in this checkout.' }
    $items = @(Get-ParkedInventory $store)
    Move-Inventory $items "$store\files" $game $store
    Write-Ok 'Installation restored. Offline tests only.'
}
