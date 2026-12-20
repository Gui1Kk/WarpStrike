# Safety

[Português (Brasil)](pt-BR/SAFETY.md) (translation). The short version, with the liability notice, is in [DISCLAIMER.md](../DISCLAIMER.md). This page is the practical checklist.

WarpStrike injects code into CS2's rendering path. Valve's anti-cheat (VAC) treats that kind of change as suspicious, whatever the intent. In October 2023 Valve banned CS2 players who used AMD's Anti-Lag+, a driver feature that hooked the game's DLLs; the bans were later reversed, but they show the risk.

Rules for every test:

1. Both `-insecure -dev` are required by the offline protocol. They do not guarantee account safety.
2. **Use a disposable test account.** Not your main account, and nothing of value on it: no inventory, no Prime, no Premier or FACEIT history. Assume you can lose it.
3. **Play only offline:** a local server (`map de_dust2` from the console) with bots, or Practice mode. No matchmaking, no community servers, no FACEIT, no Premier.
4. Follow the [removal steps](INSTALL.md#uninstall-after-testing) before changing launch options.
5. Parking stores the installation in local-state inside WarpStrike. Restore it from that same checkout.
6. **Never commit or ship NVIDIA runtime DLLs** (`nvngx_*.dll`). They are not redistributable.

File verification alone does not remove third-party files.

Nothing in this repository bypasses, disables or hides from any anti-cheat, and it never will. Pull requests that try are rejected.
