# Tools — overview

Headless Lab has **10 commands** covering five areas: app management, memory,
hardware (screen and touch), observability and identity. All follow the same safety
patterns.

## Quick map

| Command | Area | Language | One-liner |
|---|---|:--:|---|
| [`appctl`](appctl.md) | Apps | Python | TUI to disable/enable apps, profiles, backups and SystemUI/launcher/keyboard repair |
| [`createswap`](createswap.md) | Memory | Python | Manage ZRAM + swapfile with panel, dry-run, rollback and boot hook |
| [`battery`](battery.md) | Hardware | Python | Battery monitor: level, temp, health, cycles, current, live mode |
| [`touch-ctl`](touch-ctl.md) | Hardware | Python | Disable/enable the touchscreen (`EVIOCGRAB` daemon), interactive panel and per-area blocking |
| [`screen-state`](tela.md) | Hardware | Bash | Report screen on/off (exit code for scripts) |
| [`screen-toggle`](tela.md) | Hardware | Bash | Turn screen on/off/toggle using `KEYCODE_WAKEUP`/`SLEEP` |
| [`user-list`](user-list.md) | Observability | Python | UID → packages → processes → RAM map, with filters and JSON |
| [`labpulse`](labpulse.md) | Observability | Python | Discord telemetry (live panel, alerts) and a local web panel |
| [`fk-ctl`](fk-ctl.md) | Identity | C + Python | Custom user/host names (LD_PRELOAD), real kernel |
| [`hl-diag`](hl-diag.md) | Portability | Bash | Device report with no personal data (to port catalog and battery) |
| [`hl-env`](hl-env.md) | Portability | Bash | Detects Android, architecture, root and termux-exec; base of the installer |

## Common patterns

### Automatic root elevation

All tools try, in this order:

1. run directly if already root (`id -u == 0`);
2. `su -c` (Magisk, KernelSU or APatch);
3. `sudo`.

You **do not** need to type `sudo`. If all fail, the tool prints the exact
reason of each attempt (e.g. `su: denied; sudo: not found`) and what to do
(for example, `Open KernelSU Manager > Superuser and grant Termux`; the hint changes with the detected root).

### `--dry-run` / `-n`

Simulate before applying. Available in `appctl` (profiles and `--disable`) and
`createswap` (any `--setup-*`). Output shows exactly what would change.

### `--json`

Structured output for scripts. Available in `battery`, `user-list`, and in
`createswap` (for the status panel). See [Automation](../automacao.md) for
ready-made recipes.

### Exit codes

Almost all follow this convention:

| Code | Meaning |
|---|---|
| `0` | success |
| `1` | operational failure (couldn't fulfill the request) |
| `2` | couldn't read state / no root where needed |
| `3` | no root (`touch-ctl`) |
| `4` | hardware not found (`touch-ctl`) |
| `64` | invalid usage (bad argument) |

Use in scripts:

```bash
if screen-state -q; then
    echo "on — turning off"
    screen-toggle --off -q
fi
```

### Reversibility

- `appctl` uses `pm disable-user` / `pm enable` — **never uninstalls**.
- `createswap` rolls back each step if a later one fails.
- `touch-ctl` uses an `EVIOCGRAB` daemon: if it dies the touch comes back by itself (Vol+ and Vol- for 3 s also release it).
- `screen-toggle` re-reads state and confirms the change (idempotent).

## Which to use first?

- **First time on a device:** `createswap --status` to see RAM, then
  `appctl --profiles` to understand profiles.
- **Production server:** `appctl --profile servidor-seguro`, then
  `createswap --setup-zram 1G --install-boot`.
- **Cracked screen with ghost touch:** `touch-ctl off` (after ensuring SSH access).
- **24/7 monitoring:** `battery --watch 5` in a `tmux`, or `--json` in an alert script.

## Version

Every tool answers `--version` (and the Python ones also `-V`).
`labpulse`, `screen-state`, `screen-toggle` and `touch-ctl` print their own version;
the others print the package version, as in `appctl (headless-lab 1.2.1)`.

Continue to each tool's page via the side menu.
