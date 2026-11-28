<div align="center">

# 🧪 Headless Lab

**Transforme um Android antigo, com root, em um servidor headless de verdade.**

*Toolkit of safe, reversible tools (Termux + Magisk) to turn old rooted Android phones into headless servers.*

![Python](https://img.shields.io/badge/Python-3.9%2B-3776AB?logo=python&logoColor=white)
![Bash](https://img.shields.io/badge/Bash-5.x-4EAA25?logo=gnubash&logoColor=white)
![Android](https://img.shields.io/badge/Android-13%20Go-3DDC84?logo=android&logoColor=white)
![Termux](https://img.shields.io/badge/Termux-ready-000000?logo=termux&logoColor=white)
![Magisk](https://img.shields.io/badge/root-Magisk-00AF9C)
![License](https://img.shields.io/badge/license-MIT-blue)

</div>

---

Aquele celular parado na gaveta, com a tela quebrada ou só velho demais, ainda tem CPU, 2 GB de RAM, Wi-Fi e bateria própria (um no-break de graça). O **Headless Lab** é o conjunto de ferramentas que nasceu para manter um Galaxy A03 Core vivo como servidor SSH 24/7: menos RAM gasta com interface, swap/ZRAM sob controle, bateria monitorada e o touch fantasma de uma tela trincada desligado.

Tudo foi escrito com três regras: **mostrar antes de mexer**, **sempre dar um jeito de voltar atrás** e **nunca travar o boot**.

## ✨ Features

- 🧰 **7 ferramentas, zero dependência pesada:** Python + [`rich`](https://github.com/Textualize/rich) e Bash puro; roda no Termux, inclusive em ARM 32 bits.
- 🔐 **Root sem dor:** cada script tenta direto, depois `su -c` (Magisk) e depois `sudo`; você não precisa digitar `sudo` e recebe o motivo exato quando o root falha.
- ⌨️ **Controle pelas teclas extras do Termux:** a TUI do `appctl` funciona só com as setas, `HOME`/`END`, `PGUP`/`PGDN`, `TAB`, `ESC`, `/` e `-`.
- 💾 **Backup e desfazer:** o `appctl` grava um backup antes de cada lote de mudanças; o `createswap` desfaz o que fez se algo falhar no meio.
- 🛟 **Anti-bootloop:** o hook de boot do `createswap` espera o sistema subir, nunca sai com erro e tem uma chave de desligamento.
- 🧪 **`--dry-run` e `--json`:** simule antes de aplicar e use a saída em scripts e automações.

## 🧰 Ferramentas

| Comando | Para que serve | Root |
|---|---|:--:|
| [`appctl`](#appctl) | Central de apps e interface: TUI para desativar/reativar apps, perfis (servidor, headless), backups e reparo de barra de navegação, notificações, launcher e teclado | sim |
| [`createswap`](#createswap) | Gerenciador de **ZRAM** + **swapfile** com painel, simulação, rollback e hook de boot seguro | sim |
| [`battery`](#battery) | Monitor de bateria com barra, temperatura, saúde, ciclos, corrente com sinal e modo ao vivo | sim\* |
| [`touch-ctl`](#touch-ctl) | Liga/desliga o touchscreen de forma reversível (ótimo para tela com *ghost touch*) | sim |
| [`screen-state`](#screen-state--screen-toggle) | Diz se a tela está ligada (por código de saída, para automação) | sim |
| [`screen-toggle`](#screen-state--screen-toggle) | Liga, desliga ou alterna a tela lendo o estado antes | sim |
| [`user-list`](#user-list) | Mapa de UIDs → pacotes → processos → RAM | sim |

\* o `battery` mostra o que consegue sem root e completa com root.

## 📸 Screenshots

> As telas abaixo são **saídas reais dos programas**, geradas em um ambiente simulado (os dados são ilustrativos). Veja a seção [Trocando por prints reais](#trocando-por-prints-reais) para substituir por capturas do seu aparelho.

<!-- Para trocar por imagens reais:
     1) salve os prints em docs/img/ (appctl-apps.png, appctl-repair.png, createswap.png)
     2) apague o bloco ```text e coloque no lugar:  ![appctl](docs/img/appctl-apps.png)
-->

### `appctl`: apps por categoria, marcados com `→` e aplicados com `-`

```text
appctl Unisoc Lab  2 marcados
 1 Apps   2 Perfis   3 Reparar   4 Backups   5 Lab
[+] Facebook  0/2 desativados
[-] Google  3/8 desativados  2 marcados
  ● com.android.chrome                              seguro
  ○ →OFF com.android.vending                       cuidado
  ● com.google.android.apps.docs                    seguro
  ○ →OFF com.google.android.apps.maps               seguro
  ● com.google.android.apps.tachyon                 seguro
  ● com.google.android.gm                           seguro
  ○ com.google.android.videos                       seguro
  ● com.google.android.youtube                      seguro
╭─────────────────────────────────────────────────  6/16  ─╮
│ com.google.android.apps.maps  ativo  → DESATIVAR         │
│ Google • risco seguro • sistema                          │
│ Maps                                                     │
╰──────────────────────────────────────────────────────────╯
↑↓ move → marca - aplica / busca ? ajuda
```

### `appctl`: aba Reparar (barra de navegação, SystemUI, launcher, teclado...)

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
│ DESATIVADA (o processo ainda roda até o boot): sem       │
│ barras, notificações, botões e wallpaper. Ok se for modo │
│ mínimo; reative para ver a tela no AnyDesk.              │
╰──────────────────────────────────────────────────────────╯
↑↓ move → corrige - tudo r refaz
```

### `createswap --status`: painel de memória

```text
                         🧠 Memória RAM
╭──────────────────────┬───────────────────────────────────────╮
│ Total                │ 1.81 GB                               │
│ Em uso               │ █████████████████░░░░░░░░░░░░░ 58%    │
│ Disponível           │ 781 MB (42%)                          │
│ Livre / cache        │ 146 MB / 508 MB                       │
╰──────────────────────┴───────────────────────────────────────╯
                            📦 ZRAM
╭──────────────────────┬───────────────────────────────────────╮
│ Estado               │ ✅ Ativo                              │
│ Dispositivo          │ /dev/block/zram0                      │
│ Algoritmo            │ lz4                                   │
│ Suportados           │ lzo, lzo-rle, lz4, zstd               │
│ Tamanho              │ 1.00 GB                               │
│ Uso                  │ █████████░░░░░░░░░░░░░░░░░░░░░ 29%    │
│ Prioridade           │ -2                                    │
│ Dados → comprim.     │ 286 MB → 95 MB (3.0x)                 │
│ RAM consumida        │ 105 MB                                │
╰──────────────────────┴───────────────────────────────────────╯
                          💾 Swapfile
╭─────────────────────────────┬────────────────────────────────╮
│ Arquivo                     │ /data/swapfile                 │
│ Estado                      │ ❌ Não existe                  │
╰─────────────────────────────┴────────────────────────────────╯
                           🔧 Sistema
╭─────────────────────────────┬────────────────────────────────╮
│ swappiness                  │ 60                             │
│ /data       livre           │ 12.00 GB (50%)                 │
│ Swapfile máx.               │ 4.00 GB (40% livre)            │
│ Pressão memória             │ 1.5% (avg10)                   │
│ Boot hook                   │ não instalado                  │
│ Kernel                      │ 4.14.199                       │
╰─────────────────────────────┴────────────────────────────────╯
```

### Trocando por prints reais

1. Abra a ferramenta no Termux e tire o print.
2. **Antes de publicar, apague o que identifica você ou o aparelho:** número de série, IMEI, MAC, IP, nome da rede Wi-Fi, nome do aparelho/usuário e notificações.
3. Salve em `docs/img/` e troque o bloco `text` por `![descrição](docs/img/arquivo.png)`.

## 📦 Instalação

Requisitos: Android com **root (Magisk)**, [Termux](https://github.com/termux/termux-app) (versão do F-Droid/GitHub) e Python 3.9+.

```bash
# 1. dependências
pkg update && pkg install -y git python
pip install rich || pip install --break-system-packages rich

# 2. baixar e instalar (cria atalhos em $PREFIX/bin)
git clone https://github.com/Renato-dev1/headless-lab.git ~/headless-lab
cd ~/headless-lab && ./install.sh
```

Pronto: `appctl`, `createswap`, `battery`, `touch-ctl`, `screen-state`, `screen-toggle` e `user-list` passam a funcionar de qualquer pasta. Para remover: `./install.sh --uninstall`.

> Clone dentro do `~` do Termux, **não** em `~/storage` (o armazenamento compartilhado não permite executar scripts). Se mover a pasta depois, rode `./install.sh` de novo.

Opcional: TAB para o `createswap` (`pip install argcomplete` e depois `createswap --completion`).

## 🚀 Uso

### appctl

```bash
appctl                          # abre a TUI (setas: ↑↓ move, → marca, - aplica, / busca, TAB troca de aba, ? ajuda)
appctl --list                   # catálogo e estado de cada app
appctl --profiles               # perfis disponíveis
appctl --profile servidor-seguro -n   # só mostra o que seria feito
appctl --profile minimo         # headless: debloat + SystemUI desligada (pede confirmação extra)
appctl --profile ui             # volta SystemUI, launcher, wallpaper e teclado
appctl --repair                 # diagnostica e corrige barra de navegação, notificações, launcher, teclado...
appctl --disable youtube        # desativa por trecho do nome (se for único)
appctl --restore last           # desfaz o último lote
```

Perfis: `servidor`, `servidor-seguro` (recomendado), `minimo`, `leve`, `restaurar-leve`, `restaurar-interface` e `restaurar-tudo`. Pacotes críticos (settings, Magisk, Termux, provedores) ficam **bloqueados**, e o `appctl` recusa qualquer plano que deixe o aparelho sem teclado. Backups ficam em `~/.appctl/snapshots`.

### createswap

```bash
createswap                      # menu interativo com o painel
createswap --status             # só o painel
createswap --setup-zram 50%     # ZRAM com 50% da RAM (prioridade 100)
createswap --setup-swap 1G -n   # simula um swapfile de 1 GB (prioridade 10)
createswap --setup-zram 1G --setup-swap 2G --install-boot   # aplica e repete a cada boot
createswap --clear              # remove o swapfile (use --clear zram|all para o resto)
```

Regra de ouro: **ZRAM (prioridade 100) é usado primeiro; o swapfile (prioridade 10) só depois.** Antes de qualquer `swapoff` ele confere se há RAM livre suficiente, o swapfile respeita no máximo 40% do espaço livre do `/data` e há rollback se um passo falhar.

Hook de boot (Magisk): espera o sistema subir, registra erros em `/data/local/tmp/createswap-boot.log` e **sempre termina com `exit 0`**. Para pará-lo: `createswap --uninstall-boot` ou `touch /data/local/tmp/createswap.disable`.

### battery

```bash
battery                 # painel único
battery --watch 2       # atualiza a cada 2 s (Ctrl+C sai)
battery --json          # saída para scripts (com --watch, uma linha por leitura)
```

### touch-ctl

```bash
touch-ctl status        # touch ativo ou desativado?
touch-ctl off           # desativa o touchscreen (guarda o que precisa para voltar)
touch-ctl on            # reativa
touch-ctl off --name NOME   # se o seu touch não se chama "touchpanel"
```

Como funciona: acha o touchscreen pelo nome em `/sys/class/input`, registra major:minor, **testa** o `mknod` e só então remove o nó `/dev/input/eventN`; o Android percebe e para de ler o touch. O `on` recria o nó a partir do sysfs. Se o `off` falhar no meio, ele se restaura sozinho. Códigos de saída: `0` ok, `1` falha, `2` uso inválido, `3` sem root, `4` touch não encontrado.

### screen-state / screen-toggle

```bash
screen-state                 # "Tela Ligada" / "Tela Desligada" (exit 0 = ligada, 1 = desligada, 2 = não deu para ler)
screen-state -q && echo "acesa"      # use em scripts
screen-toggle                # alterna
screen-toggle --on           # liga só se estiver apagada
screen-toggle --off -q       # apaga só se estiver acesa, em silêncio
```

Usa `KEYCODE_WAKEUP`/`KEYCODE_SLEEP` (idempotentes) em vez do botão power e confirma o resultado relendo o estado.

### user-list

```bash
user-list                    # todos os UIDs com pacotes, processos e RAM
user-list -3 --sort mem      # só apps instalados por você, os mais pesados primeiro
user-list -d                 # só UIDs com pacotes desativados
user-list -f termux --json   # filtro + JSON
```

## 🛡️ Como a segurança é tratada

- **Nada é desinstalado:** o `appctl` usa `pm disable-user` e `pm enable`, sempre reversíveis.
- **Plano antes da ação:** `appctl` mostra a tabela e pede confirmação (confirmação extra para itens perigosos); `createswap` tem `--dry-run`.
- **Sem segredos no código:** nenhuma ferramenta lê, grava ou envia senhas, tokens, IMEI, serial, MAC ou IP.
- **Boot protegido:** nenhuma ferramenta instala algo no boot sem você pedir (`--install-boot`).

## ✅ Testado em

| Aparelho | Android | Root | Terminal |
|---|---|---|---|
| Galaxy A03 Core (SM-A032M, ARM 32 bits, 2 GB RAM) | 13 Go | Magisk | Termux + Python 3 + `rich` |

Funciona em outros aparelhos Android com root? Provavelmente, mas o **catálogo de apps do `appctl` é específico de Samsung/Google Go** e o nome do touchscreen do `touch-ctl` pode mudar (`--name`). Relatos são bem-vindos nas *issues*.

## ⚠️ Aviso (leia antes de usar)

- **Você precisa de root.** Mexer em apps de sistema, memória, boot e entrada de toque pode deixar o aparelho instável ou em **bootloop**. Tudo é feito **por sua conta e risco**.
- **Faça backup** dos seus dados e tenha um jeito de recuperar o aparelho (recovery, ADB, acesso SSH funcionando) antes de testar.
- Teste sempre com `--dry-run` / `-n` primeiro. Desativar launcher, SystemUI ou teclado pode deixar o aparelho **sem interface**; o `appctl --profile ui` e o `appctl --repair` existem para isso, mas dependem de você ter acesso por SSH ou terminal.
- Depois do `touch-ctl off`, o aparelho só responde por teclado físico/SSH até o `touch-ctl on` (ou, normalmente, até reiniciar).
- Este projeto **não é afiliado nem endossado** por Samsung, Google, Unisoc, Termux ou Magisk. As marcas pertencem aos seus donos.
- Software fornecido "como está", sem garantias (veja a [licença](LICENSE)).

## 🤝 Contribuindo

Issues e PRs são bem-vindos, principalmente relatos de outros aparelhos. **Ao colar logs ou prints, remova serial, IMEI, MAC, IP, nome da rede e do aparelho.** Rode `bash -n` nos scripts Bash e `python3 -m py_compile` nos Python antes de abrir um PR.

## 📄 Licença

[MIT](LICENSE)
