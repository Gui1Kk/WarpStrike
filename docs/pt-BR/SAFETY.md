# Segurança

> Tradução para o português do [SAFETY.md](../SAFETY.md). A versão curta, com o aviso de responsabilidade, está no [aviso de risco](DISCLAIMER.md). Esta página é a lista prática.

O WarpStrike injeta código no caminho de renderização do CS2. O anticheat da Valve (VAC) trata esse tipo de mudança como suspeito, seja qual for a intenção. Em outubro de 2023 a Valve baniu jogadores de CS2 que usaram o Anti-Lag+ da AMD, um recurso do driver que mexia nas DLLs do jogo. Os banimentos foram revertidos depois, mas mostram o risco.

Regras para todo teste:

1. **Sempre abra com `-insecure -dev`.** O `-insecure` desliga o VAC naquela sessão, e você não consegue entrar em servidores com VAC; é ele que importa para a segurança. O `-dev` liga o modo de desenvolvedor. Os dois vão em todo teste.
2. **Use uma conta de teste descartável.** Não a principal, e sem nada de valor: sem inventário, sem Prime, sem histórico de Premier ou FACEIT. Conte com a possibilidade de perdê-la.
3. **Jogue só offline:** servidor local (`map de_dust2` no console) com bots, ou o modo Prática. Nada de partida ranqueada, servidor de comunidade, FACEIT ou Premier.
4. **Desinstale quando terminar os testes.** O `scripts\uninstall-all.ps1` apaga do CS2 o FrameWarp, os arquivos do ReShade e o config de teste do WarpStrike, depois de listar tudo e perguntar. Depois tire o `-insecure -dev` das opções de inicialização e verifique os arquivos do jogo na Steam. Faça isso antes de usar a conta para qualquer outra coisa. Mesmo assim, a segurança da conta não é garantida.
5. **Pausas entre sessões de teste.** O `scripts\toggle-reshade.ps1 -Off` estaciona o `dxgi.dll` do ReShade e os arquivos do FrameWarp numa pasta fora de `game\bin\win64`, e o `-On` devolve. O `-Status` mostra o que está ativo. Estacionar não é desinstalar: use o `uninstall-all.ps1` antes de jogar com a conta.
6. **Nunca suba nem distribua DLLs da NVIDIA** (`nvngx_*.dll`). Elas não podem ser redistribuídas.

Verificar a integridade dos arquivos na Steam não remove o `dxgi.dll` (ele não é arquivo do jogo). Por isso rode o `uninstall-all.ps1` primeiro e verifique depois.

Nada neste repositório burla, desliga ou se esconde de anticheat, e nunca vai fazer isso. Pull requests que tentarem serão recusados.
