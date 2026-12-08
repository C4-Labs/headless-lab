#!/usr/bin/env bash
# shellcheck disable=SC2154,SC2209
# install.sh - instalador do Headless Lab: detecta o aparelho, instala o que falta,
# cria os comandos e (se você quiser) compila a libfk com teste.
#
# Uso:  ./install.sh [opções]
#   -y, --yes           aceita os padrões seguros, sem perguntas (a libfk NÃO é compilada sem --fklib now)
#   -n, --dry-run       mostra o que faria, sem mudar nada
#   --mode link|copy    link (padrão): os comandos usam esta pasta (git pull atualiza)
#                       copy: copia para $PREFIX/share/headless-lab (pode apagar esta pasta depois)
#   --fklib ask|now|later|skip   o que fazer com a libfk (padrão: ask no terminal, later sem terminal)
#   --no-deps           não instala pacotes (python, rich)
#   --doctor            confere a instalação e o ambiente (não muda nada)
#   --update            git pull (se for um clone) e reinstala com as escolhas anteriores
#   --uninstall         remove os comandos (a libfk: fk-ctl uninstall)
#   --lang pt|en        idioma (ou HL_LANG)
# Env:  INSTALL_BIN=DIR muda o destino dos comandos (padrão: $PREFIX/bin)   SKIP_PIP=1 não instala o 'rich'
#
# Detecta Android/Termux, arquitetura, root (Magisk, KernelSU, APatch), termux-exec e /usr/bin/env.
# Sem /usr/bin/env (todo Android), cada comando é criado chamando o interpretador pelo caminho
# absoluto: funciona em SSH, su, cron e scripts, mesmo sem o termux-exec carregado.

# re-executa com bash se alguém rodou com `sh install.sh`
if [ -z "${BASH_VERSION:-}" ]; then
  command -v bash >/dev/null 2>&1 && exec bash "$0" "$@"
  echo "bash is required (pkg install bash)" >&2; exit 1
fi
set -u

# ---- idioma ------------------------------------------------------------------------------------
LANG_="${HL_LANG:-pt}"; _a=("$@"); set --; _i=0
while [ "$_i" -lt "${#_a[@]}" ]; do
  case "${_a[$_i]}" in
    --lang) _i=$((_i+1)); LANG_="${_a[$_i]:-pt}" ;;
    --lang=*) LANG_="${_a[$_i]#--lang=}" ;;
    *) set -- "$@" "${_a[$_i]}" ;;
  esac
  _i=$((_i+1))
done
case "$LANG_" in en*|EN*) LANG_=en ;; *) LANG_=pt ;; esac
export HL_LANG="$LANG_"
t() { if [ "$LANG_" = en ]; then printf '%s' "$2"; else printf '%s' "$1"; fi; }

HL_INSTALL_VERSION="2.0.2"
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
SRC="$REPO/bin"
MODE=link; ACTION=install; YES=0; DRY=0; FKLIB=auto; DEPS=1; MODE_SET=0
while [ $# -gt 0 ]; do
  case "$1" in
    -y|--yes) YES=1 ;;
    -n|--dry-run) DRY=1 ;;
    --mode) shift; MODE="${1:-link}"; MODE_SET=1 ;;
    --mode=*) MODE="${1#--mode=}"; MODE_SET=1 ;;
    --fklib) shift; FKLIB="${1:-ask}" ;;
    --fklib=*) FKLIB="${1#--fklib=}" ;;
    --no-deps) DEPS=0 ;;
    --doctor|--check) ACTION=doctor ;;
    --update) ACTION=update ;;
    --uninstall) ACTION=uninstall ;;
    -h|--help)
      if [ "$LANG_" = en ]; then cat <<'EOT'
install.sh - Headless Lab installer: detects your device, installs what is missing,
creates the commands and (if you want) builds libfk with a self-test.

