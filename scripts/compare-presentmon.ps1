# Summarises PresentMon 2.x CSV captures, so the states in docs/PERFORMANCE.md can be compared side by side.
#
#   powershell -ExecutionPolicy Bypass -File scripts\compare-presentmon.ps1 -Path captures\*.csv
#   powershell -ExecutionPolicy Bypass -File scripts\compare-presentmon.ps1 -Path captures\*.csv -Process cs2.exe
#
# Name the captures <state>_<run>.csv (s0_1.csv, s0_2.csv, s2_1.csv ...). Each file gives one line per process in it;
# then each state gives one line with the mean of its runs and the spread (max - min) of the average fps, which is the
# run-to-run noise the acceptance criteria compare against.
#
# The baseline is s2 (WarpStrike installed, XPAR off, ReShade loaded): ReShade has a cost of its own, so WarpStrike is judged
# as s3 (on) against s2 (off), with ReShade in both. s0 (the clean game) is shown only as a reference for ReShade's own cost.
# Each state's difference from the baseline is printed last.
#
# Frame times come from MsBetweenPresents. "1% low" is the fps of the 99th percentile frame time, "0.1% low" of the 99.9th
# (the way CapFrameX reports P1 and P0.1). Latency columns are averaged where PresentMon wrote numbers (it writes NA when
# it can't measure them).
param(
    [Parameter(Mandatory = $true)][string[]]$Path,
    [string]$Process,
    [string]$Baseline = "s2"   # the state the others are compared with (see docs/PERFORMANCE.md)
)
$ErrorActionPreference = "Stop"

