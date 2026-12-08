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

## Riscos e segurança

Uma lib injetada roda dentro de **todo** programa do Termux, então a `libfk` é feita para falhar em silêncio e ser fácil de desligar:

- **Compilar = testar.** `fk-ctl build`/`install` compilam e rodam um autoteste em processo separado (26 verificações: nomes, `*_r`, threads, `fork`, kernel real, `FK_DISABLE`...). Só se passar é gravado o selo `libfk.ok` e o bloco no `~/.bashrc` só liga com selo válido e mais novo que a lib.
- **Soma, não substitui** o `LD_PRELOAD` (o `termux-exec` continua).
- **Todos os Androids.** Funções que a libc antiga não tem (`getpwnam_r` etc., antes do Android 9) são emuladas; nunca chama ponteiro nulo.
- **Saídas de emergência:** `FK_DISABLE=1 bash` (uma sessão), `fk-ctl off` (todas, em ~1 s), sessão *Failsafe* do Termux, `fk-ctl uninstall`.
- Compilar precisa do `clang`. Sem ele, `fk-ctl build` explica o que falta.

```bash
fk-ctl doctor         # diagnostica: lib, selo, bloco, LD_PRELOAD, restos da v1
fk-ctl doctor --fix   # conserta (faz backup em ~/.config/fk/backup)
fk-ctl build          # só compila e testa, sem ligar
```

!!! tip "Erro no Android 8.1 (J7 Prime e similares)"
    Versões antigas faziam `export LD_PRELOAD=$HOME/libfk.so`, o que **derruba o termux-exec** e quebra `#!/usr/bin/env`. Rode `fk-ctl doctor --fix`, depois `fk-ctl install`.

## Limites

Só afeta programas dinâmicos que usam a libc (`getpwuid`, `uname` etc.). Binários estáticos e leituras diretas de `/etc/passwd` ou `/proc/sys/kernel/hostname` mostram o nome real. O `sshd` do Termux só vê os nomes se iniciado com a lib no ambiente.
