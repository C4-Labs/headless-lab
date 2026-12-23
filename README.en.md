<div align="center">

<img src="docs/img/banner.png" alt="Headless Lab: old Android → headless server" width="720">

<br>

<img src="docs/img/terminal-demo.svg" alt="Animated demo: appctl, createswap, repair and battery in the Termux terminal" width="720">

<br>

<a href="README.md"><img alt="Português" src="https://img.shields.io/badge/🇧🇷_Português-ler_em-555555?style=for-the-badge"></a>
<a href="README.en.md"><img alt="English" src="https://img.shields.io/badge/🇺🇸_English-selected-3DDC84?style=for-the-badge"></a>
<a href="README.es.md"><img alt="Español" src="https://img.shields.io/badge/🌎_Español-leer_en-555555?style=for-the-badge"></a>

<br>

### Turn an old rooted Android phone into a real headless server.

*Safe, reversible tools (Termux + Magisk or KernelSU) to give old phones a second life as 24/7 SSH servers.*

[![Python](https://img.shields.io/badge/Python-3.9%2B-3776AB?logo=python&logoColor=white)](#-installation)
[![Bash](https://img.shields.io/badge/Bash-5.x-4EAA25?logo=gnubash&logoColor=white)](#-installation)
[![Android](https://img.shields.io/badge/Android-13%20(Go%20%C2%B7%20MIUI%2014)-3DDC84?logo=android&logoColor=white)](#-tested-on)
[![Termux](https://img.shields.io/badge/Termux-ready-000000?logo=termux&logoColor=white)](https://github.com/termux/termux-app)
[![Magisk](https://img.shields.io/badge/root-Magisk-00AF9C)](https://github.com/topjohnwu/Magisk)
[![KernelSU](https://img.shields.io/badge/root-KernelSU-F57C00)](https://github.com/tiann/KernelSU)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue)](LICENSE)
[![Stars](https://img.shields.io/github/stars/C4-Labs/headless-lab?style=flat&logo=github)](https://github.com/C4-Labs/headless-lab/stargazers)
[![Last commit](https://img.shields.io/github/last-commit/C4-Labs/headless-lab)](https://github.com/C4-Labs/headless-lab/commits)

[**Demo**](#-demo) · [**Installation**](#-installation) · [**Tools**](#-tools) · [**Profiles**](#-appctl-profiles) · [**Security**](#%EF%B8%8F-security-model) · [**FAQ**](#-faq-and-troubleshooting) · [**Docs**](#-documentation)

</div>

---

> 🇧🇷 The tools print their messages in Brazilian Portuguese (the project's original language). Commands, flags and this documentation are in English here.

## ⚡ In 30 seconds

| | |
|---|---|
| **What it is** | 11 command-line tools (Python + Bash) for rooted Android phones (**Magisk** or **KernelSU**) running Termux |
| **What for** | turning an old phone into a 24/7 SSH server that uses as little RAM and battery as possible |
| **Why it is safe** | shows the plan first, makes a backup, rolls back by itself if something fails and never blocks the boot |
| **Getting started** | grab the package from the [release](https://github.com/C4-Labs/headless-lab/releases/latest) or `git clone` + `./install.sh` (see [installation](#-installation)) |
| **Tested on** | Galaxy A03 Core (Android 13 Go, Magisk) and **Redmi Note 12 (MIUI 14, Android 13, KernelSU)**, see [Tested on](#-tested-on) |
| **Languages** | messages in Portuguese and English (`--lang en` or `HL_LANG=en`) |

## 🎬 Demo

<p align="center">
  <img src="docs/img/appctl-demo.gif" alt="appctl in action: browsing categories and marking apps to disable" width="520">
</p>

<p align="center"><sub><code>appctl</code> on a Galaxy A03 Core, driven only by the Termux extra-keys row (real recording, sped up).</sub></p>

## 💡 Why it exists

That phone in the drawer, with a cracked screen or just too old, still has a CPU, 2 GB of RAM, Wi-Fi and a battery that works as a free UPS. **Headless Lab** was built to keep a **Samsung Galaxy A03 Core** alive as a 24/7 SSH server: less RAM wasted on the UI, swap/ZRAM under control, battery monitored and the *ghost touch* of a cracked screen switched off.

Every tool follows three rules:

| | Rule | In practice |
|---|---|---|
| 👀 | **Show before touching** | a plan on screen, `--dry-run` and a confirmation before any change |
| ↩️ | **Always keep a way back** | backups, undo, automatic rollback |
| 🛟 | **Never block the boot** | the boot hook waits for the system and always ends with `exit 0` |

### Without and with Headless Lab

| Task | By hand | With Headless Lab |
|---|---|---|
| Disabling dozens of apps | memorize package names and run `pm disable-user` one by one, with no idea what is critical | `appctl`: list by category, risk on every item, critical packages blocked |
| Going back | remember what you disabled | automatic backup and `appctl --restore last` |
| Creating swap | `dd`, `mkswap`, `swapon`, priority and `swappiness` from memory | `createswap`: panel, plan, RAM guard and rollback |
| Navigation bar disappeared | guess which service you killed | `appctl --repair` diagnoses and fixes it |
| Cracked screen with *ghost touch* | replace the screen | `touch-ctl off` (and `on` to come back) |

## 📸 Screenshots

> [!NOTE]
> `appctl`, `createswap` and `battery`: **real** captures from a Galaxy A03 Core (Android 13 Go) in Termux. The `touch-ctl`, installer and `screen-*` ones were generated in a **simulated environment** running the tools' real code (illustrative values).

### `appctl`: apps by category, marked with <kbd>→</kbd> and applied with <kbd>-</kbd>

<p align="center">
  <img src="docs/img/appctl-apps.png" alt="appctl: app list by category" width="46%">
  &nbsp;
  <img src="docs/img/appctl-marcados.png" alt="appctl: apps marked for disabling" width="46%">
</p>

Disabled apps appear struck through, marked ones show `-OFF`, and the panel below explains the package and its risk (`seguro` = safe, `cuidado` = careful, `PERIGO` = danger).

### `createswap`: memory panel and interactive menu

<p align="center">
  <img src="docs/img/createswap-painel.png" alt="createswap: RAM, ZRAM, swapfile panel and menu" width="55%">
</p>

### `battery`: battery with bar, temperature, health and current

<p align="center">
  <img src="docs/img/battery.png" alt="battery: battery panel" width="50%">
</p>

### `touch-ctl`: interactive panel with per-area blocking

<p align="center">
  <img src="docs/img/touch-ctl-painel.en.png" alt="touch-ctl panel: touch, screen and charge state, with the menu" width="46%">
  &nbsp;
  <img src="docs/img/touch-ctl-areas.en.png" alt="touch-ctl panel: Areas tab with the proportional screen map" width="46%">
</p>

<p align="center">
  <img src="docs/img/touch-ctl-areas.en.gif" alt="Editing an area: arrows, coordinates in % and ESC to cancel" width="60%">
</p>

<p align="center"><sub>Editing the area: <kbd>Enter</kbd> edits, <kbd>c</kbd> types the coordinates in %, <kbd>Enter</kbd> saves and <kbd>ESC</kbd> cancels. The map follows the touch panel's aspect ratio but is an approximate preview.</sub></p>

<p align="center">
  <img src="docs/img/touch-ctl-detalhes.en.png" alt="touch-ctl panel: Details tab" width="46%">
  &nbsp;
  <img src="docs/img/touch-ctl-status.en.png" alt="touch-ctl status" width="46%">
</p>

### Install from the release and `screen-state` / `screen-toggle`

<p align="center">
  <img src="docs/img/instalar-release.en.png" alt="Installing from the release and switching language" width="46%">
  &nbsp;
  <img src="docs/img/screen-state.en.png" alt="screen-state and screen-toggle" width="46%">
</p>

<details>
<summary><b>appctl: Repair tab</b> (illustrative output generated in a simulated environment)</summary>

```text
appctl Unisoc Lab
 1 Apps   2 Profiles   3 Repair   4 Backups   5 Lab
  ⚠ SystemUI (bars and notifications)           fixable
  ⚠ Google Play Services (push)                 fixable
  ✔ Initial setup
  ✔ Navigation buttons
  ✔ Launcher (home screen)
  ℹ Wallpaper
  ✔ Keyboard
╭─────────────────────────────────────────────────  1/11  ─╮
│ SystemUI (bars and notifications)                        │
│ → fix: re-enables SystemUI (brings back bars, buttons    │
│ and wallpaper)                                           │
╰──────────────────────────────────────────────────────────╯
↑↓ move → fix - all r redo
```

</details>

## ✨ Features

- 🧰 **11 tools, minimal dependencies:** Python + [`rich`](https://github.com/Textualize/rich) and plain Bash, even on 32-bit ARM.
- 🔐 **Painless root (Magisk or KernelSU):** each script tries directly, then `su -c` (Magisk, KernelSU or APatch), then `sudo`. You never type `sudo`, and when root fails you get the exact reason and the right hint for your root app.
- ⌨️ **Built for the Termux keyboard:** the `appctl` TUI works with just the arrows, <kbd>HOME</kbd>/<kbd>END</kbd>, <kbd>PGUP</kbd>/<kbd>PGDN</kbd>, <kbd>TAB</kbd>, <kbd>ESC</kbd>, <kbd>/</kbd> and <kbd>-</kbd>.
- 💾 **Backup and undo:** `appctl` writes a backup before every batch; `createswap` rolls back what it did if something fails midway.
- 🧪 **`--dry-run` and `--json`:** simulate before applying and feed the output to scripts and automation.
- 🩹 **UI repair:** navigation bar, notifications, launcher, keyboard or wallpaper gone? `appctl --repair` finds the cause and fixes it.

## 🚀 Quick start

```bash
pkg update && pkg install -y git python
pip install rich || pip install --break-system-packages rich
git clone https://github.com/C4-Labs/headless-lab.git ~/headless-lab
cd ~/headless-lab && ./install.sh

appctl                  # opens the apps TUI
createswap --status     # RAM / ZRAM / swapfile panel
battery --watch 2       # live battery
```

## 📦 Installation

**Requirements:** an Android phone with **root (Magisk or KernelSU)**, [Termux](https://github.com/termux/termux-app) (F-Droid/GitHub build) and Python 3.9+.

> [!NOTE]
> **Magisk and KernelSU work the same way**: the tools only need `su`. After installing, grant Termux in your root app (*Magisk → Superuser* or *KernelSU Manager → Superuser*) and confirm with `su -c id`. `hl-env` detects which root you use (including APatch, which is not tested yet).

1. Install the dependencies:
   ```bash
   pkg update && pkg install -y git python
   pip install rich || pip install --break-system-packages rich
   ```
2. Download and install (creates shortcuts in `$PREFIX/bin`):
   ```bash
   git clone https://github.com/C4-Labs/headless-lab.git ~/headless-lab
   cd ~/headless-lab && ./install.sh
   ```
3. To remove: `./install.sh --uninstall`.

**Without cloning the repository** (tools only, no documentation): download the package from the [latest release](https://github.com/C4-Labs/headless-lab/releases/latest):

```bash
pkg install -y python curl tar
curl -L https://github.com/C4-Labs/headless-lab/releases/latest/download/headless-lab.tar.gz | tar xz
cd headless-lab && ./install.sh
```

The package contains only `bin/`, `install.sh` and `LICENSE` (also as `.zip`, with each tool attached on its own and a `SHA256SUMS` file).

**Language:** messages are in Portuguese by default. For English use `--lang en` (e.g. `touch-ctl status --lang en`) or `export HL_LANG=en`.

> [!TIP]
> Clone inside Termux's `~`, **not** in `~/storage` (shared storage cannot execute scripts). If a file with the same name already exists in `$PREFIX/bin`, the installer **will not overwrite it**: delete the old one and run it again.

Optional: TAB completion for `createswap` with `createswap --completion` (instructions are printed on screen).

## 🧰 Tools

| Command | What it does | Root |
|---|---|:--:|
| [`appctl`](#appctl) | Apps and UI hub: TUI, profiles (server, headless), backups and UI repair | yes |
| [`createswap`](#createswap) | **ZRAM** + **swapfile** with a panel, dry-run, rollback and a safe boot hook | yes |
| [`battery`](#battery) | Battery monitor: bar, temperature, health, cycles, signed current and live mode | yes\* |
| [`touch-ctl`](#touch-ctl) | Reversibly turns the touchscreen on/off (great against *ghost touch*) | yes |
| [`screen-state`](#screen-state--screen-toggle) | Tells you whether the screen is on, through its exit code | yes |
| [`screen-toggle`](#screen-state--screen-toggle) | Turns the screen on, off or toggles it, reading the state first | yes |
| [`user-list`](#user-list) | Map of UIDs → packages → processes → RAM | yes |
| [`labpulse`](#labpulse) | Discord telemetry: live panel, alerts and a local web panel | no |
| [`fk-ctl`](#fk-ctl) | Custom user/host names (`renato@a03core`) with the real kernel | no |
| [`hl-diag`](docs/ferramentas/hl-diag.en.md) | Device report with no personal data, to port the catalog and battery to a new model | yes* |
| [`hl-env`](docs/ferramentas/hl-env.en.md) | Detects Android, architecture, root (Magisk, KernelSU, APatch) and termux-exec; base of the installer | no |

\* `battery` shows what it can without root and completes the picture with root.

### appctl

<details open>
<summary>Commands and keys</summary>

```bash
appctl                                  # TUI (↑↓ move, → mark, - apply, / search, TAB tab, ? help)
appctl --list                           # catalog and state of every app
appctl --profiles                       # available profiles
appctl --profile servidor-seguro -n     # only show what would be done
appctl --profile minimo                 # headless: debloat + SystemUI off (extra confirmation)
appctl --profile ui                     # brings back SystemUI, launcher, wallpaper and keyboard
appctl --repair                         # diagnoses and fixes the UI
appctl --disable youtube                # disable by name fragment (if unique)
appctl --restore last                   # undo the last batch
```

| Key | Action |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> · <kbd>PGUP</kbd> <kbd>PGDN</kbd> · <kbd>HOME</kbd> <kbd>END</kbd> | move |
| <kbd>→</kbd> | mark the item, open the category or run |
| <kbd>←</kbd> | go back / collapse |
| <kbd>-</kbd> | apply the marked items (or fix everything, on the Repair tab) |
| <kbd>/</kbd> | search |
| <kbd>d</kbd> · <kbd>e</kbd> · <kbd>x</kbd> | mark to disable · enable · clear the mark |
| <kbd>TAB</kbd> · <kbd>1</kbd>-<kbd>5</kbd> | switch tab (Apps, Profiles, Repair, Backups, Lab) |
| <kbd>u</kbd> · <kbd>r</kbd> | undo the last batch · reload |
| <kbd>ESC</kbd> · <kbd>q</kbd> | quit |

Critical packages (settings, Magisk, Termux, providers) are **blocked**, and `appctl` refuses any plan that would leave the phone without a keyboard. Backups live in `~/.appctl/snapshots`.

</details>

### createswap

<details>
<summary>Commands</summary>

```bash
createswap                      # interactive menu with the panel
createswap --status             # panel only
createswap --setup-zram 50%     # ZRAM with 50% of RAM (priority 100)
createswap --setup-swap 1G -n   # dry-run a 1 GB swapfile (priority 10)
createswap --setup-zram 1G --setup-swap 2G --install-boot   # apply and repeat on every boot
createswap --clear              # remove the swapfile (use --clear zram|all for the rest)
```

**Boot hook (Magisk and KernelSU):** lives in `/data/adb/service.d/99-createswap.sh`, runs in the background, waits for the system to come up **and for Termux to become reachable** (up to 10 min; Termux's storage only opens after the first unlock), logs everything to `/data/local/tmp/createswap-boot.log` and **always ends with `exit 0`**. To stop it: `createswap --uninstall-boot` or `touch /data/local/tmp/createswap.disable`.

</details>

### battery

<details>
<summary>Commands</summary>

```bash
battery                 # single panel
battery --watch 2       # refresh every 2 s (Ctrl+C quits)
battery --json          # script-friendly output
```

</details>

### touch-ctl

<details>
<summary>Commands and how it works</summary>

<p align="center"><img src="docs/img/touch-ctl-areas.en.gif" alt="touch-ctl: editing a blocked area" width="55%"></p>

```bash
touch-ctl panel         # interactive panel (arrows/Enter/TAB/ESC): status, areas, details, log
touch-ctl -v            # everything: screen/sleep, charging, driver, IRQ, who opens the node, areas
touch-ctl -v --json > info.json   # the same as JSON (works with redirection)
touch-ctl status        # touch active or disabled? (exit 0 = active)
touch-ctl off           # disable the touchscreen
touch-ctl on            # re-enable (with blocked areas, if any)
touch-ctl test 15       # disable for 15 s and come back by itself (safe test)
touch-ctl area preset foto   # block only the cracked region (localized ghost touch)
touch-ctl area learn --save  # learn where the ghost touches are
touch-ctl repair        # recreate the /dev/input node if Android lost the touch
touch-ctl off --name NAME    # if your touchscreen is not called "touchpanel"
```

**How it works (2.0).** `off` no longer deletes the `/dev/input/eventN` node: a root daemon grabs the touchscreen with `EVIOCGRAB` and drops the touches. `on` kills the daemon and the kernel releases the touch at once; if the daemon dies, the touch **comes back** (the safe side). The old method remains as `--method node`, fixed (the node is recreated readable so Android can open it). Area blocking filters the touches and forwards the rest through a virtual touchscreen (`/dev/uinput`); it only takes over after confirming that Android opened the virtual device. Area values are % of the panel (0–100), so they do not depend on resolution.

**Safety:** hold **Vol+ and Vol-** for 3 s to release the touch · `touch /data/local/tmp/touch-ctl.disable` stops the daemon · `touch-ctl boot on` re-enables only the *area filter* at boot (never the full block). Exit codes: `0` ok, `1` failure, `2` invalid usage, `3` no root, `4` touchscreen not found.

> [!WARNING]
> If you use Termux's extra keys **on the phone's own screen**, use `touch-ctl test` (comes back by itself): without touch you cannot press anything. Plain `off` is for SSH users.

</details>

### screen-state / screen-toggle

<details>
<summary>Commands</summary>

```bash
screen-state                 # "Tela Ligada" / "Tela Desligada" (exit 0 = on, 1 = off, 2 = could not read)
screen-state -q && echo "on"         # use it in scripts
screen-toggle                # toggle
screen-toggle --on           # turn on only if it is off
screen-toggle --off -q       # turn off only if it is on, silently
screen-toggle --unlock        # turn on and dismiss the lock screen (no PIN/password)
screen-toggle --brightness 80 # brightness 0-255, auto, min, max
screen-state --wait-on -t 10  # wait for the screen to turn on
screen-state --watch          # follow state changes
screen-state -j               # JSON: foreground app, battery, lock...
```

Uses `KEYCODE_WAKEUP`/`KEYCODE_SLEEP` (idempotent) instead of the power button and confirms the result by reading the state again.

</details>

### labpulse

Device telemetry on Discord via webhook, built for the weak device (standard library only). A single message is edited every cycle, with alerts, reminders and a local web panel (read-only link over Tailscale). Replaces the old `webbat`.

<details>
<summary>Commands</summary>

```bash
labpulse setup               # wizard (Discord webhook)
labpulse test                # validate and send a test message
labpulse daemon              # live panel + alerts + web panel
labpulse show --json         # telemetry in the terminal
labpulse link                # web panel links
```

Full guide in the [docs](https://c4labs.fefeh.fun/en/ferramentas/labpulse/).

</details>

### fk-ctl

Changes only the displayed **names** of user, group and hostname through `LD_PRELOAD` (`libfk`, in C); uid, home, shell and the kernel (`uname -r`, fastfetch) stay real. It is added to `libtermux-exec`, never replacing it.

```bash
fk-ctl install && fk-ctl set host a03core && fk-ctl test
```

## user-list

<details>
<summary>Commands</summary>

```bash
user-list                    # every UID with packages, processes and RAM
user-list -3 --sort mem      # only user-installed apps, heaviest first
user-list -d                 # only UIDs with disabled packages
user-list -f termux --json   # filter + JSON
```

</details>

## 📋 `appctl` profiles

A profile is a ready-made list of changes. **Always simulate first** with `-n`.

| Profile | What it does | When to use |
|---|---|---|
| `servidor-seguro` ⭐ | disables the catalog's Facebook, Google, Samsung and third-party apps, **without** touching the UI or keyboard | the default for a server |
| `minimo` (alias `headless`) | `servidor-seguro` + turns SystemUI off | SSH only, no screen (extra confirmation) |
| `servidor` | every app category, **including launcher and keyboard**, except SystemUI (the old *ultra-debloat*) | only if you know what you are doing |
| `leve` | the old `desativar-apps` list | light debloat |
| `restaurar-leve` | re-enables the old `ativar-apps` list | undo `leve` |
| `restaurar-interface` (alias `ui`) | re-enables SystemUI, launcher, wallpaper and keyboard | the screen came back without bars |
| `restaurar-tudo` | re-enables everything in the catalog | start from scratch |

## 🧠 How memory is organized

```mermaid
flowchart LR
    APP[Apps and services] --> RAM[(RAM)]
    RAM -- "running out" --> Z["ZRAM<br/>compresses inside RAM<br/>priority 100 (used first)"]
    Z -- "full" --> S["swapfile in /data<br/>priority 10 (only afterwards)"]
    S -. "cap: 40% of free space" .-> D[(/data)]
```

`createswap` checks free RAM (15% minimum) before any `swapoff`, respects the 40% cap on `/data` and rolls everything back if a step fails.

## 🛡️ Security model

Flow shared by the tools (each one uses the parts that make sense for it):

```mermaid
flowchart LR
    A[Command or TUI] --> B[Find root<br/>direct → su → sudo]
    B --> C[Read current state]
    C --> D[Build the plan]
    D --> E{Confirm?}
    E -- "no or dry-run" --> F[Nothing changes]
    E -- yes --> G[Backup]
    G --> H[Apply]
    H --> I{Worked?}
    I -- yes --> J[Done]
    I -- no --> K[Rollback]
```

| Tool | Protection |
|---|---|
| `appctl` | uses `pm disable-user`/`pm enable` (nothing is uninstalled); blocks critical packages; refuses to leave the phone without a keyboard; backup before every batch; 3 confirmations for dangerous items |
| `createswap` | `--dry-run`; free-RAM guard before `swapoff`; 40% cap on `/data`; rollback; boot hook that waits for the system and for Termux, with a log and `exit 0` |
| `touch-ctl` | the touch comes back by itself if the daemon dies; timed test (`test`); Vol+ and Vol- release the touch |
| `screen-*` | idempotent and confirm the result by re-reading the state |

No tool reads, stores or sends passwords, tokens, IMEI, serial number, MAC or IP, and nothing is installed at boot unless you ask for it (`--install-boot`).

## ✅ Tested on

| Device | Android / ROM | Root | Terminal | State |
|---|---|---|---|---|
| Galaxy A03 Core (SM-A032M, 32-bit ARM, 2 GB RAM) | Android 13 Go, official Samsung firmware (One UI Core) | Magisk | Termux + Python 3 + `rich` | ✅ **Validated**: all tools |
| **Redmi Note 12 4G** (23021RAAEG, Snapdragon 685, ≈5.5 GB RAM) | **Android 13, MIUI 14** (official Xiaomi ROM) | **KernelSU** | Termux + Python 3 + `rich` | ✅ **Validated**: 140/140 test suite and tools on the device |
| **Galaxy J7 Prime** (SM-G610M) | Android 8.1, Havoc OS | Magisk · 140/140 suite and hands-on tests; no ZRAM in the kernel |

**Redmi Note 12 (MIUI 14, KernelSU).** The test suite (`tests/run.sh`, 140 checks) passed in full on the device itself, and `battery`, `screen-state`, `user-list`, `touch-ctl status` and `createswap` were checked against the real hardware (the touchscreen was found on its own and `createswap` created and enabled a 4 GB swapfile). The **`createswap` boot hook was confirmed on a real reboot with KernelSU**: ZRAM, swapfile and swappiness were reapplied on their own. One point is still open: **`appctl`'s catalog does not know MIUI apps yet**, only Google and Samsung ones.

Does it work on other devices? Probably, but **`appctl`'s app catalog is focused on Samsung/Google Go** (MIUI is not cataloged yet) and the touchscreen name used by `touch-ctl` may differ (`--name`). **Tried it on another phone?** Run [`hl-diag`](docs/ferramentas/hl-diag.en.md) and open a [device report issue](https://github.com/C4-Labs/headless-lab/issues/new/choose) without serial, IMEI, MAC, IP or network name.


## ❓ FAQ and troubleshooting

<details>
<summary><b>Do I need root?</b></summary>

Yes, for almost everything. `battery` shows the basics without root, but the other tools depend on root (`su`), from Magisk or KernelSU.

</details>

<details>
<summary><b>I get "Library 'rich' not found"</b></summary>

Install it with `pip install rich` (or `pip install --break-system-packages rich` on recent Termux versions).

</details>

<details>
<summary><b>I get a root-denied warning</b></summary>

Grant Termux in your root app: in **Magisk**, under *Superuser*; in **KernelSU Manager**, under *Superuser*. Test with `su -c id` (it should show `uid=0(root)`). The hint the tool prints already points to the right app.

</details>

<details>
<summary><b>Does it work with KernelSU? And on Xiaomi (MIUI)?</b></summary>

Yes. The tools only need `su`, and KernelSU provides it. Support was confirmed on a **Redmi Note 12 running MIUI 14 (Android 13) with KernelSU**: the test suite passed 140/140 on the device and the tools ran on it. Grant Termux in *KernelSU Manager → Superuser* and test with `su -c id`. One caveat: `appctl`'s catalog does not know MIUI apps yet (see [Tested on](#-tested-on)).

</details>

<details>
<summary><b>Swap did not come back after a reboot (boot hook)</b></summary>

Read the log: `su -c 'tail -20 /data/local/tmp/createswap-boot.log'`. If it says the system is not ready or files are missing, Termux was still locked when the hook ran: with Android's encryption, Termux's data only opens after the first unlock. The current hook waits up to 10 minutes for that. Update the repository, run `createswap --install-boot` again and check with `cat /proc/swaps`. To turn the hook off: `createswap --uninstall-boot`.

</details>

<details>
<summary><b>How do I put everything back to normal?</b></summary>

- Apps: `appctl --profile restaurar-tudo` (or `appctl --restore last`).
- UI is gone: `appctl --profile ui` and `appctl --repair`.
- Swap/ZRAM: `createswap --clear all` and `createswap --uninstall-boot`.
- Touch: `touch-ctl on` (or reboot the phone).

</details>

<details>
<summary><b>The phone lost its bar, notifications or wallpaper. Now what?</b></summary>

Almost always it is the disabled SystemUI (`com.android.systemui`) or the launcher. Run `appctl --repair` over SSH: it diagnoses and fixes it.

</details>

<details>
<summary><b><code>install.sh</code> did not create the shortcut for some command</b></summary>

A regular file with that name already exists in `$PREFIX/bin` (from older versions). The installer does not overwrite it: delete the old one and run `./install.sh` again.

</details>

<details>
<summary><b>Can I edit the repository from VS Code?</b></summary>

Yes, but the GitHub repository and your phone are separate copies. Changes only reach the phone with `git pull`, and since the commands run as root, **read the diff before pulling**: `git fetch && git diff HEAD..origin/master`.

</details>

## 🗺️ Roadmap

- [x] `appctl`, `createswap`, `battery`, `touch-ctl`, `screen-state`, `screen-toggle`, `user-list` and `labpulse`
- [x] Installer with shortcuts and uninstall
- [x] English README
- [x] Block only a region of the touchscreen (useful for localized *ghost touch*) — `touch-ctl area`
- [x] Interactive touch panel — `touch-ctl panel`
- [x] English tool messages (`--lang en`)
- [x] Release with a lean package (`.tar.gz`/`.zip`) and `SHA256SUMS`
- [x] KernelSU support, confirmed on a Redmi Note 12 (MIUI 14, Android 13)
- [ ] Reports from other devices

## ⚠️ Disclaimer (read before use)

> [!CAUTION]
> **You need root.** Changing system apps, memory, boot and touch input can leave the phone unstable or in a **bootloop**. Everything is done **at your own risk**.

- **Back up** your data and keep a way to recover the phone (recovery, ADB, working SSH) before testing.
- Always test with `--dry-run` / `-n` first. Disabling the launcher, SystemUI or keyboard can leave the phone **without any UI**; `appctl --profile ui` and `appctl --repair` exist for that, but they depend on you having SSH or terminal access.
- This project is **not affiliated with or endorsed by** Samsung, Xiaomi, Google, Unisoc, Termux, Magisk or KernelSU. Trademarks belong to their owners.
- Software provided "as is", without warranty (see the [license](LICENSE)).

## 📚 Documentation

Full documentation with step-by-step guides lives on the website: **[c4labs.fefeh.fun](https://c4labs.fefeh.fun)**. The essentials are also here for quick reference:

| I want to... | Command |
|---|---|
| Browse and disable apps in the TUI | `appctl` |
| Simulate a profile without changing anything | `appctl --profile servidor-seguro -n` |
| Put the phone in headless mode | `appctl --profile minimo` |
| Recover bar, notifications and launcher | `appctl --repair` or `appctl --profile ui` |
| Undo the last batch of changes | `appctl --restore last` |
| See RAM, ZRAM and swapfile | `createswap --status` |
| Create ZRAM + swapfile and keep them across boots | `createswap --setup-zram 1G --setup-swap 2G --install-boot` |
| Stop the boot hook | `createswap --uninstall-boot` |
| Watch the battery | `battery --watch 2` |
| Turn the touch off (ghost touch) | `touch-ctl off` · back with `touch-ctl on` |
| Know if the screen is on (in scripts) | `screen-state -q && echo on` |
| Turn the screen off or on | `screen-toggle --off` · `screen-toggle --on` |
| See who uses the RAM, by UID | `user-list -3 --sort mem` |
| See which root was detected and what to do | `hl-env root-hint` |

**`appctl` exit codes:** `0` ok · `1` error · `2` no root · `3` plan refused for safety · `5` cancelled · `64` invalid usage.

**Files the tools create:** `~/.appctl/snapshots/` (`appctl` backups), `/data/local/tmp/createswap-boot.log` (boot log), `/data/local/tmp/createswap.disable` (switch that turns the hook off), `/data/adb/service.d/99-createswap.sh` (the hook, only with `--install-boot`).

## 🤝 Contributing

Issues and PRs are welcome, especially reports from other devices. **When pasting logs or screenshots, remove serial, IMEI, MAC, IP, network name and device name.** Always test with `--dry-run` / `-n` on your own phone before opening a PR; see [CONTRIBUTING](CONTRIBUTING.md).

## 📄 License and credits

[MIT](LICENSE). Created by [Renato](https://github.com/Renato-dev1) · [C4-Labs](https://github.com/C4-Labs).

<div align="center">

⭐ If this project gave an old phone a second life, leave a star.

</div>
