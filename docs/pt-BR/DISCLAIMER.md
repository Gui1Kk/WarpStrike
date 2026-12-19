# Aviso de risco

> Tradução para o português do [DISCLAIMER.md](../../DISCLAIMER.md). Se houver diferença, vale a versão em inglês.

**Leia antes de instalar qualquer coisa. Ao instalar ou usar o WarpStrike, você confirma que leu este aviso e aceita os riscos abaixo. O aviso está dado.**

O WarpStrike carrega o ReShade e um add-on de terceiros na renderização do Counter-Strike 2. O anticheat da Valve (VAC) pode tratar isso como trapaça, seja qual for a intenção. Em outubro de 2023 a Valve baniu jogadores de CS2 pelo Anti-Lag+ da AMD, um recurso do driver que mexia no jogo. Esses banimentos foram revertidos depois, mas os próximos podem não ser.

1. **Opções de inicialização obrigatórias: `-insecure -dev`.** Só abra o CS2 com o WarpStrike instalado quando as opções de inicialização tiverem as duas. O `-insecure` desliga o VAC naquela sessão e impede a entrada em servidores protegidos pelo VAC. O `-dev` liga o modo de desenvolvedor. Todo teste do WarpStrike usa as duas juntas.
   ```
   -insecure -dev
   ```
2. **Use uma conta de teste descartável.** Uma conta Steam feita para testes, sem nada de valor: sem skins nem inventário, sem Prime, sem histórico de Premier ou FACEIT, sem lista de amigos que faça falta. Conte com a possibilidade de perdê-la.
3. **Só offline.** Servidor local com bots ou o modo Prática. Nunca partida ranqueada, Premier, servidor de comunidade ou FACEIT.
4. **Desinstale depois dos testes.** Ao terminar uma sessão de testes, desinstale o WarpStrike por completo e tire o `-insecure -dev` das opções de inicialização. Faça isso antes de usar essa conta para qualquer outra coisa e antes de jogar normalmente com ela:
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\uninstall-all.ps1
   ```
   Depois verifique os arquivos do jogo na Steam (CS2 > Propriedades > Arquivos instalados > Verificar integridade dos arquivos do jogo).
5. **Sem garantia depois.** Mesmo depois da desinstalação completa, não garantimos que a conta continue segura. Banimentos do VAC podem chegar dias depois da detecção, e a Valve pode mudar as regras a qualquer momento.
6. **Sem responsabilidade.** O WarpStrike é fornecido "como está", sem garantia de nenhum tipo (seções 15 e 16 da [GPL-3.0](../../LICENSE)). Os autores e colaboradores não se responsabilizam por nenhuma perda ou dano causado pelo uso, incluindo banimentos, contas perdidas, itens ou inventário perdidos, dados perdidos ou problemas no jogo, no PC ou na conta Steam.

O WarpStrike não burla, não desliga e não se esconde de nenhum anticheat, e nunca vai fazer isso. Não é trapaça e não foi feito para jogo competitivo. É um projeto independente, sem vínculo nem aval da Valve, da NVIDIA, do projeto ReShade ou do xPoiler.
