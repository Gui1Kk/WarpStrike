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
> **Leia o [aviso de risco](DISCLAIMER.md) antes de instalar.**
> - Abra o CS2 com o WarpStrike instalado **só** com as opções de inicialização **`-insecure -dev`**.
> - Use uma **conta de teste descartável, sem nada de valor**, offline, em servidor local com bots.
> - **Desinstale depois dos testes** (`scripts\uninstall-all.ps1`) e tire o `-insecure -dev` antes de usar essa conta para jogar.
> - Mesmo depois de desinstalar, **não garantimos a segurança posterior da conta**.
> - O WarpStrike é fornecido como está, sem garantia. **Não nos responsabilizamos por nenhuma perda**, banimentos incluídos. O aviso está dado.

> [!IMPORTANT]
> **Estado: experimental.** Nada aqui foi confirmado funcionando no CS2, e nenhum número de desempenho ou latência foi medido. O primeiro marco é o [plano de testes](TESTING.md).

> [!WARNING]
> **O ReShade tem um custo próprio.** O ReShade intercepta toda chamada de DirectX 11 que o CS2 faz, então só tê-lo instalado já pode custar um pouco de desempenho e latência, mesmo com o WarpStrike desligado. Em todo teste desta versão baseada no ReShade (tudo antes do trabalho planejado com o Reflex 2), compare **WarpStrike ligado contra WarpStrike desligado, com o ReShade instalado nos dois casos**. Uma comparação com o jogo limpo mede o ReShade, não o WarpStrike, e só vale como referência. Veja o [plano de desempenho](../PERFORMANCE.md) (em inglês).

<!-- MÍDIA: clipe ou GIF A/B, warp desligado vs. ligado, mesmo flick, fps_max 60 num monitor de alta taxa. Entra em docs/media/ depois do primeiro teste. Veja docs/media/README.md. -->

## O que é

Quando o jogo renderiza menos quadros do que o monitor mostra, cada atualização repete uma imagem apontada para onde a câmera estava um ou mais quadros atrás. O frame warp corrige a parte disso que dá para ver: logo antes de cada atualização, ele pega o quadro mais novo e o desloca para onde o mouse aponta *agora*.

A meta é um CS2 que gira tão liso quanto o monitor atualiza e responde mais cedo ao mouse, sem mudar nada do que o jogo manda para o servidor. Se ele chega lá no CS2, e quanto, é o que os testes vão dizer.

## Como funciona

```text
mouse ──► yaw/pitch mais novos ──┐
                                 ▼
quadro do CS2 (cor + profundidade + câmera) ──► reprojeta para a câmera nova ──► HUD e arma parados ──► tela
                                 ▲
relógio do monitor (cada vblank) ┘
```

