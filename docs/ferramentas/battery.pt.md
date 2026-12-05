# battery

Monitor de bateria com barra de progresso, temperatura, saúde, ciclos, corrente
com sinal e modo ao vivo (`--watch`). Mostra o que consegue **sem root** e
completa os campos que precisam de root.

<div markdown="1" style="text-align:center">
![battery](../img/battery.png){ width="70%" }
</div>

*Capturas reais do aparelho.*

## Uso básico

```bash
battery                  # painel único (uma leitura)
battery --watch 2        # atualiza a cada 2 s (Ctrl+C sai)
battery --watch 0.5      # a cada 500 ms (cuidado com aquecimento de tela)
battery --json           # uma leitura em JSON
battery --json --watch 5 # uma linha JSON por leitura (NDJSON)
battery --help
```

## Campos do painel

| Campo | O quê | Sem root? |
|---|---|:--:|
| **Nível** | Percentual atual | ✅ |
| **Estado** | Charging / Discharging / Full / Not charging | ✅ |
| **Temperatura** | °C (termopar da bateria) | ✅ |
| **Tensão** | V (voltagem atual) | ✅ |
| **Saúde** | Good / Dead / Overheat / Over voltage / Unknown | ✅ |
| **Tecnologia** | Li-ion / Li-poly | ✅ |
| **Ciclos** | Contagem de ciclos de carga (Android 12+) | ❌ |
| **Corrente** | µA com sinal (+ carregando, − descarregando) | ❌ |
| **Potência** | W (V × A) — quanta potência está entrando/saindo | ❌ |
| **Modo** | Normal / Economia / Ultra economia | ✅ |
| **Carregador** | Sim/Não (se está conectado à fonte) | ✅ |

Os campos marcados "❌ sem root" só aparecem com `su -c dumpsys battery` — sem
root, o `battery` mostra os que o Android deixa o Termux ver via `dumpsys` direto
ou `/sys/class/power_supply/`.

## Fontes e temperatura

A leitura combina várias fontes e basta **uma** dar o nível:

1. `dumpsys battery` (direto → `sudo` → `su`);
2. `/sys/class/power_supply/*` e as zonas térmicas da bateria (primeiro sem root, depois via root);
3. `termux-battery-status` (Termux:API), só quando faltar a temperatura ou tudo falhar. Antes de usar, confere se o **app** Termux:API está instalado (`pm path`); sem ele, a fonte é ignorada.

A **temperatura** vem da primeira fonte com valor plausível (de −30 a 120 °C; `0` conta
como "sensor sem leitura"). Kernels que informam em décimos (`temp`, `batt_temp`) ou
milésimos de grau são reconhecidos. O rodapé diz de onde veio e, se nenhuma fonte
servir, mostra como pedir ajuda.

```bash
battery --debug     # JSON com o que cada fonte devolveu (sem dados pessoais)
```

Se algum valor vier errado ou `N/A` no seu aparelho, rode `battery --debug` (ou
[`hl-diag`](hl-diag.md)) e cole a saída no [relato de aparelho](https://github.com/C4-Labs/headless-lab/issues/new/choose).

## `--watch`

Atualiza o painel em loop. Use para:

- diagnosticar carregamento lento (corrente negativa quando devia ser positiva);
- ver se a economia de energia está disparando sob carga;
- detectar "battery drain" (corrente muito negativa em idle).

```bash
# deixa rodando em um tmux/SSH
tmux new -s bat
battery --watch 2
# Ctrl+B D para soltar; tmux a -t bat para voltar
```

## `--json`

Saída estruturada para scripts. Sem `--watch`: um objeto JSON. Com `--watch`:
**NDJSON** (um JSON por linha), fácil de consumir com `jq`:

```bash
battery --json --watch 5 | jq -c 'select(.current_ua < -500000) | {ts, current_ua, level}'
```

### Schema

```json
{
  "timestamp": "2026-11-28T15:32:11-04:00",
  "level": 87,
  "status": "Discharging",
  "temperature_c": 31.2,
  "voltage_v": 4.121,
  "health": "Good",
  "technology": "Li-ion",
  "cycles": 142,
  "current_ua": -213400,
  "power_w": -0.88,
  "power_save": false,
  "charger_connected": false,
  "method": "su"
}
```

`method` pode ser `su`, `sudo` ou `sem root`. Com `sem root`, `cycles`,
`current_ua`, `power_w` e às vezes `health` vêm como `null`.

## Códigos de saída

| Código | Significado |
|---|---|
| `0` | leitura OK |
| `1` | falha ao ler qualquer campo crítico |
| `64` | uso inválido |

## Privacidade

O `battery` **não** lê nem envia serial, IMEI, MAC ou qualquer dado pessoal.
Apenas informações expostas pelo `BatteryManager` e `/sys/class/power_supply`.

## Veja também

- [Automação](../automacao.md) — alerta de bateria baixa via `cron` + `--json`.
- [Glossário](../glossario.md) — AOD/Doze, economia de energia, µA.
