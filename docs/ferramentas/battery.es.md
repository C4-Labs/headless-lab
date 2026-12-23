# battery

Monitor de batería con barra de progreso, temperatura, salud, ciclos, corriente con signo y
modo en vivo (`--watch`). Muestra lo que puede **sin root** y completa
los campos que necesitan root.

<div markdown="1" style="text-align:center">
![battery](../img/battery.en.png){ width="70%" }
</div>

*Capturas reales del dispositivo.*

## Uso básico

```bash
battery                  # panel único (una lectura)
battery --watch 2        # actualiza cada 2 s (Ctrl+C para salir)
battery --watch 0.5      # cada 500 ms (cuidado con el calentamiento de la pantalla)
battery --json           # una lectura en JSON
battery --json --watch 5 # una línea JSON por lectura (NDJSON)
battery --help
```

## Campos del panel

| Campo | Qué es | ¿Sin root? |
|---|---|:--:|
| **Level** | Porcentaje actual | ✅ |
| **Status** | Charging / Discharging / Full / Not charging | ✅ |
| **Temperature** | °C (termistor de la batería) | ✅ |
| **Voltage** | V (voltaje actual) | ✅ |
| **Health** | Good / Dead / Overheat / Over voltage / Unknown | ✅ |
| **Technology** | Li-ion / Li-poly | ✅ |
| **Cycles** | Número de ciclos de carga (Android 12+) | ❌ |
| **Current** | µA con signo (+ cargando, − descargando) | ❌ |
| **Power** | W (V × A): cuánta potencia entra o sale | ❌ |
| **Mode** | Normal / Saver / Ultra saver | ✅ |
| **Charger** | Sí/No (si está conectado a una fuente) | ✅ |

Los campos marcados como "❌ sin root" solo aparecen con `su -c dumpsys battery`;
sin root, `battery` muestra lo que Android deja ver a Termux mediante `dumpsys`
directamente o `/sys/class/power_supply/`.

## Fuentes y temperatura

La lectura combina varias fuentes y **una** basta para obtener el nivel:

1. `dumpsys battery` (directo → `sudo` → `su`);
2. `/sys/class/power_supply/*` y las zonas térmicas de la batería (primero sin root, luego con root);
3. `termux-battery-status` (Termux:API), solo cuando falta la temperatura o fallan todas las demás. Antes de usarla, comprueba que la **app** Termux:API está instalada (`pm path`); si no lo está, la fuente se omite.

La **temperatura** proviene de la primera fuente con un valor plausible (−30 a
120 °C; `0` cuenta como "el sensor no dio lectura"). Se reconocen los kernels que informan
décimas (`temp`, `batt_temp`) o milésimas de grado. El pie de página indica de dónde
viene el dato y, si ninguna fuente funciona, cómo pedir ayuda.

```bash
battery --debug     # JSON con lo que devolvió cada fuente (sin datos personales)
```

Si un valor es incorrecto o `N/A` en tu dispositivo, ejecuta `battery --debug` (o
[`hl-diag`](hl-diag.md)) y pega la salida en el [informe del dispositivo](https://github.com/C4-Labs/headless-lab/issues/new/choose).

## `--watch`

Actualiza el panel en bucle. Úsalo para:

- diagnosticar una carga lenta (corriente negativa cuando debería ser positiva);
- ver si el ahorro de energía se activa bajo carga;
- detectar un "consumo excesivo de batería" (corriente muy negativa en reposo).

```bash
# déjalo corriendo en tmux/SSH
tmux new -s bat
battery --watch 2
# Ctrl+B D para desconectar; tmux a -t bat para volver a conectar
```

## `--json`

Salida estructurada para scripts. Sin `--watch`: un objeto JSON. Con
`--watch`: **NDJSON** (un JSON por línea), fácil de procesar con `jq`:

```bash
battery --json --watch 5 | jq -c 'select(.current_ua < -500000) | {ts, current_ua, level}'
```

### Esquema

```json
{
  "timestamp": "2026-11-28T15:32:11-04:00",
  "level": 87,
  "status": "Discharging",
  "temperature_c": 31.2,
  "voltage_v": 4.121,
  "health": "Good",
  "technology": "Li-ion",
  "cycles": 142,
  "current_ua": -213400,
  "power_w": -0.88,
  "power_save": false,
  "charger_connected": false,
  "method": "su"
}
```

`method` puede ser `su`, `sudo` o `sem root` (sin root). Sin root, `cycles`,
`current_ua`, `power_w` y a veces `health` llegan como `null`.

## Códigos de salida

| Código | Significado |
|---|---|
| `0` | lectura correcta |
| `1` | no se pudo leer ningún campo crítico |
| `64` | uso no válido |

## Privacidad

`battery` **no** lee ni envía el número de serie, el IMEI, la MAC ni ningún dato personal.
Solo información expuesta por `BatteryManager` y `/sys/class/power_supply`.

## Ver también

- [Automatización](../automacao.md) — alerta de batería baja con `cron` + `--json`.
- [Glosario](../glossario.md) — AOD/Doze, ahorro de energía, µA.
