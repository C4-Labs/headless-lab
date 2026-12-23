# Arquitectura

Cómo encajan las 9 herramientas en la pila de Android, desde la shell de Termux hasta los
subsistemas del kernel. Útil para entender en qué parte actúa cada comando y por qué necesita
root para ciertas cosas.

## Visión general

```mermaid
flowchart TB
    subgraph Termux[Termux — UID u0_a87]
        Shell[Shell Bash]
        Python[Python 3 + rich]
        Cron[cron / tmux]
    end

    subgraph Tools[Herramientas de Headless Lab]
        appctl
        createswap
        battery
        touchctl[touch-ctl]
        screenstate[screen-state<br/>screen-toggle]
        userlist[user-list]
    end

    subgraph Elevacao[Elevación de root]
        su[su -c — Magisk / KernelSU]
        sudo
    end

    subgraph Android[Subsistemas de Android]
        PM[PackageManager<br/>pm disable / enable]
        PowerManager[PowerManager<br/>dumpsys power<br/>input keyevent]
        BatteryManager[BatteryManager<br/>dumpsys battery]
        Input[InputReader<br/>/dev/input/eventN]
        Sysfs[sysfs<br/>/sys/class/input<br/>/sys/block/zram0]
        Swap[Swap del kernel<br/>swapon / swapoff<br/>/proc/swaps]
        BootHooks[Hooks de arranque<br/>service.d<br/>Magisk / KernelSU]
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

## Capa por capa

### 1. Termux (shell + Python)

Los scripts viven en `~/headless-lab/bin/` (clonados desde git). `install.sh` crea enlaces
simbólicos en `$PREFIX/bin/` (normalmente `/data/data/com.termux/files/usr/bin/`), que está en el
`PATH` de Termux. Termux se ejecuta como UID `u0_aNN` (un sandbox de app de Android), sin
privilegios.

Python 3 + [`rich`](https://github.com/Textualize/rich) se encarga de las TUI (`appctl`,
`createswap`, `battery`, `user-list`). Los scripts de Bash puros (`touch-ctl`, `screen-state`,
`screen-toggle`) evitan dependencias para reducir la huella en ARM de 32 bits.

### 2. Elevación de root

Cada herramienta intenta, en este orden:

1. `id -u == 0` → ya es root, se ejecuta directamente;
2. `su -c CMD` → Magisk o KernelSU (el caso común);
3. `sudo CMD` → alternativa (rara en Android).

Tu app de root (Magisk o KernelSU) intercepta `su -c` y concede o deniega según la lista de apps
autorizadas en **Magisk → Superuser** (o **KernelSU Manager → Superuser**). Cada herramienta
aparece ahí como "Termux" (no como `appctl`, `battery`, etc.), porque es Termux quien pide root.

La elevación es transparente para el usuario: nunca escribes `sudo`. Si falla, el mensaje te
dice exactamente por qué:

```text
su: denied
sudo: not found
```

### 3. Subsistemas de Android

Cada herramienta se asocia con subsistemas específicos:

| Subsistema | Herramientas que lo usan | Ruta de acceso |
|---|---|---|
| **PackageManager** | `appctl`, `user-list` | `pm list packages`, `pm disable-user`, `pm enable` |
| **PowerManager** | `screen-state`, `screen-toggle`, `battery`, `appctl` (reparación) | `dumpsys power`, `input keyevent`, `am force-stop` |
| **BatteryManager** | `battery` | `dumpsys battery`, `/sys/class/power_supply/battery/` |
| **InputReader** | `touch-ctl` | `/dev/input/eventN`, `/sys/class/input/event*/device/name` |
| **Gestión de memoria** | `createswap` | `/proc/swaps`, `/proc/meminfo`, `/sys/block/zram0/`, `swapon`, `swapoff`, `mkswap` |
| **Hooks de arranque** | `createswap` (`--install-boot`) | `/data/adb/service.d/` (carpeta de scripts de Magisk y KernelSU) |

### 4. Hook de arranque (solo `createswap --install-boot`)

`--install-boot` crea `/data/adb/service.d/99-createswap.sh`, la carpeta de scripts de arranque
compartida por Magisk y KernelSU (ambos ejecutan lo que hay en `service.d/` en la fase
*late_start*, con `/data` ya montado). El hook se ejecuta en segundo plano y devuelve el control
del arranque de inmediato. Hace lo siguiente:

1. espera 20 s y no hace nada si existe `/data/local/tmp/createswap.disable`;
2. espera a que `sys.boot_completed=1` (hasta 2 min);
3. espera a que el Python de Termux y el script sean accesibles (hasta 10 min): en dispositivos
   con cifrado basado en archivos, los datos de Termux solo se abren tras el primer desbloqueo,
   mientras que `/data/adb` ya está disponible antes de eso;
4. ejecuta `createswap --boot --yes` con las mismas opciones que pasaste junto a
   `--install-boot` (ZRAM, swapfile, swappiness);
5. registra todo en `/data/local/tmp/createswap-boot.log` (se trunca al superar 100 KB);
6. **siempre `exit 0`**: no rompe el arranque.

El indicador `/data/local/tmp/createswap.disable` convierte el hook en una operación vacía
(útil para diagnósticos sin desinstalarlo).

## Flujo de una operación: `createswap --setup-zram 1G`

```mermaid
sequenceDiagram
    participant U as Usuario
    participant C as createswap
    participant S as su -c (Magisk / KernelSU)
    participant K as Kernel/Android

    U->>C: createswap --setup-zram 1G
    C->>C: leer /proc/swaps, /sys/block/zram0
    C->>C: plan: comp_algorithm=lz4, disksize=1G, prio=100
    C->>U: mostrar plan, pedir confirmación
    U->>C: sí
    C->>S: echo lz4 > /sys/block/zram0/comp_algorithm
    S->>K: escribir en sysfs
    C->>S: echo 1G > /sys/block/zram0/disksize
    S->>K: configurar el tamaño
    C->>S: mkswap /dev/block/zram0
    C->>S: swapon -p 100 /dev/block/zram0
    S->>K: activar swap con prioridad 100
    C->>U: panel de "después"
    Note over C: si un paso falla,<br/>deshace los anteriores (rollback)