Usage:  ./install.sh [options]
  -y, --yes           accept the safe defaults, no questions (libfk is NOT built without --fklib now)
  -n, --dry-run       show what it would do, change nothing
  --mode link|copy    link (default): commands use this folder (git pull updates them)
                      copy: copies to $PREFIX/share/headless-lab (you may delete this folder afterwards)
  --fklib ask|now|later|skip   what to do about libfk (default: ask on a terminal, later without one)
  --no-deps           do not install packages (python, rich)
  --doctor            checks the install and the environment (changes nothing)
  --update            git pull (if a clone) and reinstall with the previous choices
  --uninstall         removes the commands (libfk: fk-ctl uninstall)
  --lang pt|en        language (or HL_LANG)
Env:  INSTALL_BIN=DIR changes the commands' destination (default: $PREFIX/bin)   SKIP_PIP=1 skips 'rich'

It detects Android/Termux, architecture, root (Magisk, KernelSU, APatch), termux-exec and /usr/bin/env.
Without /usr/bin/env (every Android), each command is created calling the interpreter by its
absolute path: it works over SSH, su, cron and scripts, even without termux-exec loaded.
EOT
      else sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'; fi
      exit 0 ;;
    *) echo "$(t "argumento desconhecido: $1 (use -h)" "unknown argument: $1 (use -h)")" >&2; exit 64 ;;
  esac
  shift
done
case "$MODE" in link|copy) ;; *) echo "--mode: link | copy" >&2; exit 64 ;; esac
case "$FKLIB" in auto|ask|now|later|skip) ;; *) echo "--fklib: ask | now | later | skip" >&2; exit 64 ;; esac

# ---- interface ------------------------------------------------------------------------------------
if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then B=$'\e[1m'; G=$'\e[1;32m'; Y=$'\e[1;33m'; R=$'\e[1;31m'; C=$'\e[1;36m'; D=$'\e[2m'; N=$'\e[0m'; else B=; G=; Y=; R=; C=; D=; N=; fi
ok()   { printf '%s[+]%s %s\n' "$G" "$N" "$*"; }
info() { printf '%s[*]%s %s\n' "$C" "$N" "$*"; }
warn() { printf '%s[!]%s %s\n' "$Y" "$N" "$*" >&2; }
err()  { printf '%s[-]%s %s\n' "$R" "$N" "$*" >&2; }
step() { printf '\n%s== %s ==%s\n' "$B" "$*" "$N"; }
run()  { if [ "$DRY" = 1 ]; then printf '%s    (dry-run) %s%s\n' "$D" "$*" "$N"; return 0; fi; "$@"; }

INTERACTIVE=0
if [ "$YES" = 0 ] && [ "$DRY" = 0 ]; then
  if [ -t 0 ]; then INTERACTIVE=1; elif ( : </dev/tty ) 2>/dev/null; then INTERACTIVE=2; fi
fi
ask() {   # ask "pergunta" padrão  -> resposta em $REPLY_
  local q="$1" def="$2"; REPLY_="$def"
  [ "$INTERACTIVE" = 0 ] && return 0
  local tty=/dev/stdin; [ "$INTERACTIVE" = 2 ] && tty=/dev/tty
  while read -r -t 0.05 -n 4096 _junk <"$tty" 2>/dev/null; do :; done   # tecla/linha colada antes da pergunta
  read -r -p "$q " REPLY_ <"$tty" || REPLY_="$def"
  REPLY_="${REPLY_//[[:space:]]/}"          # tira espaços/CR (teclado do celular)
  [ -n "$REPLY_" ] || REPLY_="$def"
}
yn() {   # yn "pergunta" s|n -> 0 se sim
  local def="$2" hint="[S/n]"; [ "$def" = n ] && hint="[s/N]"; [ "$LANG_" = en ] && { hint="[Y/n]"; [ "$def" = n ] && hint="[y/N]"; }
  local tries=0
  while :; do
    ask "$1 $hint" "$def"
    case "${REPLY_,,}" in s*|y*) return 0 ;; n*) return 1 ;; esac
    tries=$((tries+1)); [ "$tries" -ge 3 ] && return 1
    warn "$(t "não entendi '$REPLY_': responda s ou n" "did not understand '$REPLY_': answer y or n")"
  done
}

