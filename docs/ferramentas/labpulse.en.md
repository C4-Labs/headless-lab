# labpulse

Device telemetry **straight to Discord**, built to run 24/7 on a weak phone: it uses only Python’s standard library and reuses `battery`. It replaces the old `webbat`.

!!! info "Needs root? Only sometimes"
    It reads `/proc` and `/sys` directly. `su` is only used when a file is not readable by Termux (the battery, for example, comes from `battery`).

## In pictures

!!! note "Simulated captures"
    Generated with the real `labpulse` code and illustrative data from an A03 Core. Discord is reproduced from the JSON the tool actually sends.

![Live panel on Discord](../img/labpulse-discord.en.png){ width="80%" }

A **single message** that is edited every cycle (battery, temperature, CPU, RAM, disk, network and a trend of mini-charts), instead of a new message every minute.

![Temperature and battery alert](../img/labpulse-alerta.en.png){ width="80%" }

Alerts with **hysteresis** (no spam), a reminder while the problem lasts and a “back to normal” notice.

![Local web panel](../img/labpulse-painel-web.en.png){ width="50%" }

A local web panel with charts, refresh and mute buttons, and a **read-only** link for anyone you want to show it to (via Tailscale).

## Getting started

```bash
labpulse setup              # wizard: creates ~/.config/labpulse/labpulse.conf
labpulse test               # validates everything and sends a test message
labpulse daemon             # continuous loop + web panel (recommended)
```

You need a **Discord webhook**: in the channel, *Edit channel → Integrations → Webhooks → New webhook → Copy URL*.

!!! warning "The webhook is a password"
    Anyone with the URL can post in your channel. Do not paste it in an issue, a screenshot or a commit. The config file is created with `0600` permissions.

## Commands

| Command | What it does |
|---|---|
| `labpulse setup` | configuration wizard (`--webhook URL` for non-interactive mode) |
| `labpulse test` | validates and sends a test message |
| `labpulse daemon` | continuous loop + web panel (`-i SEC` changes the interval, `--no-serve` turns the web panel off) |
| `labpulse once` | one cycle (for `cron` or `termux-job-scheduler`; `--report` forces the check-up) |
| `labpulse status` | on-demand X-Ray on Discord |
| `labpulse show [--json]` | telemetry in the terminal, sends nothing |
| `labpulse history -n 20` | local history |
| `labpulse mute 60` / `unmute` | mute / unmute alerts |
| `labpulse link` | web panel links (yours and the read-only one) |
| `labpulse config` | shows the effective configuration |
| `--dry-run` | prints the JSON that would be sent, no network and nothing written |
| `--lang en` | messages, alerts and panel in English (or `HL_LANG=en`) |

## Keeping it running

```bash
tmux new -d -s labpulse 'labpulse daemon'        # simple
```

At boot, use **Termux:Boot** (a script in `~/.termux/boot/`) that calls `labpulse daemon`. There is a lock (`daemon.lock`), so a second daemon cannot start by accident.

## Web panel

The daemon serves a panel at `http://DEVICE-IP:8787/?k=TOKEN`. Run `labpulse link` to see the links.

- **Owner:** refresh, X-Ray and mute buttons.
- **Guest (read-only):** a link to show a friend, with no power to change anything.
- **On a device with no usable screen** the panel has to be reachable over the network, which is why it listens on `0.0.0.0` by default (`SERVE_HOST`). Access is protected by a token but it is plain HTTP: use it on your local network or, preferably, over **Tailscale** (which already encrypts the traffic) and set the IP in `TAILSCALE_IP` so the Discord buttons point to it.

## What it alerts on

Temperature, low battery, battery health, CPU (load), RAM, disk and battery-read failures, plus charger plugged/unplugged and reboot notices. Each alert has **two levels (warning and critical) with hysteresis**, so it does not flap, and a reminder every `REMIND_MIN` minutes while it stays critical.

## Efficiency (built for the weak device)

- Standard library only; `battery` is loaded **without `rich`** (less memory) and the sysfs read uses shell builtins only (zero `cat` forks).
- The method that worked (direct, `su` or `sudo`) is remembered between cycles: no failing attempts every minute.
- `/proc` and `/sys` are read directly; `su` only in batches and memoized.
- In-memory history with incremental updates, state written only when it changes, and a spool queue that respects Discord’s rate limit (429) and holds messages if the network drops.

Measured in the sandbox (x86), the idle daemon uses around 30 MB of RAM and a cycle costs about 1 ms of CPU, not counting `su`. Numbers on the A03 may vary.

## Configuration

File `~/.config/labpulse/labpulse.conf` (`KEY=value`) or `LABPULSE_<KEY>` variables; the environment wins over the file. See everything with `labpulse config`. The main ones:

| Key | Default | What it does |
|---|---|---|
| `WEBHOOK_URL` | | Discord webhook URL |
| `INTERVAL` | `60` | seconds between samples in the daemon |
| `PANEL_INTERVAL` | `60` | how often the panel is edited, in seconds |
| `REPORT_INTERVAL` | `7200` | periodic check-up (`0` turns it off) |
| `SERVE_HOST` / `SERVE_PORT` | `0.0.0.0` / `8787` | where the web panel listens |
| `TAILSCALE_IP` | | Tailscale IP for the remote panel button |
| `MENTION` | | who to ping on critical alerts (e.g. `<@123456789>`) |
| `CHART` | `0` | `1` = PNG chart via quickchart.io (sends the data to a third party) |

## Coming from `webbat`

`labpulse` is `webbat` renamed and improved. On first run it **migrates by itself** `~/.config/webbat` to `~/.config/labpulse` (and `webbat.conf` to `labpulse.conf`), and `WEBBAT_*` variables are still accepted.

## Privacy and safety

- The only network destination is **your** Discord webhook (plus `quickchart.io` if you turn `CHART=1` on).
- Nothing is sent by default beyond the metrics shown in the panel. No serial, IMEI or MAC.
- The web panel token is compared in constant time and stored with restricted permissions.

## See also

- [battery](battery.md): the battery reading that `labpulse` uses.
- [Automation](../automacao.md): other recipes with `cron` and `tmux`.
