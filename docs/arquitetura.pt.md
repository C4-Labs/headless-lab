# Arquitetura

Como as 7 ferramentas se encaixam na stack Android, do shell do Termux até os
subsystems do kernel. Útil para entender onde cada comando atua e por que
precisa de root para certas coisas.

## Visão geral

```mermaid
flowchart TB
    subgraph Termux[Termux — UID u0_a87]
        Shell[Bash shell]
        Python[Python 3 + rich]
        Cron[cron / tmux]
    end

    subgraph Tools[Ferramentas Headless Lab]
        appctl
        createswap
        battery
        touchctl[touch-ctl]
        screenstate[screen-state<br/>screen-toggle]
        userlist[user-list]
    end

    subgraph Elevacao[Elevação de root]
        su[su -c — Magisk]
        sudo
    end

    subgraph Android[Android subsystems]
        PM[PackageManager<br/>pm disable / enable]
        PowerManager[PowerManager<br/>dumpsys power<br/>input keyevent]
        BatteryManager[BatteryManager<br/>dumpsys battery]
        Input[InputReader<br/>/dev/input/eventN]
        Sysfs[sysfs<br/>/sys/class/input<br/>/sys/block/zram0]
        Swap[Kernel swap<br/>swapon / swapoff<br/>/proc/swaps]
        MagiskHooks[Magisk hooks<br/>post-fs-data.d<br/>service.d]
    end

    Shell --> Tools
    Python --> Tools
    Cron --> Tools
    Tools --> Elevacao
    Elevacao --> Android

    appctl --> PM
    appctl --> PowerManager
    createswap --> Swap
    createswap --> Sysfs
    createswap --> MagiskHooks
    battery --> BatteryManager
    touchctl --> Input
    touchctl --> Sysfs
    screenstate --> PowerManager
    userlist --> PM
    userlist --> PowerManager
```

## Camada por camada

### 1. Termux (shell + Python)

Os scripts vivem em `~/headless-lab/bin/` (clonado do git). O `install.sh` cria
symlinks em `$PREFIX/bin/` (geralmente
`/data/data/com.termux/files/usr/bin/`), que está no `PATH` do Termux. O Termux
roda como UID `u0_aNN` (app sandbox do Android), sem privilégios.

