# Solución de problemas

Diagnóstico por síntoma. Cada sección indica la causa más probable, cómo confirmarla y cómo
resolverla, con comandos listos para copiar y pegar.

!!! danger "Si el dispositivo está en bootloop"
    Ve directo a [Bootloop](#bootloop). Si no tienes acceso por SSH/ADB, mantén presionado el
    botón de encendido unos 10 s para forzar el reinicio; entra en recovery (Volumen Arriba +
    Encendido) y haz `adb sideload` de una ROM o imagen de fábrica si hace falta.

## Índice de síntomas

- [Sin root](#sin-root)
- [Pantalla táctil sin respuesta tras `touch-ctl off`](#pantalla-tactil-no-responde)
- [Swap/ZRAM no se activa](#swapzram-no-se-activa)
- [Bootloop tras `--install-boot`](#bootloop)
- [SystemUI ausente (sin barra, sin notificaciones)](#systemui-ausente)
- [La pantalla no cambia de estado](#la-pantalla-no-cambia)
- [appctl no muestra apps](#appctl-no-lista)
- [`rich` no se instala](#rich-no-se-instala)
- [Los comandos desaparecen tras reiniciar](#los-comandos-desaparecen)

---

## Sin root

**Síntoma:** todas las herramientas dicen "no root" o te piden abrir tu app de root (Magisk,
KernelSU...).

**Confirma:**

```bash
su -c id
# si pide permiso en pantalla y lo denegaste, falla
```

**Causa más probable:** tu app de root (Magisk o KernelSU) no concedió acceso a Termux.

**Solución en Magisk:**

1. Abre la app de Magisk → pestaña **Superuser**.
2. Busca **Termux** en la lista.
3. Toca el ícono de llave y ponlo en **Allow**.
4. (opcional) Toca los ajustes junto a Termux y pon **request timeout: 10 minutes** o
   **forever**, para que `cron` no se quede colgado.
5. Prueba de nuevo: `su -c id` debería imprimir `uid=0(root)`.

**Solución en KernelSU:**

1. Abre **KernelSU Manager** → pestaña **Superuser**.
2. Activa **Termux** en la lista.
3. Prueba de nuevo: `su -c id` debería imprimir `uid=0(root)`.

**Si Magisk no aparece en la app:**

- Magisk puede estar oculto (renombrado como "com.apple.magisk" o algo similar). Ábrelo
  mediante el ícono disfrazado.
- O el root se perdió por una actualización OTA. Reinstala Magisk desde recovery.

---

## Pantalla táctil no responde

**Síntoma:** tras `touch-ctl off`, la pantalla no reacciona a los toques.

**Es el comportamiento esperado.** `off` deja un daemon de root "capturando" la pantalla táctil
(`EVIOCGRAB`), y Android deja de recibir toques. **La pantalla sigue mostrando imagen**, solo se
desactiva el táctil. Si el daemon muere, el táctil **vuelve solo**. Para probar con seguridad,
usa `touch-ctl test 15`.

**Salida de emergencia:** mantén presionados **Vol+ y Vol-** durante 3 s (o crea
`/data/local/tmp/touch-ctl.disable`) y el táctil queda liberado.

**Recuperar (en orden de preferencia):**

```bash
# 1. por SSH (ya conectado)
ssh user@ip 'touch-ctl on'

# 2. por ADB
adb shell touch-ctl on

# 3. por teclado físico (OTG o Bluetooth): abre Termux y escribe
touch-ctl on

# 4. último recurso: reiniciar
# mantén presionado el encendido unos 10 s; el daemon desaparece tras el reinicio y el táctil vuelve
```

**Si Android ya no lee el táctil (nodo perdido):**

```bash
touch-ctl repair      # recrea /dev/input/eventN y confirma que Android lo abrió
touch-ctl -v          # muestra quién abre el nodo, el driver, la IRQ y el estado de la pantalla
```

**Errores comunes del panel y de `-v`:**

| Mensaje | Solución |
|---|---|
| `PermissionError` al guardar el área | actualiza (`git pull && ./install.sh`): la versión actual guarda a través de `su` |
| `touch-ctl -v --json > file` genera 0 bytes | corregido en la versión actual (la salida pasa por tu propia shell) |
| `su -c "touch-ctl ..."` no encuentra el comando | usa la ruta completa (`su -c "$(command -v touch-ctl) ..."`) o simplemente ejecuta `touch-ctl`, que pide root por sí mismo |

**Si no recuerdas el nombre del dispositivo:**

```bash
su -c 'for d in /sys/class/input/event*/; do echo "$(basename $d): $(cat $d/device/name 2>/dev/null)"; done'
```

Busca algo como `touchpanel`, `fts_ts`, `goodix_ts`, `sec_ts`: el nombre de tu pantalla táctil.

---

## Swap/ZRAM no se activa

**Síntoma:** `createswap --setup-zram 1G` falla, o `createswap --status` muestra "State: ❌ Not active".

**Confirma:**

```bash
cat /proc/swaps          # debería listar /dev/block/zram0
ls -l /dev/block/zram0   # ¿existe?
cat /sys/block/zram0/disksize   # 0 = no configurado
```

**Causas y soluciones:**

| Causa | Síntoma | Solución |
|---|---|---|
| El kernel no soporta ZRAM | `cat /proc/crypto` no lista lz4 | Consulta los algoritmos soportados: `cat /sys/block/zram0/comp_algorithm` |
| `mkswap` falló | registro de `createswap` | Ejecuta con `--verbose` si está disponible, o cambia el algoritmo (`--zram-algo lzo`) |
| `swapon` denegado (root) | "Operation not permitted" | Confirma que eres root: `id -u` debe dar 0 |
| Ya hay otro dispositivo de swap activo | `/proc/swaps` muestra otra entrada | Primero `createswap --clear all` |
| No hay RAM libre suficiente para `swapoff` | `createswap --clear` aborta | Libera RAM (cierra apps) e inténtalo de nuevo |

**La ZRAM desaparece tras el arranque:**

- No ejecutaste `--install-boot`. Hazlo así:
  ```bash
  createswap --setup-zram 1G --install-boot
  ```

**El hook de arranque se ejecutó pero la ZRAM no se levantó:**

```bash
# revisa el registro
cat /data/local/tmp/createswap-boot.log

# fuerza la ejecución manual del hook
su -c 'sh /data/adb/service.d/99-createswap.sh'
```

Si el registro dice que el sistema no está listo o faltan archivos, Termux seguía bloqueado cuando
se ejecutó el hook: con el cifrado de Android, los datos de Termux solo se abren tras el primer
desbloqueo. El hook actual espera hasta 10 minutos por eso; desbloquea el dispositivo y revisa
`cat /proc/swaps` de nuevo unos minutos después. Si tu hook viene de una versión antigua,
actualiza el repositorio y vuelve a ejecutar `createswap --install-boot`.

---

## Bootloop

**Síntoma:** el dispositivo se reinicia en bucle y nunca llega al launcher.

**Si tienes ADB:**

```bash
# entra en recovery (Volumen Arriba + Encendido)
# luego, en recovery, activa ADB sideload o shell
adb shell

# desactiva el hook de createswap
touch /data/local/tmp/createswap.disable
# O elimina el archivo del hook
rm /data/adb/service.d/99-createswap.sh
```

Reinicia. Si el bootloop lo causó el hook, debería arrancar con normalidad.

**Si no tienes ADB (Magisk está oculto y el recovery es el de fábrica):**

1. Entra en recovery (Volumen Arriba + Encendido).
2. Haz "Wipe cache partition" (NO borres los datos).
3. Prueba a reiniciar. Si persiste:
4. "Reboot to bootloader" → fastboot → vuelve a flashear el `boot.img` de fábrica (sin Magisk).
5. Reinstala Magisk parcheando el boot.img.

En **KernelSU** el procedimiento es el mismo: vuelve a flashear el `boot.img` original (o el kernel),
sin KernelSU, y vuelve a instalarlo después.

**Si el bootloop empezó tras `appctl --profile minimo`:**

El perfil `minimo` desactiva SystemUI. Lo más probable es que el dispositivo **no esté en bootloop**:
está esperando SSH porque ya no tiene interfaz. Conéctate por SSH/ADB y ejecuta:

```bash
appctl --profile ui    # reactiva SystemUI, launcher y teclado
# o
appctl --repair --all
```

---

## SystemUI ausente

**Síntoma:** no hay barra de estado, ni botones de navegación, ni notificaciones. La pantalla
solo muestra el fondo de pantalla.

**Causa:** tú (o un perfil) desactivaste SystemUI o uno de sus componentes.

**Confirma:**

```bash
appctl --repair
# mostrará SystemUI como "⚠ fixable"
```

**Solución:**

```bash
appctl --repair --all
# o, solo SystemUI:
pm enable com.android.systemui
am force-stop com.android.systemui
# SystemUI se reinicia por sí solo
```

Si el launcher también desapareció:

```bash
pm enable com.android.launcher3  # o el paquete de tu launcher
```

---

## La pantalla no cambia

**Síntoma:** `screen-toggle --off` dice "la pantalla no cambió ni después del botón de encendido".

**Causas:**

1. **Una app en primer plano impide que se duerma** (video, navegación, llamada).
2. **Mantener encendido activo** en Opciones de desarrollador → la pantalla queda encendida mientras carga.
3. **Modo de accesibilidad / kiosk** que impide `KEYCODE_SLEEP`.

**Confirma (2):**

```bash
settings get global stay_on_while_plugged_in
# 1 = se mantiene encendida mientras carga; 7 = siempre
```

**Solución:**

```bash
# desactiva "mantener encendido"
settings put global stay_on_while_plugged_in 0

# fuerza el modo suspensión
input keyevent KEYCODE_SLEEP   # 223
# o el botón de encendido
input keyevent KEYCODE_POWER   # 26 (no recomendado, alterna)
```

Si una app lo bloquea, fuerza su cierre:

```bash
# mira qué app está en primer plano
dumpsys activity activities | grep mResumedActivity
# fuerza el cierre de la app
am force-stop <package>
```

---

## appctl no lista

**Síntoma:** `appctl --list` muestra una lista vacía.

**Confirma:**

```bash
su -c 'pm list packages -U' | head
# si vuelve vacío, pm está roto
```

**Causas:**

- **Sin root y Termux no ve los paquetes:** raro, pero en Android 13+ Go, `pm` sin root a veces
  solo lista las apps de Termux.
- **Binario de `pm` corrupto:** raro.

**Solución:**

```bash
su -c 'pm list packages'   # confirma que pm funciona con root
# si sigue vacío incluso con root, prueba:
su -c 'cmd package list packages'
```

Si persiste, `appctl` probablemente deba ejecutarse de nuevo con root explícito mediante
`su -c 'appctl --list'`.

---

## rich no se instala

**Síntoma:** `pip install rich` falla con `error: externally-managed-environment`.

**Causa:** PEP 668: pip se niega a instalar en un entorno administrado por el sistema.

**Solución:**

```bash
pip install --break-system-packages rich
# o, si usas un entorno virtual:
python -m venv ~/venv
source ~/venv/bin/activate
pip install rich
# pero tienes que activar el entorno antes de cada uso
```

---

## Los comandos desaparecen

**Síntoma:** tras reiniciar, `appctl` y demás dicen "command not found".

**Confirma:**

```bash
ls -l $PREFIX/bin/appctl
# si el enlace simbólico apunta a una ruta que no existe, está roto
```

**Causas:**

1. **Se movió el clon:** moviste `~/headless-lab` a otra carpeta; los enlaces se rompieron.
2. **El clon está en `~/storage`:** el almacenamiento compartido (FUSE) no permite ejecutar
   scripts; `install.sh` lo advierte.

**Solución:**

```bash
# mueve el clon a ~
mv ~/storage/headless-lab ~/headless-lab

# reinstala
cd ~/headless-lab && ./install.sh
```

Si no puedes moverlo (permisos), vuelve a clonar:

```bash
rm -rf ~/storage/headless-lab
git clone https://github.com/C4-Labs/headless-lab.git ~/headless-lab
cd ~/headless-lab && ./install.sh
```