# ---- detecção -------------------------------------------------------------------------------------
[ -f "$SRC/hl-env" ] || { err "$(t "pasta bin/ incompleta em $REPO (falta hl-env)" "incomplete bin/ folder in $REPO (hl-env missing)")"; exit 1; }
# shellcheck disable=SC1091
. "$SRC/hl-env" --source
hl_env_detect

DEST="${INSTALL_BIN:-${PREFIX:-/data/data/com.termux/files/usr}/bin}"
SHAREDIR="${PREFIX:-$HOME/.local}/share/headless-lab"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}/headless-lab"
MANIFEST="$CFG/manifest"; CONF="$CFG/install.conf"
SHIM_MARK="# headless-lab shim"

show_env() {
  step "$(t "Seu aparelho" "Your device")"
  printf '  Android  : %s (sdk %s) | %s %s | ROM %s\n' "${HLE_release:-?}" "${HLE_sdk:-?}" "${HLE_brand:-?}" "${HLE_model:-?}" "$HLE_rom"
  printf '  CPU/RAM  : %s | %s-bit userland (%s) | %s MB%s\n' "${HLE_abi:-$HLE_arch}" "${HLE_userland_bits:-?}" "$HLE_arch" "$HLE_ram_mb" "$([ "$HLE_low_ram" = true ] && echo ' (Go)')"
  printf '  Termux   : %s\n' "$([ "$HLE_termux" = 1 ] && echo "${HLE_termux_version:-ok}" || echo "$(t 'não detectado' 'not detected')")"
  printf '  Root     : %s%s\n' "$HLE_su_kind" "${HLE_su_version:+ ($HLE_su_version)}"
  printf '  /usr/bin/env: %s | termux-exec: %s\n' "$HLE_usr_bin_env" "$HLE_termux_exec_loaded"
  printf '  Python   : %s | rich: %s | %s: %s\n' "${HLE_python:-$(t 'ausente' 'missing')}" "$HLE_rich" "$(t 'compilador' 'compiler')" "${HLE_cc:-$(t 'ausente' 'missing')}"
  [ "$HLE_termux" = 1 ] || warn "$(t "não parece ser o Termux; seguindo mesmo assim." "this does not look like Termux; continuing anyway.")"
  [ "$HLE_su_kind" = none ] && warn "$(t "sem root: as ferramentas que precisam dele só mostram o que o Android permite." "no root: tools that need it only show what Android allows.")"
  return 0
}

