# WarpStrike

**Frame warp for Counter-Strike 2.** Late camera reprojection, the idea behind NVIDIA Reflex 2 Frame Warp, brought to CS2's DirectX 11 renderer through a ReShade add-on.

English | [Português (Brasil)](README.pt-BR.md)

> [!WARNING]
> **Offline and `-insecure` only.** WarpStrike loads ReShade with full add-on support into CS2. Never start CS2 with it installed unless the launch options include `-insecure`, and never on an account you care about. Valve has banned players for latency tools that hook CS2's rendering (AMD Anti-Lag+, 2023). Use a separate test account, local servers with bots, and the toggle script before you go back to normal play. See [docs/SAFETY.md](docs/SAFETY.md).

> [!IMPORTANT]
> **Status: experimental, not yet tested in game.** Nothing here has been confirmed working in CS2 yet. The first milestone is the test plan in [docs/TESTING.pt-BR.md](docs/TESTING.pt-BR.md).

## What it does

Every time your display refreshes, the newest frame CS2 rendered is moved to where your camera points *now*, using your latest mouse input and the scene's depth. A game at 120 fps on a 240 Hz monitor then turns at 240 Hz, and the delay between moving the mouse and seeing the view turn gets shorter.

The HUD (Panorama) and the viewmodel (your weapon and hands) must not move with the world. Handling them correctly is most of the CS2-specific work.

## How it is built

WarpStrike does not start from scratch. It packages and adapts **[FrameWarp](https://github.com/xPoiler/Reshade-Asynchronous-Reprojection)** by xPoiler (GPL-3.0), an open-source asynchronous reprojection add-on for ReShade that already supports DirectX 11 games without DLSS, using ReShade's depth buffer and the game's own camera or motion found on the GPU.

| Part | Where | What |
|---|---|---|
| Reprojection engine | `upstream/FrameWarp` (git submodule, pinned to 2.5.0) | FrameWarp's add-on and presenter, unchanged |
| CS2 patches | `patches/` | Changes to FrameWarp that CS2 needs, applied at build time (none yet; added once testing shows what breaks) |
| CS2 profile | `profiles/cs2/` | Recommended FrameWarp settings for CS2 |
| Test configs | `cfg/` | Console configs for an offline test server |
| Scripts | `scripts/` | Build, install into CS2, and switch ReShade on or off |
| Docs | `docs/` | Architecture, install guide, test plan, safety, references |

Why not port Reflex2Warp, the mod in the news? It needs DirectX 12, DLSS and NVIDIA's `nvngx_latewarp.dll`. CS2 has none of these. See [docs/REFERENCES.md](docs/REFERENCES.md).

## Requirements

- Windows 10 1703+ or Windows 11, with Hardware-accelerated GPU scheduling on
- CS2 on DirectX 11 (the default; no `-vulkan`), in **fullscreen windowed** mode
- [ReShade](https://reshade.me) 6.x **with full add-on support**, installed for `cs2.exe`
- Microsoft Visual C++ Redistributable 2015–2022 (x64)
- Launch options including `-insecure`
- To build from source: Visual Studio 2022 (MSVC x64), CMake 3.24+, Git

## Quick start

Full steps in Portuguese: [docs/INSTALL.pt-BR.md](docs/INSTALL.pt-BR.md).

```powershell
git clone --recursive https://github.com/Gui1Kk/WarpStrike
cd WarpStrike
powershell -ExecutionPolicy Bypass -File scripts\build.ps1
powershell -ExecutionPolicy Bypass -File scripts\install-cs2.ps1
```

Before playing online again:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\toggle-reshade.ps1 -Off
```

## Roadmap

1. **Baseline:** stock FrameWarp in CS2 offline. Does ReShade see the depth buffer? Does the presenter hold the refresh rate?
2. **HUD:** keep Panorama still. FrameWarp lists DirectX 11 games that draw the HUD straight onto the back buffer as a gap, and CS2 may be one of them.
3. **Viewmodel:** hold the weapon and hands still, by depth or by draw call.
4. **Edges:** tune what fills the screen edge on fast flicks.
5. **Measure:** compare latency and smoothness with and without the warp, with recordings.
6. **Release:** binaries, a short video, and the posts.

## Credits and licence

WarpStrike is GPL-3.0, because it builds on FrameWarp. Third-party licences are in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

FrameWarp is by xPoiler. WarpStrike is an independent project and is not affiliated with or endorsed by Valve, NVIDIA, the ReShade project or xPoiler. Counter-Strike is a trademark of Valve Corporation. NVIDIA and Reflex are trademarks of NVIDIA Corporation.
