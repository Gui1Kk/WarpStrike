# Builds FrameWarp with WarpStrike's CS2 patches.
#
#   powershell -ExecutionPolicy RemoteSigned -File scripts\build.ps1            # Release build
#   powershell -ExecutionPolicy RemoteSigned -File scripts\build.ps1 -Clean     # wipe the build folder first
#   powershell -ExecutionPolicy RemoteSigned -File scripts\build.ps1 -Test      # also run FrameWarp's unit tests
#   powershell -ExecutionPolicy RemoteSigned -File scripts\build.ps1 -Test -NoGpu   # skip the GPU tests (a machine without a GPU)
#
# Needs: Git, CMake 3.24+, Visual Studio 2022 with "Desktop development with C++" (MSVC x64).
# Steps:
#   1. Put upstream\FrameWarp at the commit this repository pins, dropping local edits there.
#   2. Fetch the NVIDIA DLSS SDK into upstream\FrameWarp\third_party\DLSS once (FrameWarp's build needs its
#      headers and nvsdk_ngx_d.lib; it is not redistributed by this repository).
#   3. Apply patches\*.patch in the order listed in patches\series.
#   4. Configure and build with CMake. Output: upstream\FrameWarp\build\Release.
param(
    [switch]$Clean,
    [switch]$Test,
    [switch]$NoGpu,     # with -Test: skip the tests that need a real GPU
    [string]$Generator = "Visual Studio 17 2022",
    [switch]$CheckTools  # check tools only, without modifying the submodule
)
$ErrorActionPreference = "Stop"
. "$PSScriptRoot\common.ps1"
$repo = Split-Path -Parent $PSScriptRoot
$fw = Join-Path $repo "upstream\FrameWarp"

function Invoke-Native([string]$what, [scriptblock]$block) {
    & $block
    if ($LASTEXITCODE) { throw "$what failed (exit code $LASTEXITCODE)." }
}

function Find-CMake([switch]$RequireCTest) {
    $paths = @(Get-Command cmake.exe -CommandType Application -All -ErrorAction SilentlyContinue |
        ForEach-Object { $_.Source })
    $paths += "$repo\out\tools\cmake\data\bin\cmake.exe"
    $paths += "$env:ProgramFiles\CMake\bin\cmake.exe"
    $paths += "$env:LOCALAPPDATA\Programs\CMake\bin\cmake.exe"
    $vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
    if (Test-Path -LiteralPath $vswhere -PathType Leaf) {
        $paths += @(& $vswhere -products '*' -find 'Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe')
    }

    foreach ($path in ($paths | Select-Object -Unique)) {
        if (!(Test-Path -LiteralPath $path -PathType Leaf)) { continue }
        $runner = Join-Path (Split-Path -Parent $path) 'ctest.exe'
        if ($RequireCTest -and !(Test-Path -LiteralPath $runner -PathType Leaf)) { continue }
        try {
            $info = @(& $path --version)
            if ($LASTEXITCODE -ne 0 -or $info[0] -notmatch '^cmake version (\d+\.\d+\.\d+)') { continue }
            if ([version]$Matches[1] -lt [version]'3.24.0') { continue }
            Write-Ok "$($info[0]) ($path)"
            return $path
        } catch {
            Write-Warn "Cannot run $path. Trying another installation."
        }
    }
    throw 'CMake 3.24+ not found. Install CMake or the Visual Studio C++ CMake tools. Tests also need ctest.exe beside cmake.exe.'
}

Write-Step "Checking tools"
if (!(Get-Command git.exe -CommandType Application -ErrorAction SilentlyContinue)) { throw 'Git not found on PATH.' }
$cmake = Find-CMake -RequireCTest:$Test
$ctest = Join-Path (Split-Path -Parent $cmake) 'ctest.exe'
if ($CheckTools) {
    if ($Test) { Invoke-Native 'ctest version' { & $ctest --version } }
    return
}

Write-Step "Resetting upstream\FrameWarp to the pinned commit"
Invoke-Native "git submodule update" { git -C $repo submodule update --init --force upstream/FrameWarp }
# Tracked files back to the pinned state; ignored files (build, DLSS SDK) are kept.
Invoke-Native "git checkout" { git -C $fw checkout -- . }
Invoke-Native "git clean" { git -C $fw clean -fdq }
Write-Ok (git -C $fw log -1 --format="%h %s")

$dlss = Join-Path $fw "third_party\DLSS"
if (-not (Test-Path (Join-Path $dlss "include\nvsdk_ngx.h"))) {
    Write-Step "Fetching the NVIDIA DLSS SDK (once)"
    Invoke-Native "git clone DLSS" { git clone --depth 1 https://github.com/NVIDIA/DLSS $dlss }
}
Write-Ok "DLSS SDK at $dlss"

Write-Step "Applying CS2 patches"
$seriesFile = Join-Path $repo "patches\series"
$series = @()
if (Test-Path $seriesFile) {
    $series = @(Get-Content $seriesFile | ForEach-Object { $_.Trim() } | Where-Object { $_ -and -not $_.StartsWith("#") })
}
if ($series.Count -eq 0) { Write-Ok "No patches yet (stock FrameWarp)." }
foreach ($name in $series) {
    $patch = Join-Path $repo "patches\$name"
    if (-not (Test-Path $patch)) { throw "Listed in patches\series but missing: $name" }
    Invoke-Native "git apply --check $name" { git -C $fw apply --check --whitespace=nowarn $patch }
    Invoke-Native "git apply $name" { git -C $fw apply --whitespace=nowarn $patch }
    Write-Ok $name
}

$build = Join-Path $fw "build"
if ($Clean -and (Test-Path $build)) {
    Write-Step "Removing the old build folder"
    Remove-Item -Recurse -Force -LiteralPath $build
}

Write-Step "Configuring"
$testing = if ($Test) { "ON" } else { "OFF" }
Invoke-Native "cmake configure" { & $cmake -S $fw -B $build -G $Generator -A x64 "-DBUILD_TESTING=$testing" }

Write-Step "Building"
Invoke-Native "cmake build" { & $cmake --build $build --config Release --parallel }

if ($Test) {
    Write-Step "Running FrameWarp's tests"
    # pipeline_tests and d3d11_tests create GPU devices; the rest are CPU-only.
    if ($NoGpu) { Invoke-Native "ctest" { & $ctest --test-dir $build -C Release --output-on-failure -E "pipeline|d3d11_transport" } }
    else { Invoke-Native "ctest" { & $ctest --test-dir $build -C Release --output-on-failure } }
}

$addon = Join-Path $build "Release\FrameWarp.addon64"
$presenter = Join-Path $build "Release\FrameWarp\FrameWarpPresenter.exe"
foreach ($f in @($addon, $presenter)) { if (-not (Test-Path $f)) { throw "Expected output missing: $f" } }
Write-Step "Built"
Write-Ok $addon
Write-Ok $presenter
Write-Host ""
Write-Host "Next: scripts\install-cs2.ps1"
