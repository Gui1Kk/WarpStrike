# Como contribuir

> Tradução para o português do [CONTRIBUTING.md](../../CONTRIBUTING.md).

Obrigado pela ajuda. Leia antes o [DISCLAIMER.md](DISCLAIMER.md): todo teste roda numa conta descartável, com `-insecure -dev`, offline, e termina com `scripts\uninstall-all.ps1`.

**Relatórios de teste** são a contribuição mais útil agora. Siga o [plano de testes](TESTING.md) e abra uma issue com o modelo **Test report**. Anexe o `ReShade.log`, os logs do FrameWarp e, se der, prints ou um clipe curto.

**Branches:**

- Abra todo pull request para a **`dev`**, nunca para a `main`. Pull requests para a `main` são fechados ou redirecionados para a `dev`.
- Só o maintainer faz merge na `dev`, depois de revisar.
- Só o maintainer leva a `dev` para a `main`, quando um conjunto de mudanças está testado.

**Código e patches:**

- Mudanças no FrameWarp entram em `patches/` como arquivos de `git format-patch`, um problema por patch, listados em `patches/series`. Veja [patches/README.md](../../patches/README.md).
- Os scripts precisam rodar no Windows PowerShell 5.1. Mantenha a saída do console em ASCII.
- Diga no pull request o que você testou e onde: versão do Windows, GPU, build do CS2. "Não testado no jogo" é uma resposta válida; só diga.
- Não afirme ganho de desempenho ou latência sem a medição por trás.

**Nunca aceitamos:**

- Nada que burle, desligue ou se esconda do VAC ou de qualquer outro anticheat.
- Nada feito para jogo online, partida ranqueada, Premier ou FACEIT.
- DLLs de runtime da NVIDIA (`nvngx_*.dll`) ou outros arquivos que não podemos redistribuir.

Ao contribuir, você concorda que o seu trabalho fica sob a GPL-3.0, como o resto do projeto.

Depois dos testes, remova o ReShade separadamente pelo instalador dele. Oculte caminhos privados, contas e opções de inicialização antes de compartilhar logs. Show original serve apenas para comparação visual. Desligue o XPAR para medir a referência.

As etiquetas identificam tipo, área, prioridade e estado. Os marcos vão de M0 a M5.
