# screen-state y screen-toggle

Dos scripts de Bash para **leer** y **cambiar** el estado
de la pantalla de Android de forma idempotente. Diseñados para automatizar vía SSH o cron.

!!! info "Requiere root"
    Ambos llaman a `dumpsys power` (lectura) e `input keyevent` (acción), que
    requieren root mediante `su -c` o `sudo`.

## screen-state

Lee el estado de la pantalla y lo devuelve como **código de salida**, para usar en `if`
y `&&`/`||` en scripts.

### Uso

```bash
screen-state                # imprime "Tela Ligada" / "Tela Desligada"
screen-state -q             # sin salida; solo el código de salida
screen-state -v             # + estado del sistema explicado con palabras sencillas
screen-state --all          # + brillo, bloqueo, tiempo de espera, energía, wake locks, resolución
screen-state --raw          # + las líneas originales de dumpsys (mWakefulness, mHolding...)
screen-state -j             # una línea JSON (scripts, labpulse)
screen-state --help
```

`-v` ya no muestra las claves crudas de `dumpsys`. Antes mostraba
`mWakefulness=Asleep` y `mHoldingWakeLockSuspendBlocker=false`; ahora:

```text
Screen Off

  System state                       Asleep (screen off, system resting)
  Changing state now                 no
  CPU held by a wake lock            no
  Display blocking suspend           no
```

`--all` añade **Display** (energía de la pantalla, tiempo de espera, brillo, retroiluminación desde
`/sys/class/backlight`, resolución, rotación), **Lock** (pantalla de bloqueo y PIN),
**Power** (conectado, sensor de proximidad, último despertar/suspensión) y **Wake locks**
(resumen decodificado y los primeros nombres). Todo proviene de una **única llamada root**;
lo que la ROM no expone simplemente se omite.

### Códigos de salida

| Código | Significado |
|---|---|
| `0` | pantalla **encendida** (Awake o Dreaming) |
| `1` | pantalla **apagada** (Asleep o Dozing) |
| `2` | no se pudo determinar (sin root / falló dumpsys) |
| `64` | uso no válido |

### Ejemplos

```bash
# if clásico
if screen-state -q; then
    echo "on"
else
    echo "off"
fi

# en una línea
screen-state -q && echo "on" || echo "off"

# actúa solo si hace falta
screen-state -q && screen-toggle --off -q
```

### Cómo se lee el estado

El script llama a `dumpsys power` y busca `mWakefulness=`:

- **Awake** → pantalla encendida;
- **Dreaming** (salvapantallas / daydream) → cuenta como encendida;
- **Asleep** → pantalla apagada;
- **Dozing** (AOD / modo Doze) → cuenta como apagada.

Si `mWakefulness` no es visible (Android más nuevo), recurre a:
`Display Power: state=ON/OFF/DOZE`.

<div markdown="1" style="text-align:center">
![screen-state y screen-toggle en Termux](../img/screen-state.en.png){ width="60%" }
</div>

*Captura ilustrativa (los mensajes reales de las herramientas).*

## screen-toggle

Enciende, apaga o alterna la pantalla, **leyendo el estado antes de actuar** para
ser idempotente.

### Uso

```bash
screen-toggle               # alterna (por defecto)
screen-toggle --on          # enciende solo si está apagada
screen-toggle --off         # apaga solo si está encendida
screen-toggle --toggle      # explícito (igual que sin argumento)
screen-toggle -q            # silencioso (sin la salida "[+] Screen on")
screen-toggle --help
```

### Códigos de salida

| Código | Significado |
|---|---|
| `0` | la pantalla está como se pidió (o ya lo estaba) |
| `1` | no se pudo cambiar |
| `2` | sin root / no se pudo leer el estado |
| `64` | uso no válido |

### Cómo actúa

1. lee el estado actual (igual que `screen-state`);
2. si ya está como quieres, **no hace nada** y sale con `0`;
3. envía `KEYCODE_WAKEUP` (224) para encender o `KEYCODE_SLEEP` (223) para
   apagar; ambos son **idempotentes** (no alternan como el botón de encendido);
4. espera hasta 3 s confirmando el cambio (nueva lectura);
5. si el dispositivo ignoró el keycode, **intenta una vez** el botón de encendido
   (`KEYCODE_POWER`, 26) como alternativa;
6. si aún no cambió, sale con `1` y un mensaje claro.

### ¿Por qué no usar directamente el botón de encendido?

`KEYCODE_POWER` (26) **solo alterna**: no sabes si va a encender o apagar sin
leer antes el estado, e incluso leerlo puede provocar una condición de carrera. `KEYCODE_WAKEUP` y `KEYCODE_SLEEP` están
diseñados para ser estables: "wake" siempre despierta, "sleep" siempre suspende, sin importar el
estado previo. Por eso son la primera opción; el botón de encendido es solo la alternativa.

## Ejemplos de automatización

```bash
# apaga a medianoche, enciende a las 6
0 0 * * * screen-toggle --off -q
0 6 * * * screen-toggle --on  -q

# enciende solo si está apagada (no apaga si ya está encendida)
screen-toggle --on -q

# en un script de copia de seguridad en silencio: apagada durante, encendida después
screen-toggle --off -q
rsync -av /data/ user@nas:/backup/
screen-toggle --on  -q
```

## Novedades de la 2.0

```bash
screen-state --wait-on -t 10      # espera a que la pantalla se encienda (sale con 3 tras 10 s)
screen-state --watch              # imprime cada cambio de estado, con la hora
screen-state --plain              # solo "on" u "off"
screen-toggle --unlock            # enciende y quita la pantalla de bloqueo (solo sin PIN/contraseña)
screen-toggle --on --for 20       # enciende y luego apaga de nuevo tras 20 s
screen-toggle --brightness 80     # 0-255, o auto, min, max
screen-toggle --timeout never     # tiempo hasta que se apaga sola (segundos o never)
screen-toggle --dry-run --json    # muestra lo que haría, en JSON
```

Nuevo código de salida de `screen-toggle`: `4` = PIN/contraseña/patrón configurado (`--unlock`). `screen-state` sale con `3`
cuando expira un `--wait-*`. Ambas herramientas tienen pruebas automatizadas en `tests/run.sh`.


## Privacidad

Ninguna de las dos lee, escribe ni envía datos del dispositivo. Solo el estado de la pantalla y
comandos de entrada.

## Ver también

- [Automatización](../automacao.md): trabajos cron completos con screen-toggle + battery.
- [Solución de problemas](../troubleshooting.md): la pantalla no cambia de estado.
- [Arquitectura](../arquitetura.md): dónde encajan `dumpsys power` e `input keyevent`.
