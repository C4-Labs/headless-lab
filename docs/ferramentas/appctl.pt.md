# appctl

Central de apps e interface. TUI (interface textual) para desativar e reativar
apps em lote, aplicar perfis, fazer backups automáticos e reparar componentes da
interface do Android (SystemUI, launcher, teclado, barra de navegação).

!!! info "Requer root"
    Todas as operações usam `pm disable-user` / `pm enable`, que exigem root via
    `su -c` (Magisk) ou `sudo`.

<div markdown="1" style="text-align:center">
![Lista de apps no appctl](../img/appctl-apps.png){ width="70%" }
</div>

<div markdown="1" style="text-align:center">
![demo](../img/appctl-demo.gif){ width="70%" }
</div>

*Capturas reais do aparelho.*

## Uso básico

```bash
appctl                  # abre a TUI (setas: ↑↓ move, → marca, - aplica)
appctl --list           # catálogo e estado de cada app
appctl --profiles       # perfis disponíveis
appctl --repair         # diagnostica e corrige SystemUI, launcher, teclado...
appctl --disable youtube        # desativa por trecho do nome (se único)
appctl --restore last           # desfaz o último lote
```

## A TUI

A interface tem **5 abas**, trocadas com `TAB`:

| Aba | O quê |
|---|---|
| **1 Apps** | Lista de apps por categoria (Facebook, Google, Samsung, terceiros, interface, teclado, sistema e as do catálogo ampliado), marcados com `→` e aplicados com `-` |
| **2 Perfis** | Aplica um perfil de uma vez (`servidor`, `servidor-seguro`, `minimo`, etc.) |
| **3 Reparar** | Diagnóstico e correção de SystemUI, launcher, teclado, barra de navegação, wallpaper |
| **4 Backups** | Lista de snapshots em `~/.appctl/snapshots` e botão de restaurar |
| **5 Lab** | Informações sobre o aparelho (modelo, Android, kernel) e atalhos |

### Atalhos de teclado

| Tecla | Ação |
|---|---|
| `↑` `↓` | Move o cursor |
| `→` | Marca/desmarca o app sob o cursor |
| `-` | Aplica o lote marcado |
| `/` | Busca por nome |
| `TAB` | Troca de aba |
| `HOME` `END` | Vai ao topo / fundo da lista |
| `PGUP` `PGDN` | Página acima / abaixo |
| `?` | Ajuda contextual |
| `ESC` | Sai |

> O Termux tem estas teclas extras na barra superior — não é preciso instalar
> nada. Em um teclado físico, funcionam igual.

## Perfis

| Perfil | O quê faz | Quando usar |
|---|---|---|
| `servidor` | **Perigoso:** todas as categorias de apps, **inclusive launcher e teclado** (menos a SystemUI). É o antigo *ultra-debloat* | Só se você sabe o que faz. Sem outro teclado ativo, o plano é recusado |
| `servidor-seguro` | :material-star:{ .mdx-heart } **recomendado** — debloat + perfil conservador | Uso geral como servidor SSH |
| `minimo` | Headless puro: debloat + **SystemUI desligada** | Aparelho 100% remoto, acesso só por SSH |
| `leve` | Só a lista do antigo `desativar-apps` (Facebook e alguns apps Samsung) | Dia a dia com interface |
| `restaurar-leve` | Desfaz o `leve` | Voltar ao normal |
| `restaurar-interface` | Volta SystemUI, launcher, wallpaper, teclado | Recuperar de um `minimo` |
| `restaurar-tudo` | Reativa tudo que foi desativado por perfis | Reset completo |
| `extras-seguros` | Só o que o catálogo ampliado marca como **seguro** (AOSP, telefonia, Samsung/Google sistema, ROM) | Limpeza extra, depois do `servidor-seguro` |
| `restaurar-extras` | Desfaz o `extras-seguros` | Voltar ao normal |

