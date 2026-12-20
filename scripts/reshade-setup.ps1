# Downloads and starts the official ReShade installer (full add-on support) for CS2.
# Dot-source it after common.ps1. Windows PowerShell 5.1 compatible.
#
# Nothing here installs ReShade by itself: the official installer opens with cs2.exe and
# DirectX 10/11/12 (dxgi.dll) already chosen, and you pick the effects and finish it yourself.
#
# Checks before running the downloaded file:
#   - it comes from https://reshade.me/downloads/ (the link is read from https://reshade.me/);
#   - the file name is ReShade_Setup_<6.x.y>_Addon.exe;
#   - its Authenticode signature is intact (not missing, not tampered) and was made by the
#     certificate ReShade signs its installers with. That certificate is self-signed
#     (CN=ReShade), so Windows reports it as untrusted; the script pins its thumbprint
#     instead. If ReShade ever changes it, the script refuses and you install by hand.

$Script:ReShadeHost = "reshade.me"
$Script:ReShadeCertThumbprint = "589690208A5E52FB96980C4A6698F50ACD47C49F"

# The URL and version of the current "full add-on support" installer, read from the home page.
function Get-ReShadeAddonUrl {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $page = Invoke-WebRequest -Uri "https://$Script:ReShadeHost/" -UseBasicParsing -TimeoutSec 30
    $m = [regex]::Match($page.Content, 'href="(?:https://reshade\.me)?/downloads/(ReShade_Setup_(6\.\d+\.\d+)_Addon\.exe)"')
    if (-not $m.Success) { return $null }
    return [pscustomobject]@{
        Url = "https://$Script:ReShadeHost/downloads/$($m.Groups[1].Value)"
        Name = $m.Groups[1].Value
        Version = $m.Groups[2].Value
    }
}

# Returns $null when the file passes, otherwise the reason it was refused.
function Test-ReShadeInstaller([string]$path) {
    if (-not (Test-PathQuiet $path -File)) { return "File not found: $path" }
    if ([IO.Path]::GetFileName($path) -notmatch '^ReShade_Setup_6\.\d+\.\d+_Addon\.exe$') {
        return "Unexpected file name: $([IO.Path]::GetFileName($path)). Use ReShade_Setup_<version>_Addon.exe from reshade.me."
    }
    $sig = Get-AuthenticodeSignature -LiteralPath $path
    if ($sig.Status -in 'NotSigned', 'HashMismatch', 'NotSupportedFileFormat', 'Incompatible') {
        return "The installer's digital signature is $($sig.Status). It may be damaged or altered."
    }
    if (-not $sig.SignerCertificate -or $sig.SignerCertificate.Thumbprint -ne $Script:ReShadeCertThumbprint) {
        $tp = if ($sig.SignerCertificate) { $sig.SignerCertificate.Thumbprint } else { "none" }
        return "The installer is signed by an unexpected certificate ($tp), not ReShade's usual one."
    }
    $product = (Get-Item -LiteralPath $path).VersionInfo.ProductName
    if ($product -notmatch 'ReShade') { return "The file doesn't describe itself as ReShade (product name: '$product')." }
    return $null
}

# Downloads the installer into a new folder under %TEMP% and returns its path. Throws on failure.
function Save-ReShadeInstaller {
    $info = Get-ReShadeAddonUrl
    if (-not $info) { throw "Couldn't find the full add-on support download on https://reshade.me/." }
    $uri = [Uri]$info.Url
    if ($uri.Scheme -ne 'https' -or $uri.Host -ne $Script:ReShadeHost) { throw "Refusing a download outside https://reshade.me: $($info.Url)" }
    $dir = Join-Path ([IO.Path]::GetTempPath()) ("WarpStrike-ReShade-" + [guid]::NewGuid().ToString("N").Substring(0, 8))
    [void][IO.Directory]::CreateDirectory($dir)
    $out = Join-Path $dir $info.Name
    Write-Host "    ..  Downloading ReShade $($info.Version) (full add-on support) from $($info.Url)"
    $old = $ProgressPreference; $ProgressPreference = 'SilentlyContinue'
    try { Invoke-WebRequest -Uri $info.Url -OutFile $out -UseBasicParsing -TimeoutSec 300 }
    finally { $ProgressPreference = $old }
    return $out
}

