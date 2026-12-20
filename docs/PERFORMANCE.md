# Measuring the cost of XPAR

Experimental, offline only. Read the [risk notice](../DISCLAIMER.md) and [test plan](TESTING.md). Use a disposable test account, a local session with bots and both project launch options. No game performance or latency measurements are available.

## What to compare

| State | Configuration | Question |
|---|---|---|
| S0 | Clean installation | Reference for S1 |
| S1 | ReShade only | S1 versus S0 estimates ReShade overhead |
| S2 | Same ReShade plus FrameWarp with XPAR unchecked | S2 versus S1 estimates residual overhead |
| S3 | Same build with XPAR enabled and warp active | S3 versus S2 estimates the incremental cost of enabling warp |

For the effect of patch 0001 compare two S2 builds of the same pin, toolchain and settings with 0002 in both. Label them stockoff and patchedoff. Do not substitute the Show original switch for disabling XPAR. The prebuilt release lacks both patches.

On D3D11 the patch skips the back buffer handoff and selected HUD callbacks. It pauses learning and clears cached bindings before resuming tracking. Callbacks, status updates, locks and lifecycle work remain. The switch follows the last observed game present. Check fast transitions for stale images and HUD errors. No equivalence or latency guarantee follows from source inspection or synthetic transport tests.

> [!IMPORTANT]
> **ReShade blocks NVIDIA Reflex in CS2** (confirmed on 2026-12-20; see [#34](https://github.com/Gui1Kk/WarpStrike/issues/34)). With ReShade's `dxgi.dll` present, CS2 shows Reflex as unavailable, with or without XPAR. S1, S2 and S3 therefore all run without Reflex, so S3 versus S2 stays fair. S1 and S2 versus S0 now mix ReShade's own cost with the loss of Reflex: run S0 with Reflex **off** as well, and note the S0 Reflex setting next to every comparison with it. Without Reflex, FrameWarp's **Prevent GPU queueing** is what limits the GPU queue: record its setting and keep it the same in S2 and S3.

## Capture protocol

1. Use `-insecure -dev -windowed -noborder` on the offline test account and verify Fullscreen Windowed in the video settings. Keep OS, driver, display mode, refresh rate, resolution, graphics, camera position, bot state, input and background load fixed. Record the exact build. Use identical console settings from the repository in every state, including S0 and S1 where the installed CFG may be absent. Set RecordDiagnostics=0. Separate uncapped and capped runs into different folders.
2. Warm up for at least 30 seconds and allow transitions to settle. Alternate paired states, reverse the starting order and capture at least three 60-second runs per state. Restart between installation changes. Follow [removal instructions](INSTALL.md#uninstall-after-testing) and verify each state independently.
3. Use the [PresentMon console CSV](https://github.com/GameTechDev/PresentMon/blob/main/README-ConsoleApplication.md#csv-columns) with Application, ProcessID, SwapChainAddress and MsBetweenPresents. Record both processes and retain the raw files. Use one application stream per executable per file. If multiple chains exist, identify the relevant stream and export it separately before comparison. Record the choice. File names follow `<state>_<run>.csv`.
4. Run from the repository root with one folder per experiment.

```powershell
.\scripts\compare-presentmon.ps1 -Path captures\warp\*.csv
.\scripts\compare-presentmon.ps1 -Path captures\residual\*.csv -Baseline s1
.\scripts\compare-presentmon.ps1 -Path captures\patch\*.csv -Baseline stockoff
```

## Interpretation

The default baseline is S2. Differences are state minus baseline. Each run has equal weight. Average FPS is 1000 divided by mean positive finite present interval in milliseconds. Lows are 1000 divided by nearest-rank P99 and P99.9. Require enough valid frames to resolve tails, at least 1000 for P99.9. Inspect rejected samples and valid counts. Optional fields report NaN when unavailable. Missing presenter data cannot establish that nothing was displayed.

Compare absolute FPS differences with the corresponding baseline range in FPS. Also report relative changes separately. The range of a few runs cannot prove equivalence. Treat incomplete, unstable or mixed-mode captures as inconclusive. As a screening target for S2 versus S1, flag changes of 1% or more in average FPS or 1% low, worse P99 or pacing, mode changes and unexpected displayed presenter frames. Inspect GPU busy time and the presenter display interval and deviation. A mode change alone cannot establish a fixed latency penalty. Report instrumented latency only with valid samples and describe any independent input-to-display measurements separately. Keep raw data private until reviewed.
