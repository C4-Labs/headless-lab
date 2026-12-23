# Glossário

Termos técnicos usados nesta documentação e no código. Em ordem alfabética.

## AID

**Android ID** — UID fixo reservado pelo AOSP para papéis específicos do sistema.
Exemplos: `0` = root, `1000` = system, `1001` = radio, `1010` = wifi, `2000` =
shell. Apps instalados por você começam em `10000` (`u0_a0`, `u0_a1`, ...). O
`user-list` conhece estes nomes via tabela `AID_NAMES`.

## AnyDesk

App de acesso remoto gráfico. Útil quando a tela do aparelho funciona mas você
não quer/consegue estar fisicamente presente. Exige que SystemUI e launcher
estejam ativos — se você desativou via `appctl --profile minimo`, o AnyDesk
para de funcionar. O `appctl --profile ui` reativa.

## AOD / Doze

**Always-On Display** / **Doze** — modos de economia de energia do Android onde
a tela mostra informações mínimas (hora, notificações) em intervalos. O
`screen-state` conta esses estados como "desligada" (não como "ligada").

## bootloop

Estado em que o aparelho reinicia continuamente sem chegar ao launcher. O
Headless Lab é projetado para **nunca** causar bootloop — nenhum hook de boot
sai com erro. Veja [Troubleshooting](troubleshooting.md#bootloop) para recuperação.

## `cmd` vs `pm`

`pm` é o frontend legado do PackageManager. `cmd package list` é o frontend
novo. Ambos funcionam; `pm` é mais universalmente disponível.

## dumpsys

Comando Android que imprime o estado de um serviço do sistema. Usado por
quase todas as ferramentas:

- `dumpsys power` → estado da tela (`mWakefulness`), stay-awake;
- `dumpsys battery` → nível, corrente, saúde;
- `dumpsys input` → dispositivos de input reconhecidos pelo Android;
- `dumpsys activity activities` → activity em foreground.

Exige root para a maioria das saídas úteis.

## Ghost touch

Toques fantasmas — a tela registra toques que ninguém fez, geralmente por causa
de trinca no vidro ou problema no controlador do touch. O `touch-ctl off`
resolve desligando o touchscreen quando você só usa o aparelho por SSH.

## input keyevent

Comando Android que envia um evento de tecla. Códigos úteis:

| Código | Nome | Efeito |
|---|---|---|
| `3` | `KEYCODE_HOME` | botão home |
| `4` | `KEYCODE_BACK` | botão voltar |
| `26` | `KEYCODE_POWER` | botão power (alterna) |
| `220` | `KEYCODE_BRIGHTNESS_DOWN` | abaixa brilho |
| `221` | `KEYCODE_BRIGHTNESS_UP` | aumenta brilho |
| `223` | `KEYCODE_SLEEP` | desliga a tela (idempotente) |
| `224` | `KEYCODE_WAKEUP` | liga a tela (idempotente) |

## KEYCODE_WAKEUP / KEYCODE_SLEEP

Pensados para automação. Diferente do `KEYCODE_POWER` (que alterna), estes são
**idempotentes**: `WAKEUP` sempre liga, `SLEEP` sempre desliga, não importa o
estado anterior. O `screen-toggle` os usa como primeira escolha.

## lz4 / zstd / lzo

Algoritmos de compressão suportados pelo ZRAM:

| Algoritmo | Razão típica | CPU | Recomendação |
|---|---|---|---|
| `lzo` | ~2.0x | baixíssima | legado, evite |
| `lzo-rle` | ~2.0x | baixíssima | legado |
| `lz4` | ~2.5x | baixa | **padrão recomendado** |
| `zstd` | ~3.0x–3.5x | média | se você tem CPU sobrando |

Em ARM 32 bits com 2 GB de RAM, `lz4` é o ponto doce — compressão razoável com
impacto mínimo no tempo de acesso ao swap.

## Magisk

Framework de root para Android. Mantém o sistema particionário intacto (não
modifica `/system` diretamente) e faz patches na `boot.img` para injetar seu
daemon. Características relevantes para o Headless Lab:

- concede/nega root por app (Superuser);
- roda scripts em `/data/adb/post-fs-data.d/` (logo após montar `/data`);
- roda scripts em `/data/adb/service.d/` (depois do boot completo);
- tem módulos para mods do sistema.

## KernelSU

Solução de root baseada no **kernel**: o código de root roda dentro do kernel (embutido em
um kernel customizado ou carregado como módulo), e o app **KernelSU Manager** concede root
app a app, na aba Superusuário. Para o Headless Lab é equivalente ao Magisk: as ferramentas
só precisam de `su`, e o `hl-env` reconhece o KernelSU. Os scripts de boot comuns ficam em
`/data/adb/service.d/`, a mesma pasta do Magisk. Confirmado num Redmi Note 12 com MIUI 14;
veja [Aparelhos](dispositivos.md).

## mknod

Comando Unix que cria um "nó de dispositivo" (device node) — um arquivo
especial em `/dev` que o kernel usa para se comunicar com hardware. Sintaxe:

```bash
mknod /dev/input/event3 c 13 66
# c = char device, 13 = major, 66 = minor
```

O `touch-ctl` recria o nó `/dev/input/eventN` via `mknod` com o `major:minor`
lido do sysfs, para restaurar o touch sem reiniciar.

## mWakefulness

Propriedade interna do PowerManager do Android. Valores:

- `Awake` — tela acesa e ativa;
- `Asleep` — tela apagada;
- `Dreaming` — protetor de tela ativo (daydream);
- `Dozing` — AOD ou Doze ativo.

O `screen-state` lê esta propriedade via `dumpsys power`.

## PEP 668

PEP do Python que impede `pip install` direto em ambientes gerenciados pelo
sistema (a partir do Python 3.11). No Termux, manifeste-se como
`error: externally-managed-environment`. Solução: `pip install --break-system-packages`.

## pm disable-user / pm enable

Comandos do PackageManager do Android. `disable-user --user 0 <pkg>` esconde o
app do usuário principal (UID 0) mas **mantém o APK instalado**. `enable`
reativa. Reversível — preferido sobre `uninstall` para debloat.

## RSS

**Resident Set Size** — quantidade de RAM física usada por um processo (não
compartilhada com swap). O `user-list` soma o RSS de todos os processos do UID
para mostrar "quanto da RAM este usuário está consumindo". Unidade: KB.

## su -c

Sintaxe de `su` (Magisk, KernelSU) para rodar um comando como root:

```bash
su -c 'id -u'   # imprime 0
su -c 'pm disable-user --user 0 com.android.chrome'
```

Diferente do `sudo CMD` (Linux desktop), o `su -c` aceita uma string shell
completa. As ferramentas do Headless Lab passam o comando em uma string só.

## swapfile

Arquivo em `/data/swapfile` usado como swap tradicional. Mais lento que ZRAM
(escrita em flash vs. RAM comprimida) mas:

- persiste no reboot (até ser re-ativado);
- pode ser grande (limitado a 40% do `/data` livre);
- não consome RAM para compressão.

O `createswap` usa prioridade 10 — só entra em ação quando o ZRAM enche.

## swappiness

Parâmetro do kernel Linux (0–100) que controla quão agressivamente o kernel
move páginas para o swap vs. descarta cache de arquivos.

- `0` — quase nunca swap (prefere descartar cache);
- `60` — padrão;
- `100` — sempre swap.

Para um servidor com pouco RAM e muito swap (ZRAM), valores 60–100 funcionam
bem. Para aparelhos com bastante RAM, 10–30 reduz swap desnecessário.

## sysfs

Sistema de arquivos virtual do kernel Linux montado em `/sys`. Expõe estado de
hardware e configuração de dispositivos como arquivos texto. Usado pelo
Headless Lab em:

- `/sys/class/input/event*/device/name` — nome dos dispositivos de input;
- `/sys/class/input/event*/dev` — major:minor;
- `/sys/block/zram0/comp_algorithm` — algoritmo de compressão;
- `/sys/block/zram0/disksize` — tamanho do ZRAM.

## SystemUI

Componente do Android que renderiza barra de status, notificações, barra de
navegação (gestural ou 3-botão), quick settings e wallpaper. Pacote:
`com.android.systemui`. Se você a desativar (via `appctl --profile minimo`),
perde tudo isso — o aparelho fica só com o wallpaper e os apps. Útil para modo
headless puro. Reativa com `appctl --profile ui` ou `appctl --repair --all`.

## Termux

App que fornece um ambiente Linux (shell, Python, etc.) dentro do sandbox de
app do Android. Não é um emulador — é o Linux real rodando dentro do espaço de
usuário do Android, sem VM. Versão recomendada: F-Droid ou GitHub releases (a
da Play Store está obsoleta).

## UID / `u0_aNN`

**User ID** — no Android, cada app instalado roda sob um UID único. Apps de
sistema têm UIDs fixos (0, 1000, 1001...). Apps instalados por você começam em
`10000` e são mostrados como `u0_a0`, `u0_a1`, ..., `u0_a200`, etc. O Termux
sem root roda como um destes (`u0_aNN`); com root, vira `uid=0`.

## ZRAM

Dispositivo de block (geralmente `/dev/block/zram0`) que funciona como swap
**dentro da própria RAM**, comprimindo páginas com lz4/zstd. Vantagens:

- não escreve no flash (menos desgaste);
- acesso muito mais rápido que swapfile;
- comprime 2x–3.5x (uma página de 4 KB ocupa 1–2 KB).

Desvantagens:

- limitado pela RAM total (não dá para ter ZRAM maior que ~50% da RAM sem
  pressão);
- consome CPU para comprimir/descomprimir.

O `createswap` prioriza ZRAM (100) sobre swapfile (10).

## Veja também

- [Arquitetura](arquitetura.md) — onde cada termo encaixa no fluxo.
- [Ferramentas](ferramentas/index.md) — uso prático.
