# Patches

Changes WarpStrike makes to FrameWarp for CS2. They apply to the commit pinned in `upstream/FrameWarp` (2.5.0, `15f6e56`), in the order of `series`.

1. `0001-d3d11-xpar-off.patch` skips selected D3D11 copies and draw tracking while XPAR is off. Residual work remains. See [measurement protocol](../docs/PERFORMANCE.md).
2. `0002-msvc-shader-literals.patch` splits the embedded shader into smaller literals for MSVC 19.44 (C2026). It preserves the concatenated HLSL.
3. `0003-xpar-smoke.patch` adds `pipeline_tests.exe --xpar` for synthetic marker and depth checks without the optional NVIDIA Latewarp runtime. The original comparison test still requires that runtime.

4. `0004-reflex-passthrough.patch` lets NVIDIA Reflex work in CS2 with ReShade installed ([#34](https://github.com/Gui1Kk/WarpStrike/issues/34)). ReShade gives the game a proxy of its device, and NVAPI refuses Reflex calls made with it. The patch hooks the five Reflex entry points (`NvAPI_D3D_SetSleepMode`, `_GetSleepStatus`, `_Sleep`, `_SetLatencyMarker`, `_GetLatency`) and swaps the device argument for the original device, which ReShade 6.9's proxy returns for `IID_UnwrappedObject`. Nothing else changes. Turn it off with `ReflexPassthrough=0` under `[FrameWarp]` in `ReShade.ini`. It hooks NVAPI inside the game: use it only with `-insecure -dev` on the test account. See [Testing 0004](#testing-0004-reflex-passthrough).
5. `0005-hud-copy-confirm.patch` tries to keep the CS2 HUD still while the picture is warped ([#22](https://github.com/Gui1Kk/WarpStrike/issues/22)). In the first test the panel showed the HUD layer taken on every frame and **0 handed over**, so the HUD was warped with the scenery. On Direct3D 11, FrameWarp copies the picture just before the HUD is drawn, but it only uses that copy when the game then *draws* the finished picture onto the screen. Copies onto the screen were only followed on Direct3D 12. If CS2 *copies* its finished picture onto the screen, the copy was thrown away every frame. With the patch, that copy counts too. It also adds a tally to the diagnostics log every 600 frames, which shows what CS2 really does even if this guess is wrong. Turn it off with `HudCopyConfirm=0` under `[FrameWarp]` in `ReShade.ini`. Use it only with `-insecure -dev` on the test account. See [Testing 0005](#testing-0005-hud-copy-confirm).
6. `0006-exit-guards.patch` stops late D3D destruction callbacks from touching destroyed state during process exit. The CS2 console `quit` stack went through a global depth reader and the camera map.
7. `0007-hud-present.patch` offers the retained DX11 before/after pair after three consecutive uncontested frames. A single pending picture is a heuristic. Compare the log's `offered` count with actual handovers and check for scenery frozen with the HUD. Set `HudPresentConfirm=0` under `[FrameWarp]` to disable this path.
8. `0008-warp-age.patch` separates display timing from the overlay. FT is game frame time. AGE estimates the warped camera's age at Present. XPAR estimates the difference from modeled game latency in ms. Negative means a newer camera. Dashes indicate missing samples. None measures click-to-photon latency.
9. `0009-driver-latency.patch` reports NVAPI low latency and game Sleep separately. The optional DX11 request lasts for the session and leaves game-managed timing alone. It does not enable the game's Reflex menu option or Boost.
10. `0010-native-depth.patch` adds a session preference for matching DX11 scene depth up to 3840×2160. It may cost VRAM and GPU time. The 256×144 alignment probe stays small.
11. `0011-engine-selector.patch` exposes the existing engine selector in Warp. XPAR stays the default. NVIDIA Latewarp requires the presenter to initialize the optional runtime. No NVIDIA DLL is supplied.

The baseline test runs the stock FrameWarp release (install path A). These patches only take effect in a build from this repository (path B).

## Making a patch

```powershell
scripts\build.ps1                      # pinned FrameWarp + current patches
cd upstream\FrameWarp
git switch -c cs2-work                 # local branch, never pushed upstream from here
# ...edit. Build here directly (scripts\build.ps1 resets the submodule):
cmake --build build --config Release
git commit -am "CS2: capture Panorama before it draws onto the back buffer"
git format-patch -1 -o ..\..\patches  # writes 0001-CS2-....patch
cd ..\..
# add the new file name to patches\series, then check from a clean state:
scripts\build.ps1
```

Rules:

- One problem per patch, with a message that says what CS2 does and why the change is needed.
- Keep patches small and generic where possible, so they can be offered back to xPoiler.
- Never add code that hides from, disables or bypasses anti-cheat.

## Testing 0004 (Reflex passthrough)

Only on the test account, with `-insecure -dev -windowed -noborder`, offline with bots. Needs Visual Studio 2022 with **Desktop development with C++**, Git and CMake 3.24+.

1. Build and install the patched FrameWarp (path B), from the WarpStrike folder with CS2 closed:

   ```powershell
   .\scripts\build.ps1 -CheckTools
   .\scripts\build.ps1
   .\scripts\uninstall-all.ps1     # removes the stock FrameWarp copies, keeps ReShade
   .\scripts\install-cs2.ps1       # installs the build from upstream\FrameWarp\build\Release
   ```

   The first build downloads the DLSS SDK headers once.

2. **A, passthrough on (default).** Start CS2 and open Settings > Video. NVIDIA Reflex Low Latency should be selectable. Set it to **Enabled**. In ReShade (Home), open the XPAR panel:
   - **Streamline diagnostics** should read `Reflex passthrough: N/5 entry points routed, M calls passed the original device`, with M growing.
   - **Prevent GPU queueing** should read `(off: the game's Reflex is on)`.

3. **B, passthrough off.** Close CS2. In `game\bin\win64\ReShade.ini`, add:

   ```ini
   [FrameWarp]
   ReflexPassthrough=0
   ```

   Start CS2: Reflex should be unavailable again. That shows the patch made the difference. Remove the two lines afterwards.

4. **Measure** with the same `fps_max`, XPAR state and settings in both runs, following [PERFORMANCE.md](../docs/PERFORMANCE.md). Name the captures `reflexon_<n>.csv` (A, Reflex Enabled) and `reflexoff_<n>.csv` (B), at least three runs each:

   ```powershell
   .\scripts\compare-presentmon.ps1 -Path captures\reflex\*.csv -Baseline reflexoff
   ```

   PresentMon's `MsPCLatency` reads Reflex's latency markers, so it may only have values in A. Note which runs have it.

What to send back: whether Reflex became selectable, the two panel lines, the `WarpStrike Reflex passthrough:` line from `ReShade.log`, and any crash or freeze. If `ReShade.log` shows `=via-query` for an entry point and Reflex is still unavailable, CS2 looked that function up before the add-on loaded. That case needs another approach.

## Testing 0005 (HUD copy confirm)

With patch 0007, set `HudPresentConfirm=0` for both runs below to isolate 0005. Restore the default afterwards.

Only on the test account, with `-insecure -dev -windowed -noborder`, offline with bots, at the same settings as the first test ([TESTING.md](../docs/TESTING.md)). Needs the same tools as path B: Visual Studio 2022 with **Desktop development with C++**, Git and CMake 3.24+.

1. Build and install the patched FrameWarp (path B), from the WarpStrike folder with CS2 closed. If you already built for 0004, `git pull` first and run the same four lines again:

   ```powershell
   git pull
   .\scripts\build.ps1 -CheckTools
   .\scripts\build.ps1
   .\scripts\uninstall-all.ps1     # removes the FrameWarp copies, keeps ReShade
   .\scripts\install-cs2.ps1       # installs the build from upstream\FrameWarp\build\Release
   ```

2. In the XPAR panel, tick **Record detailed diagnostics (for troubleshooting)**, so the tallies reach the log. Untick it after the test.

3. **A, patch on (default).** Start CS2, open the console and run `map de_dust2`, then `exec warpstrike_test`, play for at least 2 minutes and repeat steps 5 and 6 of TESTING.md (HUD and weapon while you turn). In ReShade (Home), XPAR panel, write down:
   - `Game's HUD layer: found (...), taken on N frames, M handed over`. **M should now grow.**
   - `WarpStrike: HUD confirmed by a copy onto the screen on K frames`.
   - `HUD in use: from ...`, if the line shows.

4. **B, patch off.** Close CS2. In `game\bin\win64\ReShade.ini`, add:

   ```ini
   [FrameWarp]
   HudCopyConfirm=0
   ```

   Start CS2 and repeat step 3. The panel should read `WarpStrike: HUD copy confirm off (HudCopyConfirm=0)`, and M should stay at 0 as in the first test. Remove the two lines afterwards.

5. Compare A and B on the same spots: does the HUD (money, health, radar, crosshair) stay still in A while the scenery moves? Does anything new break in A, like a HUD that flickers, a dark or bright patch, or a ghost of the HUD?

What to send back: the three panel lines from A and B, what you saw in step 5, and every `WarpStrike HUD (Direct3D 11) over 600 presents:` line from `game\bin\win64\ReShade.log`, plus the `XPAR: the final draw (Direct3D 11) reads:` line if it is there. If M stays at 0 in A too, those log lines say which way CS2 goes instead:

| Log count that grows | What it means |
|---|---|
| `copies onto the back buffer from it`, with `confirmed` growing | CS2 copies its picture onto the screen. This patch is the fix. |
| `back-buffer draws not reading it` | CS2 draws onto the screen from another texture. Needs a new patch. |
| `given up` | CS2 draws over its picture after the HUD starts. Needs a new patch. |
| `still open at the present` | The final transfer was not observed. Check the fallback in 0007. |
| `HUD layers read by the final draw` | CS2 has a separate HUD layer. The handover then fails elsewhere. |

