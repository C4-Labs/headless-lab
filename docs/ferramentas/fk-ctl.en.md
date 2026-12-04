# fk-ctl

Custom Termux identity: changes **only the displayed names** of user, group and hostname (`renato@a03core` instead of `u0_a123@localhost`), using a small `LD_PRELOAD` library (`libfk`, in C).

!!! success "What stays real"
    uid/gid, home, shell and **all kernel information** (`uname -r`, `uname -a`, fastfetch). E.g. `Kernel 4.14.199-27418755-abA032MUBS6CY7` shows exactly what the device reports.

## Getting started

```bash
pkg install clang           # compiler (once)
fk-ctl install              # builds, installs and enables in ~/.bashrc / ~/.zshrc
fk-ctl set user renato
fk-ctl set host a03core
fk-ctl test                 # checks what is in effect
```

Open a new session (or `exec $SHELL`). Names change **without rebuilding**: the lib re-reads the file within ~1 s.

## Commands

| Command | What it does |
|---|---|
| `fk-ctl install` | builds `libfk`, creates the config and enables it for new sessions |
| `fk-ctl set KEY [value]` | sets a name (no value = back to real) |
| `fk-ctl status` | lib, config, on/off, the session's `LD_PRELOAD` |
| `fk-ctl test [--root]` | shows user, host and kernel with the lib loaded (`--root` via `su`) |
| `fk-ctl off` / `on` | disable/re-enable for new sessions without uninstalling |
| `fk-ctl uninstall [--purge]` | removes the lib and shell block (`--purge` deletes the config) |

## Configuration

`~/.config/fk/fk.conf`:

| Key | Effect |
|---|---|
| `user`, `group` | name of the Termux user/group (the app uid) |
| `host` | hostname (`hostname`, `uname -n`) |
| `root_user`, `root_group` | name shown for uid/gid 0 (empty = real `root`) |
| `uid.N`, `gid.N` | name for any uid/gid (e.g. `uid.2000=shell`) |

Names accept letters, digits, `.`, `_` and `-`.

## Root and `LD_PRELOAD`

- The lib is **added to** Termux’s `LD_PRELOAD` (`libtermux-exec.so`): it never replaces it.
- As root, `su` often clears the environment. Test with `fk-ctl test --root`; for a root shell with the lib: `su -c 'LD_PRELOAD=$PREFIX/lib/libfk.so FK_CONF=$HOME/.config/fk/fk.conf sh'` (adjust the paths).
- Disable for one session: `FK_DISABLE=1 command`.

## Limits

Only affects dynamic programs that use libc (`getpwuid`, `uname`, etc.). Static binaries and direct reads of `/etc/passwd` or `/proc/sys/kernel/hostname` show the real name. Termux’s `sshd` only sees the names if started with the lib in its environment.
