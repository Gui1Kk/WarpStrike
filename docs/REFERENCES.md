# References

What already exists, what WarpStrike reuses and why. Checked on 2026-12-19.

## Frame warp / reprojection mods

| Project | API | Needs | Licence | Use in WarpStrike |
|---|---|---|---|---|
| [FrameWarp (Reshade-Asynchronous-Reprojection)](https://github.com/xPoiler/Reshade-Asynchronous-Reprojection), xPoiler, v2.5.0 | D3D12, **D3D11**, Vulkan | ReShade 6.x with add-ons; DLSS/FSR optional | GPL-3.0 | **Base engine**, as a submodule. Its DX11 path without an upscaler (ReShade depth, camera search, motion from the picture) is what CS2 needs. Tested by its author in DX11 games such as Resident Evil 2, Dark Souls Remastered and Metro 2033 Redux; not in CS2. |
| [Reflex2Warp](https://github.com/JeanueOW/reflex2warp), JeanueOW | D3D12 only | DLSS on, NVIDIA RTX, `nvngx_latewarp.dll` | MIT | Reference only. Every path goes through NGX/Streamline and NVIDIA's Latewarp runtime, which CS2 doesn't load. |
| [reflex2-framewarp-reshade](https://github.com/chasmlol/reflex2-framewarp-reshade), [Warp Lab](https://github.com/chasmlol/reflex2-warp-lab), chasmlol | D3D12 | Latewarp runtime | MIT (per Reflex2Warp's notices) | Background reading. |
| PureDark's Frame Warp demo (Patreon) | not public | Reflex 2 DLLs from a game build | closed | Not usable. |
| Low_Latency_Layer (Linux, Vulkan layer) | Vulkan | Linux | unknown | Mentioned in the news as tested with CS2; unclear whether it warps frames or only cuts queueing. Not used. |

## Why not use NVIDIA's runtime

NVIDIA's Frame Warp runtime (`nvngx_latewarp.dll`, NGX feature 15) is loaded through NGX on a D3D12 device. CS2 renders with D3D11 or Vulkan and has no NGX. FrameWarp's own warp engine runs on any GPU and doesn't need it.

## CS2 facts the design relies on

- Default renderer on Windows: D3D11. `-vulkan` switches to Vulkan.
- Executable: `Counter-Strike Global Offensive\game\bin\win64\cs2.exe`. ReShade's `dxgi.dll` goes next to it.
- HUD: Panorama UI, drawn late in the frame. Whether it lands in its own render target or straight on the back buffer is the first thing to find out (see TESTING).
- Viewmodel: drawn with its own near projection. Its depth may or may not share the world's depth buffer; to be checked.
- `-insecure` disables VAC for the session.

These are working assumptions until the baseline test confirms them.

## News coverage of the original mods

- DSOGaming, "This mod brings NVIDIA Reflex 2 to any DX12 game that supports DLSS": https://www.dsogaming.com/mods/this-mod-brings-nvidia-reflex-2-to-any-dx12-that-supports-dlss/
- Tom's Hardware on PureDark's demo: https://www.tomshardware.com/pc-components/gpus/intrepid-modder-builds-frame-warp-demo-from-nvidia-reflex-2-binaries-tech-remains-mysteriously-shelved-despite-greatly-reducing-latency
- NVIDIA, Reflex 2 announcement: https://www.nvidia.com/en-us/geforce/news/reflex-2-even-lower-latency-gameplay-with-frame-warp
- PC Gamer on the Anti-Lag+ bans: https://pcgamer.com/valve-warns-counter-strike-2-players-use-amds-anti-lag-feature-get-banned