function Get-Percentile([double[]]$sorted, [double]$p) {
    if ($sorted.Count -eq 0) { return [double]::NaN }
    $i = [Math]::Min($sorted.Count - 1, [Math]::Max(0, [int][Math]::Ceiling($p / 100.0 * $sorted.Count) - 1))
    return $sorted[$i]
}
function Get-Numbers($rows, [string]$column) {
    $out = New-Object System.Collections.Generic.List[double]
    foreach ($r in $rows) {
        $v = $r.$column
        $d = 0.0
        if ($v -and [double]::TryParse($v, [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$d)) { $out.Add($d) }
    }
    return ,$out.ToArray()
}
function Get-Mean([double[]]$xs) { if ($xs.Count -eq 0) { return [double]::NaN }; return ($xs | Measure-Object -Average).Average }

$files = @()
foreach ($p in $Path) { $files += @(Get-ChildItem -File -Path $p) }
if ($files.Count -eq 0) { throw "No CSV files found for: $($Path -join ', ')" }

$results = @()
foreach ($f in ($files | Sort-Object Name)) {
    $rows = @(Import-Csv -LiteralPath $f.FullName)
    if ($rows.Count -eq 0) { continue }
    $apps = @($rows | Select-Object -ExpandProperty Application -Unique)
    if ($Process) { $apps = @($apps | Where-Object { $_ -ieq $Process }) }
    foreach ($app in $apps) {
        $mine = @($rows | Where-Object { $_.Application -eq $app })
        $ft = Get-Numbers $mine "MsBetweenPresents"
        if ($ft.Count -lt 2) { continue }
        $sorted = [double[]]($ft | Sort-Object)
        $mean = Get-Mean $ft
        $var = 0.0
        foreach ($x in $ft) { $var += ($x - $mean) * ($x - $mean) }
        $modes = ($mine | Group-Object PresentMode | Sort-Object Count -Descending | ForEach-Object { "$($_.Name) $([Math]::Round(100.0 * $_.Count / $mine.Count))%" }) -join "; "
        $results += [pscustomobject]@{
            State          = ($f.BaseName -split '_')[0]
            File           = $f.Name
            Process        = $app
            Frames         = $ft.Count
            AvgFps         = [Math]::Round(1000.0 / $mean, 1)
            Low1Fps        = [Math]::Round(1000.0 / (Get-Percentile $sorted 99), 1)
            Low01Fps       = [Math]::Round(1000.0 / (Get-Percentile $sorted 99.9), 1)
            FrameTimeP99   = [Math]::Round((Get-Percentile $sorted 99), 3)
            FrameTimeStdev = [Math]::Round([Math]::Sqrt($var / ($ft.Count - 1)), 3)
            DisplayChgMs   = [Math]::Round((Get-Mean (Get-Numbers $mine "MsBetweenDisplayChange")), 3)
            DisplayLatMs   = [Math]::Round((Get-Mean (Get-Numbers $mine "DisplayLatency")), 3)
            InputToPhotonMs = [Math]::Round((Get-Mean (Get-Numbers $mine "MsAllInputToPhotonLatency")), 3)
            PCLatencyMs    = [Math]::Round((Get-Mean (Get-Numbers $mine "MsPCLatency")), 3)
            PresentModes   = $modes
        }
    }
}
if ($results.Count -eq 0) { throw "No usable frames (MsBetweenPresents) in the files given." }

Write-Host ""
Write-Host "Per capture" -ForegroundColor Cyan
$results | Format-Table File, Process, Frames, AvgFps, Low1Fps, Low01Fps, FrameTimeP99, FrameTimeStdev, DisplayChgMs, DisplayLatMs, InputToPhotonMs, PCLatencyMs -AutoSize | Out-String -Width 400 | Write-Host
$results | Format-Table File, Process, PresentModes -AutoSize | Out-String -Width 400 | Write-Host

Write-Host "Per state (mean of runs; AvgFpsSpread = max - min of the runs' average fps)" -ForegroundColor Cyan
$states = foreach ($g in ($results | Group-Object State, Process)) {
    $r = @($g.Group)
    $avg = @($r | ForEach-Object { $_.AvgFps })
    [pscustomobject]@{
        State          = $r[0].State
        Process        = $r[0].Process
        Runs           = $r.Count
        AvgFps         = [Math]::Round((Get-Mean $avg), 1)
        AvgFpsSpread   = [Math]::Round((($avg | Measure-Object -Maximum).Maximum - ($avg | Measure-Object -Minimum).Minimum), 1)
        Low1Fps        = [Math]::Round((Get-Mean @($r | ForEach-Object { $_.Low1Fps })), 1)
        Low01Fps       = [Math]::Round((Get-Mean @($r | ForEach-Object { $_.Low01Fps })), 1)
        FrameTimeP99   = [Math]::Round((Get-Mean @($r | ForEach-Object { $_.FrameTimeP99 })), 3)
        FrameTimeStdev = [Math]::Round((Get-Mean @($r | ForEach-Object { $_.FrameTimeStdev })), 3)
        DisplayLatMs   = [Math]::Round((Get-Mean @($r | ForEach-Object { $_.DisplayLatMs } | Where-Object { -not [double]::IsNaN($_) })), 3)
        PCLatencyMs    = [Math]::Round((Get-Mean @($r | ForEach-Object { $_.PCLatencyMs } | Where-Object { -not [double]::IsNaN($_) })), 3)
    }
}
$states | Sort-Object Process, State | Format-Table -AutoSize | Out-String -Width 400 | Write-Host

function Get-Delta([double]$value, [double]$base) {
    if ([double]::IsNaN($value) -or [double]::IsNaN($base) -or $base -eq 0) { return "" }
    $pct = 100.0 * ($value - $base) / $base
    return ("{0:+0.00;-0.00;0.00}%" -f $pct)
}
Write-Host "Difference from the baseline '$Baseline' (WarpStrike off, ReShade loaded)" -ForegroundColor Cyan
$baseRows = @($states | Where-Object { $_.State -ieq $Baseline })
if ($baseRows.Count -eq 0) {
    Write-Host "    No '$Baseline' captures found. Name the WarpStrike-off runs ${Baseline}_1.csv, ${Baseline}_2.csv ..., or pass -Baseline." -ForegroundColor Yellow
} else {
    $deltas = foreach ($st in ($states | Where-Object { $_.State -ine $Baseline })) {
        $b = $baseRows | Where-Object { $_.Process -eq $st.Process } | Select-Object -First 1
        if (-not $b) { continue }
        $role = if ($st.State -ieq "s0") { "reference only: clean game, no ReShade" } elseif ($st.State -ieq "s1") { "ReShade alone (checks that XPAR off adds nothing)" } elseif ($st.State -ieq "s3") { "WarpStrike on: the result" } else { "" }
        [pscustomobject]@{
            State        = $st.State
            Process      = $st.Process
            Role         = $role
            AvgFps       = Get-Delta $st.AvgFps $b.AvgFps
            Low1Fps      = Get-Delta $st.Low1Fps $b.Low1Fps
            Low01Fps     = Get-Delta $st.Low01Fps $b.Low01Fps
            FrameTimeP99 = Get-Delta $st.FrameTimeP99 $b.FrameTimeP99
            FrameTimeStdev = Get-Delta $st.FrameTimeStdev $b.FrameTimeStdev
            DisplayLatMs = Get-Delta $st.DisplayLatMs $b.DisplayLatMs
            BaseSpreadFps = $b.AvgFpsSpread
        }
    }
    if ($deltas) { $deltas | Sort-Object Process, State | Format-Table -AutoSize | Out-String -Width 400 | Write-Host }
    Write-Host "BaseSpreadFps is the baseline's own run-to-run spread in average fps: a difference smaller than that is noise."
}
