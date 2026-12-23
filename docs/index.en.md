---
template: landing.html
title: Headless Lab
description: Toolkit to turn old rooted Android phones into headless servers.
hide:
  - navigation
  - toc
---

# 🧪 Headless Lab

**Turn an old, rooted Android phone into a real headless server.**

<p style="font-size: 1.1em; opacity: 0.85;">
A toolkit of safe, reversible tools (Termux + Magisk or KernelSU) to keep old Android
phones running as 24/7 SSH servers — less RAM wasted on UI, swap/ZRAM under
control, battery monitored, and the ghost touch of a cracked screen disabled.
</p>

[:octicons-arrow-right-24: Start with installation](instalacao.md){ .md-button .md-button--primary }
[:octicons-tools-24: See the tools](ferramentas/index.md){ .md-button }
[:octicons-shield-check-24: Read the security model](seguranca.md){ .md-button }

---

## Why it exists

That old phone sitting in a drawer — broken screen or just too old — still has
a CPU, 2 GB of RAM, Wi-Fi and its own battery (a free UPS). **Headless Lab**
was born to keep a Galaxy A03 Core alive as a 24/7 SSH server.

Everything is written with three rules:

1. **show before touching** — every plan is displayed and confirmed before applying;
2. **always provide a way back** — automatic backups and native rollback;
3. **never break the boot** — boot hooks exit `0` and have a kill switch.

## The 11 tools

| Command | What it does | Root |
|---|---|:--:|
| [`appctl`](ferramentas/appctl.md) | TUI to disable/enable apps, apply profiles, back up and repair SystemUI, launcher, keyboard | yes |
| [`createswap`](ferramentas/createswap.md) | ZRAM + swapfile manager with status panel, dry-run, rollback and safe boot hook | yes |
| [`battery`](ferramentas/battery.md) | Battery monitor with bar, temperature, health, cycles, signed current and live mode | yes\* |
| [`touch-ctl`](ferramentas/touch-ctl.md) | Reversibly disable/enable the touchscreen (great for *ghost touch*) | yes |
| [`screen-state`](ferramentas/tela.md) | Reports whether the screen is on (via exit code, for automation) | yes |
| [`screen-toggle`](ferramentas/tela.md) | Turn the screen on/off/toggle, reading state first | yes |
| [`user-list`](ferramentas/user-list.md) | UID → packages → processes → RAM map | yes |
| [`labpulse`](ferramentas/labpulse.md) | Battery, temperature and resource telemetry to Discord, with alerts and a web panel | no |
| [`fk-ctl`](ferramentas/fk-ctl.md) | Custom user/host names (real kernel preserved) | no |
| [`hl-diag`](ferramentas/hl-diag.md) | Device report with no personal data, to port the catalog and battery to a new model | yes\* |
| [`hl-env`](ferramentas/hl-env.md) | Detects Android, architecture, root and termux-exec; base of the installer | no |

\* `battery` and `hl-diag` show what they can without root and fill in the rest with root.

## Quick start

```bash
# requirements: rooted Android (Magisk or KernelSU), Termux, Python 3.9+
pkg update && pkg install -y git python
pip install rich || pip install --break-system-packages rich

git clone https://github.com/C4-Labs/headless-lab.git ~/headless-lab
cd ~/headless-lab && ./install.sh

# quick smoke test
appctl --help
createswap --status
battery
```

For details see [Installation](instalacao.md). For cron + `--json` recipes see
[Automation](automacao.md).

## Confirmed devices

| Device | Android / ROM | Root |
|---|---|---|
| Galaxy A03 Core (SM-A032M) | Android 13 Go (official Samsung firmware) | Magisk |
| Redmi Note 12 4G (23021RAAEG) | Android 13, MIUI 14 (official) | KernelSU |

See the details and caveats in [Devices](dispositivos.md).

## Security principles

- **Nothing is uninstalled:** `appctl` uses `pm disable-user` / `pm enable` — always reversible.
- **Plan before action:** `appctl` shows a table and asks for confirmation; `createswap` has `--dry-run`.
- **No secrets in code:** no tool reads, writes or sends passwords, tokens, IMEI, serial, MAC or IP.
- **Boot protected:** nothing is installed to the boot unless you explicitly ask (`--install-boot`).

Read the [Security](seguranca.md) page for the full rationale.

!!! warning "Warning"
    You need root. Touching system apps, memory, boot and input devices can
    make the device unstable or **bootloop**. Everything is done **at your own
    risk**. Make backups and always test with `--dry-run` / `-n` first.
