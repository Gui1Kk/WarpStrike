# Instalação (CS2, offline, `-insecure -dev`)

[English](../INSTALL.md) | Português (Brasil) (tradução)

> [!CAUTION]
> **Leia o [aviso de risco](DISCLAIMER.md) antes de começar.** Em resumo:
> - Abra o CS2 com o WarpStrike instalado **só** com as opções de inicialização `-insecure -dev`.
> - Use uma **conta de teste descartável, sem nada de valor**, e só servidor local com bots.
> - **Desinstale depois dos testes** (seção [Desinstalar](#desinstalar-depois-dos-testes)) e tire o `-insecure -dev` antes de usar a conta para jogar.
> - Mesmo assim, **não garantimos a segurança posterior da conta**. Não nos responsabilizamos por nenhuma perda. O aviso está dado.

> [!WARNING]
> **O ReShade tem um custo próprio.** O ReShade intercepta toda chamada de DirectX 11 que o CS2 faz, então só tê-lo instalado já pode custar um pouco de desempenho e latência, mesmo com o WarpStrike desligado. Em todo teste desta versão baseada no ReShade (tudo antes do trabalho planejado com o Reflex 2), compare **WarpStrike ligado contra WarpStrike desligado, com o ReShade instalado nos dois casos**. Uma comparação com o jogo limpo mede o ReShade, não o WarpStrike, e só vale como referência. Veja o [plano de desempenho](../PERFORMANCE.md) (em inglês).

Tudo aqui é para a conta de teste, em servidor local com bots. As regras práticas estão no [SAFETY.md](SAFETY.md).

São dois caminhos. O **A** é o mais rápido para o primeiro teste, porque usa o FrameWarp já compilado e, por enquanto, o WarpStrike ainda não tem patches. O **B** compila pelo repositório e passa a ser o caminho quando entrarem os patches do CS2.

## 0. Preparar o Windows e o CS2

1. **Agendamento de GPU acelerado por hardware:** Configurações > Sistema > Tela > Gráficos > Alterar configurações padrão de gráficos > ligado. Reinicie o PC se mudou.
2. **Limitador de FPS global desligado:** no Painel de Controle da NVIDIA, em Gerenciar configurações 3D, deixe *Taxa máxima de quadros* e *Taxa máxima de quadros em segundo plano* desligadas. O FrameWarp não funciona com elas ligadas.
3. **Visual C++ 2015–2022 x64:** se ainda não tiver, instale pelo site da Microsoft (`vc_redist.x64.exe`).
4. **Opções de inicialização do CS2** (Steam > CS2 > Propriedades > Geral), na conta de teste:
   ```
   -insecure -dev -windowed -noborder
   ```
   O `-insecure -dev` são as opções de segurança do aviso de risco. O `-windowed -noborder` faz o CS2 abrir numa janela sem bordas, que é o que a tela cheia em janela é; a Valve lista os dois para o Source 2, com o `-noborder` ainda marcado como "a confirmar" no CS2 ([Command line options (Source 2)](https://developer.valvesoftware.com/wiki/Command_line_options_(Source_2))). Se a janela não cobrir a tela toda, acrescente a resolução do monitor, por exemplo `-w 2560 -h 1440`. Sem `-vulkan`: o alvo é o DirectX 11.
5. **No jogo** (Vídeo): confira se o modo de exibição está em **Tela cheia em janela**; se não estiver, ajuste lá. Para o primeiro teste, deixe **NVIDIA Reflex desligado** e **MSAA desligado** (ou CMAA2). Isso tira duas variáveis da frente; depois testamos com eles ligados.

## 1. Instalar o ReShade

1. Baixe em https://reshade.me a versão **with full add-on support** (a de baixo na página). A versão comum não carrega add-ons.
2. Abra o instalador e escolha o `cs2.exe` em:
   ```
   ...\steamapps\common\Counter-Strike Global Offensive\game\bin\win64\cs2.exe
   ```
3. API: **Microsoft DirectX 10/11/12**.
4. Pacotes de efeitos: marque só **Standard effects** (traz o `DisplayDepth.fx`, que usamos para checar a profundidade). Pule presets.
5. Add-ons: não precisa marcar nenhum.
6. Conclua. Deve aparecer um `dxgi.dll` ao lado do `cs2.exe`.

## 2A. FrameWarp pronto (mais rápido)

1. Baixe o `FrameWarp-2.5.0.zip` em https://github.com/xPoiler/Reshade-Asynchronous-Reprojection/releases e extraia numa pasta, por exemplo `C:\WarpStrike\FrameWarp-2.5.0`.
2. Clone o WarpStrike (o repositório é privado, então use a sua conta do GitHub no Git):
   ```powershell
   git clone --recursive https://github.com/Gui1Kk/WarpStrike C:\WarpStrike\repo
   cd C:\WarpStrike\repo
   ```
3. Com o CS2 fechado:
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\install-cs2.ps1 -FrameWarpDir "C:\WarpStrike\FrameWarp-2.5.0"
   ```
   O script mostra o aviso de risco e pede que você digite `YES` para continuar. Depois acha o CS2 pela Steam, confere se o ReShade é o certo, avisa se faltar `-insecure -dev` e chama o instalador do próprio FrameWarp. Também copia o `warpstrike_test.cfg` para `game\csgo\cfg`.

## 2B. Compilar pelo repositório

Precisa de Git, CMake 3.24+ e Visual Studio 2022 com **Desenvolvimento para desktop com C++**.

```powershell
git clone --recursive https://github.com/Gui1Kk/WarpStrike C:\WarpStrike\repo
cd C:\WarpStrike\repo
powershell -ExecutionPolicy Bypass -File scripts\build.ps1
powershell -ExecutionPolicy Bypass -File scripts\install-cs2.ps1
```

O `build.ps1` baixa o SDK do DLSS da NVIDIA uma vez (o build do FrameWarp exige os headers dele, mesmo sem DLSS no CS2), aplica os patches de `patches\` e compila.

## 3. Primeira abertura

1. Abra o CS2 pela Steam (com `-insecure -dev -windowed -noborder`). No canto deve aparecer a faixa do ReShade.
2. Feche o CS2 uma vez e cole o conteúdo de `profiles\cs2\FrameWarp.ini` na seção `[FrameWarp]` do `ReShade.ini` em `game\bin\win64`. Isso liga o contador de FPS e os logs. (O FrameWarp volta aos padrões na primeira abertura de cada versão, por isso o perfil entra depois.)
3. Siga o [plano de testes](TESTING.md).

## Pausa entre sessões de teste

Se for testar de novo em seguida, dá para só estacionar os arquivos fora da pasta do jogo:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\toggle-reshade.ps1 -Off
powershell -ExecutionPolicy Bypass -File scripts\toggle-reshade.ps1 -Status
```

`-On` devolve tudo. Isso **não** é desinstalar: não jogue com a conta nesse estado.

## Desinstalar depois dos testes

Faça isto ao terminar os testes, e sempre antes de usar a conta para jogar.

1. Com o CS2 fechado:
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\uninstall-all.ps1
   ```
   O script roda o desinstalador do FrameWarp, lista o que vai apagar (FrameWarp, `dxgi.dll` do ReShade, `ReShade.ini`, `ReShade.log`, `reshade-shaders`, o `warpstrike_test.cfg` e a pasta `warpstrike_disabled`) e só apaga depois que você digitar `YES`. Ele não mexe em nenhum outro arquivo do jogo.
2. Na Steam, tire o `-insecure -dev` das opções de inicialização (CS2 > Propriedades > Geral).
3. Na Steam, verifique os arquivos do jogo (CS2 > Propriedades > Arquivos instalados > Verificar integridade dos arquivos do jogo).

Mesmo depois disso, a segurança da conta não é garantida. Veja o [aviso de risco](DISCLAIMER.md).
