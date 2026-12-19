# Architecture

## The idea

A game shows each frame a little after it read your mouse: input sampling, simulation, rendering and the display queue all take time. Frame warp hides part of that delay. Right before each display refresh, it takes the newest finished frame and moves it to the camera orientation your mouse gives *now*.

For a pure rotation the move doesn't depend on depth: every pixel shifts by the same rotation, so a homography of the image is exact. Translation (walking, strafing) needs per-pixel depth, and it uncovers areas the frame never rendered.

```text
mouse ──► newest yaw/pitch ─┐
                            ▼
CS2 frame N (colour + depth + camera) ──► reproject to new camera ──► HUD/viewmodel kept still ──► display
                            ▲
refresh clock (every vblank)┘
```

## Pieces

WarpStrike reuses FrameWarp's design without changes so far:

1. **In-game add-on** (`FrameWarp.addon64`, loaded by ReShade inside `cs2.exe`). On each `Present` it copies the finished colour, the depth buffer ReShade picked, a HUD layer or a copy of the frame from just before the HUD, and any camera matrices or motion vectors it found. It shares them with the presenter through shared D3D12 textures and fences (for a D3D11 game, the add-on opens D3D12-compatible shared textures on the game's adapter).
2. **Presenter** (`FrameWarpPresenter.exe`, its own process). Runs on its own D3D12 queue at the display's refresh rate. It predicts the camera for the next vblank from the latest mouse input and its learned model of how the game turns, warps the shown frame, puts the HUD back on top and presents into a click-through DirectComposition overlay above the game.
3. **Camera model.** CS2 hands no camera to an upscaler, so FrameWarp falls back to its camera search: it collects candidate view/projection matrices from the game's constant buffers and keeps the one whose predicted motion matches what it sees. Failing that, it estimates the turn from motion vectors or from the picture.

See `upstream/FrameWarp/docs/architecture.md` for the full detail.

## What is specific to CS2

| Topic | Expected issue | Plan |
|---|---|---|
| Depth | ReShade must find the scene depth. MSAA and the viewmodel's separate projection can confuse the choice. | Baseline test with MSAA off; check with ReShade's DisplayDepth effect. If FrameWarp's choice is wrong, add a CS2 rule in `depth_choice.cpp` via a patch. |
| HUD (Panorama) | If Panorama draws straight onto the back buffer, FrameWarp's "copy before HUD" pattern for D3D11 isn't covered yet (upstream lists it as a gap). The HUD would then smear with the world. | Use FrameWarp's diagnostics capture (*Record detailed diagnostics*, then Ctrl+Shift+D) to find where Panorama starts drawing. Patch a capture point for that pattern. |
| Viewmodel | The weapon and hands must stay fixed on screen. If they share the depth buffer, a near-depth threshold works; if not, they need a draw-call based mask. | Compare with the viewmodel hidden (`r_drawviewmodel 0` with `sv_cheats 1`, if the current build still has that cvar) to isolate the effect. |
| Crosshair | Part of the HUD; must not lag or double. | Covered by the HUD work; checked in every test. |
| Sub-tick input | CS2 timestamps inputs between ticks. Warp changes only what is shown, never the input sent to the server. | Nothing to do; noted for the write-up. |
| Fast flicks | Large turns uncover screen edges the frame never drew. | FrameWarp's background memory and dithered edge fill; tune after the baseline. |
| Frame pacing | Warp helps most when fps is below the refresh rate and steady. CS2's own `fps_max` and NVIDIA Reflex interact with FrameWarp's queue control. | Test matrix in TESTING: Reflex off/on, `fps_max` at half refresh and at refresh. |

## Patch workflow

CS2 changes live in `patches/` as `git format-patch` files against the pinned FrameWarp commit, listed in order in `patches/series`. `scripts/build.ps1` resets the submodule to the pinned commit, applies the series and builds. This keeps the upstream diff small and easy to send back to xPoiler.

## Build

FrameWarp's CMake needs Windows, MSVC x64 and the NVIDIA DLSS SDK headers and loader library (`nvsdk_ngx_d.lib`), even though CS2 never uses DLSS, because the presenter links them for the optional Latewarp engine. `scripts/build.ps1` clones the SDK once into the ignored `third_party/DLSS` folder.

Outputs (in `upstream/FrameWarp/build/Release`):

- `FrameWarp.addon64`
- `FrameWarp/FrameWarpPresenter.exe`
- plus `shaders/XPAR.addonfx` from the source tree