```bash
appctl --profile servidor-seguro -n   # só mostra o que seria feito
appctl --profile servidor-seguro      # aplica (pede confirmação)
appctl --profile minimo               # pede confirmação EXTRA (perigoso)
appctl --profile ui                   # atalho para restaurar-interface
```

### Pacotes bloqueados

O `appctl` **nunca desativa** pacotes críticos, entre eles:

- o framework (`android`), Configurações, shell, telefonia e Bluetooth;
- Termux (`com.termux*`) e Magisk;
- instalador de pacotes, controle de permissões, WebView e pilha de rede;
- Google Play Services e Services Framework;
- provedores de dados (`com.android.providers.*`), sobreposições e Knox.

Um plano que tente desativar um deles é recusado. Também é recusado o plano que
deixaria o aparelho **sem nenhum teclado ativo**. Launcher e SystemUI **podem**
ser desativados, mas são marcados como **perigo** e pedem confirmação extra.

!!! note "Acesso root e erros"
    O `appctl` testa o root uma vez (`id -u`) e roda cada ação **uma só vez**. Se o
    script falhar ou for encerrado, a mensagem diz "Falhou como root" (e não "Sem
    root"). Reiniciar a SystemUI usa `pidof`/`kill`, nunca `pkill -f`, que matava o
    próprio comando (`su: código -15`).

## Reparo (`--repair`)

Diagnóstico e correção de componentes da interface do Android:

- **SystemUI** (barra de status, notificações, barra de navegação, wallpaper)
- **Google Play Services** (push notifications)
- **Launcher** (tela inicial)
- **Teclado** (IME)
- **Botões de navegação** (gestural ou 3-botão)
- **Wallpaper**

Cada item recebe um dos estados: `✔ ok`, `⚠ corrigível`, `✖ quebrado`. O
`--repair` reativa o que estiver desativado e tenta reiniciar o processo
(`am restart` do SystemUI sem reiniciar o aparelho).

```bash
appctl --repair           # diagnóstico + correção interativa
appctl --repair -y        # corrige sem perguntar
```

## Backups e restauração

Antes de cada lote de mudanças (perfis, `--disable`, `--enable`, `--repair`), o
`appctl` grava um backup em `~/.appctl/snapshots/<data-hora>.json` com:

- a lista dos pacotes que estavam desativados;
- o rótulo do lote e as mudanças que ele fez.

São mantidos os 40 mais recentes.

```bash
appctl --backups             # lista os backups
appctl --restore last        # desfaz o último lote
appctl --restore <id>        # volta ao estado de um backup específico
```

## `--disable` por nome

```bash
appctl --disable youtube            # único match: desativa
appctl --disable maps -n            # mostra o que mudaria (não aplica)
appctl --disable "google.android"   # múltiplos matches: aborta e lista
```

Se o trecho combinar com mais de um pacote, o `appctl` lista as opções e pede
para refinar. Pacotes bloqueados são recusados mesmo com match exato.

## Catálogo ampliado

Além das categorias dos perfis antigos, o catálogo classifica cerca de **250 pacotes de
sistema** do A03 Core (Android 13 Go, One UI Core) e de ROMs AOSP/Lineage/Havoc
(Galaxy J7 Prime, Android 8.1) em quatro níveis:

| Risco | Significado |
|---|---|
| **seguro** | opcional; desativar não afeta boot, rede, ligações nem instalação de apps |
| **cuidado** | tem uma função que você pode usar (SMS, câmera, alertas, MTP...) |
| **perigo** | pode quebrar interface, rede, telefonia ou instalação (pede confirmação extra) |
| **bloqueado** | o `appctl` nunca mexe (framework, Settings, telefonia, Magisk, Termux, provedores, overlays) |

As categorias novas (Android, Telefonia/SIM, Serviços, Samsung/Google sistema, ROM,
Temas, Instalados por você) **não entram nos perfis antigos**; só o perfil
`extras-seguros` usa, e apenas os itens "seguro". Pacotes ainda sem classificação
aparecem como `?` em "Outros" (a função de alguns nomes Samsung não foi confirmada: eles
ficam como cuidado, com a nota "função não confirmada"). Para listar o que falta no seu aparelho:

```bash
appctl --list --all --filter "" | grep ' ?'
appctl --list --all --json > ~/apps.json     # catálogo + estado, para anexar a um relato
```

## Catálogos próprios

Além do catálogo embutido, o `appctl` lê arquivos JSON de `~/.appctl/catalogs/` (ou de
`--catalog ARQ`, só naquela execução). Eles acrescentam pacotes, categorias e perfis. Perfis
seus aparecem com ★ na aba **Perfis**.

```bash
appctl --catalog-scan > meu.json    # modelo com os apps sem catálogo
appctl --catalog-check meu.json     # valida
appctl --catalog-add meu.json       # instala
appctl --catalogs                   # lista
appctl --info org.videolan.vlc      # o que se sabe de um app
appctl --profile meu-servidor -n     # simula o seu perfil
appctl --catalog-remove meu         # remove
```

```json
{
  "schema": 1,
  "name": "Meu servidor",
  "categories": { "Midia": { "pt": "Mídia", "en": "Media" } },
  "packages": {
    "com.anydesk.anydeskandroid": { "risk": "blocked" },
    "org.videolan.vlc": { "category": "Midia", "risk": "safe", "desc": "VLC" }
  },
  "profiles": {
    "meu-servidor": {
      "title": "Meu servidor",
      "action": "off",
      "profiles": ["servidor-seguro"],
      "categories": ["Midia"],
      "exclude": ["com.google.android.gm"]
    }
  }
}
```

| Campo | Valores |
|---|---|
| `risk` (pacote) | `safe`, `caution`, `danger`, `blocked` (protege: o `appctl` não desativa) |
| `needs` | pacotes de que o app precisa; o plano avisa antes de desativá-los |
| `action` (perfil) | `off` ou `on` |
| `profiles`, `categories`, `packages`, `exclude` | o que entra e sai do perfil |
| `risk` (perfil) | riscos aceitos ao escolher por categoria (padrão: `safe` em `off`) |

Travas:

- um catálogo só **aumenta** o risco; nada bloqueado é desbloqueado;
- se algum catálogo tiver erro, nada é desativado até você corrigir (as proteções dele poderiam
  estar faltando). Reativar continua funcionando;
- desativar a última tela inicial (launcher) passa a ser tratado como perigoso.

## Estado dos apps (`--list`)

Mostra o catálogo em tabela, com o estado de cada pacote instalado:

```bash
appctl --list                      # só o que está no catálogo
appctl --list --all                # inclui pacotes fora do catálogo
appctl --list --filter google      # filtra por nome ou descrição
appctl --list --json               # saída para scripts
```

Símbolos: `●` ativo, `○` desativado. A coluna de risco diz `seguro`, `cuidado`,
`PERIGO` ou `bloqueado`.

## Arquivos e diretórios

| Caminho | O quê |
|---|---|
| `~/.appctl/snapshots/*.json` | Backups automáticos (a pasta muda com `APPCTL_HOME`) |

## Segurança

- **Nunca desinstala** — só `pm disable-user` (reversível com `pm enable`).
- **Mostra o plano antes de aplicar** e pede confirmação; confirmação extra para
  itens marcados como "perigo" (launcher, SystemUI, teclado).
- **Recusa** planos que deixariam o aparelho sem teclado ou que desativariam pacotes bloqueados.
- **Backups sempre** antes de aplicar.

## Veja também

- [Segurança](../seguranca.md) — racional completo de reversibilidade.
- [Troubleshooting](../troubleshooting.md) — o que fazer se a interface sumir.
- [Automação](../automacao.md) — aplicar perfis via SSH em lote.
