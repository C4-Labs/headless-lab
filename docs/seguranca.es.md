# Seguridad

Headless Lab toca cosas delicadas: apps del sistema, memoria, arranque y dispositivos de
entrada. Esta página explica la justificación detrás de cada decisión de seguridad y cómo el
conjunto de herramientas reduce el riesgo de brick o bootloop.

## Los tres principios

### 1. Mostrar antes de tocar

Toda operación que cambia el estado del dispositivo **primero muestra el plan** y pide
confirmación. Nada de "acciones sorpresa".

| Herramienta | Cómo lo muestra |
|---|---|
| `appctl` | Tabla con `→OFF` junto a cada paquete marcado; pregunta `y/N` |
| `appctl --disable` | Lista las coincidencias; si hay más de una, aborta y pide afinar la búsqueda |
| `createswap` | `--dry-run` / `-n` muestra el panel "después" sin aplicar nada |
| `touch-ctl` | `test S` desactiva por un tiempo definido y vuelve solo; `-v` muestra todo antes de tocar algo |
| `screen-toggle` | Muestra "Pantalla encendida → enviando SLEEP (223)..." |

### 2. Siempre dejar una forma de volver atrás

| Herramienta | Mecanismo de reversión |
|---|---|
| `appctl` | Snapshot JSON en `~/.appctl/snapshots` antes de cada lote; `--restore last` |
| `createswap` | Rollback automático: si el paso N+1 falla, deshace el paso N |
| `touch-ctl` | El táctil vuelve solo si el daemon muere; Vol+ y Vol- durante 3 s o `touch-ctl.disable` liberan el táctil |
| `screen-toggle` | Idempotente: vuelve a leer el estado y lo confirma |
| perfiles de `appctl` | Cada perfil tiene su contraparte (`restaurar-leve`, `restaurar-tudo`, `ui`) |

### 3. Nunca romper el arranque

El único componente que toca el arranque es el hook de `createswap` (`--install-boot`). Está
escrito para ser **a prueba de bootloop**:

- espera `sys.boot_completed` antes de actuar;
- registra los errores en `/data/local/tmp/createswap-boot.log`;
- **siempre termina con `exit 0`**: aunque todo falle, el arranque continúa;
- tiene dos interruptores de apagado: `createswap --uninstall-boot` (elimina el hook) y
  `touch /data/local/tmp/createswap.disable` (bandera que el hook respeta).

Ninguna otra herramienta instala nada en el arranque sin que lo pidas explícitamente.

## Lo que el conjunto de herramientas NO hace

### Nada se desinstala

`appctl` usa `pm disable-user` y `pm enable`: el paquete sigue instalado, solo queda invisible
e inactivo para el usuario 0. Puedes volver a activarlo en cualquier momento, sin reinstalarlo.

### Sin secretos en el código

Ninguna de las 9 herramientas lee, escribe ni envía:

- contraseñas, tokens, claves SSH;
- IMEI, número de serie, MAC;
- IP (interna o pública), nombre de la red Wi-Fi;
- contactos, SMS, fotos, historial de llamadas.

El `.gitignore` del proyecto también bloquea explícitamente `.env`, `*.pem`, `*.key`,
`id_rsa*`, `authorized_keys`, `tokens.sqlite`, etc.

### Sin red

Las herramientas son **100% locales**. Ningún script hace llamadas HTTP, gRPC, MQTT ni ningún
otro tipo de red. Puedes ejecutarlas con el Wi-Fi apagado.

### Sin telemetría

Sin analíticas, sin "llamar a casa", sin reportes automáticos de errores. Lo que ocurre en tu
dispositivo se queda en tu dispositivo.

## Paquetes bloqueados

`appctl` se niega a desactivar:

| Paquete | Por qué |
|---|---|
| `com.android.settings` | Sin Ajustes no puedes reactivar nada desde la interfaz gráfica |
| `com.topjohnwu.magisk` | Sin Magisk pierdes root y las herramientas dejan de funcionar |
| `com.termux` | Sin Termux pierdes el acceso a la shell |
| `android`, telefonía, Bluetooth, instalador, permisos, WebView, pila de red | Partes básicas del sistema |
| Google Play Services y Services Framework | Las apps y notificaciones dependen de ellos |
| `com.android.providers.*`, superposiciones y Knox | Datos y configuración del sistema |

Un plan que intente desactivar alguno se rechaza, igual que el que dejaría el
equipo sin ningún teclado activo. El launcher y SystemUI se pueden desactivar,
pero piden confirmación extra.

## Root: cómo se concede

Las herramientas intentan obtener root en este orden:

1. **directamente**, si ya es root (`id -u == 0`);
2. **`su -c`** (Magisk o KernelSU; la mayoría de los casos);
3. **`sudo`** (alternativa, rara en Android).

Tu app de root controla quién puede usar `su`. En **Magisk**, pide permiso la primera vez que
cada herramienta llama a `su`, y lo concedes en **Magisk → Superuser → Termux → Allow**.
En **KernelSU**, concede antes el permiso a Termux en **KernelSU Manager → Superuser**. Si falta
el permiso, la herramienta imprime el motivo exacto y la indicación correcta para tu root:

```text
[-] couldn't run 'dumpsys power' as root (su: denied; sudo: not found).
    Open Magisk > Superuser and grant access to Termux.
```

En KernelSU, la indicación sería: `Open KernelSU Manager > Superuser and grant Termux.`

### Consejo: autoriza con un tiempo de espera largo

En Magisk → Superuser → Termux → config, pon el tiempo de espera en **indefinido** o en
**10 minutos** en lugar de "preguntar siempre". Así, los trabajos de `cron` y las sesiones SSH
no se quedan esperando un toque en la pantalla.

## Recomendaciones antes de probar

!!! danger "Antes de cualquier cambio"
    1. **Ten el acceso SSH funcionando**: es tu red de seguridad.
    2. **Ten ADB habilitado** y una PC con `adb` instalado cerca.
    3. **Haz un respaldo** de los datos importantes (fotos, contactos, archivos).
    4. **Prueba con `--dry-run` / `-n`** antes de aplicar cualquier cosa.
    5. **Notas**: registra qué desactivaste y cuándo, para revertir rápido.

## Qué hacer si algo sale mal

Consulta [Solución de problemas](troubleshooting.md) para ver paso a paso según el síntoma
(bootloop, táctil sin respuesta, swap que no se activa, SystemUI desaparecida, etc.).

## Aviso legal

- Software provisto "tal cual", sin garantías (consulta la [licencia MIT](https://github.com/C4-Labs/headless-lab/blob/main/LICENSE)).
- Eres responsable de los respaldos y de tener medios de recuperación (recovery,
  ADB, SSH) antes de usarlo.
- El proyecto **no está afiliado ni respaldado por** Samsung, Xiaomi, Google, Unisoc, Termux,
  Magisk ni KernelSU. Las marcas pertenecen a sus dueños.
