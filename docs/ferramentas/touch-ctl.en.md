# touch-ctl

!!! success "touch-ctl 2.0"
    Rewritten in Python: the touch is disabled by an **`EVIOCGRAB` daemon** (if it dies, the touch **comes back by itself**), with an interactive panel, **per-area** blocking and full diagnostics.

Reversibly enable and disable the touchscreen. Built for devices with a cracked screen suffering from *ghost touch* (phantom touches), but useful whenever you want the screen to respond only to your commands (over SSH) and not to physical noise.

!!! info "Requires root"
    Reads `/dev/input/eventN` and creates a virtual touch at `/dev/uinput`. The tool asks for root by itself (direct → `su` → `sudo`).

## In pictures

!!! note "Simulated captures"
    The images below were generated in a **simulated environment** running the real `touch-ctl` code (device name, paths and values are illustrative).

### The panel (`touch-ctl panel`)

<div markdown="1" style="text-align:center">
![touch-ctl panel: Panel tab with touch, screen and charge state and the menu](../img/touch-ctl-painel.en.png){ width="46%" }
![touch-ctl panel: Areas tab with the proportional map](../img/touch-ctl-areas.en.png){ width="46%" }
</div>

- **Panel:** touch, screen and charge state, plus the menu (disable for 30 s, until I enable it, enable, area-blocking test, learn the *ghost touch*, repair the node).
- **Areas:** the blocked rectangle is drawn on a map **in the touch panel's aspect ratio**. It is an **approximate** preview (a terminal character is bigger than a pixel), so the `≈ touch pixels` line shows the real values.

### Editing an area, step by step

<div markdown="1" style="text-align:center">
![GIF: edit an area with the arrows, type coordinates in % and cancel with ESC](../img/touch-ctl-areas.en.gif){ width="60%" }
</div>

1. `Enter` starts editing (arrows move; `TAB` switches between position and size).
2. `c` opens the **x1 y1 x2 y2 in %** line (e.g. `10 20 60 80`) and the map follows as you type.
3. `Enter` **saves** · `ESC` **cancels** and restores what was there.

### Details and help

<div markdown="1" style="text-align:center">
![touch-ctl panel: Details tab with summary, device, screen, power and battery](../img/touch-ctl-detalhes.en.png){ width="46%" }
![touch-ctl panel: Help tab](../img/touch-ctl-ajuda.en.png){ width="46%" }
</div>

The **Details** tab scrolls with <kbd>↑</kbd>/<kbd>↓</kbd>, <kbd>PgUp</kbd>/<kbd>PgDn</kbd> and <kbd>HOME</kbd>/<kbd>END</kbd> and shows "lines X-Y of N". It is the same information as `touch-ctl -v`.

### Command line

<div markdown="1" style="text-align:center">
![touch-ctl status](../img/touch-ctl-status.en.png){ width="60%" }
</div>

## Basic usage

```bash
touch-ctl status              # touch enabled or disabled? (exit 0 = enabled)
touch-ctl off                 # disable (daemon; comes back by itself if it dies)
touch-ctl on                  # re-enable (with blocked areas, if any)
touch-ctl test 15             # disable for 15 s and come back by itself (safe test)
touch-ctl panel               # interactive panel
touch-ctl -v                  # everything: screen/sleep, charge, driver, IRQ, who opens the node
touch-ctl -v --json > info.json   # the same as JSON (works with redirection)
touch-ctl off --name NAME     # if your touch is not called "touchpanel"
touch-ctl --lang en status    # English messages (or HL_LANG=en)
```

## Area blocking

Blocks only the cracked region and leaves the rest of the screen working. Values are **% of the panel (0–100)**, so they do not depend on the resolution.

```bash
touch-ctl area preset foto        # the "photo crack" region (top right)
touch-ctl area add 52 0 100 70 --name crack
touch-ctl area list
touch-ctl area mode down          # decide at the start of the contact (default)
touch-ctl area mode strict        # decide on every sample
touch-ctl area learn --time 20 --save   # learn where the ghost touches are
touch-ctl area on | off | del N | clear
touch-ctl boot on                 # re-enable only the area FILTER at boot
```

