# touch-ctl

!!! success "touch-ctl 2.0"
    Reescrito en Python: el táctil se desactiva mediante un **daemon `EVIOCGRAB`** (si se cae, el táctil **vuelve solo**), con un panel interactivo, bloqueo **por áreas** y diagnósticos completos.

Activa y desactiva la pantalla táctil de forma reversible. Pensado para dispositivos con la pantalla rota que sufren de *ghost touch* (toques fantasma), pero útil siempre que quieras que la pantalla responda solo a tus órdenes (por SSH) y no al ruido físico.

!!! info "Requiere root"
    Lee `/dev/input/eventN` y crea un táctil virtual en `/dev/uinput`. La herramienta pide root por sí misma (directo → `su` → `sudo`).

## En imágenes

!!! note "Capturas simuladas"
    Las imágenes siguientes se generaron en un **entorno simulado** que ejecuta el código real de `touch-ctl` (nombre del dispositivo, rutas y valores son ilustrativos).

### El panel (`touch-ctl panel`)

<div markdown="1" style="text-align:center">
![Panel de touch-ctl: pestaña Panel con el estado del táctil, la pantalla y la carga, y el menú](../img/touch-ctl-painel.en.png){ width="46%" }
![Panel de touch-ctl: pestaña Áreas con el mapa proporcional](../img/touch-ctl-areas.en.png){ width="46%" }
</div>

- **Panel:** estado del táctil, la pantalla y la carga, además del menú (desactivar 30 s, hasta que yo lo active, activar, prueba de bloqueo por áreas, aprender el *ghost touch*, reparar el nodo).
- **Áreas:** el rectángulo bloqueado se dibuja en un mapa **con la proporción del panel táctil**. Es una vista previa **aproximada** (un carácter de terminal es más grande que un píxel), por eso la línea `≈ píxeles táctiles` muestra los valores reales.

### Editar un área, paso a paso

<div markdown="1" style="text-align:center">
![GIF: editar un área con las flechas, escribir coordenadas en % y cancelar con ESC](../img/touch-ctl-areas.en.gif){ width="60%" }
</div>

1. `Enter` empieza a editar (las flechas mueven; `TAB` alterna entre posición y tamaño).
2. `c` abre la línea **x1 y1 x2 y2 en %** (p. ej. `10 20 60 80`) y el mapa sigue lo que escribes.
3. `Enter` **guarda** · `ESC` **cancela** y restaura lo que había.

### Detalles y ayuda

<div markdown="1" style="text-align:center">
![Panel de touch-ctl: pestaña Detalles con resumen, dispositivo, pantalla, energía y batería](../img/touch-ctl-detalhes.en.png){ width="46%" }
![Panel de touch-ctl: pestaña Ayuda](../img/touch-ctl-ajuda.en.png){ width="46%" }
</div>

La pestaña **Detalles** se desplaza con <kbd>↑</kbd>/<kbd>↓</kbd>, <kbd>PgUp</kbd>/<kbd>PgDn</kbd> y <kbd>HOME</kbd>/<kbd>END</kbd>, y muestra "lines X-Y of N". Es la misma información que `touch-ctl -v`.

### Línea de comandos

<div markdown="1" style="text-align:center">
![estado de touch-ctl](../img/touch-ctl-status.en.png){ width="60%" }
</div>

## Uso básico

```bash
touch-ctl status              # ¿táctil activado o desactivado? (salida 0 = activado)
touch-ctl off                 # desactiva (daemon; vuelve solo si se cae)
touch-ctl on                  # reactiva (con las áreas bloqueadas, si las hay)
touch-ctl test 15             # desactiva 15 s y vuelve solo (prueba segura)
touch-ctl panel               # panel interactivo
touch-ctl -v                  # todo: pantalla/suspensión, carga, driver, IRQ, quién abre el nodo
touch-ctl -v --json > info.json   # lo mismo en JSON (funciona con redirección)
touch-ctl off --name NAME     # si tu táctil no se llama "touchpanel"
touch-ctl --lang en status    # mensajes en inglés (o HL_LANG=en)
```

## Bloqueo por áreas

Bloquea solo la región rota y deja funcionando el resto de la pantalla. Los valores son **% del panel (0–100)**, por lo que no dependen de la resolución.

```bash
touch-ctl area preset foto        # la región de la "grieta de la foto" (arriba a la derecha)
touch-ctl area add 52 0 100 70 --name grieta
touch-ctl area list
touch-ctl area mode down          # decide al inicio del contacto (por defecto)
touch-ctl area mode strict        # decide en cada muestra
touch-ctl area learn --time 20 --save   # aprende dónde están los toques fantasma
touch-ctl area on | off | del N | clear
touch-ctl boot on                 # reactiva solo el FILTRO de áreas al arrancar
```

