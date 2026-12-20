$ErrorActionPreference = 'Stop'
$dir = New-Item -ItemType Directory -Path (Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid()))
$tool = "$PSScriptRoot\..\scripts\compare-presentmon.ps1"
function New-Capture($Name, $Values) {
    @('Application,ProcessID,SwapChainAddress,MsBetweenPresents,MsGPUBusy,PresentMode'
      foreach ($x in $Values) { "demo,1,A,$x,3,Flip" }) |
        Set-Content "$dir\$Name.csv" -Encoding ascii
}
New-Capture s1_1 (@(10)*990 + @(20)*9 + @(40))
New-Capture s2_1 @(0,10,10,'NaN','NA')
New-Capture s3_1 @('10.004','10.004')
$r = & $tool -Path "$dir\*.csv" -PassThru
if ($r.Captures[0].Low01Fps -ne 50 -or $r.Captures[1].AvgFps -ne 100 -or
    $r.Captures[1].Rejected -ne 3 -or $r.Captures[1].GpuBusyMs -ne 3 -or
    ![double]::IsNaN($r.Captures[1].DisplayLatMs) -or
    [Math]::Abs($r.Differences[1].AvgFpsPct + 0.04) -gt 0.0001) { throw 'Incorrect capture metrics' }
New-Capture s4_1 @(10)
Add-Content "$dir\s3_1.csv" 'demo,1,B,30,4,Flip'
foreach ($case in @('s3_1','s4_1')) {
    try { & $tool -Path "$dir\$case.csv" -PassThru; throw 'Invalid input accepted' }
    catch { if ($_ -notmatch 'swap chain|fewer than two') { throw } }
}
'PresentMon checks passed'
