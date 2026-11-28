# user-list

Lista os UIDs (usuários) do Android com seus pacotes, processos e consumo de
RAM. Substitui o antigo `list-users` corrigindo três bugs do original:

1. o antigo fazia `id u0_aN` em loop — o bionic libc sempre responde, então
   listava os 201 UIDs mesmo os inexistentes;
2. `u0_a0..200` deixava de fora a maioria dos apps (UIDs passam de 200);
3. `su - user -c` não é suportado pelo `su` do Magisk.

A versão atual pega os UIDs reais do `PackageManager` (`pm list packages -U`) e
mostra o que cada usuário está rodando via `ps`.

## Uso básico

```bash
user-list                    # todos os UIDs, ordenados por UID
user-list -3                 # só apps instalados por você
user-list -s                 # só UIDs de sistema
user-list -d                 # só UIDs com pacotes desativados
user-list -r                 # só quem tem processos rodando agora
user-list -r --top 15        # os 15 com mais RAM consumindo
user-list -f google          # filtra por "google" (pacote/usuário/processo)
user-list --sort mem         # ordena por memória (mais pesados primeiro)
user-list --json             # saída JSON para scripts
user-list --help
```

## Filtros

| Flag | O quê faz |
|---|---|
| `-3`, `--user-apps` | só UIDs de apps instalados por você (não sistema) |
| `-s`, `--system-apps` | só UIDs de sistema (root, system, radio, etc.) |
| `-d`, `--disabled` | só UIDs que têm pelo menos um pacote desativado |
| `-r`, `--running` | só quem tem processos rodando agora |
| `-f TEXTO`, `--filter TEXTO` | filtra por usuário, pacote ou processo (case-insensitive) |
| `--top N` | mostra só os N primeiros do resultado |
| `--sort {uid,name,mem,procs}` | ordenação (padrão: `uid`) |
| `--json` | saída JSON |

Filtros combinam: `user-list -3 -r --sort mem --top 10` = "meus apps que estão
rodando agora, top 10 por RAM".

## Ordenação

| Valor | O quê |
|---|---|
| `uid` | por UID numérico (padrão) |
| `name` | pelo primeiro pacote ou nome do usuário |
| `mem` | por RSS total (mais RAM primeiro) |
| `procs` | por número de processos (mais processos primeiro) |

## A tabela

```text
👥 Usuários do Android — Unisoc Lab
┌──────────┬──────┬──────────────────────────────────┬──────┬───────┐
│ Usuário  │ UID  │ Pacote                           │ Proc │ RAM   │
├──────────┼──────┼──────────────────────────────────┼──────┼───────┤
│ 🤖 root  │    0 │ (sem pacote)                     │   18 │ 142 MB│
│ 🤖 system│ 1000 │ android +12                      │   54 │ 380 MB│
│ 📱 u0_a123│ 10123│ com.google.android.youtube       │    3 │  72 MB│
│ 📱 u0_a87 │ 10087│ com.termux                       │    2 │  18 MB│
└──────────┴──────┴──────────────────────────────────┴──────┴───────┘

42 UIDs  •  18 de apps seus  •  6 de sistema  •  3 desativado(s)  •  12 rodando (612 MB)
🤖 sistema  📱 app instalado  ✖ todos os pacotes desativados  +N = outros pacotes no mesmo UID
```

Símbolos:

- 🤖 sistema, 📱 app instalado
- ✖ ao lado do pacote = todos os pacotes do UID estão desativados
- `+N` = o UID tem N outros pacotes além do primeiro mostrado

A RAM usa cores: verde < 150 MB, amarelo 150–400 MB, vermelho > 400 MB.

## `--json`

Saída estruturada para scripts de monitoramento:

```json
{
  "method": "su",
  "count": 12,
  "users": [
    {
      "uid": 10123,
      "user": "u0_a123",
      "pkgs": ["com.google.android.youtube"],
      "system": false,
      "disabled": 0,
      "procs": 3,
      "rss_kb": 73728,
      "top_proc": "com.google.android.youtube"
    }
  ]
}
```

`method` pode ser `su`, `sudo` ou `sem root`. Com `sem root`:

- alguns pacotes de outros apps ficam invisíveis (Android esconde);
- os processos são parcialmente visíveis;
- o `rss_kb` pode estar incompleto.

## UIDs fixos do Android (AID)

O `user-list` conhece os UIDs reservados do AOSP:

| UID | Nome | O quê |
|---|---|---|
| `0` | `root` | superusuário |
| `1000` | `system` | system server |
| `1001` | `radio` | telephony |
| `1002` | `bluetooth` | bluetooth |
| `1004` | `input` | input devices |
| `1005` | `audio` | audio |
| `1006` | `camera` | câmera |
| `1010` | `wifi` | wifi |
| `1013` | `media` | media |
| `1019` | `drm` | DRM |
| `1021` | `gps` | GPS |
| `2000` | `shell` | shell (ADB/Termux sem root) |
| `10000+` | `u0_aN` | apps instalados (N = UID − 10000) |

A tabela completa está no código-fonte (`AID_NAMES`). Para humanos, o Termux sem
root roda como `u0_a87` (ou similar) — não confunda com `shell` (2000).

## Por que isso é útil

- **encontrar vazamentos de RAM**: `user-list -3 --sort mem --top 10` mostra
  quais dos seus apps estão comendo mais;
- **confirmar que o debloat funcionou**: `user-list -d` deve listar os apps
  desativados pelo `appctl`;
- **descobrir apps zumbis**: `user-list -r -f <pacote>` confirma se um app que
  você pensou ter desativado ainda tem processo rodando;
- **monitorar consumo**: `user-list --json` em script Prometheus/node_exporter.

## Códigos de saída

| Código | Significado |
|---|---|
| `0` | OK (mesmo que o filtro não tenha retornado nada) |
| `1` | não conseguiu coletar dados (sem root e nem `pm` direto funcionou) |
| `64` | uso inválido |

## Veja também

- [appctl](appctl.md) — desativar/reativar apps que apareceram no `user-list`.
- [Automação](../automacao.md) — exportar `user-list --json` para um endpoint.
- [Glossário](../glossario.md) — UID, AID, RSS, PackageManager.
