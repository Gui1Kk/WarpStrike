# Discovery only. No real Steam files, installation or submodule changes.
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\..\scripts\common.ps1"
$root = (New-Item -ItemType Directory -Path (Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid()))).FullName
$steam = "$root\Mock Steam"
$lib = "$root\Library [test]"
$apps = "$lib\steamapps"
$game = "$apps\common\Counter-Strike Global Offensive"
$bin = "$game\game\bin\win64"
[void][IO.Directory]::CreateDirectory($bin)
[void][IO.Directory]::CreateDirectory("$steam\steamapps")
[IO.File]::WriteAllText("$apps\appmanifest_730.acf",'fixture')
[IO.File]::WriteAllText("$bin\cs2.exe",'fixture')
[IO.File]::WriteAllText("$lib\FrameWarp.addon64",'fixture')
Push-Location -LiteralPath $root
try {
    $relative = '.\Library [test]\FrameWarp.addon64'
    if ([IO.File]::Exists($relative)) { throw 'Fixture needs a different process directory.' }
    if (!(Test-PathQuiet $relative -File)) { throw 'Relative add-on lookup after cd failed.' }
    if (!(Test-PathQuiet '.\Library [test]' -Folder)) { throw 'Relative folder lookup failed.' }
} finally { Pop-Location }
$missing = 'MissingSteamDrive:\Library'
foreach ($order in 0,1) {
    $paths = if ($order) { $lib,$missing } else { $missing,$lib }
    $lines = $paths | ForEach-Object { '"path" "' + $_.Replace('\','\\') + '"' }
    Set-Content -LiteralPath "$steam\steamapps\libraryfolders.vdf" -Value $lines -Encoding UTF8
    if ((Find-CS2BinDir -SteamPath $steam) -ne $bin) { throw 'Offline library interrupted discovery.' }
}
if ((Find-CS2BinDir -CS2Dir $game) -ne $bin) { throw 'Explicit game root failed.' }
if ((Find-CS2BinDir -CS2Dir $bin) -ne $bin) { throw 'Explicit binary directory failed.' }
if (Find-CS2BinDir -CS2Dir $missing) { throw 'Missing drive accepted.' }
'Steam discovery passed'
