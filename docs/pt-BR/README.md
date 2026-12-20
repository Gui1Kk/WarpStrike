<div align="center">

# WarpStrike

**Frame warp para o Counter-Strike 2.**<br>
Reprojeção tardia da câmera, a ideia por trás do Frame Warp do NVIDIA Reflex 2, no DirectX 11 do CS2, por um add-on de ReShade.

[![Licença: GPL-3.0](https://img.shields.io/badge/licen%C3%A7a-GPL--3.0-blue)](../../LICENSE)
![Plataforma: Windows 10/11](https://img.shields.io/badge/plataforma-Windows%2010%2F11-0078D6)
![Jogo: CS2 em DirectX 11](https://img.shields.io/badge/CS2-DirectX%2011-orange)
[![Feito sobre o FrameWarp 2.5.0](https://img.shields.io/badge/feito%20sobre-FrameWarp%202.5.0-555)](https://github.com/xPoiler/Reshade-Asynchronous-Reprojection)
![Estado: experimental, não testado no jogo](https://img.shields.io/badge/estado-experimental%2C%20n%C3%A3o%20testado%20no%20jogo-red)

[English](../../README.md) | Português (Brasil) (tradução; se houver diferença, vale a versão em inglês)

</div>

> [!CAUTION]
> **Experimento offline.** Leia o [aviso de risco](DISCLAIMER.md) antes de instalar. Use uma conta descartável sem itens de valor e um servidor local com bots. Nunca entre em partidas online, Premier ou FACEIT. Nenhuma opção de inicialização garante a segurança da conta. O projeto é fornecido sem garantia.

O WarpStrike testa se a câmera pode responder mais cedo ao mouse no CS2 em DirectX 11. O ReShade fornece o quadro renderizado e os dados de profundidade. O XPAR, motor padrão do FrameWarp, reprojeta a imagem com a orientação mais recente da câmera. O desafio no CS2 é manter a mira, o HUD e a arma estáveis durante esse movimento.

## O que já foi verificado

| Componente | Evidência local no Windows |
|---|---|
| Build x64 Release | FrameWarp 2.5.0 em `15f6e56`, com os [patches](../../patches/README.md) da branch `dev` e 148 shaders incorporados |
| Transporte D3D11 → D3D12 | As texturas sintéticas coincidiram pixel a pixel |
| XPAR | `pipeline_tests.exe --xpar` passou nos testes de posição inicial, rotação e paralaxe |
| NVIDIA Latewarp | A comparação opcional parou por falta de `nvngx_latewarp.dll`. O XPAR funciona sem essa DLL |
| Instalação e remoção | Testadas em pastas temporárias com arquivos fictícios |
| CS2 | Ainda faltam validação no jogo e medições de FPS, latência e estabilidade dos quadros |

## Primeiro teste offline

Leia o [guia de instalação](INSTALL.md) e o [plano de testes](TESTING.md). Use Windows 10 ou 11, DirectX 11, ReShade 6.x com suporte completo a add-ons e o Visual C++ Redistributable x64. Configure `-insecure -dev -windowed -noborder` na conta de teste e confira **Tela cheia em janela** no menu de vídeo.

Para testar os patches, compile a branch `dev` com Git, CMake 3.24+ e Visual Studio 2022 com C++ x64. Use uma cópia dedicada fora da pasta do jogo. O script de build restaura o submódulo e descarta alterações locais nele. Na primeira execução, baixa o SDK DLSS necessário à compilação.

```powershell
git clone --branch dev --recursive https://github.com/Gui1Kk/WarpStrike
cd WarpStrike
```

Se já clonou o projeto, comece aqui, na raiz do WarpStrike. Se o PowerShell bloquear scripts locais, execute o comando abaixo uma vez por janela, depois de revisar os scripts. A política vale apenas para o processo atual.

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy RemoteSigned -Force
```

O script procura o CMake 3.24 ou mais recente no `PATH`, em `out\tools\cmake\data\bin`, nas pastas padrão do CMake e no Visual Studio. Não é preciso editar o `PATH`. Se nenhuma instalação compatível for encontrada, instale o CMake ou o componente de CMake para C++ do Visual Studio. O primeiro comando abaixo verifica Git, CMake e CTest sem alterar o submódulo. O segundo compila o projeto.

```powershell
.\scripts\build.ps1 -CheckTools -Test
.\scripts\build.ps1
```

Com o jogo fechado e o ReShade já instalado, execute `.\scripts\install-cs2.ps1`. A versão original distribuída pelo FrameWarp serve como referência e não inclui os patches. Para um pacote do WarpStrike já extraído, use `.\scripts\install-cs2.ps1 -FrameWarpDir .\framewarp` na raiz do pacote.

O instalador ignora bibliotecas Steam indisponíveis. Se necessário, indique a pasta do jogo com `-CS2Dir`. Confirme com **`YES` em maiúsculas**. A resposta `yes` cancela a instalação. Instale o ReShade antes. Se faltar `dxgi.dll` ou a pasta `reshade-shaders\Shaders` ao lado de `cs2.exe`, o script para sem mudar nada e oferece baixar o instalador oficial do ReShade (full add-on support) em reshade.me, conferir a assinatura e abri-lo para o `cs2.exe`; você marca **Standard effects** e conclui. Veja o [guia de instalação, passo 1](INSTALL.md#1-instalar-o-reshade).

## Pausar, restaurar ou remover

Feche o CS2 e escolha uma operação. Execute os comandos na mesma cópia do WarpStrike.

| Objetivo | Comando |
|---|---|
| Conferir o estado | `.\scripts\toggle-reshade.ps1 -Status` |
| Guardar a instalação fora do jogo | `.\scripts\toggle-reshade.ps1 -Off` |
| Restaurar sem recompilar ou reinstalar | `.\scripts\toggle-reshade.ps1 -On` |
| Remover só as cópias verificadas do WarpStrike | `.\scripts\uninstall-all.ps1` |
| Examinar a lista de remoção completa | `.\scripts\uninstall-all.ps1 -Purge -Preview` |
| Remover a instalação ativa ou guardada | `.\scripts\uninstall-all.ps1 -Purge` |

A pausa guarda os arquivos em `local-state\<id>` dentro do projeto, fora do Git. Preserve essa pasta para restaurar. A remoção padrão exige restaurar primeiro e deixa o ReShade para o instalador dele. **A confirmação `PURGE` apaga também os presets, efeitos, capturas e caches locais listados.** Salve o que deseja manter antes de confirmar. Caches compartilhados e pastas externas ficam fora do escopo. Confira o [procedimento de remoção](INSTALL.md#desinstalar-depois-dos-testes) ao encerrar os testes.

## Como medir e contribuir

Compare o XPAR ligado e desligado com o ReShade carregado nos dois casos. Para medir o custo residual, compare o XPAR desligado com o ReShade sozinho. O comando `-Off` retira o carregador e muda a referência. A opção *Show original* serve para comparação visual.

Consulte o [protocolo do PresentMon](../PERFORMANCE.md), a [arquitetura](../ARCHITECTURE.md) e as [referências](../REFERENCES.md). Envie PRs para `dev` conforme o [guia de contribuição](CONTRIBUTING.md). Remova dados pessoais dos relatórios e comunique falhas de segurança pelo [canal privado](../../SECURITY.md).

## Créditos e licença

O WarpStrike é GPL-3.0 porque é construído sobre o FrameWarp. As licenças de terceiros estão em [THIRD_PARTY_NOTICES.md](../../THIRD_PARTY_NOTICES.md).

- [FrameWarp](https://github.com/xPoiler/Reshade-Asynchronous-Reprojection), do xPoiler: o motor de reprojeção.
- [ReShade](https://reshade.me), do crosire: o hospedeiro dos add-ons.
- [Reflex2Warp](https://github.com/JeanueOW/reflex2warp), do JeanueOW, e a pesquisa do chasmlol sobre o Latewarp: só referência, nenhum código copiado.

O WarpStrike é um projeto independente, sem vínculo nem aval da Valve, da NVIDIA, do projeto ReShade ou do xPoiler. Counter-Strike é marca registrada da Valve Corporation. NVIDIA e Reflex são marcas registradas da NVIDIA Corporation.
