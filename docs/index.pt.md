---
template: landing.html
title: Headless Lab
description: Toolkit para transformar Androids antigos com root em servidores headless.
hide:
  - navigation
  - toc
---

# 🧪 Headless Lab

**Transforme um Android antigo, com root, em um servidor headless de verdade.**

<p style="font-size: 1.1em; opacity: 0.85;">
Toolkit de ferramentas seguras e reversíveis (Termux + Magisk ou KernelSU) para manter
celulares Android velhos rodando como servidores SSH 24/7 — menos RAM gasta com
interface, swap/ZRAM sob controle, bateria monitorada e o touch fantasma de uma
tela trincada desligado.
</p>

[:octicons-arrow-right-24: Comece pela instalação](instalacao.md){ .md-button .md-button--primary }
[:octicons-tools-24: Veja as ferramentas](ferramentas/index.md){ .md-button }
[:octicons-shield-check-24: Leia a segurança](seguranca.md){ .md-button }

---

## Por que existe

Aquele celular parado na gaveta, com a tela quebrada ou só velho demais, ainda
tem CPU, 2 GB de RAM, Wi-Fi e bateria própria — esta última funciona como um
no-break de graça. O **Headless Lab** nasceu para manter um Galaxy A03 Core vivo
como servidor SSH 24/7.

Tudo foi escrito com três regras:

1. **mostrar antes de mexer** — todo plano é exibido e confirmado antes de aplicar;
2. **sempre dar um jeito de voltar atrás** — backups automáticos e rollback nativo;
3. **nunca travar o boot** — hooks de boot terminam em `exit 0` e têm chave de desligamento.

## As 11 ferramentas

| Comando | Para que serve | Root |
|---|---|:--:|
| [`appctl`](ferramentas/appctl.md) | TUI para desativar/reativar apps, perfis, backups e reparo de SystemUI, launcher e teclado | sim |
| [`createswap`](ferramentas/createswap.md) | Gerenciador de ZRAM + swapfile com painel, simulação, rollback e hook de boot seguro | sim |
| [`battery`](ferramentas/battery.md) | Monitor de bateria com barra, temperatura, saúde, ciclos, corrente e modo ao vivo | sim\* |
| [`touch-ctl`](ferramentas/touch-ctl.md) | Liga/desliga o touchscreen de forma reversível (ótimo para *ghost touch*) | sim |
| [`screen-state`](ferramentas/tela.md) | Diz se a tela está ligada (por código de saída, para automação) | sim |
| [`screen-toggle`](ferramentas/tela.md) | Liga, desliga ou alterna a tela lendo o estado antes | sim |
| [`user-list`](ferramentas/user-list.md) | Mapa de UIDs → pacotes → processos → RAM | sim |
| [`labpulse`](ferramentas/labpulse.md) | Telemetria da bateria, temperatura e recursos no Discord, com alertas e painel web | não |
| [`fk-ctl`](ferramentas/fk-ctl.md) | Nomes personalizados de usuário/host (kernel real preservado) | não |
| [`hl-diag`](ferramentas/hl-diag.md) | Relatório do aparelho sem dados pessoais, para portar o catálogo e a bateria a um modelo novo | sim\* |
| [`hl-env`](ferramentas/hl-env.md) | Detecta Android, arquitetura, root e termux-exec; base do instalador | não |

\* o `battery` e o `hl-diag` mostram o que conseguem sem root e completam com root.

## Início rápido

```bash
# requisitos: Android com root (Magisk ou KernelSU), Termux, Python 3.9+
pkg update && pkg install -y git python
pip install rich || pip install --break-system-packages rich

git clone https://github.com/C4-Labs/headless-lab.git ~/headless-lab
cd ~/headless-lab && ./install.sh

# teste rápido
appctl --help
createswap --status
battery
```

Para detalhes, veja [Instalação](instalacao.md). Para automatizar com `cron` e
`--json`, veja [Automação](automacao.md).

## Aparelhos confirmados

| Aparelho | Android / ROM | Root |
|---|---|---|
| Galaxy A03 Core (SM-A032M) | Android 13 Go (firmware oficial Samsung) | Magisk |
| Redmi Note 12 4G (23021RAAEG) | Android 13, MIUI 14 (oficial) | KernelSU |

Veja os detalhes e as ressalvas em [Aparelhos](dispositivos.md).

## Princípios de segurança

- **Nada é desinstalado:** o `appctl` usa `pm disable-user` / `pm enable`, sempre reversíveis.
- **Plano antes da ação:** `appctl` mostra a tabela e pede confirmação; `createswap` tem `--dry-run`.
- **Sem segredos no código:** nenhuma ferramenta lê, grava ou envia senhas, tokens, IMEI, serial, MAC ou IP.
- **Boot protegido:** nada é instalado no boot sem você pedir explicitamente (`--install-boot`).

Leia a página [Segurança](seguranca.md) para o racional completo.

!!! warning "Aviso"
    Você precisa de root. Mexer em apps de sistema, memória, boot e entrada de
    toque pode deixar o aparelho instável ou em **bootloop**. Tudo é feito **por
    sua conta e risco**. Faça backup e teste sempre com `--dry-run` / `-n`
    primeiro.
