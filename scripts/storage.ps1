# Offline installation storage. The receipt identifies the loader and managed
# payload. Other ReShade content is moved reversibly, never inferred from INI paths.
. "$PSScriptRoot\ownership.ps1"

function Get-StorePath($Layout) {
    $game = [IO.Path]::GetDirectoryName($Layout.Receipt)
    $repo = [IO.Path]::GetFullPath((Split-Path -Parent $PSScriptRoot))
    if (($repo + '\').StartsWith($game + '\',[StringComparison]::OrdinalIgnoreCase)) {
        throw 'Move the WarpStrike checkout outside the game folder first.'
    }
    $sha = [Security.Cryptography.SHA256]::Create()
    try {
        $id = [BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($game.ToUpperInvariant()))).Replace('-','')
    } finally { $sha.Dispose() }
    # Keep paths short for Windows PowerShell 5.1.
    $path = "$repo\local-state\$($id.Substring(0,24))"
    Assert-LocalPath $path
    return $path
}

function Get-TreeItems($Path) {
    Assert-LocalPath $Path
    $item = Get-Item -LiteralPath $Path -Force -ErrorAction Stop
    $item
    if ($item.PSIsContainer) {
        foreach ($child in (Get-ChildItem -LiteralPath $Path -Force -ErrorAction Stop)) {
            Get-TreeItems $child.FullName
        }
    }
}

function Get-Inventory($Layout) {
    $root = [IO.Path]::GetDirectoryName($Layout.Receipt)
    $bin = [IO.Path]::GetDirectoryName($Layout.Loader)
    $verified = @(Get-VerifiedFiles $Layout)
    $record = Get-Content -LiteralPath $Layout.Receipt -Raw | ConvertFrom-Json
    if ($verified.Count -ne @($record.Hashes.PSObject.Properties).Count) {
        throw 'Missing registered files. Review this installation before moving it.'
    }
    foreach ($entry in $verified) {
        if ($entry.Live -ne $entry.Path) { throw 'Restore the old parked installation first.' }
    }
    $legacy = @()
    if (Test-Path -LiteralPath $Layout.Park) {
        $legacy = @(Get-ChildItem -LiteralPath $Layout.Park -Force)
        if ($legacy.Name -contains 'FrameWarp') { throw "Review legacy FrameWarp files in $($Layout.Park)" }
        if ($legacy.Count) { Write-Warn "Preserving unrelated legacy files in $($Layout.Park)" }
    }
    $paths = @($Layout.Loader, $Layout.Addon, "$bin\FrameWarp", "$bin\reshade-shaders",
        "$bin\ReShade.ini", "$bin\ReShade.log", "$bin\ReShadePreset.ini",
        "$bin\ReShade2.ini", "$bin\ReShadeCache", "$bin\reshade-cache")
    if ([IO.Directory]::Exists($Layout.Park) -and !$legacy.Count) { $paths += $Layout.Park }
    if ($record.Hashes.Config) { $paths += $Layout.Config }
    $paths += $Layout.Receipt
    foreach ($path in $paths) {
        Assert-LocalPath $path
        if (!(Test-Path -LiteralPath $path)) { continue }
        $tree = $path -in "$bin\FrameWarp","$bin\reshade-shaders","$bin\ReShadeCache","$bin\reshade-cache",$Layout.Park
        if ($tree -ne [IO.Directory]::Exists($path)) { throw "Unexpected path type: $path" }
        foreach ($item in (Get-TreeItems $path)) {
            $hash = if ($item.PSIsContainer) { 'DIR' } else { (Get-FileHash -LiteralPath $item.FullName).Hash }
            [pscustomobject]@{
                Relative = $item.FullName.Substring($root.Length + 1)
                Hash = $hash
            }
        }
    }
}

function Get-Snapshot($Items) {
    # Serialized data is only compared. Never use stored strings as paths.
    return (($Items | ForEach-Object { $_.Hash + ' ' + $_.Relative } | Sort-Object) -join [Environment]::NewLine)
}

function Get-ParkedInventory($Store) {
    $manifest = "$Store\inventory.txt"
    Assert-LocalPath $manifest
    $mirror = Get-Layout "$Store\files\game\bin\win64"
    $items = @(Get-Inventory $mirror)
    if ([IO.File]::ReadAllText($manifest) -cne (Get-Snapshot $items)) {
        throw 'Parked files changed. Nothing restored or removed.'
    }
    return $items
}

