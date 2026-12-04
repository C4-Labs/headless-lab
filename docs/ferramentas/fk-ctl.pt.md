# fk-ctl

Identidade personalizada do Termux: troca **só os nomes** exibidos de usuário, grupo e hostname (`renato@a03core` em vez de `u0_a123@localhost`), com uma lib `LD_PRELOAD` pequena (`libfk`, em C).

!!! success "O que continua real"
    uid/gid, home, shell e **todas as informações do kernel** (`uname -r`, `uname -a`, fastfetch). Ex.: `Kernel 4.14.199-27418755-abA032MUBS6CY7` aparece como o aparelho informa.

## Começando

```bash
pkg install clang           # compilador (uma vez)
fk-ctl install              # compila, instala e liga no ~/.bashrc / ~/.zshrc
fk-ctl set user renato
fk-ctl set host a03core
fk-ctl test                 # confere o que está valendo
```

Abra uma nova sessão (ou `exec $SHELL`). Os nomes mudam **sem recompilar**: a lib relê o arquivo em ~1 s.

## Comandos

| Comando | O que faz |
|---|---|
| `fk-ctl install` | compila a `libfk`, cria a config e liga nas novas sessões |
| `fk-ctl set CHAVE [valor]` | define um nome (sem valor = volta ao real) |
| `fk-ctl status` | lib, config, ligada/desligada, `LD_PRELOAD` da sessão |
| `fk-ctl test [--root]` | mostra usuário, host e kernel com a lib carregada (`--root` via `su`) |
| `fk-ctl off` / `on` | desliga/religa nas novas sessões sem desinstalar |
| `fk-ctl uninstall [--purge]` | remove lib e bloco do shell (`--purge` apaga a config) |

## Configuração

`~/.config/fk/fk.conf`:

| Chave | Efeito |
|---|---|
| `user`, `group` | nome do usuário/grupo do Termux (o uid do app) |
| `host` | hostname (`hostname`, `uname -n`) |
| `root_user`, `root_group` | nome exibido para o uid/gid 0 (vazio = `root` real) |
| `uid.N`, `gid.N` | nome para um uid/gid qualquer (ex.: `uid.2000=shell`) |

Nomes aceitam letras, números, `.`, `_` e `-`.

## Root e `LD_PRELOAD`

- A lib **soma-se** ao `LD_PRELOAD` do Termux (`libtermux-exec.so`): nunca o substitui.
- Como root, `su` costuma limpar o ambiente. Teste com `fk-ctl test --root`; para uma shell root com a lib: `su -c 'LD_PRELOAD=$PREFIX/lib/libfk.so FK_CONF=$HOME/.config/fk/fk.conf sh'` (ajuste os caminhos).
- Desligar uma sessão: `FK_DISABLE=1 comando`.

## Limites

Só afeta programas dinâmicos que usam a libc (`getpwuid`, `uname` etc.). Binários estáticos e leituras diretas de `/etc/passwd` ou `/proc/sys/kernel/hostname` mostram o nome real. O `sshd` do Termux só vê os nomes se iniciado com a lib no ambiente.
