# fk-ctl

Identidad personalizada de Termux: cambia **solo los nombres mostrados** de usuario, grupo y hostname (`renato@a03core` en lugar de `u0_a123@localhost`), mediante una pequeña biblioteca `LD_PRELOAD` (`libfk`, en C).

!!! success "Lo que sigue siendo real"
    uid/gid, home, shell y **toda la información del kernel** (`uname -r`, `uname -a`, fastfetch). Por ejemplo, `Kernel 4.14.199-27418755-abA032MUBS6CY7` muestra exactamente lo que informa el dispositivo.

## Primeros pasos

```bash
pkg install clang           # compilador (una sola vez)
fk-ctl install              # compila, instala y activa en ~/.bashrc / ~/.zshrc
fk-ctl set user renato
fk-ctl set host a03core
fk-ctl test                 # comprueba lo que está en vigor
```

Abre una nueva sesión (o ejecuta `exec $SHELL`). Los nombres cambian **sin recompilar**: la biblioteca vuelve a leer el archivo en ~1 s.

## Comandos

| Comando | Qué hace |
|---|---|
| `fk-ctl install` | compila `libfk`, crea la configuración y la activa para las nuevas sesiones |
| `fk-ctl set KEY [value]` | establece un nombre (sin valor = vuelve al real) |
| `fk-ctl status` | biblioteca, configuración, activado/desactivado, el `LD_PRELOAD` de la sesión |
| `fk-ctl test [--root]` | muestra usuario, host y kernel con la biblioteca cargada (`--root` mediante `su`) |
| `fk-ctl off` / `on` | desactiva/reactiva para las nuevas sesiones sin desinstalar |
| `fk-ctl uninstall [--purge]` | elimina la biblioteca y el bloque del shell (`--purge` borra la configuración) |

## Configuración

`~/.config/fk/fk.conf`:

| Clave | Efecto |
|---|---|
| `user`, `group` | nombre del usuario/grupo de Termux (el uid de la app) |
| `host` | nombre de host (`hostname`, `uname -n`) |
| `root_user`, `root_group` | nombre mostrado para uid/gid 0 (vacío = `root` real) |
| `uid.N`, `gid.N` | nombre para cualquier uid/gid (p. ej. `uid.2000=shell`) |

Los nombres admiten letras, dígitos, `.`, `_` y `-`.

## Root y `LD_PRELOAD`

- La biblioteca se **añade a** `LD_PRELOAD` de Termux (`libtermux-exec.so`): nunca lo reemplaza.
- Como root, `su` suele limpiar el entorno. Prueba con `fk-ctl test --root`; para una shell root con la biblioteca: `su -c 'LD_PRELOAD=$PREFIX/lib/libfk.so FK_CONF=$HOME/.config/fk/fk.conf sh'` (ajusta las rutas).
- Desactivar para una sola sesión: `FK_DISABLE=1 command`.

## Riesgos y seguridad

Una biblioteca inyectada se ejecuta dentro de **todos** los programas de Termux, por eso `libfk` está diseñada para fallar en silencio y ser fácil de desactivar:

- **Compilar = probar.** `fk-ctl build`/`install` compilan y ejecutan una autoprueba en un proceso separado (26 comprobaciones: nombres, `*_r`, hilos, `fork`, kernel real, `FK_DISABLE`...). Solo si pasa se escribe el sello `libfk.ok`, y el bloque de `~/.bashrc` solo se activa con un sello válido más reciente que la biblioteca.
- **Añade, nunca reemplaza** `LD_PRELOAD` (`termux-exec` se mantiene).
- **Todas las versiones de Android.** Las funciones que la libc antigua no tiene (`getpwnam_r`, etc., antes de Android 9) se emulan; nunca llama a un puntero nulo.
- **Salidas de emergencia:** `FK_DISABLE=1 bash` (una sesión), `fk-ctl off` (todas, en ~1 s), la sesión *Failsafe* de Termux, `fk-ctl uninstall`.
- Compilar necesita `clang`. Sin él, `fk-ctl build` explica qué falta.

```bash
fk-ctl doctor         # diagnostica: biblioteca, sello, bloque, LD_PRELOAD, restos de v1
fk-ctl doctor --fix   # repara (hace copia de seguridad en ~/.config/fk/backup)
fk-ctl build          # solo compila y prueba, sin activar
```

!!! tip "Error en Android 8.1 (J7 Prime y similares)"
    Las versiones antiguas hacían `export LD_PRELOAD=$HOME/libfk.so`, lo que **elimina termux-exec** y rompe `#!/usr/bin/env`. Ejecuta `fk-ctl doctor --fix` y luego `fk-ctl install`.

## Límites

Solo afecta a programas dinámicos que usan libc (`getpwuid`, `uname`, etc.). Los binarios estáticos y las lecturas directas de `/etc/passwd` o `/proc/sys/kernel/hostname` muestran el nombre real. El `sshd` de Termux solo ve los nombres si se inició con la biblioteca en su entorno.
