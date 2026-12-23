# Aparelhos

Estado de cada aparelho com que o Headless Lab foi usado ou portado. **Validado** = testado no
aparelho de verdade; **catálogo** = classificação feita a partir da lista de pacotes, ainda sem
teste no aparelho.

| Aparelho | Android / ROM | Estado |
|---|---|---|
| Galaxy A03 Core (SM-A032M) | Android 13 Go (firmware oficial Samsung), One UI Core, Magisk, Termux | **Validado** (todas as ferramentas) |
| **Redmi Note 12 4G (23021RAAEG)** | **Android 13, MIUI 14** (oficial), **KernelSU**, Termux | **Validado** (suíte de testes 140/140 e ferramentas no aparelho); hook de boot do `createswap` confirmado |
| **Galaxy J7 Prime (SM-G610M)** | Android 8.1, Havoc OS (AOSP/Lineage), ARMv8l, Magisk 30.6 | **Validado** (suíte 140/140 e testes práticos no aparelho); sem ZRAM no kernel |

## Redmi Note 12 4G (MIUI 14, Android 13, KernelSU)

Confirmado num Redmi Note 12 4G (`23021RAAEG`, Snapdragon 685, ≈5,5 GB de RAM, kernel 5.15) com MIUI 14 e Android 13 oficiais e root por **KernelSU**.

**O que foi verificado no aparelho**

- a suíte de testes (`bash tests/run.sh`, 140 verificações) passou inteira;
- `battery`, `screen-state`, `user-list` e `touch-ctl status` funcionaram (o touchscreen foi achado sozinho, sem `--name`);
- o `createswap` mostrou o painel, criou e ativou um swapfile de 4 GB (prioridade 10) e instalou o hook de boot.

**KernelSU na prática**

- as ferramentas só precisam de `su`; o `hl-env` reconhece o KernelSU e as mensagens apontam o app certo;
- libere o Termux em **KernelSU Manager → Superusuário** e teste com `su -c id`;
- o hook de boot fica em `/data/adb/service.d/`, a mesma pasta de scripts do Magisk, que o KernelSU também executa no boot.

**Ressalvas**

- **Hook de boot confirmado.** Num reinício real, o hook esperou o primeiro desbloqueio e reaplicou ZRAM, swapfile e swappiness. Para conferir: `createswap --status` ou `su -c 'tail -20 /data/local/tmp/createswap-boot.log'`.
- **Catálogo do `appctl`.** Só conhece apps do Google e da Samsung; os da MIUI (`com.miui.*`, `com.xiaomi.*`) ainda não estão catalogados. Rode o [`hl-diag`](ferramentas/hl-diag.md) e abra um [relato de aparelho](https://github.com/C4-Labs/headless-lab/issues/new/choose) para ajudar a classificar.
- **ZRAM da MIUI.** A MIUI já vem com um ZRAM próprio, de prioridade -2. Com ele, o swapfile (prioridade 10) seria usado antes do ZRAM, e o `createswap` avisa disso no painel; rode `createswap --setup-zram` para recriar o ZRAM com prioridade 100.

## Galaxy J7 Prime (Havoc OS, Android 8.1)

Testado em 23/12/2026: suíte 140/140, `appctl --list`, `battery -j` (temperatura por `dumpsys`), `screen-toggle` ida e volta, `touch-ctl status`, `user-list` e `hl-env`. O kernel não tem ZRAM (usa `vnswap`), então o `createswap` só oferece swapfile (conferido com `--dry-run`).

A ROM é AOSP puro: não há One UI nem Google. Por isso:

- o launcher é o **Pixel Launcher** (`com.google.android.apps.nexuslauncher`) e o teclado é o AOSP
  (`com.android.inputmethod.latin`); ambos são "perigo";
- os perfis `servidor-seguro` e `minimo` quase não encontram nada (eles miram Facebook, Google e
  Samsung); use o **`extras-seguros`**, que cobre AOSP, Lineage, Omni e Havoc;
- o `pm list packages -U` pode não existir no Android 8: o `appctl` cai para `pm list packages`;
- a temperatura da bateria vem de várias fontes (dumpsys, sysfs, Termux:API); veja
  [`battery`](ferramentas/battery.md).

Para ajudar a validar o seu modelo, rode o [`hl-diag`](ferramentas/hl-diag.md) e abra um
[relato de aparelho](https://github.com/C4-Labs/headless-lab/issues/new/choose).
