# PresentMon console CSV. One <state>_<run>.csv per capture.
# Use -PassThru for full precision. See docs/PERFORMANCE.md.
param(
    [Parameter(Mandatory = $true)][string[]]$Path,
    [string]$Process,
    [string]$Baseline = "s2",
    [switch]$PassThru
)
$ErrorActionPreference = "Stop"

function Get-Numbers($Rows, $Column, [switch]$Positive) {
    $values = New-Object 'System.Collections.Generic.List[double]'
    foreach ($row in $Rows) {
        $number = 0.0
        if ([double]::TryParse($row.$Column, [Globalization.NumberStyles]::Float,
            [Globalization.CultureInfo]::InvariantCulture, [ref]$number) -and
            ![double]::IsNaN($number) -and ![double]::IsInfinity($number) -and
            $number -ge 0 -and (!$Positive -or $number -gt 0)) {
            $values.Add($number)
        }
    }
    return ,$values.ToArray()
}
function Get-Mean([double[]]$Values) {
    if (!$Values.Count) { return [double]::NaN }
    return ($Values | Measure-Object -Average).Average
}
function Get-Deviation([double[]]$Values) {
    if ($Values.Count -lt 2) { return [double]::NaN }
    $mean = Get-Mean $Values
    $sum = 0.0
    foreach ($x in $Values) { $sum += ($x - $mean) * ($x - $mean) }
    [Math]::Sqrt($sum / ($Values.Count - 1))
}
function Get-Percentile($Sorted, [int]$PerThousand) {
    # Multiply before dividing. rank(999, 1000) must be 999.
    $rank = [int][Math]::Ceiling(([decimal]$Sorted.Count * $PerThousand) / 1000)
    $Sorted[$rank - 1]
}

$files = @(foreach ($pattern in $Path) { Get-ChildItem -File -Path $pattern })
if (!$files.Count) { throw "No captures found." }
$optional = [ordered]@{
    GpuBusyMs = 'MsGPUBusy'
    DisplayChgMs = 'MsBetweenDisplayChange'
    DisplayLatMs = 'DisplayLatency'
    InputToPhotonMs = 'MsAllInputToPhotonLatency'
    PCLatencyMs = 'MsPCLatency'
}
$runs = @(foreach ($file in $files) {
    if ($file.BaseName -notmatch '^([^_]+)_(\d+)$') { throw "Expected <state>_<run>.csv: $file" }
    $state = $Matches[1]
    $rows = @(Import-Csv -LiteralPath $file.FullName)
    if (!$rows.Count) { throw "Empty capture: $file" }
    foreach ($key in 'Application','ProcessID','SwapChainAddress','MsBetweenPresents') {
        if ($rows[0].PSObject.Properties.Name -notcontains $key) { throw "$file missing $key" }
    }
    $apps = @($rows | Where-Object { !$Process -or $_.Application -eq $Process } | Group-Object Application)
    if (!$apps.Count) { throw "$file missing $Process" }
    foreach ($app in $apps) {
        $mine = $app.Group
        $streams = @($mine | Group-Object ProcessID,SwapChainAddress)
        if (!$app.Name -or $streams.Count -ne 1 -or
            ($mine | Where-Object { !$_.ProcessID -or !$_.SwapChainAddress } | Select-Object -First 1)) {
            throw "$file $($app.Name): select exactly one PID and swap chain per application before analysis."
        }
        $ft = Get-Numbers $mine MsBetweenPresents -Positive
        if ($ft.Count -lt 2) { throw "$file $($app.Name): fewer than two valid intervals." }
        $sorted = [double[]]($ft | Sort-Object)
        $p99 = Get-Percentile $sorted 990
        $bad = $mine.Count - $ft.Count
        if ($bad) { Write-Warning "$file $($app.Name): rejected $bad invalid present intervals." }
        $run = [ordered]@{
            State=$state; File=$file.Name; Process=$app.Name
            PID=$mine[0].ProcessID; Chain=$mine[0].SwapChainAddress
            Frames=$ft.Count; Rejected=$bad
            AvgFps=1000.0 / (Get-Mean $ft)
            Low1Fps=1000.0 / $p99
            Low01Fps=1000.0 / (Get-Percentile $sorted 999)
            FrameTimeP99=$p99; FrameTimeStdev=Get-Deviation $ft
            PresentModes=($mine | Group-Object PresentMode | ForEach-Object { "$($_.Name)=$($_.Count)" }) -join ', '
        }
        foreach ($key in $optional.Keys) {
            $values = Get-Numbers $mine $optional[$key]
            $run[$key] = Get-Mean $values
            $run[$key+'Count'] = $values.Count
            if ($key -eq 'DisplayChgMs') { $run.DisplayChgStdev = Get-Deviation $values }
        }
        [pscustomobject]$run
    }
})
$metrics = @('AvgFps','Low1Fps','Low01Fps','FrameTimeP99','FrameTimeStdev','DisplayChgStdev') + @($optional.Keys)
$states = @(foreach ($group in ($runs | Group-Object State,Process)) {
    $r = $group.Group
    if (@($r.File | Sort-Object -Unique).Count -ne $r.Count) { throw "Duplicate capture in $($group.Name)" }
    if ($r.Count -lt 3) { Write-Warning "$($group.Name): fewer than three runs. Inconclusive." }
    $s = [ordered]@{State=$r[0].State; Process=$r[0].Process; Runs=$r.Count}
    foreach ($key in $metrics) {
        $valid = @($r | ForEach-Object { $_.$key } | Where-Object { ![double]::IsNaN($_) })
        $s[$key] = Get-Mean $valid
        $s[$key+'Runs'] = $valid.Count
        if ($key -in 'AvgFps','Low1Fps') {
            $range = $valid | Measure-Object -Minimum -Maximum
            $s[$key+'SpreadFps'] = if ($valid.Count -gt 1) { $range.Maximum - $range.Minimum } else { [double]::NaN }
        }
    }
    [pscustomobject]$s
})
$baseRows = @($states | Where-Object State -eq $Baseline)
if (!$baseRows.Count) { throw "Missing baseline $Baseline" }
$deltas = @(foreach ($s in $states) {
    if ($s.State -eq $Baseline) { continue }
    $base = $baseRows | Where-Object Process -eq $s.Process
    if (!$base) { Write-Warning "No $Baseline for $($s.Process). No delta."; continue }
    $d = [ordered]@{State=$s.State; Baseline=$Baseline; Process=$s.Process}
    foreach ($key in $metrics) {
        $delta = $s.$key - $base.$key
        $d[$key+'Pct'] = if ($base.$key -ne 0) { 100.0 * $delta / $base.$key } else { [double]::NaN }
        if ($key -in 'AvgFps','Low1Fps') {
            $d[$key+'DeltaFps'] = $delta
            $d[$key+'BaseSpreadFps'] = $base.($key+'SpreadFps')
        }
    }
    [pscustomobject]$d
})
if ($PassThru) { return [pscustomobject]@{ Captures=$runs; States=$states; Differences=$deltas } }
Write-Host 'Per capture (counts refer to valid samples)'
$runs | Format-List
Write-Host 'Per state (equal weight per run)'
$states | Format-List
Write-Host "Differences from $Baseline. Spreads are descriptive only. NaN means unavailable."
$deltas | Format-List