tool_list() { for f in "$SRC"/*; do [ -f "$f" ] && basename "$f"; done; }
interp_of() {   # interpretador pedido na 1a linha de um comando: python3, bash...
  local l; l="$(head -n 1 "$1")"
  case "$l" in
    '#!/usr/bin/env '*) echo "${l#\#!/usr/bin/env }" | awk '{print $1}' ;;
    '#!'*) basename "$(echo "${l#\#!}" | awk '{print $1}')" ;;
    *) echo bash ;;
  esac
}
abs_of() { local p; p="$(command -v "$1" 2>/dev/null)"; [ -n "$p" ] && echo "$p" || echo "$1"; }
record() { [ "$DRY" = 1 ] || { mkdir -p "$CFG"; echo "$1" >> "$MANIFEST.new"; }; }

# ---- 1) dependências ---------------------------------------------------------------------------------
do_deps() {
  step "$(t "Dependências" "Dependencies")"
  if [ "$DEPS" = 0 ]; then info "$(t "pulado (--no-deps)" "skipped (--no-deps)")"; return 0; fi
  if ! command -v python3 >/dev/null 2>&1; then
    if [ "$HLE_termux" = 1 ] && command -v pkg >/dev/null 2>&1; then
      if [ "$YES" = 1 ] || yn "$(t "O python não está instalado. Instalar agora (pkg install python)?" "Python is not installed. Install it now (pkg install python)?")" s; then
        run pkg install -y python || { err "pkg install python $(t "falhou (tente: termux-change-repo)" "failed (try: termux-change-repo)")"; exit 1; }
      fi
    fi
    [ "$DRY" = 1 ] || command -v python3 >/dev/null 2>&1 || { err "$(t "python3 não encontrado (pkg install python)" "python3 not found (pkg install python)")"; exit 1; }
  fi
  if [ "$DRY" = 0 ] && ! python3 -c 'import sys; sys.exit(sys.version_info < (3, 9))' 2>/dev/null; then
    err "$(t "precisa do Python 3.9 ou mais novo" "needs Python 3.9 or newer")"; exit 1
  fi
  ok "python3 ${HLE_python:-}"
  if [ "$DRY" = 1 ] || ! python3 -c 'import rich' >/dev/null 2>&1; then
    if [ "${SKIP_PIP:-0}" = 1 ]; then warn "$(t "'rich' ausente (SKIP_PIP=1): pip install rich" "'rich' missing (SKIP_PIP=1): pip install rich")"
    elif [ "$HLE_rich" = no ] || [ "$DRY" = 1 ]; then
      info "$(t "instalando o 'rich'..." "installing 'rich'...")"
      if [ "$DRY" = 1 ]; then run pip install rich
      else pip install rich >/dev/null 2>&1 || pip install --break-system-packages rich >/dev/null 2>&1 \
        || warn "$(t "não consegui instalar o 'rich'; rode: pip install --break-system-packages rich" "could not install 'rich'; run: pip install --break-system-packages rich")"; fi
    fi
  else ok "rich"; fi
}

# ---- 2) comandos ----------------------------------------------------------------------------------------
# O comando em $DEST/$1 é nosso? (symlink da v1 apontando para este ou outro clone, ou shim marcado)
is_ours() {
  local p="$DEST/$1" tgt res
  if [ -L "$p" ]; then
    tgt="$(readlink "$p")"; res="$(readlink -f "$p" 2>/dev/null)"
    case "$tgt" in *headless-lab/*|"$SRC"/*|"$SHAREDIR"/*) return 0 ;; esac
    [ -n "$res" ] && [ "$res" = "$(readlink -f "$SRC/$1" 2>/dev/null)" ] && return 0
    [ -n "$res" ] && [ -f "$(dirname "$res")/hl-diag" ] && return 0
    return 1
  fi
  [ -f "$p" ] && grep -q "^$SHIM_MARK" "$p" 2>/dev/null
}
# Libera o lugar do comando: remove o nosso; guarda um backup do que for de outro (nunca apaga às cegas)
prepare_slot() {
  local p="$DEST/$1"
  [ -e "$p" ] || [ -L "$p" ] || return 0
  if is_ours "$1"; then rm -f "$p"; return 0; fi
  local b="$p.hl-bak"; [ -e "$b" ] && b="$p.hl-bak.$(date +%s)"
  mv "$p" "$b" && warn "$(t "$p já existia (não é nosso): guardei em $b" "$p already existed (not ours): saved as $b")"
}

write_shim() {   # write_shim NOME ALVO INTERPRETADOR
  local name="$1" target="$2" interp="$3" path="$DEST/$1" sh_abs
  sh_abs="$(abs_of sh)"
  prepare_slot "$name"
  printf '#!%s\n%s - gerado pelo install.sh; não edite (rode ./install.sh de novo)\nexec "%s" "%s" "$@"\n' "$sh_abs" "$SHIM_MARK" "$(abs_of "$interp")" "$target" > "$path"
  chmod 755 "$path"; record "shim $path"
}

do_commands() {
  step "$(t "Comandos" "Commands")"
  [ -d "$DEST" ] || { if [ "$DRY" = 1 ]; then info "$(t "criaria $DEST" "would create $DEST")"; else mkdir -p "$DEST" || { err "$(t "destino inválido: $DEST" "invalid destination: $DEST")"; exit 1; }; fi; }
  if [ "$DRY" = 0 ]; then mkdir -p "$CFG" && : > "$MANIFEST.new" || { err "$(t "não consegui criar $CFG" "could not create $CFG")"; exit 1; }; fi
  local base="$SRC" n=0 name
  if [ "$MODE" = copy ]; then
    info "$(t "modo copy: copiando para $SHAREDIR" "copy mode: copying to $SHAREDIR")"
    if [ "$DRY" = 0 ]; then
      rm -rf "$SHAREDIR.new"; mkdir -p "$SHAREDIR.new"
      cp -r "$REPO/bin" "$SHAREDIR.new/bin"; [ -d "$REPO/src" ] && cp -r "$REPO/src" "$SHAREDIR.new/src"
      for f in "$SHAREDIR.new"/bin/*; do   # caminho absoluto no lugar de #!/usr/bin/env
        l="$(head -n 1 "$f")"
        case "$l" in '#!/usr/bin/env '*) i="${l#\#!/usr/bin/env }"; i="${i%% *}"; sed -i "1s|.*|#!$(abs_of "$i")|" "$f" ;; esac
        chmod 755 "$f"
      done
      rm -rf "$SHAREDIR"; mv "$SHAREDIR.new" "$SHAREDIR"
    fi
    record "dir $SHAREDIR"; base="$SHAREDIR/bin"
  fi
  for name in $(tool_list); do
    [ "$DRY" = 1 ] || chmod +x "$SRC/$name" 2>/dev/null
    if [ "$MODE" = copy ]; then
      if [ "$DRY" = 1 ]; then run ln -sfn "$base/$name" "$DEST/$name"
      else
        prepare_slot "$name"
        ln -sfn "$base/$name" "$DEST/$name"; record "link $DEST/$name"
      fi
    elif [ "$DRY" = 1 ]; then run "write shim $DEST/$name -> $(interp_of "$SRC/$name") $SRC/$name"
    else write_shim "$name" "$SRC/$name" "$(interp_of "$SRC/$name")"; fi
    n=$((n+1))
  done
  [ "$DRY" = 1 ] || { [ -s "$MANIFEST.new" ] && mv -f "$MANIFEST.new" "$MANIFEST"; }
  ok "$(t "$n comandos em $DEST ($MODE)" "$n commands in $DEST ($MODE)")"
  case ":$PATH:" in *":$DEST:"*) ;; *) warn "$(t "$DEST não está no PATH desta sessão" "$DEST is not in this session's PATH")" ;; esac
  if [ "$HLE_need_abs_shebang" = yes ]; then info "$(t "sem /usr/bin/env aqui: os comandos chamam o interpretador pelo caminho absoluto (não dependem do termux-exec)." "no /usr/bin/env here: commands call the interpreter by absolute path (they do not depend on termux-exec).")"; fi
}

# ---- 3) libfk ------------------------------------------------------------------------------------------------
explain_fklib() {
  if [ "$LANG_" = en ]; then cat <<EOT

${B}fklib: custom identity (optional)${N}
  What it is: a small C library (libfk.so) injected with LD_PRELOAD into every Termux program.
  It changes ONLY the names shown: user (u0_a123 -> yours), group and hostname. uid, home, shell and
  the kernel (uname -r, fastfetch) stay real. It is cosmetic: the system does not change.
  How: built HERE, on your phone, from src/fk/fk.c (you can read it), installed in \$PREFIX/lib and
  enabled by a block in ~/.bashrc that ADDS to the existing LD_PRELOAD (termux-exec stays).
  ${Y}Risks, honestly:${N}
   - an injected library runs inside EVERY Termux program; if it were broken, commands could fail.
     That is why it is built, TESTED in a separate process (threads, fork, real commands) and only
     enabled if the test passes.
   - it does not affect static binaries or Android apps; logs and scripts that compare user/host see the new names.
   - old Android (< 9) lacks some libc functions: the lib emulates them and never calls a null pointer.
   - building needs the clang package (a few hundred MB).
  Emergency exit: FK_DISABLE=1 bash   |   fk-ctl off (immediate, all sessions)   |   Termux "Failsafe" session.
  Remove: fk-ctl uninstall.
EOT
  else cat <<EOT

${B}fklib: identidade personalizada (opcional)${N}
  O que é: uma biblioteca pequena em C (libfk.so) injetada com LD_PRELOAD em todo programa do Termux.
  Ela troca SÓ os nomes exibidos: usuário (u0_a123 -> o seu), grupo e hostname. uid, home, shell e o
  kernel (uname -r, fastfetch) continuam reais. É estética: o sistema não muda.
  Como: compilada AQUI, no seu celular, a partir de src/fk/fk.c (dá para ler), instalada em \$PREFIX/lib
  e ligada por um bloco no ~/.bashrc que SOMA ao LD_PRELOAD existente (o termux-exec continua).
  ${Y}Riscos, sem enrolação:${N}
   - uma lib injetada roda dentro de TODO programa do Termux; se estivesse quebrada, comandos poderiam falhar.
     Por isso ela é compilada, TESTADA em um processo separado (threads, fork, comandos reais) e só
     é ligada se o teste passar.
   - não afeta binários estáticos nem apps Android; logs e scripts que comparam usuário/host veem os nomes novos.
   - Android antigo (< 9) não tem algumas funções da libc: a lib as emula e nunca chama endereço nulo.
   - compilar precisa do pacote clang (algumas centenas de MB).
  Saída de emergência: FK_DISABLE=1 bash   |   fk-ctl off (na hora, todas as sessões)   |   sessão "Failsafe" do Termux.
  Remover: fk-ctl uninstall.
EOT
  fi
}

later_cmd() {
  echo
  info "$(t "Para compilar a libfk depois, rode:" "To build libfk later, run:")"
  printf '      %s%s%s\n' "$B" "$(if command -v fk-ctl >/dev/null 2>&1 && [ "$DRY" = 0 ]; then echo "fk-ctl install"; else echo "python3 $SRC/fk-ctl install"; fi)" "$N"
  [ "$HLE_cc" = "" ] && printf '      %s   %s\n' "pkg install clang" "$(t '(antes, para ter o compilador)' '(first, to get the compiler)')"
  info "$(t "Só compilar e testar, sem ligar no shell:  fk-ctl build" "Only build and test, without enabling in the shell:  fk-ctl build")"
}

do_fklib() {
  step "libfk"
  local choice="$FKLIB"
  if [ -f "$SRC/../src/fk/fk.c" ] || [ -f "$REPO/src/fk/fk.c" ]; then :; else warn "$(t "src/fk/fk.c não encontrado: pulando a libfk" "src/fk/fk.c not found: skipping libfk")"; return 0; fi
  if [ "$choice" = auto ]; then [ "$INTERACTIVE" != 0 ] && choice=ask || choice=later; fi
  if [ "$choice" = ask ]; then
    explain_fklib
    echo
    printf '  %s[c]%s %s\n  %s[d]%s %s\n  %s[n]%s %s\n' "$B" "$N" "$(t "compilar agora (com teste)" "build now (with self-test)")" \
      "$B" "$N" "$(t "deixar pra depois (eu te dou o comando)" "leave it for later (I will give you the command)")" "$B" "$N" "$(t "não quero" "no thanks")"
    ask "$(t "Escolha [c/d/n] (padrão d):" "Choose [c/d/n] (default d):")" d
    case "$REPLY_" in c|C|s|S|y|Y) choice=now ;; n|N) choice=skip ;; *) choice=later ;; esac
  fi
  case "$choice" in
    skip) info "$(t "libfk ignorada. Se mudar de ideia: fk-ctl install" "libfk skipped. If you change your mind: fk-ctl install")" ;;
    later) later_cmd ;;
    now)
      if [ -z "$(command -v clang cc gcc 2>/dev/null | head -n 1)" ]; then
        if [ "$HLE_termux" = 1 ] && command -v pkg >/dev/null 2>&1 && { [ "$YES" = 1 ] || yn "$(t "Falta o compilador. Instalar o clang agora (pkg install clang)?" "No compiler. Install clang now (pkg install clang)?")" s; }; then
          run pkg install -y clang || true
        fi
      fi
      if [ "$DRY" = 1 ]; then run python3 "$SRC/fk-ctl" install; return 0; fi
      local args=(install); [ "$YES" = 1 ] && args+=(--yes)
      if python3 "$SRC/fk-ctl" "${args[@]}"; then ok "$(t "libfk compilada, testada e ligada nas novas sessões" "libfk built, tested and enabled for new sessions")"
      else warn "$(t "a libfk não ficou ativa (nada foi ligado). Detalhes: fk-ctl doctor" "libfk is not active (nothing was enabled). Details: fk-ctl doctor")"; later_cmd; fi ;;
  esac
}

# ---- 4) verificação ------------------------------------------------------------------------------------------------
do_verify() {
  step "$(t "Verificação" "Verification")"
  [ "$DRY" = 1 ] && { info "dry-run"; return 0; }
  local bad=0 n=0 name
  for name in $(tool_list); do
    # ambiente limpo e SEM LD_PRELOAD: prova que não depende do termux-exec
    local out="" rc=0
    if [ -x "$DEST/$name" ]; then
      out="$(env -i HOME="$HOME" PATH="$PATH" PREFIX="${PREFIX:-}" TERM="${TERM:-dumb}" HL_LANG="$LANG_" timeout 40 "$DEST/$name" --help 2>&1 < /dev/null)"; rc=$?
    else rc=127; out="$DEST/$name: $(t "não instalado" "not installed")"; fi
    if [ "$rc" = 0 ]; then n=$((n+1))
    else err "$name: $(t "não iniciou" "did not start") (rc=$rc) $(printf '%s' "$out" | head -n 1 | cut -c1-120)"; bad=$((bad+1)); fi
  done
  if [ "$bad" = 0 ]; then ok "$(t "$n comandos iniciam (testado sem LD_PRELOAD)" "$n commands start (tested without LD_PRELOAD)")"
  else warn "$(t "$bad comando(s) com problema. Rode: ./install.sh --doctor" "$bad command(s) with problems. Run: ./install.sh --doctor")"; fi
  mkdir -p "$CFG"
  { echo "mode=$MODE"; echo "lang=$LANG_"; echo "repo=$REPO"; echo "dest=$DEST"; echo "date=$(date '+%Y-%m-%dT%H:%M:%S%z')"; } > "$CONF"
  return "$bad"
}

# ---- modos -----------------------------------------------------------------------------------------------------------------
do_uninstall() {
  step "$(t "Desinstalar" "Uninstall")"
  local n=0 p kind
  if [ -f "$MANIFEST" ]; then
    while read -r kind p; do
      case "$kind" in
        shim|link) if [ -e "$p" ] || [ -L "$p" ]; then run rm -f "$p"; n=$((n+1)); fi ;;
        dir) case "$p" in */share/headless-lab) run rm -rf "$p" ;; esac ;;
      esac
    done < "$MANIFEST"
    run rm -f "$MANIFEST"
  fi
  for name in $(tool_list); do   # atalhos (symlinks) da v1.0.0
    p="$DEST/$name"
    if [ -L "$p" ] && [ "$(readlink "$p")" = "$SRC/$name" ]; then run rm -f "$p"; n=$((n+1)); fi
  done
  ok "$(t "$n comandos removidos de $DEST" "$n commands removed from $DEST")"
  info "$(t "A libfk (se instalou) sai com:  fk-ctl uninstall   (rode ANTES de remover os comandos)" "libfk (if installed) goes with:  fk-ctl uninstall   (run it BEFORE removing the commands)")"
}

