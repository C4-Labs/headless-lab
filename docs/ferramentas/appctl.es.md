# appctl

Centro de gestión de aplicaciones y TUI (interfaz de usuario de texto). Desactiva y
reactiva apps por lotes, aplica perfiles, crea copias de seguridad automáticas y repara
componentes de la interfaz de Android (SystemUI, launcher, teclado, barra de navegación).

!!! info "Requiere root"
    Todas las operaciones usan `pm disable-user` / `pm enable`, que requieren root mediante
    `su -c` (Magisk) o `sudo`.

<div markdown="1" style="text-align:center">
![Lista de apps en appctl](../img/appctl-apps.en.png){ width="70%" }
</div>

<div markdown="1" style="text-align:center">
![demo](../img/appctl-demo.en.gif){ width="70%" }
</div>

*Capturas reales del dispositivo.*

## Uso básico

```bash
appctl                  # abre la TUI (flechas: ↑↓ mover, → marcar, - aplicar)
appctl --list           # catálogo y estado de cada app
appctl --profiles       # perfiles disponibles
appctl --repair         # diagnostica y corrige SystemUI, launcher, teclado...
appctl --disable youtube        # desactiva por subcadena del nombre (si es única)
appctl --restore last           # deshace el último lote
```

## La TUI

La interfaz tiene **5 pestañas**, que se cambian con `TAB`:

| Pestaña | Qué contiene |
|---|---|
| **1 Apps** | Lista de apps por categoría (Facebook, Google, Samsung, terceros, interfaz, teclado, sistema y las del catálogo ampliado), marcadas con `→` y aplicadas con `-` |
| **2 Perfiles** | Aplica un perfil completo de una vez (`servidor`, `servidor-seguro`, `minimo`, etc.) |
| **3 Reparar** | Diagnostica y corrige SystemUI, launcher, teclado, barra de navegación, fondo de pantalla |
| **4 Copias** | Lista las instantáneas en `~/.appctl/snapshots` y el botón de restaurar |
| **5 Lab** | Información del dispositivo (modelo, Android, kernel) y accesos directos |

### Atajos de teclado

| Tecla | Acción |
|---|---|
| `↑` `↓` | Mover el cursor |
| `→` | Marcar/desmarcar la app bajo el cursor |
| `-` | Aplicar el lote marcado |
| `/` | Buscar por nombre |
| `TAB` | Cambiar de pestaña |
| `HOME` `END` | Ir al inicio / final de la lista |
| `PGUP` `PGDN` | Página arriba / abajo |
| `?` | Ayuda contextual |
| `ESC` | Salir |

> Termux muestra estas teclas extra en la barra superior — no necesitas configurar nada. En un
> teclado físico funcionan igual.

## Perfiles

| Perfil | Qué hace | Cuándo usarlo |
|---|---|---|
| `servidor` | **Peligroso:** todas las categorías de apps, **incluidos el launcher y el teclado** (excepto SystemUI). Es el antiguo *ultra-debloat* | Solo si sabes lo que haces. Sin otro teclado activo, el plan se rechaza |
| `servidor-seguro` | :material-star:{ .mdx-heart } **recomendado** — limpieza + perfil conservador | Uso general como servidor SSH |
| `minimo` | Headless puro: limpieza + **SystemUI desactivado** | Dispositivo 100% remoto, solo SSH |
| `leve` | Solo la lista antigua `desativar-apps` (Facebook y algunas apps Samsung) | Uso diario con interfaz |
| `restaurar-leve` | Deshace `leve` | Volver a la normalidad |
| `restaurar-interface` | Restaura SystemUI, launcher, fondo de pantalla, teclado | Recuperarse de `minimo` |
| `restaurar-tudo` | Vuelve a activar todo lo desactivado por los perfiles | Reinicio completo |
| `extras-seguros` | Solo lo que el catálogo extendido marca como **seguro** (AOSP, telefonía, sistema Samsung/Google, ROM) | Limpieza extra, después de `servidor-seguro` |
| `restaurar-extras` | Deshace `extras-seguros` | Volver a la normalidad |

