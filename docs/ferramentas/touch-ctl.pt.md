# touch-ctl

!!! success "touch-ctl 2.0"
    Reescrito em Python: `off` usa um daemon com `EVIOCGRAB` (o touch volta sozinho se ele cair), há `touch-ctl panel` (painel interativo), `touch-ctl -v` (status completo), `test S` (desativa com tempo), `repair` e **bloqueio por área** (`touch-ctl area ...`). Veja o README para todos os comandos e a segurança (Vol+ e Vol- por 3 s soltam o touch).

    **Aba Áreas do painel:** `Enter` edita (setas movem, `TAB` troca posição/tamanho), `c` digita as coordenadas em % (`x1 y1 x2 y2`, ex.: `52 0 100 70`), `Enter` salva e `ESC` cancela e volta ao que estava. O mapa segue a proporção do painel do touch e é só uma prévia aproximada.

Liga e desliga o touchscreen de forma **reversível**. Pensado para aparelhos com
tela trincada que sofrem de *ghost touch* (toques fantasmas), mas útil em
qualquer cenário onde você queira garantir que a tela só responda a um comando
seu (via SSH) e não a ruído físico.

!!! info "Requer root"
    Manipula nós de caractere em `/dev/input/eventN` via `mknod` + `rm`.

## Uso básico

```bash
touch-ctl status              # touch ativo ou desativado?
touch-ctl off                 # desativa (guarda tudo para restaurar)
touch-ctl on                  # reativa
touch-ctl off --name NOME     # se o seu touch não se chama "touchpanel"
touch-ctl --help
```

## Como funciona (e por que é seguro)

Versões antigas deste script simplesmente davam `mv /dev/input/eventN
~/event_touch`. Isso funciona, mas se a partilha `/data` for limpa ou o
`/dev/input` for recriado pelo boot, o arquivo some e o touch fica
"perdidinho". A versão atual faz diferente:

```mermaid
flowchart TD
    A[touch-ctl off] --> B[Acha touchscreen em /sys/class/input]
    B --> C[Lê major:minor do sysfs]
    C --> D[Pré-teste: mknod em arquivo temporário]
    D --> E{mknod funciona?}
    E -- não --> F[Aborta: nada foi alterado]
    E -- sim --> G[Remove o nó /dev/input/eventN]
    G --> H[Android percebe via inotify\nInputReader descarta o dispositivo]
    H --> I[Touch desativado]
    I --> J[touch-ctl on\nRecria nó via mknod\ncom major:minor do sysfs]
```

Pontos-chave:

1. **O dispositivo continua existindo no kernel** — só o nó em `/dev/input` é
   removido. O kernel ainda o vê em `/sys/class/input/event*/device/`.
2. **Pré-teste do `mknod`**: antes de remover o nó real, o script prova que
   consegue recriá-lo criando um arquivo temporário. Se falhar, **aborta antes
   de tocar no nó real**.
3. **Auto-restauração**: se o `off` falhar *depois* de remover o nó, um `trap`
   no `EXIT` tenta recriá-lo automaticamente.
4. **State file**: `/data/local/tmp/touch-ctl.state` guarda `EVENT`, `DEVNUM`,
   `MODE`, `OWNER` e o timestamp — para restauração manual se algo der muito errado.

## Atalhos por symlink

O `touch-ctl` reconhece o nome com que foi invocado. Crie atalhos para usar
como comandos separados:

```bash
ln -s touch-ctl touch-off
ln -s touch-ctl touch-on
ln -s touch-ctl touch-status
# agora: touch-off, touch-on, touch-status funcionam direto
```

Também reconhece nomes antigos: `desativar-touch`, `ativar-touch`.

## `--name` para hardware diferente

O nome do touchscreen no sysfs varia por fabricante. O padrão é `touchpanel`
(comum em Unisoc/Samsung Go). Se não for achado:

```bash
touch-ctl status
# imprime: "dispositivo 'touchpanel' não encontrado"
# lista todos os dispositivos /sys/class/input/event*/device/name
```

Procure na lista pelo nome do seu touch (ex.: `fts_ts`, `goodix_ts`,
`nt36672a_ts`, `sec_ts`) e use:

```bash
touch-ctl off --name fts_ts
```

Você pode tornar a escolha persistente com a variável de ambiente
`TOUCH_NAME`:

```bash
echo 'export TOUCH_NAME=fts_ts' >> ~/.bashrc
source ~/.bashrc
touch-ctl off    # agora sem --name
```

## Códigos de saída

| Código | Significado | O que fazer |
|---|---|---|
| `0` | sucesso | — |
| `1` | falha na operação (mknod, rm, etc.) | veja mensagem; tente `touch-ctl on` |
| `2` | uso inválido (argumento errado) | `touch-ctl --help` |
| `3` | sem root | Magisk → Superuser → Termux |
| `4` | touch não encontrado em `/sys/class/input` | use `--name` |

## Recuperação se a tela não responder

Depois de `touch-ctl off`, **o aparelho só responde por teclado físico ou SSH**
até você rodar `touch-ctl on` (ou até reiniciar — o `/dev/input` é recriado no
boot, então o touch volta).

Tenha SEMPRE um destes prontos antes de usar `off`:

1. **SSH** rodando no Termux (`sshd` ou `tmux` + sessão ativa);
2. **ADB** conectado (`adb shell` de um PC);
3. **Teclado físico** via OTG/Bluetooth;
4. **AnyDesk/Scrcpy** acessível por outra máquina.

Se nada disso estiver disponível e o touch ficou off, **reinicie o aparelho
(segurando o power ~10 s)** — o boot recria o nó e o touch volta.

## Migração do método antigo

Se você usava a versão antiga (que movia o nó para `~/event_touch`), o
`touch-ctl on` novo detecta o arquivo legado, usa-o como fallback para
restauração, e em seguida **o remove** — migração transparente.

## Arquivos

| Caminho | O quê |
|---|---|
| `/sys/class/input/event*/device/name` | Nomes dos dispositivos de input (leitura) |
| `/sys/class/input/event*/dev` | major:minor (leitura) |
| `/dev/input/eventN` | Nó de caractere manipulado |
| `/data/local/tmp/touch-ctl.state` | Estado salvo para restauração |
| `~/event_touch` | Legacy (método antigo, migrado e removido) |

## Variáveis de ambiente

| Variável | Padrão | O quê |
|---|---|---|
| `TOUCH_NAME` | `touchpanel` | Nome do touchscreen no sysfs |
| `TOUCH_SYS_INPUT` | `/sys/class/input` | Raiz do sysfs de input |
| `TOUCH_DEV_INPUT` | `/dev/input` | Raiz dos nós de dispositivo |
| `TOUCH_STATE` | `/data/local/tmp/touch-ctl.state` | Arquivo de estado |
| `TOUCHCTL_COLOR` | auto | `1` força cores, `0` desliga |

## Veja também

- [Segurança](../seguranca.md) — racional do "não mexe se não consegue desfazer".
- [Troubleshooting](../troubleshooting.md) — touch ficou desativado e SSH caiu.
- [Arquitetura](../arquitetura.md) — onde o `/dev/input` encaixa na stack Android.
