# Changelog

Formato: [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/). Versões seguem as tags do repositório.

## [Beta] - em teste (próxima versão)

### `appctl`: catálogos próprios
- Catálogos JSON em `~/.appctl/catalogs/` acrescentam pacotes, categorias e perfis; `risk: "blocked"` protege um app. Novas opções: `--catalogs`, `--catalog`, `--catalog-check/add/remove/scan` e `--info`.
- Dependências entre apps (`needs`) e desativar o último launcher geram aviso antes de aplicar.
- Catálogo e perfis Xiaomi (beta, ainda não aplicados num aparelho real); riscos revistos e bibliotecas que causam bootloop bloqueadas.
- Correções: ordem dos backups no mesmo segundo, tempo limite em lotes grandes, gravação atômica, lista de pacotes do usuário 0 e ações conflitantes na linha de comando.

### Idiomas

- Espanhol no README, na documentação e no site (o CLI segue em português e inglês).

Já está no `master`, ainda sem tag nem release.

### Aparelhos testados (suíte 140/140 em cada um)
- Galaxy A03 Core (Android 13 Go, Magisk): aparelho de referência.
- Redmi Note 12 4G (MIUI 14, Android 13, **KernelSU**): novo. `battery`, `screen-state`, `user-list`, `touch-ctl`, `createswap` e hook de boot confirmados.
- Galaxy J7 Prime (Havoc OS, Android 8.1, Magisk): `appctl --list`, `battery`, tela, touch, usuários e `hl-env` conferidos. O kernel não tem ZRAM.

### Novidades no `createswap`
- Painel com resumo no topo, swap total, seção "Restauração no boot" e alertas por gravidade.
- `--no-apply`: só instala o hook, para o próximo boot.
- O hook espera o Termux ficar acessível (até 10 minutos) após o primeiro desbloqueio; confirmado num reinício real.
- O hook do local antigo do KernelSU, que nunca rodava, é removido.

### Correções
- **`createswap`**: em kernels com ZRAM writeback (Samsung e "extensões de memória"), não reseta mais o ZRAM. No A03 Core o reset travava o kernel. Só prioridade, swapfile e swappiness são ajustados; `--force-zram-reset` ignora a proteção.
- **`createswap`**: o hook de boot se desliga sozinho se o aparelho reiniciar enquanto ele roda (reinstale o hook para ter a proteção).
- `createswap`: o swappiness volta ao valor anterior se um passo seguinte falhar.
- `createswap --install-boot --no-apply` valida tamanhos e algoritmo antes de gravar o hook.
- `touch-ctl`: o daemon não gira mais a ~90% de CPU quando um teclado monitorado some, e acorda menos.
- `hl-env`: Havoc OS em aparelho Samsung deixa de aparecer como One UI.
- `hl-diag`: mensagem correta quando já está como root.

### Desempenho
- `battery` e `createswap` usam `su -c` antes do `sudo`; `battery -j` caiu de ~8 s para ~1 s.
- `--help` e `--version` não carregam mais o `rich` sem necessidade.

### Testes e documentação
- Testes do `createswap` (estado do boot, hook e `--no-apply`).
- Docs, README e site citam KernelSU, os três aparelhos e MIUI 14; corrigidos o caminho do hook (`service.d/99-createswap.sh`) e a opção `--zram-algo`.

## [1.2.1] - 2026-12-18

- `--version` (e `-V`) em todas as ferramentas: `appctl`, `battery`, `createswap`, `fk-ctl`, `hl-diag`, `hl-env`, `touch-ctl` e `user-list` passam a responder, como `labpulse`, `screen-state` e `screen-toggle` já faziam.
- Testes: a suíte confere o `--version` das 11 ferramentas.
- Correção: `battery` quebrava no Python 3.9 (anotações `int | None` só existem a partir do 3.10); agora roda também no 3.9.
- CI: instala o `rich` (dependência do pacote) antes dos testes.
- Docs: página de ferramentas e verificação pós-instalação explicam o `--version`.

## [1.2.0] - 2026-12-16

### screen-state 2.0
- `--wait-on` / `--wait-off` (com `-t` e `-n`): esperam a tela mudar; saem 0 ao chegar e 3 se estourar o tempo.
- `--watch`: mostra cada mudança de estado com a hora e a duração do estado anterior.
- `--plain` (só `on`/`off`) e `--version`.
- `--all` e `--json` ganharam janela em foco, orientação, bateria, na tomada e há quanto tempo está no estado atual.
- Correção: a linha "Bloqueio com senha/PIN" do `--all` nunca aparecia (o filtro do `dumpsys window policy` descartava `secure=`).

### screen-toggle 2.0
- `--unlock`: liga e tira a tela de bloqueio quando não há PIN, senha nem padrão (sai 4 se houver).
- `--for SEG`: liga e apaga de novo depois de SEG segundos.
- `--brightness N|auto|min|max` e `--timeout SEG|never`.
- `--dry-run`, `--json`, `--wait SEG` e `--version`.

### Projeto
- `tests/run.sh`: mais de 110 testes das duas ferramentas contra um Android falso, sem aparelho e sem root.
- Novo workflow de CI (`.github/workflows/ci.yml`): sintaxe, ShellCheck, pyflakes e testes em Python 3.9 e 3.13.
- Limpeza de avisos de lint (importações e variáveis sem uso em `labpulse`, `user-list`, `touch-ctl`, `hl-diag`).

## [1.1.0]
- Detector de ambiente (`hl-env`), `fk-ctl` com build, doctor e kill switch, libfk 2.0.1, `hl-diag`, `labpulse` com telemetria no Discord, instalador 2.0.2.

## [1.0.0]
- Primeira versão pública: `appctl`, `createswap`, `battery`, `touch-ctl`, `screen-state`, `screen-toggle`.
