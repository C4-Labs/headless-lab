# createswap

Gestor de **ZRAM** + **swapfile** con un panel de estado, simulación (`--dry-run`),
reversión automática y un hook de arranque seguro (Magisk y KernelSU).

!!! info "Requiere root"
    Lee `/proc/swaps` y `/sys/block/zram*`, escribe en `/data/swapfile` y configura
    ZRAM mediante sysfs — todo con root vía `su -c` o `sudo`.

<div markdown="1" style="text-align:center">
![Panel de createswap](../img/createswap-painel.en.png){ width="70%" }
</div>

*Capturas reales del dispositivo.*

## Regla de oro

> **ZRAM (prioridad 100) se usa primero; el swapfile (prioridad 10) solo después.**

En la práctica: las páginas poco usadas van a ZRAM (comprimidas en RAM, rápido) y solo
desbordan al swapfile en `/data` (lento pero persistente y más grande) cuando ZRAM
se llena.

## Uso básico

```bash
createswap                      # menú interactivo con el panel
createswap --status             # solo el panel
createswap --setup-zram 50%     # ZRAM con el 50% de la RAM (prioridad 100)
createswap --setup-swap 1G -n   # simula un swapfile de 1 GB (no aplica)
createswap --setup-zram 1G --setup-swap 2G --install-boot   # aplica y reaplica al arrancar
createswap --clear              # elimina el swapfile
createswap --clear zram         # elimina solo ZRAM
createswap --clear all          # elimina todo
createswap --uninstall-boot     # elimina el hook de arranque
```

## El panel (`--status`)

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

### Campos explicados

| Campo | Qué mide |
|---|---|
| **Total / In use / Available** | RAM física; `MemAvailable` de `/proc/meminfo` |
| **Free / cache** | `MemFree` / `Cached`: buffers reales, recuperables |
| **Algorithm** | Compresor de ZRAM (se recomienda `lz4`; `zstd` comprime más pero usa más CPU) |
| **Data → compressed** | Bytes escritos en ZRAM frente a los bytes reales en RAM: la relación es la ganancia |
| **RAM consumed** | Cuánta RAM está usando realmente ZRAM (descomprimido + metadatos) |
| **swappiness** | Cuánto prefiere el kernel usar swap frente a descartar caché (por defecto 60) |
| **Swapfile max** | Límite de tamaño del swapfile: **40% del espacio libre en `/data`** |
| **Memory pressure** | `psi mem avg10`: cuánta presión ha sufrido la memoria en los últimos 10 s |
| **Boot hook** | Si el hook de arranque (`service.d`, Magisk o KernelSU) que vuelve a aplicar el swap está instalado |

## Opciones detalladas

### `--setup-zram <size>`

Crea y activa el dispositivo ZRAM. `<size>` acepta `%` (porcentaje de RAM),
`G`, `M` o bytes directos.

```bash
createswap --setup-zram 50%       # la mitad de la RAM (recomendado para 2 GB)
createswap --setup-zram 1G        # 1 GB fijo
createswap --setup-zram 1G --zram-algo zstd   # usa zstd en lugar de lz4
```

Siempre usa **prioridad 100**: primero en la cola de swap.

### `--setup-swap <size>`

Crea un swapfile en `/data/swapfile`. Limitado al **40% del espacio libre en
`/data`**: si pides más, `createswap` recalcula y avisa.

```bash
createswap --setup-swap 1G
createswap --setup-swap 2G -n     # simula
```

Siempre usa **prioridad 10**: solo entra en acción cuando ZRAM se llena.

### `--swappiness <N>`

Establece `vm.swappiness` (de 0 a 100; el valor recomendado es 60). Por encima de 80, `createswap` avisa
de que el valor es agresivo.

```bash
createswap --swappiness 60 -n     # simula
```

### `--install-boot`

Instala el hook de arranque (`/data/adb/service.d/99-createswap.sh`, la carpeta de scripts de Magisk
y KernelSU) que vuelve a aplicar ZRAM + swapfile (y swappiness, si lo indicaste) en cada
arranque. **Idempotente**: si ya está instalado, solo actualiza la configuración.

### `--clear [target]`

Elimina lo que se configuró. Sin argumento: solo el swapfile. Con `zram`: solo
ZRAM. Con `all`: los dos. El hook de arranque solo se elimina con `--uninstall-boot`.

Antes de cualquier `swapoff`, `createswap` comprueba si hay RAM libre suficiente para recibir
las páginas que estaban en swap. Si no la hay, **cancela con un aviso** en lugar de
provocar un OOM-kill en el dispositivo.

### `--no-apply`

