# WarpStrike

**Frame warp para o Counter-Strike 2.** Reprojeção tardia da câmera, a ideia por trás do Frame Warp do NVIDIA Reflex 2, levada para o DirectX 11 do CS2 por um add-on de ReShade.

[English](README.md) | Português (Brasil)

> [!WARNING]
> **Só offline e com `-insecure`.** O WarpStrike carrega no CS2 o ReShade com suporte completo a add-ons. Nunca abra o CS2 com ele instalado sem `-insecure` nas opções de inicialização, e nunca numa conta que você queira manter. A Valve já baniu jogadores por ferramentas de latência que mexem na renderização do CS2 (AMD Anti-Lag+, em 2023). Use uma conta de teste, servidor local com bots e o script que liga e desliga o ReShade antes de voltar a jogar normalmente. Veja [docs/SAFETY.md](docs/SAFETY.md).

> [!IMPORTANT]
> **Estado: experimental, ainda não testado no jogo.** Nada aqui foi confirmado funcionando no CS2. O primeiro marco é o plano de testes em [docs/TESTING.pt-BR.md](docs/TESTING.pt-BR.md).

## O que ele faz

A cada atualização do monitor, o quadro mais novo que o CS2 renderizou é deslocado para onde a sua câmera aponta *agora*, usando a entrada mais recente do mouse e a profundidade da cena. Um jogo a 120 fps num monitor de 240 Hz passa a girar a 240 Hz, e o tempo entre mexer o mouse e ver a mira virar diminui.

O HUD (Panorama) e o viewmodel (arma e mãos) não podem se mover junto com o cenário. Tratar esses dois é a maior parte do trabalho específico do CS2.

## Como é construído

O WarpStrike não começa do zero. Ele empacota e adapta o **[FrameWarp](https://github.com/xPoiler/Reshade-Asynchronous-Reprojection)**, do xPoiler (GPL-3.0), um add-on aberto de reprojeção assíncrona para ReShade que já funciona em jogos DirectX 11 sem DLSS, usando o depth buffer do ReShade e a câmera ou o movimento que ele encontra na GPU.

| Parte | Onde | O que é |
|---|---|---|
| Motor de reprojeção | `upstream/FrameWarp` (submódulo git, fixado na 2.5.0) | O add-on e o presenter do FrameWarp, sem mudanças |
| Patches para o CS2 | `patches/` | Mudanças no FrameWarp que o CS2 precisar, aplicadas no build (nenhuma ainda; entram quando os testes mostrarem o que quebra) |
| Perfil do CS2 | `profiles/cs2/` | Configurações recomendadas do FrameWarp para o CS2 |
| Configs de teste | `cfg/` | Configs de console para um servidor de teste offline |
| Scripts | `scripts/` | Compilar, instalar no CS2 e ligar ou desligar o ReShade |
| Documentação | `docs/` | Arquitetura, guia de instalação, plano de testes, segurança e referências |

Por que não adaptar o Reflex2Warp, o mod das notícias? Ele precisa de DirectX 12, DLSS e do `nvngx_latewarp.dll` da NVIDIA, e o CS2 não tem nenhum dos três. Veja [docs/REFERENCES.md](docs/REFERENCES.md).

## Requisitos

- Windows 10 1703+ ou Windows 11, com o agendamento de GPU acelerado por hardware ligado
- CS2 em DirectX 11 (o padrão, sem `-vulkan`), no modo **tela cheia em janela**
- [ReShade](https://reshade.me) 6.x **com suporte completo a add-ons**, instalado para o `cs2.exe`
- Microsoft Visual C++ Redistributable 2015–2022 (x64)
- Opções de inicialização com `-insecure`
- Para compilar: Visual Studio 2022 (MSVC x64), CMake 3.24+ e Git

## Começo rápido

Passo a passo completo: [docs/INSTALL.pt-BR.md](docs/INSTALL.pt-BR.md).

```powershell
git clone --recursive https://github.com/Gui1Kk/WarpStrike
cd WarpStrike
powershell -ExecutionPolicy Bypass -File scripts\build.ps1
powershell -ExecutionPolicy Bypass -File scripts\install-cs2.ps1
```

Antes de voltar a jogar online:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\toggle-reshade.ps1 -Off
```

## Roteiro

1. **Linha de base:** o FrameWarp original no CS2 offline. O ReShade enxerga o depth buffer? O presenter segura a taxa de atualização?
2. **HUD:** manter o Panorama parado. O FrameWarp lista como lacuna os jogos DirectX 11 que desenham o HUD direto no back buffer, e o CS2 pode ser um deles.
3. **Viewmodel:** segurar arma e mãos, pela profundidade ou pela chamada de desenho.
4. **Bordas:** ajustar o que preenche a borda da tela nos flicks rápidos.
5. **Medição:** comparar latência e fluidez com e sem o warp, com gravações.
6. **Lançamento:** binários, um vídeo curto e os posts.

## Créditos e licença

O WarpStrike é GPL-3.0, porque é construído sobre o FrameWarp. As licenças de terceiros estão em [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

O FrameWarp é do xPoiler. O WarpStrike é um projeto independente, sem vínculo nem aval da Valve, da NVIDIA, do projeto ReShade ou do xPoiler. Counter-Strike é marca registrada da Valve Corporation. NVIDIA e Reflex são marcas registradas da NVIDIA Corporation.