```bash
appctl --profile servidor-seguro -n   # muestra solo lo que pasaría
appctl --profile servidor-seguro      # aplica (pide confirmación)
appctl --profile minimo               # pide confirmación EXTRA (peligroso)
appctl --profile ui                   # atajo para restaurar-interface
```

### Paquetes bloqueados

`appctl` **nunca desactiva** paquetes críticos, entre ellos:

- el framework (`android`), Ajustes, shell, telefonía y Bluetooth;
- Termux (`com.termux*`) y Magisk;
- el instalador de paquetes, el control de permisos, WebView y la pila de red;
- Google Play Services y Services Framework;
- proveedores de datos (`com.android.providers.*`), superposiciones y Knox.

Un plan que intente desactivar alguno se rechaza. También se rechaza el plan que
dejaría el equipo **sin ningún teclado activo**. El launcher y SystemUI **sí** se
pueden desactivar, pero están marcados como **peligro** y piden confirmación
extra.

!!! note "Acceso root y errores"
    `appctl` comprueba el root una vez (`id -u`) y ejecuta cada acción **una sola
    vez**. Si el script falla o es terminado, el mensaje dice que falló como root
    (y no que no hay root). Para reiniciar SystemUI usa `pidof`/`kill`, nunca
    `pkill -f`, que mataba su propio comando (`su: código -15`).

## Reparar (`--repair`)

Diagnostica y corrige los componentes de la interfaz de Android:

- **SystemUI** (barra de estado, notificaciones, barra de navegación, fondo de pantalla)
- **Google Play Services** (notificaciones push)
- **Launcher** (pantalla de inicio)
- **Teclado** (IME)
- **Botones de navegación** (gestuales o de 3 botones)
- **Fondo de pantalla**

Cada elemento recibe uno de estos estados: `✔ ok`, `⚠ fixable`, `✖ broken`. `--repair` vuelve a
activar los elementos desactivados e intenta reiniciar el proceso (`am restart` de SystemUI
sin reiniciar el equipo).

```bash
appctl --repair           # diagnóstico interactivo + corrección
appctl --repair -y        # corrige sin preguntar
```

## Copias de seguridad y restauración

Antes de cada lote de cambios (perfiles, `--disable`, `--enable`, `--repair`),
`appctl` guarda una copia en `~/.appctl/snapshots/<fecha-hora>.json` con:

- la lista de paquetes que estaban desactivados;
- la etiqueta del lote y los cambios que hizo.

Se conservan las 40 más recientes.

```bash
appctl --backups             # lista las copias
appctl --restore last        # deshace el último lote
appctl --restore <id>        # vuelve al estado de una copia concreta
```

## `--disable` por nombre

```bash
appctl --disable youtube            # coincidencia única: desactiva
appctl --disable maps -n            # muestra qué cambiaría (no aplica)
appctl --disable "google.android"   # varias coincidencias: cancela y lista
```

Si la subcadena coincide con más de un paquete, `appctl` muestra las opciones y
te pide que afines la búsqueda. Los paquetes bloqueados se rechazan incluso con coincidencia exacta.

## Catálogo extendido

Además de las categorías usadas por los perfiles antiguos, el catálogo clasifica unos **250
paquetes del sistema** del A03 Core (Android 13 Go, One UI Core) y de las ROMs AOSP/Lineage/Havoc
(Galaxy J7 Prime, Android 8.1) en cuatro niveles:

| Riesgo | Significado |
|---|---|
| **safe** | opcional; desactivarlo no afecta al arranque, la red, las llamadas ni la instalación de apps |
| **caution** | tiene una función que quizá uses (SMS, cámara, alertas, MTP...) |
| **danger** | puede romper la interfaz, la red, la telefonía o las instalaciones (pide confirmación extra) |
| **blocked** | `appctl` nunca lo toca (framework, Ajustes, telefonía, Magisk, Termux, proveedores, overlays) |

