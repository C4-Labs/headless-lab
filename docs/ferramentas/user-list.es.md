# user-list

Lista los UID de Android (usuarios) con sus paquetes, procesos y uso de RAM.
Reemplaza al antiguo `list-users` y corrige tres errores del original:

1. la versión antigua hacía `id u0_aN` en un bucle — bionic libc siempre responde, así que
   listaba los 201 UID, incluidos los que no existen;
2. `u0_a0..200` dejaba fuera la mayoría de las apps (los UID superan el 200);
3. `su - user -c` no es compatible con el `su` de Magisk.

La versión actual obtiene los UID reales de `PackageManager` (`pm list packages
-U`) y muestra lo que ejecuta cada usuario mediante `ps`.

## Uso básico

```bash
user-list                    # todos los UID, ordenados por UID
user-list -3                 # solo tus apps instaladas
user-list -s                 # solo UID del sistema
user-list -d                 # solo UID con paquetes desactivados
user-list -r                 # solo los que tienen procesos en ejecución
user-list -r --top 15        # los 15 primeros por RAM
user-list -f google          # filtra por "google" (paquete/usuario/proceso)
user-list --sort mem         # ordena por memoria (el más pesado primero)
user-list --json             # salida JSON para scripts
user-list --help
```

## Filtros

| Opción | Qué hace |
|---|---|
| `-3`, `--user-apps` | solo UID de tus apps instaladas (no del sistema) |
| `-s`, `--system-apps` | solo UID del sistema (root, system, radio, etc.) |
| `-d`, `--disabled` | solo UID con al menos un paquete desactivado |
| `-r`, `--running` | solo los que tienen procesos en ejecución |
| `-f TEXT`, `--filter TEXT` | filtra por usuario, paquete o proceso (sin distinguir mayúsculas) |
| `--top N` | muestra solo los N primeros resultados |
| `--sort {uid,name,mem,procs}` | orden de clasificación (por defecto: `uid`) |
| `--json` | salida JSON |

Los filtros se combinan: `user-list -3 -r --sort mem --top 10` = "mis apps
en ejecución, las 10 primeras por RAM".

## Orden de clasificación

| Valor | Qué es |
|---|---|
| `uid` | por UID numérico (por defecto) |
| `name` | por el primer nombre de paquete o de usuario |
| `mem` | por RSS total (más RAM primero) |
| `procs` | por número de procesos (más procesos primero) |

## La tabla

```text
👥 Android users — Unisoc Lab
┌──────────┬──────┬──────────────────────────────────┬──────┬───────┐
│ User     │ UID  │ Package                          │ Proc │ RAM   │
├──────────┼──────┼──────────────────────────────────┼──────┼───────┤
│ 🤖 root  │    0 │ (no package)                     │   18 │ 142 MB│
│ 🤖 system│ 1000 │ android +12                      │   54 │ 380 MB│
│ 📱 u0_a123│ 10123│ com.google.android.youtube       │    3 │  72 MB│
│ 📱 u0_a87 │ 10087│ com.termux                       │    2 │  18 MB│
└──────────┴──────┴──────────────────────────────────┴──────┴───────┘

42 UIDs  •  18 your apps  •  6 system  •  3 disabled  •  12 running (612 MB)
🤖 system  📱 installed app  ✖ all packages disabled  +N = other packages in same UID
```

Símbolos:

- 🤖 sistema, 📱 app instalada
- ✖ junto al paquete = todos los paquetes de este UID están desactivados
- `+N` = el UID tiene N paquetes más además del primero mostrado

La RAM usa colores: verde < 150 MB, amarillo 150–400 MB, rojo > 400 MB.

## `--json`

Salida estructurada para scripts de monitoreo:

```json
{
  "method": "su",
  "count": 12,
  "users": [
    {
      "uid": 10123,
      "user": "u0_a123",
      "pkgs": ["com.google.android.youtube"],
      "system": false,
      "disabled": 0,
      "procs": 3,
      "rss_kb": 73728,
      "top_proc": "com.google.android.youtube"
    }
  ]
}
```

`method` puede ser `su`, `sudo` o `sem root` (sin root). Sin root:

- algunos paquetes de otras apps son invisibles (Android los oculta);
- los procesos son visibles solo parcialmente;
- `rss_kb` puede estar incompleto.

## UID fijos de Android (AID)

`user-list` conoce los UID reservados de AOSP:

| UID | Nombre | Qué es |
|---|---|---|
| `0` | `root` | superusuario |
| `1000` | `system` | servidor del sistema |
| `1001` | `radio` | telefonía |
| `1002` | `bluetooth` | bluetooth |
| `1004` | `input` | dispositivos de entrada |
| `1005` | `audio` | audio |
| `1006` | `camera` | cámara |
| `1010` | `wifi` | wifi |
| `1013` | `media` | multimedia |
| `1019` | `drm` | DRM |
| `1021` | `gps` | GPS |
| `2000` | `shell` | shell (ADB/Termux sin root) |
| `10000+` | `u0_aN` | apps instaladas (N = UID − 10000) |

La tabla completa está en el código fuente (`AID_NAMES`). Para las personas, Termux sin
root se ejecuta como `u0_a87` (o similar): no lo confundas con `shell` (2000).

## Por qué es útil

- **encontrar consumidores de RAM**: `user-list -3 --sort mem --top 10` muestra cuáles de tus
  apps consumen más;
- **confirmar que la limpieza funcionó**: `user-list -d` debería listar las apps que
  `appctl` desactivó;
- **descubrir apps zombi**: `user-list -r -f <package>` confirma si una app que creías
  desactivada todavía tiene un proceso en ejecución;
- **monitorear el uso**: `user-list --json` en un script de Prometheus/node_exporter.

## Códigos de salida

| Código | Significado |
|---|---|
| `0` | correcto (aunque el filtro no devuelva nada) |
| `1` | no se pudieron recopilar datos (sin root y ni siquiera `pm` directo funcionó) |
| `64` | uso no válido |

## Ver también

- [appctl](appctl.md) — desactiva/activa las apps que aparecen en `user-list`.
- [Automatización](../automacao.md) — exporta `user-list --json` a un endpoint.
- [Glosario](../glossario.md) — UID, AID, RSS, PackageManager.
