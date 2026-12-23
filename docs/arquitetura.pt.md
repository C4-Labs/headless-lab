# Arquitetura

Como as 9 ferramentas se encaixam na stack Android, do shell do Termux até os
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
        su[su -c — Magisk / KernelSU]
        sudo
    end

    subgraph Android[Android subsystems]
        PM[PackageManager<br/>pm disable / enable]
        PowerManager[PowerManager<br/>dumpsys power<br/>input keyevent]
        BatteryManager[BatteryManager<br/>dumpsys battery]
        Input[InputReader<br/>/dev/input/eventN]
        Sysfs[sysfs<br/>/sys/class/input<br/>/sys/block/zram0]
        Swap[Kernel swap<br/>swapon / swapoff<br/>/proc/swaps]
        BootHooks[Hooks de boot<br/>service.d<br/>Magisk / KernelSU]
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
    createswap --> BootHooks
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
2. `su -c CMD` → Magisk ou KernelSU (caso padrão);
3. `sudo CMD` → fallback (raro no Android).

O app de root (Magisk ou KernelSU) intercepta `su -c` e concede ou nega com base na
lista de apps autorizados em **Magisk → Superuser** (ou **KernelSU Manager → Superusuário**).
Cada ferramenta aparece lá como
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
| **Hooks de boot** | `createswap` (`--install-boot`) | `/data/adb/service.d/` (pasta de scripts do Magisk e do KernelSU) |

### 4. Hook de boot (apenas `createswap --install-boot`)

O `--install-boot` cria `/data/adb/service.d/99-createswap.sh`, a pasta de scripts de boot
comum ao Magisk e ao KernelSU (ambos rodam o que está em `service.d/` na fase *late_start*,
com o `/data` já montado). O hook roda em segundo plano e devolve o boot na hora. Ele:

1. espera 20 s e sai sem fazer nada se existir `/data/local/tmp/createswap.disable`;
2. espera `sys.boot_completed=1` (até 2 min);
3. espera o Python e o script do Termux ficarem acessíveis (até 10 min): em aparelhos com
   criptografia por arquivo, os dados do Termux só abrem depois do primeiro desbloqueio,
   enquanto o `/data/adb` já está disponível antes disso;
4. roda `createswap --boot --yes` com as mesmas flags que você passou junto do
   `--install-boot` (ZRAM, swapfile, swappiness);
5. registra tudo em `/data/local/tmp/createswap-boot.log` (zerado quando passa de 100 KB);
6. **`exit 0` sempre** — não derruba o boot.

A flag `/data/local/tmp/createswap.disable` faz o hook virar no-op (útil para
diagnóstico sem desinstalar).

## Fluxo de uma operação: `createswap --setup-zram 1G`

```mermaid
sequenceDiagram
    participant U as Usuário
    participant C as createswap
    participant S as su -c (Magisk / KernelSU)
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
    participant D as Daemon (root)
    participant K as Kernel/Android

    U->>T: touch-ctl off
    T->>T: elevate() — vira root (direto, su, sudo)
    T->>K: acha o touchscreen em /sys/class/input
    T->>D: inicia o daemon
    D->>K: abre /dev/input/eventN e faz EVIOCGRAB
    K-->>K: o Android deixa de receber os toques
    T->>U: "Touch desativado"
    U->>T: touch-ctl on
    T->>D: encerra o daemon
    K-->>K: o kernel solta o touch na hora
    Note over D,K: se o daemon morrer, o grab some<br/>e o touch volta sozinho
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

Um hook de boot que falha pode atrapalhar a inicialização em algumas configurações
de root, e o swap não vale um bootloop. `exit 0` garante que o boot continua mesmo
se o swap falhou — você conserta depois por SSH, lendo `/data/local/tmp/createswap-boot.log`.

## Veja também

- [Segurança](seguranca.md) — racional das decisões de segurança.
- [Glossário](glossario.md) — termos técnicos usados aqui (sysfs, mknod, AID, etc.).
- [Ferramentas](ferramentas/index.md) — referência de cada comando.
