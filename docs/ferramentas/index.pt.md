# Ferramentas — visão geral

O Headless Lab tem **10 comandos** que cobrem cinco áreas: gestão de apps,
memória, hardware (tela e touch), observabilidade e identidade. Todos seguem os mesmos
padrões de segurança.

## Mapa rápido

| Comando | Área | Linguagem | O que faz em uma linha |
|---|---|:--:|---|
| [`appctl`](appctl.md) | Apps | Python | TUI para desativar/reativar apps, perfis, backups e reparo de SystemUI/launcher/teclado |
| [`createswap`](createswap.md) | Memória | Python | Gerencia ZRAM + swapfile com painel, simulação, rollback e hook de boot |
| [`battery`](battery.md) | Hardware | Python | Monitor de bateria: nível, temp, saúde, ciclos, corrente, modo ao vivo |
| [`touch-ctl`](touch-ctl.md) | Hardware | Python | Liga/desliga o touchscreen (daemon `EVIOCGRAB`), painel interativo e bloqueio por área |
| [`screen-state`](tela.md) | Hardware | Bash | Diz se a tela está ligada (código de saída para scripts) |
| [`screen-toggle`](tela.md) | Hardware | Bash | Liga/desliga/alterna a tela usando `KEYCODE_WAKEUP`/`SLEEP` |
| [`user-list`](user-list.md) | Observabilidade | Python | Mapa UID → pacotes → processos → RAM, com filtros e JSON |
| [`labpulse`](labpulse.md) | Observabilidade | Python | Telemetria no Discord (painel ao vivo, alertas) e painel web local |
| [`fk-ctl`](fk-ctl.md) | Identidade | C + Python | Nomes personalizados de usuário/host (LD_PRELOAD), kernel real |
| [`hl-diag`](hl-diag.md) | Portabilidade | Bash | Relatório do aparelho sem dados pessoais (para portar catálogo e bateria) |
| [`hl-env`](hl-env.md) | Portabilidade | Bash | Detecta Android, arquitetura, root e termux-exec; base do instalador |

## Padrões comuns

### Elevação de root automática

Todas as ferramentas tentam, nesta ordem:

1. rodar direto se já for root (`id -u == 0`);
2. `su -c` (Magisk, KernelSU ou APatch);
3. `sudo`.

Você **não** precisa digitar `sudo`. Se todas falharem, a ferramenta imprime o
motivo exato de cada tentativa (ex.: `su: negado; sudo: não encontrado`) e o que
fazer (por exemplo, `Abra o KernelSU Manager > Superusuário e libere o Termux`; a dica muda conforme o root detectado).

### `--dry-run` / `-n`

Simule antes de aplicar. Disponível em `appctl` (perfis e `--disable`) e
`createswap` (qualquer `--setup-*`). A saída mostra exatamente o que mudaria.

### `--json`

Saída estruturada para scripts. Disponível em `battery`, `user-list` e em
`createswap` (para o painel de status). Veja [Automação](../automacao.md) para
receitas prontas.

### Códigos de saída

Quase todas seguem este convenção:

| Código | Significado |
|---|---|
| `0` | sucesso |
| `1` | falha operacional (não deu para fazer o pedido) |
| `2` | não deu para ler o estado / sem root onde precisava |
| `3` | sem root (`touch-ctl`) |
| `4` | hardware não encontrado (`touch-ctl`) |
| `64` | uso inválido (argumento errado) |

Use em scripts:

```bash
if screen-state -q; then
    echo "acesa — vou desligar"
    screen-toggle --off -q
fi
```

### Reversibilidade

- `appctl` usa `pm disable-user` / `pm enable` — **nunca desinstala**.
- `createswap` desfaz cada passo se um seguinte falhar (rollback).
- `touch-ctl` usa um daemon com `EVIOCGRAB`: se ele cair, o touch volta sozinho (Vol+ e Vol- por 3 s também soltam).
- `screen-toggle` relê o estado e confirma a mudança (idempotente).

## Qual usar primeiro?

- **Primeira vez no aparelho:** `createswap --status` para ver a RAM, depois
  `appctl --profiles` para entender os perfis.
- **Servidor em produção:** `appctl --profile servidor-seguro`, depois
  `createswap --setup-zram 1G --install-boot`.
- **Tela trincada com ghost touch:** `touch-ctl off` (depois de garantir acesso SSH).
- **Monitorar 24/7:** `battery --watch 5` em um `tmux`, ou `--json` em script de alerta.

## Versão

Todas as ferramentas respondem `--version` (e as escritas em Python também `-V`).
`labpulse`, `screen-state`, `screen-toggle` e `touch-ctl` mostram a própria versão;
as demais mostram a versão do pacote, no formato `appctl (headless-lab 1.2.1)`.

Continue para a página de cada ferramenta pelo menu lateral.
