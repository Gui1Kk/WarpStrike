# Plano de testes

> Tradução para o português do [TESTING.md](../TESTING.md).

> [!WARNING]
> **O ReShade tem um custo próprio.** O ReShade intercepta toda chamada de DirectX 11 que o CS2 faz, então só tê-lo instalado já pode custar um pouco de desempenho e latência, mesmo com o WarpStrike desligado. Em todo teste desta versão baseada no ReShade (tudo antes do trabalho planejado com o Reflex 2), compare **WarpStrike ligado contra WarpStrike desligado, com o ReShade instalado nos dois casos**. Para isolar o custo do ReShade, compare apenas o ReShade com o jogo limpo. Veja o [plano de desempenho](../PERFORMANCE.md) (em inglês).

Objetivo da primeira rodada: saber até onde o FrameWarp original já funciona no CS2 e o que precisa de patch. Cada passo depende do anterior; pare no primeiro que falhar e anote.

> [!CAUTION]
> Só na conta de teste descartável, com `-insecure -dev`, em servidor local. Ao terminar, desinstale o WarpStrike e remova o ReShade separadamente (`scripts\uninstall-all.ps1`). Leia o [aviso de risco](DISCLAIMER.md).

**Sempre:** conta de teste, `-insecure -dev -windowed -noborder`, servidor local. Para o servidor: console > `map de_dust2`, depois `exec warpstrike_test` (deixa os bots parados, munição infinita e `fps_max 64`, o mínimo que o CS2 aceita).

## Passo a passo

### 1. O ReShade carrega
- **Faça:** abra o CS2. Confira em Configurações > Vídeo se o modo de exibição está em **Tela cheia em janela** (o `-windowed -noborder` deve deixar assim). Aperte **Home**.
- **Passa se:** o menu do ReShade abre e a aba **Add-ons** lista o **XPAR** (FrameWarp).
- **Se falhar:** confira se o ReShade é a versão *with full add-on support* e se o `dxgi.dll` está ao lado do `cs2.exe`.

### 2. A profundidade aparece
- **Faça:** na aba **Início** do ReShade, digite `DisplayDepth` na caixa de busca acima da lista de efeitos e marque **DisplayDepth**. Se ele não aparecer, o Standard effects não foi instalado: rode o instalador do ReShade de novo, escolha o `cs2.exe`, depois *Update ReShade and effects*, e marque Standard effects.
- **Passa se:** a metade da tela mostra o mapa em tons de cinza, perto escuro e longe claro (ou o contrário), com as paredes e os bots reconhecíveis.
- **Se falhar** (tudo preto, branco ou parado): na aba **Complementos > Generic Depth**, veja a lista de buffers e teste outro; ligue *Copy depth buffer before clear operations*. Tire print da lista.
- Desligue o DisplayDepth depois.

### 3. O painel e o presenter
- **Faça:** **Home > Complementos > XPAR**.
- **Passa se:** o presenter inicia sozinho e o contador mostra **GAME** perto de 64 e **OUT** perto da taxa do seu monitor.
- **Anote:** o que o painel diz sobre a fonte de profundidade e o tamanho dela (`Depth from ReShade (LxA)`), os vetores de movimento, a câmera e o HUD.

### 4. O warp aparece (A/B)
- **Faça:** com `fps_max 64`, gire devagar e depois rápido. Ligue e desligue **Show original (A/B)**.
- **Passa se:** com o warp, o giro parece tão liso quanto a taxa do monitor; com o original, parece 64 fps.
- **Anote:** tremidas, imagem pulando, cenário entortando.

### 5. O HUD fica parado
- **Faça:** gire olhando a mira, o radar, a vida e a munição.
- **Passa se:** nada do HUD treme, duplica ou deixa rastro.
- **Se falhar:** teste as opções de **Take the HUD from** e anote qual chega mais perto. Esse é o ponto que mais deve precisar de patch, porque o FrameWarp ainda não cobre jogos DX11 que desenham o HUD direto no back buffer.
- **Para o patch:** marque *Record detailed diagnostics*, gire e aperte **Ctrl+Shift+D**. Guarde os arquivos gerados.

### 6. A arma fica parada
- **Faça:** gire e observe a arma e as mãos.
- **Passa se:** ficam firmes na tela, sem borrar contra o cenário.
- **Compare:** `r_drawviewmodel 0` (se o comando existir no build atual) para ver o warp sem a arma.

### 7. As bordas
- **Faça:** flicks rápidos de 90° para os lados.
- **Passa se:** a borda da tela mostra no máximo uma faixa fina pontilhada ou borrada que some logo.
- **Anote:** a opção de **Uncovered screen edges** que ficou melhor.

### 8. Latência
- **No contador:** ligue a latência sob o contador e anote o valor **XPAR**. Valor negativo é o que o FrameWarp tira da latência do jogo (bom); em branco quer dizer que nada foi reprojetado no último segundo.
- **Com o celular em câmera lenta** (240 fps, se tiver): filme o mouse e a tela juntos, dê um movimento seco para o lado e conte os quadros entre o mouse começar a andar e a tela começar a girar. Faça 5 vezes com o warp e 5 com o original.

## Matriz da segunda rodada

Só depois que os passos 1 a 4 passarem.

| `fps_max` | Reflex | MSAA | Anotar |
|---|---|---|---|
| 64 | off | off | linha de base |
| metade do monitor | off | off | |
| igual ao monitor | off | off | ainda ajuda? |
| metade do monitor | on | off | bloqueado enquanto o ReShade estiver instalado ([#34](https://github.com/Gui1Kk/WarpStrike/issues/34)); pule até corrigir |
| metade do monitor | off | 4x | a profundidade continua certa? |

## O que me mandar

- O passo em que parou e o que viu.
- `ReShade.log` (em `game\bin\win64`) e a pasta `game\bin\win64\FrameWarp\logs` (se ela não existir, procure em `%LOCALAPPDATA%\FrameWarp`).
- Prints do painel XPAR e, se der, um vídeo curto.
- Se preferir, use o modelo de issue **Test report** no GitHub.

Ao terminar: `scripts\uninstall-all.ps1`, remova o ReShade separadamente, tire o `-insecure -dev` das opções de inicialização e verifique os arquivos do jogo na Steam. Veja [Desinstalar depois dos testes](INSTALL.md#desinstalar-depois-dos-testes).

Depois dos testes, remova o ReShade separadamente pelo instalador dele. Oculte caminhos privados, contas e opções de inicialização antes de compartilhar logs. Show original serve apenas para comparação visual. Desligue o XPAR para medir a referência.
