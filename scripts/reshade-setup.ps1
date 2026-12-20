# Downloads and starts the official ReShade installer (full add-on support) for CS2.
# Dot-source it after common.ps1. Windows PowerShell 5.1 compatible.
#
# Nothing here installs ReShade by itself: the official installer opens with cs2.exe and
# DirectX 11 already chosen, and you pick the effects and finish it yourself.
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

# Asks, downloads (unless -SetupPath is given), verifies and opens the installer, then waits
# for you to finish it. Returns $true if the installer was opened, $false if you said no.
function Invoke-ReShadeInstaller([string]$Bin, [string]$SetupPath, [switch]$Modify) {
    Write-Host ""
    if ($SetupPath) {
        Write-Host "    Using the ReShade installer you passed: $SetupPath"
    } else {
        Write-Host "    I can download the official ReShade installer (full add-on support) from https://reshade.me"
        Write-Host "    and open it with cs2.exe and DirectX 11 already chosen. You finish it yourself."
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
    Write-Host ""
    Write-Host "    The ReShade installer opens now. In it:" -ForegroundColor Yellow
    Write-Host "      1. Allow it to run as administrator if Windows asks (CS2's folder needs it)."
    Write-Host "      2. Effect packages: select only Standard effects. Skip presets and add-ons."
    Write-Host "      3. Finish, then close the installer."
    $setupArgs = @("`"$Bin\cs2.exe`"", "--api", "d3d11")
    if ($Modify) { $setupArgs += @("--state", "modify") }
    Start-Process -FilePath $SetupPath -ArgumentList $setupArgs | Out-Null
    [void](Read-Host "    Press Enter here once the ReShade installer has finished")
    return $true
}
