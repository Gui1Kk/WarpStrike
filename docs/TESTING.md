# Test plan

[Português (Brasil)](pt-BR/TESTING.md) (translation)

> [!CAUTION]
> Only on the disposable test account, with `-insecure -dev`, on a local server. When you finish, uninstall WarpStrike and remove ReShade separately (`scripts\uninstall-all.ps1`). Read the [risk notice](../DISCLAIMER.md).

> [!WARNING]
> **ReShade has a cost of its own.** ReShade intercepts every DirectX 11 call CS2 makes, so just having it installed can cost a little performance and latency, even with WarpStrike switched off. For every test of this ReShade-based version (everything before the planned Reflex 2 work), compare **WarpStrike on against WarpStrike off, with ReShade installed in both**. Only ReShade alone versus a clean baseline isolates its overhead. See [docs/PERFORMANCE.md](PERFORMANCE.md).

Goal of the first round: find out how far stock FrameWarp already works in CS2 and what needs a patch. Each step depends on the one before it; stop at the first one that fails and write down what you saw.

**Always:** test account, `-insecure -dev -windowed -noborder`, local server. For the server: console > `map de_dust2`, then `exec warpstrike_test` (bots stand still, infinite ammo, `fps_max 64`, the lowest CS2 accepts).

## Steps

### 1. ReShade loads
- **Do:** start CS2. Check in Settings > Video that the display mode reads **Fullscreen Windowed** (the `-windowed -noborder` launch options should set it). Press **Home**.
- **Passes if:** the ReShade menu opens and the **Add-ons** tab lists **XPAR** (FrameWarp).
- **If it fails:** check that ReShade is the build *with full add-on support* and that `dxgi.dll` sits next to `cs2.exe`.

### 2. Depth shows up
- **Do:** in ReShade's **Home** tab (**Início** in Portuguese), type `DisplayDepth` in the search box above the effect list and tick **DisplayDepth**. If it isn't listed, Standard effects wasn't installed: run the ReShade installer again, pick `cs2.exe`, choose *Update ReShade and effects* and tick Standard effects.
- **Passes if:** half the screen shows the map in greyscale, near dark and far light (or the other way round), with walls and bots recognisable.
- **If it fails** (all black, all white or frozen): in **Add-ons > Generic Depth** (**Complementos** in Portuguese), look at the buffer list and try another; turn on *Copy depth buffer before clear operations*. Take a screenshot of the list.
- Turn DisplayDepth off afterwards.

### 3. Panel and presenter
- **Do:** **Home > Add-ons > XPAR**.
- **Passes if:** the presenter starts on its own and the counter shows **GAME** near 64 and **OUT** near your monitor's refresh rate.
- **Write down:** what the panel says about the depth source and its size (`Depth from ReShade (WxH)`), the motion vectors, the camera source and the HUD.

### 4. The warp shows (A/B)
- **Do:** with `fps_max 64`, turn slowly, then fast. Switch **Show original (A/B)** on and off.
- **Passes if:** with the warp, turning looks as smooth as the monitor's refresh rate; with the original, it looks like 64 fps.
- **Write down:** judder, the image jumping, the scene bending.

### 5. The HUD stays still
- **Do:** turn while watching the crosshair, radar, health and ammo.
- **Passes if:** no part of the HUD shakes, doubles or leaves a trail.
- **If it fails:** try the options under **Take the HUD from** and note which comes closest. This is the step most likely to need a patch, because FrameWarp doesn't yet cover DX11 games that draw the HUD straight onto the back buffer.
- **For the patch:** tick *Record detailed diagnostics*, turn, and press **Ctrl+Shift+D**. Keep the files it writes.

### 6. The weapon stays still
- **Do:** turn and watch the weapon and hands.
- **Passes if:** they stay fixed on screen, without smearing against the scene.
- **Compare:** `r_drawviewmodel 0` (if the current build still has it) to see the warp without the weapon.

### 7. Edges
- **Do:** fast 90° flicks to each side.
- **Passes if:** the screen edge shows at most a thin dotted or blurred strip that goes away quickly.
- **Write down:** which **Uncovered screen edges** option looked best.

### 8. Latency
- **On the counter:** turn on the latency readout under the counter and note the **XPAR** value. A negative value is what FrameWarp takes off the game's latency (good); blank means nothing was warped in the last second.
- **With a phone in slow motion** (240 fps if it has it): film the mouse and the screen together, make a sharp sideways movement and count the frames between the mouse starting to move and the screen starting to turn. Do it 5 times with the warp and 5 with the original.

## Second round matrix

Only after steps 1 to 4 pass.

| `fps_max` | Reflex | MSAA | Note |
|---|---|---|---|
| 64 | off | off | baseline |
| half the refresh rate | off | off | |
| equal to the refresh rate | off | off | does it still help? |
| half the refresh rate | on | off | blocked while ReShade is installed ([#34](https://github.com/Gui1Kk/WarpStrike/issues/34)); skip until fixed |
| half the refresh rate | off | 4x | is depth still right? |

## What to send back

- The step where you stopped and what you saw.
- `ReShade.log` (in `game\bin\win64`) and the `game\bin\win64\FrameWarp\logs` folder (if it doesn't exist, look in `%LOCALAPPDATA%\FrameWarp`).
- Screenshots of the XPAR panel and, if you can, a short clip.
- Or use the **Test report** issue template on GitHub.

When you finish: `scripts\uninstall-all.ps1`, uninstall ReShade separately, remove `-insecure -dev` from the launch options and verify the game files in Steam. See [Uninstall after testing](INSTALL.md#uninstall-after-testing).

Remove ReShade separately with its installer after testing. Redact private paths, account IDs and launch options before sharing logs. Show original is a visual comparison only. Disable XPAR for the off baseline.