```

## Flujo: `touch-ctl off`

```mermaid
sequenceDiagram
    participant U as Usuario
    participant T as touch-ctl
    participant D as Daemon (root)
    participant K as Kernel/Android

    U->>T: touch-ctl off
    T->>T: elevate() — obtener root (directo, su, sudo)
    T->>K: buscar la pantalla táctil en /sys/class/input
    T->>D: iniciar el daemon
    D->>K: abrir /dev/input/eventN y EVIOCGRAB
    K-->>K: Android deja de recibir toques
    T->>U: "Táctil desactivado"
    U->>T: touch-ctl on
    T->>D: detener el daemon
    K-->>K: el kernel libera el táctil de inmediato
    Note over D,K: si el daemon muere, la captura desaparece<br/>y el táctil vuelve solo
```

## Flujo: `appctl --profile servidor-seguro`

```mermaid
sequenceDiagram
    participant U as Usuario
    participant A as appctl
    participant S as su -c
    participant PM as PackageManager

    U->>A: --profile servidor-seguro
    A->>A: cargar perfil (paquetes a desactivar)
    A->>A: verificar paquetes bloqueados (settings, magisk, termux, teclado)
    A->>A: verificar que el plan no deje el equipo sin teclado
    A->>U: mostrar tabla, pedir confirmación
    U->>A: sí
    A->>A: guardar snapshot JSON en ~/.appctl/snapshots
    loop por cada paquete del plan
        A->>S: pm disable-user --user 0 <package>
        S->>PM: desactivar
        PM-->>A: ok
    end
    A->>U: resumen
```

## Decisiones de diseño

### ¿Por qué Python + Bash y no solo Python?

- **Bash** para los scripts que solo llaman a comandos de Android (`pm`, `dumpsys`, `input`,
  `mknod`): son cortos, y las dependencias de Python en ARM de 32 bits tardan en arrancar;
- **Python + rich** para TUI complejas (tablas de colores, navegación con teclado): sería
  imposible en Bash puro sin `dialog`/`whiptcl` (que Termux no incluye por defecto).

### ¿Por qué `pm disable-user` en lugar de `pm uninstall`?

`disable-user` oculta la app para el usuario 0 (el principal) pero **mantiene el APK
instalado**. Ventajas:

- reversible sin reinstalar (`pm enable`);
- no rompe las actualizaciones OTA (que esperan que ciertos paquetes estén presentes);
- no borra los datos de la app (útil si quieres reactivarla más tarde con todo intacto).

### ¿Por qué `KEYCODE_WAKEUP`/`SLEEP` en lugar de power?

`KEYCODE_POWER` (26) **solo alterna**: no puedes garantizar "encendido" o "apagado" sin una
condición de carrera. `KEYCODE_WAKEUP` (224) y `KEYCODE_SLEEP` (223) son idempotentes, pensados
justamente para automatización.

### ¿Por qué `/dev/input` en lugar de desactivar el driver?

Desactivar el driver táctil requeriría `rmmod` o recompilar el kernel: algo pesado, irreversible
y dependiente del driver. Eliminar el nodo `/dev/input/eventN` hace que Android deje de leer
eventos de ese dispositivo (InputReader consulta por nodo, no por driver), con el mismo efecto
práctico y total reversibilidad.

### ¿Por qué el hook de arranque siempre hace `exit 0`?

Un hook de arranque que falla puede alterar el inicio en algunas configuraciones de root, y el
swap no vale un bootloop. `exit 0` asegura que el arranque continúe aunque el swap haya fallado;
lo arreglas después por SSH, leyendo `/data/local/tmp/createswap-boot.log`.

## Ver también

- [Seguridad](seguranca.md): justificación de las decisiones de seguridad.
- [Glosario](glossario.md): términos técnicos usados aquí (sysfs, mknod, AID, etc.).
- [Herramientas](ferramentas/index.md): referencia de cada comando.
