# Changelog

Formato: [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/). Versões seguem as tags do repositório.

## [Não lançado]

- Velocidade: `battery` e `createswap` tentam `su -c` (rápido) antes do `sudo` (wrapper lento, ~2,5 s por chamada). `battery -j` caiu de ~8 s para ~1 s no aparelho de teste.
- Velocidade: `battery` (`--json`, `--debug`, `--help`, `--version`), `appctl`, `createswap` e `user-list` (`--help`, `--version`) deixam de carregar o `rich` quando não há tabela para desenhar.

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
