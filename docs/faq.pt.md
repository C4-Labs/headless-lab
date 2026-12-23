# FAQ

Perguntas frequentes. Se a sua não está aqui, abra uma
[issue](https://github.com/C4-Labs/headless-lab/issues).

## Funciona sem root?

**Não para a maioria das coisas.** As ferramentas mexem em `pm`, `dumpsys`,
`input keyevent`, `mknod` e `sysfs` — tudo que exige root.

Exceções:

- `battery` funciona parcialmente sem root (mostra nível, temperatura, tensão,
  mas não corrente/ciclos);
- `user-list` funciona parcialmente (lista apps do próprio Termux, alguns
  pacotes visíveis, mas não todos os processos);
- `appctl --list` lê só o que o Termux sem root vê (lista curta).

Se você não tem root, o Headless Lab não vai te ajudar.

## Funciona em qualquer Android?

**Provavelmente**, se for Android 10+ com root (Magisk ou KernelSU). Já foi validado num Galaxy A03 Core (Android 13 Go, Magisk) e num Redmi Note 12 (MIUI 14, Android 13, KernelSU); veja [Aparelhos](dispositivos.md). Mas:

- o **catálogo de apps do `appctl`** é específico de Samsung/Google Go — em
  outras marcas (a MIUI da Xiaomi ainda não está catalogada), a maioria dos pacotes listados não existe;
- o **nome do touchscreen** (`touchpanel`) pode mudar — use `--name` ou
  `TOUCH_NAME`;
- **Android 14+** pode ter mudanças em `pm disable-user` para alguns pacotes
  críticos;
- **Android 12+** com PHA-AS (Play Health Auto-Protect) pode reativar apps que
  você desativou, em alguns casos.

Relatos de outros aparelhos são bem-vindos nas issues.

## Posso usar de verdade como servidor 24/7?

**Sim**, é o caso de uso principal. O autor mantém um Galaxy A03 Core como
servidor SSH 24/7 há meses com:

- `appctl --profile servidor-seguro` aplicado;
- `createswap --setup-zram 1G --install-boot` no boot;
- `touch-ctl off` (tela trincada);
- `sshd` do Termux;
- cron job de `battery --json` para alerta.

Bateria envelhece mais rápido em uso 24/7 conectado ao carregador — considere
um limite de carga (alguns aparelhos suportam via `dumpsys battery setlevel`
com root, mas é invasivo).

## Vou perder dados?

**Não** se você seguir as regras:

- `appctl` nunca desinstala — só `pm disable-user` (reversível).
- `createswap` escreve em `/data/swapfile` (arquivo novo, não sobrescreve nada).
- `touch-ctl` mexe em `/dev/input/eventN` (nó de dispositivo, não em dados).

A única operação que apaga algo é o `createswap --clear`, que remove o swapfile
(que você criou) — não toca em nada seu.

Mesmo assim: **faça backup** dos seus dados antes de testar.

## Como desinstalo completamente?

```bash
cd ~/headless-lab && ./install.sh --uninstall     # remove symlinks
createswap --clear all                             # remove swap/ZRAM
createswap --uninstall-boot                        # remove o hook de boot
rm -rf ~/.appctl                                    # remove snapshots
rm -f /data/local/tmp/touch-ctl.state
rm -f /data/local/tmp/createswap*.disable /data/local/tmp/createswap-boot.log
rm -rf ~/headless-lab                              # remove o clone
```

Apps desativados pelo `appctl` continuam desativados — rode `appctl --profile
restaurar-tudo` antes para reativar tudo, ou reative manualmente com `pm enable`.

## Qual tamanho de ZRAM eu uso?

Para 2 GB de RAM (o caso mais comum): **1 GB (50%)**.

Regra geral:

- 1 GB RAM → 50% (512 MB) ZRAM + 1 GB swapfile;
- 2 GB RAM → 50% (1 GB) ZRAM + 1–2 GB swapfile;
- 3 GB RAM → 33% (1 GB) ZRAM, swapfile opcional;
- 4+ GB RAM → 25% ZRAM, sem swapfile.

ZRAM maior que 50% da RAM pode piorar performance — você gasta RAM guardando
as páginas comprimidas e CPU comprimindo/descomprimindo.

## lz4 ou zstd?

- **lz4** — mais rápido, compressão ~2.5x. **Recomendado para ARM 32 bits e
  aparelhos modestos.**
- **zstd** — compressão ~3.0x–3.5x mas usa mais CPU. Vale a pena se você tem
  CPU sobrando (Snapdragon 6xx+ em 64 bits).

Teste com ambos:

```bash
createswap --setup-zram 1G --zram-algo lz4
createswap --status
# depois
createswap --clear zram
createswap --setup-zram 1G --zram-algo zstd
createswap --status
# compare "Dados → comprim." e "RAM consumida"
```

## Funciona com KernelSU? E em Xiaomi (MIUI)?

**Sim.** As ferramentas só precisam de `su`, e o KernelSU entrega isso. Foi confirmado num **Redmi Note 12 com MIUI 14 (Android 13) e KernelSU**: a suíte de testes passou 140/140 no aparelho e as ferramentas rodaram nele. Libere o Termux em **KernelSU Manager → Superusuário** e teste com `su -c id`.

O hook de boot do `createswap` foi confirmado num reinício real. Ressalva: o catálogo do `appctl` ainda não conhece os apps da MIUI. Detalhes em [Aparelhos](dispositivos.md).

## O swap não voltou depois de reiniciar. E agora?

Leia o log do hook: `su -c 'tail -20 /data/local/tmp/createswap-boot.log'`. Se aparecer "sistema não pronto ou arquivos ausentes", o Termux ainda estava bloqueado quando o hook rodou: com a criptografia do Android, os dados do Termux só abrem depois do primeiro desbloqueio. O hook atual espera até 10 minutos por isso. Atualize o repositório, rode `createswap --install-boot` de novo e confira com `cat /proc/swaps`.

## O app de root (Magisk ou KernelSU) pode negar root às ferramentas?

**Sim.** No **Magisk**, na primeira vez que cada ferramenta chama `su`, ele pede permissão na
tela. Se você não estiver olhando (ou se o cron rodar e a tela estiver
apagada), pode pendurar.

Solução no Magisk: em **Magisk → Superuser → Termux → config**, defina o timeout para
**10 minutes** ou **forever**, e marque **Allow** (não Ask). A partir daí,
todas as ferramentas funcionam sem prompt.

No **KernelSU**, libere o Termux de antemão em **KernelSU Manager → Superusuário**; sem essa liberação, `su -c id` falha e as ferramentas dizem "sem root".

## O `appctl --profile minimo` é seguro?

**É reversível**, mas vai deixar o aparelho sem interface visual. Só use se:

- você tem **SSH funcionando** (ou ADB);
- você sabe que vai rodar `appctl --profile ui` ou `appctl --repair --all`
  para voltar.

Sem SSH/ADB, depois de `minimo` você fica sem como acessar o aparelho pela
tela (só por teclado físico OTG/Bluetooth ou reiniciando em recovery).

## Como contribuo?

Issues e PRs são bem-vindos. Antes de abrir um PR:

1. rode `bash -n bin/<seu_script>` para validar sintaxe Bash;
2. rode `python3 -m py_compile bin/<seu_script>` para validar Python;
3. teste com `--dry-run` / `-n` onde aplicável;
4. **não** cole logs/prints com serial, IMEI, MAC, IP, nome da rede ou do
   aparelho — anonimize antes.

Para novos aparelhos: um relato "funciona em X modelo, Android Y, root Z" com
os pacotes do `appctl --list` (anonimizados) já é contribuição valiosa.

## O projeto é afiliado a Samsung/Xiaomi/Google/Magisk/KernelSU/Termux?

**Não.** O Headless Lab é independente. As marcas pertencem aos seus donos. O
autor não é afiliado a nenhuma delas.

## Veja também

- [Segurança](seguranca.md) — detalhes de cada proteção.
- [Troubleshooting](troubleshooting.md) — problemas comuns e correções.
- [Instalação](instalacao.md) — passos detalhados.
