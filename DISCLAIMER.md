# Disclaimer

[Português (Brasil)](docs/pt-BR/DISCLAIMER.md) (translation)

**Read this before you install anything. By installing or running WarpStrike you confirm that you have read this notice and accept the risks below. You have been warned.**

WarpStrike loads ReShade and a third-party add-on into Counter-Strike 2's rendering. Valve's anti-cheat (VAC) can treat that as a cheat, whatever the intent. In October 2023 Valve banned CS2 players for AMD Anti-Lag+, a driver feature that hooked the game; those bans were later reversed, but the next ones might not be.

1. **Required launch options: `-insecure -dev`.** Start CS2 with WarpStrike installed only when the launch options contain both. `-insecure` turns VAC off for that session and keeps you out of VAC-secured servers. `-dev` turns on developer mode. Every WarpStrike test uses the two together.
   ```
   -insecure -dev
   ```
2. **Use a disposable test account.** A Steam account made for testing, with nothing of value on it: no skins or inventory, no Prime, no Premier or FACEIT history, no friends list you'd miss. Assume you can lose it.
3. **Offline only.** A local server with bots or Practice mode. Never matchmaking, Premier, community servers or FACEIT.
4. **Uninstall after testing.** When you finish a test session, uninstall WarpStrike completely and take `-insecure -dev` out of the launch options. Do this before you use that account for anything else, and before you ever play on it normally:
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\uninstall-all.ps1
   ```
   Then verify the game files in Steam (CS2 > Properties > Installed Files > Verify integrity of game files).
5. **No guarantee afterwards.** Even after a full uninstall, we do not guarantee that the account stays safe. VAC bans can arrive days after the detection, and Valve can change its rules at any time.
6. **No liability.** WarpStrike is provided "as is", without warranty of any kind (sections 15 and 16 of the [GPL-3.0](LICENSE)). The authors and contributors are not responsible for any loss or damage from using it, including bans, lost accounts, lost items or inventory, lost data, or problems with your game, PC or Steam account.

WarpStrike does not bypass, disable or hide from any anti-cheat, and never will. It is not a cheat and is not meant for competitive play. It is an independent project, not affiliated with or endorsed by Valve, NVIDIA, the ReShade project or xPoiler.
