# Herramientas — visión general

Headless Lab tiene **10 comandos** que cubren cinco áreas: gestión de aplicaciones, memoria,
hardware (pantalla y táctil), observabilidad e identidad. Todos siguen los mismos
patrones de seguridad.

## Mapa rápido

| Comando | Área | Lenguaje | Descripción breve |
|---|---|:--:|---|
| [`appctl`](appctl.md) | Apps | Python | TUI para desactivar/activar apps, perfiles, copias de seguridad y reparación de SystemUI/launcher/teclado |
| [`createswap`](createswap.md) | Memoria | Python | Gestiona ZRAM + swapfile con panel, simulación, reversión y hook de arranque |
| [`battery`](battery.md) | Hardware | Python | Monitor de batería: nivel, temperatura, salud, ciclos, corriente, modo en vivo |
| [`touch-ctl`](touch-ctl.md) | Hardware | Python | Desactiva/activa la pantalla táctil (daemon `EVIOCGRAB`), panel interactivo y bloqueo por áreas |
| [`screen-state`](tela.md) | Hardware | Bash | Informa si la pantalla está encendida o apagada (código de salida para scripts) |
| [`screen-toggle`](tela.md) | Hardware | Bash | Enciende, apaga o alterna la pantalla usando `KEYCODE_WAKEUP`/`SLEEP` |
| [`user-list`](user-list.md) | Observabilidad | Python | Mapa UID → paquetes → procesos → RAM, con filtros y JSON |
| [`labpulse`](labpulse.md) | Observabilidad | Python | Telemetría en Discord (panel en vivo, alertas) y un panel web local |
| [`fk-ctl`](fk-ctl.md) | Identidad | C + Python | Nombres personalizados de usuario/host (LD_PRELOAD), kernel real |
| [`hl-diag`](hl-diag.md) | Portabilidad | Bash | Informe del dispositivo sin datos personales (para el catálogo de puertos y batería) |
| [`hl-env`](hl-env.md) | Portabilidad | Bash | Detecta Android, arquitectura, root y termux-exec; base del instalador |

## Patrones comunes

### Elevación automática a root

Todas las herramientas intentan, en este orden:

1. ejecutar directamente si ya eres root (`id -u == 0`);
2. `su -c` (Magisk, KernelSU o APatch);
3. `sudo`.

**No** necesitas escribir `sudo`. Si todas fallan, la herramienta imprime el motivo
exacto de cada intento (por ejemplo, `su: denied; sudo: not found`) y qué hacer
(por ejemplo, `Open KernelSU Manager > Superuser and grant Termux`; la sugerencia cambia según el root detectado).

### `--dry-run` / `-n`

Simula antes de aplicar. Disponible en `appctl` (perfiles y `--disable`) y
`createswap` (cualquier `--setup-*`). La salida muestra exactamente qué cambiaría.

### `--json`

Salida estructurada para scripts. Disponible en `battery`, `user-list` y en
`createswap` (para el panel de estado). Consulta [Automatización](../automacao.md) para
ver recetas listas para usar.

### Códigos de salida

Casi todas siguen esta convención:

| Código | Significado |
|---|---|
| `0` | éxito |
| `1` | fallo operativo (no se pudo cumplir la solicitud) |
| `2` | no se pudo leer el estado / sin root donde se necesita |
| `3` | sin root (`touch-ctl`) |
| `4` | hardware no encontrado (`touch-ctl`) |
| `64` | uso no válido (argumento incorrecto) |

Uso en scripts:

```bash
if screen-state -q; then
    echo "on — turning off"
    screen-toggle --off -q
fi
```

### Reversibilidad

- `appctl` usa `pm disable-user` / `pm enable` — **nunca desinstala**.
- `createswap` revierte cada paso si un paso posterior falla.
- `touch-ctl` usa un daemon `EVIOCGRAB`: si se cae, el táctil vuelve solo (Vol+ y Vol- durante 3 s también lo liberan).
- `screen-toggle` vuelve a leer el estado y confirma el cambio (idempotente).

## ¿Cuál usar primero?

- **Primera vez en un dispositivo:** `createswap --status` para ver la RAM, y luego
  `appctl --profiles` para entender los perfiles.
- **Servidor en producción:** `appctl --profile servidor-seguro`, y después
  `createswap --setup-zram 1G --install-boot`.
- **Pantalla rota con toque fantasma:** `touch-ctl off` (después de asegurarte de tener acceso SSH).
- **Monitoreo 24/7:** `battery --watch 5` dentro de un `tmux`, o `--json` en un script de alertas.

## Versión

Todas las herramientas responden a `--version` (y las de Python también a `-V`).
`labpulse`, `screen-state`, `screen-toggle` y `touch-ctl` muestran su propia versión;
las demás muestran la versión del paquete, como en `appctl (headless-lab 1.2.1)`.

Accede a la página de cada herramienta desde el menú lateral.
