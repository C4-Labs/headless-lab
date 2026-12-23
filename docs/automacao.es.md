# Automatización

Recetas listas para usar que combinan las 9 herramientas con `cron`, `tmux`, `jq` y SSH.
Todas usan `--json` o códigos de salida para ser fáciles de orquestar.

## Requisitos previos

```bash
pkg install -y cronie jq openssh tmux
# activa cron en Termux
sv-enable crond   # o: crond
```

En Magisk → Superuser → Termux → config, pon **request timeout: 10 minutes** o
**forever**, para que `cron` no se quede esperando el permiso.
En KernelSU, basta con mantener Termux concedido en **KernelSU Manager → Superuser**.

---

## 1. Alerta de batería baja

Dispara una alerta (audio + notificación) cuando la batería baja del 20%.

=== "Script"

    ```bash
    #!/data/data/com.termux/files/usr/bin/bash
    # ~/.local/bin/battery-alert.sh
    set -u

    THRESHOLD=20
    READ="$(battery --json)"
    LEVEL="$(printf '%s' "$READ" | jq -r '.level')"
    STATUS="$(printf '%s' "$READ" | jq -r '.status')"

    if [ "$LEVEL" -lt "$THRESHOLD" ] && [ "$STATUS" = "Discharging" ]; then
        termux-notification --title "Low battery" \
            --content "${LEVEL}% — plug in the charger" \
            --priority high
        termux-tts-speak "Battery at ${LEVEL} percent" 2>/dev/null || true
    fi
    ```

=== "Cron"

    ```cron
    # cada 15 min
    */15 * * * * /data/data/com.termux/files/usr/bin/bash ~/.local/bin/battery-alert.sh
    ```

Requiere `termux-api` instalado y la app Termux:API de Play Store/F-Droid.

---

## 2. Pantalla apagada de noche, encendida por la mañana

Ahorra píxeles y batería en un dispositivo servidor 24/7.

```cron
# medianoche: apagar
0 0 * * * screen-toggle --off -q
# 6 am: encender
0 6 * * * screen-toggle --on -q
```

Si solo quieres apagar **si está encendida** (no encender si ya está apagada), `--off` ya es
idempotente: lee el estado antes de actuar.

---

## 3. Aplicar el perfil "server" por SSH en lote

Si tienes varios dispositivos, automatiza la aplicación del perfil:

```bash
#!/data/data/com.termux/files/usr/bin/bash
# apply-profile.sh <host> <perfil>
HOST="$1"
PROFILE="${2:-servidor-seguro}"

ssh "$HOST" "appctl --profile $PROFILE -n && appctl --profile $PROFILE"
```

Uso:

```bash
for ip in 192.168.1.{10..15}; do
    ssh root@$ip "appctl --profile servidor-seguro --yes"
done
```

> `appctl --yes` (si está disponible en tu versión) omite la confirmación interactiva.
> Sin él, usa `yes |` o `--non-interactive`.

---

## 4. Monitorear RAM y swap (exportación NDJSON)

Recopila en un archivo que un dashboard puede ingerir (Grafana, Datadog, etc.):

```bash
#!/data/data/com.termux/files/usr/bin/bash
# ~/.local/bin/mem-export.sh
while true; do
    battery --json
    # construye un objeto combinado con swap
    createswap --status --json 2>/dev/null | jq -c --arg ts "$(date -Iseconds)" \
        '. + {timestamp: $ts, source: "headless-lab"}'
    sleep 60
done >> ~/lab-metrics.ndjson
```

El formato NDJSON (una línea JSON por lectura) es muy fácil de consumir:

```bash
# últimas 10 lecturas del nivel de batería
tail -n 10 ~/lab-metrics.ndjson | jq -c '{ts: .timestamp, level: .level}'
```

---

## 5. Detectar una app que consume mucha RAM

Combina `user-list --json` + `jq` para detectar picos:

```bash
#!/data/data/com.termux/files/usr/bin/bash
# ~/.local/bin/ram-watch.sh
THRESHOLD_MB=300

user-list -3 --sort mem --json | jq --argjson thr $((THRESHOLD_MB * 1024)) -r '
    .users[]
    | select(.rss_kb > $thr)
    | "[\(.rss_kb/1024|floor) MB] \(.user) → \(.pkgs[0]) (\(.top_proc))"
' | while IFS= read -r line; do
    termux-notification --title "High RAM" --content "$line" --priority normal
done
```

