# Devices

State of each device Headless Lab has been used on or ported to. **Validated** = tested on
the real device; **catalog** = classification made from the package list, not yet tested on
the device.

| Device | Android / ROM | State |
|---|---|---|
| Galaxy A03 Core (SM-A032M) | Android 13 Go (official Samsung firmware), One UI Core, Magisk, Termux | **Validated** (all tools) |
| **Redmi Note 12 4G (23021RAAEG)** | **Android 13, MIUI 14** (official), **KernelSU**, Termux | **Validated** (140/140 test suite and tools on the device); `createswap` boot hook confirmed |
| **Galaxy J7 Prime (SM-G610M)** | Android 8.1, Havoc OS (AOSP/Lineage), ARMv8l, Magisk 30.6 | **Validated** (140/140 test suite and hands-on tests on the device); no ZRAM in the kernel |

## Redmi Note 12 4G (MIUI 14, Android 13, KernelSU)

Confirmed on a Redmi Note 12 4G (`23021RAAEG`, Snapdragon 685, ≈5.5 GB of RAM, kernel 5.15) running official MIUI 14 and Android 13 with **KernelSU** root.

**What was checked on the device**

- the test suite (`bash tests/run.sh`, 140 checks) passed in full;
- `battery`, `screen-state`, `user-list` and `touch-ctl status` worked (the touchscreen was found on its own, without `--name`);
- `createswap` showed the panel, created and enabled a 4 GB swapfile (priority 10) and installed the boot hook.

**KernelSU in practice**

- the tools only need `su`; `hl-env` recognizes KernelSU and the messages point to the right app;
- grant Termux in **KernelSU Manager → Superuser** and test with `su -c id`;
- the boot hook lives in `/data/adb/service.d/`, the same scripts folder Magisk uses, which KernelSU also runs at boot.

**Caveats**

- **Boot hook confirmed.** On a real reboot the hook waited for the first unlock and reapplied ZRAM, swapfile and swappiness. To check: `createswap --status` or `su -c 'tail -20 /data/local/tmp/createswap-boot.log'`.
- **`appctl` catalog.** It only knows Google and Samsung apps; MIUI ones (`com.miui.*`, `com.xiaomi.*`) are not cataloged yet. Run [`hl-diag`](ferramentas/hl-diag.md) and open a [device report](https://github.com/C4-Labs/headless-lab/issues/new/choose) to help classify them.
- **MIUI's ZRAM.** MIUI ships its own ZRAM, at priority -2. With it, the swapfile (priority 10) would be used before ZRAM, and `createswap` warns about that in the panel; run `createswap --setup-zram` to recreate ZRAM at priority 100.

## Galaxy J7 Prime (Havoc OS, Android 8.1)

Tested on 2026-12-23: 140/140 suite, `appctl --list`, `battery -j` (temperature from `dumpsys`), `screen-toggle` both ways, `touch-ctl status`, `user-list` and `hl-env`. The kernel has no ZRAM (it uses `vnswap`), so `createswap` only offers a swapfile (checked with `--dry-run`).

The ROM is plain AOSP: no One UI, no Google. So:

- the launcher is **Pixel Launcher** (`com.google.android.apps.nexuslauncher`) and the keyboard is
  AOSP (`com.android.inputmethod.latin`); both are "danger";
- the `servidor-seguro` and `minimo` profiles find almost nothing (they target Facebook, Google and
  Samsung); use **`extras-seguros`**, which covers AOSP, Lineage, Omni and Havoc;
- `pm list packages -U` may not exist on Android 8: `appctl` falls back to `pm list packages`;
- battery temperature comes from several sources (dumpsys, sysfs, Termux:API); see
  [`battery`](ferramentas/battery.md).

To help validate your model, run [`hl-diag`](ferramentas/hl-diag.md) and open a
[device report](https://github.com/C4-Labs/headless-lab/issues/new/choose).
