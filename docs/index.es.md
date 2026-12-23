---
template: landing.html
title: Headless Lab
description: Conjunto de herramientas para convertir teléfonos Android antiguos con root en servidores headless.
hide:
  - navigation
  - toc
---

# 🧪 Headless Lab

**Convierte un teléfono Android viejo con root en un servidor headless de verdad.**

<p style="font-size: 1.1em; opacity: 0.85;">
Un conjunto de herramientas seguras y reversibles (Termux + Magisk o KernelSU) para mantener
teléfonos Android antiguos funcionando como servidores SSH 24/7: menos RAM desperdiciada en la
interfaz, swap/ZRAM bajo control, batería monitoreada y el toque fantasma de una pantalla
rota desactivado.
</p>

[:octicons-arrow-right-24: Empieza con la instalación](instalacao.md){ .md-button .md-button--primary }
[:octicons-tools-24: Conoce las herramientas](ferramentas/index.md){ .md-button }
[:octicons-shield-check-24: Lee el modelo de seguridad](seguranca.md){ .md-button }

---

## Por qué existe

Ese teléfono viejo guardado en un cajón —con la pantalla rota o simplemente demasiado
antiguo— todavía tiene CPU, 2 GB de RAM, Wi-Fi y su propia batería (un UPS gratuito).
**Headless Lab** nació para mantener vivo un Galaxy A03 Core como servidor SSH 24/7.

Todo está escrito con tres reglas:

1. **mostrar antes de tocar** — cada plan se muestra y se confirma antes de aplicarse;
2. **siempre dejar una forma de volver atrás** — respaldos automáticos y rollback nativo;
3. **nunca romper el arranque** — los hooks de arranque terminan con `0` y tienen un interruptor de apagado.

## Las 11 herramientas

| Comando | Qué hace | Root |
|---|---|:--:|
| [`appctl`](ferramentas/appctl.md) | TUI para desactivar/activar apps, aplicar perfiles, respaldar y reparar SystemUI, launcher y teclado | sí |
| [`createswap`](ferramentas/createswap.md) | Gestor de ZRAM + swapfile con panel de estado, dry-run, rollback y hook de arranque seguro | sí |
| [`battery`](ferramentas/battery.md) | Monitor de batería con barra, temperatura, salud, ciclos, corriente con signo y modo en vivo | sí\* |
| [`touch-ctl`](ferramentas/touch-ctl.md) | Desactiva/activa la pantalla táctil de forma reversible (ideal para el *ghost touch*) | sí |
| [`screen-state`](ferramentas/tela.md) | Informa si la pantalla está encendida (mediante código de salida, para automatización) | sí |
| [`screen-toggle`](ferramentas/tela.md) | Enciende, apaga o alterna la pantalla, leyendo primero el estado | sí |
| [`user-list`](ferramentas/user-list.md) | Mapa UID → paquetes → procesos → RAM | sí |
| [`labpulse`](ferramentas/labpulse.md) | Telemetría de batería, temperatura y recursos hacia Discord, con alertas y un panel web | no |
| [`fk-ctl`](ferramentas/fk-ctl.md) | Nombres personalizados de usuario y host (el kernel real se conserva) | no |
| [`hl-diag`](ferramentas/hl-diag.md) | Informe del dispositivo sin datos personales, para portar el catálogo y la batería a un modelo nuevo | sí\* |
| [`hl-env`](ferramentas/hl-env.md) | Detecta Android, arquitectura, root y termux-exec; es la base del instalador | no |

\* `battery` y `hl-diag` muestran lo que pueden sin root y completan el resto con root.

## Inicio rápido

```bash
# requisitos: Android con root (Magisk o KernelSU), Termux, Python 3.9+
pkg update && pkg install -y git python
pip install rich || pip install --break-system-packages rich

git clone https://github.com/C4-Labs/headless-lab.git ~/headless-lab
cd ~/headless-lab && ./install.sh

# prueba rápida
appctl --help
createswap --status
battery
```

Para más detalles, consulta [Instalación](instalacao.md). Para recetas de cron + `--json`,
consulta [Automatización](automacao.md).

## Dispositivos confirmados

| Dispositivo | Android / ROM | Root |
|---|---|---|
| Galaxy A03 Core (SM-A032M) | Android 13 Go (firmware oficial de Samsung) | Magisk |
| Redmi Note 12 4G (23021RAAEG) | Android 13, MIUI 14 (oficial) | KernelSU |

Consulta los detalles y las advertencias en [Dispositivos](dispositivos.md).

## Principios de seguridad

- **Nada se desinstala:** `appctl` usa `pm disable-user` / `pm enable`; siempre es reversible.
- **Planifica antes de actuar:** `appctl` muestra una tabla y pide confirmación; `createswap` tiene `--dry-run`.
- **Sin secretos en el código:** ninguna herramienta lee, escribe ni envía contraseñas, tokens, IMEI, número de serie, MAC o IP.
- **Arranque protegido:** no se instala nada en el arranque a menos que lo pidas explícitamente (`--install-boot`).

Lee la página de [Seguridad](seguranca.md) para ver la justificación completa.

!!! warning "Advertencia"
    Necesitas root. Tocar apps del sistema, la memoria, el arranque y los dispositivos de
    entrada puede dejar el equipo inestable o provocar un **bootloop**. Todo se hace **bajo
    tu propio riesgo**. Haz respaldos y prueba siempre primero con `--dry-run` / `-n`.