do_doctor() {
  show_env
  step "$(t "Conferência" "Check")"
  local bad=0 name
  for name in $(tool_list); do
    if [ ! -e "$DEST/$name" ]; then err "$name: $(t "não instalado em $DEST" "not installed in $DEST")"; bad=$((bad+1)); continue; fi
    if env -i HOME="$HOME" PATH="$PATH" PREFIX="${PREFIX:-}" TERM="${TERM:-dumb}" timeout 40 "$DEST/$name" --help >/dev/null 2>&1 </dev/null; then :
    else err "$name: $(t "não inicia em ambiente limpo" "does not start in a clean environment")"; bad=$((bad+1)); fi
  done
  [ "$bad" = 0 ] && ok "$(t "todos os comandos iniciam em ambiente limpo" "every command starts in a clean environment")"
  if [ "$HLE_termux_exec_lib" != "" ] && [ "$HLE_ld_preload" != "" ] && [ "$HLE_termux_exec_loaded" = no ]; then
    warn "$(t "o LD_PRELOAD desta sessão não tem o termux-exec (algo o substituiu). Rode: fk-ctl doctor" "this session's LD_PRELOAD lacks termux-exec (something replaced it). Run: fk-ctl doctor")"
  fi
  if command -v fk-ctl >/dev/null 2>&1; then echo; fk-ctl doctor || bad=$((bad+1)); fi
  echo; [ "$bad" = 0 ] && ok "$(t "tudo certo" "all good")" || err "$(t "$bad problema(s)" "$bad problem(s)")"
  return "$bad"
}

