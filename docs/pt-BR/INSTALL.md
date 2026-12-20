# Instalação (CS2, offline, `-insecure -dev`)

[English](../INSTALL.md) | Português (Brasil) (tradução)

> [!CAUTION]
> **Leia o [aviso de risco](DISCLAIMER.md) antes de começar.** Em resumo:
> - Abra o CS2 com o WarpStrike instalado **só** com as opções de inicialização `-insecure -dev`.
> - Use uma **conta de teste descartável, sem nada de valor**, e só servidor local com bots.
> - **Desinstale depois dos testes** (seção [Desinstalar](#desinstalar-depois-dos-testes)) e tire o `-insecure -dev` antes de usar a conta para jogar.
> - Mesmo assim, **não garantimos a segurança posterior da conta**. Não nos responsabilizamos por nenhuma perda. O aviso está dado.

> [!WARNING]
> **O ReShade tem um custo próprio.** O ReShade intercepta toda chamada de DirectX 11 que o CS2 faz, então só tê-lo instalado já pode custar um pouco de desempenho e latência, mesmo com o WarpStrike desligado. Em todo teste desta versão baseada no ReShade (tudo antes do trabalho planejado com o Reflex 2), compare **WarpStrike ligado contra WarpStrike desligado, com o ReShade instalado nos dois casos**. Para isolar o custo do ReShade, compare apenas o ReShade com o jogo limpo. Veja o [plano de desempenho](../PERFORMANCE.md) (em inglês).

Tudo aqui é para a conta de teste, em servidor local com bots. As regras práticas estão no [SAFETY.md](SAFETY.md).

O caminho A usa a versão original. O B aplica os patches do repositório. Revise arquivos existentes antes da instalação.

## 0. Preparar o Windows e o CS2

1. **Agendamento de GPU acelerado por hardware:** Configurações > Sistema > Tela > Gráficos > Alterar configurações padrão de gráficos > ligado. Reinicie o PC se mudou.
2. **Limitador de FPS global desligado:** no Painel de Controle da NVIDIA, em Gerenciar configurações 3D, deixe *Taxa máxima de quadros* e *Taxa máxima de quadros em segundo plano* desligadas. O FrameWarp não funciona com elas ligadas.
3. **Visual C++ 2015–2022 x64:** se ainda não tiver, instale pelo site da Microsoft (`vc_redist.x64.exe`).
4. **Opções de inicialização do CS2** (Steam > CS2 > Propriedades > Geral), na conta de teste:
   ```
   -insecure -dev -windowed -noborder
   ```
   O `-insecure -dev` são as opções de segurança do aviso de risco. O `-windowed -noborder` faz o CS2 abrir numa janela sem bordas, que é o que a tela cheia em janela é; a Valve lista os dois para o Source 2, com o `-noborder` ainda marcado como "a confirmar" no CS2 ([Command line options (Source 2)](https://developer.valvesoftware.com/wiki/Command_line_options_(Source_2))). Se a janela não cobrir a tela toda, acrescente a resolução do monitor, por exemplo `-w 2560 -h 1440`. Sem `-vulkan`: o alvo é o DirectX 11.
5. **No jogo** (Vídeo): confira se o modo de exibição está em **Tela cheia em janela**; se não estiver, ajuste lá. Com o ReShade instalado, o CS2 mostra o Reflex como indisponível de qualquer jeito ([#34](https://github.com/Gui1Kk/WarpStrike/issues/34)). Para o primeiro teste, deixe **NVIDIA Reflex desligado** e **MSAA desligado** (ou CMAA2). Isso tira duas variáveis da frente; depois testamos com eles ligados.

## 1. Instalar o ReShade

> [!IMPORTANT]
> **O ReShade vem antes de qualquer script do WarpStrike.** O `install-cs2.ps1` só adiciona o FrameWarp ao lado de um ReShade que já existe. Se faltar o `dxgi.dll` ou a pasta `reshade-shaders\Shaders` ao lado do `cs2.exe`, o script para e não muda nada. Depois ele oferece baixar o instalador oficial para você (abaixo); se você recusar, ele mostra estes passos.

**Opção 1: deixar o script baixar.** Rode o comando do passo 2A ou 2B. Quando faltar o ReShade, digite `YES` na segunda pergunta. O script lê em https://reshade.me o link atual da versão *full add-on support*, baixa por HTTPS numa pasta nova dentro de `%TEMP%` e só roda o instalador se a assinatura digital estiver íntegra e for do certificado do próprio ReShade. O ReShade assina o instalador com um certificado autoassinado (`CN=ReShade`, impressão digital `589690208A5E52FB96980C4A6698F50ACD47C49F`), por isso o Windows mostra como não confiável; o script confere exatamente esse certificado. Se o ReShade trocar o certificado, o script para e você instala à mão. O instalador abre com o `cs2.exe` e o **DirectX 10/11/12** já escolhidos (assim o ReShade entra como `dxgi.dll`). Permita como administrador se o Windows pedir. Em *Select effects to install*, clique em **Uncheck all** e marque só **Standard effects**: o SweetFX e outros podem vir marcados. Não marque add-ons e clique em **Finish**. O script espera o instalador fechar, confere de novo e continua. Nada é instalado em silêncio, e nenhum arquivo do ReShade fica neste repositório. Já baixou o instalador? Use `-ReShadeSetup "C:\Downloads\ReShade_Setup_6.x.y_Addon.exe"`. Não quer a oferta? Use `-NoReShadeDownload`.

**Opção 2: à mão.**


1. Baixe em https://reshade.me a versão **with full add-on support** (a de baixo na página). A versão comum não carrega add-ons.
2. Abra o instalador e escolha o `cs2.exe` em:
   ```
   ...\steamapps\common\Counter-Strike Global Offensive\game\bin\win64\cs2.exe
   ```
3. API: **Microsoft DirectX 10/11/12**.
4. Pacotes de efeitos: clique em **Uncheck all** e marque só **Standard effects** (traz o `DisplayDepth.fx`, que usamos para checar a profundidade). O SweetFX e outros podem vir marcados. Pule presets.
5. Add-ons: não precisa marcar nenhum.
6. Conclua. Devem aparecer um `dxgi.dll` e uma pasta `reshade-shaders\Shaders` ao lado do `cs2.exe`. Só então siga para o passo 2A ou 2B.

## 2A. FrameWarp pronto (mais rápido)

1. Baixe o `FrameWarp-2.5.0.zip` em https://github.com/xPoiler/Reshade-Asynchronous-Reprojection/releases e extraia numa pasta, por exemplo `C:\WarpStrike\FrameWarp-2.5.0`. No PowerShell (o hash é o que esse zip tinha em 20/12/2026; se der diferente, pare e confira a página da release):
   ```powershell
   Invoke-WebRequest https://github.com/xPoiler/Reshade-Asynchronous-Reprojection/releases/download/v2.5.0/FrameWarp-2.5.0.zip -OutFile "$env:TEMP\FrameWarp-2.5.0.zip"
   (Get-FileHash "$env:TEMP\FrameWarp-2.5.0.zip").Hash   # F65FAB72E46B8438E191CC8DF040873D06663C0CDE32F96FFF4A774C88EF2056
   Expand-Archive "$env:TEMP\FrameWarp-2.5.0.zip" C:\WarpStrike -Force
   ```
2. Clone o WarpStrike (o repositório é privado, então use a sua conta do GitHub no Git):
   ```powershell
   git clone --branch dev --recursive https://github.com/Gui1Kk/WarpStrike C:\WarpStrike\repo
   cd C:\WarpStrike\repo
   ```
3. Com o CS2 fechado (e o ReShade instalado, ou deixe o script oferecer, veja o passo 1):
   ```powershell
   powershell -NoProfile -ExecutionPolicy RemoteSigned -File scripts\install-cs2.ps1 -FrameWarpDir "C:\WarpStrike\FrameWarp-2.5.0"
   ```
   Confirme digitando `YES` em maiúsculas. O script confere os metadados da DLL e avisa sobre opções ausentes. Confira o suporte completo a add-ons separadamente. Ele copia o add-on, o presenter, o shader e o CFG opcional sem substituir arquivos.

## 2B. Compilar pelo repositório

Precisa de Git, CMake 3.24+ e Visual Studio 2022 com **Desenvolvimento para desktop com C++**.

```powershell
git clone --branch dev --recursive https://github.com/Gui1Kk/WarpStrike C:\WarpStrike\repo
cd C:\WarpStrike\repo
powershell -NoProfile -ExecutionPolicy RemoteSigned -File scripts\build.ps1
powershell -NoProfile -ExecutionPolicy RemoteSigned -File scripts\install-cs2.ps1
```

O `build.ps1` baixa o SDK do DLSS da NVIDIA uma vez (o build do FrameWarp exige os headers dele, mesmo sem DLSS no CS2), aplica os patches de `patches\` e compila.

## 3. Primeira abertura

1. Abra o CS2 pela Steam (com `-insecure -dev -windowed -noborder`). No canto deve aparecer a faixa do ReShade.
2. Feche o CS2 uma vez e cole o conteúdo de `profiles\cs2\FrameWarp.ini` na seção `[FrameWarp]` do `ReShade.ini` em `game\bin\win64`. Isso liga o contador de FPS e os logs. (O FrameWarp volta aos padrões na primeira abertura de cada versão, por isso o perfil entra depois.)
3. Siga o [plano de testes](TESTING.md).

## Pausa entre sessões de teste

Feche o CS2. Na raiz do WarpStrike, use um comando por vez, conforme a operação desejada.

~~~powershell
.\scripts\toggle-reshade.ps1 -Off
.\scripts\toggle-reshade.ps1 -Status
.\scripts\toggle-reshade.ps1 -On
~~~

O `-Off` move a instalação registrada para `local-state\<id>` neste checkout. Inclui o registro, o CFG instalado, o carregador, o add-on, as pastas FrameWarp e reshade-shaders, as configurações e presets padrão, os logs e os caches locais reconhecidos. O `-On` verifica os hashes e restaura os arquivos nas posições originais sem recompilar. Ele também aceita os três arquivos estacionados pela versão anterior. Não apague a pasta local-state nem mude de checkout enquanto a instalação estiver guardada. Se houver colisão ou arquivo alterado, revise a mensagem antes de prosseguir.

## Desinstalar depois dos testes

- **Remoção padrão.** Se usou `-Off`, restaure com `-On`. Rode `.\scripts\uninstall-all.ps1` para remover somente as cópias verificadas do WarpStrike. Para o teste S1, use `-KeepReShade`. Ao encerrar, remova o ReShade separadamente pelo instalador dele.
- **Remoção da instalação inteira.** Funciona ativa ou guardada. Confira primeiro a lista, inclusive presets pessoais, efeitos, capturas e arquivos dentro das pastas listadas. Salve o que quiser manter em outro local. Apenas o segundo comando aceita a confirmação `PURGE` e apaga os itens. Não há restauração pelo `-On` depois disso.

~~~powershell
.\scripts\uninstall-all.ps1 -Purge -Preview
.\scripts\uninstall-all.ps1 -Purge
~~~

O que cada comando faz com os arquivos ao lado do `cs2.exe`:

| Comando | ReShade (`dxgi.dll`, `ReShade*.ini`, `ReShade.log`, `reshade-shaders\`, caches) | WarpStrike (`FrameWarp.addon64`, `FrameWarp\`, `XPAR.addonfx`, CFG de teste, recibo) |
|---|---|---|
| `toggle-reshade.ps1 -Off` | Movido para `local-state\<id>` na pasta do WarpStrike | Movido para lá também |
| `uninstall-all.ps1` | Fica onde está | Apagado (só as cópias que ele instalou) |
| `uninstall-all.ps1 -Purge` | Apagado | Apagado |

Depois de remover, o script lista o que ainda sobrou ao lado do `cs2.exe`, avisa se o `dxgi.dll` continua lá (o ReShade ainda carrega) e aponta as capturas de tela do ReShade, que ele nunca apaga. O `-Purge` também oferece, com um segundo `PURGE`, apagar `%LOCALAPPDATA%\FrameWarp`, onde o FrameWarp guarda logs e cache de shaders quando a pasta do jogo não aceita escrita. O cache compartilhado do ReShade em `%TEMP%\ReShade` só é informado, porque outros jogos podem usá-lo.

O escopo é a instalação deste jogo. Caches compartilhados do sistema e do driver, pastas externas personalizadas e o build do projeto ficam fora da limpeza. Instalações sem registro precisam de revisão manual. Confira os arquivos restantes antes de retirar as opções de inicialização e verificar a integridade do jogo. Nenhuma opção garante segurança da conta.
