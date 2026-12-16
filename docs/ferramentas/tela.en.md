# screen-state & screen-toggle

Two Bash scripts to **read** and **change** the
Android screen state idempotently. Designed for automation via SSH or cron.

!!! info "Requires root"
    Both call `dumpsys power` (read) and `input keyevent` (action), which
    require root via `su -c` or `sudo`.

## screen-state

Reads the screen state and returns it as an **exit code** — for use in `if`
and `&&`/`||` in scripts.

### Usage

```bash
screen-state                # prints "Tela Ligada" / "Tela Desligada"
screen-state -q             # no output; just exit code
screen-state -v             # + system state explained in plain words
screen-state --all          # + brightness, lock, timeout, power, wake locks, resolution
screen-state --raw          # + the original dumpsys lines (mWakefulness, mHolding...)
screen-state -j             # one JSON line (scripts, labpulse)
screen-state --help
```

`-v` no longer prints raw `dumpsys` keys. It used to print
`mWakefulness=Asleep` and `mHoldingWakeLockSuspendBlocker=false`; now:

```text
Screen Off

  System state                       Asleep (screen off, system resting)
  Changing state now                 no
  CPU held by a wake lock            no
  Display blocking suspend           no
```

`--all` adds **Display** (display power, timeout, brightness, backlight from
`/sys/class/backlight`, resolution, rotation), **Lock** (lock screen and PIN),
**Power** (plugged in, proximity sensor, last wake/sleep) and **Wake locks**
(decoded summary and the first names). It all comes from a **single root call**;
whatever the ROM does not expose is simply left out.

### Exit codes

| Code | Meaning |
|---|---|
| `0` | screen **on** (Awake or Dreaming) |
| `1` | screen **off** (Asleep or Dozing) |
| `2` | couldn't tell (no root / dumpsys failed) |
| `64` | invalid usage |

### Examples

```bash
# classic if
if screen-state -q; then
    echo "on"
else
    echo "off"
fi

# one-liner
screen-state -q && echo "on" || echo "off"

# only act if needed
screen-state -q && screen-toggle --off -q
```

### How state is read

The script calls `dumpsys power` and looks for `mWakefulness=`:

- **Awake** → screen on;
- **Dreaming** (screensaver / daydream) → counts as on;
- **Asleep** → screen off;
- **Dozing** (AOD / Doze mode) → counts as off.

If `mWakefulness` isn't visible (newer Android), it falls back to:
`Display Power: state=ON/OFF/DOZE`.

<div markdown="1" style="text-align:center">
![screen-state and screen-toggle in Termux](../img/screen-state.en.png){ width="60%" }
</div>

*Illustrative capture (the tools' real messages).*

## screen-toggle

Turn the screen on, off, or toggle, **reading state before acting** to be
idempotent.

### Usage

```bash
screen-toggle               # toggle (default)
screen-toggle --on          # turn on only if off
screen-toggle --off         # turn off only if on
screen-toggle --toggle      # explicit (same as no argument)
screen-toggle -q            # quiet (no "[+] Screen on" output)
screen-toggle --help
```

### Exit codes

| Code | Meaning |
|---|---|
| `0` | screen is as requested (or already was) |
| `1` | couldn't change |
| `2` | no root / couldn't read state |
| `64` | invalid usage |

### How it acts

1. reads the current state (same as `screen-state`);
2. if already as you want, **does nothing** and exits `0`;
3. sends `KEYCODE_WAKEUP` (224) to turn on or `KEYCODE_SLEEP` (223) to turn
   off — both **idempotent** (they don't toggle like the power button);
4. waits up to 3 s confirming the change (re-read);
5. if the device ignored the keycode, **tries once** the power button
   (`KEYCODE_POWER`, 26) as fallback;
6. if it still didn't change, exits `1` with a clear message.

### Why not the power button directly?

`KEYCODE_POWER` (26) **only toggles** — you don't know whether it'll turn on or
off without reading state first, and even reading it there can be a race
condition. `KEYCODE_WAKEUP` and `KEYCODE_SLEEP` are designed to be stable:
"wake" always wakes, "sleep" always sleeps, regardless of prior state. That's
why they're the first choice; power is only fallback.

## Automation examples

```bash
# turn off at midnight, on at 6am
0 0 * * * screen-toggle --off -q
0 6 * * * screen-toggle --on  -q

# only turn on if off (doesn't turn off if already on)
screen-toggle --on -q

# quiet in backup script: off during, on after
screen-toggle --off -q
rsync -av /data/ user@nas:/backup/
screen-toggle --on  -q
```

## What's new in 2.0

```bash
screen-state --wait-on -t 10      # waits for the screen to turn on (exit 3 after 10 s)
screen-state --watch              # prints every state change, with the time
screen-state --plain              # just "on" or "off"
screen-toggle --unlock            # turns on and dismisses the lock screen (only without PIN/password)
screen-toggle --on --for 20       # turns on, then off again after 20 s
screen-toggle --brightness 80     # 0-255, or auto, min, max
screen-toggle --timeout never     # time until it turns itself off (seconds or never)
screen-toggle --dry-run --json    # shows what it would do, as JSON
```

New `screen-toggle` exit code: `4` = PIN/password/pattern set (`--unlock`). `screen-state` exits `3`
when a `--wait-*` times out. Both tools have automated tests in `tests/run.sh`.


## Privacy

Neither reads, writes, or sends device data. Only display state and input
commands.

## See also

- [Automation](../automacao.md) — full cron jobs with screen-toggle + battery.
- [Troubleshooting](../troubleshooting.md) — screen won't change state.
- [Architecture](../arquitetura.md) — where `dumpsys power` and `input keyevent` fit.
