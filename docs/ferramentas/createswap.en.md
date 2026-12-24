# createswap

Manager for **ZRAM** + **swapfile** with a status panel, dry-run (`--dry-run`),
automatic rollback, and a safe boot hook (Magisk and KernelSU).

!!! info "Requires root"
    Reads `/proc/swaps`, `/sys/block/zram*`, writes to `/data/swapfile`, and
    configures ZRAM via sysfs — all root via `su -c` or `sudo`.

<div markdown="1" style="text-align:center">
![createswap panel](../img/createswap-painel.en.png){ width="70%" }
</div>

*Real captures from the device.*

## Golden rule

> **ZRAM (priority 100) is used first; the swapfile (priority 10) only afterwards.**

This means: rarely-used pages go to ZRAM (compressed in RAM, fast) and only
overflow to the swapfile in `/data` (slow but persistent and bigger) when ZRAM
fills up.

## Basic usage

```bash
createswap                      # interactive menu with the panel
createswap --status             # just the panel
createswap --setup-zram 50%     # ZRAM with 50% of RAM (priority 100)
createswap --setup-swap 1G -n   # simulate a 1 GB swapfile (don't apply)
createswap --setup-zram 1G --setup-swap 2G --install-boot   # apply and re-apply on boot
createswap --clear              # remove the swapfile
createswap --clear zram         # remove only ZRAM
createswap --clear all          # remove everything
createswap --uninstall-boot     # remove the boot hook
```

## The panel (`--status`)

```text
                         🧠 RAM
╭──────────────────────┬───────────────────────────────────────╮
│ Total                │ 1.81 GB                               │
│ In use               │ █████████████████░░░░░░░░░░░░░ 58%    │
│ Available            │ 781 MB (42%)                          │
│ Free / cache         │ 146 MB / 508 MB                       │
╰──────────────────────┴───────────────────────────────────────╯
                            📦 ZRAM
╭──────────────────────┬───────────────────────────────────────╮
│ State                │ ✅ Active                              │
│ Device               │ /dev/block/zram0                      │
│ Algorithm            │ lz4                                   │
│ Supported            │ lzo, lzo-rle, lz4, zstd               │
│ Size                 │ 1.00 GB                               │
│ Usage                │ █████████░░░░░░░░░░░░░░░░░░░░░ 29%    │
│ Priority             │ -2                                    │
│ Data → compressed    │ 286 MB → 95 MB (3.0x)                 │
│ RAM consumed         │ 105 MB                                │
╰──────────────────────┴───────────────────────────────────────╯
                          💾 Swapfile
╭─────────────────────────────┬────────────────────────────────╮
│ File                        │ /data/swapfile                 │
│ State                       │ ❌ Does not exist              │
╰─────────────────────────────┴────────────────────────────────╯
                           🔧 System
╭─────────────────────────────┬────────────────────────────────╮
│ swappiness                  │ 60                             │
│ /data       free            │ 12.00 GB (50%)                 │
│ Swapfile max                │ 4.00 GB (40% free)             │
│ Memory pressure             │ 1.5% (avg10)                   │
│ Boot hook                   │ not installed                  │
│ Kernel                      │ 4.14.199                       │
╰─────────────────────────────┴────────────────────────────────╯
```

### Fields explained

| Field | What it measures |
|---|---|
| **Total / In use / Available** | Physical RAM; `MemAvailable` from `/proc/meminfo` |
| **Free / cache** | `MemFree` / `Cached` — real buffers, reclaimable |
| **Algorithm** | ZRAM compressor (`lz4` recommended; `zstd` compresses more but uses more CPU) |
| **Data → compressed** | Bytes written to ZRAM vs. actual bytes in RAM — the ratio is the gain |
| **RAM consumed** | How much RAM ZRAM is actually using (decompressed + metadata) |
| **swappiness** | How much the kernel prefers swap vs. discarding cache (default 60) |
| **Swapfile max** | Swapfile size limit — **40% of free space in `/data`** |
| **Memory pressure** | `psi mem avg10` — how stressed memory has been in the last 10 s |
| **Boot hook** | Whether the boot hook (`service.d`, Magisk or KernelSU) that re-applies swap is installed |

## Detailed flags

### `--setup-zram <size>`

Creates and activates the ZRAM device. `<size>` accepts `%` (percent of RAM),
`G`, `M`, or raw bytes.

```bash
createswap --setup-zram 50%       # half of RAM (recommended for 2 GB)
createswap --setup-zram 1G        # 1 GB fixed
createswap --setup-zram 1G --zram-algo zstd   # use zstd instead of lz4
```

Always uses **priority 100** — first in the swap queue.

### `--setup-swap <size>`

Creates a swapfile at `/data/swapfile`. Limited to **40% of free space in
`/data`** — if you ask for more, `createswap` recalculates and warns.

```bash
createswap --setup-swap 1G
createswap --setup-swap 2G -n     # simulate
```

