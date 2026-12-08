# hl-env

Detects the environment and tells you what to do: Android (version, SDK, ROM), device, architecture and userland (32/64-bit), RAM, Termux, **root** (Magisk, KernelSU, APatch or none), `termux-exec`, `/usr/bin/env`, Python, `rich` and a compiler.

It needs no root, writes nothing and is fast. It is the base of `install.sh` and of the root hints in the other tools.

```bash
hl-env                  # readable summary
hl-env --json           # everything as JSON (for scripts)
eval "$(hl-env --sh)"   # HLE_* variables in your script
hl-env root-hint        # root hint matching what was detected
hl-env probe-root       # really runs `su -c id` (your root app may show a pop-up)
```

!!! info "Why it matters"
    Android has no `/usr/bin/env`; without `termux-exec` loaded, `#!/usr/bin/env python3` breaks (happens on Android 8.1). `install.sh` uses `hl-env` to create the commands calling the interpreter by absolute path.

Another script can load it: `. hl-env --source` and call `hl_env_detect`. Use `--lang en` (or `HL_LANG=en`) for English.
