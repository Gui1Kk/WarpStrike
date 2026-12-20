# Install (CS2, offline, `-insecure -dev`)

English | [Português (Brasil)](pt-BR/INSTALL.md)

> [!CAUTION]
> **Read the [risk notice](../DISCLAIMER.md) before you start.** In short:
> - Start CS2 with WarpStrike installed **only** with the launch options `-insecure -dev`.
> - Use a **disposable test account with nothing of value**, on a local server with bots only.
> - **Uninstall after testing** (see [Uninstall](#uninstall-after-testing)) and remove `-insecure -dev` before you use the account to play.
> - Even then, **we do not guarantee the account's safety afterwards**. We are not responsible for any loss. You have been warned.

> [!WARNING]
> **ReShade has a cost of its own.** ReShade intercepts every DirectX 11 call CS2 makes, so just having it installed can cost a little performance and latency, even with WarpStrike switched off. For every test of this ReShade-based version (everything before the planned Reflex 2 work), compare **WarpStrike on against WarpStrike off, with ReShade installed in both**. A comparison against the clean game measures ReShade, not WarpStrike, and only counts as a reference. See [docs/PERFORMANCE.md](PERFORMANCE.md).

Everything here is for the test account, on a local server with bots. The practical rules are in [SAFETY.md](SAFETY.md).

There are two ways in. **A** is the fastest for a first test: it uses the prebuilt FrameWarp release, and WarpStrike has no CS2 patches yet. **B** builds from this repository and becomes the way in once the CS2 patches exist.

## 0. Prepare Windows and CS2

1. **Hardware-accelerated GPU scheduling:** Settings > System > Display > Graphics > Change default graphics settings > On. Restart if you changed it.
2. **No global FPS cap:** in the NVIDIA Control Panel, Manage 3D settings, leave *Max Frame Rate* and *Background Max Frame Rate* off. FrameWarp does not work with them on.
3. **Visual C++ 2015–2022 x64:** install `vc_redist.x64.exe` from Microsoft if you don't have it.
4. **CS2 launch options** (Steam > CS2 > Properties > General), on the test account:
   ```
   -insecure -dev -windowed -noborder
   ```
   `-insecure -dev` are the safety options from the risk notice. `-windowed -noborder` make CS2 start as a window without borders, which is what Fullscreen Windowed is; Valve lists both for Source 2, with `-noborder` marked as still to be confirmed for CS2 ([Command line options (Source 2)](https://developer.valvesoftware.com/wiki/Command_line_options_(Source_2))). If the window doesn't cover the whole screen, add your monitor's resolution, for example `-w 2560 -h 1440`. No `-vulkan`: the target is DirectX 11.
5. **In game** (Video): check that display mode reads **Fullscreen Windowed**; if it doesn't, set it there. For the first test, turn **NVIDIA Reflex off** and **MSAA off** (or use CMAA2). That removes two variables; they get tested later.

## 1. Install ReShade

1. Download the build **with full add-on support** from https://reshade.me (the lower button). The normal build does not load add-ons.
2. Run the installer and pick `cs2.exe` in:
   ```
   ...\steamapps\common\Counter-Strike Global Offensive\game\bin\win64\cs2.exe
   ```
3. API: **Microsoft DirectX 10/11/12**.
4. Effect packages: only **Standard effects** (it brings `DisplayDepth.fx`, used to check depth). Skip presets.
5. Add-ons: none needed.
6. Finish. A `dxgi.dll` should now sit next to `cs2.exe`.

## 2A. Prebuilt FrameWarp (fastest)

1. Download `FrameWarp-2.5.0.zip` from https://github.com/xPoiler/Reshade-Asynchronous-Reprojection/releases and extract it, for example to `C:\WarpStrike\FrameWarp-2.5.0`.
2. Clone WarpStrike:
   ```powershell
   git clone --recursive https://github.com/Gui1Kk/WarpStrike C:\WarpStrike\repo
   cd C:\WarpStrike\repo
   ```
3. With CS2 closed:
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\install-cs2.ps1 -FrameWarpDir "C:\WarpStrike\FrameWarp-2.5.0"
   ```
   The script shows the risk notice and asks you to type `YES`. Then it finds CS2 through Steam, checks that ReShade is the right build, warns if `-insecure -dev` is missing and runs FrameWarp's own installer. It also copies `warpstrike_test.cfg` into `game\csgo\cfg`.

## 2B. Build from this repository

Needs Git, CMake 3.24+ and Visual Studio 2022 with **Desktop development with C++**.

```powershell
git clone --recursive https://github.com/Gui1Kk/WarpStrike C:\WarpStrike\repo
cd C:\WarpStrike\repo
powershell -ExecutionPolicy Bypass -File scripts\build.ps1
powershell -ExecutionPolicy Bypass -File scripts\install-cs2.ps1
```

`build.ps1` fetches the NVIDIA DLSS SDK once (FrameWarp's build needs its headers even though CS2 has no DLSS), applies the patches in `patches\` and builds.

## 3. First start

1. Start CS2 from Steam (with `-insecure -dev -windowed -noborder`). ReShade's banner should appear at the top.
2. Close CS2 once, then paste `profiles\cs2\FrameWarp.ini` into the `[FrameWarp]` section of `ReShade.ini` in `game\bin\win64`. That turns on the FPS counter and the logs. (FrameWarp resets to its defaults the first time each version starts, so the profile goes in after that.)
3. Follow the [test plan](TESTING.md).

## Pause between test sessions

If you'll test again soon, you can park the files outside the game folder:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\toggle-reshade.ps1 -Off
powershell -ExecutionPolicy Bypass -File scripts\toggle-reshade.ps1 -Status
```

`-On` puts them back. This is **not** uninstalling: don't play on the account in this state.

## Uninstall after testing

Do this when you finish testing, and always before using the account to play.

1. With CS2 closed:
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\uninstall-all.ps1
   ```
   The script runs FrameWarp's uninstaller, lists what it will delete (FrameWarp, ReShade's `dxgi.dll`, `ReShade.ini`, `ReShade.log`, `reshade-shaders`, `warpstrike_test.cfg` and the `warpstrike_disabled` folder) and deletes only after you type `YES`. It touches no other game file.
2. In Steam, remove `-insecure -dev` from the launch options (CS2 > Properties > General).
3. In Steam, verify the game files (CS2 > Properties > Installed Files > Verify integrity of game files).

Even after this, the account's safety is not guaranteed. See the [risk notice](../DISCLAIMER.md).