# True when the current user can create files in $dir (Steam usually opens its folder to users).
function Test-FolderWritable([string]$dir) {
    $probe = Join-Path $dir (".warpstrike-write-test-" + [guid]::NewGuid().ToString("N").Substring(0, 8))
    try { [IO.File]::WriteAllText($probe, "x"); [IO.File]::Delete($probe); return $true } catch { return $false }
}

# Waits until no copy of the installer is running. ReShade Setup can restart itself elevated, so
# waiting on the first process alone isn't enough: wait for every process with the same name.
function Wait-ReShadeInstaller($process, [string]$name) {
    if ($process) { try { $process.WaitForExit() } catch { } }
    Start-Sleep -Milliseconds 1500
    while (@(Get-Process -Name $name -ErrorAction SilentlyContinue).Count) { Start-Sleep -Seconds 1 }
}

# Asks, downloads (unless -SetupPath is given), verifies and opens the installer, then waits
# until it closes. Returns $true if the installer ran, $false if you said no.
function Invoke-ReShadeInstaller([string]$Bin, [string]$SetupPath, [switch]$Modify) {
    Write-Host ""
    if ($SetupPath) {
        Write-Host "    Using the ReShade installer you passed: $SetupPath"
    } else {
        Write-Host "    I can download the official ReShade installer (full add-on support) from https://reshade.me"
        Write-Host "    and open it with cs2.exe and DirectX 10/11/12 already chosen. You finish it yourself."
        $answer = (Read-Host "    Type YES to download it, or press Enter to stop").Trim()
        if ($answer -cnotmatch '^YES$') { return $false }
        $SetupPath = Save-ReShadeInstaller
    }
    $problem = Test-ReShadeInstaller $SetupPath
    if ($problem) {
        Stop-WithSteps "Not running the ReShade installer: $problem" @(
            "Download ReShade WITH FULL ADD-ON SUPPORT yourself from https://reshade.me (the lower button).",
            "Install it for $Bin\cs2.exe as in docs\INSTALL.md, section 1.",
            "Run this script again.")
    }
    Write-Ok "Installer checked: $([IO.Path]::GetFileName($SetupPath)), signed by ReShade, SHA-256 $((Get-FileHash -LiteralPath $SetupPath).Hash)"
    $elevate = -not (Test-FolderWritable $Bin)
    Write-Host ""
    Write-Host "    The ReShade installer opens now. In it:" -ForegroundColor Yellow
    if ($elevate) { Write-Host "      0. Windows asks for administrator rights: CS2's folder isn't writable for your user. Allow it." }
    Write-Host "      1. 'Select effects to install': click Uncheck all, then tick only Standard effects."
    Write-Host "         (SweetFX and others may come ticked; leave them off.) Click Next."
    Write-Host "      2. Add-ons page: tick nothing, click Next or Skip."
    Write-Host "      3. On the last page click Finish. The installer closes."
    Write-Host "    This window waits until the installer has closed, then checks again."
    # "dxgi" is the installer's "DirectX 10/11/12" choice: ReShade goes in as dxgi.dll, which is what FrameWarp expects.
    # ("d3d11" would install it as d3d11.dll instead.)
    $setupArgs = @("`"$Bin\cs2.exe`"", "--api", "dxgi")
    if ($Modify) { $setupArgs += @("--state", "modify") }
    $start = @{ FilePath = $SetupPath; ArgumentList = $setupArgs; PassThru = $true }
    if ($elevate) { $start.Verb = "RunAs" }
    try { $proc = Start-Process @start }
    catch { Stop-WithSteps "The ReShade installer didn't start: $($_.Exception.Message)" @("If Windows asked for administrator rights, allow them.", "Run this script again.") }
    Write-Host "    ..  Waiting for the ReShade installer to close..."
    Wait-ReShadeInstaller $proc ([IO.Path]::GetFileNameWithoutExtension($SetupPath))
    return $true
}