The filter drops touches inside the areas and forwards the rest through a **virtual touch** (`/dev/uinput`). It only takes over after confirming that Android has opened the virtual touch; if anything fails, the original touch keeps working.

## How it works (and why it is safe)

```mermaid
flowchart TD
    A[touch-ctl off] --> B[Finds the touchscreen in /sys/class/input]
    B --> C[Root daemon opens the node and does EVIOCGRAB]
    C --> D[Touches stop reaching Android]
    D --> E[Touch disabled]
    E --> F[touch-ctl on]
    F --> G[Daemon exits, the kernel releases the touch immediately]
    C -. "daemon died" .-> H[The kernel releases the touch by itself]
    H --> G
    C -. "area mode" .-> I[Filters touches and forwards the rest through the virtual touch]
```

1. **Nothing is deleted.** The `/dev/input/eventN` node keeps existing; the daemon only "grabs" the device (`EVIOCGRAB`).
2. **Fail-safe:** if the daemon dies, the grab disappears and the touch **comes back**. The old method (`--method node`, which removed the node) is still available and recreates the node readable by Android.
3. **Escape routes:** hold **Vol+ and Vol-** for 3 s, or `touch /data/local/tmp/touch-ctl.disable` brings the daemon down.
4. **Safe boot:** `touch-ctl boot on` re-enables only the *area filter* (never the full block).

!!! warning "Using Termux on the phone's own screen?"
    Use `touch-ctl test` (it comes back by itself): without touch you cannot tap anything. A plain `off` is for people on SSH.

## Exit codes

| Code | Meaning | What to do |
|---|---|---|
| `0` | success | — |
| `1` | operation failed | read the message; try `touch-ctl on` |
| `2` | invalid usage | `touch-ctl --help` |
| `3` | no root | Magisk → Superuser → Termux |
| `4` | touch not found | use `--name` |

## `--name` for different hardware

The default is `touchpanel` (common on Unisoc/Samsung Go). If yours is different, run `touch-ctl status`: the message lists the input devices it found. Use e.g. `touch-ctl off --name fts_ts`, or make it permanent:

```bash
echo 'export TOUCH_NAME=fts_ts' >> ~/.bashrc
```

## Common problems

| Symptom | Cause and fix |
|---|---|
| `PermissionError` when saving the area | the config folder belongs to root. The current version saves through `su` automatically; update with `git pull && ./install.sh`. |
| `touch-ctl -v --json > file` produced 0 bytes | root could not write to the redirected file. Fixed: the output is now relayed through your own shell. |
| I deleted the preset by accident | `p` in the Areas tab (or `touch-ctl area preset foto`) recreates it. |
| Android is not reading the node | Panel tab → **Repair /dev/input node** (or `touch-ctl repair`). |
| The area shows numbers from an old session | the statistics are only shown while the daemon is running. |

## Files

| Path | What |
|---|---|
| `/data/local/tmp/touch-ctl/config.json` | areas and filter mode |
| `/data/local/tmp/touch-ctl/daemon.{pid,log}` · `stats.json` | daemon: PID, log and statistics |
| `/data/local/tmp/touch-ctl.state` | saved state (compatible with `appctl`) |
| `/data/local/tmp/touch-ctl.disable` | create this file to bring the daemon down |
| `/data/adb/service.d/touch-ctl-boot.sh` | boot hook (`boot on`) |

## Environment variables

| Variable | Default | What |
|---|---|---|
| `TOUCH_NAME` | `touchpanel` | touchscreen name in sysfs |
| `HL_LANG` | `pt` | message language (`pt` or `en`) |
| `TOUCH_WORKDIR` | `/data/local/tmp/touch-ctl` | working folder |
| `TOUCH_STATE` · `TOUCH_KILL` | see above | state and emergency files |
| `TOUCH_SYS_INPUT` · `TOUCH_DEV_INPUT` | `/sys/class/input` · `/dev/input` | sysfs and node roots (tests) |

## See also

- [Security](../seguranca.md): the rationale behind "don't touch it if you can't undo it".
- [Troubleshooting](../troubleshooting.md): the touch stayed disabled and SSH dropped.
- [Architecture](../arquitetura.md): where `/dev/input` fits in the Android stack.
