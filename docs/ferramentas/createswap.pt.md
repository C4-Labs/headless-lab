# createswap

Gerenciador de **ZRAM** + **swapfile** com painel de status, simulação
(`--dry-run`), rollback automático e hook de boot seguro (Magisk).

!!! info "Requer root"
    Lê `/proc/swaps`, `/sys/block/zram*`, grava em `/data/swapfile` e configura
    o ZRAM via sysfs — tudo root via `su -c` ou `sudo`.

<div markdown="1" style="text-align:center">
![createswap panel](../img/createswap-painel.png){ width="70%" }
</div>

*Capturas reais do aparelho.*

## Regra de ouro

> **ZRAM (prioridade 100) é usado primeiro; o swapfile (prioridade 10) só depois.**

Isso significa: páginas pouco usadas vão para o ZRAM (comprimido na própria RAM,
rápido) e só transbordam para o swapfile em `/data` (lento, mas persistente e
maior) quando o ZRAM enche.

## Uso básico

```bash
createswap                      # menu interativo com o painel
createswap --status             # só o painel
createswap --setup-zram 50%     # ZRAM com 50% da RAM (prioridade 100)
createswap --setup-swap 1G -n   # simula um swapfile de 1 GB (não aplica)
createswap --setup-zram 1G --setup-swap 2G --install-boot   # aplica e repete no boot
createswap --clear              # remove o swapfile
createswap --clear zram         # remove só o ZRAM
createswap --clear all          # remove tudo
createswap --uninstall-boot     # remove o hook de boot do Magisk
```

## O painel (`--status`)

```text
                         🧠 Memória RAM
╭──────────────────────┬───────────────────────────────────────╮
│ Total                │ 1.81 GB                               │
│ Em uso               │ █████████████████░░░░░░░░░░░░░ 58%    │
│ Disponível           │ 781 MB (42%)                          │
│ Livre / cache        │ 146 MB / 508 MB                       │
╰──────────────────────┴───────────────────────────────────────╯
                            📦 ZRAM
╭──────────────────────┬───────────────────────────────────────╮
│ Estado               │ ✅ Ativo                              │
│ Dispositivo          │ /dev/block/zram0                      │
│ Algoritmo            │ lz4                                   │
│ Suportados           │ lzo, lzo-rle, lz4, zstd               │
│ Tamanho              │ 1.00 GB                               │
│ Uso                  │ █████████░░░░░░░░░░░░░░░░░░░░░ 29%    │
│ Prioridade           │ -2                                    │
│ Dados → comprim.     │ 286 MB → 95 MB (3.0x)                 │
│ RAM consumida        │ 105 MB                                │
╰──────────────────────┴───────────────────────────────────────╯
                          💾 Swapfile
╭─────────────────────────────┬────────────────────────────────╮
│ Arquivo                     │ /data/swapfile                 │
│ Estado                      │ ❌ Não existe                  │
╰─────────────────────────────┴────────────────────────────────╯
                           🔧 Sistema
╭─────────────────────────────┬────────────────────────────────╮
│ swappiness                  │ 60                             │
│ /data       livre           │ 12.00 GB (50%)                 │
│ Swapfile máx.               │ 4.00 GB (40% livre)            │
│ Pressão memória             │ 1.5% (avg10)                   │
│ Boot hook                   │ não instalado                  │
│ Kernel                      │ 4.14.199                       │
╰─────────────────────────────┴────────────────────────────────╯
```

### Campos explicados

| Campo | O quê mede |
|---|---|
| **Total / Em uso / Disponível** | RAM física; `MemAvailable` do `/proc/meminfo` |
| **Livre / cache** | `MemFree` / `Cached` — buffers reais, devolvíveis |
| **Algoritmo** | Compressor do ZRAM (`lz4` recomendado; `zstd` comprime mais mas é mais CPU) |
| **Dados → comprim.** | Bytes gravados no ZRAM vs. bytes reais em RAM — a razão é o ganho |
| **RAM consumida** | Quanto da RAM o ZRAM está usando de fato (decompressed + metadata) |
| **swappiness** | Quanto o kernel prefere swap vs. descartar cache (padrão 60) |
| **Swapfile máx.** | Limite de tamanho do swapfile — **40% do espaço livre em `/data`** |
| **Pressão memória** | `psi mem avg10` — quão estressada está a memória nos últimos 10 s |
| **Boot hook** | Se o serviço Magisk que reaplica o swap no boot está instalado |

