# hl-env

Detecta el entorno e indica qué hacer: Android (versión, SDK, ROM), dispositivo, arquitectura y userland (32/64 bits), RAM, Termux, **root** (Magisk, KernelSU, APatch o ninguno), `termux-exec`, `/usr/bin/env`, Python, `rich` y un compilador.

No necesita root, no escribe nada y es rápido. Es la base de `install.sh` y de las sugerencias de root de las demás herramientas.

```bash
hl-env                  # resumen legible
hl-env --json           # todo en JSON (para scripts)
eval "$(hl-env --sh)"   # variables HLE_* en tu script
hl-env root-hint        # sugerencia de root según lo detectado
hl-env probe-root       # ejecuta realmente `su -c id` (tu app de root puede mostrar un aviso)
```

!!! info "Por qué importa"
    Android no tiene `/usr/bin/env`; sin `termux-exec` cargado, `#!/usr/bin/env python3` se rompe (ocurre en Android 8.1). `install.sh` usa `hl-env` para crear los comandos que llaman al intérprete por ruta absoluta.

Otro script puede cargarlo: `. hl-env --source` y llamar a `hl_env_detect`. Usa `--lang en` (o `HL_LANG=en`) para el inglés.
