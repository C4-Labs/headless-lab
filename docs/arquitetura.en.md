# Architecture

How the 9 tools fit into the Android stack, from the Termux shell down to the
kernel subsystems. Useful for understanding where each command acts and why it
needs root for certain things.

## Overview

```mermaid
flowchart TB
    subgraph Termux[Termux — UID u0_a87]
        Shell[Bash shell]
        Python[Python 3 + rich]
        Cron[cron / tmux]
    end

    subgraph Tools[Headless Lab tools]
        appctl
        createswap
        battery
        touchctl[touch-ctl]
        screenstate[screen-state<br/>screen-toggle]
        userlist[user-list]
    end

    subgraph Elevacao[Root elevation]
        su[su -c — Magisk / KernelSU]
        sudo
    end

    subgraph Android[Android subsystems]
        PM[PackageManager<br/>pm disable / enable]
        PowerManager[PowerManager<br/>dumpsys power<br/>input keyevent]
        BatteryManager[BatteryManager<br/>dumpsys battery]
        Input[InputReader<br/>/dev/input/eventN]
        Sysfs[sysfs<br/>/sys/class/input<br/>/sys/block/zram0]
        Swap[Kernel swap<br/>swapon / swapoff<br/>/proc/swaps]
        BootHooks[Boot hooks<br/>service.d<br/>Magisk / KernelSU]
    end

    Shell --> Tools
    Python --> Tools
    Cron --> Tools
    Tools --> Elevacao
    Elevacao --> Android

    appctl --> PM
    appctl --> PowerManager
    createswap --> Swap
    createswap --> Sysfs
    createswap --> BootHooks
    battery --> BatteryManager
    touchctl --> Input
    touchctl --> Sysfs
    screenstate --> PowerManager
    userlist --> PM
    userlist --> PowerManager
```

## Layer by layer

### 1. Termux (shell + Python)

Scripts live in `~/headless-lab/bin/` (cloned from git). `install.sh` creates
symlinks in `$PREFIX/bin/` (usually
`/data/data/com.termux/files/usr/bin/`), which is in Termux's `PATH`. Termux
runs as UID `u0_aNN` (an Android app sandbox), without privileges.

