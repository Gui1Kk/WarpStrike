# Performance: requirements, review and how to measure

> [!CAUTION]
> Every measurement runs on the disposable test account, with `-insecure -dev`, offline, and ends with `scripts\uninstall-all.ps1`. See [DISCLAIMER.md](../DISCLAIMER.md).

## The requirement

1. **Installed but off, the game runs exactly as without the mod:** same fps, frame pacing, frame times, engine latency and system latency.
2. **Behaviour changes only when the warp is switched on.**
3. **When on, it costs as little as possible.**

> [!WARNING]
> **The baseline is WarpStrike off, with ReShade installed.** ReShade, which this version needs, can cost a little performance and latency just by being loaded. So every comparison of this ReShade-based version (everything before the planned Reflex 2 work) is **WarpStrike on (S3) against WarpStrike off (S2)**, with ReShade installed in both. The clean game (S0) is measured only as a reference, to show what ReShade costs by itself; a result against S0 is never reported as WarpStrike's cost or gain.

No number in this document has been measured yet. Everything below is either what the code does (read from the source) or how to measure it.

## What "off" can and can't mean

There are four states, and they are not the same thing:

| State | What is in CS2 | Role |
|---|---|---|
| **S0** uninstalled | nothing (after `uninstall-all.ps1` and a file check in Steam) | reference only: the clean game |
| **S1** ReShade only | ReShade with add-on support, no FrameWarp | not exactly: ReShade wraps every Direct3D 11 call the game makes, with or without add-ons. Its own cost is outside WarpStrike's control. |
| **S2** loaded, XPAR off | ReShade + FrameWarp, the XPAR checkbox unticked | **the baseline.** Must equal S1 within run-to-run noise: FrameWarp off adds nothing on top of ReShade |
| **S3** on | XPAR ticked, warp running | compared against S2; must cost as little as possible, and the cost is reported, not hidden |

So "the same as uninstalled" is only literally true for S0, and that is why the safe way to play is uninstalling, not switching off. What WarpStrike can guarantee is that S2 adds nothing measurable on top of S1, and every result about WarpStrike itself is S3 against S2.

## Code review of FrameWarp 2.5.0 (what runs in each state)

Read from the pinned source (`upstream/FrameWarp`, commit `15f6e56`).

### Found and fixed in `patches/0001`

Stock FrameWarp, with the XPAR checkbox **off**, still did this in a Direct3D 11 game like CS2:

| Where | What it did while off | Cost it can have |
|---|---|---|
| `addon.cpp`, `on_reshade_present` (D3D11 branch) | Copied the full back buffer into a shared texture at every present, plus the HUD layer, HUD-before copies and HUD-learning probes | GPU copy bandwidth every frame, a fence signal, the producer's mutex |
| `ui_layer.cpp`, hooks on `draw`, `draw_indexed`, `bind_pipeline`, `bind_render_targets_and_depth_stencil`, `begin_render_pass`, `clear_render_target_view`, `copy_*`, `barrier` | On every one of the game's draws and binds: took a global `std::mutex`, did hash-map lookups and writes; on draws into the back buffer, also read all 128 pixel-shader resource slots | CPU time on the render thread for every draw; lock contention if CS2 records on several threads |
| `hud_learn` | Kept learning the HUD (its pause test did not include the checkbox) | per-draw work and copies at the present |
| `addon.cpp`, `on_execute_command_list` | Took the producer's mutex on every command list the game executed | a lock per command list |
| `ui_layer.cpp`, `on_begin_pass` | Allocated a `std::vector` on every render pass with more than one target (on or off) | a heap allocation per pass |

