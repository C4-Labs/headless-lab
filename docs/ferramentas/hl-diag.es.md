# hl-diag

Genera un **informe del dispositivo sin datos personales**, para portar Headless Lab a un
modelo nuevo (catálogo de `appctl`, lectura de batería, estado de la pantalla) y para adjuntar a un
[informe del dispositivo](https://github.com/C4-Labs/headless-lab/issues/new/choose).

```bash
hl-diag                      # escribe ~/hl-diag-<model>.txt
hl-diag --stdout             # imprime en lugar de escribir
hl-diag -o report.txt        # elige el archivo
hl-diag --with-user-apps     # incluye los nombres de las apps que instalaste
hl-diag --no-root            # no pide root (informe parcial)
hl-diag --full               # volcado completo SIN filtro, solo para ti
```

!!! warning "`--full`"
    Escribe todo (todas las propiedades, `dumpsys`, cada app) **sin** el filtro de privacidad, en `~/hl-diag-full-<model>.txt`. Contiene número de serie, IPs y MACs: guárdalo para ti y nunca lo pegues en un issue público.

## Qué incluye

Modelo, versiones de Android y ROM, kernel y RAM, tipo de root y SELinux, versiones de Python y Termux;
batería (sysfs, `dumpsys battery` y `battery --debug`), zonas térmicas,
estado de la pantalla, launcher y teclado activos, y la lista de **paquetes del sistema** con
UID, los desactivados y los desinstalados.

## Qué nunca incluye

Número de serie, IMEI, MAC, IP, SSID, correo electrónico, cuentas y **apps de usuario** (solo el
recuento, a menos que uses `--with-user-apps`). El texto también pasa por un filtro que sustituye IPs, MACs
y correos por `<ip>`, `<mac>`, `<email>`. **Lee el archivo antes de compartirlo.**

El root se pide **una sola vez** (una única llamada a `su`). Códigos de salida: `0` correcto, `2` sin root
(informe parcial), `64` uso no válido.