do_update() {
  if [ -d "$REPO/.git" ] && command -v git >/dev/null 2>&1; then run git -C "$REPO" pull --ff-only || warn "git pull $(t "falhou" "failed")"
  else warn "$(t "esta pasta não é um clone git: baixe a versão nova e rode ./install.sh" "this folder is not a git clone: download the new version and run ./install.sh")"; fi
  if [ -f "$CONF" ] && [ "$MODE_SET" = 0 ]; then
    local m; m="$(sed -n 's/^mode=//p' "$CONF" | head -n 1)"; case "$m" in link|copy) MODE="$m" ;; esac
  fi
  YES=1; INTERACTIVE=0; [ "$FKLIB" = auto ] && FKLIB=skip
  do_install
}

do_install() {
  show_env
  if [ "$MODE_SET" = 0 ] && [ "$MODE" = link ]; then
    case "$REPO" in /tmp/*|"${TMPDIR:-/nonexistent}"/*) MODE=copy; info "$(t "pasta temporária: usando o modo copy (pode apagar esta pasta depois)" "temporary folder: using copy mode (you may delete this folder afterwards)")" ;; esac
  fi
  step "$(t "Plano" "Plan") (install.sh v$HL_INSTALL_VERSION)"
  printf '  %s: %s -> %s\n  %s: %s\n' "$(t 'comandos' 'commands')" "$MODE" "$DEST" "libfk" "$FKLIB"
  [ "$DRY" = 1 ] && info "$(t "dry-run: nada será alterado" "dry-run: nothing will be changed")"
  if [ "$INTERACTIVE" != 0 ] && ! yn "$(t "Continuar?" "Continue?")" s; then info "$(t "cancelado" "cancelled")"; exit 0; fi
  do_deps
  do_commands
  do_fklib
  local rc=0; do_verify || rc=1
  step "$(t "Pronto" "Done")"
  echo "  $(t "teste" "try"):  appctl --help   |   battery   |   createswap --status   |   hl-env"
  [ "$HLE_su_kind" != none ] && [ "$HLE_su_kind" != already-root ] && echo "  $(t "root: rode  hl-env probe-root  para testar o su (o app de root pode mostrar um pop-up)." "root: run  hl-env probe-root  to test su (your root app may show a pop-up).")"
  echo "  $(t "ajuda: ./install.sh --doctor" "help: ./install.sh --doctor")"
  return "$rc"
}

case "$ACTION" in
  install) do_install ;;
  update) do_update ;;
  uninstall) do_uninstall ;;
  doctor) do_doctor ;;
esac
