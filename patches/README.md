# Patches

Changes WarpStrike makes to FrameWarp for CS2. They apply to the commit pinned in `upstream/FrameWarp` (2.5.0, `15f6e56`), in the order of `series`.

| Patch | What it does | Status |
|---|---|---|
| `0001-CS2-no-per-frame-or-per-draw-work-while-XPAR-is-off.patch` | While the XPAR checkbox is off: no back buffer or HUD copies at the present, no per-draw HUD tracking (no lock, no lookup), no HUD learning, no per-command-list bookkeeping. Also removes a heap allocation per render pass. See [docs/PERFORMANCE.md](../docs/PERFORMANCE.md). | Applies to `15f6e56`; syntax-checked with Clang; not yet built with MSVC or run |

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
