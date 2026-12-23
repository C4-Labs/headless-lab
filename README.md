<div align="center">

<img src="docs/img/banner.png" alt="Headless Lab: Android antigo → servidor headless" width="720">

<br>

<img src="docs/img/terminal-demo.svg" alt="Demonstração animada: appctl, createswap, repair e battery no terminal do Termux" width="720">

<br>

<a href="README.md"><img alt="Português" src="https://img.shields.io/badge/🇧🇷_Português-selecionado-3DDC84?style=for-the-badge"></a>
<a href="README.en.md"><img alt="English" src="https://img.shields.io/badge/🇺🇸_English-read_in-555555?style=for-the-badge"></a>
<a href="README.es.md"><img alt="Español" src="https://img.shields.io/badge/🌎_Español-leer_en-555555?style=for-the-badge"></a>

<br>

### Transforme um Android antigo, com root, em um servidor headless de verdade.

*Safe, reversible tools (Termux + Magisk or KernelSU) to give old phones a second life as 24/7 SSH servers.*

[![Python](https://img.shields.io/badge/Python-3.9%2B-3776AB?logo=python&logoColor=white)](#-instalação)
[![Bash](https://img.shields.io/badge/Bash-5.x-4EAA25?logo=gnubash&logoColor=white)](#-instalação)
[![Android](https://img.shields.io/badge/Android-13%20(Go%20%C2%B7%20MIUI%2014)-3DDC84?logo=android&logoColor=white)](#-testado-em)
[![Termux](https://img.shields.io/badge/Termux-ready-000000?logo=termux&logoColor=white)](https://github.com/termux/termux-app)
[![Magisk](https://img.shields.io/badge/root-Magisk-00AF9C)](https://github.com/topjohnwu/Magisk)
[![KernelSU](https://img.shields.io/badge/root-KernelSU-F57C00)](https://github.com/tiann/KernelSU)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue)](LICENSE)
[![Stars](https://img.shields.io/github/stars/C4-Labs/headless-lab?style=flat&logo=github)](https://github.com/C4-Labs/headless-lab/stargazers)
[![Último commit](https://img.shields.io/github/last-commit/C4-Labs/headless-lab)](https://github.com/C4-Labs/headless-lab/commits)

[**Demo**](#-demo) · [**Instalação**](#-instalação) · [**Ferramentas**](#-ferramentas) · [**Perfis**](#-perfis-do-appctl) · [**Segurança**](#%EF%B8%8F-modelo-de-segurança) · [**FAQ**](#-faq-e-solução-de-problemas) · [**Documentação**](#-documentação)

</div>

---

## ⚡ Em 30 segundos

| | |
|---|---|
| **O que é** | 11 ferramentas de linha de comando (Python + Bash) para Android com root (**Magisk** ou **KernelSU**) rodando no Termux |
| **Para quê** | deixar um celular velho como servidor SSH 24/7 gastando o mínimo de RAM e bateria |
| **Como é seguro** | mostra o plano antes, faz backup, desfaz sozinho se algo falhar e nunca trava o boot |
| **Como começar** | baixe o pacote da [release](https://github.com/C4-Labs/headless-lab/releases/latest) ou `git clone` + `./install.sh` (veja a [instalação](#-instalação)) |
| **Testado em** | Galaxy A03 Core (Android 13 Go, Magisk) e **Redmi Note 12 (MIUI 14, Android 13, KernelSU)**, veja [Testado em](#-testado-em) |
| **Idiomas** | mensagens em português e inglês (`--lang en` ou `HL_LANG=en`) |

## 🎬 Demo

<p align="center">
  <img src="docs/img/appctl-demo.gif" alt="appctl em ação: navegando pelas categorias e marcando apps para desativar" width="520">
</p>

<p align="center"><sub>O <code>appctl</code> no Galaxy A03 Core, controlado só pelas teclas extras do Termux (gravação real, acelerada).</sub></p>

## 💡 Por que existe

Aquele celular parado na gaveta, com a tela quebrada ou só velho demais, ainda tem CPU, 2 GB de RAM, Wi-Fi e uma bateria que funciona como no-break de graça. O **Headless Lab** nasceu para manter um **Galaxy A03 Core** vivo como servidor SSH 24/7: menos RAM gasta com interface, swap/ZRAM sob controle, bateria monitorada e o *ghost touch* de uma tela trincada desligado.

Todas as ferramentas seguem três regras:

| | Regra | Na prática |
|---|---|---|
| 👀 | **Mostrar antes de mexer** | plano na tela, `--dry-run` e confirmação antes de qualquer mudança |
| ↩️ | **Sempre dar um jeito de voltar atrás** | backup, desfazer, rollback automático |
| 🛟 | **Nunca travar o boot** | hook de boot que espera o sistema e sempre termina com `exit 0` |

### Sem e com o Headless Lab

| Tarefa | À mão | Com o Headless Lab |
|---|---|---|
| Desativar dezenas de apps | decorar nomes de pacote e rodar `pm disable-user` um por um, sem saber o que é crítico | `appctl`: lista por categoria, risco em cada item, pacotes críticos bloqueados |
| Voltar atrás | lembrar o que foi desativado | backup automático e `appctl --restore last` |
| Criar swap | `dd`, `mkswap`, `swapon`, prioridade e `swappiness` de cabeça | `createswap`: painel, plano, trava de RAM e rollback |
| Sumiu a barra de navegação | adivinhar qual serviço você matou | `appctl --repair` diagnostica e corrige |
| Tela trincada com *ghost touch* | trocar a tela | `touch-ctl off` (e `on` para voltar) |

## 📸 Screenshots

> [!NOTE]
> `appctl`, `createswap` e `battery`: capturas **reais** de um Galaxy A03 Core (Android 13 Go) no Termux. As do `touch-ctl`, do instalador e do `screen-*` foram geradas em **ambiente simulado** com o código real das ferramentas (valores ilustrativos).

### `appctl`: apps por categoria, marcados com <kbd>→</kbd> e aplicados com <kbd>-</kbd>

<p align="center">
  <img src="docs/img/appctl-apps.png" alt="appctl: lista de apps por categoria" width="46%">
  &nbsp;
  <img src="docs/img/appctl-marcados.png" alt="appctl: apps marcados para desativar" width="46%">
</p>

Apps desativados aparecem riscados, os marcados mostram `-OFF`, e o painel de baixo explica o pacote e o risco (`seguro`, `cuidado`, `PERIGO`).

### `createswap`: painel de memória e menu interativo

<p align="center">
  <img src="docs/img/createswap-painel.png" alt="createswap: painel de RAM, ZRAM, swapfile e menu" width="55%">
</p>

### `battery`: bateria com barra, temperatura, saúde e corrente

<p align="center">
  <img src="docs/img/battery.png" alt="battery: painel de bateria" width="50%">
</p>

### `touch-ctl`: painel interativo com bloqueio por área

<p align="center">
  <img src="docs/img/touch-ctl-painel.png" alt="touch-ctl panel: estado do touch, da tela e da carga, com o menu" width="46%">
  &nbsp;
  <img src="docs/img/touch-ctl-areas.png" alt="touch-ctl panel: aba Áreas com o mapa proporcional da tela" width="46%">
</p>

<p align="center">
  <img src="docs/img/touch-ctl-areas.gif" alt="Editando uma área: setas, coordenadas em % e ESC para cancelar" width="60%">
</p>

<p align="center"><sub>Editar a área: <kbd>Enter</kbd> edita, <kbd>c</kbd> digita as coordenadas em %, <kbd>Enter</kbd> salva e <kbd>ESC</kbd> cancela. O mapa segue a proporção do painel do touch, mas é uma prévia aproximada.</sub></p>

<p align="center">
  <img src="docs/img/touch-ctl-detalhes.png" alt="touch-ctl panel: aba Detalhes" width="46%">
  &nbsp;
  <img src="docs/img/touch-ctl-status.png" alt="touch-ctl status" width="46%">
</p>

### Instalação pela release e `screen-state` / `screen-toggle`

<p align="center">
  <img src="docs/img/instalar-release.png" alt="Instalação pela release e troca de idioma" width="46%">
  &nbsp;
  <img src="docs/img/screen-state.png" alt="screen-state e screen-toggle" width="46%">
</p>

<details>
<summary><b>appctl: aba Reparar</b> (saída ilustrativa gerada em ambiente simulado)</summary>

```text
appctl Unisoc Lab
 1 Apps   2 Perfis   3 Reparar   4 Backups   5 Lab
  ⚠ SystemUI (barras e notificações)            corrigível
  ⚠ Google Play Services (push)                 corrigível
  ✔ Configuração inicial
  ✔ Botões de navegação
  ✔ Launcher (tela inicial)
  ℹ Wallpaper
  ✔ Teclado
╭─────────────────────────────────────────────────  1/11  ─╮
│ SystemUI (barras e notificações)                         │
│ → corrige: reativa a SystemUI (volta barras, botões e    │
│ wallpaper)                                               │
╰──────────────────────────────────────────────────────────╯
↑↓ move → corrige - tudo r refaz
```

</details>

## ✨ Features

- 🧰 **11 ferramentas, dependência mínima:** Python + [`rich`](https://github.com/Textualize/rich) e Bash puro, inclusive em ARM 32 bits.
- 🔐 **Root sem dor (Magisk ou KernelSU):** cada script tenta direto, depois `su -c` (Magisk, KernelSU ou APatch) e depois `sudo`. Você não digita `sudo` e, quando o root falha, recebe o motivo exato e a dica certa para o seu app de root.
- ⌨️ **Feito para o teclado do Termux:** a TUI do `appctl` funciona só com as setas, <kbd>HOME</kbd>/<kbd>END</kbd>, <kbd>PGUP</kbd>/<kbd>PGDN</kbd>, <kbd>TAB</kbd>, <kbd>ESC</kbd>, <kbd>/</kbd> e <kbd>-</kbd>.
- 💾 **Backup e desfazer:** o `appctl` grava um backup antes de cada lote; o `createswap` desfaz o que fez se algo falhar no meio.
- 🧪 **`--dry-run` e `--json`:** simule antes de aplicar e use a saída em scripts e automações.
- 🩹 **Reparo de interface:** barra de navegação, notificações, launcher, teclado e wallpaper sumiram? O `appctl --repair` acha a causa e corrige.

## 🚀 Início rápido

```bash
pkg update && pkg install -y git python
pip install rich || pip install --break-system-packages rich
git clone https://github.com/C4-Labs/headless-lab.git ~/headless-lab
cd ~/headless-lab && ./install.sh

appctl                  # abre a TUI de apps
createswap --status     # painel de RAM / ZRAM / swapfile
battery --watch 2       # bateria ao vivo
```

## 📦 Instalação

**Requisitos:** Android com **root (Magisk ou KernelSU)**, [Termux](https://github.com/termux/termux-app) (versão F-Droid/GitHub) e Python 3.9+.

> [!NOTE]
> **Magisk e KernelSU funcionam do mesmo jeito**: as ferramentas só precisam de `su`. Depois de instalar, libere o Termux no app de root (*Magisk → Superuser* ou *KernelSU Manager → Superusuário*) e confirme com `su -c id`. O `hl-env` detecta qual root você usa (inclusive APatch, que ainda não foi testado).

1. Instale as dependências:
   ```bash
   pkg update && pkg install -y git python
   pip install rich || pip install --break-system-packages rich
   ```
2. Baixe e instale (cria atalhos em `$PREFIX/bin`):
   ```bash
   git clone https://github.com/C4-Labs/headless-lab.git ~/headless-lab
   cd ~/headless-lab && ./install.sh
   ```
3. Para remover: `./install.sh --uninstall`.

**Sem clonar o repositório** (só as ferramentas, sem a documentação): baixe o pacote da [última release](https://github.com/C4-Labs/headless-lab/releases/latest):

```bash
pkg install -y python curl tar
curl -L https://github.com/C4-Labs/headless-lab/releases/latest/download/headless-lab.tar.gz | tar xz
cd headless-lab && ./install.sh
```

O pacote tem só `bin/`, `install.sh` e `LICENSE` (também em `.zip`, e cada ferramenta solta, com `SHA256SUMS`).

**Idioma:** as mensagens saem em português por padrão. Para inglês use `--lang en` (ex.: `touch-ctl status --lang en`) ou `export HL_LANG=en`.

> [!TIP]
> Clone dentro do `~` do Termux, **não** em `~/storage` (o armazenamento compartilhado não executa scripts). Se já existir um arquivo com o mesmo nome em `$PREFIX/bin`, o instalador **não sobrescreve**: apague o antigo e rode de novo.

Opcional: TAB para o `createswap` com `createswap --completion` (instruções impressas na tela).

## 🧰 Ferramentas

| Comando | Para que serve | Root |
|---|---|:--:|
| [`appctl`](#appctl) | Central de apps e interface: TUI, perfis (servidor, headless), backups e reparo de UI | sim |
| [`createswap`](#createswap) | **ZRAM** + **swapfile** com painel, simulação, rollback e hook de boot seguro | sim |
| [`battery`](#battery) | Monitor de bateria: barra, temperatura, saúde, ciclos, corrente com sinal e modo ao vivo | sim\* |
| [`touch-ctl`](#touch-ctl) | Liga/desliga o touchscreen de forma reversível (ótimo contra *ghost touch*) | sim |
| [`screen-state`](#screen-state--screen-toggle) | Diz se a tela está ligada, por código de saída | sim |
| [`screen-toggle`](#screen-state--screen-toggle) | Liga, desliga ou alterna a tela lendo o estado antes | sim |
| [`user-list`](#user-list) | Mapa de UIDs → pacotes → processos → RAM | sim |
| [`labpulse`](#labpulse) | Telemetria no Discord: painel ao vivo, alertas e painel web local | não |
| [`fk-ctl`](#fk-ctl) | Nomes personalizados de usuário/host (`renato@a03core`) com kernel real | não |
| [`hl-diag`](docs/ferramentas/hl-diag.pt.md) | Relatório do aparelho sem dados pessoais, para portar catálogo e bateria a um modelo novo | sim* |
| [`hl-env`](docs/ferramentas/hl-env.pt.md) | Detecta Android, arquitetura, root (Magisk, KernelSU, APatch) e termux-exec; base do instalador | não |

\* o `battery` mostra o que consegue sem root e completa com root.

### appctl

<details open>
<summary>Comandos e teclas</summary>

```bash
appctl                                  # TUI (↑↓ move, → marca, - aplica, / busca, TAB aba, ? ajuda)
appctl --list                           # catálogo e estado de cada app
appctl --profiles                       # perfis disponíveis
appctl --profile servidor-seguro -n     # só mostra o que seria feito
appctl --profile minimo                 # headless: debloat + SystemUI desligada (confirmação extra)
appctl --profile ui                     # volta SystemUI, launcher, wallpaper e teclado
appctl --repair                         # diagnostica e corrige a interface
appctl --disable youtube                # desativa por trecho do nome (se for único)
appctl --restore last                   # desfaz o último lote
```

| Tecla | Ação |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> · <kbd>PGUP</kbd> <kbd>PGDN</kbd> · <kbd>HOME</kbd> <kbd>END</kbd> | mover |
| <kbd>→</kbd> | marcar o item, abrir a categoria ou executar |
| <kbd>←</kbd> | voltar / recolher |
| <kbd>-</kbd> | aplicar os marcados (ou corrigir tudo, na aba Reparar) |
| <kbd>/</kbd> | buscar |
| <kbd>d</kbd> · <kbd>e</kbd> · <kbd>x</kbd> | marcar para desativar · ativar · limpar a marca |
| <kbd>TAB</kbd> · <kbd>1</kbd>-<kbd>5</kbd> | trocar de aba (Apps, Perfis, Reparar, Backups, Lab) |
| <kbd>u</kbd> · <kbd>r</kbd> | desfazer o último lote · recarregar |
| <kbd>ESC</kbd> · <kbd>q</kbd> | sair |

Pacotes críticos (settings, Magisk, Termux, provedores) ficam **bloqueados**, e o `appctl` recusa qualquer plano que deixe o aparelho sem teclado. Backups em `~/.appctl/snapshots`.

</details>

### createswap

<details>
<summary>Comandos</summary>

```bash
createswap                      # menu interativo com o painel
createswap --status             # só o painel
createswap --setup-zram 50%     # ZRAM com 50% da RAM (prioridade 100)
createswap --setup-swap 1G -n   # simula um swapfile de 1 GB (prioridade 10)
createswap --setup-zram 1G --setup-swap 2G --install-boot   # aplica e repete a cada boot
createswap --clear              # remove o swapfile (use --clear zram|all para o resto)
```

**Hook de boot (Magisk e KernelSU):** fica em `/data/adb/service.d/99-createswap.sh`, roda em segundo plano, espera o sistema subir **e o Termux ficar acessível** (até 10 min; o armazenamento do Termux só abre depois do primeiro desbloqueio), registra tudo em `/data/local/tmp/createswap-boot.log` e **sempre termina com `exit 0`**. Para pará-lo: `createswap --uninstall-boot` ou `touch /data/local/tmp/createswap.disable`.

</details>

### battery

<details>
<summary>Comandos</summary>

```bash
battery                 # painel único
battery --watch 2       # atualiza a cada 2 s (Ctrl+C sai)
battery --json          # saída para scripts
```

</details>

### touch-ctl

<details>
<summary>Comandos e como funciona</summary>

<p align="center"><img src="docs/img/touch-ctl-areas.gif" alt="touch-ctl: editando uma área bloqueada" width="55%"></p>

```bash
touch-ctl panel         # painel interativo (setas/Enter/TAB/ESC): status, áreas, detalhes, log
touch-ctl -v            # tudo: tela/sleep, carga, driver, IRQ, quem abre o nó, áreas
touch-ctl -v --json > info.json   # o mesmo em JSON (funciona com redirecionamento)
touch-ctl status        # touch ativo ou desativado? (saída 0 = ativo)
touch-ctl off           # desativa o touchscreen
touch-ctl on            # reativa (com as áreas bloqueadas, se houver)
touch-ctl test 15       # desativa por 15 s e volta sozinho (teste seguro)
touch-ctl area preset foto   # bloqueia só a região trincada (ghost touch localizado)
touch-ctl area learn --save  # aprende onde estão os toques fantasma
touch-ctl repair        # recria o nó /dev/input se o Android perdeu o touch
touch-ctl off --name NOME    # se o seu touch não se chama "touchpanel"
```

**Como funciona (2.0).** `off` não apaga mais o nó `/dev/input/eventN`: um daemon root pega o touchscreen com `EVIOCGRAB` e descarta os toques. `on` mata o daemon e o kernel solta o touch na hora; se o daemon morrer, o touch **volta** (o lado seguro). O método antigo continua em `--method node`, corrigido (o nó é recriado legível para o Android abri-lo). O bloqueio por área filtra os toques e repassa o resto por um touch virtual (`/dev/uinput`); só entra em ação depois de confirmar que o Android abriu o touch virtual. Os valores das áreas são em % do painel (0–100), então não dependem da resolução.

**Segurança:** segure **Vol+ e Vol-** por 3 s para soltar o touch · `touch /data/local/tmp/touch-ctl.disable` derruba o daemon · `touch-ctl boot on` religa só o *filtro de área* no boot (nunca o bloqueio total). Códigos de saída: `0` ok, `1` falha, `2` uso inválido, `3` sem root, `4` touch não encontrado.

> [!WARNING]
> Se você está usando as teclas extras do Termux **na tela do celular**, use `touch-ctl test` (volta sozinho): sem touch você não aperta mais nada. O `off` sem tempo é para quem está por SSH.

</details>

### screen-state / screen-toggle

<details>
<summary>Comandos</summary>

```bash
screen-state                 # "Tela Ligada" / "Tela Desligada" (exit 0 = ligada, 1 = desligada, 2 = não deu para ler)
screen-state -q && echo "acesa"      # use em scripts
screen-toggle                # alterna
screen-toggle --on           # liga só se estiver apagada
screen-toggle --off -q       # apaga só se estiver acesa, em silêncio
screen-toggle --unlock        # liga e tira a tela de bloqueio (sem PIN/senha)
screen-toggle --brightness 80 # brilho 0-255, auto, min, max
screen-state --wait-on -t 10  # espera a tela ligar
screen-state --watch          # acompanha as mudanças de estado
screen-state -j               # JSON: app em foco, bateria, bloqueio...
```

Usa `KEYCODE_WAKEUP`/`KEYCODE_SLEEP` (idempotentes) em vez do botão power e confirma o resultado relendo o estado.

</details>

### user-list

<details>
<summary>Comandos</summary>

```bash
user-list                    # todos os UIDs com pacotes, processos e RAM
user-list -3 --sort mem      # só apps instalados por você, os mais pesados primeiro
user-list -d                 # só UIDs com pacotes desativados
user-list -f termux --json   # filtro + JSON
```

</details>

### labpulse

Telemetria do aparelho no Discord, via webhook, feita para o aparelho fraco (só biblioteca padrão). Uma única mensagem é editada a cada ciclo, com alertas, lembretes e painel web local (link somente leitura via Tailscale). Substitui o antigo `webbat`.

<details>
<summary>Comandos</summary>

```bash
labpulse setup               # assistente (webhook do Discord)
labpulse test                # valida e envia mensagem de teste
labpulse daemon              # painel ao vivo + alertas + painel web
labpulse show --json         # telemetria no terminal
labpulse link                # links do painel web
```

Guia completo na [documentação](https://c4labs.fefeh.fun/ferramentas/labpulse/).

</details>

### fk-ctl

Troca só os **nomes** exibidos de usuário, grupo e hostname via `LD_PRELOAD` (`libfk`, em C); uid, home, shell e o kernel (`uname -r`, fastfetch) continuam reais. Soma-se à `libtermux-exec`, sem substituí-la.

```bash
fk-ctl install && fk-ctl set host a03core && fk-ctl test
```

## 📋 Perfis do `appctl`

Um perfil é uma lista pronta de mudanças. **Simule sempre primeiro** com `-n`.

| Perfil | O que faz | Quando usar |
|---|---|---|
| `servidor-seguro` ⭐ | desativa apps de Facebook, Google, Samsung e terceiros do catálogo, **sem** mexer em interface nem teclado | o padrão para servidor |
| `minimo` (alias `headless`) | `servidor-seguro` + desliga a SystemUI | só SSH, sem tela (confirmação extra) |
| `servidor` | todas as categorias de apps, **inclusive launcher e teclado**, menos a SystemUI (o antigo *ultra-debloat*) | só se você sabe o que faz |
| `leve` | a lista do antigo `desativar-apps` | debloat leve |
| `restaurar-leve` | reativa a lista do antigo `ativar-apps` | desfazer o `leve` |
| `restaurar-interface` (alias `ui`) | reativa SystemUI, launcher, wallpaper e teclado | voltou a tela sem barras |
| `restaurar-tudo` | reativa tudo do catálogo | começar do zero |

## 🧠 Como a memória é organizada

```mermaid
flowchart LR
    APP[Apps e serviços] --> RAM[(RAM)]
    RAM -- "falta de memória" --> Z["ZRAM<br/>comprime na própria RAM<br/>prioridade 100 (usado primeiro)"]
    Z -- "encheu" --> S["swapfile em /data<br/>prioridade 10 (só depois)"]
    S -. "teto: 40% do espaço livre" .-> D[(/data)]
```

O `createswap` confere a RAM livre (mínimo de 15%) antes de qualquer `swapoff`, respeita o teto de 40% do `/data` e desfaz tudo se um passo falhar.

## 🛡️ Modelo de segurança

Fluxo comum às ferramentas (cada uma usa a parte que faz sentido):

```mermaid
flowchart LR
    A[Comando ou TUI] --> B[Descobre o root<br/>direto → su → sudo]
    B --> C[Lê o estado atual]
    C --> D[Monta o plano]
    D --> E{Confirma?}
    E -- "não ou dry-run" --> F[Nada muda]
    E -- sim --> G[Backup]
    G --> H[Aplica]
    H --> I{Deu certo?}
    I -- sim --> J[Pronto]
    I -- não --> K[Rollback]
```

| Ferramenta | Proteção |
|---|---|
| `appctl` | usa `pm disable-user`/`pm enable` (nada é desinstalado); bloqueia pacotes críticos; recusa deixar o aparelho sem teclado; backup antes de cada lote; 3 confirmações para itens perigosos |
| `createswap` | `--dry-run`; trava de RAM livre antes de `swapoff`; teto de 40% do `/data`; rollback; hook de boot que espera o sistema e o Termux, com log e `exit 0` |
| `touch-ctl` | o touch volta sozinho se o daemon cair; teste com tempo (`test`); Vol+ e Vol- soltam o touch |
| `screen-*` | idempotentes e confirmam o resultado relendo o estado |

Nenhuma ferramenta lê, grava ou envia senhas, tokens, IMEI, serial, MAC ou IP, e nada é instalado no boot sem você pedir (`--install-boot`).

## ✅ Testado em

| Aparelho | Android / ROM | Root | Terminal | Estado |
|---|---|---|---|---|
| Galaxy A03 Core (SM-A032M, ARM 32 bits, 2 GB RAM) | Android 13 Go, firmware oficial Samsung (One UI Core) | Magisk | Termux + Python 3 + `rich` | ✅ **Validado**: todas as ferramentas |
| **Redmi Note 12 4G** (23021RAAEG, Snapdragon 685, ≈5,5 GB RAM) | **Android 13, MIUI 14** (ROM oficial Xiaomi) | **KernelSU** | Termux + Python 3 + `rich` | ✅ **Validado**: suíte de testes 140/140 e ferramentas no aparelho |
| **Galaxy J7 Prime** (SM-G610M) | Android 8.1, Havoc OS | Magisk · suíte 140/140 e testes práticos; sem ZRAM no kernel |

**Redmi Note 12 (MIUI 14, KernelSU).** A suíte de testes (`tests/run.sh`, 140 verificações) passou inteira no próprio aparelho, e `battery`, `screen-state`, `user-list`, `touch-ctl status` e `createswap` foram conferidos com o hardware real (o touchscreen foi achado sozinho e o `createswap` criou e ativou um swapfile de 4 GB). O **hook de boot do `createswap` foi confirmado num reinício real no KernelSU**: ZRAM, swapfile e swappiness foram reaplicados sozinhos. Um ponto segue aberto: o **catálogo do `appctl` ainda não conhece os apps da MIUI**, só os de Google e Samsung.

Funciona em outros aparelhos? Provavelmente, mas o **catálogo de apps do `appctl` é focado em Samsung/Google Go** (a MIUI ainda não está catalogada) e o nome do touchscreen do `touch-ctl` pode mudar (`--name`). **Testou em outro aparelho?** Rode o [`hl-diag`](docs/ferramentas/hl-diag.pt.md) e abra uma [issue de relato de aparelho](https://github.com/C4-Labs/headless-lab/issues/new/choose), sem serial, IMEI, MAC, IP nem nome de rede.


## ❓ FAQ e solução de problemas

<details>
<summary><b>Preciso de root?</b></summary>

Sim, para quase tudo. O `battery` mostra o básico sem root, mas as outras ferramentas dependem de root (`su`), via Magisk ou KernelSU.

</details>

<details>
<summary><b>Apareceu "Biblioteca 'rich' não encontrada"</b></summary>

Instale com `pip install rich` (ou `pip install --break-system-packages rich` em versões novas do Termux).

</details>

<details>
<summary><b>Apareceu um aviso de root negado</b></summary>

Libere o Termux no app de root: no **Magisk**, em *Superuser*; no **KernelSU Manager**, em *Superusuário*. Teste com `su -c id` (deve mostrar `uid=0(root)`). A dica que a ferramenta imprime já aponta o app certo.

</details>

<details>
<summary><b>Funciona com KernelSU? E em Xiaomi (MIUI)?</b></summary>

Sim. As ferramentas só precisam de `su`, e o KernelSU entrega isso. O suporte foi confirmado num **Redmi Note 12 com MIUI 14 (Android 13) e KernelSU**: a suíte de testes passou 140/140 no aparelho e as ferramentas rodaram nele. Libere o Termux em *KernelSU Manager → Superusuário* e teste com `su -c id`. Uma ressalva: o catálogo do `appctl` ainda não conhece os apps da MIUI (veja [Testado em](#-testado-em)).

</details>

<details>
<summary><b>O swap não voltou depois de reiniciar (hook de boot)</b></summary>

Leia o log: `su -c 'tail -20 /data/local/tmp/createswap-boot.log'`. Se aparecer "sistema não pronto ou arquivos ausentes", o Termux ainda estava bloqueado quando o hook rodou: com a criptografia do Android, os dados do Termux só abrem depois do primeiro desbloqueio. O hook atual espera até 10 minutos por isso. Atualize o repositório, rode `createswap --install-boot` de novo e confira com `cat /proc/swaps`. Para desligar o hook: `createswap --uninstall-boot`.

</details>

<details>
<summary><b>Como volto tudo ao normal?</b></summary>

- Apps: `appctl --profile restaurar-tudo` (ou `appctl --restore last`).
- Interface sumiu: `appctl --profile ui` e `appctl --repair`.
- Swap/ZRAM: `createswap --clear all` e `createswap --uninstall-boot`.
- Touch: `touch-ctl on` (ou reinicie o aparelho).

</details>

<details>
<summary><b>O aparelho ficou sem barra, notificações ou wallpaper. E agora?</b></summary>

Quase sempre é a SystemUI desativada (`com.android.systemui`) ou o launcher. Rode `appctl --repair` por SSH: ele diagnostica e corrige.

</details>

<details>
<summary><b>O <code>install.sh</code> não criou o atalho de algum comando</b></summary>

Já existe um arquivo comum com esse nome em `$PREFIX/bin` (de versões antigas). O instalador não sobrescreve: apague o antigo e rode `./install.sh` de novo.

</details>

<details>
<summary><b>Posso mexer no repositório pelo VS Code?</b></summary>

Pode, mas o repositório no GitHub e o seu aparelho são cópias separadas. As mudanças só chegam ao aparelho com `git pull`, e como os comandos rodam como root, **leia o diff antes de puxar**: `git fetch && git diff HEAD..origin/master`.

</details>

## 🗺️ Roadmap

- [x] `appctl`, `createswap`, `battery`, `touch-ctl`, `screen-state`, `screen-toggle`, `user-list` e `labpulse`
- [x] Instalador com atalhos e desinstalação
- [x] README em inglês
- [x] Bloquear só uma região do touch (útil para *ghost touch* localizado) — `touch-ctl area`
- [x] Painel interativo do touch — `touch-ctl panel`
- [x] Mensagens das ferramentas em inglês (`--lang en`)
- [x] Release com pacote enxuto (`.tar.gz`/`.zip`) e `SHA256SUMS`
- [x] Suporte ao KernelSU, confirmado num Redmi Note 12 (MIUI 14, Android 13)
- [ ] Relatos de outros aparelhos

## ⚠️ Aviso (leia antes de usar)

> [!CAUTION]
> **Você precisa de root.** Mexer em apps de sistema, memória, boot e entrada de toque pode deixar o aparelho instável ou em **bootloop**. Tudo é feito **por sua conta e risco**.

- **Faça backup** dos seus dados e tenha um jeito de recuperar o aparelho (recovery, ADB, SSH funcionando) antes de testar.
- Teste sempre com `--dry-run` / `-n` primeiro. Desativar launcher, SystemUI ou teclado pode deixar o aparelho **sem interface**; o `appctl --profile ui` e o `appctl --repair` existem para isso, mas dependem de você ter acesso por SSH ou terminal.
- Este projeto **não é afiliado nem endossado** por Samsung, Xiaomi, Google, Unisoc, Termux, Magisk ou KernelSU. As marcas pertencem aos seus donos.
- Software fornecido "como está", sem garantias (veja a [licença](LICENSE)).

## 📚 Documentação

A documentação completa, com guias passo a passo, fica no site: **[c4labs.fefeh.fun](https://c4labs.fefeh.fun)**. O essencial também está aqui, para consulta rápida:

| Quero... | Comando |
|---|---|
| Ver e desativar apps pela TUI | `appctl` |
| Simular um perfil sem mudar nada | `appctl --profile servidor-seguro -n` |
| Deixar o aparelho no modo headless | `appctl --profile minimo` |
| Recuperar barra, notificações e launcher | `appctl --repair` ou `appctl --profile ui` |
| Desfazer o último lote de mudanças | `appctl --restore last` |
| Ver RAM, ZRAM e swapfile | `createswap --status` |
| Criar ZRAM + swapfile e manter no boot | `createswap --setup-zram 1G --setup-swap 2G --install-boot` |
| Parar o hook de boot | `createswap --uninstall-boot` |
| Acompanhar a bateria | `battery --watch 2` |
| Desligar o touch (ghost touch) | `touch-ctl off` · volta com `touch-ctl on` |
| Saber se a tela está acesa (em scripts) | `screen-state -q && echo acesa` |
| Apagar ou acender a tela | `screen-toggle --off` · `screen-toggle --on` |
| Ver quem usa a RAM, por UID | `user-list -3 --sort mem` |
| Ver qual root foi detectado e o que fazer | `hl-env root-hint` |

**Códigos de saída do `appctl`:** `0` ok · `1` erro · `2` sem root · `3` plano recusado por segurança · `5` cancelado · `64` uso inválido.

**Arquivos que as ferramentas criam:** `~/.appctl/snapshots/` (backups do `appctl`), `/data/local/tmp/createswap-boot.log` (log do boot), `/data/local/tmp/createswap.disable` (chave que desliga o hook), `/data/adb/service.d/99-createswap.sh` (o hook, só com `--install-boot`).

## 🤝 Contribuindo

Issues e PRs são bem-vindos, principalmente relatos de outros aparelhos. **Ao colar logs ou prints, remova serial, IMEI, MAC, IP, nome da rede e do aparelho.** Teste sempre com `--dry-run` / `-n` no seu aparelho antes de abrir um PR; veja o [CONTRIBUTING](CONTRIBUTING.md).

## 📄 Licença e créditos

[MIT](LICENSE). Criado por [Renato](https://github.com/Renato-dev1) · [C4-Labs](https://github.com/C4-Labs).

<div align="center">

⭐ Se o projeto te ajudou a dar uma segunda vida a um celular, deixe uma estrela.

</div>
