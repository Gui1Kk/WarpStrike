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
> **Offline experiment.** Read the [risk notice](DISCLAIMER.md) before installing. Use a disposable test account with nothing of value and a local server with bots. Never join online matches, Premier or FACEIT. Launch options cannot guarantee account safety. This project comes without warranty.

WarpStrike tests whether CS2 on DirectX 11 can respond sooner to mouse movement. ReShade supplies a rendered frame and depth data. XPAR, FrameWarp's default engine, reprojects the image using the latest camera orientation. The challenge in CS2 is to keep the crosshair, HUD and weapon steady while the scene moves.

## What has been verified

| Component | Local evidence on Windows |
|---|---|
| Release x64 build | FrameWarp 2.5.0 at `15f6e56` with the [patches](patches/README.md) from `dev` and 148 embedded shaders |
| D3D11 → D3D12 transport | Synthetic textures matched pixel for pixel |
| XPAR | `pipeline_tests.exe --xpar` passed the identity, rotation and parallax checks |
| NVIDIA Latewarp | The optional comparison stopped because `nvngx_latewarp.dll` was missing. XPAR runs without it |
| Installation and removal | Tested with mock files in temporary directories |
| CS2 | In-game validation and measurements of FPS, latency and frame pacing are still pending |

## First offline test

Read the [installation guide](docs/INSTALL.md) and [test plan](docs/TESTING.md). Use Windows 10 or 11, DirectX 11, ReShade 6.x with full add-on support and the Visual C++ x64 Redistributable. Set `-insecure -dev -windowed -noborder` on the test account and verify **Fullscreen Windowed** in the video settings.

To test the patches, build `dev` with Git, CMake 3.24+ and Visual Studio 2022 with x64 C++ support. Use a dedicated checkout outside the game folder. The build script resets the submodule and discards local changes inside it. The first build downloads the DLSS SDK required for compilation.

```powershell
git clone --branch dev --recursive https://github.com/Gui1Kk/WarpStrike
cd WarpStrike
```

If you already cloned the project, start here in the WarpStrike root. If PowerShell blocks local scripts, review them and run the following command once per window. The policy applies only to the current process.

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy RemoteSigned -Force
```

The script looks for CMake 3.24 or later on `PATH`, in `out\tools\cmake\data\bin`, in standard CMake locations and in Visual Studio. No `PATH` changes are needed. If no compatible installation is found, install CMake or the Visual Studio C++ CMake tools. The first command below checks Git, CMake and CTest without changing the submodule. The second builds the project.

```powershell
.\scripts\build.ps1 -CheckTools -Test
.\scripts\build.ps1
```

With the game closed and ReShade installed, run `.\scripts\install-cs2.ps1`. The original FrameWarp distribution is a reference build without the patches. For an extracted WarpStrike package, run `.\scripts\install-cs2.ps1 -FrameWarpDir .\framewarp` from the package root.

The installer skips unavailable Steam libraries. Use `-CS2Dir` to specify the game folder if needed. Confirm with **uppercase `YES`**. Lowercase `yes` cancels installation. Install ReShade first. If `dxgi.dll` or `reshade-shaders\Shaders` is missing next to `cs2.exe`, the script stops without changing anything and offers to download the official ReShade installer (full add-on support) from reshade.me, check its signature and open it for `cs2.exe`; you pick **Standard effects** and finish it. See [install guide, step 1](docs/INSTALL.md#1-install-reshade).

## Pause, restore or remove

Close CS2 and choose one operation. Use the same WarpStrike checkout for each command.

| Goal | Command |
|---|---|
| Check status | `.\scripts\toggle-reshade.ps1 -Status` |
| Store the installation outside the game | `.\scripts\toggle-reshade.ps1 -Off` |
| Restore without rebuilding or reinstalling | `.\scripts\toggle-reshade.ps1 -On` |
| Remove only verified WarpStrike copies | `.\scripts\uninstall-all.ps1` |
| Preview full removal | `.\scripts\uninstall-all.ps1 -Purge -Preview` |
| Remove the active or stored installation | `.\scripts\uninstall-all.ps1 -Purge` |

Pausing stores files in `local-state\<id>` inside the project, outside Git. Keep that folder to restore the installation. Standard removal requires restoring first and leaves ReShade for its own installer. **Confirming `PURGE` also deletes the listed presets, effects, captures and local caches.** Back up anything you want to keep first. Shared caches and custom external paths are outside its scope. Follow the [removal procedure](docs/INSTALL.md#uninstall-after-testing) when testing ends.

## Measurement and contributions

Compare XPAR enabled versus disabled with ReShade loaded in both runs. To estimate residual overhead, compare disabled XPAR against ReShade alone. The `-Off` command removes the loader and changes the baseline. *Show original* is a visual comparison.

See the [PresentMon protocol](docs/PERFORMANCE.md), [architecture](docs/ARCHITECTURE.md) and [references](docs/REFERENCES.md). Target `dev` for pull requests and follow the [contribution guide](CONTRIBUTING.md). Redact personal details from reports and use the [private reporting channel](SECURITY.md) for security issues.

## Credits and licence

WarpStrike is GPL-3.0 because it builds on FrameWarp. Third-party licences are in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

- [FrameWarp](https://github.com/xPoiler/Reshade-Asynchronous-Reprojection) by xPoiler: the reprojection engine.
- [ReShade](https://reshade.me) by crosire: the add-on host.
- [Reflex2Warp](https://github.com/JeanueOW/reflex2warp) by JeanueOW, and chasmlol's Latewarp research: reference only, no code copied.

WarpStrike is an independent project, not affiliated with or endorsed by Valve, NVIDIA, the ReShade project or xPoiler. Counter-Strike is a trademark of Valve Corporation. NVIDIA and Reflex are trademarks of NVIDIA Corporation.
