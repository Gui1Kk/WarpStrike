# Patches

Changes WarpStrike makes to FrameWarp for CS2. They apply to the commit pinned in `upstream/FrameWarp` (2.5.0, `15f6e56`), in the order of `series`.

1. `0001-d3d11-xpar-off.patch` skips selected D3D11 copies and draw tracking while XPAR is off. Residual work remains. See [measurement protocol](../docs/PERFORMANCE.md).
2. `0002-msvc-shader-literals.patch` splits the embedded shader into smaller literals for MSVC 19.44 (C2026). It preserves the concatenated HLSL.
3. `0003-xpar-smoke.patch` adds `pipeline_tests.exe --xpar` for synthetic marker and depth checks without the optional NVIDIA Latewarp runtime. The original comparison test still requires that runtime.

4. `0004-reflex-passthrough.patch` lets NVIDIA Reflex work in CS2 with ReShade installed ([#34](https://github.com/Gui1Kk/WarpStrike/issues/34)). ReShade gives the game a proxy of its device, and NVAPI refuses Reflex calls made with it. The patch hooks the five Reflex entry points (`NvAPI_D3D_SetSleepMode`, `_GetSleepStatus`, `_Sleep`, `_SetLatencyMarker`, `_GetLatency`) and swaps the device argument for the original device, which ReShade 6.9's proxy returns for `IID_UnwrappedObject`. Nothing else changes. Turn it off with `ReflexPassthrough=0` under `[FrameWarp]` in `ReShade.ini`. It hooks NVAPI inside the game: use it only with `-insecure -dev` on the test account. See [Testing 0004](#testing-0004-reflex-passthrough).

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