The patch makes all of that stop while XPAR is off: each of those hooks first reads one atomic flag and returns; the present copies nothing; HUD learning pauses; the vector becomes a fixed array. When XPAR is switched back on, the HUD tracking starts from scratch (as the panel's Relearn does) so nothing stale is used.

What is left in S2, by design:

- ReShade still calls each registered FrameWarp hook. With the patch, each call returns after one relaxed atomic load. Unregistering the hooks at run time would remove even that, but ReShade's event lists aren't safe to change while other threads are dispatching events, so it isn't done.
- Hooks that keep track of resources being created and destroyed (`init_pipeline`, `destroy_pipeline`, `destroy_resource`, `create_resource`) keep running: skipping them would leave stale handles that later point at other objects. They fire when the game creates things, not per frame.
- The other modules (`camera_search`, `mv_probe`, `depth_choice`, `ui_probe`) already pause themselves when XPAR is off or diagnostics are off.
- The presenter process hides its overlay while XPAR is off and stops drawing.

Status: the patch applies to the pinned commit with `git apply --check` and both changed files pass a Clang syntax check against the Windows headers. **It has not been built with MSVC or run.** It only takes effect in a build from this repository (install path B); the prebuilt FrameWarp release (path A) does not have it.

### Found, not changed yet (measure first)

These matter when XPAR is **on** (S3). Changing them without numbers would be guessing.

1. **One global mutex for HUD tracking.** `ui_layer` serialises every draw and bind through one `std::mutex`. If CS2 records on several threads (Direct3D 11 deferred contexts), they wait on each other. Fix if S3 shows CPU frame time going up: per-command-list state kept on its own thread, locked only at the present.
2. **The overlay and Windows' presentation path.** The presenter shows the warped frame in its own top-most window over the game. If that changes the game's present mode from *Hardware: Independent Flip* to *Composed: Flip*, Windows' compositor adds a frame of latency to what the game itself presents. PresentMon's `PresentMode` column shows it. This is the first thing to check in S3.
3. **Two processes on one GPU.** The presenter warps on its own Direct3D 12 queue, so the GPU switches between the game's work and the presenter's. FrameWarp's author is investigating the same question (`queue_load` prototype in `addon.cpp`). Check `MsGPUBusy` for `cs2.exe` in S3 against S2.
4. **The frame copy itself.** One full-resolution copy of the back buffer per game frame, plus depth. Small on a modern GPU, but measured, not assumed.
5. **Diagnostics.** `RecordDiagnostics=1` (in the CS2 test profile) turns on timing, logging and captures. Turn it **off** for every performance run: set `RecordDiagnostics=0` in `ReShade.ini` or untick *Record detailed diagnostics*.
6. **Mouse input.** The presenter reads raw mouse input with `RIDEV_INPUTSINK`. That gives it a copy of each mouse event and doesn't delay the game's own input (no low-level hook). With a high polling rate mouse, check the presenter's CPU use.

## How to measure

### Tools

- **[PresentMon](https://github.com/GameTechDev/PresentMon)** 2.x console app (Intel, open source): frame times, display changes, present mode, GPU busy, display latency, and input-to-photon latency.
- **[CapFrameX](https://www.capframex.com/)**, optional: the same PresentMon data with charts.
- **NVIDIA FrameView** or the **Reflex overlay**, optional, NVIDIA only: PC latency, when Reflex is on in CS2.
- **A phone in slow motion** (240 fps): the fallback for end-to-end latency, as in the test plan.

### Setup, the same for every state

1. Same Windows session, power plan on High performance, same GPU driver, same monitor refresh rate. Close the browser, Discord overlay, recording software and anything else that draws over games.
2. CS2 on the test account, `-insecure -dev -windowed -noborder` (Fullscreen Windowed), same video settings every time.
3. `map de_dust2`, `exec warpstrike_test`. The first time, stand somewhere with a long view and type `getpos`; it prints a `setpos ...; setang ...` line. Paste that line at the start of every run, so each one sees the same scene. Let it settle for 30 seconds.
4. Two fps settings, each a separate set of runs:
   - `fps_max 0` (uncapped): shows CPU and GPU cost.
   - `fps_max` at half your refresh rate: the case the warp is for.
5. Diagnostics off in FrameWarp (`RecordDiagnostics=0`).

### Recording

Run the PresentMon console app (the file is named like `PresentMon-2.x.x-x64.exe`) from an administrator terminal, capturing both the game and the presenter, 60 seconds after a 5 second delay:

```powershell
PresentMon-2.x.x-x64.exe --process_name cs2.exe --process_name FrameWarpPresenter.exe --delay 5 --timed 60 --terminate_after_timed --output_file C:\WarpStrike\captures\s2_1.csv
```

Name the files `<state>_<run>.csv`: `s2_1.csv`, `s2_2.csv`, `s3_1.csv` ... Record **three runs per state**, and alternate the order (S2, S3, S2, S3 ...) so that heat and background tasks don't favour one state. S2 and S3 are the runs that matter, and switching between them needs only the XPAR checkbox, no restart. S1 checks the patch; S0 is optional, a reference. Changing state means closing CS2:

- **S0:** `scripts\uninstall-all.ps1`, verify game files.
- **S1:** ReShade installed, FrameWarp not (`install-cs2.ps1` not run, or `install-cs2.ps1 -Uninstall`).
- **S2:** everything installed, XPAR unticked in the panel (Home > Add-ons > XPAR), then wait 10 seconds before recording.
- **S3:** XPAR ticked.

Then summarise:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\compare-presentmon.ps1 -Path C:\WarpStrike\captures\*.csv
```

The baseline is `s2` unless you pass `-Baseline`. It prints, per capture and per state, then each state's difference from the baseline (`s0` marked as a reference): average fps, 1% and 0.1% lows, 99th percentile frame time, frame time standard deviation (pacing), time between display changes, display latency, input-to-photon latency, PC latency when available, and the present modes seen.

### Acceptance criteria

**S3 against S2** (WarpStrike on against off, ReShade in both): the result that describes WarpStrike. See the S3 criteria below.

**S2 against S1** (FrameWarp loaded and off must add nothing measurable):

- Average fps and 1% low: the difference between the states' means is smaller than the spread of S1's own three runs, and under 1%.
- 99th percentile frame time and frame time standard deviation: not higher than S1's worst run.
- `PresentMode` for `cs2.exe`: the same as S1 in every run.
- No `FrameWarpPresenter.exe` frames, or none displayed (the overlay is hidden).

**S1 or S2 against S0** (ReShade's own cost): a reference, reported as is and labelled as ReShade's cost. It is never a pass or fail for WarpStrike. If it is too high for someone, the only fix is not loading ReShade, which is S0.

**S3** (warp on), reported against S2:

- `cs2.exe`: average fps, 1% low, `MsGPUBusy`, `PresentMode`. A drop here is the cost of the warp.
- `FrameWarpPresenter.exe`: `MsBetweenDisplayChange` should match the refresh interval, with a small standard deviation.
- Latency: FrameWarp's own readout under its counter, PC latency if Reflex is on, and the phone test from the test plan.

Write the results into a short table in a test report issue, with the hardware and settings. Only numbers from these runs go into the README or the announcement, and they are always S3 against S2.
