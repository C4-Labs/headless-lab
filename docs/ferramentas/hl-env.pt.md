# hl-env

Detecta o ambiente e diz o que fazer: Android (versão, SDK, ROM), aparelho, arquitetura e userland (32/64 bits), RAM, Termux, **root** (Magisk, KernelSU, APatch ou nenhum), `termux-exec`, `/usr/bin/env`, Python, `rich` e compilador.

Não usa root, não grava nada e não demora. É a base do `install.sh` e das dicas de root das outras ferramentas.

```bash
hl-env                  # resumo legível
hl-env --json           # tudo em JSON (para scripts)
eval "$(hl-env --sh)"   # variáveis HLE_* no seu script
hl-env root-hint        # dica de root adequada ao que foi detectado
hl-env probe-root       # testa `su -c id` de verdade (o app de root pode mostrar um pop-up)
```

!!! info "Por que isso importa"
    Android não tem `/usr/bin/env`; sem o `termux-exec` carregado, `#!/usr/bin/env python3` quebra (acontece no Android 8.1). O `install.sh` usa `hl-env` para criar os comandos chamando o interpretador pelo caminho absoluto.

Outro script pode carregá-lo: `. hl-env --source` e chamar `hl_env_detect`. Use `--lang en` (ou `HL_LANG=en`) para inglês.