Las nuevas categorías (Android, Telefonía/SIM, Servicios del sistema, Sistema Samsung/Google, ROM,
Temas, Instaladas por ti) **no forman parte de los perfiles antiguos**; solo el
perfil `extras-seguros` las usa, y solo los elementos "safe". Los paquetes aún sin clasificar
aparecen como `?` en "Otros" (la función de algunos nombres de Samsung no está confirmada: se
marcan como caution con una nota de "función no confirmada"). Para listar lo que falta en tu dispositivo:

```bash
appctl --list --all --filter "" | grep ' ?'
appctl --list --all --json > ~/apps.json     # catálogo + estado, para adjuntar a un informe
```

## Catálogos propios

Además del catálogo integrado, `appctl` lee archivos JSON de `~/.appctl/catalogs/` (o de
`--catalog ARCHIVO`, solo en esa ejecución). Añaden paquetes, categorías y perfiles. Tus perfiles
aparecen con ★ en la pestaña de perfiles.

```bash
appctl --catalog-scan > meu.json    # plantilla con las apps sin catalogar
appctl --catalog-check meu.json     # valida
appctl --catalog-add meu.json       # instala
appctl --catalogs                   # lista
appctl --info org.videolan.vlc      # lo que se sabe de una app
appctl --profile mi-servidor -n     # simula tu perfil
appctl --catalog-remove meu         # elimina
```

```json
{
  "schema": 1,
  "name": "Mi servidor",
  "categories": { "Midia": { "pt": "Mídia", "en": "Media" } },
  "packages": {
    "com.anydesk.anydeskandroid": { "risk": "blocked" },
    "org.videolan.vlc": { "category": "Midia", "risk": "safe", "desc": "VLC" }
  },
  "profiles": {
    "mi-servidor": {
      "title": "Mi servidor",
      "action": "off",
      "profiles": ["servidor-seguro"],
      "categories": ["Midia"],
      "exclude": ["com.google.android.gm"]
    }
  }
}
```

| Campo | Valores |
|---|---|
| `risk` (paquete) | `safe`, `caution`, `danger`, `blocked` (lo protege: `appctl` no lo desactiva) |
| `needs` | paquetes que la app necesita; el plan avisa antes de desactivarlos |
| `action` (perfil) | `off` u `on` |
| `profiles`, `categories`, `packages`, `exclude` | lo que entra y sale del perfil |
| `risk` (perfil) | riesgos aceptados al elegir por categoría (por defecto: `safe` en `off`) |

Protecciones:

- un catálogo solo **sube** el riesgo; nada bloqueado se desbloquea;
- si algún catálogo tiene un error, no se desactiva nada hasta corregirlo (podrían faltar sus
  protecciones). Reactivar sigue funcionando;
- desactivar la última pantalla de inicio (launcher) ahora se trata como peligroso.

## Estado de las apps (`--list`)

Muestra el catálogo en tabla, con el estado de cada paquete instalado:

```bash
appctl --list                      # solo lo que está en el catálogo
appctl --list --all                # incluye paquetes fuera del catálogo
appctl --list --filter google      # filtra por nombre o descripción
appctl --list --json               # salida para scripts
```

Símbolos: `●` activo, `○` desactivado. La columna de riesgo dice `seguro`,
`cuidado`, `PERIGO` o `bloqueado` (`safe`, `caution`, `DANGER`, `blocked` con
`--lang en`).

## Archivos y directorios

| Ruta | Qué |
|---|---|
| `~/.appctl/snapshots/*.json` | Copias automáticas (`APPCTL_HOME` cambia la carpeta) |

## Seguridad

- **Nunca desinstala**: solo usa `pm disable-user` (reversible con `pm enable`).
- **Muestra el plan antes de aplicar** y pide confirmación; confirmación extra
  para los elementos marcados como "caution" (Play Store, Play Services, etc.).
- **Rechaza planes peligrosos**: sin teclado, sin launcher, con paquetes bloqueados.
- **Siempre hace copia de seguridad** antes de aplicar.

## Ver también

- [Seguridad](../seguranca.md) — justificación completa de la reversibilidad.
- [Solución de problemas](../troubleshooting.md) — qué hacer si la interfaz desaparece.
- [Automatización](../automacao.md) — aplicar perfiles por SSH en lote.