El filtro descarta los toques dentro de las áreas y reenvía el resto mediante un **táctil virtual** (`/dev/uinput`). Solo toma el control después de confirmar que Android ha abierto el táctil virtual; si algo falla, el táctil original sigue funcionando.

## Cómo funciona (y por qué es seguro)

```mermaid
flowchart TD
    A[touch-ctl off] --> B[Busca la pantalla táctil en /sys/class/input]
    B --> C[El daemon root abre el nodo y hace EVIOCGRAB]
    C --> D[Los toques dejan de llegar a Android]
    D --> E[Táctil desactivado]
    E --> F[touch-ctl on]
    F --> G[El daemon termina; el kernel libera el táctil de inmediato]
    C -. "el daemon murió" .-> H[El kernel libera el táctil por sí solo]
    H --> G
    C -. "modo área" .-> I[Filtra los toques y reenvía el resto mediante el táctil virtual]
```

1. **No se borra nada.** El nodo `/dev/input/eventN` sigue existiendo; el daemon solo "agarra" el dispositivo (`EVIOCGRAB`).
2. **A prueba de fallos:** si el daemon muere, el agarre desaparece y el táctil **vuelve**. El método antiguo (`--method node`, que eliminaba el nodo) sigue disponible y recrea el nodo legible por Android.
3. **Salidas de emergencia:** mantén **Vol+ y Vol-** durante 3 s, o `touch /data/local/tmp/touch-ctl.disable` detiene el daemon.
4. **Arranque seguro:** `touch-ctl boot on` reactiva solo el *filtro de áreas* (nunca el bloqueo total).

!!! warning "¿Usas Termux en la pantalla del propio teléfono?"
    Usa `touch-ctl test` (vuelve solo): sin táctil no puedes tocar nada. Un `off` normal es para quien usa SSH.

## Códigos de salida

| Código | Significado | Qué hacer |
|---|---|---|
| `0` | éxito | — |
| `1` | la operación falló | lee el mensaje; prueba `touch-ctl on` |
| `2` | uso no válido | `touch-ctl --help` |
| `3` | sin root | Magisk → Superuser → Termux |
| `4` | táctil no encontrado | usa `--name` |

## `--name` para otro hardware

El valor por defecto es `touchpanel` (común en Unisoc/Samsung Go). Si el tuyo es distinto, ejecuta `touch-ctl status`: el mensaje lista los dispositivos de entrada que encontró. Usa, por ejemplo, `touch-ctl off --name fts_ts`, o hazlo permanente:

```bash
echo 'export TOUCH_NAME=fts_ts' >> ~/.bashrc
```

## Problemas frecuentes

| Síntoma | Causa y solución |
|---|---|
| `PermissionError` al guardar un área | la carpeta de configuración pertenece a root. La versión actual guarda mediante `su` automáticamente; actualiza con `git pull && ./install.sh`. |
| `touch-ctl -v --json > file` generó 0 bytes | root no pudo escribir en el archivo redirigido. Corregido: la salida ahora se reenvía a través de tu propia shell. |
| Borré el preajuste por error | `p` en la pestaña Áreas (o `touch-ctl area preset foto`) lo vuelve a crear. |
| Android no lee el nodo | Pestaña Panel → **Repair /dev/input node** (o `touch-ctl repair`). |
| El área muestra números de una sesión anterior | las estadísticas solo se muestran mientras el daemon está en marcha. |

## Archivos

| Ruta | Qué es |
|---|---|
| `/data/local/tmp/touch-ctl/config.json` | áreas y modo de filtro |
| `/data/local/tmp/touch-ctl/daemon.{pid,log}` · `stats.json` | daemon: PID, registro y estadísticas |
| `/data/local/tmp/touch-ctl.state` | estado guardado (compatible con `appctl`) |
| `/data/local/tmp/touch-ctl.disable` | crea este archivo para detener el daemon |
| `/data/adb/service.d/touch-ctl-boot.sh` | hook de arranque (`boot on`) |

## Variables de entorno

| Variable | Valor por defecto | Qué es |
|---|---|---|
| `TOUCH_NAME` | `touchpanel` | nombre de la pantalla táctil en sysfs |
| `HL_LANG` | `pt` | idioma de los mensajes (`pt` o `en`) |
| `TOUCH_WORKDIR` | `/data/local/tmp/touch-ctl` | carpeta de trabajo |
| `TOUCH_STATE` · `TOUCH_KILL` | ver arriba | archivos de estado y de emergencia |
| `TOUCH_SYS_INPUT` · `TOUCH_DEV_INPUT` | `/sys/class/input` · `/dev/input` | raíces de sysfs y de nodos (pruebas) |

## Ver también

- [Seguridad](../seguranca.md): la justificación de "no lo toques si no puedes deshacerlo".
- [Solución de problemas](../troubleshooting.md): el táctil quedó desactivado y se cortó SSH.
- [Arquitectura](../arquitetura.md): dónde encaja `/dev/input` en la pila de Android.
