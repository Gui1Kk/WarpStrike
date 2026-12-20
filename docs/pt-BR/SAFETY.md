# Segurança

> Tradução para o português do [SAFETY.md](../SAFETY.md). A versão curta, com o aviso de responsabilidade, está no [aviso de risco](DISCLAIMER.md). Esta página é a lista prática.

O WarpStrike injeta código no caminho de renderização do CS2. O anticheat da Valve (VAC) trata esse tipo de mudança como suspeito, seja qual for a intenção. Em outubro de 2023 a Valve baniu jogadores de CS2 que usaram o Anti-Lag+ da AMD, um recurso do driver que mexia nas DLLs do jogo. Os banimentos foram revertidos depois, mas mostram o risco.

Regras para todo teste:

1. O protocolo offline exige `-insecure -dev`. Essas opções não garantem a segurança da conta.
2. **Use uma conta de teste descartável.** Não a principal, e sem nada de valor: sem inventário, sem Prime, sem histórico de Premier ou FACEIT. Conte com a possibilidade de perdê-la.
3. **As outras contas Steam do mesmo PC também ficam expostas.** O ReShade e o FrameWarp ficam na pasta do jogo do CS2, então carregam para qualquer conta que abrir o CS2 ali, sejam quais forem as opções de inicialização dela. Antes de outra conta abrir o CS2, rode `scripts\toggle-reshade.ps1 -Off` (tira tudo de lá) ou `scripts\uninstall-all.ps1 -Purge`.
4. **Jogue só offline:** servidor local (`map de_dust2` no console) com bots, ou o modo Prática. Nada de partida ranqueada, servidor de comunidade, FACEIT ou Premier.
5. Siga o [procedimento de remoção](INSTALL.md#desinstalar-depois-dos-testes) antes de mudar as opções de inicialização.
6. O modo de pausa guarda a instalação em local-state no WarpStrike. A restauração exige esse mesmo checkout.
7. **Nunca suba nem distribua DLLs da NVIDIA** (`nvngx_*.dll`). Elas não podem ser redistribuídas.

Verificar a integridade por si só não remove arquivos de terceiros.

Nada neste repositório burla, desliga ou se esconde de anticheat, e nunca vai fazer isso. Pull requests que tentarem serão recusados.
