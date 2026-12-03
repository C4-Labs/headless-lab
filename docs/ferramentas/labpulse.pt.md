# labpulse

Telemetria do aparelho **direto no Discord**, feita para rodar 24/7 num celular fraco: usa só a biblioteca padrão do Python e reaproveita o `battery`. Substitui o antigo `webbat`.

!!! info "Requer root? Só às vezes"
    Lê `/proc` e `/sys` direto. O `su` só é usado quando algum arquivo não é legível pelo Termux (a bateria, por exemplo, vem do `battery`).

## Em imagens

!!! note "Capturas simuladas"
    Geradas com o código real do `labpulse` e dados ilustrativos de um A03 Core. O Discord é reproduzido a partir do JSON que a ferramenta realmente envia.

![Painel ao vivo no Discord](../img/labpulse-discord.png){ width="80%" }

Uma **única mensagem** que é editada a cada ciclo (bateria, temperatura, CPU, RAM, disco, rede e tendência em mini-gráficos), em vez de uma mensagem nova por minuto.

![Alerta de temperatura e bateria](../img/labpulse-alerta.png){ width="80%" }

Alertas com **histerese** (sem spam), lembrete enquanto o problema durar e aviso de "normalizado".

![Painel web local](../img/labpulse-painel-web.png){ width="50%" }

Painel web local com gráficos, botões de atualizar e silenciar, e link **somente leitura** para quem você quiser mostrar (via Tailscale).

## Começando

```bash
labpulse setup              # assistente: cria ~/.config/labpulse/labpulse.conf
labpulse test               # valida tudo e manda uma mensagem de teste
labpulse daemon             # loop contínuo + painel web (recomendado)
```

Você precisa de um **webhook do Discord**: no canal, *Editar canal → Integrações → Webhooks → Novo webhook → Copiar URL*.

!!! warning "O webhook é uma senha"
    Quem tem a URL manda mensagens no seu canal. Não cole em issue, print ou commit. O arquivo de configuração é criado com permissão `0600`.

## Comandos

| Comando | O que faz |
|---|---|
| `labpulse setup` | assistente de configuração (`--webhook URL` para modo não interativo) |
| `labpulse test` | valida e envia uma mensagem de teste |
| `labpulse daemon` | loop contínuo + painel web (`-i SEG` muda o intervalo, `--no-serve` desliga o painel web) |
| `labpulse once` | um ciclo (para `cron` ou `termux-job-scheduler`; `--report` força o check-up) |
| `labpulse status` | Raio-X sob demanda no Discord |
| `labpulse show [--json]` | telemetria no terminal, sem enviar nada |
| `labpulse history -n 20` | histórico local |
| `labpulse mute 60` / `unmute` | silencia / reativa os alertas |
| `labpulse link` | links do painel web (o seu e o somente leitura) |
| `labpulse config` | mostra a configuração efetiva |
| `--dry-run` | imprime o JSON que seria enviado, sem rede e sem gravar nada |
| `--lang en` | mensagens, alertas e painel em inglês (ou `HL_LANG=en`) |

## Deixando rodando

```bash
tmux new -d -s labpulse 'labpulse daemon'        # simples
```

No boot, use o **Termux:Boot** (script em `~/.termux/boot/`) chamando `labpulse daemon`. Há um travamento (`daemon.lock`), então um segundo daemon não sobe por engano.

## Painel web

O daemon sobe um painel em `http://IP-DO-APARELHO:8787/?k=TOKEN`. Rode `labpulse link` para ver os links.

- **Dono:** botões de atualizar, Raio-X e silenciar.
- **Convidado (somente leitura):** link para mostrar a um amigo, sem poder mexer em nada.
- **Em um aparelho sem tela útil** o painel precisa ficar acessível pela rede, por isso o padrão é escutar em `0.0.0.0` (`SERVE_HOST`). O acesso é protegido por token, mas é HTTP simples: use na rede local ou, de preferência, pelo **Tailscale** (que já criptografa o tráfego) e informe o IP em `TAILSCALE_IP` para os botões do Discord apontarem para ele.

## O que ele alerta

Temperatura, bateria baixa, saúde da bateria, CPU (load), RAM, disco e falhas de leitura da bateria, além de avisos de carregador conectado/removido e reinício. Cada alerta tem **dois níveis (aviso e crítico) com histerese**, para não ficar oscilando, e um lembrete a cada `REMIND_MIN` minutos enquanto estiver crítico.

## Eficiência (feito para o aparelho fraco)

- Biblioteca padrão apenas; o `battery` é carregado **sem o `rich`** (menos memória) e a leitura do sysfs usa só builtins do shell (zero `cat`).
- O método que funcionou (direto, `su` ou `sudo`) é lembrado entre os ciclos: nada de tentativas que falham a cada minuto.
- `/proc` e `/sys` são lidos direto; `su` só em lote e memoizado.
- Histórico em memória com atualização incremental, estado gravado só quando muda, e uma fila (spool) que respeita o limite do Discord (429) e segura as mensagens se a rede cair.

Medido no sandbox (x86), o daemon ocioso usa na casa de 30 MB de RAM e um ciclo gasta cerca de 1 ms de CPU fora o `su`. Os números no A03 podem variar.

## Configuração

Arquivo `~/.config/labpulse/labpulse.conf` (`CHAVE=valor`) ou variáveis `LABPULSE_<CHAVE>`; o ambiente vence o arquivo. Veja tudo com `labpulse config`. As principais:

| Chave | Padrão | O que faz |
|---|---|---|
| `WEBHOOK_URL` | | URL do webhook do Discord |
| `INTERVAL` | `60` | segundos entre coletas no daemon |
| `PANEL_INTERVAL` | `60` | a cada quantos segundos o painel é editado |
| `REPORT_INTERVAL` | `7200` | check-up periódico (`0` desliga) |
| `SERVE_HOST` / `SERVE_PORT` | `0.0.0.0` / `8787` | onde o painel web escuta |
| `TAILSCALE_IP` | | IP do Tailscale para o botão de painel remoto |
| `MENTION` | | quem marcar nos alertas críticos (ex.: `<@123456789>`) |
| `CHART` | `0` | `1` = gráfico PNG via quickchart.io (envia os dados a um terceiro) |

## Vindo do `webbat`

O `labpulse` é o `webbat` renomeado e melhorado. Na primeira execução ele **migra sozinho** `~/.config/webbat` para `~/.config/labpulse` (e `webbat.conf` para `labpulse.conf`), e as variáveis `WEBBAT_*` continuam sendo aceitas.

## Privacidade e segurança

- O único destino da rede é o **seu** webhook do Discord (mais o `quickchart.io` se você ligar `CHART=1`).
- Nenhum dado é enviado por padrão além das métricas que aparecem no painel. Nada de serial, IMEI ou MAC.
- O token do painel web é comparado em tempo constante e guardado com permissão restrita.

## Veja também

- [battery](battery.md): a leitura de bateria que o `labpulse` usa.
- [Automação](../automacao.md): outras receitas com `cron` e `tmux`.
