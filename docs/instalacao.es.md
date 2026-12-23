# Instalación

## Requisitos previos

| Requisito | Por qué | Cómo obtenerlo |
|---|---|---|
| **Android con root (Magisk o KernelSU)** | Las herramientas tocan `pm`, `dumpsys`, `input`, `sysfs` y `/dev/input`; todo eso requiere root | [magisk.me](https://magisk.me/), [kernelsu.org](https://kernelsu.org/) o los canales oficiales |
| **Termux** | Shell donde se ejecutan los comandos | [F-Droid](https://f-droid.org/packages/com.termux/) o [releases de GitHub](https://github.com/termux/termux-app/releases) — **no uses la versión de Play Store** (obsoleta) |
| **Python 3.9+** | Ejecuta `appctl`, `battery`, `createswap`, `user-list` | `pkg install python` |
| **`rich`** | Biblioteca de TUI y colores usada por los scripts de Python | Se instala automáticamente con `install.sh` |
| **Permiso de root para Termux** | Sin él, `su -c` falla y aparece "no root" | Magisk → Superuser, o KernelSU Manager → Superuser: permite Termux |

## Paso a paso

```bash
# 1. dependencias base
pkg update && pkg install -y git python

# 2. biblioteca rich (install.sh lo intenta, pero hazlo manualmente para estar seguro)
pip install rich || pip install --break-system-packages rich

# 3. clonar e instalar (crea enlaces simbólicos en $PREFIX/bin)
git clone https://github.com/C4-Labs/headless-lab.git ~/headless-lab
cd ~/headless-lab && ./install.sh
```

Salida esperada del paso 3:

```text
[+] appctl
[+] battery
[+] createswap
[+] screen-state
[+] screen-toggle
[+] touch-ctl
[+] user-list
[+] 7 commands installed in /data/data/com.termux/files/usr/bin
[*] test:  appctl --help   |   battery   |   createswap --status
```

## El instalador

`install.sh` detecta el dispositivo (Android, arquitectura, root, `termux-exec`), instala lo
que falte, crea los comandos y verifica cada uno **sin `LD_PRELOAD`**. Como Android no tiene
`/usr/bin/env`, cada comando se crea llamando al intérprete por su ruta absoluta.

| Opción | Efecto |
|---|---|
| `-y`, `--yes` | acepta los valores predeterminados seguros, sin preguntas |
| `-n`, `--dry-run` | muestra lo que haría |
| `--mode link\|copy` | `link` (predeterminado): usa esta carpeta; `copy`: copia a `$PREFIX/share/headless-lab` |
| `--fklib ask\|now\|later\|skip` | qué hacer con libfk |
| `--doctor` / `--update` / `--uninstall` | verificar, actualizar, eliminar |

**libfk:** antes de preguntar, el instalador explica qué hace y sus riesgos, y ofrece
*compilar ahora*, *dejar para después* (imprime el comando exacto, `fk-ctl install`) o *no*.
Sin una terminal interactiva, no compila nada.

## Instalar desde el release (sin clonar)

Si solo quieres las herramientas, sin la documentación ni el historial de Git:

```bash
pkg install -y python curl tar
curl -L https://github.com/C4-Labs/headless-lab/releases/latest/download/headless-lab.tar.gz | tar xz
cd headless-lab && ./install.sh
```

El paquete contiene solo `bin/`, `src/`, `install.sh` y `LICENSE`. También hay un `.zip`,
cada herramienta adjunta por separado y un archivo `SHA256SUMS` (`sha256sum -c SHA256SUMS`).
Puedes verlos todos en [Releases](https://github.com/C4-Labs/headless-lab/releases).

<div markdown="1" style="text-align:center">
![Instalación desde el release en Termux](img/instalar-release.en.png){ width="70%" }
</div>

*Captura simulada del instalador real.*

## Idioma

Los mensajes están en portugués por defecto. Para inglés usa `--lang en` en cualquier
herramienta (`battery --lang en`, `touch-ctl status --lang en`) o define `export HL_LANG=en`
en `~/.bashrc`. Las herramientas no tienen español: solo hablan portugués e inglés.

## Verificación posterior a la instalación

```bash
# ¿funciona root?
su -c id
# debería mostrar: uid=0(root) gid=0(root) groups=0(root)

# ¿están las herramientas en PATH?
command -v appctl createswap battery touch-ctl screen-state screen-toggle user-list

# versión de cada herramienta (todas aceptan --version o -V)
for t in appctl battery createswap fk-ctl hl-diag hl-env labpulse screen-state screen-toggle touch-ctl user-list; do $t --version; done

# prueba rápida de cada una (no cambia nada)
appctl --list
createswap --status
battery
touch-ctl status
screen-state
user-list --top 5
```

Si `su -c id` pide permiso en Magisk y lo niegas por accidente, abre
**Magisk → Superuser → Termux** y concede el acceso. En KernelSU, concede antes el permiso a
Termux en **KernelSU Manager → Superuser**. Sin esto, cada herramienta que necesite root
informará "no root" con el motivo exacto.

## Dónde viven los archivos

| Ruta | Qué es |
|---|---|
| `~/headless-lab/` | Clon del repositorio (fuente de los scripts) |
| `$PREFIX/bin/<cmd>` | Enlaces simbólicos a `~/headless-lab/bin/<cmd>` |
| `~/.appctl/snapshots/` | Respaldos de `appctl` antes de cada lote |
| `/data/local/tmp/createswap-boot.log` | Registro del hook de arranque de `createswap` |
| `/data/local/tmp/touch-ctl.state` | Estado de `touch-ctl` para la restauración |
| `/data/local/tmp/createswap.disable` | Archivo bandera que desactiva el hook de arranque |

## Desinstalación

```bash
cd ~/headless-lab && ./install.sh --uninstall
# elimina los comandos de $PREFIX/bin
```

Para una limpieza completa:

```bash
# advertencia: borra respaldos y estado
rm -rf ~/.appctl
rm -f /data/local/tmp/touch-ctl.state /data/local/tmp/createswap*.disable /data/local/tmp/createswap-boot.log

# deshace swap/ZRAM si sigue activo
createswap --clear all

# elimina el hook de arranque (Magisk o KernelSU), si está instalado
createswap --uninstall-boot

# por último, borra el clon
rm -rf ~/headless-lab
```

## Actualización

```bash
cd ~/headless-lab
git pull
./install.sh   # vuelve a crear los enlaces (idempotente)
```

Si moviste `~/headless-lab` a otro lugar, los enlaces se rompen. Ejecuta
`./install.sh` de nuevo desde la nueva ubicación para recrearlos.

## Opcional: autocompletado de `createswap`

```bash
pip install argcomplete
createswap --completion
# sigue las instrucciones impresas (activa argcomplete en tu shell)
```

Después, TAB completa los subcomandos, los tamaños (`1G`, `50%`) y las opciones.

## Solución de problemas de instalación

| Síntoma | Causa probable | Solución |
|---|---|---|
| `python3 not found` | Python no está instalado | `pkg install python` |
| `rich missing` | `pip` falló (PEP 668) | `pip install --break-system-packages rich` |
| `bin/ folder not found` | Se ejecutó `install.sh` fuera del clon | `cd ~/headless-lab && ./install.sh` |
| `does not look like Termux` | Se ejecuta en PC u otra shell | Funciona, pero ajusta `INSTALL_BIN` |
| los comandos desaparecen tras reiniciar | Los enlaces apuntan a `~/storage` | Mueve el clon a `~/` y reinstala |

!!! info "Por qué no usar la versión de Termux de Play Store"
    La versión de Termux en Play Store está obsoleta y falla en Android 12+ por los cambios
    en la política de ejecución en segundo plano. Usa siempre la de F-Droid o el APK de los
    releases de GitHub.
