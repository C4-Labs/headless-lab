# labpulse

Telemetría del dispositivo **directamente a Discord**, pensada para funcionar 24/7 en un teléfono débil: usa solo la biblioteca estándar de Python y reutiliza `battery`. Reemplaza al antiguo `webbat`.

!!! info "¿Necesita root? Solo a veces"
    Lee `/proc` y `/sys` directamente. `su` solo se usa cuando Termux no puede leer un archivo (la batería, por ejemplo, viene de `battery`).

## En imágenes

!!! note "Capturas simuladas"
    Generadas con el código real de `labpulse` y datos ilustrativos de un A03 Core. Discord se reproduce a partir del JSON que la herramienta realmente envía.

![Panel en vivo en Discord](../img/labpulse-discord.en.png){ width="80%" }

Un **único mensaje** que se edita en cada ciclo (batería, temperatura, CPU, RAM, disco, red y una tendencia de mini gráficos), en lugar de un mensaje nuevo cada minuto.

![Alerta de temperatura y batería](../img/labpulse-alerta.en.png){ width="80%" }

Alertas con **histéresis** (sin spam), un recordatorio mientras el problema persista y un aviso de "vuelta a la normalidad".

![Panel web local](../img/labpulse-painel-web.en.png){ width="50%" }

Un panel web local con gráficos, botones de actualizar y silenciar, y un enlace de **solo lectura** para quien quieras mostrárselo (mediante Tailscale).

## Primeros pasos

```bash
labpulse setup              # asistente: crea ~/.config/labpulse/labpulse.conf
labpulse test               # valida todo y envía un mensaje de prueba
labpulse daemon             # bucle continuo + panel web (recomendado)
```

Necesitas un **webhook de Discord**: en el canal, *Editar canal → Integraciones → Webhooks → Nuevo webhook → Copiar URL*.

!!! warning "El webhook es una contraseña"
    Cualquiera con la URL puede publicar en tu canal. No la pegues en un issue, una captura de pantalla ni un commit. El archivo de configuración se crea con permisos `0600`.

## Comandos

| Comando | Qué hace |
|---|---|
| `labpulse setup` | asistente de configuración (`--webhook URL` para modo no interactivo) |
| `labpulse test` | valida y envía un mensaje de prueba |
| `labpulse daemon` | bucle continuo + panel web (`-i SEG` cambia el intervalo, `--no-serve` desactiva el panel web) |
| `labpulse once` | un ciclo (para `cron` o `termux-job-scheduler`; `--report` fuerza el chequeo periódico) |
| `labpulse status` | X-Ray bajo demanda en Discord |
| `labpulse show [--json]` | telemetría en la terminal, no envía nada |
| `labpulse history -n 20` | historial local |
| `labpulse mute 60` / `unmute` | silencia / reactiva las alertas |
| `labpulse link` | enlaces del panel web (el tuyo y el de solo lectura) |
| `labpulse config` | muestra la configuración efectiva |
| `--dry-run` | imprime el JSON que se enviaría; sin red y sin escribir nada |
| `--lang en` | mensajes, alertas y panel en inglés (o `HL_LANG=en`) |

## Mantenerlo en funcionamiento

```bash
tmux new -d -s labpulse 'labpulse daemon'        # simple
```

Al arrancar, usa **Termux:Boot** (un script en `~/.termux/boot/`) que llame a `labpulse daemon`. Hay un bloqueo (`daemon.lock`), así que un segundo daemon no puede iniciarse por accidente.

## Panel web

El daemon sirve un panel en `http://IP-DEL-DISPOSITIVO:8787/?k=TOKEN`. Ejecuta `labpulse link` para ver los enlaces.

- **Propietario:** botones de actualizar, X-Ray y silenciar.
- **Invitado (solo lectura):** un enlace para mostrárselo a un amigo, sin poder de cambiar nada.
- **En un dispositivo sin pantalla utilizable** el panel debe ser accesible por red, por eso escucha en `0.0.0.0` por defecto (`SERVE_HOST`). El acceso está protegido por un token, pero es HTTP sin cifrar: úsalo en tu red local o, preferiblemente, mediante **Tailscale** (que ya cifra el tráfico) y establece la IP en `TAILSCALE_IP` para que los botones de Discord apunten a ella.

## Qué alerta

Temperatura, batería baja, salud de la batería, CPU (carga), RAM, disco y fallos de lectura de la batería, además de avisos de cargador conectado/desconectado y de reinicio. Cada alerta tiene **dos niveles (advertencia y crítico) con histéresis**, para que no oscile, y un recordatorio cada `REMIND_MIN` minutos mientras siga en estado crítico.

## Eficiencia (pensado para un dispositivo débil)

- Solo biblioteca estándar; `battery` se carga **sin `rich`** (menos memoria) y la lectura de sysfs usa solo comandos internos de la shell (cero bifurcaciones de `cat`).
- El método que funcionó (directo, `su` o `sudo`) se recuerda entre ciclos: no se repiten intentos fallidos cada minuto.
- `/proc` y `/sys` se leen directamente; `su` solo por lotes y con memoización.
- Historial en memoria con actualizaciones incrementales, estado escrito solo cuando cambia, y una cola de envío que respeta el límite de frecuencia de Discord (429) y retiene los mensajes si se cae la red.

Medido en el entorno de prueba (x86), el daemon en reposo usa unos 30 MB de RAM y un ciclo cuesta unos 1 ms de CPU, sin contar `su`. Los números en el A03 pueden variar.

## Configuración

Archivo `~/.config/labpulse/labpulse.conf` (`KEY=value`) o variables `LABPULSE_<KEY>`; el entorno tiene prioridad sobre el archivo. Ver todo con `labpulse config`. Las principales:

| Clave | Valor por defecto | Qué hace |
|---|---|---|
| `WEBHOOK_URL` | | URL del webhook de Discord |
| `INTERVAL` | `60` | segundos entre muestras en el daemon |
| `PANEL_INTERVAL` | `60` | cada cuánto se edita el panel, en segundos |
| `REPORT_INTERVAL` | `7200` | chequeo periódico (`0` lo desactiva) |
| `SERVE_HOST` / `SERVE_PORT` | `0.0.0.0` / `8787` | dónde escucha el panel web |
| `TAILSCALE_IP` | | IP de Tailscale para el botón del panel remoto |
| `MENTION` | | a quién mencionar en alertas críticas (p. ej. `<@123456789>`) |
| `CHART` | `0` | `1` = gráfico PNG mediante quickchart.io (envía los datos a un tercero) |

## Viniendo de `webbat`

`labpulse` es `webbat` renombrado y mejorado. En la primera ejecución **migra solo** `~/.config/webbat` a `~/.config/labpulse` (y `webbat.conf` a `labpulse.conf`), y las variables `WEBBAT_*` siguen siendo aceptadas.

## Privacidad y seguridad

- El único destino de red es **tu** webhook de Discord (más `quickchart.io` si activas `CHART=1`).
- No se envía nada por defecto más allá de las métricas mostradas en el panel. Ni número de serie, ni IMEI, ni MAC.
- El token del panel web se compara en tiempo constante y se guarda con permisos restringidos.

## Ver también

- [battery](battery.md): la lectura de batería que usa `labpulse`.
- [Automatización](../automacao.md): otras recetas con `cron` y `tmux`.
