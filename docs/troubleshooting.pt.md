# Troubleshooting

Diagnóstico por sintoma. Cada seção lista a causa mais provável, como confirmar
e como corrigir — com comandos para copiar e colar.

!!! danger "Se o aparelho está em bootloop"
    Pule direto para [Bootloop](#bootloop). Se você não tem acesso SSH/ADB,
    segure o power ~10 s para forçar reboot; entre em recovery (Volume Up +
    Power) e faça `adb sideload` de uma ROM/factory image se necessário.

## Índice de sintomas

- [Sem root](#sem-root)
- [Touch não responde depois do `touch-ctl off`](#touch-nao-responde)
- [Swap/ZRAM não ativa](#swapzram-nao-ativa)
- [Bootloop depois de `--install-boot`](#bootloop)
- [SystemUI sumiu (sem barra, sem notificações)](#systemui-sumiu)
- [Tela não muda de estado](#tela-nao-muda)
- [appctl não lista apps](#appctl-nao-lista)
- [`rich` não instala](#rich-nao-instala)
- [Comandos somem depois de reiniciar](#comandos-somem)

---

## Sem root

**Sintoma:** toda ferramenta diz "sem root" ou pede para abrir o app de root (Magisk, KernelSU...).

**Confirmar:**

```bash
su -c id
# se pedir permissão na tela e você recusar, vai falhar
```

**Causa mais provável:** o app de root (Magisk ou KernelSU) não concedeu acesso ao Termux.

**Corrigir no Magisk:**

1. Abra o app Magisk → aba **Superuser**.
2. Encontre **Termux** na lista.
3. Toque no ícone de chave e marque **Allow**.
4. (opcional) Toque em configurações ao lado do Termux e defina **request timeout: 10 minutes** ou **forever** — para `cron` não pendurar.
5. Teste de novo: `su -c id` deve imprimir `uid=0(root)`.

**Corrigir no KernelSU:**

1. Abra o **KernelSU Manager** → aba **Superusuário**.
2. Ative o **Termux** na lista.
3. Teste de novo: `su -c id` deve imprimir `uid=0(root)`.

**Se o Magisk não aparece no app:**

- O Magisk pode estar oculto (renomeado para algo como "com.apple.magisk" ou
  similar). Abra pelo ícone disfarçado.
- Ou o root foi removido por uma atualização OTA. Reinstale o Magisk via recovery.

---

## Touch não responde

**Sintoma:** depois de `touch-ctl off`, a tela não reage a toques.

**Isso é o comportamento esperado.** O `off` deixa um daemon root "pegando" o
touchscreen (`EVIOCGRAB`), e o Android para de receber os toques. **A tela
continua mostrando imagem**, só o toque é desligado. Se o daemon cair, o touch
**volta sozinho**. Para testar sem risco, use `touch-ctl test 15`.

**Saída de emergência:** segure **Vol+ e Vol-** por 3 s (ou crie
`/data/local/tmp/touch-ctl.disable`) e o touch é solto.

**Recuperar (em ordem de preferência):**

```bash
# 1. por SSH (já conectado)
ssh user@ip 'touch-ctl on'

# 2. por ADB
adb shell touch-ctl on

# 3. por teclado físico (OTG ou Bluetooth) — abra Termux e digite
touch-ctl on

# 4. último recurso: reiniciar
# segure power ~10 s; o daemon some no reboot e o touch volta
```

**Se o Android não lê mais o touch (nó perdido):**

```bash
touch-ctl repair      # recria o nó /dev/input/eventN e confirma que o Android o abriu
touch-ctl -v          # mostra quem abre o nó, driver, IRQ e estado da tela
```

**Erros comuns do painel e do `-v`:**

| Mensagem | Solução |
|---|---|
| `PermissionError` ao salvar a área | atualize (`git pull && ./install.sh`): a versão atual salva via `su` |
| `touch-ctl -v --json > arq` gera 0 bytes | corrigido na versão atual (a saída passa pelo seu shell) |
| `su -c "touch-ctl ..."` não acha o comando | use o caminho completo (`su -c "$(command -v touch-ctl) ..."`) ou só rode `touch-ctl`, que pede o root sozinho |

**Se você não lembra o nome do device:**

```bash
su -c 'for d in /sys/class/input/event*/; do echo "$(basename $d): $(cat $d/device/name 2>/dev/null)"; done'
```

Procure por algo como `touchpanel`, `fts_ts`, `goodix_ts`, `sec_ts` — o nome do
seu touchscreen.

---

## Swap/ZRAM não ativa

**Sintoma:** `createswap --setup-zram 1G` falha, ou `createswap --status` mostra
"Estado: ❌ Não ativo".

**Confirmar:**

```bash
cat /proc/swaps          # deveria listar /dev/block/zram0
ls -l /dev/block/zram0   # existe?
cat /sys/block/zram0/disksize   # 0 = não configurado
```

**Causas e correções:**

| Causa | Sintoma | Correção |
|---|---|---|
| ZRAM não suportado pelo kernel | `cat /proc/crypto` não lista lz4 | Veja algoritmos suportados: `cat /sys/block/zram0/comp_algorithm` |
| `mkswap` falhou | log do `createswap` | Rode com `--verbose` se disponível, ou troque o algoritmo (`--zram-algo lzo`) |
| `swapon` negado (root) | "Operation not permitted" | Confira que você é root: `id -u` deve ser 0 |
| Já existe swap ativo em outro dispositivo | `/proc/swaps` mostra outra entrada | `createswap --clear all` primeiro |
| Memória livre insuficiente para `swapoff` | `createswap --clear` aborta | Libere RAM (feche apps), tente de novo |

**ZRAM some depois do boot:**

- Você não rodou `--install-boot`. Faça:
  ```bash
  createswap --setup-zram 1G --install-boot
  ```

**Boot hook rodou mas ZRAM não subiu:**

```bash
# veja o log
cat /data/local/tmp/createswap-boot.log

# force uma reexecução manual do hook
su -c 'sh /data/adb/service.d/99-createswap.sh'
```

Se o log mostrar "sistema não pronto ou arquivos ausentes", o Termux ainda estava bloqueado quando o hook rodou: com a criptografia do Android, os dados do Termux só abrem depois do primeiro desbloqueio. O hook atual espera até 10 minutos por isso; desbloqueie o aparelho e confira `cat /proc/swaps` de novo em alguns minutos. Se o seu hook for de uma versão antiga, atualize o repositório e rode `createswap --install-boot` outra vez.

---

## Bootloop

**Sintoma:** aparelho reinicia em loop, não chega ao launcher.

**Se você tem ADB:**

```bash
# entre em recovery (Volume Up + Power)
# depois, no recovery, habilite ADB sideload ou shell
adb shell

# desative o hook do createswap
touch /data/local/tmp/createswap.disable
# OU remova o arquivo do hook
rm /data/adb/service.d/99-createswap.sh
```

Reinicie. Se o bootloop era do hook, deve subir normalmente.

**Se você não tem ADB ( Magisk vai oculto e recovery é stock ):**

1. Entre em recovery (Volume Up + Power).
2. Faça "Wipe cache partition" (NÃO wipe data).
3. Tente reboot. Se continuar:
4. "Reboot to bootloader" → fastboot → reflash `boot.img` stock (sem Magisk).
5. Reinstale Magisk via patch da boot.img.

No **KernelSU** o caminho é o mesmo: regrave o `boot.img` (ou o kernel) original, sem KernelSU, e instale de novo depois.

**Se o bootloop começou depois de `appctl --profile minimo`:**

O `minimo` desliga SystemUI. O aparelho provavelmente **não está em bootloop** —
está esperando SSH porque não tem mais interface. Conecte por SSH/ADB e rode:

```bash
appctl --profile ui    # reativa SystemUI, launcher, teclado
# ou
appctl --repair --all
```

---

## SystemUI sumiu

**Sintoma:** sem barra de status, sem botões de navegação, sem notificações. A
tela mostra só o wallpaper.

**Causa:** você (ou um perfil) desativou SystemUI ou um componente dela.

**Confirmar:**

```bash
appctl --repair
# vai mostrar SystemUI como "⚠ corrigível"
```

**Corrigir:**

```bash
appctl --repair --all
# ou, se só SystemUI:
pm enable com.android.systemui
am force-stop com.android.systemui
# SystemUI reinicia sozinha
```

Se o launcher também sumiu:

```bash
pm enable com.android.launcher3  # ou o pacote do seu launcher
```

---

## Tela não muda

**Sintoma:** `screen-toggle --off` diz "a tela não mudou mesmo após o botão power".

**Causas:**

1. **App em foreground bloqueia sleep** (vídeo, navegação, chamada).
2. **`Stay awake` ativo** em Opções de desenvolvedor → tela fica acesa quando carrega.
3. **Acessibilidade / kiosk mode** impedindo `KEYCODE_SLEEP`.

**Confirmar (2):**

```bash
settings get global stay_on_while_plugged_in
# 1 = fica aceso quando carrega; 7 = sempre
```

**Corrigir:**

```bash
# desliga "stay awake"
settings put global stay_on_while_plugged_in 0

# força sleep
input keyevent KEYCODE_SLEEP   # 223
# ou power button
input keyevent KEYCODE_POWER   # 26 (não recomendado, alterna)
```

Se um app está bloqueando, force-stop:

```bash
# veja quem está em foreground
dumpsys activity activities | grep mResumedActivity
# force-stop o app
am force-stop <pacote>
```

---

## appctl não lista

**Sintoma:** `appctl --list` mostra lista vazia.

**Confirmar:**

```bash
su -c 'pm list packages -U' | head
# se vier vazio, o pm está quebrado
```

**Causas:**

- **Sem root e o Termux não consegue ver pacotes:** raro, mas em Android 13+ Go
  o `pm` sem root às vezes só lista apps do próprio Termux.
- **`pm` binary corrompido:** raro.

**Corrigir:**

```bash
su -c 'pm list packages'   # confirme que pm funciona com root
# se vier vazio mesmo com root, tente:
su -c 'cmd package list packages'
```

Se persistir, o `appctl` provavelmente precisa ser re-rodado com root explícito
via `su -c 'appctl --list'`.

---

## rich não instala

**Sintoma:** `pip install rich` falha com `error: externally-managed-environment`.

**Causa:** PEP 668 — pip recusa instalar em ambiente gerenciado pelo sistema.

**Corrigir:**

```bash
pip install --break-system-packages rich
# ou, se você usa virtualenv:
python -m venv ~/venv
source ~/venv/bin/activate
pip install rich
# mas aí você precisa ativar o venv antes de cada uso
```

---

## Comandos somem

**Sintoma:** depois de reiniciar, `appctl` etc. dizem "command not found".

**Confirmar:**

```bash
ls -l $PREFIX/bin/appctl
# se o symlink aponta para um caminho que não existe, está quebrado
```

**Causas:**

1. **Clone movido:** você moveu `~/headless-lab` para outra pasta; os symlinks
   quebraram.
2. **Clone em `~/storage`:** o armazenamento compartilhado (FUSE) não permite
   executar scripts — o `install.sh` alerta sobre isso.

**Corrigir:**

```bash
# mova o clone para dentro do ~
mv ~/storage/headless-lab ~/headless-lab

# reinstale
cd ~/headless-lab && ./install.sh
```

Se você não consegue mover (permissões), reclone:

```bash
rm -rf ~/storage/headless-lab
git clone https://github.com/C4-Labs/headless-lab.git ~/headless-lab
cd ~/headless-lab && ./install.sh
```
