# Third-party notices

WarpStrike is licensed under the GNU General Public License v3.0 (see `LICENSE`).

## Included (as a git submodule)

| Component | Where | Licence | Notes |
|---|---|---|---|
| [FrameWarp / Reshade-Asynchronous-Reprojection](https://github.com/xPoiler/Reshade-Asynchronous-Reprojection) by xPoiler | `upstream/FrameWarp`, pinned to commit `15f6e56` (2.5.0) | GPL-3.0 | The reprojection engine. Its own third-party notices (ReShade headers BSD-3-Clause, Dear ImGui MIT, Vulkan headers Apache-2.0, NVIDIA NGX SDK under NVIDIA's licence) are in `upstream/FrameWarp/THIRD_PARTY_NOTICES.md` and apply to anything built from it. |

Binaries built from this repository include FrameWarp's code, so the GPL-3.0 applies to them: anyone who distributes them must also offer the corresponding source, including the submodule commit and everything in `patches/`.

## Fetched at build time, not included

| Component | Licence | Notes |
|---|---|---|
| [NVIDIA DLSS SDK](https://github.com/NVIDIA/DLSS) (NGX headers and `nvsdk_ngx_d.lib`) | NVIDIA's SDK licence | FrameWarp's build requires it. `scripts/build.ps1` clones it into `upstream/FrameWarp/third_party/DLSS`, which `.gitignore` keeps out of this repository. |

## Not included and never redistributed

- `nvngx_latewarp.dll` (NVIDIA Reflex 2 Frame Warp runtime) and any other NVIDIA runtime DLL. CS2 has no NGX/DLSS, so WarpStrike does not use them.
- ReShade itself. Install it from https://reshade.me.

## Used only as reference (no code copied)

| Project | Licence | What we looked at |
|---|---|---|
| [Reflex2Warp](https://github.com/JeanueOW/reflex2warp) by JeanueOW | MIT | HUD separation, first-person near mask and edge fill ideas. Its code is tied to D3D12, NGX and Latewarp, which CS2 does not have. |
| [reflex2-framewarp-reshade](https://github.com/chasmlol/reflex2-framewarp-reshade) and [Warp Lab](https://github.com/chasmlol/reflex2-warp-lab) by chasmlol | MIT (as listed by Reflex2Warp) | Background on the Latewarp runtime and mouse-reference timing. |
| [ReShade_advancedfx](https://github.com/advancedfx/ReShade_advancedfx) (HLAE) | MIT | Prior art for a ReShade add-on that works alongside HLAE in Source-engine games (not checked against CS2). |

If code from any MIT project is copied in later, its copyright notice and licence text go into this file and next to the copied code. MIT code can be included in a GPL-3.0 project.
