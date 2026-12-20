# All destinations come from this map, never from strings in a receipt.
function Assert-LocalPath([string]$Path) {
    $p = [IO.Path]::GetFullPath($Path)
    while ($p) {
        $item = Get-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue
        if ($item -and ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw "Refusing a redirected path: $p"
        }
        $p = [IO.Path]::GetDirectoryName($p)
    }
}

function Get-Layout([string]$Bin) {
    if ($Bin -notmatch '\\game\\bin\\win64$') { throw 'Expected game\bin\win64.' }
    $root = [IO.Directory]::GetParent($Bin).Parent.Parent.FullName
    $layout = [ordered]@{
        Receipt = "$root\warpstrike-install.json"
        Addon = "$Bin\FrameWarp.addon64"
        Presenter = "$Bin\FrameWarp\FrameWarpPresenter.exe"
        Shader = "$Bin\reshade-shaders\Shaders\XPAR.addonfx"
        Config = "$root\game\csgo\cfg\warpstrike_test.cfg"
        Loader = "$Bin\dxgi.dll"
        Park = "$root\warpstrike_disabled"
    }
    foreach ($p in $layout.Values) { Assert-LocalPath $p }
    return $layout
}

function Get-VerifiedFiles($Layout) {
    if (!(Test-Path -LiteralPath $Layout.Receipt -PathType Leaf)) {
        throw 'No WarpStrike receipt. Review legacy files manually. Nothing removed.'
    }
    $record = Get-Content -LiteralPath $Layout.Receipt -Raw | ConvertFrom-Json
    if ($record.Schema -ne 'WarpStrike/1' -or !$record.Hashes.Addon -or
        !$record.Hashes.Presenter -or !$record.Hashes.Shader -or !$record.Hashes.Loader) {
        throw 'Invalid WarpStrike receipt.'
    }
    foreach ($entry in $record.Hashes.PSObject.Properties) {
        $key = $entry.Name
        if ($key -notin 'Addon','Presenter','Shader','Config','Loader' -or
            $entry.Value -isnot [string] -or $entry.Value -notmatch '^[0-9a-f]{64}$') {
            throw 'Invalid receipt entry.'
        }
        $live = $Layout[$key]
        $parked = Join-Path $Layout.Park ([IO.Path]::GetFileName($live))
        $path = $live
        if ($key -in 'Addon','Loader','Presenter') {
            Assert-LocalPath $parked
            if (Test-Path -LiteralPath $parked) {
                if (Test-Path -LiteralPath $live) { throw "Parking collision: $parked" }
                $path = $parked
            }
        }
        if (!(Test-Path -LiteralPath $path)) {
            Write-Warn "Already absent: $path"
            continue
        }
        if (!(Test-Path -LiteralPath $path -PathType Leaf) -or
            (Get-FileHash -LiteralPath $path).Hash -ne $entry.Value) {
            throw "Changed or unrecognized file, review before continuing: $path"
        }
        [pscustomobject]@{Key=$key; Path=$path; Live=$live; Parked=$parked; Hash=$entry.Value}
    }
}
