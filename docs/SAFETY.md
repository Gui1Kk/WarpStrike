# Safety / Segurança

**PT-BR abaixo.**

## English

WarpStrike injects code into CS2's rendering path. Valve's anti-cheat (VAC) treats that kind of change as suspicious, whatever the intent. In October 2023 Valve banned CS2 players who used AMD's Anti-Lag+, a driver feature that hooked the game's DLLs; the bans were later reversed, but they show the risk.

Rules for every test:

1. **Always launch with `-insecure`.** It disables VAC for that session, so you cannot join VAC-secured servers. `-dev` can go with it, but it doesn't replace `-insecure`.
2. **Use a test account.** Not your main account, and not one with inventory or Premier/FACEIT history you care about.
3. **Play only offline:** a local server (`map de_dust2` from the console) with bots, or Practice mode. No matchmaking, no community servers, no FACEIT, no Premier.
4. **Switch ReShade off before normal play.** `scripts\toggle-reshade.ps1 -Off` moves ReShade's `dxgi.dll` and the FrameWarp files out of `game\bin\win64` into a backup folder (`ReShade.ini` stays, so your settings are kept; without `dxgi.dll` nothing loads it). Then remove `-insecure` from the launch options. `-On` puts them back.
5. **Verify after each switch.** `scripts\toggle-reshade.ps1 -Status` shows whether anything is left in the game folder.
6. **Never commit or ship NVIDIA runtime DLLs** (`nvngx_*.dll`). They are not redistributable.

Steam can re-download or verify game files; that does not remove `dxgi.dll` (it is not a game file), so the toggle script is the reliable way.

Nothing in this repository bypasses, disables or hides from any anti-cheat, and it never will. Pull requests that try are rejected.

## Português (Brasil)

O WarpStrike injeta código no caminho de renderização do CS2. O anticheat da Valve (VAC) trata esse tipo de mudança como suspeito, seja qual for a intenção. Em outubro de 2023 a Valve baniu jogadores de CS2 que usaram o Anti-Lag+ da AMD, um recurso do driver que mexia nas DLLs do jogo. Os banimentos foram revertidos depois, mas mostram o risco.

Regras para todo teste:

1. **Sempre abra com `-insecure`.** Ele desliga o VAC naquela sessão, e você não consegue entrar em servidores com VAC. O `-dev` pode ir junto, mas não substitui o `-insecure`.
2. **Use a conta de teste.** Não a principal, nem uma com inventário ou histórico de Premier/FACEIT que você queira manter.
3. **Jogue só offline:** servidor local (`map de_dust2` no console) com bots, ou o modo Prática. Nada de partida ranqueada, servidor de comunidade, FACEIT ou Premier.
4. **Desligue o ReShade antes de jogar normalmente.** `scripts\toggle-reshade.ps1 -Off` move o `dxgi.dll` do ReShade e os arquivos do FrameWarp de `game\bin\win64` para uma pasta de backup (o `ReShade.ini` fica, para guardar suas configurações; sem o `dxgi.dll` nada o carrega). Depois tire o `-insecure` das opções de inicialização. `-On` devolve tudo.
5. **Confira depois de cada troca.** `scripts\toggle-reshade.ps1 -Status` mostra se sobrou algo na pasta do jogo.
6. **Nunca suba nem distribua DLLs da NVIDIA** (`nvngx_*.dll`). Elas não podem ser redistribuídas.

Verificar a integridade dos arquivos na Steam não remove o `dxgi.dll` (ele não é arquivo do jogo). Por isso o script de troca é o jeito confiável.

Nada neste repositório burla, desliga ou se esconde de anticheat, e nunca vai fazer isso. Pull requests que tentarem serão recusados.
