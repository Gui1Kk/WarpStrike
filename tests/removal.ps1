# All fixtures and the copy of the scripts live under a fresh temporary directory.
$ErrorActionPreference = 'Stop'
$root = (New-Item -ItemType Directory -Path (Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid()))).FullName
$oldLocal = $env:LOCALAPPDATA
try {
$env:LOCALAPPDATA = "$root\mock-local"
$game = "$root\mock game"
$bin = "$game\game\bin\win64"
$cfg = "$game\game\csgo\cfg\warpstrike_test.cfg"
$source = "$root\release"
$park = "$game\warpstrike_disabled"
foreach ($dir in "$bin\reshade-shaders\Shaders","$bin\FrameWarp","$source\FrameWarp",$park,"$game\game\csgo\cfg") {
    [void][IO.Directory]::CreateDirectory($dir)
}
Copy-Item -LiteralPath "$PSScriptRoot\..\scripts" -Destination $root -Recurse
Copy-Item -LiteralPath "$PSScriptRoot\..\cfg" -Destination $root -Recurse
Add-Content "$root\scripts\common.ps1" -Value '','function Test-IsReShade { return $true }','function Test-CS2Running { return $false }'
$reply = 'NO'
function Read-Host { $reply }
function Expect-Stop($Action,$Reason) {
    # install-cs2 reports failures through Write-Host and exit 1. Other scripts throw.
    $savedExit = $global:LASTEXITCODE
    try {
        $global:LASTEXITCODE = 0
        $messages = & $Action 6>&1
        if ($global:LASTEXITCODE -eq 1 -and "$messages" -match $Reason) { return }
    } catch {
        if ($_.Exception.Message -match $Reason) { return }
        throw
    } finally { $global:LASTEXITCODE = $savedExit }
    throw "Missing rejection: $Reason"
}
$keep = @("$bin\cs2.exe","$bin\dxgi.dll","$bin\ReShade.ini","$bin\ReShadePreset.ini",
    "$bin\FrameWarp\personal.txt","$bin\reshade-shaders\Shaders\custom.fx","$park\personal.txt",$cfg)
foreach ($p in $keep) { Set-Content -LiteralPath $p -Value 'personal' }
foreach ($leaf in 'FrameWarp.addon64','FrameWarp\FrameWarpPresenter.exe','XPAR.addonfx') {
    Set-Content -LiteralPath "$source\$leaf" -Value 'fixture'
}
$install = "$root\scripts\install-cs2.ps1"
$toggle = "$root\scripts\toggle-reshade.ps1"
$remove = "$root\scripts\uninstall-all.ps1"
$opts = @{CS2Dir=$game; SteamPath=$root}
$addon = "$bin\FrameWarp.addon64"
Expect-Stop { & $remove @opts -Yes } 'No WarpStrike receipt'
& $install @opts -FrameWarpDir $source
if (Test-Path $addon) { throw 'Installation after refusal' }
Expect-Stop { & $install @opts -FrameWarpDir $source -AcceptRisk } 'Refusing to replace'
& $install @opts -FrameWarpDir $source -AcceptRisk -NoConfig
& $install @opts -Uninstall
if (!(Test-Path $addon)) { throw 'Uninstall after refusal' }
Expect-Stop { & $remove @opts -Purge } 'Unexpected FrameWarp file'
Set-Content "$park\dxgi.dll" 'foreign'
Expect-Stop { & $toggle @opts -Off } 'collision'
if (!(Test-Path $addon) -or (Get-Content "$park\dxgi.dll") -ne 'foreign') { throw 'Parking overwrote files' }
Rename-Item -LiteralPath "$park\dxgi.dll" -NewName 'keep.txt'
& $toggle @opts -Off
if ((Test-Path $addon) -or (Test-Path "$bin\FrameWarp") -or (Test-Path "$bin\reshade-shaders") -or
    (Test-Path "$game\warpstrike-install.json") -or (Test-Path "$bin\dxgi.dll") -or !(Test-Path $cfg)) {
    throw 'Incomplete parking or moved unowned config'
}
$store = (Get-ChildItem -Directory "$root\local-state").FullName
$storedIni = "$store\files\game\bin\win64\ReShade.ini"
Set-Content $storedIni 'changed'
Expect-Stop { & $toggle @opts -On } 'changed'
Set-Content $storedIni 'personal'
Set-Content "$bin\ReShade.ini" 'collision'
Expect-Stop { & $toggle @opts -On } 'collision'
Rename-Item -LiteralPath "$bin\ReShade.ini" -NewName 'foreign.ini'
Expect-Stop { & $install @opts -AcceptRisk -FrameWarpDir $source } 'parked'
Expect-Stop { & $remove @opts -KeepReShade -Yes } 'parked'
& $toggle @opts -On
Set-Content $addon 'modified'
Expect-Stop { & $remove @opts -Yes } 'Changed'
Set-Content $addon 'fixture'
& $remove @opts -Yes
if ((Test-Path $addon) -or (Test-Path "$game\warpstrike-install.json") -or
    (Test-Path "$bin\FrameWarp\FrameWarpPresenter.exe") -or
    (Test-Path "$bin\reshade-shaders\Shaders\XPAR.addonfx")) { throw 'Owned copies remain' }
foreach ($p in $keep) { if ((Get-Content -LiteralPath $p) -ne 'personal') { throw "Lost $p" } }
# Dedicated fixture with no personal content in the purge targets.
foreach ($state in 'active','parked') {
    $clean = "$root\$state"
    $b = "$clean\game\bin\win64"
    $argsForTest = @{CS2Dir=$clean;SteamPath=$root}
    foreach ($dir in "$b\reshade-shaders\Shaders","$b\FrameWarp\shadercache","$b\ReShadeCache","$clean\game\csgo\cfg") {
        [void][IO.Directory]::CreateDirectory($dir)
    }
    foreach ($p in 'cs2.exe','dxgi.dll','ReShade.ini','ReShadePreset.ini','ReShade.log','FrameWarp\shadercache\x.fwsc',
                    'ReShadeCache\x.bin','reshade-shaders\Shaders\effect.fx','other.ini') {
        Set-Content -LiteralPath "$b\$p" -Value 'mock'
    }
    Push-Location -LiteralPath $root
    try {
        & $install @argsForTest -FrameWarpDir '.\release' -AcceptRisk -NoReShadeDownload
    } finally { Pop-Location }
    foreach ($leaf in 'ReShade.ini','ReShadePreset.ini','ReShade.log') {
        Set-Content -LiteralPath "$b\FrameWarp\$leaf" -Value 'presenter'
    }
    $dll = "$b\FrameWarp\ReShade64.dll"
    Set-Content -LiteralPath $dll -Value 'foreign'
    Expect-Stop { & $remove @argsForTest -Purge -Preview } 'Presenter DLL differs'
    Copy-Item -LiteralPath "$b\dxgi.dll" -Destination $dll -Force
    Set-Content -LiteralPath "$b\FrameWarp\ReShade-personal.ini" -Value 'personal'
    Expect-Stop { & $remove @argsForTest -Purge } 'Unexpected FrameWarp file'
    if (!(Test-Path -LiteralPath $dll)) { throw 'Partial deletion on rejection' }
    Move-Item -LiteralPath "$b\FrameWarp\ReShade-personal.ini" -Destination "$root\$state-personal.ini"
    if ($state -eq 'parked') {
        & $toggle @argsForTest -Off
        & $toggle @argsForTest -Status
        if (@(Get-ChildItem -Recurse -File -LiteralPath $clean).Count -ne 2) { throw 'Unexpected residue' }
    }
    & $remove @argsForTest -Purge -Preview
    $reply = 'NO'
    & $remove @argsForTest -Purge
    if (@(Get-ChildItem -File -Recurse -LiteralPath $root -Filter 'warpstrike-install.json').Count -ne 1) { throw 'Purge after cancellation' }
    $reply = 'PURGE'
    & $remove @argsForTest -Purge
    if (@(Get-ChildItem -Recurse -File -LiteralPath $clean).Count -ne 2 -or !(Test-Path "$b\cs2.exe") -or
        !(Test-Path "$b\other.ini") -or @(Get-ChildItem -Force "$root\local-state").Count) { throw 'Purge failed' }
}
'Removal checks passed'
} finally { $env:LOCALAPPDATA = $oldLocal }
