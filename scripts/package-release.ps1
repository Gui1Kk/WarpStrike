# Builds a WarpStrike release package from a FrameWarp build made by scripts\build.ps1.
#
#   powershell -ExecutionPolicy Bypass -File scripts\package-release.ps1 -Version 0.1.0
#   powershell -ExecutionPolicy Bypass -File scripts\package-release.ps1 -Version 0.1.0 -FrameWarpBuild "D:\fw\build\Release"
#
# Output: dist\WarpStrike-<version>\, dist\WarpStrike-<version>.zip and its .sha256.
#
# Layout of the package:
#   framewarp\           FrameWarp as its own release lays it out (FrameWarp.addon64, FrameWarp\FrameWarpPresenter.exe,
#                        XPAR.addonfx), built with WarpStrike's patches. install-cs2.ps1 -FrameWarpDir takes it.
#   scripts\             install-cs2, uninstall-all, toggle-reshade, compare-presentmon and their helpers
#   cfg\, profiles\      the CS2 test config and FrameWarp profile
#   DISCLAIMER.md, README.md, LICENSE, THIRD_PARTY_NOTICES.md
#   SOURCE.md            GPL-3.0: where the corresponding source is (WarpStrike commit, FrameWarp commit, every patch)
#
# The package never contains NVIDIA runtime DLLs (nvngx_*.dll): the script stops if one turns up.
param(
    [Parameter(Mandatory = $true)][string]$Version,
    [string]$FrameWarpBuild,
    [string]$OutDir
)
$ErrorActionPreference = "Stop"
. "$PSScriptRoot\common.ps1"
$repo = Split-Path -Parent $PSScriptRoot
$fw = Join-Path $repo "upstream\FrameWarp"
if (-not $FrameWarpBuild) { $FrameWarpBuild = Join-Path $fw "build\Release" }
if (-not $OutDir) { $OutDir = Join-Path $repo "dist" }
if ($Version -notmatch '^[0-9]+\.[0-9]+\.[0-9]+([-.][0-9A-Za-z.]+)?$') { throw "Version must look like 0.1.0 or 0.1.0-rc1, not '$Version'." }

