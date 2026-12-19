# Safety

[Português (Brasil)](pt-BR/SAFETY.md) (translation). The short version, with the liability notice, is in [DISCLAIMER.md](../DISCLAIMER.md). This page is the practical checklist.

WarpStrike injects code into CS2's rendering path. Valve's anti-cheat (VAC) treats that kind of change as suspicious, whatever the intent. In October 2023 Valve banned CS2 players who used AMD's Anti-Lag+, a driver feature that hooked the game's DLLs; the bans were later reversed, but they show the risk.

Rules for every test:

1. **Always launch with `-insecure -dev`.** `-insecure` disables VAC for that session, so you cannot join VAC-secured servers; that is the part that matters for safety. `-dev` turns on developer mode. Both go in every test.
2. **Use a disposable test account.** Not your main account, and nothing of value on it: no inventory, no Prime, no Premier or FACEIT history. Assume you can lose it.
3. **Play only offline:** a local server (`map de_dust2` from the console) with bots, or Practice mode. No matchmaking, no community servers, no FACEIT, no Premier.
4. **Uninstall when the tests are over.** `scripts\uninstall-all.ps1` deletes FrameWarp, ReShade's files and WarpStrike's test config from CS2, after listing them and asking. Then remove `-insecure -dev` from the launch options and verify the game files in Steam. Do this before the account is used for anything else. Even then, the account's safety is not guaranteed.
5. **Pauses between test sessions.** `scripts\toggle-reshade.ps1 -Off` parks ReShade's `dxgi.dll` and the FrameWarp files in a folder outside `game\bin\win64`, and `-On` puts them back. `-Status` shows what is active. Parking is not uninstalling: use `uninstall-all.ps1` before playing on the account.
6. **Never commit or ship NVIDIA runtime DLLs** (`nvngx_*.dll`). They are not redistributable.

Verifying the game files in Steam does not remove `dxgi.dll` (it is not a game file), so run `uninstall-all.ps1` first and verify afterwards.

Nothing in this repository bypasses, disables or hides from any anti-cheat, and it never will. Pull requests that try are rejected.
