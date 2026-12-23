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
| **1 Apps** | Lista de apps por categoría (Facebook, Google, Samsung, Unisoc, sistema), marcadas con `→` y aplicadas con `-` |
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
| `servidor` | Limpieza ligera, mantiene SystemUI | Servidor con acceso ocasional a la pantalla |
| `servidor-seguro` | :material-star:{ .mdx-heart } **recomendado** — limpieza + perfil conservador | Uso general como servidor SSH |
| `minimo` | Headless puro: limpieza + **SystemUI desactivado** | Dispositivo 100% remoto, solo SSH |
| `leve` | Solo apps pesadas (Chrome, Maps, YouTube...) | Uso diario con interfaz |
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

`appctl` **se niega** a desactivar paquetes críticos:

- `com.android.settings` (Ajustes)
- `com.topjohnwu.magisk` (Magisk)
- `com.termux` (Termux)
- proveedores de teclado (`com.android.inputmethod.*`)
- proveedores del launcher activo
- Contactos/Teléfono/Marcador en modo no headless

Si un perfil intenta tocar estos paquetes, la operación se cancela y se muestra la lista
de lo bloqueado. Tampoco puedes aplicar un plan que deje el dispositivo **sin
teclado**: es una protección para que AnyDesk/ADB sigan funcionando.

!!! note "Acceso root y errores"
    `appctl` comprueba root una vez (`id -u`) y ejecuta cada acción **solo una vez**. Si el
    script falla o se interrumpe, el mensaje dice "Failed as root" (no "No root").
    Reiniciar SystemUI usa `pidof`/`kill`, nunca `pkill -f`, que antes terminaba su
    propio comando (`su: code -15`).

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
appctl --repair --all     # corrige todo lo marcado
```

## Copias de seguridad y restauración

Antes de cada lote de cambios (perfiles, `--disable`, `--repair`), `appctl`
guarda una instantánea en `~/.appctl/snapshots/<timestamp>.json` que contiene:

- lista de paquetes y estado anterior (`enabled` / `disabled`);
- versión de `pm` y de Android;
- comando que generó la instantánea.

```bash
appctl --restore last        # deshace el último lote
appctl --restore list        # lista las instantáneas disponibles
appctl --restore <id>        # restaura una instantánea concreta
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

## Estado de las apps (`--list`)

Imprime el catálogo completo en formato de tabla:

```text
[+] Facebook  0/2 disabled
[-] Google  3/8 disabled  2 marked
  ● com.android.chrome                              safe
  ○ →OFF com.android.vending                       caution
  ● com.google.android.apps.docs                    safe
  ○ →OFF com.google.android.apps.maps               safe
```

Símbolos: `●` activado, `○` desactivado, `→OFF` marcado para desactivar, `-` marcado
como caution, `+` seguro.

## Archivos y directorios

| Ruta | Qué es |
|---|---|
| `~/.appctl/snapshots/*.json` | Copias de seguridad automáticas |
| `~/.appctl/catalog.json` | Catálogo de apps reconocidas (Samsung/Google Go) |
| `~/.appctl/state.json` | Estado actual (caché) |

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
