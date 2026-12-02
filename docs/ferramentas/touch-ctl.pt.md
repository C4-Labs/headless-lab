# touch-ctl

!!! success "touch-ctl 2.0"
    Reescrito em Python: o touch é desativado por um **daemon com `EVIOCGRAB`** (se ele cair, o touch **volta sozinho**), com painel interativo, bloqueio por **área** e diagnóstico completo.

Liga e desliga o touchscreen de forma **reversível**. Feito para aparelhos com tela trincada que sofrem de *ghost touch* (toques fantasmas), mas útil sempre que você quer que a tela só responda a comandos seus (por SSH) e não a ruído físico.

!!! info "Requer root"
    Lê `/dev/input/eventN` e cria um touch virtual em `/dev/uinput`. A ferramenta pede o root sozinha (direto → `su` → `sudo`).

## Em imagens

!!! note "Capturas simuladas"
    As imagens abaixo foram geradas em um **ambiente simulado** com o código real do `touch-ctl` (nome do aparelho, caminhos e valores são ilustrativos).

### O painel (`touch-ctl panel`)

<div markdown="1" style="text-align:center">
![touch-ctl panel: aba Painel com estado do touch, tela, carga e menu](../img/touch-ctl-painel.png){ width="46%" }
![touch-ctl panel: aba Áreas com o mapa proporcional](../img/touch-ctl-areas.png){ width="46%" }
</div>

- **Painel:** estado do touch, da tela e da carga, e o menu (desativar por 30 s, até eu ativar, ativar, teste do bloqueio por área, aprender o *ghost touch*, reparar o nó).
- **Áreas:** o retângulo bloqueado aparece num mapa **na proporção do painel do touch**. É uma prévia **aproximada** (cada caractere do terminal é maior que um pixel), por isso a linha `≈ pixels do touch` mostra os valores reais.

### Editando uma área, passo a passo

<div markdown="1" style="text-align:center">
![GIF: editar uma área com as setas, digitar coordenadas em % e cancelar com ESC](../img/touch-ctl-areas.gif){ width="60%" }
</div>

1. `Enter` entra no modo de edição (setas movem; `TAB` troca entre posição e tamanho).
2. `c` abre a linha **x1 y1 x2 y2 em %** (ex.: `10 20 60 80`) e o mapa acompanha enquanto você digita.
3. `Enter` **salva** · `ESC` **cancela** e volta ao que estava.

### Detalhes e ajuda

<div markdown="1" style="text-align:center">
![touch-ctl panel: aba Detalhes com resumo, dispositivo, tela, energia e bateria](../img/touch-ctl-detalhes.png){ width="46%" }
![touch-ctl panel: aba Ajuda](../img/touch-ctl-ajuda.png){ width="46%" }
</div>

A aba **Detalhes** rola com <kbd>↑</kbd>/<kbd>↓</kbd>, <kbd>PgUp</kbd>/<kbd>PgDn</kbd> e <kbd>HOME</kbd>/<kbd>END</kbd> e mostra "linhas X-Y de N". É a mesma informação do `touch-ctl -v`.

### Linha de comando

<div markdown="1" style="text-align:center">
![touch-ctl status](../img/touch-ctl-status.png){ width="60%" }
</div>

## Uso básico

```bash
touch-ctl status              # touch ativo ou desativado? (saída 0 = ativo)
touch-ctl off                 # desativa (daemon; volta sozinho se ele cair)
touch-ctl on                  # reativa (com as áreas bloqueadas, se houver)
touch-ctl test 15             # desativa por 15 s e volta sozinho (teste seguro)
touch-ctl panel               # painel interativo
touch-ctl -v                  # tudo: tela/sleep, carga, driver, IRQ, quem abre o nó
touch-ctl -v --json > info.json   # o mesmo em JSON (funciona com redirecionamento)
touch-ctl off --name NOME     # se o seu touch não se chama "touchpanel"
touch-ctl --lang en status    # mensagens em inglês (ou HL_LANG=en)
```

## Bloqueio por área

Bloqueia só a região trincada e deixa o resto da tela funcionando. Os valores são em **% do painel (0–100)**, então não dependem da resolução.

```bash
touch-ctl area preset foto        # região da "trinca da foto" (direita/cima)
touch-ctl area add 52 0 100 70 --name trinca
touch-ctl area list
touch-ctl area mode down          # decide no início do contato (padrão)
touch-ctl area mode strict        # decide a cada amostra
touch-ctl area learn --time 20 --save   # aprende onde estão os toques fantasma
touch-ctl area on | off | del N | clear
touch-ctl boot on                 # religa só o FILTRO por área no boot
```