Write-Step "Checking inputs"
$need = @(
    @{ From = (Join-Path $FrameWarpBuild "FrameWarp.addon64"); To = "framewarp\FrameWarp.addon64" },
    @{ From = (Join-Path $FrameWarpBuild "FrameWarp\FrameWarpPresenter.exe"); To = "framewarp\FrameWarp\FrameWarpPresenter.exe" },
    @{ From = (Join-Path $fw "shaders\XPAR.addonfx"); To = "framewarp\XPAR.addonfx" },
    @{ From = (Join-Path $repo "DISCLAIMER.md"); To = "DISCLAIMER.md" },
    @{ From = (Join-Path $repo "README.md"); To = "README.md" },
    @{ From = (Join-Path $repo "LICENSE"); To = "LICENSE" },
    @{ From = (Join-Path $repo "THIRD_PARTY_NOTICES.md"); To = "THIRD_PARTY_NOTICES.md" },
    @{ From = (Join-Path $repo "cfg\warpstrike_test.cfg"); To = "cfg\warpstrike_test.cfg" },
    @{ From = (Join-Path $repo "profiles\cs2\FrameWarp.ini"); To = "profiles\cs2\FrameWarp.ini" }
)
foreach ($doc in @(
    "CONTRIBUTING.md", "SECURITY.md", "patches\README.md",
    "docs\ARCHITECTURE.md", "docs\REFERENCES.md", "docs\INSTALL.md", "docs\TESTING.md",
    "docs\PERFORMANCE.md", "docs\SAFETY.md", "docs\pt-BR\README.md", "docs\pt-BR\INSTALL.md",
    "docs\pt-BR\TESTING.md", "docs\pt-BR\SAFETY.md", "docs\pt-BR\DISCLAIMER.md", "docs\pt-BR\CONTRIBUTING.md"
)) {
    $need += @{ From = (Join-Path $repo $doc); To = $doc }
}
foreach ($s in @("common.ps1", "ownership.ps1", "storage.ps1", "reshade-setup.ps1", "install-cs2.ps1", "uninstall-all.ps1", "toggle-reshade.ps1", "compare-presentmon.ps1")) {
    $need += @{ From = (Join-Path $repo "scripts\$s"); To = "scripts\$s" }
}
$missing = @($need | Where-Object { -not (Test-Path -PathType Leaf $_.From) } | ForEach-Object { $_.From })
if ($missing.Count) { throw "Missing for the package (run scripts\build.ps1 first and check the source tree):`n  $($missing -join "`n  ")" }
Write-Ok "All $($need.Count) files found"

# GPL-3.0: the exact source of what is packaged.
$wsCommit = (git -C $repo rev-parse HEAD).Trim()
$fwCommit = (git -C $fw rev-parse HEAD).Trim()
$dirty = @(git -C $repo status --porcelain --untracked-files=no)
if ($dirty.Count) { throw "The WarpStrike checkout has uncommitted changes. Commit them first, so SOURCE.md names the real source." }

Write-Step "Staging"
$name = "WarpStrike-$Version"
$out = Join-Path $OutDir $name
foreach ($path in @($out, "$out.zip", "$out.zip.sha256")) {
    if (Test-Path -LiteralPath $path) { throw "Output exists. Choose a new version or -OutDir: $path" }
}
foreach ($f in $need) {
    $dst = Join-Path $out $f.To
    New-Item -ItemType Directory -Force (Split-Path -Parent $dst) | Out-Null
    Copy-Item -LiteralPath $f.From -Destination $dst
}
$nv = @(Get-ChildItem -Recurse -File $out | Where-Object { $_.Name -like "nvngx_*.dll" })
if ($nv.Count) { throw "NVIDIA runtime DLLs must never be packaged: $($nv.Name -join ', ')" }

$seriesFile = Join-Path $repo "patches\series"
$patchLines = @()
if (Test-Path $seriesFile) {
    foreach ($p in @(Get-Content $seriesFile | ForEach-Object { $_.Trim() } | Where-Object { $_ -and -not $_.StartsWith("#") })) {
        $hash = (Get-FileHash -Algorithm SHA256 (Join-Path $repo "patches\$p")).Hash.ToLower()
        $patchLines += "- ``patches/$p`` (SHA-256 ``$hash``)"
    }
}
if ($patchLines.Count -eq 0) { $patchLines = @("- none: stock FrameWarp") }
$source = @(
    "# Source of WarpStrike $Version",
    "",
    "WarpStrike is licensed under the GPL-3.0 (see LICENSE). The binaries in ``framewarp\`` were built from:",
    "",
    "- WarpStrike commit ``$wsCommit``",
    "- FrameWarp (https://github.com/xPoiler/Reshade-Asynchronous-Reprojection) commit ``$fwCommit``, the ``upstream/FrameWarp`` submodule",
    "- with these patches applied in this order by ``scripts/build.ps1``:",
    ""
) + $patchLines + @(
    "",
    "Anyone who passes these binaries on must also offer this source. Read DISCLAIMER.md before installing."
)
Set-Content -Encoding ASCII -Path (Join-Path $out "SOURCE.md") -Value $source
Write-Ok "SOURCE.md: WarpStrike $($wsCommit.Substring(0, 7)), FrameWarp $($fwCommit.Substring(0, 7)), $($patchLines.Count) patch line(s)"

Write-Step "Zipping"
# Windows' bsdtar writes standard zips (Compress-Archive in Windows PowerShell 5.1 writes backslash separators).
$tar = if ($env:SystemRoot -and (Test-Path "$env:SystemRoot\System32\tar.exe")) { "$env:SystemRoot\System32\tar.exe" } else { "tar" }
& $tar -a -c -f "$out.zip" -C $OutDir $name
if ($LASTEXITCODE) { throw "zip failed (exit code $LASTEXITCODE)" }
$zipHash = (Get-FileHash -Algorithm SHA256 "$out.zip").Hash.ToLower()
"$zipHash  $name.zip" | Set-Content -Encoding ASCII (Join-Path $OutDir "$name.zip.sha256")
Write-Ok "$out.zip"
Write-Ok "SHA256 $zipHash"
