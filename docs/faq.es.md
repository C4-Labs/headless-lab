# Preguntas frecuentes

Preguntas frecuentes. Si la tuya no está aquí, abre un
[issue](https://github.com/C4-Labs/headless-lab/issues).

## ¿Funciona sin root?

**No, para la mayoría de las cosas.** Las herramientas tocan `pm`, `dumpsys`, `input keyevent`,
`mknod` y `sysfs`, y todo eso requiere root.

Excepciones:

- `battery` funciona parcialmente sin root (muestra nivel, temperatura y voltaje,
  pero no corriente ni ciclos);
- `user-list` funciona parcialmente (lista las apps de Termux, algunos paquetes visibles,
  pero no todos los procesos);
- `appctl --list` lee solo lo que Termux ve sin root (lista corta).

Si no tienes root, Headless Lab no te va a servir.

## ¿Funciona en cualquier Android?

**Probablemente**, si es Android 10+ con root de Magisk o KernelSU. Se validó en un Galaxy A03
Core (Android 13 Go, Magisk) y en un Redmi Note 12 (MIUI 14, Android 13, KernelSU); consulta
[Dispositivos](dispositivos.md). Pero:

- el **catálogo de apps de `appctl`** es específico de Samsung/Google Go; en otras marcas
  (el MIUI de Xiaomi todavía no está catalogado), la mayoría de los paquetes listados
  no existirán;
- el **nombre de la pantalla táctil** (`touchpanel`) puede ser otro; usa `--name` o
  `TOUCH_NAME`;
- **Android 14+** puede tener cambios en `pm disable-user` para algunos paquetes críticos;
- **Android 12+** con PHA-AS (Play Health Auto-Protect) puede volver a activar apps que
  desactivaste, en algunos casos.

Los reportes de otros dispositivos son bienvenidos en los issues.

## ¿Realmente puedo usarlo como servidor 24/7?

**Sí**, ese es el caso de uso principal. El autor mantiene un Galaxy A03 Core como servidor
SSH 24/7 desde hace meses con:

- `appctl --profile servidor-seguro` aplicado;
- `createswap --setup-zram 1G --install-boot` al arrancar;
- `touch-ctl off` (pantalla rota);
- `sshd` de Termux;
- un trabajo de cron con `battery --json` para alertas.

La batería envejece más rápido en uso 24/7 conectado al cargador; considera un límite de carga
(algunos dispositivos lo soportan mediante `dumpsys battery setlevel` con root, pero es
invasivo).

## ¿Voy a perder datos?

**No**, si sigues las reglas:

- `appctl` nunca desinstala; solo usa `pm disable-user` (reversible).
- `createswap` escribe en `/data/swapfile` (un archivo nuevo, no sobrescribe nada).
- `touch-ctl` toca `/dev/input/eventN` (un nodo de dispositivo, no datos).

La única operación que borra algo es `createswap --clear`, que elimina el swapfile (el que tú
creaste); no toca ninguno de tus datos.

Aun así: **haz un respaldo** de tus datos antes de probar.

## ¿Cómo desinstalo todo por completo?

```bash
cd ~/headless-lab && ./install.sh --uninstall     # elimina los enlaces
createswap --clear all                             # elimina swap/ZRAM
createswap --uninstall-boot                        # elimina el hook de arranque
rm -rf ~/.appctl                                    # elimina los snapshots
rm -f /data/local/tmp/touch-ctl.state
rm -f /data/local/tmp/createswap*.disable /data/local/tmp/createswap-boot.log
rm -rf ~/headless-lab                              # elimina el clon
```

Las apps desactivadas por `appctl` siguen desactivadas: ejecuta antes
`appctl --profile restaurar-tudo` para reactivar todo, o reactívalas a mano con `pm enable`.

## ¿Qué tamaño de ZRAM debo usar?

Para 2 GB de RAM (el caso más común): **1 GB (50%)**.

Regla general:

- 1 GB de RAM → 50% (512 MB) de ZRAM + swapfile de 1 GB;
- 2 GB de RAM → 50% (1 GB) de ZRAM + swapfile de 1–2 GB;
- 3 GB de RAM → 33% (1 GB) de ZRAM, swapfile opcional;
- 4+ GB de RAM → 25% de ZRAM, sin swapfile.

Una ZRAM mayor al 50% de la RAM puede empeorar el rendimiento: gastas RAM guardando las
páginas comprimidas y CPU comprimiendo y descomprimiendo.

## ¿lz4 o zstd?

- **lz4** — más rápido, ~2.5x de compresión. **Recomendado para ARM de 32 bits y equipos modestos.**
- **zstd** — ~3.0x–3.5x de compresión, pero usa más CPU. Vale la pena si te sobra CPU
  (Snapdragon 6xx+ de 64 bits).

Prueba con ambos:

```bash
createswap --setup-zram 1G --zram-algo lz4
createswap --status
# luego
createswap --clear zram
createswap --setup-zram 1G --zram-algo zstd
createswap --status
# compara "Data → compressed" y "RAM consumed"
```

## ¿Funciona con KernelSU? ¿Y en Xiaomi (MIUI)?

**Sí.** Las herramientas solo necesitan `su`, y KernelSU lo proporciona. Se confirmó en un
**Redmi Note 12 con MIUI 14 (Android 13) y KernelSU**: la suite de pruebas pasó 140/140 en el
dispositivo y las herramientas funcionaron en él. Concede a Termux el permiso en
**KernelSU Manager → Superuser** y prueba con `su -c id`.

El hook de arranque de `createswap` se confirmó tras un reinicio real. Advertencia: el catálogo
de `appctl` todavía no conoce las apps de MIUI. Detalles en [Dispositivos](dispositivos.md).

## El swap no volvió tras reiniciar. ¿Y ahora?

Lee el registro del hook: `su -c 'tail -20 /data/local/tmp/createswap-boot.log'`. Si dice que el
sistema no está listo o faltan archivos, Termux seguía bloqueado cuando se ejecutó el hook: con
el cifrado de Android, los datos de Termux solo se abren tras el primer desbloqueo. El hook
actual espera hasta 10 minutos por eso. Actualiza el repositorio, ejecuta de nuevo
`createswap --install-boot` y verifica con `cat /proc/swaps`.

## ¿La app de root (Magisk o KernelSU) puede negarle root a las herramientas?

**Sí.** En **Magisk**, la primera vez que cada herramienta llama a `su`, pide permiso en
pantalla. Si no estás mirando (o si cron se ejecuta con la pantalla apagada), puede quedarse
colgada.

Solución en Magisk: en **Magisk → Superuser → Termux → config**, pon el tiempo de espera en
**10 minutos** o en **siempre**, y marca **Allow** (no Ask). A partir de ahí, todas las
herramientas funcionan sin preguntas.

En **KernelSU**, concede antes el permiso a Termux en **KernelSU Manager → Superuser**; si no,
`su -c id` falla y las herramientas dicen "no root".

## ¿Es seguro `appctl --profile minimo`?

**Es reversible**, pero dejará el dispositivo sin interfaz visual. Úsalo solo si:

- tienes **SSH funcionando** (o ADB);
- sabes que vas a ejecutar `appctl --profile ui` o `appctl --repair --all` para revertirlo.

Sin SSH/ADB, después de `minimo` no tienes forma de acceder al dispositivo desde la pantalla
(solo por OTG/Bluetooth con teclado físico o reiniciando en recovery).

## ¿Cómo contribuyo?

Los issues y PRs son bienvenidos. Antes de abrir un PR:

1. ejecuta `bash -n bin/<tu_script>` para validar la sintaxis de Bash;
2. ejecuta `python3 -m py_compile bin/<tu_script>` para validar Python;
3. prueba con `--dry-run` / `-n` cuando corresponda;
4. **no** pegues logs ni impresiones con serial, IMEI, MAC, IP, nombre de red o nombre del
   dispositivo — anonimízalos primero.

Para dispositivos nuevos: un reporte "funciona en el modelo X, Android Y, root Z" con los
paquetes de `appctl --list` (anonimizados) ya es una contribución valiosa.

## ¿El proyecto está afiliado a Samsung, Xiaomi, Google, Magisk, KernelSU o Termux?

**No.** Headless Lab es independiente. Las marcas pertenecen a sus dueños. El autor no está
afiliado a ninguna de ellas.

## Ver también

- [Seguridad](seguranca.md) — detalles de cada protección.
- [Solución de problemas](troubleshooting.md) — problemas comunes y soluciones.
- [Instalación](instalacao.md) — pasos detallados.
