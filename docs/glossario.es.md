# Glosario

Términos técnicos usados en esta documentación y en el código. En orden alfabético.

## AID

**Android ID**: un UID fijo reservado por AOSP para roles específicos del sistema.
Ejemplos: `0` = root, `1000` = system, `1001` = radio, `1010` = wifi, `2000` =
shell. Las apps que instalas empiezan en `10000` (`u0_a0`, `u0_a1`, ...). `user-list`
conoce estos nombres mediante la tabla `AID_NAMES`.

## AnyDesk

App de escritorio remoto. Es útil cuando la pantalla del dispositivo funciona pero no quieres
o no puedes estar físicamente presente. Requiere que SystemUI y el launcher estén activos: si
los desactivaste con `appctl --profile minimo`, AnyDesk deja de funcionar.
`appctl --profile ui` los vuelve a activar.

## AOD / Doze

**Always-On Display** / **Doze**: modos de ahorro de energía de Android en los que la pantalla
muestra información mínima (hora, notificaciones) a intervalos. `screen-state` cuenta estos
estados como "apagada" (no como "encendida").

## bootloop

Estado en el que el dispositivo se reinicia en bucle sin llegar nunca al launcher.
Headless Lab está diseñado para **nunca** causar un bootloop: ningún hook de arranque termina
con error. Consulta [Solución de problemas](troubleshooting.md#bootloop) para la recuperación.

## `cmd` vs `pm`

`pm` es el frontend clásico de PackageManager. `cmd package list` es el frontend nuevo.
Ambos funcionan; `pm` está disponible en más equipos.

## dumpsys

Comando de Android que imprime el estado de un servicio del sistema. Lo usan casi todas las
herramientas:

- `dumpsys power` → estado de la pantalla (`mWakefulness`), mantener encendido;
- `dumpsys battery` → nivel, corriente, salud;
- `dumpsys input` → dispositivos de entrada que reconoce Android;
- `dumpsys activity activities` → actividad en primer plano.

Requiere root para la mayor parte de la salida útil.

## Ghost touch

Toques fantasma: la pantalla registra toques que nadie hizo, normalmente por un vidrio roto o
un problema del controlador táctil. `touch-ctl off` lo soluciona desactivando la pantalla
táctil cuando solo usas el dispositivo por SSH.

## input keyevent

Comando de Android que envía un evento de tecla. Códigos útiles:

| Código | Nombre | Efecto |
|---|---|---|
| `3` | `KEYCODE_HOME` | botón de inicio |
| `4` | `KEYCODE_BACK` | botón de atrás |
| `26` | `KEYCODE_POWER` | botón de encendido (alterna) |
| `220` | `KEYCODE_BRIGHTNESS_DOWN` | bajar el brillo |
| `221` | `KEYCODE_BRIGHTNESS_UP` | subir el brillo |
| `223` | `KEYCODE_SLEEP` | apagar la pantalla (idempotente) |
| `224` | `KEYCODE_WAKEUP` | encender la pantalla (idempotente) |

## KEYCODE_WAKEUP / KEYCODE_SLEEP

Diseñados para automatización. A diferencia de `KEYCODE_POWER` (que alterna), estos son
**idempotentes**: `WAKEUP` siempre enciende, `SLEEP` siempre apaga, sin importar el estado
previo. `screen-toggle` los usa como primera opción.

## lz4 / zstd / lzo

Algoritmos de compresión que soporta ZRAM:

| Algoritmo | Relación típica | CPU | Recomendación |
|---|---|---|---|
| `lzo` | ~2.0x | muy baja | heredado, evitar |
| `lzo-rle` | ~2.0x | muy baja | heredado |
| `lz4` | ~2.5x | baja | **valor predeterminado recomendado** |
| `zstd` | ~3.0x–3.5x | media | si te sobra CPU |

En ARM de 32 bits con 2 GB de RAM, `lz4` es el punto óptimo: compresión razonable con un impacto
mínimo en el tiempo de acceso al swap.

## Magisk

Framework de root para Android. Mantiene intacta la partición del sistema (no modifica
`/system` directamente) y parchea `boot.img` para inyectar su daemon. Funciones relevantes para
Headless Lab:

- concede o deniega root por app (Superuser);
- ejecuta scripts en `/data/adb/post-fs-data.d/` (justo después de montar `/data`);
- ejecuta scripts en `/data/adb/service.d/` (después de completar el arranque);
- tiene módulos para modificaciones del sistema.

## KernelSU

Solución de root basada en el kernel: el código de root se ejecuta dentro del kernel (compilado
en un kernel personalizado o cargado como módulo), y la app **KernelSU Manager** concede root
app por app, en su pestaña Superuser. Para Headless Lab es equivalente a Magisk: las
herramientas solo necesitan `su`, y `hl-env` reconoce KernelSU. Los scripts de arranque comunes
viven en `/data/adb/service.d/`, la misma carpeta que usa Magisk. Confirmado en un Redmi Note 12
con MIUI 14; consulta [Dispositivos](dispositivos.md).

## mknod

Comando de Unix que crea un "nodo de dispositivo": un archivo especial en `/dev` que el kernel
usa para comunicarse con el hardware. Sintaxis:

```bash
mknod /dev/input/event3 c 13 66
# c = dispositivo de caracteres, 13 = major, 66 = minor
```

`touch-ctl` recrea el nodo `/dev/input/eventN` con `mknod`, usando el `major:minor` leído de
sysfs, para restaurar el táctil sin reiniciar.

## mWakefulness

Propiedad interna del PowerManager de Android. Valores:

- `Awake`: pantalla encendida y activa;
- `Asleep`: pantalla apagada;
- `Dreaming`: protector de pantalla activo (daydream);
- `Dozing`: AOD o Doze activo.

`screen-state` lee esta propiedad mediante `dumpsys power`.

## PEP 668

PEP de Python que impide el `pip install` directo en entornos administrados por el sistema
(a partir de Python 3.11). En Termux se manifiesta como
`error: externally-managed-environment`. Solución: `pip install --break-system-packages`.

## pm disable-user / pm enable

Comandos del PackageManager de Android. `disable-user --user 0 <pkg>` oculta la app para el
usuario principal (UID 0) pero **mantiene el APK instalado**. `enable` la vuelve a activar.
Es reversible; se prefiere sobre `uninstall` para limpiar el sistema.

## RSS

**Resident Set Size**: cantidad de RAM física que usa un proceso (sin contar el swap). `user-list`
suma el RSS de todos los procesos de un UID para mostrar "cuánta RAM consume este usuario".
Unidad: KB.

## su -c

Sintaxis de `su` (Magisk, KernelSU) para ejecutar un comando como root:

```bash
su -c 'id -u'   # imprime 0
su -c 'pm disable-user --user 0 com.android.chrome'
```

A diferencia de `sudo CMD` (escritorio Linux), `su -c` acepta una cadena de shell completa.
Las herramientas de Headless Lab pasan el comando en una sola cadena.

## swapfile

Archivo en `/data/swapfile` que se usa como swap tradicional. Es más lento que ZRAM (escrituras
en flash frente a RAM comprimida), pero:

- sobrevive al reinicio (hasta que se vuelva a activar);
- puede ser grande (limitado al 40% del espacio libre de `/data`);
- no consume RAM para la compresión.

`createswap` usa prioridad 10: solo entra en acción cuando la ZRAM se llena.

## swappiness

Parámetro del kernel de Linux (0–100) que controla con qué agresividad el kernel mueve páginas
al swap frente a descartar la caché de archivos.

- `0`: casi nunca usa swap (prefiere descartar caché);
- `60`: valor predeterminado;
- `100`: usa swap siempre.

Para un servidor con poca RAM y mucho swap (ZRAM), los valores de 60 a 100 funcionan bien.
En dispositivos con mucha RAM, 10–30 reduce el swap innecesario.

## sysfs

Sistema de archivos virtual del kernel de Linux montado en `/sys`. Expone el estado del
hardware y la configuración de los dispositivos como archivos de texto. Headless Lab lo usa en:

- `/sys/class/input/event*/device/name`: nombres de los dispositivos de entrada;
- `/sys/class/input/event*/dev`: major:minor;
- `/sys/block/zram0/comp_algorithm`: algoritmo de compresión;
- `/sys/block/zram0/disksize`: tamaño de la ZRAM.

## SystemUI

Componente de Android que dibuja la barra de estado, las notificaciones, la barra de navegación
(gestual o de 3 botones), los ajustes rápidos y el fondo de pantalla. Paquete:
`com.android.systemui`. Si lo desactivas (con `appctl --profile minimo`), pierdes todo eso: el
dispositivo queda solo con el fondo de pantalla y las apps. Es útil para un modo headless puro.
Para reactivarlo usa `appctl --profile ui` o `appctl --repair --all`.

## Termux

App que ofrece un entorno Linux (shell, Python, etc.) dentro del sandbox de apps de Android.
No es un emulador: es Linux real ejecutándose en el espacio de usuario de Android, sin VM.
Versión recomendada: F-Droid o los releases de GitHub (la de Play Store está obsoleta).

## UID / `u0_aNN`

**User ID**: en Android, cada app instalada se ejecuta bajo un UID único. Las apps del sistema
tienen UID fijos (0, 1000, 1001...). Las apps que instalas empiezan en `10000` y se muestran
como `u0_a0`, `u0_a1`, ..., `u0_a200`, etc. Termux sin root se ejecuta como uno de estos
(`u0_aNN`); con root, pasa a `uid=0`.

## ZRAM

Dispositivo de bloques (normalmente `/dev/block/zram0`) que funciona como swap **dentro de la
propia RAM**, comprimiendo las páginas con lz4/zstd. Ventajas:

- no escribe en la flash (menos desgaste);
- acceso mucho más rápido que el de un swapfile;
- comprime de 2x a 3.5x (una página de 4 KB ocupa de 1 a 2 KB).

Desventajas:

- está limitada por la RAM total (no conviene una ZRAM mayor a ~50% de la RAM sin presión);
- consume CPU para comprimir y descomprimir.

`createswap` da prioridad a la ZRAM (100) sobre el swapfile (10).

## Ver también

- [Arquitectura](arquitetura.md): dónde encaja cada término en el flujo.
- [Herramientas](ferramentas/index.md): uso práctico.
