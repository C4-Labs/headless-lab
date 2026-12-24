# Segurança

O Headless Lab mexe em coisas delicadas — apps de sistema, memória, boot,
dispositivos de input. Esta página explica o racional por trás de cada decisão
de segurança e como o toolkit minimiza o risco de brick/bootloop.

## Os três princípios

### 1. Mostrar antes de mexer

Toda operação que muda estado do aparelho **primeiro mostra o plano** e pede
confirmação. Não há "ação surpresa".

| Ferramenta | Como mostra |
|---|---|
| `appctl` | Tabela com `→OFF` ao lado de cada pacote marcado; pergunta `s/N` |
| `appctl --disable` | Lista os matches; se mais de um, aborta e pede para refinar |
| `createswap` | `--dry-run` / `-n` mostra o painel "depois" sem aplicar |
| `touch-ctl` | `test S` desativa por tempo e volta sozinho; `-v` mostra tudo antes de mexer |
| `screen-toggle` | Mostra "Tela ligada → enviando SLEEP (223)..." |

### 2. Sempre dar um jeito de voltar atrás

| Ferramenta | Mecanismo de reversão |
|---|---|
| `appctl` | Snapshot JSON em `~/.appctl/snapshots` antes de cada lote; `--restore last` |
| `createswap` | Rollback automático: se o passo N+1 falhar, desfaz o passo N |
| `touch-ctl` | o touch volta sozinho se o daemon cair; Vol+ e Vol- por 3 s ou `touch-ctl.disable` soltam o touch |
| `screen-toggle` | Idempotente — relê o estado e confirma |
| Perfis do `appctl` | Cada perfil tem contraparte (`restaurar-leve`, `restaurar-tudo`, `ui`) |

### 3. Nunca travar o boot

O único componente que toca no boot é o hook do `createswap` (`--install-boot`).
Ele foi escrito para ser **à prova de bootloop**:

- espera `sys.boot_completed` antes de agir;
- registra erros em `/data/local/tmp/createswap-boot.log`;
- **sempre termina com `exit 0`** — mesmo se tudo falhar, o boot segue;
- tem duas chaves de desligamento: `createswap --uninstall-boot` (remove o hook)
  e `touch /data/local/tmp/createswap.disable` (flag que o hook respeita).

Nenhuma outra ferramenta instala algo no boot sem você pedir explicitamente.

## O que o toolkit NÃO faz

### Nada é desinstalado

`appctl` usa `pm disable-user` e `pm enable` — o pacote continua instalado,
apenas invisível/inativo para o usuário (UID 0). Você pode reativar a qualquer
momento, sem reinstalar nada.

### Sem segredos no código

Nenhuma das 9 ferramentas lê, grava ou envia:

- senhas, tokens, chaves SSH;
- IMEI, número de série, MAC;
- IP (interno ou público), nome da rede Wi-Fi;
- contatos, SMS, fotos, histórico de chamadas.

O `.gitignore` do projeto também bloqueia explicitamente `.env`, `*.pem`,
`*.key`, `id_rsa*`, `authorized_keys`, `tokens.sqlite`, etc.

### Sem rede

As ferramentas são **100% locais**. Nenhum script faz HTTP, gRPC, MQTT ou
qualquer outra chamada de rede. Você pode rodar com o Wi-Fi desligado.

### Sem telemetry

Não há analytics, "phone home" ou relatórios de erro automáticos. O que acontece
no seu aparelho fica no seu aparelho.

## Pacotes bloqueados

O `appctl` recusa desativar:

| Pacote | Por quê |
|---|---|
| `com.android.settings` | Sem Configurações você não consegue reativar nada pela GUI |
| `com.topjohnwu.magisk` | Sem Magisk você perde root e as ferramentas param de funcionar |
| `com.termux` | Sem Termux você perde acesso shell |
| `android`, telefonia, Bluetooth, instalador, permissões, WebView, pilha de rede | Partes básicas do sistema |
| Google Play Services e Services Framework | Apps e notificações dependem deles |
| `com.android.providers.*`, sobreposições e Knox | Dados e configuração do sistema |

Um plano que tente desativar um deles é recusado, assim como o que deixaria o
aparelho sem nenhum teclado ativo. Launcher e SystemUI podem ser desativados,
mas pedem confirmação extra.

## Root: como é concedido

As ferramentas tentam root nesta ordem:

1. **direto** se já for root (`id -u == 0`);
2. **`su -c`** (Magisk ou KernelSU — na grande maioria dos casos);
3. **`sudo`** (fallback, raro no Android).

O app de root controla quem pode usar `su`. No **Magisk**, ele pede permissão na
primeira vez que cada ferramenta chama `su`, e você concede em **Magisk → Superuser → Termux → Allow**.
No **KernelSU**, libere o Termux antes, em **KernelSU Manager → Superusuário**. Se faltar a
permissão, a ferramenta imprime o motivo exato e a dica certa para o seu root:

```text
[-] não consegui rodar 'dumpsys power' como root (su: negado; sudo: não encontrado).
    Abra o Magisk > Superuser e conceda acesso ao Termux.
```

No KernelSU, a dica seria: `Abra o KernelSU Manager > Superusuário e libere o Termux.`

### Dica: autorize com timeout longo

No Magisk → Superuser → Termux → config, defina o timeout para **indefinido** ou
**10 minutos** em vez de "perguntar sempre". Assim, scripts `cron` e SSH não
ficam pendurados esperando toque na tela.

## Recomendações antes de testar

!!! danger "Antes de qualquer mudança"
    1. **Tenha acesso SSH funcionando** — é sua rede de segurança.
    2. **Tenha ADB habilitado** e um PC com `adb` instalado por perto.
    3. **Faça backup** dos dados importantes ( fotos, contatos, arquivos ).
    4. **Teste com `--dry-run` / `-n`** antes de aplicar qualquer coisa.
    5. **Anotações**: registre o que você desativou e quando, para reverter rápido.

## O que fazer se algo der errado

Veja [Troubleshooting](troubleshooting.md) para um passo a passo por sintoma
(bootloop, touch não responde, swap não ativa, SystemUI sumiu, etc.).

## Aviso legal

- Software fornecido "como está", sem garantias (veja a [licença MIT](https://github.com/C4-Labs/headless-lab/blob/main/LICENSE)).
- Você é responsável por backups e por ter meios de recuperação (recovery, ADB,
  SSH) antes de usar.
- O projeto **não é afiliado nem endossado** por Samsung, Xiaomi, Google, Unisoc, Termux,
  Magisk ou KernelSU. As marcas pertencem aos seus donos.
