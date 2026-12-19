# Instalação (CS2, offline, `-insecure`)

Leia antes o [SAFETY.md](SAFETY.md). Tudo aqui é para a conta de teste, em servidor local com bots.

São dois caminhos. O **A** é o mais rápido para o primeiro teste, porque usa o FrameWarp já compilado e, por enquanto, o WarpStrike ainda não tem patches. O **B** compila pelo repositório e passa a ser o caminho quando entrarem os patches do CS2.

## 0. Preparar o Windows e o CS2

1. **Agendamento de GPU acelerado por hardware:** Configurações > Sistema > Tela > Gráficos > Alterar configurações padrão de gráficos > ligado. Reinicie o PC se mudou.
2. **Limitador de FPS global desligado:** no Painel de Controle da NVIDIA, em Gerenciar configurações 3D, deixe *Taxa máxima de quadros* e *Taxa máxima de quadros em segundo plano* desligadas. O FrameWarp não funciona com elas ligadas.
3. **Visual C++ 2015–2022 x64:** se ainda não tiver, instale pelo site da Microsoft (`vc_redist.x64.exe`).
4. **Opções de inicialização do CS2** (Steam > CS2 > Propriedades > Geral), na conta de teste:
   ```
   -insecure -dev
   ```
   Sem `-vulkan`: o alvo é o DirectX 11.
5. **No jogo** (Vídeo): modo de exibição **Tela cheia em janela**. Para o primeiro teste, deixe **NVIDIA Reflex desligado** e **MSAA desligado** (ou CMAA2). Isso tira duas variáveis da frente; depois testamos com eles ligados.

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
   O script acha o CS2 pela Steam, confere se o ReShade é o certo, avisa se faltar `-insecure` e chama o instalador do próprio FrameWarp. Também copia o `warpstrike_test.cfg` para `game\csgo\cfg`.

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

1. Abra o CS2 pela Steam (com `-insecure`). No canto deve aparecer a faixa do ReShade.
2. Feche o CS2 uma vez e cole o conteúdo de `profiles\cs2\FrameWarp.ini` na seção `[FrameWarp]` do `ReShade.ini` em `game\bin\win64`. Isso liga o contador de FPS e os logs. (O FrameWarp volta aos padrões na primeira abertura de cada versão, por isso o perfil entra depois.)
3. Siga o [TESTING.pt-BR.md](TESTING.pt-BR.md).

## Desligar antes de jogar normalmente

```powershell
powershell -ExecutionPolicy Bypass -File scripts\toggle-reshade.ps1 -Off
powershell -ExecutionPolicy Bypass -File scripts\toggle-reshade.ps1 -Status
```

Depois tire o `-insecure` das opções de inicialização. Para voltar a testar: `-On` e `-insecure` de novo.

## Desinstalar o FrameWarp

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install-cs2.ps1 -Uninstall
```

O ReShade sai pelo próprio instalador dele.
