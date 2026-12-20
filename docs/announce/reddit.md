# Reddit

> [!WARNING]
> **DRAFT. NOT PUBLISHED.** See [README.md](README.md) for the checklist before posting.

Candidate subreddits, rules to be checked first: r/GlobalOffensive, r/cs2, r/csgobrasil (Portuguese version), r/OptimizedGaming. Post the English version in the international ones and the Portuguese translation in r/csgobrasil.

---

## English

**Title:** WarpStrike: an experimental frame warp (late camera reprojection) mod for CS2, built on FrameWarp. Offline testing only.

**Body:**

> **Read this first.** WarpStrike loads ReShade and a third-party add-on into CS2. Only start CS2 with it installed with the launch options `-insecure -dev`, only on a disposable test account with nothing of value on it, and only offline with bots. Uninstall it after testing (`scripts\uninstall-all.ps1`), remove ReShade with its installer, then remove `-insecure -dev` before you use that account to play. Even after uninstalling, we don't guarantee the account's safety. It is provided as is, with no warranty, and we are not responsible for any loss, bans included. You have been warned. Full notice: [[LINK TO DISCLAIMER.md]]

NVIDIA's Reflex 2 Frame Warp moves the last rendered frame to where your mouse points right before it reaches the screen. The mods that brought it to other games need DirectX 12 and DLSS. CS2 has neither.

WarpStrike takes a different route. It builds on [FrameWarp](https://github.com/xPoiler/Reshade-Asynchronous-Reprojection) by xPoiler, an open-source ReShade add-on that does asynchronous reprojection in DirectX 11 games without DLSS, and adds the CS2 side: install and uninstall scripts, a test profile, an offline config and a test plan.

**What works so far:** [[RESULT OF THE BASELINE TEST: e.g. "the warp runs in CS2 at the monitor's refresh rate with fps_max 60" — only what was actually seen]]

**What doesn't yet:** [[e.g. HUD smears on fast turns / viewmodel moves with the world — only what was actually seen]]

**Measurements:** [[ONLY IF MEASURED: setup + numbers + method, or delete this line]]

[[A/B CLIP]]

A note on numbers: ReShade, which WarpStrike runs on, can cost a little performance and latency just by being installed. So every comparison here is WarpStrike on against WarpStrike off, with ReShade installed in both, not against the clean game.

It doesn't raise your fps, and it isn't for matchmaking, Premier or FACEIT. It works only on frames the game already rendered and changes nothing sent to the server. It doesn't bypass or hide from VAC, and never will.

Repo (GPL-3.0): [[LINK]]. Test reports are the most useful help right now; there's an issue template for them.

All credit for the reprojection engine goes to xPoiler.

---

## Portuguese translation (for Brazilian communities)

**Título:** WarpStrike: um mod experimental de frame warp (reprojeção tardia da câmera) para o CS2, feito sobre o FrameWarp. Só para teste offline.

**Texto:**

> **Leia isto primeiro.** O WarpStrike carrega o ReShade e um add-on de terceiros no CS2. Só abra o CS2 com ele instalado usando as opções de inicialização `-insecure -dev`, só numa conta de teste descartável, sem nada de valor, e só offline com bots. Desinstale depois dos testes (`scripts\uninstall-all.ps1`), remova o ReShade pelo instalador dele e só então tire o `-insecure -dev` antes de usar essa conta para jogar. Mesmo depois de desinstalar, não garantimos a segurança posterior da conta. Ele é fornecido como está, sem garantia, e não nos responsabilizamos por nenhuma perda, banimentos incluídos. O aviso está dado. Aviso completo: [[LINK PARA O DISCLAIMER.md]]

O Frame Warp do NVIDIA Reflex 2 desloca o último quadro renderizado para onde o mouse aponta logo antes de ele chegar na tela. Os mods que levaram isso para outros jogos precisam de DirectX 12 e DLSS, e o CS2 não tem nenhum dos dois.

O WarpStrike vai por outro caminho. Ele é construído sobre o [FrameWarp](https://github.com/xPoiler/Reshade-Asynchronous-Reprojection), do xPoiler, um add-on aberto de ReShade que faz reprojeção assíncrona em jogos DirectX 11 sem DLSS, e acrescenta a parte do CS2: scripts de instalação e remoção, perfil de teste, config offline e plano de testes.

**O que já funciona:** [[RESULTADO DO TESTE DE LINHA DE BASE, só o que foi visto]]

**O que ainda não:** [[só o que foi visto]]

**Medições:** [[SÓ SE FOI MEDIDO: configuração + números + método, ou apague esta linha]]

[[CLIPE A/B]]

Sobre os números: o ReShade, sobre o qual o WarpStrike roda, pode custar um pouco de desempenho e latência só por estar instalado. Por isso toda comparação aqui é WarpStrike ligado contra desligado, com o ReShade instalado nos dois casos, e não contra o jogo limpo.

Ele não aumenta o fps e não é para partida ranqueada, Premier ou FACEIT. Trabalha só com quadros que o jogo já renderizou e não muda nada do que vai para o servidor. Não burla nem se esconde do VAC, e nunca vai fazer isso.

Repositório (GPL-3.0): [[LINK]]. O que mais ajuda agora são relatórios de teste; tem um modelo de issue para isso.

Todo o crédito pelo motor de reprojeção é do xPoiler.