Always uses **priority 10** — only kicks in when ZRAM fills up.

### `--swappiness <N>`

Sets `vm.swappiness` (0 to 100; the recommended value is 60). Above 80, `createswap` warns
that the value is aggressive.

```bash
createswap --swappiness 60 -n     # simulate
```

### `--install-boot`

Installs the boot hook (`/data/adb/service.d/99-createswap.sh`, the scripts folder of Magisk
and KernelSU) that re-applies ZRAM + swapfile (and swappiness, if you passed it) on every
boot. **Idempotent** — if already installed, just updates the config.

### `--clear [target]`

Removes what was configured. No argument: only the swapfile. With `zram`: only
ZRAM. With `all`: both. The boot hook is only removed with `--uninstall-boot`.

Before any `swapoff`, `createswap` checks if there's enough free RAM to receive
the pages that were in swap. If not, **aborts with a warning** instead of
OOM-killing the device.

### `--no-apply`

Together with `--install-boot`, installs only the hook without touching swap now: the settings
apply on the next boot. Useful when the anti-OOM lock blocks the `swapoff` of an in-use ZRAM.

```bash
createswap --setup-zram 100% --zram-algo lz4 --setup-swap 4G --install-boot --no-apply
```

## Kernels with ZRAM writeback

Some devices run ZRAM with *writeback* (part of the data goes to storage): Samsung kernels such
as the Galaxy A03 Core's, and vendor "memory extension" features. On the A03 Core, resetting
ZRAM in this mode to change its size **crashed the kernel and rebooted the device**.

When it detects writeback, `createswap`:

- never resets ZRAM or changes its size or algorithm (the request is refused);
- still adjusts the priority (`swapoff`/`swapon`, no `mkswap`), the swapfile and swappiness;
- on `--clear zram`, only runs `swapoff`.

To fix only the priority, repeat the current size, shown in the refusal message
(e.g. `createswap --setup-zram 3072`). `--force-zram-reset` skips the protection, at your own risk.

## Boot hook (Magisk and KernelSU)

**Anti-bootloop** behavior:

1. runs in the background and waits 20 s; if `/data/local/tmp/createswap.disable` exists, it does nothing;
2. waits for the system to come up (`sys.boot_completed=1`, up to 2 min);
3. waits for Termux's Python and the script to become reachable (up to 10 min), because
   Termux's data only opens after the device's first unlock;
4. applies ZRAM + swapfile in the correct order, with the flags you passed to `--install-boot`;
5. logs everything to `/data/local/tmp/createswap-boot.log`;
6. **always ends with `exit 0`** — never breaks the boot.

If the device reboots while the hook is running (or within the following minute), the hook
**turns itself off** on the next boot and logs the error. After fixing the cause, run
`--install-boot` again. A hook installed by an older version only gets this protection once
reinstalled.

!!! info "KernelSU (Redmi Note 12, MIUI 14)"
    The hook lives in the same folder as Magisk's (`/data/adb/service.d/`), which KernelSU also
    runs at boot. On the first test it ran, but Termux was still locked and the log recorded
    "system not ready or files missing"; step 3 was added because of that. It still needs
    confirming on a real reboot. To check:
    `su -c 'tail -20 /data/local/tmp/createswap-boot.log'` and `cat /proc/swaps`.

### How to disable

Three paths, from most elegant to most brute:

```bash
createswap --uninstall-boot                              # remove the hook
touch /data/local/tmp/createswap.disable                 # flag: hook skips
rm /data/adb/service.d/99-createswap.sh                      # manual removal
```

The `createswap.disable` flag is useful for diagnostics: the hook stays
installed but does nothing. Remove the file to re-enable.

## Rollback

If any step of `--setup-zram` / `--setup-swap` fails mid-way, `createswap`
undoes what it had already done:

- created the swapfile but `mkswap` or `swapon` failed? — deletes the file.
- failed midway through the ZRAM reconfiguration? — restores the previous size and algorithm.
- failed after changing `swappiness`? — restores the previous value.

## Autocompletion

```bash
pip install argcomplete
createswap --completion
```

Afterwards, TAB completes `--setup-zram`, `--setup-swap`, sizes, `--clear
zram`, etc.

## Recommendations by device profile

| RAM | Recommended ZRAM | Swapfile | Why |
|---|---|---|---|
| 1 GB | 50% (512 MB) | 1 GB | Android Go needs headroom for apps |
| 2 GB | 50% (1 GB) | 1–2 GB | Sweet spot for SSH server + Python |
| 3 GB | 33% (1 GB) | optional | ZRAM usually suffices |
| 4+ GB | 25% | not needed | The kernel manages fine on its own |

## See also

- [Architecture](../arquitetura.md) — diagram of where swap fits in the stack.
- [Glossary](../glossario.md) — ZRAM, swapfile, swappiness, lz4 vs zstd.
- [Troubleshooting](../troubleshooting.md) — swap not activating, bootloop after install-boot.