## Flags detalhadas

### `--setup-zram <tamanho>`

Cria e ativa o dispositivo ZRAM. `<tamanho>` aceita `%` (porcentagem da RAM),
`G`, `M` ou bytes puros.

```bash
createswap --setup-zram 50%       # metade da RAM (recomendado para 2 GB)
createswap --setup-zram 1G        # 1 GB fixo
createswap --setup-zram 1G --algo zstd   # usa zstd em vez de lz4
```

Sempre usa **prioridade 100** — primeiro na fila de swap.

### `--setup-swap <tamanho>`

Cria um swapfile em `/data/swapfile`. Limitado a **40% do espaço livre em
`/data`** — se você pedir mais, o `createswap` recalcula e avisa.

```bash
createswap --setup-swap 1G
createswap --setup-swap 2G -n     # simula
```

Sempre usa **prioridade 10** — só entra em ação quando o ZRAM enche.

### `--install-boot`

Instala um hook de boot Magisk (`/data/adb/post-fs-data.d/createswap.sh`) que
reaplica ZRAM + swapfile a cada boot. **Idempotente** — se já está instalado,
apenas atualiza a config.

### `--clear [alvo]`

Remove o que foi configurado. Sem argumento: só o swapfile. Com `zram`: só o
ZRAM. Com `all`: tudo + remove o hook de boot.

Antes de qualquer `swapoff`, o `createswap` confere se há RAM livre suficiente
para receber as páginas que estavam no swap. Se não houver, **aborta com aviso**
em vez de OOM-kill o aparelho.

## Hook de boot (Magisk)

Comportamento **anti-bootloop**:

1. espera o sistema subir (`while ! getprop sys.boot_completed`);
2. lê a config salva em `/data/local/tmp/createswap.cfg`;
3. aplica ZRAM + swapfile na ordem correta;
4. registra erros em `/data/local/tmp/createswap-boot.log`;
5. **sempre termina com `exit 0`** — nunca derruba o boot.

### Como desligar

Três caminhos, do mais elegante ao mais bruto:

```bash
createswap --uninstall-boot                              # remove o hook
touch /data/local/tmp/createswap.disable                 # flag: hook pula
rm /data/adb/post-fs-data.d/createswap.sh                # remoção manual
```

A flag `createswap.disable` é útil para diagnosticar: o hook continua instalado
mas não faz nada. Remova o arquivo para reativar.

## Rollback

Se qualquer passo de `--setup-zram` / `--setup-swap` falhar no meio, o
`createswap` desfaz o que já tinha feito:

- criou o swapfile mas não conseguiu `mkswap`? — apaga o arquivo.
- ativou o swapfile mas o `swapon` do ZRAM falhou? — `swapoff` no swapfile primeiro.
- tudo falhou depois de mudar o `swappiness`? — restaura o valor anterior.

## Autocompletion

```bash
pip install argcomplete
createswap --completion
```

Depois, TAB completa `--setup-zram`, `--setup-swap`, tamanhos, `--clear zram`,
etc.

## Recomendações por perfil de aparelho

| RAM | ZRAM recomendado | Swapfile | Por quê |
|---|---|---|---|
| 1 GB | 50% (512 MB) | 1 GB | Android Go precisa de folga para apps |
| 2 GB | 50% (1 GB) | 1–2 GB | Ponto doce para servidor SSH + Python |
| 3 GB | 33% (1 GB) | opcional | ZRAM geralmente chega |
| 4+ GB | 25% | não precisa | O kernel gerencia bem sozinho |

## Veja também

- [Arquitetura](../arquitetura.md) — diagrama de onde o swap encaixa na stack.
- [Glossário](../glossario.md) — ZRAM, swapfile, swappiness, lz4 vs zstd.
- [Troubleshooting](../troubleshooting.md) — swap não ativa, bootloop pós-install-boot.