function Remove-EmptyParents($Folder, $Boundary) {
    while ($Folder -and $Folder -ne $Boundary -and
           $Folder.StartsWith($Boundary + '\',[StringComparison]::OrdinalIgnoreCase)) {
        Assert-LocalPath $Folder
        if (![IO.Directory]::Exists($Folder) -or [IO.Directory]::GetFileSystemEntries($Folder).Length) { break }
        [IO.Directory]::Delete($Folder,$false)
        $Folder = [IO.Path]::GetDirectoryName($Folder)
    }
}

function Remove-StoreMetadata($Store) {
    $manifest = "$Store\inventory.txt"
    Assert-LocalPath $manifest
    [IO.File]::Delete($manifest)
    $base = [IO.Path]::GetDirectoryName($Store)
    foreach ($folder in @("$Store\files\game\bin\win64","$Store\files\game\csgo\cfg",$Store)) {
        Remove-EmptyParents $folder $base
    }
    if (Test-Path -LiteralPath $Store) { Write-Warn "Unmanaged files preserved in $Store" }
}

function Move-Inventory($Items, $From, $To, $Store, [switch]$Off) {
    $files = @($Items | Where-Object Hash -ne 'DIR')
    $dirs = @($Items | Where-Object Hash -eq 'DIR' | Sort-Object { $_.Relative.Length } -Descending)
    foreach ($item in $Items) {
        $dest = Join-Path $To $item.Relative
        Assert-LocalPath $dest
        if (Test-Path -LiteralPath $dest) { throw "Destination collision: $dest" }
        if ($item.Hash -ne 'DIR') {
            $src = Get-Item -LiteralPath (Join-Path $From $item.Relative) -Force
            if ($src.IsReadOnly) { throw "Review read-only file before moving: $src" }
        }
    }
    if (!$Off) {
        # Also reject newly created files where the original installation had none.
        foreach ($name in 'ReShade.ini','ReShade.log','ReShadePreset.ini','ReShade2.ini','ReShadeCache','reshade-cache') {
            $p = "$To\game\bin\win64\$name"
            if (Test-Path -LiteralPath $p) { throw "Destination collision: $p" }
        }
    }
    $created = New-Object 'System.Collections.Generic.List[object]'
    $removed = New-Object 'System.Collections.Generic.List[object]'
    $manifestWritten = $false
    try {
        if ($Off) {
            [void][IO.Directory]::CreateDirectory($Store)
            [IO.File]::WriteAllText("$Store\inventory.txt",(Get-Snapshot $Items))
            $manifestWritten = $true
        }
        foreach ($dir in $dirs) { [void][IO.Directory]::CreateDirectory((Join-Path $To $dir.Relative)) }
        # Copy first so a different drive or failed verification never consumes the source.
        foreach ($file in $files) {
            $src = Join-Path $From $file.Relative
            $dst = Join-Path $To $file.Relative
            Assert-LocalPath $src
            Assert-LocalPath $dst
            [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($dst))
            [IO.File]::Copy($src,$dst,$false)
            $created.Add($file)
            if ((Get-FileHash -LiteralPath $dst).Hash -ne $file.Hash) { throw "Copy mismatch: $dst" }
        }
        if (Test-CS2Running) { throw 'Close CS2 first.' }
        foreach ($file in $files) {
            $src = Join-Path $From $file.Relative
            Assert-LocalPath $src
            if ((Get-FileHash -LiteralPath $src).Hash -ne $file.Hash) { throw "Source changed: $src" }
            [IO.File]::Delete($src)
            $removed.Add($file)
        }
        foreach ($dir in $dirs) { [IO.Directory]::Delete((Join-Path $From $dir.Relative),$false) }
    } catch {
        $failure = $_
        foreach ($dir in $dirs) { [void][IO.Directory]::CreateDirectory((Join-Path $From $dir.Relative)) }
        foreach ($file in $removed) {
            $src = Join-Path $From $file.Relative
            $dst = Join-Path $To $file.Relative
            Assert-LocalPath $src
            Assert-LocalPath $dst
            [IO.File]::Copy($dst,$src,$false)
            if ((Get-FileHash -LiteralPath $src).Hash -ne $file.Hash) { throw "Recovery needed: $dst" }
        }
        foreach ($file in $created) {
            $dst = Join-Path $To $file.Relative
            Assert-LocalPath $dst
            if ((Get-FileHash -LiteralPath $dst).Hash -eq $file.Hash) { [IO.File]::Delete($dst) }
        }
        foreach ($dir in $dirs) {
            $dst = Join-Path $To $dir.Relative
            if ([IO.Directory]::Exists($dst) -and ![IO.Directory]::GetFileSystemEntries($dst).Length) {
                [IO.Directory]::Delete($dst,$false)
            }
        }
        if ($manifestWritten) { Remove-StoreMetadata $Store }
        throw $failure
    }
    if (!$Off) { Remove-StoreMetadata $Store }
}