O filtro descarta os toques dentro das áreas e repassa o resto por um **touch virtual** (`/dev/uinput`). Ele só entra em ação depois de confirmar que o Android abriu o touch virtual; se algo falhar, o touch original continua funcionando.

## Como funciona (e por que é seguro)

```mermaid
flowchart TD
    A[touch-ctl off] --> B[Acha o touchscreen em /sys/class/input]
    B --> C[Daemon root abre o nó e faz EVIOCGRAB]
    C --> D[Os toques deixam de chegar ao Android]
    D --> E[Touch desativado]
    E --> F[touch-ctl on]
    F --> G[Daemon encerra, o kernel solta o touch na hora]
    C -. "daemon morreu" .-> H[O kernel solta o touch sozinho]
    H --> G
    C -. "modo área" .-> I[Filtra os toques e repassa o resto pelo touch virtual]
```

1. **Nada é apagado.** O nó `/dev/input/eventN` continua existindo; o daemon só "prende" o dispositivo (`EVIOCGRAB`).
2. **Falha segura:** se o daemon morrer, o grab some e o touch **volta**. O método antigo (`--method node`, que removia o nó) continua disponível e recria o nó legível para o Android.
3. **Rotas de fuga:** segure **Vol+ e Vol-** por 3 s, ou `touch /data/local/tmp/touch-ctl.disable` derruba o daemon.
4. **Boot seguro:** `touch-ctl boot on` religa só o *filtro de área* (nunca o bloqueio total).

!!! warning "Usando o Termux na tela do celular?"
    Use `touch-ctl test` (volta sozinho): sem touch você não aperta mais nada. O `off` sem tempo é para quem está por SSH.

## Códigos de saída

| Código | Significado | O que fazer |
|---|---|---|
| `0` | sucesso | — |
| `1` | falha na operação | veja a mensagem; tente `touch-ctl on` |
| `2` | uso inválido | `touch-ctl --help` |
| `3` | sem root | Magisk → Superuser → Termux |
| `4` | touch não encontrado | use `--name` |

## `--name` para hardware diferente

O padrão é `touchpanel` (comum em Unisoc/Samsung Go). Se o seu for outro, rode `touch-ctl status`: a mensagem lista os dispositivos de entrada encontrados. Use, por exemplo, `touch-ctl off --name fts_ts`, ou deixe fixo:

```bash
echo 'export TOUCH_NAME=fts_ts' >> ~/.bashrc
```

## Problemas comuns

| Sintoma | Causa e solução |
|---|---|
| `PermissionError` ao salvar a área | a pasta de configuração é do root. A versão atual salva via `su` automaticamente; atualize com `git pull && ./install.sh`. |
| `touch-ctl -v --json > arquivo` saía com 0 bytes | o root não conseguia escrever no arquivo redirecionado. Corrigido: a saída agora é repassada pelo seu shell. |
| Apaguei o preset por engano | `p` na aba Áreas (ou `touch-ctl area preset foto`) recria. |
| O Android não lê o nó | aba Painel → **Reparar nó** (ou `touch-ctl repair`). |
| A área mostra números de uma sessão antiga | as estatísticas só aparecem com o daemon rodando. |

## Arquivos

| Caminho | O quê |
|---|---|
| `/data/local/tmp/touch-ctl/config.json` | áreas e modo do filtro |
| `/data/local/tmp/touch-ctl/daemon.{pid,log}` · `stats.json` | daemon: PID, log e estatísticas |
| `/data/local/tmp/touch-ctl.state` | estado salvo (compatível com o `appctl`) |
| `/data/local/tmp/touch-ctl.disable` | cria este arquivo para derrubar o daemon |
| `/data/adb/service.d/touch-ctl-boot.sh` | hook de boot (`boot on`) |

## Variáveis de ambiente

| Variável | Padrão | O quê |
|---|---|---|
| `TOUCH_NAME` | `touchpanel` | nome do touchscreen no sysfs |
| `HL_LANG` | `pt` | idioma das mensagens (`pt` ou `en`) |
| `TOUCH_WORKDIR` | `/data/local/tmp/touch-ctl` | pasta de trabalho |
| `TOUCH_STATE` · `TOUCH_KILL` | veja acima | arquivos de estado e de emergência |
| `TOUCH_SYS_INPUT` · `TOUCH_DEV_INPUT` | `/sys/class/input` · `/dev/input` | raízes do sysfs e dos nós (testes) |

## Veja também

- [Segurança](../seguranca.md): o racional do "não mexe se não consegue desfazer".
- [Troubleshooting](../troubleshooting.md): touch ficou desativado e o SSH caiu.
- [Arquitetura](../arquitetura.md): onde o `/dev/input` encaixa na stack Android.
