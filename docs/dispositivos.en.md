# Devices

State of each device Headless Lab has been used on or ported to. **Validated** = tested on
the real device; **catalog** = classification made from the package list, not yet tested on
the device.

| Device | Android / ROM | State |
|---|---|---|
| Galaxy A03 Core (SM-A032M) | Android 13 Go, One UI Core, Magisk, Termux | **Validated** (all tools) |
| Galaxy J7 Prime (SM-G610M) | Android 8.1, Havoc OS (AOSP/Lineage), ARMv8l, root | **Catalog** (135 packages classified); `appctl` and `battery` await a real test |

## Galaxy J7 Prime (Havoc OS, Android 8.1)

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
