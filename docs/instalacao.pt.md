# Instalação

## Pré-requisitos

| Requisito | Por quê | Como obter |
|---|---|---|
| **Android com root (Magisk ou KernelSU)** | As ferramentas mexem em `pm`, `dumpsys`, `input`, `sysfs` e `/dev/input` — tudo que exige root | [magisk.me](https://magisk.me/), [kernelsu.org](https://kernelsu.org/) ou canais oficiais |
| **Termux** | Shell onde os comandos rodam | [F-Droid](https://f-droid.org/packages/com.termux/) ou [GitHub releases](https://github.com/termux/termux-app/releases) — **não use a versão da Play Store** (obsoleta) |
| **Python 3.9+** | Roda `appctl`, `battery`, `createswap`, `user-list` | `pkg install python` |
| **`rich`** | Biblioteca de TUI/coloração usada pelos scripts Python | Instalada automaticamente pelo `install.sh` |
| **Root concedido ao Termux** | Sem isso, `su -c` falha e você recebe "sem root" | Magisk → Superuser, ou KernelSU Manager → Superusuário: libere o Termux |

## Passo a passo

```bash
# 1. dependências base
pkg update && pkg install -y git python

# 2. biblioteca rich (o install.sh tenta, mas faça manual para garantir)
pip install rich || pip install --break-system-packages rich

# 3. baixar e instalar (cria symlinks em $PREFIX/bin)
git clone https://github.com/C4-Labs/headless-lab.git ~/headless-lab
cd ~/headless-lab && ./install.sh
```

Saída esperada do passo 3:

```text
[+] appctl
[+] battery
[+] createswap
[+] screen-state
[+] screen-toggle
[+] touch-ctl
[+] user-list
[+] 7 comandos instalados em /data/data/com.termux/files/usr/bin
[*] teste:  appctl --help   |   battery   |   createswap --status
```

## O instalador

O `install.sh` detecta o aparelho (Android, arquitetura, root, `termux-exec`), instala o que falta, cria os comandos e confere cada um **sem `LD_PRELOAD`**. Como o Android não tem `/usr/bin/env`, cada comando é criado chamando o interpretador pelo caminho absoluto.

| Opção | Efeito |
|---|---|
| `-y`, `--yes` | aceita os padrões seguros, sem perguntas |
| `-n`, `--dry-run` | mostra o que faria |
| `--mode link\|copy` | `link` (padrão): usa esta pasta; `copy`: copia para `$PREFIX/share/headless-lab` |
| `--fklib ask\|now\|later\|skip` | o que fazer com a libfk |
| `--doctor` / `--update` / `--uninstall` | conferir, atualizar, remover |

**libfk:** antes de perguntar, o instalador explica o que ela faz e os riscos, e oferece *compilar agora*, *deixar pra depois* (mostra o comando exato, `fk-ctl install`) ou *não*. Sem terminal interativo, nada é compilado.

## Instalar pela release (sem clonar)

Se você quer só as ferramentas, sem a documentação nem o histórico do Git:

```bash
pkg install -y python curl tar
curl -L https://github.com/C4-Labs/headless-lab/releases/latest/download/headless-lab.tar.gz | tar xz
cd headless-lab && ./install.sh
```

O pacote tem apenas `bin/`, `src/`, `install.sh` e `LICENSE`. Também há um `.zip`, cada ferramenta solta e um `SHA256SUMS` (`sha256sum -c SHA256SUMS`). Veja todas em [Releases](https://github.com/C4-Labs/headless-lab/releases).

<div markdown="1" style="text-align:center">
![Instalação pela release no Termux](img/instalar-release.png){ width="70%" }
</div>

*Captura simulada com o instalador real.*

## Idioma

As mensagens saem em português por padrão. Para inglês, use `--lang en` em qualquer ferramenta (`battery --lang en`, `touch-ctl status --lang en`) ou defina `export HL_LANG=en` no `~/.bashrc`.

## Verificação pós-instalação

```bash
# root funciona?
su -c id
# deve imprimir: uid=0(root) gid=0(root) groups=0(root)

# ferramentas no PATH?
command -v appctl createswap battery touch-ctl screen-state screen-toggle user-list

# versão de cada ferramenta (todas aceitam --version ou -V)
for t in appctl battery createswap fk-ctl hl-diag hl-env labpulse screen-state screen-toggle touch-ctl user-list; do $t --version; done

# smoke test de cada uma (não altera nada)
appctl --list
createswap --status
battery
touch-ctl status
screen-state
user-list --top 5
```

Se `su -c id` pedir permissão no Magisk e você recusar por engano, abra
**Magisk → Superuser → Termux** e conceda acesso. No KernelSU, libere o Termux
antes, em **KernelSU Manager → Superusuário**. Sem isso, todas as ferramentas
que precisam de root vão reportar "sem root" com o motivo exato.

## Onde os arquivos ficam

| Caminho | O quê |
|---|---|
| `~/headless-lab/` | Clone do repositório (fonte dos scripts) |
| `$PREFIX/bin/<cmd>` | Symlinks para `~/headless-lab/bin/<cmd>` |
| `~/.appctl/snapshots/` | Backups do `appctl` antes de cada lote |
| `/data/local/tmp/createswap-boot.log` | Log do hook de boot do `createswap` |
| `/data/local/tmp/touch-ctl.state` | Estado do `touch-ctl` para restauração |
| `/data/local/tmp/createswap.disable` | Arquivo-flag que desativa o hook de boot |

## Desinstalação

```bash
cd ~/headless-lab && ./install.sh --uninstall
# remove os comandos de $PREFIX/bin
```

Para limpar completamente:

```bash
# cuidado: apaga backups e estado
rm -rf ~/.appctl
rm -f /data/local/tmp/touch-ctl.state /data/local/tmp/createswap*.disable /data/local/tmp/createswap-boot.log

# desfaz swap/ZRAM se ainda estiverem ativos
createswap --clear all

# remove o hook de boot (Magisk ou KernelSU), se tiver sido instalado
createswap --uninstall-boot

# por fim, apaga o clone
rm -rf ~/headless-lab
```

## Atualização

```bash
cd ~/headless-lab
git pull
./install.sh   # recria os symlinks (idempotente)
```

Se você moveu a pasta `~/headless-lab` para outro lugar, os symlinks quebram.
Rode `./install.sh` de novo da nova localização para recriá-los.

## Opcional: autocompletion do `createswap`

```bash
pip install argcomplete
createswap --completion
# siga as instruções impressas (ativa o argcomplete no seu shell)
```

Depois, TAB completa subcomandos, tamanhos (`1G`, `50%`) e flags.

## Troubleshooting da instalação

| Sintoma | Causa provável | Solução |
|---|---|---|
| `python3 não encontrado` | Python não instalado | `pkg install python` |
| `rich ausente` | `pip` falhou (restrição PEP 668) | `pip install --break-system-packages rich` |
| `pasta bin/ não encontrada` | Você rodou `install.sh` fora do clone | `cd ~/headless-lab && ./install.sh` |
| `não parece ser o Termux` | Rodando em PC/outro shell | Funciona, mas ajuste `INSTALL_BIN` |
| comandos somem após reiniciar | Symlinks apontam para `~/storage` | Mova o clone para `~/` e reinstale |

!!! info "Por que não usar a Play Store para o Termux"
    A versão do Termux na Play Store está obsoleta e quebra com Android 12+ em
    razão das mudanças na política de execução em segundo plano. Use sempre a do
    F-Droid ou a APK das releases do GitHub.
