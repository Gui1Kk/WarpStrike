# Shared helpers for the WarpStrike scripts. Dot-source it: . "$PSScriptRoot\common.ps1"
# Windows PowerShell 5.1 compatible.

$Script:CS2AppId = "730"
$Script:CS2FolderName = "Counter-Strike Global Offensive"

function Get-SteamRoot([string]$SteamPath) {
    if ($SteamPath) { return $SteamPath }
    $reg = Get-ItemProperty -ErrorAction SilentlyContinue "HKCU:\Software\Valve\Steam"
    if ($reg -and $reg.SteamPath) { return ($reg.SteamPath -replace '/', '\') }
    return "${env:ProgramFiles(x86)}\Steam"
}

# True when $path is an existing file or folder. Never throws: a Steam library on a drive that
# is unplugged, not ready or unmapped (for example F:) counts as missing. Join-Path and Test-Path
# can throw on such drives in Windows PowerShell 5.1, so this uses .NET directly.
function Test-PathQuiet([string]$path, [switch]$File, [switch]$Folder) {
    if ([string]::IsNullOrWhiteSpace($path)) { return $false }
    try {
        # A PowerShell cd does not necessarily change the process directory used by .NET.
        if (![IO.Path]::IsPathRooted($path)) {
            $path = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($path)
        }
        if ($File) { return [IO.File]::Exists($path) }
        if ($Folder) { return [IO.Directory]::Exists($path) }
        return [IO.File]::Exists($path) -or [IO.Directory]::Exists($path)
    } catch { return $false }
}

# Every Steam library folder listed in libraryfolders.vdf, plus Steam's own folder.
function Get-SteamLibraries([string]$SteamRoot) {
    $libraries = @($SteamRoot)
    if (!(Test-Path -LiteralPath $SteamRoot -PathType Container -ErrorAction SilentlyContinue)) { return @() }
    $vdf = Join-Path $SteamRoot "steamapps\libraryfolders.vdf"
    if (Test-Path -LiteralPath $vdf -PathType Leaf) {
        foreach ($m in [regex]::Matches([string](Get-Content -Raw -LiteralPath $vdf -Encoding UTF8), '"path"\s+"([^"]+)"')) {
            $libraries += ($m.Groups[1].Value -replace '\\\\', '\')
        }
    }
    return @($libraries | Select-Object -Unique)
}

# The folder that holds cs2.exe (...\game\bin\win64), or $null.
function Find-CS2BinDir([string]$CS2Dir, [string]$SteamPath) {
    if ($CS2Dir) {
        if (!(Test-Path -LiteralPath $CS2Dir -PathType Container -ErrorAction SilentlyContinue)) { return $null }
        $folders = @($CS2Dir, (Join-Path $CS2Dir "game\bin\win64"))
    } else {
        $folders = foreach ($lib in (Get-SteamLibraries (Get-SteamRoot $SteamPath))) {
            # Steam retains offline drives. Join-Path itself can throw on a missing drive.
            if (-not (Test-PathQuiet $lib -Folder)) {
                Write-Host "    --  Skipping Steam library $lib (drive or folder not available)." -ForegroundColor DarkGray
                continue
            }
            if ([IO.File]::Exists([IO.Path]::Combine($lib, "steamapps\appmanifest_$Script:CS2AppId.acf"))) {
                [IO.Path]::Combine($lib, "steamapps\common\$Script:CS2FolderName\game\bin\win64")
            }
        }
    }
    foreach ($folder in $folders) {
        if (Test-Path -PathType Leaf -LiteralPath "$folder\cs2.exe" -ErrorAction SilentlyContinue) {
            return (Resolve-Path -LiteralPath $folder).Path.TrimEnd([char]92)
        }
    }
    return $null
}

function Test-IsReShade([string]$path) {
    if (-not (Test-PathQuiet $path -File)) { return $false }
    $info = (Get-Item -LiteralPath $path).VersionInfo
    return ($info.ProductName -match "ReShade") -or ($info.FileDescription -match "ReShade")
}

# Best effort: the CS2 launch options of every Steam user on this PC, read from localconfig.vdf.
# Returns objects with User and LaunchOptions. Steam must be closed for edits to stick, but reading is fine.
function Get-CS2LaunchOptions([string]$SteamPath) {
    $root = Get-SteamRoot $SteamPath
    $userdata = Join-Path $root "userdata"
    if (-not (Test-Path $userdata)) { return @() }
    $result = @()
    foreach ($user in (Get-ChildItem -Directory $userdata -ErrorAction SilentlyContinue)) {
        $cfg = Join-Path $user.FullName "config\localconfig.vdf"
        if (-not (Test-Path $cfg)) { continue }
        $text = Get-Content -Raw -LiteralPath $cfg -Encoding UTF8
        $persona = [regex]::Match($text, '"PersonaName"\s+"([^"]*)"')
        $name = if ($persona.Success) { $persona.Groups[1].Value } else { "" }
        # The app's block starts with "730" followed by "{". Look for LaunchOptions inside its first few KB.
        foreach ($m in [regex]::Matches($text, '"730"\s*\{')) {
            $chunk = $text.Substring($m.Index, [Math]::Min(4096, $text.Length - $m.Index))
            $lo = [regex]::Match($chunk, '"LaunchOptions"\s+"([^"]*)"')
            if ($lo.Success) {
                $result += [pscustomobject]@{ User = $user.Name; Name = $name; LaunchOptions = $lo.Groups[1].Value }
                break
            }
        }
    }
    return $result
}

function Test-CS2Running {
    return [bool](Get-Process -Name "cs2" -ErrorAction SilentlyContinue)
}

function Write-Step([string]$text) { Write-Host ""; Write-Host "==> $text" -ForegroundColor Cyan }
function Write-Ok([string]$text) { Write-Host "    OK  $text" -ForegroundColor Green }
function Write-Warn([string]$text) { Write-Host "    !!  $text" -ForegroundColor Yellow }

# Stops the script with a short message and numbered next steps, without a PowerShell stack trace.
function Stop-WithSteps([string]$problem, [string[]]$steps) {
    Write-Host ""
    Write-Host "    XX  $problem" -ForegroundColor Red
    if ($steps) {
        Write-Host ""
        Write-Host "    What to do:" -ForegroundColor Yellow
        $i = 1
        foreach ($s in $steps) { Write-Host "      $i. $s"; $i++ }
    }
    Write-Host ""
    Write-Host "    Nothing was installed or changed."
    exit 1
}
