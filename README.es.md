<div align="center">

<img src="docs/img/banner.png" alt="Headless Lab: Android antiguo → servidor headless" width="720">

<br>

<img src="docs/img/terminal-demo.svg" alt="Demostración animada: appctl, createswap, repair y battery en la terminal de Termux" width="720">

<br>

<a href="README.md"><img alt="Português" src="https://img.shields.io/badge/🇧🇷_Português-ler_em-555555?style=for-the-badge"></a>
<a href="README.en.md"><img alt="English" src="https://img.shields.io/badge/🇺🇸_English-read_in-555555?style=for-the-badge"></a>
<a href="README.es.md"><img alt="Español" src="https://img.shields.io/badge/🌎_Español-seleccionado-3DDC84?style=for-the-badge"></a>

<br>

### Convierte un teléfono Android antiguo con root en un servidor headless de verdad.

*Herramientas seguras y reversibles (Termux + Magisk o KernelSU) para darles una segunda vida a los teléfonos viejos como servidores SSH 24/7.*

[![Python](https://img.shields.io/badge/Python-3.9%2B-3776AB?logo=python&logoColor=white)](#-instalación)
[![Bash](https://img.shields.io/badge/Bash-5.x-4EAA25?logo=gnubash&logoColor=white)](#-instalación)
[![Android](https://img.shields.io/badge/Android-13%20(Go%20%C2%B7%20MIUI%2014)-3DDC84?logo=android&logoColor=white)](#-probado-en)
[![Termux](https://img.shields.io/badge/Termux-ready-000000?logo=termux&logoColor=white)](https://github.com/termux/termux-app)
[![Magisk](https://img.shields.io/badge/root-Magisk-00AF9C)](https://github.com/topjohnwu/Magisk)
[![KernelSU](https://img.shields.io/badge/root-KernelSU-F57C00)](https://github.com/tiann/KernelSU)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue)](LICENSE)
[![Stars](https://img.shields.io/github/stars/C4-Labs/headless-lab?style=flat&logo=github)](https://github.com/C4-Labs/headless-lab/stargazers)
[![Último commit](https://img.shields.io/github/last-commit/C4-Labs/headless-lab)](https://github.com/C4-Labs/headless-lab/commits)

[**Demo**](#-demo) · [**Instalación**](#-instalación) · [**Herramientas**](#-herramientas) · [**Perfiles**](#-perfiles-de-appctl) · [**Seguridad**](#%EF%B8%8F-modelo-de-seguridad) · [**FAQ**](#-faq-y-solución-de-problemas) · [**Documentación**](#-documentación)

</div>

---

> 🇧🇷 🇺🇸 La salida de la CLI está disponible en portugués y en inglés (`--lang en` o `HL_LANG=en`). Los comandos, las opciones y los bloques de salida de ejemplo se muestran sin traducir.

## ⚡ En 30 segundos

| | |
|---|---|
| **Qué es** | 11 herramientas de línea de comandos (Python + Bash) para teléfonos Android con root (**Magisk** o **KernelSU**) que corren en Termux |
| **Para qué** | convertir un teléfono viejo en un servidor SSH 24/7 que use la menor cantidad posible de RAM y batería |
| **Por qué es seguro** | muestra el plan primero, hace una copia de seguridad, revierte por sí solo si algo falla y nunca bloquea el arranque |
| **Cómo empezar** | descarga el paquete del [release](https://github.com/C4-Labs/headless-lab/releases/latest) o haz `git clone` + `./install.sh` (ver [instalación](#-instalación)) |
| **Probado en** | Galaxy A03 Core (Android 13 Go, Magisk) y **Redmi Note 12 (MIUI 14, Android 13, KernelSU)**, ver [Probado en](#-probado-en) |
| **Idiomas** | mensajes en portugués e inglés (`--lang en` o `HL_LANG=en`) |

## 🎬 Demo

<p align="center">
  <img src="docs/img/appctl-demo.gif" alt="appctl en acción: recorriendo categorías y marcando apps para desactivar" width="520">
</p>

<p align="center"><sub><code>appctl</code> en un Galaxy A03 Core, manejado solo con la fila de teclas extra de Termux (grabación real, acelerada).</sub></p>

## 💡 Por qué existe

Ese teléfono en el cajón, con la pantalla rota o simplemente viejo, todavía tiene CPU, 2 GB de RAM, Wi-Fi y una batería que funciona como un UPS gratuito. **Headless Lab** nació para mantener vivo un **Samsung Galaxy A03 Core** como servidor SSH 24/7: menos RAM desperdiciada en la interfaz, swap/ZRAM bajo control, batería monitoreada y el *toque fantasma* de una pantalla rota apagado.

Cada herramienta sigue tres reglas:

| | Regla | En la práctica |
|---|---|---|
| 👀 | **Mostrar antes de tocar** | un plan en pantalla, `--dry-run` y una confirmación antes de cualquier cambio |
| ↩️ | **Siempre dejar una forma de volver** | copias de seguridad, deshacer y rollback automático |
| 🛟 | **Nunca bloquear el arranque** | el hook de arranque espera al sistema y siempre termina con `exit 0` |

### Sin y con Headless Lab

| Tarea | A mano | Con Headless Lab |
|---|---|---|
| Desactivar decenas de apps | memorizar nombres de paquetes y ejecutar `pm disable-user` uno por uno, sin saber cuáles son críticos | `appctl`: lista por categoría, riesgo en cada ítem, paquetes críticos bloqueados |
| Volver atrás | recordar qué desactivaste | copia de seguridad automática y `appctl --restore last` |
| Crear swap | `dd`, `mkswap`, `swapon`, prioridad y `swappiness` de memoria | `createswap`: panel, plan, protección de RAM y rollback |
| Desapareció la barra de navegación | adivinar qué servicio mataste | `appctl --repair` diagnostica y lo arregla |
| Pantalla rota con *toque fantasma* | reemplazar la pantalla | `touch-ctl off` (y `on` para volver) |

## 📸 Capturas de pantalla

> [!NOTE]
> `appctl`, `createswap` y `battery`: capturas **reales** de un Galaxy A03 Core (Android 13 Go) en Termux. Las de `touch-ctl`, del instalador y de `screen-*` se generaron en un **entorno simulado** que ejecuta el código real de las herramientas (valores ilustrativos).

### `appctl`: apps por categoría, marcadas con <kbd>→</kbd> y aplicadas con <kbd>-</kbd>

<p align="center">
  <img src="docs/img/appctl-apps.png" alt="appctl: lista de apps por categoría" width="46%">
  &nbsp;
  <img src="docs/img/appctl-marcados.png" alt="appctl: apps marcadas para desactivar" width="46%">
</p>

Las apps desactivadas aparecen tachadas, las marcadas muestran `-OFF`, y el panel de abajo explica el paquete y su riesgo (`seguro` = seguro, `cuidado` = con cuidado, `PERIGO` = peligro).

### `createswap`: panel de memoria y menú interactivo

<p align="center">
  <img src="docs/img/createswap-painel.png" alt="createswap: panel de RAM, ZRAM y swapfile, y menú" width="55%">
</p>

### `battery`: batería con barra, temperatura, salud y corriente

<p align="center">
  <img src="docs/img/battery.png" alt="battery: panel de batería" width="50%">
</p>

### `touch-ctl`: panel interactivo con bloqueo por área

<p align="center">
  <img src="docs/img/touch-ctl-painel.en.png" alt="Panel de touch-ctl: estado del táctil, la pantalla y la carga, con el menú" width="46%">
  &nbsp;
  <img src="docs/img/touch-ctl-areas.en.png" alt="Panel de touch-ctl: pestaña Areas con el mapa proporcional de la pantalla" width="46%">
</p>

<p align="center">
  <img src="docs/img/touch-ctl-areas.en.gif" alt="Editando un área: flechas, coordenadas en % y ESC para cancelar" width="60%">
</p>

<p align="center"><sub>Editando el área: <kbd>Enter</kbd> edita, <kbd>c</kbd> escribe las coordenadas en %, <kbd>Enter</kbd> guarda y <kbd>ESC</kbd> cancela. El mapa sigue la proporción del panel táctil, pero es una vista previa aproximada.</sub></p>

<p align="center">
  <img src="docs/img/touch-ctl-detalhes.en.png" alt="Panel de touch-ctl: pestaña Details" width="46%">
  &nbsp;
  <img src="docs/img/touch-ctl-status.en.png" alt="Estado de touch-ctl" width="46%">
</p>

### Instalar desde el release y `screen-state` / `screen-toggle`

<p align="center">
  <img src="docs/img/instalar-release.en.png" alt="Instalación desde el release y cambio de idioma" width="46%">
  &nbsp;
  <img src="docs/img/screen-state.en.png" alt="screen-state y screen-toggle" width="46%">
</p>

<details>
<summary><b>appctl: pestaña Repair</b> (salida ilustrativa generada en un entorno simulado)</summary>

```text
appctl Unisoc Lab
 1 Apps   2 Profiles   3 Repair   4 Backups   5 Lab
  ⚠ SystemUI (bars and notifications)           fixable
  ⚠ Google Play Services (push)                 fixable
  ✔ Initial setup
  ✔ Navigation buttons
  ✔ Launcher (home screen)
  ℹ Wallpaper
  ✔ Keyboard
╭─────────────────────────────────────────────────  1/11  ─╮
│ SystemUI (bars and notifications)                        │
│ → fix: re-enables SystemUI (brings back bars, buttons    │
│ and wallpaper)                                           │
╰──────────────────────────────────────────────────────────╯
↑↓ move → fix - all r redo
```

</details>

## ✨ Características

- 🧰 **11 herramientas, dependencias mínimas:** Python + [`rich`](https://github.com/Textualize/rich) y Bash simple, incluso en ARM de 32 bits.
- 🔐 **Root sin complicaciones (Magisk o KernelSU):** cada script intenta primero directo, luego `su -c` (Magisk, KernelSU o APatch), luego `sudo`. Nunca tienes que escribir `sudo`, y cuando el root falla recibes el motivo exacto y la pista correcta para tu app de root.
- ⌨️ **Pensado para el teclado de Termux:** la TUI de `appctl` funciona solo con las flechas, <kbd>HOME</kbd>/<kbd>END</kbd>, <kbd>PGUP</kbd>/<kbd>PGDN</kbd>, <kbd>TAB</kbd>, <kbd>ESC</kbd>, <kbd>/</kbd> y <kbd>-</kbd>.
- 💾 **Copia de seguridad y deshacer:** `appctl` escribe una copia antes de cada lote; `createswap` revierte lo que hizo si algo falla a mitad del proceso.
- 🧪 **`--dry-run` y `--json`:** simula antes de aplicar y pasa la salida a scripts y automatizaciones.
- 🩹 **Reparación de la interfaz:** ¿se fueron la barra de navegación, las notificaciones, el launcher, el teclado o el fondo de pantalla? `appctl --repair` encuentra la causa y la arregla.

## 🚀 Inicio rápido

```bash
pkg update && pkg install -y git python
pip install rich || pip install --break-system-packages rich
git clone https://github.com/C4-Labs/headless-lab.git ~/headless-lab
cd ~/headless-lab && ./install.sh

appctl                  # abre la TUI de apps
createswap --status     # panel de RAM / ZRAM / swapfile
battery --watch 2       # batería en vivo
```

## 📦 Instalación

**Requisitos:** un teléfono Android con **root (Magisk o KernelSU)**, [Termux](https://github.com/termux/termux-app) (versión de F-Droid o GitHub) y Python 3.9+.

> [!NOTE]
> **Magisk y KernelSU funcionan igual**: las herramientas solo necesitan `su`. Después de instalar, concede permiso a Termux en tu app de root (*Magisk → Superuser* o *KernelSU Manager → Superuser*) y confirma con `su -c id`. `hl-env` detecta qué root usas (incluido APatch, que todavía no está probado).

1. Instala las dependencias:
   ```bash
   pkg update && pkg install -y git python
   pip install rich || pip install --break-system-packages rich
   ```
2. Descarga e instala (crea accesos directos en `$PREFIX/bin`):
   ```bash
   git clone https://github.com/C4-Labs/headless-lab.git ~/headless-lab
   cd ~/headless-lab && ./install.sh
   ```
3. Para desinstalar: `./install.sh --uninstall`.

**Sin clonar el repositorio** (solo herramientas, sin documentación): descarga el paquete desde el [último release](https://github.com/C4-Labs/headless-lab/releases/latest):

```bash
pkg install -y python curl tar
curl -L https://github.com/C4-Labs/headless-lab/releases/latest/download/headless-lab.tar.gz | tar xz
cd headless-lab && ./install.sh
```

El paquete contiene solo `bin/`, `install.sh` y `LICENSE` (también como `.zip`, con cada herramienta adjunta por separado y un archivo `SHA256SUMS`).

**Idioma:** los mensajes salen en portugués por defecto. Para inglés usa `--lang en` (por ejemplo, `touch-ctl status --lang en`) o `export HL_LANG=en`.

> [!TIP]
> Clona dentro de `~` de Termux, **no** en `~/storage` (el almacenamiento compartido no puede ejecutar scripts). Si ya existe un archivo con el mismo nombre en `$PREFIX/bin`, el instalador **no lo sobrescribe**: bórralo y vuelve a ejecutar la instalación.

Opcional: autocompletado con TAB para `createswap` con `createswap --completion` (las instrucciones se imprimen en pantalla).

## 🧰 Herramientas

| Comando | Qué hace | Root |
|---|---|:--:|
| [`appctl`](#appctl) | Centro de apps e interfaz: TUI, perfiles (servidor, headless), copias de seguridad y reparación de la UI | sí |
| [`createswap`](#createswap) | **ZRAM** + **swapfile** con panel, dry-run, rollback y un hook de arranque seguro | sí |
| [`battery`](#battery) | Monitor de batería: barra, temperatura, salud, ciclos, corriente con signo y modo en vivo | sí\* |
| [`touch-ctl`](#touch-ctl) | Activa y desactiva la pantalla táctil de forma reversible (ideal contra el *toque fantasma*) | sí |
| [`screen-state`](#screen-state--screen-toggle) | Indica si la pantalla está encendida, mediante su código de salida | sí |
| [`screen-toggle`](#screen-state--screen-toggle) | Enciende, apaga o alterna la pantalla, leyendo primero el estado | sí |
| [`user-list`](#user-list) | Mapa de UIDs → paquetes → procesos → RAM | sí |
| [`labpulse`](#labpulse) | Telemetría en Discord: panel en vivo, alertas y un panel web local | no |
| [`fk-ctl`](#fk-ctl) | Nombres de usuario y de host personalizados (`renato@a03core`) con el kernel real | no |
| [`hl-diag`](docs/ferramentas/hl-diag.es.md) | Informe del dispositivo sin datos personales, para portar el catálogo y la batería a un modelo nuevo | sí* |
| [`hl-env`](docs/ferramentas/hl-env.es.md) | Detecta Android, arquitectura, root (Magisk, KernelSU, APatch) y termux-exec; es la base del instalador | no |

\* `battery` muestra lo que puede sin root y completa el panorama con root.

### appctl

<details open>
<summary>Comandos y teclas</summary>

```bash
appctl                                  # TUI (↑↓ mover, → marcar, - aplicar, / buscar, TAB pestaña, ? ayuda)
appctl --list                           # catálogo y estado de cada app
appctl --profiles                       # perfiles disponibles
appctl --profile servidor-seguro -n     # solo muestra lo que se haría
appctl --profile minimo                 # headless: debloat + SystemUI apagada (confirmación extra)
appctl --profile ui                     # vuelve a activar SystemUI, launcher, fondo y teclado
appctl --repair                         # diagnostica y arregla la UI
appctl --disable youtube                # desactiva por fragmento de nombre (si es único)
appctl --restore last                   # deshace el último lote
```

| Tecla | Acción |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> · <kbd>PGUP</kbd> <kbd>PGDN</kbd> · <kbd>HOME</kbd> <kbd>END</kbd> | mover |
| <kbd>→</kbd> | marcar el ítem, abrir la categoría o ejecutar |
| <kbd>←</kbd> | volver / contraer |
| <kbd>-</kbd> | aplicar los ítems marcados (o arreglar todo, en la pestaña Repair) |
| <kbd>/</kbd> | buscar |
| <kbd>d</kbd> · <kbd>e</kbd> · <kbd>x</kbd> | marcar para desactivar · activar · quitar la marca |
| <kbd>TAB</kbd> · <kbd>1</kbd>-<kbd>5</kbd> | cambiar de pestaña (Apps, Profiles, Repair, Backups, Lab) |
| <kbd>u</kbd> · <kbd>r</kbd> | deshacer el último lote · recargar |
| <kbd>ESC</kbd> · <kbd>q</kbd> | salir |

Los paquetes críticos (ajustes, Magisk, Termux, proveedores) están **bloqueados**, y `appctl` rechaza cualquier plan que deje el teléfono sin teclado. Las copias de seguridad se guardan en `~/.appctl/snapshots`.

</details>

### createswap

<details>
<summary>Comandos</summary>

```bash
createswap                      # menú interactivo con el panel
createswap --status             # solo el panel
createswap --setup-zram 50%     # ZRAM con el 50% de la RAM (prioridad 100)
createswap --setup-swap 1G -n   # simula un swapfile de 1 GB (prioridad 10)
createswap --setup-zram 1G --setup-swap 2G --install-boot   # aplica y repite en cada arranque
createswap --clear              # elimina el swapfile (usa --clear zram|all para lo demás)
```

**Hook de arranque (Magisk y KernelSU):** vive en `/data/adb/service.d/99-createswap.sh`, se ejecuta en segundo plano, espera a que el sistema esté listo **y a que Termux sea accesible** (hasta 10 min; el almacenamiento de Termux solo se abre tras el primer desbloqueo), registra todo en `/data/local/tmp/createswap-boot.log` y **siempre termina con `exit 0`**. Para detenerlo: `createswap --uninstall-boot` o `touch /data/local/tmp/createswap.disable`.

</details>

### battery

<details>
<summary>Comandos</summary>

```bash
battery                 # panel único
battery --watch 2       # actualiza cada 2 s (Ctrl+C sale)
battery --json          # salida para scripts
```

</details>

### touch-ctl

<details>
<summary>Comandos y cómo funciona</summary>

<p align="center"><img src="docs/img/touch-ctl-areas.en.gif" alt="touch-ctl: editando un área bloqueada" width="55%"></p>

```bash
touch-ctl panel         # panel interactivo (flechas/Enter/TAB/ESC): estado, áreas, detalles, log
touch-ctl -v            # todo: pantalla/suspensión, carga, driver, IRQ, quién abre el nodo, áreas
touch-ctl -v --json > info.json   # lo mismo en JSON (funciona con redirección)
touch-ctl status        # ¿táctil activo o desactivado? (salida 0 = activo)
touch-ctl off           # desactiva la pantalla táctil
touch-ctl on            # reactiva (con las áreas bloqueadas, si las hay)
touch-ctl test 15       # desactiva por 15 s y vuelve sola (prueba segura)
touch-ctl area preset foto   # bloquea solo la región rota (toque fantasma localizado)
touch-ctl area learn --save  # aprende dónde están los toques fantasma
touch-ctl repair        # recrea el nodo /dev/input si Android perdió el táctil
touch-ctl off --name NAME    # si tu pantalla táctil no se llama "touchpanel"
```

**Cómo funciona (2.0).** `off` ya no borra el nodo `/dev/input/eventN`: un daemon root toma la pantalla táctil con `EVIOCGRAB` y descarta los toques. `on` mata el daemon y el kernel libera el táctil de inmediato; si el daemon muere, el táctil **vuelve** (el lado seguro). El método antiguo sigue disponible como `--method node`, corregido (el nodo se recrea legible para que Android pueda abrirlo). El bloqueo por área filtra los toques y reenvía el resto a través de una pantalla táctil virtual (`/dev/uinput`); solo toma el control después de confirmar que Android abrió el dispositivo virtual. Los valores de área son % del panel (0–100), así que no dependen de la resolución.

**Seguridad:** mantén **Vol+ y Vol-** durante 3 s para liberar el táctil · `touch /data/local/tmp/touch-ctl.disable` detiene el daemon · `touch-ctl boot on` reactiva solo el *filtro de áreas* al arrancar (nunca el bloqueo total). Códigos de salida: `0` ok, `1` fallo, `2` uso inválido, `3` sin root, `4` pantalla táctil no encontrada.

> [!WARNING]
> Si usas las teclas extra de Termux **en la propia pantalla del teléfono**, usa `touch-ctl test` (vuelve sola): sin táctil no puedes pulsar nada. El `off` simple es para quienes usan SSH.

</details>

### screen-state / screen-toggle

<details>
<summary>Comandos</summary>

```bash
screen-state                 # "Screen On" / "Screen Off" (salida 0 = encendida, 1 = apagada, 2 = no se pudo leer)
screen-state -q && echo "on"         # úsalo en scripts
screen-toggle                # alterna
screen-toggle --on           # enciende solo si está apagada
screen-toggle --off -q       # apaga solo si está encendida, en silencio
screen-toggle --unlock        # enciende y quita la pantalla de bloqueo (sin PIN ni contraseña)
screen-toggle --brightness 80 # brillo 0-255, auto, min, max
screen-state --wait-on -t 10  # espera a que la pantalla se encienda
screen-state --watch          # sigue los cambios de estado
screen-state -j               # JSON: app en primer plano, batería, bloqueo...
```

Usa `KEYCODE_WAKEUP`/`KEYCODE_SLEEP` (idempotentes) en lugar del botón de encendido y confirma el resultado volviendo a leer el estado.

</details>

### labpulse

Telemetría del dispositivo en Discord mediante webhook, pensada para un equipo débil (solo usa la biblioteca estándar). Un único mensaje se edita en cada ciclo, con alertas, recordatorios y un panel web local (enlace de solo lectura por Tailscale). Reemplaza al antiguo `webbat`.

<details>
<summary>Comandos</summary>

```bash
labpulse setup               # asistente (webhook de Discord)
labpulse test                # valida y envía un mensaje de prueba
labpulse daemon              # panel en vivo + alertas + panel web
labpulse show --json         # telemetría en la terminal
labpulse link                # enlaces del panel web
```

Guía completa en la [documentación](https://c4labs.fefeh.fun/es/ferramentas/labpulse/).

</details>

### fk-ctl

Cambia solo los **nombres** mostrados de usuario, grupo y hostname mediante `LD_PRELOAD` (`libfk`, en C); uid, home, shell y el kernel (`uname -r`, fastfetch) siguen siendo reales. Se añade a `libtermux-exec`, nunca lo reemplaza.

```bash
fk-ctl install && fk-ctl set host a03core && fk-ctl test
```

## user-list

<details>
<summary>Comandos</summary>

```bash
user-list                    # cada UID con paquetes, procesos y RAM
user-list -3 --sort mem      # solo apps instaladas por el usuario, las más pesadas primero
user-list -d                 # solo UIDs con paquetes desactivados
user-list -f termux --json   # filtro + JSON
```

</details>

## 📋 Perfiles de `appctl`

Un perfil es una lista de cambios ya preparada. **Simula siempre primero** con `-n`.

| Perfil | Qué hace | Cuándo usarlo |
|---|---|---|
| `servidor-seguro` ⭐ | desactiva las apps del catálogo de Facebook, Google, Samsung y de terceros, **sin** tocar la interfaz ni el teclado | el predeterminado para un servidor |
| `minimo` (alias `headless`) | `servidor-seguro` + apaga SystemUI | solo SSH, sin pantalla (confirmación extra) |
| `servidor` | todas las categorías de apps, **incluidos el launcher y el teclado**, excepto SystemUI (el antiguo *ultra-debloat*) | solo si sabes lo que haces |
| `leve` | la lista antigua `desativar-apps` | debloat ligero |
| `restaurar-leve` | vuelve a activar la lista antigua `ativar-apps` | deshacer `leve` |
| `restaurar-interface` (alias `ui`) | vuelve a activar SystemUI, launcher, fondo de pantalla y teclado | la pantalla volvió sin barras |
| `restaurar-tudo` | vuelve a activar todo lo del catálogo | empezar de cero |

## 🧠 Cómo se organiza la memoria

```mermaid
flowchart LR
    APP[Apps y servicios] --> RAM[(RAM)]
    RAM -- "se agota" --> Z["ZRAM<br/>comprime dentro de la RAM<br/>prioridad 100 (se usa primero)"]
    Z -- "lleno" --> S["swapfile en /data<br/>prioridad 10 (solo después)"]
    S -. "límite: 40% del espacio libre" .-> D[(/data)]
```

`createswap` revisa la RAM libre (15% como mínimo) antes de cualquier `swapoff`, respeta el límite del 40% en `/data` y revierte todo si un paso falla.

## 🛡️ Modelo de seguridad

Flujo compartido por las herramientas (cada una usa las partes que le corresponden):

```mermaid
flowchart LR
    A[Comando o TUI] --> B[Buscar root<br/>directo → su → sudo]
    B --> C[Leer el estado actual]
    C --> D[Construir el plan]
    D --> E{¿Confirmar?}
    E -- "no o dry-run" --> F[Nada cambia]
    E -- sí --> G[Copia de seguridad]
    G --> H[Aplicar]
    H --> I{¿Funcionó?}
    I -- sí --> J[Listo]
    I -- no --> K[Rollback]
```

| Herramienta | Protección |
|---|---|
| `appctl` | usa `pm disable-user`/`pm enable` (nada se desinstala); bloquea paquetes críticos; se niega a dejar el teléfono sin teclado; copia de seguridad antes de cada lote; 3 confirmaciones para ítems peligrosos |
| `createswap` | `--dry-run`; guardia de RAM libre antes de `swapoff`; límite del 40% en `/data`; rollback; hook de arranque que espera al sistema y a Termux, con registro y `exit 0` |
| `touch-ctl` | el táctil vuelve solo si el daemon muere; prueba temporizada (`test`); Vol+ y Vol- liberan el táctil |
| `screen-*` | idempotentes y confirman el resultado releyendo el estado |

Ninguna herramienta lee, guarda ni envía contraseñas, tokens, IMEI, número de serie, MAC o IP, y no se instala nada al arrancar a menos que lo pidas (`--install-boot`).

## ✅ Probado en

| Dispositivo | Android / ROM | Root | Terminal | Estado |
|---|---|---|---|---|
| Galaxy A03 Core (SM-A032M, ARM de 32 bits, 2 GB RAM) | Android 13 Go, firmware oficial de Samsung (One UI Core) | Magisk | Termux + Python 3 + `rich` | ✅ **Validado**: todas las herramientas |
| **Redmi Note 12 4G** (23021RAAEG, Snapdragon 685, ≈5.5 GB RAM) | **Android 13, MIUI 14** (ROM oficial de Xiaomi) | **KernelSU** | Termux + Python 3 + `rich` | ✅ **Validado**: suite de pruebas 140/140 y herramientas en el propio dispositivo |
| **Galaxy J7 Prime** (SM-G610M) | Android 8.1, Havoc OS | Magisk · suite 140/140 y pruebas manuales; sin ZRAM en el kernel |

**Redmi Note 12 (MIUI 14, KernelSU).** La suite de pruebas (`tests/run.sh`, 140 comprobaciones) pasó completa en el propio dispositivo, y `battery`, `screen-state`, `user-list`, `touch-ctl status` y `createswap` se verificaron con el hardware real (la pantalla táctil se detectó sola y `createswap` creó y activó un swapfile de 4 GB). El **hook de arranque de `createswap` se confirmó en un reinicio real con KernelSU**: ZRAM, swapfile y swappiness se volvieron a aplicar por sí solos. Queda un punto abierto: **el catálogo de `appctl` todavía no conoce las apps de MIUI**, solo las de Google y Samsung.

¿Funciona en otros dispositivos? Probablemente, pero **el catálogo de apps de `appctl` está enfocado en Samsung/Google Go** (MIUI aún no está catalogado) y el nombre de la pantalla táctil que usa `touch-ctl` puede ser distinto (`--name`). **¿Lo probaste en otro teléfono?** Ejecuta [`hl-diag`](docs/ferramentas/hl-diag.es.md) y abre un [issue de informe de dispositivo](https://github.com/C4-Labs/headless-lab/issues/new/choose) sin número de serie, IMEI, MAC, IP ni nombre de red.


## ❓ FAQ y solución de problemas

<details>
<summary><b>¿Necesito root?</b></summary>

Sí, para casi todo. `battery` muestra lo básico sin root, pero las demás herramientas dependen de root (`su`), de Magisk o de KernelSU.

</details>

<details>
<summary><b>Me aparece "Library 'rich' not found"</b></summary>

Instálala con `pip install rich` (o `pip install --break-system-packages rich` en versiones recientes de Termux).

</details>

<details>
<summary><b>Me aparece una advertencia de root denegado</b></summary>

Concede permiso a Termux en tu app de root: en **Magisk**, en *Superuser*; en **KernelSU Manager**, en *Superuser*. Pruébalo con `su -c id` (debe mostrar `uid=0(root)`). La pista que imprime la herramienta ya indica la app correcta.

</details>

<details>
<summary><b>¿Funciona con KernelSU? ¿Y en Xiaomi (MIUI)?</b></summary>

Sí. Las herramientas solo necesitan `su`, y KernelSU lo proporciona. El soporte se confirmó en un **Redmi Note 12 con MIUI 14 (Android 13) y KernelSU**: la suite de pruebas pasó 140/140 en el dispositivo y las herramientas funcionaron en él. Concede permiso a Termux en *KernelSU Manager → Superuser* y prueba con `su -c id`. Una advertencia: el catálogo de `appctl` todavía no conoce las apps de MIUI (ver [Probado en](#-probado-en)).

</details>

<details>
<summary><b>El swap no volvió después de reiniciar (hook de arranque)</b></summary>

Revisa el registro: `su -c 'tail -20 /data/local/tmp/createswap-boot.log'`. Si dice que el sistema no está listo o que faltan archivos, Termux seguía bloqueado cuando se ejecutó el hook: con el cifrado de Android, los datos de Termux solo se abren tras el primer desbloqueo. Por eso el hook actual espera hasta 10 minutos. Actualiza el repositorio, ejecuta `createswap --install-boot` de nuevo y verifica con `cat /proc/swaps`. Para desactivar el hook: `createswap --uninstall-boot`.

</details>

<details>
<summary><b>¿Cómo dejo todo como estaba?</b></summary>

- Apps: `appctl --profile restaurar-tudo` (o `appctl --restore last`).
- Se fue la interfaz: `appctl --profile ui` y `appctl --repair`.
- Swap/ZRAM: `createswap --clear all` y `createswap --uninstall-boot`.
- Táctil: `touch-ctl on` (o reinicia el teléfono).

</details>

<details>
<summary><b>El teléfono perdió su barra, sus notificaciones o su fondo. ¿Y ahora qué?</b></summary>

Casi siempre es por la SystemUI desactivada (`com.android.systemui`) o por el launcher. Ejecuta `appctl --repair` por SSH: lo diagnostica y lo arregla.

</details>

<details>
<summary><b><code>install.sh</code> no creó el acceso directo de algún comando</b></summary>

Ya existe un archivo normal con ese nombre en `$PREFIX/bin` (de versiones anteriores). El instalador no lo sobrescribe: bórralo y ejecuta `./install.sh` de nuevo.

</details>

<details>
<summary><b>¿Puedo editar el repositorio desde VS Code?</b></summary>

Sí, pero el repositorio de GitHub y tu teléfono son copias separadas. Los cambios solo llegan al teléfono con `git pull`, y como los comandos se ejecutan como root, **lee el diff antes de hacer pull**: `git fetch && git diff HEAD..origin/master`.

</details>

## 🗺️ Hoja de ruta

- [x] `appctl`, `createswap`, `battery`, `touch-ctl`, `screen-state`, `screen-toggle`, `user-list` y `labpulse`
- [x] Instalador con accesos directos y desinstalación
- [x] README en inglés
- [x] Bloquear solo una región de la pantalla táctil (útil para el *toque fantasma* localizado) — `touch-ctl area`
- [x] Panel táctil interactivo — `touch-ctl panel`
- [x] Mensajes de las herramientas en inglés (`--lang en`)
- [x] Release con paquete ligero (`.tar.gz`/`.zip`) y `SHA256SUMS`
- [x] Soporte de KernelSU, confirmado en un Redmi Note 12 (MIUI 14, Android 13)
- [ ] Informes de otros dispositivos

## ⚠️ Aviso legal (leer antes de usar)

> [!CAUTION]
> **Necesitas root.** Cambiar apps del sistema, memoria, arranque y entrada táctil puede dejar el teléfono inestable o en un **bootloop**. Todo se hace **bajo tu propio riesgo**.

- **Haz copia de seguridad** de tus datos y ten una forma de recuperar el teléfono (recovery, ADB, SSH funcionando) antes de probar.
- Prueba siempre primero con `--dry-run` / `-n`. Desactivar el launcher, SystemUI o el teclado puede dejar el teléfono **sin ninguna interfaz**; `appctl --profile ui` y `appctl --repair` existen para eso, pero dependen de que tengas acceso por SSH o por terminal.
- Este proyecto **no está afiliado ni respaldado por** Samsung, Xiaomi, Google, Unisoc, Termux, Magisk ni KernelSU. Las marcas pertenecen a sus respectivos dueños.
- Software provisto "tal cual", sin garantía (ver la [licencia](LICENSE)).

## 📚 Documentación

La documentación completa, con guías paso a paso, está en el sitio web: **[c4labs.fefeh.fun](https://c4labs.fefeh.fun/es/)**. Lo esencial también está aquí, como referencia rápida:

| Quiero... | Comando |
|---|---|
| Explorar y desactivar apps en la TUI | `appctl` |
| Simular un perfil sin cambiar nada | `appctl --profile servidor-seguro -n` |
| Poner el teléfono en modo headless | `appctl --profile minimo` |
| Recuperar la barra, las notificaciones y el launcher | `appctl --repair` o `appctl --profile ui` |
| Deshacer el último lote de cambios | `appctl --restore last` |
| Ver RAM, ZRAM y swapfile | `createswap --status` |
| Crear ZRAM + swapfile y mantenerlos entre arranques | `createswap --setup-zram 1G --setup-swap 2G --install-boot` |
| Detener el hook de arranque | `createswap --uninstall-boot` |
| Ver la batería en vivo | `battery --watch 2` |
| Apagar el táctil (toque fantasma) | `touch-ctl off` · volver con `touch-ctl on` |
| Saber si la pantalla está encendida (en scripts) | `screen-state -q && echo on` |
| Apagar o encender la pantalla | `screen-toggle --off` · `screen-toggle --on` |
| Ver quién usa la RAM, por UID | `user-list -3 --sort mem` |
| Ver qué root se detectó y qué hacer | `hl-env root-hint` |

**Códigos de salida de `appctl`:** `0` ok · `1` error · `2` sin root · `3` plan rechazado por seguridad · `5` cancelado · `64` uso inválido.

**Archivos que crean las herramientas:** `~/.appctl/snapshots/` (copias de seguridad de `appctl`), `/data/local/tmp/createswap-boot.log` (registro de arranque), `/data/local/tmp/createswap.disable` (interruptor que desactiva el hook), `/data/adb/service.d/99-createswap.sh` (el hook, solo con `--install-boot`).

## 🤝 Contribuir

Se aceptan issues y PRs, sobre todo informes de otros dispositivos. **Al pegar logs o capturas, quita el número de serie, IMEI, MAC, IP, nombre de red y nombre del dispositivo.** Prueba siempre con `--dry-run` / `-n` en tu propio teléfono antes de abrir un PR; ver [CONTRIBUTING](CONTRIBUTING.md).

## 📄 Licencia y créditos

[MIT](LICENSE). Creado por [Renato](https://github.com/Renato-dev1) · [C4-Labs](https://github.com/C4-Labs).

<div align="center">

⭐ Si este proyecto le dio una segunda vida a un teléfono viejo, deja una estrella.

</div>
