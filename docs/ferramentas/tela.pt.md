# screen-state & screen-toggle

Dois scripts Bash para **ler** e **mudar** o
estado da tela do Android de forma idempotente. Pensados para automação via SSH
ou cron.

!!! info "Requer root"
    Ambos chamam `dumpsys power` (leitura) e `input keyevent` (ação), que exigem
    root via `su -c` ou `sudo`.

## screen-state

Lê o estado da tela e devolve como **código de saída** — para uso em `if` e
`&&`/`||` em scripts.

### Uso

```bash
screen-state                # imprime "Tela Ligada" / "Tela Desligada"
screen-state -q             # não imprime nada; só o código de saída
screen-state -v             # + estado do sistema explicado em português
screen-state --all          # + brilho, bloqueio, timeout, energia, wake locks, resolução
screen-state --raw          # + as linhas originais do dumpsys (mWakefulness, mHolding...)
screen-state -j             # uma linha JSON (scripts, labpulse)
screen-state --help
```

O `-v` não mostra mais as chaves cruas do `dumpsys`. Antes saía
`mWakefulness=Asleep` e `mHoldingWakeLockSuspendBlocker=false`; agora:

```text
Tela Desligada

  Estado do sistema                  Dormindo (tela apagada, sistema em repouso)
  Mudando de estado agora            não
  CPU presa por wake lock            não
  Display impedindo a suspensão      não
```

O `--all` acrescenta as seções **Display** (energia do display, timeout, brilho,
luz de fundo em `/sys/class/backlight`, resolução, rotação), **Bloqueio** (tela
de bloqueio e PIN), **Energia** (na tomada, sensor de proximidade, última vez que
acordou/dormiu) e **Wake locks** (resumo decodificado e os primeiros nomes). Tudo
vem de **uma única chamada root**; o que a ROM não expõe é simplesmente omitido.

### Códigos de saída

| Código | Significado |
|---|---|
| `0` | tela **ligada** (Awake ou Dreaming) |
| `1` | tela **desligada** (Asleep ou Dozing) |
| `2` | não deu para descobrir (sem root / dumpsys falhou) |
| `64` | uso inválido |

### Exemplos

```bash
# if clássico
if screen-state -q; then
    echo "acesa"
else
    echo "apagada"
fi

# uma linha
screen-state -q && echo "ligada" || echo "desligada"

# só age se precisar
screen-state -q && screen-toggle --off -q
```

### Como o estado é lido

O script chama `dumpsys power` e procura por `mWakefulness=`:

- **Awake** → tela ligada;
- **Dreaming** (protetor de tela / daydream) → conta como ligada;
- **Asleep** → tela desligada;
- **Dozing** (AOD / modo Doze) → conta como desligada.

Se `mWakefulness` não estiver visível (Android mais novo), cai para o plano B:
`Display Power: state=ON/OFF/DOZE`.

<div markdown="1" style="text-align:center">
![screen-state e screen-toggle no Termux](../img/screen-state.png){ width="60%" }
</div>

*Captura ilustrativa (mensagens reais das ferramentas).*

## screen-toggle

Liga, desliga ou alterna a tela, **lendo o estado antes de agir** para ser
idempotente.

### Uso

```bash
screen-toggle               # alterna (padrão)
screen-toggle --on          # liga só se estiver apagada
screen-toggle --off         # apaga só se estiver acesa
screen-toggle --toggle      # explícito (mesmo que nenhum argumento)
screen-toggle -q            # silencioso (não imprime "[+] Tela ligada")
screen-toggle --help
```

### Códigos de saída

| Código | Significado |
|---|---|
| `0` | tela ficou como pedido (ou já estava) |
| `1` | não conseguiu mudar |
| `2` | sem root / não leu o estado |
| `64` | uso inválido |

### Como age

1. lê o estado atual (igual ao `screen-state`);
2. se já está como você quer, **não faz nada** e sai `0`;
3. envia `KEYCODE_WAKEUP` (224) para ligar ou `KEYCODE_SLEEP` (223) para
   desligar — ambos **idempotentes** (não alternam como o botão power);
4. espera até 3 s confirmando a mudança (releitura);
5. se o aparelho ignorar o keycode, **tenta uma vez** o botão power (`KEYCODE_POWER`, 26) como fallback;
6. se ainda assim não mudou, sai `1` com mensagem clara.

### Por que não o botão power direto?

`KEYCODE_POWER` (26) **só alterna** — você não sabe se vai ligar ou desligar sem
ler o estado antes, e mesmo lendo pode haver race condition. `KEYCODE_WAKEUP` e
`KEYCODE_SLEEP` são projetados para serem estáveis: "liga" sempre liga, "desliga"
sempre desliga. Por isso são a primeira escolha; o power é só fallback.

## Exemplos de automação

```bash
# apaga a tela meia-noite, liga 6h
0 0 * * * screen-toggle --off -q
0 6 * * * screen-toggle --on  -q

# só liga se estiver apagada (não desliga se já estiver acesa)
screen-toggle --on -q

# silencioso em script de backup: apaga durante, liga depois
screen-toggle --off -q
rsync -av /data/ user@nas:/backup/
screen-toggle --on  -q
```

## Novidades da versão 2.0

```bash
screen-state --wait-on -t 10      # espera a tela ligar (sai 3 se passar de 10 s)
screen-state --watch              # mostra cada mudança de estado, com hora
screen-state --plain              # só "on" ou "off"
screen-toggle --unlock            # liga e tira a tela de bloqueio (só sem PIN/senha)
screen-toggle --on --for 20       # liga e apaga de novo depois de 20 s
screen-toggle --brightness 80     # 0-255, ou auto, min, max
screen-toggle --timeout never     # tempo para apagar sozinha (segundos ou never)
screen-toggle --dry-run --json    # mostra o que faria, em JSON
```

Código de saída novo do `screen-toggle`: `4` = há PIN/senha/padrão (`--unlock`). O `screen-state` sai `3`
quando o `--wait-*` estoura o tempo. As duas ferramentas têm testes automáticos em `tests/run.sh`.


## Privacidade

Nenhum dos dois lê, grava ou envia dados do aparelho. Apenas estado do display e
comandos de input.

## Veja também

- [Automação](../automacao.md) — cron jobs completos com screen-toggle + battery.
- [Troubleshooting](../troubleshooting.md) — tela não muda de estado.
- [Arquitetura](../arquitetura.md) — onde `dumpsys power` e `input keyevent` encaixam.
