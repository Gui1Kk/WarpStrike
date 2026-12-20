<div align="center">

# WarpStrike

**Frame warp for Counter-Strike 2.**<br>
Late camera reprojection, the idea behind NVIDIA Reflex 2 Frame Warp, on CS2's DirectX 11 renderer, through a ReShade add-on.

[![License: GPL-3.0](https://img.shields.io/badge/license-GPL--3.0-blue)](LICENSE)
![Platform: Windows 10/11](https://img.shields.io/badge/platform-Windows%2010%2F11-0078D6)
![Game: CS2 on DirectX 11](https://img.shields.io/badge/CS2-DirectX%2011-orange)
[![Built on FrameWarp 2.5.0](https://img.shields.io/badge/built%20on-FrameWarp%202.5.0-555)](https://github.com/xPoiler/Reshade-Asynchronous-Reprojection)
![Status: experimental, untested in game](https://img.shields.io/badge/status-experimental%2C%20untested%20in%20game-red)

English | [Português (Brasil)](docs/pt-BR/README.md)

</div>

> [!CAUTION]
> **Read the [risk notice](DISCLAIMER.md) before installing.**
> - Start CS2 with WarpStrike installed **only** with the launch options **`-insecure -dev`**.
> - Use a **disposable test account with nothing of value**, offline, on a local server with bots.
> - **Uninstall it after testing** (`scripts\uninstall-all.ps1`) and remove `-insecure -dev` before you use that account to play.
> - Even after uninstalling, **we do not guarantee the account's safety**.
> - WarpStrike is provided as is, with no warranty. **We are not responsible for any loss**, bans included. You have been warned.

> [!IMPORTANT]
> **Status: experimental.** Nothing here has been confirmed working in CS2 yet, and no performance or latency numbers have been measured. The first milestone is the [test plan](docs/TESTING.md).

> [!WARNING]
> **ReShade has a cost of its own.** ReShade intercepts every DirectX 11 call CS2 makes, so just having it installed can cost a little performance and latency, even with WarpStrike switched off. For every test of this ReShade-based version (everything before the planned Reflex 2 work), compare **WarpStrike on against WarpStrike off, with ReShade installed in both**. A comparison against the clean game measures ReShade, not WarpStrike, and only counts as a reference. See [docs/PERFORMANCE.md](docs/PERFORMANCE.md).

<!-- MEDIA: A/B clip or GIF, warp off vs. on, same flick, fps_max 60 on a high-refresh monitor. Goes in docs/media/ after the first test. See docs/media/README.md. -->

## What it is

When a game renders fewer frames than your monitor shows, every refresh repeats an image that was aimed where your camera pointed one or more frames ago. Frame warp fixes the part of that you can see: right before each refresh, it takes the newest finished frame and moves it to where your mouse points *now*.

The goal is a CS2 that turns as smoothly as your monitor refreshes and answers the mouse sooner, without changing anything the game sends to the server. Whether it gets there in CS2, and by how much, is what the tests are for.

## How it works

```text
mouse ──► newest yaw/pitch ──┐
                             ▼
CS2 frame (colour + depth + camera) ──► reproject to the new camera ──► HUD and weapon kept still ──► display
                             ▲
refresh clock (every vblank) ┘
```

- **ReShade** loads into CS2 and gives access to each finished frame and its depth buffer.
- **[FrameWarp](https://github.com/xPoiler/Reshade-Asynchronous-Reprojection)** by xPoiler does the reprojection: an add-on inside the game copies the frame out, and a separate presenter process warps it at the display's refresh rate and shows it in an overlay. It already supports DirectX 11 games without DLSS.
- **WarpStrike** is the CS2 part on top: install and removal scripts, a test profile and configs, a test plan, and, once testing shows what breaks, patches for the HUD (Panorama) and the viewmodel, which must not move with the world.

Details in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Status

| Piece | State |
|---|---|
| FrameWarp 2.5.0 as the engine | Included as a submodule, unchanged |
| Install, uninstall and toggle scripts | Written; checked on mock folders only, not on Windows |
| Test profile and offline config | Written; not run in CS2 |
| HUD (Panorama) kept still | Not started; depends on the first test |
| Viewmodel kept still | Not started; depends on the first test |
| Latency and frame pacing measurements | Not done |
| Prebuilt release | None yet |

## Requirements

- Windows 10 1703+ or Windows 11, with Hardware-accelerated GPU scheduling on
- CS2 on DirectX 11 (the default; no `-vulkan`), in **Fullscreen Windowed** mode (forced by `-windowed -noborder`, below)
- [ReShade](https://reshade.me) 6.x **with full add-on support**, installed for `cs2.exe`
- Microsoft Visual C++ Redistributable 2015–2022 (x64)
- Launch options **`-insecure -dev -windowed -noborder`**: `-insecure -dev` are required for safety; `-windowed -noborder` start CS2 as a borderless window, which is Fullscreen Windowed at your desktop resolution
- To build from source: Visual Studio 2022 (MSVC x64), CMake 3.24+, Git

## Install

Full guide: [docs/INSTALL.md](docs/INSTALL.md) ([Português](docs/pt-BR/INSTALL.md)). The short version, with ReShade already installed for `cs2.exe` and the [FrameWarp 2.5.0 release](https://github.com/xPoiler/Reshade-Asynchronous-Reprojection/releases) extracted:

```powershell
git clone --recursive https://github.com/Gui1Kk/WarpStrike
cd WarpStrike
powershell -ExecutionPolicy Bypass -File scripts\install-cs2.ps1 -FrameWarpDir "C:\path\to\FrameWarp-2.5.0"
```

Then set the launch options on the test account:

```
-insecure -dev -windowed -noborder
```

## Uninstall

After every test session, before the account is used for anything else:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\uninstall-all.ps1
```

Then remove `-insecure -dev` from the launch options and verify the game files in Steam. The script lists everything it will delete and asks first; see [docs/INSTALL.md](docs/INSTALL.md#uninstall-after-testing).

## Repository layout

```text
WarpStrike/
├── upstream/FrameWarp/   FrameWarp (git submodule, pinned to 2.5.0)
├── patches/              CS2 changes to FrameWarp, applied at build time (none yet)
├── profiles/cs2/         FrameWarp settings for CS2 tests
├── cfg/                  console config for an offline test server
├── scripts/              build, install, uninstall, toggle
├── docs/                 install guide, test plan, architecture, safety, references
│   └── pt-BR/            Portuguese translation
└── .github/              issue and pull request templates
```

## Roadmap

1. **Baseline:** stock FrameWarp in CS2 offline. Does ReShade see the depth buffer? Does the presenter hold the refresh rate?
2. **HUD:** keep Panorama still. FrameWarp lists DirectX 11 games that draw the HUD straight onto the back buffer as a gap, and CS2 may be one of them.
3. **Viewmodel:** hold the weapon and hands still, by depth or by draw call.
4. **Edges:** tune what fills the screen edge on fast flicks.
5. **Measure:** latency and frame pacing with and without the warp, with recordings.
6. **Release:** binaries, a short video, and the announcement.

## FAQ

**Is this a cheat?**
No. It works only on frames the game has already rendered: their colour, their depth and the camera the game hands the GPU. It shows nothing the game doesn't already draw, doesn't aim or move for you, and changes nothing sent to the server. VAC can still flag it, which is why it is for offline testing only.

**Will I get VAC banned?**
With `-insecure`, VAC is off for that session and you can't join secured servers. That lowers the risk; it does not remove it, and nobody can promise it. Hence the rules: a disposable account, `-insecure -dev`, offline only, and a full uninstall afterwards. See [DISCLAIMER.md](DISCLAIMER.md).

**Can I use it in matchmaking, Premier or FACEIT?**
No. Never.

**Does it raise my fps?**
No. The game renders the same number of frames. What can change is how smoothly the view turns between them and how soon a mouse movement shows on screen. Nothing has been measured yet.

**Why compare against WarpStrike off instead of the clean game?**
Because ReShade, which WarpStrike needs, can cost a little on its own just by being loaded. WarpStrike on against off, with ReShade in both, shows what WarpStrike does. The clean game is only a reference for ReShade's own cost.

**Why not use NVIDIA Reflex 2 or Reflex2Warp?**
Both depend on DirectX 12 and DLSS: NVIDIA's runtime (`nvngx_latewarp.dll`) is loaded through DLSS. CS2 renders with DirectX 11 and has no DLSS. See [docs/REFERENCES.md](docs/REFERENCES.md).

**Does it work on AMD or Intel GPUs?**
FrameWarp's own warp engine doesn't need NVIDIA hardware. Nobody has tried it with CS2 on any GPU yet.

**What about Vulkan (`-vulkan`)?**
FrameWarp supports Vulkan, but WarpStrike targets CS2's default DirectX 11 renderer first.

## Contributing

Test reports are the most useful thing right now: open an issue with the **Test report** template. Pull requests go to the `dev` branch. See [CONTRIBUTING.md](CONTRIBUTING.md).

## Credits and licence

WarpStrike is GPL-3.0 because it builds on FrameWarp. Third-party licences are in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

- [FrameWarp](https://github.com/xPoiler/Reshade-Asynchronous-Reprojection) by xPoiler: the reprojection engine.
- [ReShade](https://reshade.me) by crosire: the add-on host.
- [Reflex2Warp](https://github.com/JeanueOW/reflex2warp) by JeanueOW, and chasmlol's Latewarp research: reference only, no code copied.

WarpStrike is an independent project, not affiliated with or endorsed by Valve, NVIDIA, the ReShade project or xPoiler. Counter-Strike is a trademark of Valve Corporation. NVIDIA and Reflex are trademarks of NVIDIA Corporation.
