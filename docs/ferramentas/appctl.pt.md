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
| **1 Apps** | Lista de apps por categoria (Facebook, Google, Samsung, Unisoc, sistema), marcados com `→` e aplicados com `-` |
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
| `servidor` | Debloat leve, mantém SystemUI | Servidor com acesso ocasional pela tela |
| `servidor-seguro` | :material-star:{ .mdx-heart } **recomendado** — debloat + perfil conservador | Uso geral como servidor SSH |
| `minimo` | Headless puro: debloat + **SystemUI desligada** | Aparelho 100% remoto, acesso só por SSH |
| `leve` | Só desativa apps pesados (Chrome, Maps, YouTube...) | Dia a dia com interface |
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

O `appctl` **recusa** desativar pacotes críticos:

- `com.android.settings` (Configurações)
- `com.topjohnwu.magisk` (Magisk)
- `com.termux` (Termux)
- provedores de teclado (`com.android.inputmethod.*`)
- provedores de launcher ativos
- Contact/Phone/Dialer em modo não-headless

Se um perfil tentar mexer nesses, a operação é abortada com a lista do que foi
bloqueado. Você também não consegue aplicar um plano que deixe o aparelho **sem
teclado** — proteção para que AnyDesk/ADB continuem funcionando.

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
appctl --repair --all     # corrige tudo que estiver marcado
```

## Backups e restauração

Antes de cada lote de mudanças (perfis, `--disable`, `--repair`), o `appctl`
grava um snapshot em `~/.appctl/snapshots/<timestamp>.json` com:

- lista de pacotes e estado anterior (`enabled` / `disabled`);
- versão do `pm` e do Android;
- comando que gerou o snapshot.

```bash
appctl --restore last        # desfaz o último lote
appctl --restore list        # lista snapshots disponíveis
appctl --restore <id>        # restaura um snapshot específico
```

## `--disable` por nome

```bash
appctl --disable youtube            # único match: desativa
appctl --disable maps -n            # mostra o que mudaria (não aplica)
appctl --disable "google.android"   # múltiplos matches: aborta e lista
```

Se o trecho combiver com mais de um pacote, o `appctl` lista as opções e pede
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

## Estado dos apps (`--list`)

Imprime o catálogo completo em formato tabela:

```text
[+] Facebook  0/2 desativados
[-] Google  3/8 desativados  2 marcados
  ● com.android.chrome                              seguro
  ○ →OFF com.android.vending                       cuidado
  ● com.google.android.apps.docs                    seguro
  ○ →OFF com.google.android.apps.maps               seguro
```

Símbolos: `●` ativo, `○` desativado, `→OFF` marcado para desativar, `-` risco
marcado como cuidado, `+` risco seguro.

## Arquivos e diretórios

| Caminho | O quê |
|---|---|
| `~/.appctl/snapshots/*.json` | Backups automáticos |
| `~/.appctl/catalog.json` | Catálogo de apps reconhecidos (Samsung/Google Go) |
| `~/.appctl/state.json` | Estado atual (cache) |

## Segurança

- **Nunca desinstala** — só `pm disable-user` (reversível com `pm enable`).
- **Mostra o plano antes de aplicar** e pede confirmação; confirmação extra para
  itens marcados como "cuidado" (Play Store, Play Services, etc.).
- **Recusa planos perigosos** — sem teclado, sem launcher, com pacotes bloqueados.
- **Backups sempre** antes de aplicar.

## Veja também

- [Segurança](../seguranca.md) — racional completo de reversibilidade.
- [Troubleshooting](../troubleshooting.md) — o que fazer se a interface sumir.
- [Automação](../automacao.md) — aplicar perfis via SSH em lote.