Junto con `--install-boot`, instala solo el hook sin tocar el swap ahora: la configuración
se aplica en el próximo arranque. Útil cuando el bloqueo anti-OOM impide el `swapoff` de una ZRAM en uso.

```bash
createswap --setup-zram 100% --zram-algo lz4 --setup-swap 4G --install-boot --no-apply
```

## Kernels con ZRAM writeback

Algunos dispositivos usan ZRAM con *writeback* (parte de los datos va al almacenamiento):
kernels de Samsung como el del Galaxy A03 Core y las "extensiones de memoria" de algunos
fabricantes. En el A03 Core, reiniciar la ZRAM en este modo para cambiar su tamaño **colgó el
kernel y reinició el dispositivo**.

Cuando detecta writeback, `createswap`:

- nunca hace reset de la ZRAM ni cambia su tamaño o algoritmo (rechaza la petición);
- sigue ajustando la prioridad (`swapoff`/`swapon`, sin `mkswap`), el swapfile y swappiness;
- con `--clear zram`, solo ejecuta `swapoff`.

Para ajustar solo la prioridad, repite el tamaño actual, que aparece en el mensaje de rechazo
(p. ej. `createswap --setup-zram 3072`). `--force-zram-reset` omite la protección, bajo tu
propio riesgo.

## Hook de arranque (Magisk y KernelSU)

Comportamiento **anti-bootloop**:

1. se ejecuta en segundo plano y espera 20 s; si existe `/data/local/tmp/createswap.disable`, no hace nada;
2. espera a que el sistema arranque (`sys.boot_completed=1`, hasta 2 min);
3. espera a que Python de Termux y el script estén disponibles (hasta 10 min), porque
   los datos de Termux solo se abren tras el primer desbloqueo del dispositivo;
4. aplica ZRAM + swapfile en el orden correcto, con las opciones que pasaste a `--install-boot`;
5. registra todo en `/data/local/tmp/createswap-boot.log`;
6. **siempre termina con `exit 0`**: nunca interrumpe el arranque.

Si el dispositivo se reinicia mientras el hook se ejecuta (o en el minuto siguiente), el hook
**se desactiva solo** en el siguiente arranque y registra el error. Una vez resuelta la causa,
ejecuta `--install-boot` otra vez. Un hook instalado por una versión anterior solo obtiene esta
protección al reinstalarlo.

!!! info "KernelSU (Redmi Note 12, MIUI 14)"
    El hook está en la misma carpeta que la de Magisk (`/data/adb/service.d/`), que KernelSU
    también ejecuta al arrancar. En la primera prueba se ejecutó, pero Termux seguía bloqueado y el
    registro anotó "system not ready or files missing"; por eso se añadió el paso 3. Aún falta
    confirmarlo en un reinicio real. Para comprobarlo:
    `su -c 'tail -20 /data/local/tmp/createswap-boot.log'` y `cat /proc/swaps`.

### Cómo desactivarlo

Tres caminos, del más elegante al más brusco:

```bash
createswap --uninstall-boot                              # elimina el hook
touch /data/local/tmp/createswap.disable                 # indicador: el hook se salta
rm /data/adb/service.d/99-createswap.sh                      # eliminación manual
```

El indicador `createswap.disable` es útil para diagnósticos: el hook sigue
instalado pero no hace nada. Elimina el archivo para volver a activarlo.

## Reversión

Si algún paso de `--setup-zram` / `--setup-swap` falla a mitad de camino, `createswap`
deshace lo que ya había hecho:

- ¿creó el swapfile pero `mkswap` o `swapon` falló? — elimina el archivo.
- ¿falló a mitad de la reconfiguración de la ZRAM? — vuelve al tamaño y algoritmo anteriores.
- ¿falló después de cambiar `swappiness`? — restaura el valor anterior.

## Autocompletado

```bash
pip install argcomplete
createswap --completion
```

Después, TAB completa `--setup-zram`, `--setup-swap`, los tamaños, `--clear
zram`, etc.

## Recomendaciones según el perfil del dispositivo

| RAM | ZRAM recomendada | Swapfile | Motivo |
|---|---|---|---|
| 1 GB | 50% (512 MB) | 1 GB | Android Go necesita margen para las apps |
| 2 GB | 50% (1 GB) | 1–2 GB | Punto óptimo para servidor SSH + Python |
| 3 GB | 33% (1 GB) | opcional | ZRAM suele bastar |
| 4+ GB | 25% | no necesario | El kernel se gestiona bien por sí solo |

## Ver también

- [Arquitectura](../arquitetura.md) — diagrama de dónde encaja el swap en la pila.
- [Glosario](../glossario.md) — ZRAM, swapfile, swappiness, lz4 vs zstd.
- [Solución de problemas](../troubleshooting.md) — el swap no se activa, bootloop tras install-boot.