Cron:

```cron
*/10 * * * * /data/data/com.termux/files/usr/bin/bash ~/.local/bin/ram-watch.sh
```

---

## 6. Pantalla y táctil en modo "visualización remota"

Escenario: el dispositivo está en una repisa mostrando un panel, sin interacción física (táctil
desactivado para que nadie lo toque). Pantalla encendida de la mañana a la noche, táctil siempre
apagado, con recuperación automática.

```bash
#!/data/data/com.termux/files/usr/bin/bash
# ~/.local/bin/kiosk-mode.sh
set -u

# asegura que el táctil esté apagado (se recupera tras reiniciar)
touch-ctl status >/dev/null && touch-ctl off   # status termina con 0 cuando el táctil está habilitado

# enciende la pantalla si está apagada
screen-state -q || screen-toggle --on -q

# programa apagar a las 22h y encender a las 8h
( crontab -l 2>/dev/null; echo "0 22 * * * screen-toggle --off -q" ) | crontab -
( crontab -l 2>/dev/null; echo "0 8 * * * screen-toggle --on -q" )  | crontab -
```

Ejecútalo una vez al arrancar:

```bash
# agrégalo a ~/.bashrc (se ejecuta al abrir Termux)
~/.local/bin/kiosk-mode.sh
```

O programa el arranque mediante `service.d` (Magisk y KernelSU):

```bash
su -c 'cat > /data/adb/service.d/kiosk.sh <<EOF
#!/system/bin/sh
sleep 30  # espera el arranque
su -c "touch-ctl off"
su -c "screen-toggle --on -q"
EOF
chmod +x /data/adb/service.d/kiosk.sh'
```

---

## 7. Respaldo automático del estado de `appctl`

Antes de un cambio grande, haz un snapshot; después, verifica.

```bash
#!/data/data/com.termux/files/usr/bin/bash
# ~/.local/bin/appctl-snap.sh
SNAP_DIR=~/.appctl/manual-snapshots
mkdir -p "$SNAP_DIR"
TS="$(date +%Y%m%d-%H%M%S)"
appctl --list > "$SNAP_DIR/list-$TS.txt"
user-list --json > "$SNAP_DIR/users-$TS.json"
echo "snapshot at $SNAP_DIR/$TS"
```

Cron semanal:

```cron
0 3 * * 0 /data/data/com.termux/files/usr/bin/bash ~/.local/bin/appctl-snap.sh
```

---

## 8. Apagado ordenado con batería baja

```bash
#!/data/data/com.termux/files/usr/bin/bash
# ~/.local/bin/graceful-shutdown.sh
set -u

LEVEL=$(battery --json | jq -r '.level')

if [ "$LEVEL" -lt 5 ]; then
    # desmonta ZRAM y swapfile sin pérdidas (si la RAM lo permite)
    createswap --clear all 2>/dev/null || true

    # notificación final
    termux-notification --title "Shutting down" --content "Battery at ${LEVEL}%"

    # apaga (requiere permiso adicional)
    su -c 'setprop sys.powerctl shutdown'
fi
```

!!! danger "Precaución"
    `setprop sys.powerctl shutdown` apaga el dispositivo de inmediato. Úsalo solo en un escenario
    de servidor en el que tengas acceso físico o ADB para volver a encenderlo.

---

## Plantilla tipo systemd con Magisk o KernelSU

Para un servicio que sigue corriendo en segundo plano aunque la pantalla esté apagada, crea un
script en `/data/adb/service.d/`:

```bash
su -c 'cat > /data/adb/service.d/lab-monitor.sh <<EOF
#!/system/bin/sh
# corre en segundo plano, fuera de Termux
while true; do
    /data/data/com.termux/files/usr/bin/battery --json >> /data/local/tmp/lab.log
    sleep 60
done
EOF
chmod +x /data/adb/service.d/lab-monitor.sh'
```

Magisk y KernelSU ejecutan todo lo que está en `service.d/` después del arranque. El script
sobrevive a cerrar Termux: solo se detiene si el dispositivo se reinicia (y se vuelve a iniciar
en el siguiente arranque).

---

## Ver también

- [Herramientas](ferramentas/index.md): referencia completa de cada comando.
- [Solución de problemas](troubleshooting.md): cuando `cron` se queda esperando a la app de root.
- [Seguridad](seguranca.md): permisos de root en la automatización.