- O **ReShade** carrega no CS2 e dá acesso a cada quadro pronto e ao depth buffer.
- O **[FrameWarp](https://github.com/xPoiler/Reshade-Asynchronous-Reprojection)**, do xPoiler, faz a reprojeção: um add-on dentro do jogo copia o quadro, e um processo separado (o presenter) o desloca na taxa do monitor e mostra numa sobreposição. Ele já funciona em jogos DirectX 11 sem DLSS.
- O **WarpStrike** é a parte do CS2 por cima: scripts de instalação e remoção, perfil e configs de teste, plano de testes e, quando os testes mostrarem o que quebra, patches para o HUD (Panorama) e o viewmodel, que não podem se mover junto com o cenário.

Detalhes em [docs/ARCHITECTURE.md](../ARCHITECTURE.md).

## Estado

| Parte | Estado |
|---|---|
| FrameWarp 2.5.0 como motor | Incluído como submódulo, sem mudanças |
| Scripts de instalação, remoção e liga/desliga | Escritos; conferidos só em pastas simuladas, não no Windows |
| Perfil de teste e config offline | Escritos; não rodaram no CS2 |
| HUD (Panorama) parado | Não começou; depende do primeiro teste |
| Viewmodel parado | Não começou; depende do primeiro teste |
| Medições de latência e frame pacing | Não feitas |
| Release compilada | Ainda não há |

## Requisitos

- Windows 10 1703+ ou Windows 11, com o agendamento de GPU acelerado por hardware ligado
- CS2 em DirectX 11 (o padrão, sem `-vulkan`), no modo **Tela cheia em janela** (forçado pelo `-windowed -noborder`, abaixo)
- [ReShade](https://reshade.me) 6.x **com suporte completo a add-ons**, instalado para o `cs2.exe`
- Microsoft Visual C++ Redistributable 2015–2022 (x64)
- Opções de inicialização **`-insecure -dev -windowed -noborder`**: o `-insecure -dev` é obrigatório por segurança; o `-windowed -noborder` abre o CS2 numa janela sem borda, que é a tela cheia em janela na resolução da sua área de trabalho
- Para compilar: Visual Studio 2022 (MSVC x64), CMake 3.24+ e Git

## Instalação

Guia completo: [INSTALL.md](INSTALL.md). A versão curta, com o ReShade já instalado para o `cs2.exe` e a [release 2.5.0 do FrameWarp](https://github.com/xPoiler/Reshade-Asynchronous-Reprojection/releases) extraída:

```powershell
git clone --recursive https://github.com/Gui1Kk/WarpStrike
cd WarpStrike
powershell -ExecutionPolicy Bypass -File scripts\install-cs2.ps1 -FrameWarpDir "C:\caminho\para\FrameWarp-2.5.0"
```

Depois coloque nas opções de inicialização da conta de teste:

```
-insecure -dev -windowed -noborder
```

## Desinstalação

Depois de cada sessão de testes, antes de usar a conta para qualquer outra coisa:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\uninstall-all.ps1
```

Depois tire o `-insecure -dev` das opções de inicialização e verifique os arquivos do jogo na Steam. O script lista tudo o que vai apagar e pergunta antes; veja o [guia de instalação](INSTALL.md#desinstalar-depois-dos-testes).

## Organização do repositório

```text
WarpStrike/
├── upstream/FrameWarp/   FrameWarp (submódulo git, fixado na 2.5.0)
├── patches/              mudanças do CS2 no FrameWarp, aplicadas no build (nenhuma ainda)
├── profiles/cs2/         configurações do FrameWarp para os testes no CS2
├── cfg/                  config de console para servidor de teste offline
├── scripts/              compilar, instalar, desinstalar, ligar/desligar
├── docs/                 guia de instalação, plano de testes, arquitetura, segurança, referências
│   └── pt-BR/            esta tradução para o português
└── .github/              modelos de issue e pull request
```

## Roteiro

1. **Linha de base:** o FrameWarp original no CS2 offline. O ReShade enxerga o depth buffer? O presenter segura a taxa de atualização?
2. **HUD:** manter o Panorama parado. O FrameWarp lista como lacuna os jogos DirectX 11 que desenham o HUD direto no back buffer, e o CS2 pode ser um deles.
3. **Viewmodel:** segurar arma e mãos, pela profundidade ou pela chamada de desenho.
4. **Bordas:** ajustar o que preenche a borda da tela nos flicks rápidos.
5. **Medição:** latência e frame pacing com e sem o warp, com gravações.
6. **Lançamento:** binários, um vídeo curto e o anúncio.

## Perguntas frequentes

**Isso é cheat?**
Não. Ele trabalha só com quadros que o jogo já renderizou: a cor, a profundidade e a câmera que o jogo passa para a GPU. Não mostra nada que o jogo já não desenhe, não mira nem move por você e não muda nada do que vai para o servidor. Mesmo assim o VAC pode acusar, e por isso ele é só para teste offline.

**Vou tomar VAC?**
Com `-insecure`, o VAC fica desligado naquela sessão e você não entra em servidores protegidos. Isso diminui o risco, mas não zera, e ninguém pode prometer isso. Daí as regras: conta descartável, `-insecure -dev`, só offline e desinstalação completa depois. Veja o [aviso de risco](DISCLAIMER.md).

**Posso usar em partida ranqueada, Premier ou FACEIT?**
Não. Nunca.

**Aumenta o meu fps?**
Não. O jogo renderiza a mesma quantidade de quadros. O que pode mudar é a fluidez do giro entre eles e o quanto antes o movimento do mouse aparece na tela. Nada foi medido ainda.

**Por que comparar com o WarpStrike desligado e não com o jogo limpo?**
Porque o ReShade, de que o WarpStrike precisa, pode custar um pouco só por estar carregado. WarpStrike ligado contra desligado, com o ReShade nos dois, mostra o que o WarpStrike faz. O jogo limpo é só referência do custo do próprio ReShade.

**Por que não usar o NVIDIA Reflex 2 ou o Reflex2Warp?**
Os dois dependem de DirectX 12 e DLSS: o runtime da NVIDIA (`nvngx_latewarp.dll`) é carregado pelo DLSS. O CS2 renderiza em DirectX 11 e não tem DLSS. Veja [docs/REFERENCES.md](../REFERENCES.md).

**Funciona em placa AMD ou Intel?**
O motor de warp do próprio FrameWarp não precisa de hardware NVIDIA. Ninguém testou com o CS2 em nenhuma placa ainda.

**E o Vulkan (`-vulkan`)?**
O FrameWarp suporta Vulkan, mas o WarpStrike mira primeiro o DirectX 11, que é o padrão do CS2.

## Como contribuir

O que mais ajuda agora são relatórios de teste: abra uma issue com o modelo **Test report**. Pull requests vão para a branch `dev`. Veja o [CONTRIBUTING.md](CONTRIBUTING.md).

## Créditos e licença

O WarpStrike é GPL-3.0 porque é construído sobre o FrameWarp. As licenças de terceiros estão em [THIRD_PARTY_NOTICES.md](../../THIRD_PARTY_NOTICES.md).

- [FrameWarp](https://github.com/xPoiler/Reshade-Asynchronous-Reprojection), do xPoiler: o motor de reprojeção.
- [ReShade](https://reshade.me), do crosire: o hospedeiro dos add-ons.
- [Reflex2Warp](https://github.com/JeanueOW/reflex2warp), do JeanueOW, e a pesquisa do chasmlol sobre o Latewarp: só referência, nenhum código copiado.

O WarpStrike é um projeto independente, sem vínculo nem aval da Valve, da NVIDIA, do projeto ReShade ou do xPoiler. Counter-Strike é marca registrada da Valve Corporation. NVIDIA e Reflex são marcas registradas da NVIDIA Corporation.
