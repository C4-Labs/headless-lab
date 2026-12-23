# Dispositivos

Estado de cada dispositivo en el que Headless Lab se ha usado o portado. **Validado** = probado en
el dispositivo real; **catálogo** = clasificación hecha a partir de la lista de paquetes, todavía
no probada en el dispositivo.

| Dispositivo | Android / ROM | Estado |
|---|---|---|
| Galaxy A03 Core (SM-A032M) | Android 13 Go (firmware oficial de Samsung), One UI Core, Magisk, Termux | **Validado** (todas las herramientas) |
| **Redmi Note 12 4G (23021RAAEG)** | **Android 13, MIUI 14** (oficial), **KernelSU**, Termux | **Validado** (suite de pruebas 140/140 y herramientas en el dispositivo); hook de arranque de `createswap` confirmado |
| **Galaxy J7 Prime (SM-G610M)** | Android 8.1, Havoc OS (AOSP/Lineage), ARMv8l, Magisk 30.6 | **Validado** (suite de pruebas 140/140 y pruebas manuales en el dispositivo); sin ZRAM en el kernel |

## Redmi Note 12 4G (MIUI 14, Android 13, KernelSU)

Confirmado en un Redmi Note 12 4G (`23021RAAEG`, Snapdragon 685, ≈5.5 GB de RAM, kernel 5.15)
con MIUI 14 oficial y Android 13 con root de **KernelSU**.

**Lo que se verificó en el dispositivo**

- la suite de pruebas (`bash tests/run.sh`, 140 verificaciones) pasó completa;
- `battery`, `screen-state`, `user-list` y `touch-ctl status` funcionaron (la pantalla táctil
  se encontró sola, sin `--name`);
- `createswap` mostró el panel, creó y activó un swapfile de 4 GB (prioridad 10) e instaló el
  hook de arranque.

**KernelSU en la práctica**

- las herramientas solo necesitan `su`; `hl-env` reconoce KernelSU y los mensajes apuntan a la
  app correcta;
- concede a Termux en **KernelSU Manager → Superuser** y prueba con `su -c id`;
- el hook de arranque vive en `/data/adb/service.d/`, la misma carpeta de scripts que usa
  Magisk, y que KernelSU también ejecuta al arrancar.

**Advertencias**

- **Hook de arranque confirmado.** En un reinicio real, el hook esperó el primer desbloqueo y
  volvió a aplicar ZRAM, swapfile y swappiness. Para verificarlo: `createswap --status` o
  `su -c 'tail -20 /data/local/tmp/createswap-boot.log'`.
- **Catálogo de `appctl`.** Solo conoce las apps de Google y Samsung; las de MIUI
  (`com.miui.*`, `com.xiaomi.*`) todavía no están catalogadas. Ejecuta [`hl-diag`](ferramentas/hl-diag.md)
  y abre un [reporte de dispositivo](https://github.com/C4-Labs/headless-lab/issues/new/choose)
  para ayudar a clasificarlas.
- **ZRAM de MIUI.** MIUI trae su propia ZRAM, con prioridad -2. Con ella, el swapfile
  (prioridad 10) se usaría antes que la ZRAM, y `createswap` lo advierte en el panel; ejecuta
  `createswap --setup-zram` para recrear la ZRAM con prioridad 100.

## Galaxy J7 Prime (Havoc OS, Android 8.1)

Probado el 2026-12-23: suite 140/140, `appctl --list`, `battery -j` (temperatura desde
`dumpsys`), `screen-toggle` en ambos sentidos, `touch-ctl status`, `user-list` y `hl-env`. El
kernel no tiene ZRAM (usa `vnswap`), así que `createswap` solo ofrece un swapfile (verificado
con `--dry-run`).

La ROM es AOSP puro: sin One UI, sin Google. Por eso:

- el launcher es **Pixel Launcher** (`com.google.android.apps.nexuslauncher`) y el teclado es
  el de AOSP (`com.android.inputmethod.latin`); ambos aparecen como "danger";
- los perfiles `servidor-seguro` y `minimo` casi no encuentran nada (apuntan a Facebook, Google
  y Samsung); usa **`extras-seguros`**, que cubre AOSP, Lineage, Omni y Havoc;
- `pm list packages -U` puede no existir en Android 8: `appctl` recurre a `pm list packages`;
- la temperatura de la batería sale de varias fuentes (dumpsys, sysfs, Termux:API); consulta
  [`battery`](ferramentas/battery.md).

Para ayudar a validar tu modelo, ejecuta [`hl-diag`](ferramentas/hl-diag.md) y abre un
[reporte de dispositivo](https://github.com/C4-Labs/headless-lab/issues/new/choose).
