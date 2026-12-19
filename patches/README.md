# Patches

Changes WarpStrike makes to FrameWarp for CS2. They apply to the commit pinned in `upstream/FrameWarp` (2.5.0, `15f6e56`), in the order of `series`.

There are none yet. The baseline test runs stock FrameWarp; patches come only for problems that test shows.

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