Python 3 + [`rich`](https://github.com/Textualize/rich) handles the TUIs
(`appctl`, `createswap`, `battery`, `user-list`). Pure Bash scripts
(`touch-ctl`, `screen-state`, `screen-toggle`) avoid dependencies to reduce
footprint on ARM 32 bits.

### 2. Root elevation

Each tool tries, in this order:

1. `id -u == 0` → already root, run directly;
2. `su -c CMD` → Magisk or KernelSU (the common case);
3. `sudo CMD` → fallback (rare on Android).

Your root app (Magisk or KernelSU) intercepts `su -c` and grants or denies based on the
list of authorized apps in **Magisk → Superuser** (or **KernelSU Manager → Superuser**).
Each tool appears there as "Termux" (not as
`appctl`, `battery`, etc.) because Termux is what requests root.

Elevation is transparent to the user — you never type `sudo`. If it fails, the
message tells you exactly why:

```text
su: denied
sudo: not found
```

### 3. Android subsystems

Each tool maps to specific subsystems:

| Subsystem | Tools that use it | Access path |
|---|---|---|
| **PackageManager** | `appctl`, `user-list` | `pm list packages`, `pm disable-user`, `pm enable` |
| **PowerManager** | `screen-state`, `screen-toggle`, `battery`, `appctl` (repair) | `dumpsys power`, `input keyevent`, `am force-stop` |
| **BatteryManager** | `battery` | `dumpsys battery`, `/sys/class/power_supply/battery/` |
| **InputReader** | `touch-ctl` | `/dev/input/eventN`, `/sys/class/input/event*/device/name` |
| **Memory management** | `createswap` | `/proc/swaps`, `/proc/meminfo`, `/sys/block/zram0/`, `swapon`, `swapoff`, `mkswap` |
| **Boot hooks** | `createswap` (`--install-boot`) | `/data/adb/service.d/` (scripts folder of Magisk and KernelSU) |

### 4. Boot hook (only `createswap --install-boot`)

`--install-boot` creates `/data/adb/service.d/99-createswap.sh`, the boot scripts folder
shared by Magisk and KernelSU (both run what is in `service.d/` in the *late_start* phase,
with `/data` already mounted). The hook runs in the background and hands the boot back
right away. It:

1. waits 20 s and does nothing if `/data/local/tmp/createswap.disable` exists;
2. waits for `sys.boot_completed=1` (up to 2 min);
3. waits for Termux's Python and the script to become reachable (up to 10 min): on devices
   with file-based encryption, Termux's data only opens after the first unlock, while
   `/data/adb` is already available before that;
4. runs `createswap --boot --yes` with the same flags you passed along with
   `--install-boot` (ZRAM, swapfile, swappiness);
5. logs everything to `/data/local/tmp/createswap-boot.log` (truncated when it passes 100 KB);
6. **`exit 0` always** — doesn't break the boot.

The `/data/local/tmp/createswap.disable` flag turns the hook into a no-op
(useful for diagnostics without uninstalling).

## Flow of an operation: `createswap --setup-zram 1G`

```mermaid
sequenceDiagram
    participant U as User
    participant C as createswap
    participant S as su -c (Magisk / KernelSU)
    participant K as Kernel/Android

    U->>C: createswap --setup-zram 1G
    C->>C: read /proc/swaps, /sys/block/zram0
    C->>C: plan: comp_algorithm=lz4, disksize=1G, prio=100
    C->>U: show plan, ask confirmation
    U->>C: yes
    C->>S: echo lz4 > /sys/block/zram0/comp_algorithm
    S->>K: write to sysfs
    C->>S: echo 1G > /sys/block/zram0/disksize
    S->>K: configure size
    C->>S: mkswap /dev/block/zram0
    C->>S: swapon -p 100 /dev/block/zram0
    S->>K: activate swap with priority 100
    C->>U: "after" panel
    Note over C: if any step fails,<br/>undoes previous ones (rollback)
```

## Flow: `touch-ctl off`

```mermaid
sequenceDiagram
    participant U as User
    participant T as touch-ctl
    participant D as Daemon (root)
    participant K as Kernel/Android

    U->>T: touch-ctl off
    T->>T: elevate() — become root (direct, su, sudo)
    T->>K: find the touchscreen in /sys/class/input
    T->>D: start the daemon
    D->>K: open /dev/input/eventN and EVIOCGRAB
    K-->>K: Android stops receiving touches
    T->>U: "Touch disabled"
    U->>T: touch-ctl on
    T->>D: stop the daemon
    K-->>K: the kernel releases the touch immediately
    Note over D,K: if the daemon dies, the grab disappears<br/>and the touch comes back by itself
```

## Flow: `appctl --profile servidor-seguro`

```mermaid
sequenceDiagram
    participant U as User
    participant A as appctl
    participant S as su -c
    participant PM as PackageManager

    U->>A: --profile servidor-seguro
    A->>A: load profile (packages to disable)
    A->>A: check blocked packages (settings, magisk, termux, keyboard)
    A->>A: check plan doesn't leave device without keyboard
    A->>U: show table, ask confirmation
    U->>A: yes
    A->>A: save JSON snapshot to ~/.appctl/snapshots
    loop for each package in plan
        A->>S: pm disable-user --user 0 <package>
        S->>PM: disable
        PM-->>A: ok
    end
    A->>U: summary
```

## Design decisions

### Why Python + Bash, not just Python?

- **Bash** for scripts that only call Android commands (`pm`, `dumpsys`,
  `input`, `mknod`) — they're short, and Python dependencies on ARM 32 bits
  are slow to start;
- **Python + rich** for complex TUIs (colored tables, keyboard navigation) —
  would be impossible in pure Bash without `dialog`/`whiptcl` (not included in
  Termux by default).

### Why `pm disable-user` instead of `pm uninstall`?

`disable-user` hides the app from user 0 (the main one) but **keeps the APK
installed**. Advantages:

- reversible without reinstalling (`pm enable`);
- doesn't break OTA updates (which expect certain packages present);
- doesn't delete app data (useful if you want to re-enable later with
  everything intact).

### Why `KEYCODE_WAKEUP`/`SLEEP` instead of power?

`KEYCODE_POWER` (26) **only toggles** — you can't guarantee "on" or "off"
without a race condition. `KEYCODE_WAKEUP` (224) and `KEYCODE_SLEEP` (223) are
idempotent — designed exactly for automation.

### Why `/dev/input` instead of disabling the driver?

Disabling the touch driver would require `rmmod` or kernel recompilation —
heavy, irreversible, and driver-dependent. Removing the `/dev/input/eventN`
node makes Android stop reading events from that device (InputReader polls by
node, not by driver), with the same practical effect and total reversibility.

### Why does the boot hook always `exit 0`?

A boot hook that fails can disturb startup in some root setups, and swap is not worth
a bootloop. `exit 0` ensures the boot continues even if swap failed — you fix it later
via SSH, reading `/data/local/tmp/createswap-boot.log`.

## See also

- [Security](seguranca.md) — security decisions rationale.
- [Glossary](glossario.md) — technical terms used here (sysfs, mknod, AID, etc.).
- [Tools](ferramentas/index.md) — each command's reference.