O Python 3 + [`rich`](https://github.com/Textualize/rich) cuida das TUIs
(`appctl`, `createswap`, `battery`, `user-list`). Scripts Bash puro
(`touch-ctl`, `screen-state`, `screen-toggle`) evitam dependências para reduzir
superfície em ARM 32 bits.

### 2. Elevação de root

Cada ferramenta tenta, nesta ordem:

1. `id -u == 0` → já é root, roda direto;
2. `su -c CMD` → Magisk (caso padrário);
3. `sudo CMD` → fallback (raro no Android).

O Magisk intercepta `su -c` e concede ou nega com base na lista de apps
autorizados em **Magisk → Superuser**. Cada ferramenta aparece lá como
"Termux" (não como `appctl`, `battery`, etc.) porque é o Termux que pede root.

A elevação é transparente para quem usa — você nunca digita `sudo`. Se falhar,
a mensagem diz exatamente o porquê:

```text
su: negado
sudo: não encontrado
```

### 3. Android subsystems

Cada ferramenta mapeia para subsystems específicos:

| Subsystem | Ferramentas que usam | Caminho de acesso |
|---|---|---|
| **PackageManager** | `appctl`, `user-list` | `pm list packages`, `pm disable-user`, `pm enable` |
| **PowerManager** | `screen-state`, `screen-toggle`, `battery`, `appctl` (reparo) | `dumpsys power`, `input keyevent`, `am force-stop` |
| **BatteryManager** | `battery` | `dumpsys battery`, `/sys/class/power_supply/battery/` |
| **InputReader** | `touch-ctl` | `/dev/input/eventN`, `/sys/class/input/event*/device/name` |
| **Memory management** | `createswap` | `/proc/swaps`, `/proc/meminfo`, `/sys/block/zram0/`, `swapon`, `swapoff`, `mkswap` |
| **Magisk hooks** | `createswap` (`--install-boot`) | `/data/adb/post-fs-data.d/`, `/data/adb/service.d/` |

### 4. Magisk hooks (apenas `createswap --install-boot`)

O `--install-boot` cria `/data/adb/post-fs-data.d/createswap.sh`. O Magisk roda
tudo em `post-fs-data.d/` logo após montar `/data` no boot. O hook:

1. espera `sys.boot_completed=1` (`while ! getprop ...`);
2. lê config salva em `/data/local/tmp/createswap.cfg`;
3. reconfigura ZRAM (`echo lz4 > /sys/block/zram0/comp_algorithm`, `echo 1G > disksize`, etc.);
4. `mkswap` + `swapon` no swapfile em `/data/swapfile`;
5. registra erros em `/data/local/tmp/createswap-boot.log`;
6. **`exit 0` sempre** — não derruba o boot.

A flag `/data/local/tmp/createswap.disable` faz o hook virar no-op (útil para
diagnóstico sem desinstalar).

## Fluxo de uma operação: `createswap --setup-zram 1G`

```mermaid
sequenceDiagram
    participant U as Usuário
    participant C as createswap
    participant S as su -c (Magisk)
    participant K as Kernel/Android

    U->>C: createswap --setup-zram 1G
    C->>C: lê /proc/swaps, /sys/block/zram0
    C->>C: planeja: comp_algorithm=lz4, disksize=1G, prio=100
    C->>U: mostra plano, pede confirmação
    U->>C: sim
    C->>S: echo lz4 > /sys/block/zram0/comp_algorithm
    S->>K: escreve no sysfs
    C->>S: echo 1G > /sys/block/zram0/disksize
    S->>K: configura tamanho
    C->>S: mkswap /dev/block/zram0
    C->>S: swapon -p 100 /dev/block/zram0
    S->>K: ativa swap com prioridade 100
    C->>U: painel "depois"
    Note over C: se qualquer passo falhar,<br/>desfaz os anteriores (rollback)
```

## Fluxo: `touch-ctl off`

```mermaid
sequenceDiagram
    participant U as Usuário
    participant T as touch-ctl
    participant S as su -c (Magisk)
    participant K as Kernel/Android

    U->>T: touch-ctl off
    T->>T: elevate() — vira root via su -c
    T->>S: ls /sys/class/input/event*/device/name
    S->>K: lê sysfs
    K-->>T: acha event3 (touchpanel)
    T->>S: cat /sys/class/input/event3/dev
    K-->>T: DEVNUM=maj:min
    T->>S: mknod teste em arquivo temporário
    K-->>T: OK (pré-teste passou)
    T->>S: stat /dev/input/event3 (guarda perms)
    T->>T: grava /data/local/tmp/touch-ctl.state
    T->>S: rm /dev/input/event3
    K-->>K: Android InputReader detecta nó removido via inotify
    K-->>K: para de ler eventos de touch
    T->>U: "Touch desativado"
    Note over T: trap EXIT: se rm falhou depois de remover,<br/>recria o nó automaticamente
```

## Fluxo: `appctl --profile servidor-seguro`

```mermaid
sequenceDiagram
    participant U as Usuário
    participant A as appctl
    participant S as su -c
    participant PM as PackageManager

    U->>A: --profile servidor-seguro
    A->>A: carrega perfil (pacotes para desativar)
    A->>A: checa pacotes bloqueados (settings, magisk, termux, teclado)
    A->>A: checa que o plano não deixa aparelho sem teclado
    A->>U: mostra tabela, pede confirmação
    U->>A: sim
    A->>A: grava snapshot JSON em ~/.appctl/snapshots
    loop para cada pacote do plano
        A->>S: pm disable-user --user 0 <pacote>
        S->>PM: disable
        PM-->>A: ok
    end
    A->>U: resumo
```

## Decisões de design

### Por que Python + Bash, não só Python?

- **Bash** para os scripts que só chamam comandos Android (`pm`, `dumpsys`,
  `input`, `mknod`) — eles são curtos, e dependências Python em ARM 32 bits
  são lentas para iniciar;
- **Python + rich** para TUIs complexas (tabelas coloridas, navegação por
  teclas) — seria impossível em Bash puro sem `dialog`/`whiptail` (que o Termux
  não inclui por padrão).

### Por que `pm disable-user` em vez de `pm uninstall`?

`disable-user` esconde o app do usuário 0 (o principal) mas **mantém o APK
instalado**. Vantagens:

- reversível sem reinstalar (`pm enable`);
- não quebra atualizações OTA (que esperam certos pacotes presentes);
- não apaga dados do app (útil se você quiser reativar depois com tudo intacto).

### Por que `KEYCODE_WAKEUP`/`SLEEP` em vez do power?

`KEYCODE_POWER` (26) **só alterna** — não dá para garantir "liga" ou "desliga"
sem race condition. `KEYCODE_WAKEUP` (224) e `KEYCODE_SLEEP` (223) são
idempotentes — feitos exatamente para automação.

### Por que `/dev/input` em vez de desabilitar o driver?

Desabilitar o driver do touch exigiria `rmmod` ou recompilar kernel — pesado,
irreversível e dependente do driver. Remover o nó `/dev/input/eventN` faz o
Android parar de ler eventos daquele dispositivo (InputReader faz polling por
nó, não por driver), com mesma utilidade prática e reversibilidade total.

### Por que o hook de boot faz `exit 0` sempre?

Se um hook de `post-fs-data.d` sair com erro, o Magisk pode abortar o boot em
algumas configurações. `exit 0` garante que o boot continua mesmo se o swap
falhou — você conserta depois por SSH.

## Veja também

- [Segurança](seguranca.md) — racional das decisões de segurança.
- [Glossário](glossario.md) — termos técnicos usados aqui (sysfs, mknod, AID, etc.).
- [Ferramentas](ferramentas/index.md) — referência de cada comando.
