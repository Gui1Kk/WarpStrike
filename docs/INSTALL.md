# Install (CS2, offline, `-insecure -dev`)

English | [Português (Brasil)](pt-BR/INSTALL.md)

> [!CAUTION]
> **Read the [risk notice](../DISCLAIMER.md) before you start.** In short:
> - Start CS2 with WarpStrike installed **only** with the launch options `-insecure -dev`.
> - Use a **disposable test account with nothing of value**, on a local server with bots only.
> - **Uninstall after testing** (see [Uninstall](#uninstall-after-testing)) and remove `-insecure -dev` before you use the account to play.
> - Even then, **we do not guarantee the account's safety afterwards**. We are not responsible for any loss. You have been warned.

> [!WARNING]
> **ReShade has a cost of its own.** ReShade intercepts every DirectX 11 call CS2 makes, so just having it installed can cost a little performance and latency, even with WarpStrike switched off. For every test of this ReShade-based version (everything before the planned Reflex 2 work), compare **WarpStrike on against WarpStrike off, with ReShade installed in both**. Only ReShade alone versus a clean baseline isolates its overhead. See [docs/PERFORMANCE.md](PERFORMANCE.md).

Everything here is for the test account, on a local server with bots. The practical rules are in [SAFETY.md](SAFETY.md).

Path A uses the stock release. Path B applies repository patches. Check for existing files before installation.

## 0. Prepare Windows and CS2

1. **Hardware-accelerated GPU scheduling:** Settings > System > Display > Graphics > Change default graphics settings > On. Restart if you changed it.
2. **No global FPS cap:** in the NVIDIA Control Panel, Manage 3D settings, leave *Max Frame Rate* and *Background Max Frame Rate* off. FrameWarp does not work with them on.
3. **Visual C++ 2015–2022 x64:** install `vc_redist.x64.exe` from Microsoft if you don't have it.
4. **CS2 launch options** (Steam > CS2 > Properties > General), on the test account:
   ```
   -insecure -dev -windowed -noborder
   ```
   `-insecure -dev` are the safety options from the risk notice. `-windowed -noborder` make CS2 start as a window without borders, which is what Fullscreen Windowed is; Valve lists both for Source 2, with `-noborder` marked as still to be confirmed for CS2 ([Command line options (Source 2)](https://developer.valvesoftware.com/wiki/Command_line_options_(Source_2))). If the window doesn't cover the whole screen, add your monitor's resolution, for example `-w 2560 -h 1440`. No `-vulkan`: the target is DirectX 11.
5. **In game** (Video): check that display mode reads **Fullscreen Windowed**; if it doesn't, set it there. With ReShade installed, CS2 shows Reflex as unavailable anyway ([#34](https://github.com/Gui1Kk/WarpStrike/issues/34)). For the first test, turn **NVIDIA Reflex off** and **MSAA off** (or use CMAA2). That removes two variables; they get tested later.

## 1. Install ReShade

> [!IMPORTANT]
> **ReShade comes before any WarpStrike script.** `install-cs2.ps1` only adds FrameWarp next to an existing ReShade. If `dxgi.dll` or the `reshade-shaders\Shaders` folder is missing next to `cs2.exe`, the script stops and changes nothing. It then offers to download the official installer for you (below); say no and it lists these steps instead.

**Option 1: let the script fetch it.** Run the command from step 2A or 2B. When ReShade is missing, type `YES` at the second question. The script reads the current *full add-on support* link from https://reshade.me, downloads it over HTTPS into a new folder under `%TEMP%`, and refuses to run it unless its digital signature is intact and made with ReShade's own certificate. ReShade signs its installer with a self-signed certificate (`CN=ReShade`, thumbprint `589690208A5E52FB96980C4A6698F50ACD47C49F`), so Windows shows it as not trusted; the script checks that exact certificate instead. If ReShade ever changes it, the script stops and you install by hand. The installer then opens with `cs2.exe` and **DirectX 10/11/12** already chosen (so ReShade goes in as `dxgi.dll`). Allow it as administrator if Windows asks. On *Select effects to install*, click **Uncheck all** and tick only **Standard effects**: SweetFX and others can come ticked. Tick no add-ons, then click **Finish**. The script waits until the installer has closed, checks again and carries on. Nothing is installed silently, and no ReShade files are kept in this repository. Already downloaded it? Pass `-ReShadeSetup "C:\Downloads\ReShade_Setup_6.x.y_Addon.exe"`. Never want the offer? Pass `-NoReShadeDownload`.

**Option 2: by hand.**


1. Download the build **with full add-on support** from https://reshade.me (the lower button). The normal build does not load add-ons.
2. Run the installer and pick `cs2.exe` in:
   ```
   ...\steamapps\common\Counter-Strike Global Offensive\game\bin\win64\cs2.exe
   ```
3. API: **Microsoft DirectX 10/11/12**.
4. Effect packages: click **Uncheck all**, then tick only **Standard effects** (it brings `DisplayDepth.fx`, used to check depth). SweetFX and others can come ticked. Skip presets.
5. Add-ons: none needed.
6. Finish. A `dxgi.dll` and a `reshade-shaders\Shaders` folder should now sit next to `cs2.exe`. Only then go on to step 2A or 2B.

## 2A. Prebuilt FrameWarp (fastest)

1. Download `FrameWarp-2.5.0.zip` from https://github.com/xPoiler/Reshade-Asynchronous-Reprojection/releases and extract it, for example to `C:\WarpStrike\FrameWarp-2.5.0`. In PowerShell (the hash is the one this zip had on 2026-12-20; if it differs, stop and check the release page):
   ```powershell
   Invoke-WebRequest https://github.com/xPoiler/Reshade-Asynchronous-Reprojection/releases/download/v2.5.0/FrameWarp-2.5.0.zip -OutFile "$env:TEMP\FrameWarp-2.5.0.zip"
   (Get-FileHash "$env:TEMP\FrameWarp-2.5.0.zip").Hash   # F65FAB72E46B8438E191CC8DF040873D06663C0CDE32F96FFF4A774C88EF2056
   Expand-Archive "$env:TEMP\FrameWarp-2.5.0.zip" C:\WarpStrike -Force
   ```
2. Clone WarpStrike:
   ```powershell
   git clone --branch dev --recursive https://github.com/Gui1Kk/WarpStrike C:\WarpStrike\repo
   cd C:\WarpStrike\repo
   ```
3. With CS2 closed (and ReShade installed, or let the script offer it, see step 1):
   ```powershell
   powershell -NoProfile -ExecutionPolicy RemoteSigned -File scripts\install-cs2.ps1 -FrameWarpDir "C:\WarpStrike\FrameWarp-2.5.0"
   ```
   Type uppercase `YES` to confirm. The script checks DLL metadata and warns about missing options. Verify full add-on support separately. It copies the add-on, presenter, shader and optional CFG without replacing existing files.

## 2B. Build from this repository

Needs Git, CMake 3.24+ and Visual Studio 2022 with **Desktop development with C++**.

```powershell
git clone --branch dev --recursive https://github.com/Gui1Kk/WarpStrike C:\WarpStrike\repo
cd C:\WarpStrike\repo
powershell -NoProfile -ExecutionPolicy RemoteSigned -File scripts\build.ps1
powershell -NoProfile -ExecutionPolicy RemoteSigned -File scripts\install-cs2.ps1
```

`build.ps1` fetches the NVIDIA DLSS SDK once (FrameWarp's build needs its headers even though CS2 has no DLSS), applies the patches in `patches\` and builds.

## 3. First start

1. Start CS2 from Steam (with `-insecure -dev -windowed -noborder`). ReShade's banner should appear at the top.
2. Close CS2 once, then paste `profiles\cs2\FrameWarp.ini` into the `[FrameWarp]` section of `ReShade.ini` in `game\bin\win64`. That turns on the FPS counter and the logs. (FrameWarp resets to its defaults the first time each version starts, so the profile goes in after that.)
3. Follow the [test plan](TESTING.md).

## Pause between test sessions

Close CS2. From the WarpStrike checkout, choose the command for the operation you need.

~~~powershell
.\scripts\toggle-reshade.ps1 -Off
.\scripts\toggle-reshade.ps1 -Status
.\scripts\toggle-reshade.ps1 -On
~~~

`-Off` moves the registered installation to `local-state\<id>` in this checkout. This includes the receipt, installed CFG, loader, add-on, FrameWarp and reshade-shaders directories, default settings and presets, logs and recognized local caches. `-On` checks hashes and restores the original paths without a rebuild. It also supports the three files parked by the previous version. Keep local-state and use this same checkout while parked. Review any changed files or collisions before proceeding.

## Uninstall after testing

- **Standard removal.** Restore parked files with `-On` first. Run `.\scripts\uninstall-all.ps1` for verified WarpStrike copies only. Use `-KeepReShade` for S1. Remove ReShade separately using its installer when finished.
- **Entire installation.** Works active or parked. Review the list including personal presets, effects, captures and everything in the listed folders. Back up anything you want to keep elsewhere. Only the second command accepts the `PURGE` confirmation and deletes the items. You cannot restore them with `-On` afterwards.

~~~powershell
.\scripts\uninstall-all.ps1 -Purge -Preview
.\scripts\uninstall-all.ps1 -Purge
~~~

What each command does to the files next to `cs2.exe`:

| Command | ReShade (`dxgi.dll`, `ReShade*.ini`, `ReShade.log`, `reshade-shaders\`, caches) | WarpStrike (`FrameWarp.addon64`, `FrameWarp\`, `XPAR.addonfx`, test CFG, receipt) |
|---|---|---|
| `toggle-reshade.ps1 -Off` | Moved to `local-state\<id>` in the WarpStrike folder | Moved there too |
| `uninstall-all.ps1` | Left in place | Deleted (only the copies it installed) |
| `uninstall-all.ps1 -Purge` | Deleted | Deleted |

After removing, the script lists what is still next to `cs2.exe`, warns if `dxgi.dll` is still there (ReShade still loads), and points out ReShade screenshots, which it never deletes. `-Purge` also offers, with a second `PURGE`, to delete `%LOCALAPPDATA%\FrameWarp`, where FrameWarp keeps logs and shader caches when the game folder isn't writable. ReShade's shared cache under `%TEMP%\ReShade` is only reported, since other games may use it.

Shared OS and driver caches, custom external directories and project builds are outside this scope. Review unregistered installations manually. Inspect remaining files before removing launch options and verifying game files. No option guarantees account safety.
