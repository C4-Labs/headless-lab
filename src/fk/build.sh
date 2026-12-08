#!/usr/bin/env bash
# build.sh - compila, TESTA e instala a libfk (identidade personalizada do Termux).
#
# Uso:  bash src/fk/build.sh [--install] [opções]
#   --install        grava a lib no destino (troca atômica) e o selo libfk.ok (só se o autoteste passar)
#   --libdir DIR     pasta da lib com --install   (padrão: $FK_LIBDIR, senão $PREFIX/lib, senão ~/.local/lib)
#   --confdir DIR    pasta do fk.conf e do selo   (padrão: pasta de $FK_CONF, senão ~/.config/fk)
#   --out ARQUIVO    sem --install: onde deixar a lib compilada (padrão: ./libfk.so)
#   --cc CC          compilador (padrão: $CC, clang, cc, gcc)
#   --fast           autoteste sem as esperas de recarga (~4 s a menos)
#   --no-test        pula o autoteste (NÃO recomendado; não grava o selo, então a lib não liga sozinha)
#   --check          só confere compilador, fonte e arquitetura; não compila a lib
#   --keep           mantém a pasta temporária (depuração)
#   -q, --quiet      só erros e o resumo
#   --lang pt|en     idioma (ou HL_LANG)
#   -h, --help
# Env: FK_CFLAGS / FK_LDFLAGS  flags extras (ex.: FK_LDFLAGS="-lpthread" em glibc antiga)
#
# O que faz, em ordem: acha o compilador → confere a fonte → compila (3 tentativas, da mais
# rígida à mais simples) → confere a arquitetura do .so contra o Termux (32/64 bits) →
# compila e roda o autoteste (src/fk/selftest.c) com a lib carregada → roda comandos de
# verdade (id, hostname, uname, ls) → só então instala. Nada disso toca no seu ~/.bashrc.
#
# Código de saída: 0 ok | 1 falha ao compilar | 2 autoteste reprovou | 3 sem compilador |
#                  4 fonte não encontrada | 5 falha ao instalar | 64 uso inválido
set -u

# ---- idioma -----------------------------------------------------------------------------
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

usage_en() { cat <<'EOT'
build.sh - builds, TESTS and installs libfk (custom Termux identity).

Usage:  bash src/fk/build.sh [--install] [options]
  --install        writes the lib to its destination (atomic swap) and the libfk.ok stamp (only if the self-test passes)
  --libdir DIR     lib folder with --install   (default: $FK_LIBDIR, else $PREFIX/lib, else ~/.local/lib)
  --confdir DIR    fk.conf and stamp folder    (default: folder of $FK_CONF, else ~/.config/fk)
  --out FILE       without --install: where to leave the built lib (default: ./libfk.so)
  --cc CC          compiler (default: $CC, clang, cc, gcc)
  --fast           self-test without the reload waits (~4 s less)
  --no-test        skips the self-test (NOT recommended; no stamp is written, so the lib will not auto-enable)
  --check          only checks compiler, source and architecture; does not build the lib
  --keep           keeps the temporary folder (debugging)
  -q, --quiet      errors and the summary only
  --lang pt|en     language (or HL_LANG)
  -h, --help
Env: FK_CFLAGS / FK_LDFLAGS  extra flags (e.g. FK_LDFLAGS="-lpthread" on old glibc)

In order: finds the compiler -> checks the source -> builds (3 attempts, strictest to simplest)
-> checks the .so architecture against Termux (32/64 bit) -> builds and runs the self-test
(src/fk/selftest.c) with the lib loaded -> runs real commands (id, hostname, uname, ls) ->
only then installs. None of this touches your ~/.bashrc.

Exit code: 0 ok | 1 build failed | 2 self-test failed | 3 no compiler | 4 source not found |
           5 install failed | 64 invalid usage
EOT
}

# ---- argumentos ---------------------------------------------------------------------------
DO_INSTALL=0; DO_TEST=1; FAST=0; KEEP=0; QUIET=0; CHECK=0
LIBDIR_ARG=""; CONFDIR_ARG=""; OUT=""; CC_ARG=""
while [ $# -gt 0 ]; do
  case "$1" in
    --install) DO_INSTALL=1 ;;
    --libdir) shift; LIBDIR_ARG="${1:-}" ;;
    --confdir) shift; CONFDIR_ARG="${1:-}" ;;
    --out) shift; OUT="${1:-}" ;;
    --cc) shift; CC_ARG="${1:-}" ;;
    --fast) FAST=1 ;;
    --no-test) DO_TEST=0 ;;
    --check) CHECK=1 ;;
    --keep) KEEP=1 ;;
    -q|--quiet) QUIET=1 ;;
    -h|--help) if [ "$LANG_" = en ]; then usage_en; else sed -n '2,29p' "$0" | sed 's/^# \{0,1\}//'; fi; exit 0 ;;
    *) echo "$(t "argumento desconhecido: $1 (use -h)" "unknown argument: $1 (use -h)")" >&2; exit 64 ;;
  esac
  shift
done

if [ -t 2 ] && [ -z "${NO_COLOR:-}" ]; then C_G=$'\e[1;32m'; C_Y=$'\e[1;33m'; C_R=$'\e[1;31m'; C_C=$'\e[1;36m'; C_N=$'\e[0m'; else C_G=; C_Y=; C_R=; C_C=; C_N=; fi
info() { [ "$QUIET" = 1 ] || printf '%s[*]%s %s\n' "$C_C" "$C_N" "$*" >&2; }
ok()   { [ "$QUIET" = 1 ] || printf '%s[+]%s %s\n' "$C_G" "$C_N" "$*" >&2; }
warn() { printf '%s[!]%s %s\n' "$C_Y" "$C_N" "$*" >&2; }
err()  { printf '%s[-]%s %s\n' "$C_R" "$C_N" "$*" >&2; }

# ---- ambiente limpo: nenhuma libfk antiga/duplicada no LD_PRELOAD durante o build e o teste ----
# (a v1 deixava "export LD_PRELOAD=...:$HOME/libfk.so" no shell; duas libs empilhadas falseiam o teste)
if [ -n "${LD_PRELOAD:-}" ]; then
  _clean=""; _old_ifs="$IFS"; IFS=':'
  for _p in $LD_PRELOAD; do case "$_p" in ''|*libfk*) ;; *) _clean="${_clean:+$_clean:}$_p" ;; esac; done
  IFS="$_old_ifs"
  if [ -n "$_clean" ]; then export LD_PRELOAD="$_clean"; else unset LD_PRELOAD; fi
fi

# ---- onde estão as coisas ---------------------------------------------------------------------
SRCDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd -P)"
FK_C="$SRCDIR/fk.c"; ST_C="$SRCDIR/selftest.c"
if [ ! -f "$FK_C" ] || [ ! -f "$ST_C" ]; then
  err "$(t "fonte não encontrada em $SRCDIR (faltam fk.c / selftest.c)" "source not found in $SRCDIR (fk.c / selftest.c missing)")"
  exit 4
fi
HOME_="${HOME:-/data/data/com.termux/files/home}"
if [ -n "$LIBDIR_ARG" ]; then LIBDIR="$LIBDIR_ARG"
elif [ -n "${FK_LIBDIR:-}" ]; then LIBDIR="$FK_LIBDIR"
elif [ -n "${PREFIX:-}" ]; then LIBDIR="$PREFIX/lib"
else LIBDIR="$HOME_/.local/lib"; fi
if [ -n "$CONFDIR_ARG" ]; then CONFDIR="$CONFDIR_ARG"
elif [ -n "${FK_CONF:-}" ]; then CONFDIR="$(dirname "$FK_CONF")"
else CONFDIR="$HOME_/.config/fk"; fi
[ -n "$OUT" ] || OUT="./libfk.so"

# ---- utilitários ---------------------------------------------------------------------------------
run_to() {   # run_to SEGUNDOS comando...   (com ou sem o comando `timeout`)
  local secs="$1"; shift
  if command -v timeout >/dev/null 2>&1; then timeout "$secs" "$@"; return $?; fi
  "$@" & local pid=$!
  ( sleep "$secs"; kill -9 "$pid" 2>/dev/null ) & local watcher=$!
  wait "$pid" 2>/dev/null; local rc=$?
  kill "$watcher" 2>/dev/null; wait "$watcher" 2>/dev/null
  return $rc
}

elf_info() {   # elf_info ARQUIVO -> "BITS MAQUINA" (ex.: "32 arm"); falha se não for ELF
  local f="$1" bytes
  [ -r "$f" ] || return 1
  bytes="$(od -An -tu1 -N20 -- "$f" 2>/dev/null)" || return 1
  # shellcheck disable=SC2086
  set -- $bytes
  [ "$#" -ge 20 ] && [ "$1" = 127 ] && [ "$2" = 69 ] && [ "$3" = 76 ] && [ "$4" = 70 ] || return 1
  local bits=32 mach
  [ "$5" = 2 ] && bits=64
  if [ "$6" = 2 ]; then mach=$(( ${19} * 256 + ${20} )); else mach=$(( ${20} * 256 + ${19} )); fi
  case "$mach" in
    3) mach=x86 ;; 40) mach=arm ;; 62) mach=x86_64 ;; 183) mach=aarch64 ;; 243) mach=riscv ;; *) mach="machine-$mach" ;;
  esac
  echo "$bits $mach"
}

prop() { command -v getprop >/dev/null 2>&1 && getprop "$1" 2>/dev/null; }

TMP=""
cleanup() {
  if [ -n "$TMP" ] && [ "$KEEP" = 0 ]; then
    case "$TMP" in */fkbuild.*) rm -rf -- "$TMP" ;; esac
  fi
}
trap cleanup EXIT
trap 'cleanup; exit 130' INT TERM

# ---- 1) compilador ----------------------------------------------------------------------------
pick_cc() {
  local c
  if [ -n "$CC_ARG" ]; then   # --cc explícito: não troca de compilador escondido
    command -v "$CC_ARG" >/dev/null 2>&1 && "$CC_ARG" --version >/dev/null 2>&1 && { echo "$CC_ARG"; return 0; }
    return 1
  fi
  for c in "${CC:-}" clang cc gcc; do
    [ -n "$c" ] || continue
    if command -v "$c" >/dev/null 2>&1 && "$c" --version >/dev/null 2>&1; then echo "$c"; return 0; fi
  done
  return 1
}
CC_BIN="$(pick_cc)" || {
  err "$(t "nenhum compilador C encontrado." "no C compiler found.")"
  if [ -n "${PREFIX:-}" ] && command -v pkg >/dev/null 2>&1; then
    echo "    $(t "instale com:  pkg install clang" "install it with:  pkg install clang")" >&2
  else
    echo "    $(t "instale o clang ou o gcc e rode de novo." "install clang or gcc and run again.")" >&2
  fi
  exit 3
}
CC_VER="$("$CC_BIN" --version 2>/dev/null | head -n 1)"
CC_TARGET="$("$CC_BIN" -dumpmachine 2>/dev/null)"
info "$(t "compilador" "compiler"): $CC_BIN  ($CC_VER)  [${CC_TARGET:-?}]"

TMP="$(mktemp -d "${TMPDIR:-/tmp}/fkbuild.XXXXXX" 2>/dev/null)" || {
  err "$(t "não consegui criar uma pasta temporária em ${TMPDIR:-/tmp}" "could not create a temporary folder in ${TMPDIR:-/tmp}")"; exit 1; }
LOG="$TMP/build.log"; : > "$LOG"

# compila um programa trivial: pega headers/sysroot quebrados antes de culpar o fk.c
printf 'int main(void){return 0;}\n' > "$TMP/hello.c"
if ! "$CC_BIN" -o "$TMP/hello" "$TMP/hello.c" >>"$LOG" 2>&1; then
  err "$(t "o compilador não consegue nem compilar um programa vazio (instalação incompleta?)." "the compiler cannot even build an empty program (incomplete install?).")"
  tail -n 8 "$LOG" >&2
  if [ -n "${PREFIX:-}" ]; then echo "    $(t "tente:  pkg install clang libc++   (ou: pkg reinstall clang)" "try:  pkg install clang libc++   (or: pkg reinstall clang)")" >&2; fi
  exit 3
fi

# ---- 2) arquitetura de referência (o que vai CARREGAR a lib) -----------------------------------
REF=""
for c in "${PREFIX:+$PREFIX/bin/bash}" "${BASH:-}" "$(command -v sh 2>/dev/null)"; do
  [ -n "$c" ] && [ -e "$c" ] || continue
  r="$(readlink -f "$c" 2>/dev/null || echo "$c")"
  if elf_info "$r" >/dev/null 2>&1; then REF="$r"; break; fi
done
REF_INFO=""; [ -n "$REF" ] && REF_INFO="$(elf_info "$REF")"
[ -n "$REF_INFO" ] && info "$(t "os programas daqui rodam como" "programs here run as"): ${REF_INFO% *}-bit ${REF_INFO#* }  ($(uname -m))"

SDK="$(prop ro.build.version.sdk)"; REL="$(prop ro.build.version.release)"
[ -n "$SDK" ] && info "Android $REL (sdk $SDK)"

if [ "$CHECK" = 1 ]; then
  ok "$(t "ambiente ok: fonte, compilador e arquitetura conferidos" "environment ok: source, compiler and architecture checked")"
  exit 0
fi

# ---- 3) compilar ------------------------------------------------------------------------------------
EXTRA_C=(); EXTRA_L=()
# shellcheck disable=SC2206
[ -n "${FK_CFLAGS:-}" ] && EXTRA_C=(${FK_CFLAGS})
# shellcheck disable=SC2206
[ -n "${FK_LDFLAGS:-}" ] && EXTRA_L=(${FK_LDFLAGS})

# shellcheck disable=SC2054
build_lib() {   # build_lib N  -> tentativa N (1 = rígida, 2 = simples, 3 = mínima)
  local n="$1"; local -a fl
  case "$n" in
    1) fl=(-O2 -fPIC -shared -fvisibility=hidden -fno-strict-aliasing -Wl,-soname,libfk.so -Wl,-z,relro -Wl,-z,now -s) ;;
    2) fl=(-O2 -fPIC -shared -fvisibility=hidden) ;;
    *) fl=(-O1 -fPIC -shared) ;;
  esac
  echo "### attempt $n: $CC_BIN ${fl[*]} fk.c" >>"$LOG"
  "$CC_BIN" "${fl[@]}" ${EXTRA_C[@]+"${EXTRA_C[@]}"} -o "$TMP/libfk.so" "$FK_C" -ldl ${EXTRA_L[@]+"${EXTRA_L[@]}"} >>"$LOG" 2>&1
}
built=0
for n in 1 2 3; do
  if build_lib "$n"; then built="$n"; break; fi
done
if [ "$built" = 0 ]; then
  err "$(t "falha ao compilar o fk.c. Últimas linhas do compilador:" "failed to build fk.c. Last compiler lines:")"
  grep -E "error|Error" "$LOG" | tail -n 6 >&2 || tail -n 6 "$LOG" >&2
  mkdir -p "$CONFDIR" 2>/dev/null && cp "$LOG" "$CONFDIR/last-build.log" 2>/dev/null && \
    echo "    $(t "log completo" "full log"): $CONFDIR/last-build.log" >&2
  exit 1
fi
[ "$built" = 1 ] || warn "$(t "compilado com as flags simples (tentativa $built); tudo bem, só sem o endurecimento extra." "built with the simple flags (attempt $built); fine, just without the extra hardening.")"
ok "$(t "compilado" "built"): $(wc -c < "$TMP/libfk.so" | tr -d ' ') bytes"

# ---- 4) a lib tem a arquitetura do Termux? --------------------------------------------------
LIB_INFO="$(elf_info "$TMP/libfk.so")" || LIB_INFO=""
if [ -n "$LIB_INFO" ] && [ -n "$REF_INFO" ] && [ "$LIB_INFO" != "$REF_INFO" ]; then
  err "$(t "a lib saiu como ${LIB_INFO% *} bits/${LIB_INFO#* }, mas o Termux roda como ${REF_INFO% *} bits/${REF_INFO#* }." \
           "the lib came out as ${LIB_INFO% *}-bit/${LIB_INFO#* }, but Termux runs as ${REF_INFO% *}-bit/${REF_INFO#* }.")"
  echo "    $(t "Um LD_PRELOAD de outra arquitetura é ignorado ou derruba os comandos. Use o compilador do próprio Termux (pkg install clang)." \
               "A LD_PRELOAD of another architecture is ignored or breaks commands. Use Termux's own compiler (pkg install clang).")" >&2
  exit 1
fi

# ---- 5) autoteste ------------------------------------------------------------------------------------------
SELFTEST_MODE="skipped"; NATIVE=""
if [ "$DO_TEST" = 1 ]; then
  info "$(t "autoteste (a lib é carregada em um processo separado antes de ser instalada)..." "self-test (the lib is loaded in a separate process before being installed)...")"
  mkdir -p "$TMP/home" "$TMP/conf"
  cat > "$TMP/conf/fk.conf" <<'EOF'
# configuração de teste (descartada no fim)
user=fkuser
group=fkgroup
root_user=fkuser
root_group=fkgroup
host=fkhost
EOF
  if "$CC_BIN" -O2 -o "$TMP/fk_selftest" "$ST_C" -ldl ${EXTRA_L[@]+"${EXTRA_L[@]}"} >>"$LOG" 2>&1 && [ -x "$TMP/fk_selftest" ]; then
    # o que a libc DESTE aparelho tem (sem a lib): mostra quais funções a lib vai emular
    BASE="$(run_to 10 "$TMP/fk_selftest" --libc 2>/dev/null)"; BASE_RC=$?
    if [ "$BASE_RC" = 0 ] && [ -n "$BASE" ]; then
      MISSING="$(printf '%s\n' "$BASE" | sed -n 's/^libc\.\([a-z_]*\)=0$/\1/p' | tr '\n' ' ')"
      NATIVE="$(printf '%s\n' "$BASE" | sed -n 's/^libc\.\([a-z_]*\)=\([01]\)$/\1:\2/p' | tr '\n' ',' | sed 's/,$//')"
      if [ -n "$MISSING" ]; then
        info "$(t "esta libc não tem: ${MISSING% }; a lib emula essas funções (Android antigo)." "this libc lacks: ${MISSING% }; the lib emulates them (old Android).")"
      else
        info "$(t "esta libc tem todas as funções usadas; nada a emular." "this libc has every function used; nothing to emulate.")"
      fi
    fi
    ST_ARGS=(--check fkuser fkgroup fkhost); [ "$FAST" = 1 ] && ST_ARGS=(--fast "${ST_ARGS[@]}")
    ST_OUT="$(HOME="$TMP/home" FK_CONF="$TMP/conf/fk.conf" LD_PRELOAD="$TMP/libfk.so${LD_PRELOAD:+:$LD_PRELOAD}" \
              run_to 90 "$TMP/fk_selftest" "${ST_ARGS[@]}" 2>&1)"; ST_RC=$?
    printf '%s\n' "$ST_OUT" >> "$LOG"
    if [ "$ST_RC" = 0 ] && printf '%s\n' "$ST_OUT" | grep -q '^RESULT pass'; then
      SELFTEST_MODE="full"
      ok "$(t "autoteste: $(printf '%s\n' "$ST_OUT" | sed -n 's/^RESULT pass (\(.*\))$/\1/p')" "self-test: $(printf '%s\n' "$ST_OUT" | sed -n 's/^RESULT pass (\(.*\))$/\1/p')")"
    else
      err "$(t "o autoteste REPROVOU (código $ST_RC); a lib NÃO será instalada." "the self-test FAILED (code $ST_RC); the lib will NOT be installed.")"
      printf '%s\n' "$ST_OUT" | grep -E '^FAIL|rror|CANNOT|Segmentation' | head -n 8 >&2
      case "$ST_RC" in
        139|134|135) echo "    $(t "o processo de teste caiu (sinal $((ST_RC-128))): a lib quebrou ao ser carregada." "the test process crashed (signal $((ST_RC-128))): the lib broke when loaded.")" >&2 ;;
        124|137)     echo "    $(t "o teste travou (tempo esgotado)." "the test hung (timed out).")" >&2 ;;
      esac
      mkdir -p "$CONFDIR" 2>/dev/null && cp "$LOG" "$CONFDIR/last-build.log" 2>/dev/null && \
        echo "    $(t "log completo" "full log"): $CONFDIR/last-build.log   (fk-ctl doctor)" >&2
      exit 2
    fi
  else
    # Android 10+ com Termux da Play Store: não deixa EXECUTAR o que acabou de compilar (W^X).
    warn "$(t "não consegui compilar/rodar o programa de autoteste; faço só os testes com comandos do sistema." \
                "could not build/run the self-test program; running the system-command checks only.")"
    SELFTEST_MODE="smoke"
  fi

  # comandos de verdade com a lib carregada (sem depender de nada que a gente compilou)
  smoke() {   # smoke "descrição" esperado comando...
    local what="$1" want="$2" out rc; shift 2
    out="$(HOME="$TMP/home" FK_CONF="$TMP/conf/fk.conf" LD_PRELOAD="$TMP/libfk.so${LD_PRELOAD:+:$LD_PRELOAD}" run_to 10 "$@" 2>&1)"; rc=$?
    if [ "$rc" != 0 ]; then err "$what: $(t "falhou (código $rc)" "failed (code $rc)") ${out:+- $(printf '%s' "$out" | head -n 1)}"; return 1; fi
    if [ -n "$want" ] && [ "$out" != "$want" ]; then err "$what: $(t "esperava '$want', veio '$out'" "expected '$want', got '$out'")"; return 1; fi
    return 0
  }
  smoke_fail=0
  if command -v id >/dev/null 2>&1; then smoke "id -un" fkuser id -un || smoke_fail=1; smoke "id -gn" fkgroup id -gn || smoke_fail=1; fi
  if command -v uname >/dev/null 2>&1; then
    smoke "uname -n" fkhost uname -n || smoke_fail=1
    REAL_R="$(uname -r)"; smoke "uname -r" "$REAL_R" uname -r || smoke_fail=1
  fi
  if command -v hostname >/dev/null 2>&1; then smoke "hostname" fkhost hostname || smoke_fail=1; fi
  if command -v ls >/dev/null 2>&1; then smoke "ls -l" "" ls -l "$TMP" || smoke_fail=1; fi
  if command -v whoami >/dev/null 2>&1; then smoke "whoami" fkuser whoami || smoke_fail=1; fi
  if [ "$smoke_fail" = 1 ]; then
    err "$(t "comandos reais falharam com a lib carregada; a lib NÃO será instalada." "real commands failed with the lib loaded; the lib will NOT be installed.")"
    mkdir -p "$CONFDIR" 2>/dev/null && cp "$LOG" "$CONFDIR/last-build.log" 2>/dev/null
    exit 2
  fi
  ok "$(t "comandos reais (id, uname, hostname, ls) ok com a lib carregada" "real commands (id, uname, hostname, ls) ok with the lib loaded")"
else
  warn "$(t "--no-test: a lib não foi testada e NÃO ganhará o selo; ela não liga sozinha." "--no-test: the lib was not tested and gets NO stamp; it will not auto-enable.")"
fi

# ---- 6) instalar ---------------------------------------------------------------------------------------------
if [ "$DO_INSTALL" = 1 ]; then
  DEST="$LIBDIR/libfk.so"
  if ! mkdir -p "$LIBDIR" 2>/dev/null || ! cp "$TMP/libfk.so" "$DEST.new.$$" 2>/dev/null; then
    err "$(t "não consegui gravar em $LIBDIR" "could not write to $LIBDIR")"; exit 5
  fi
  chmod 755 "$DEST.new.$$" 2>/dev/null
  if ! mv -f "$DEST.new.$$" "$DEST"; then   # troca atômica: sessões abertas não quebram
    rm -f "$DEST.new.$$"; err "$(t "não consegui instalar $DEST" "could not install $DEST")"; exit 5
  fi
  ok "$(t "instalada" "installed"): $DEST"
  mkdir -p "$CONFDIR" 2>/dev/null
  cp "$LOG" "$CONFDIR/last-build.log" 2>/dev/null
  if [ "$SELFTEST_MODE" != skipped ]; then
    SHA=""; command -v sha256sum >/dev/null 2>&1 && SHA="$(sha256sum "$DEST" | cut -d' ' -f1)"
    {
      echo "# selo da libfk: gravado SÓ depois do autoteste passar; o bloco do shell exige este arquivo"
      echo "# libfk stamp: written ONLY after the self-test passed; the shell block requires this file"
      echo "built=$(date '+%Y-%m-%dT%H:%M:%S%z')"
      echo "lib=$DEST"
      echo "sha256=$SHA"
      echo "cc=$CC_VER"
      echo "target=$CC_TARGET"
      echo "elf=${LIB_INFO:-?}"
      echo "arch=$(uname -m)"
      echo "android=${REL:-?}"
      echo "sdk=${SDK:-?}"
      echo "selftest=$SELFTEST_MODE"
      echo "native=$NATIVE"
    } > "$CONFDIR/libfk.ok.new.$$" && mv -f "$CONFDIR/libfk.ok.new.$$" "$CONFDIR/libfk.ok"
    ok "$(t "selo gravado" "stamp written"): $CONFDIR/libfk.ok"
  fi
else
  cp "$TMP/libfk.so" "$OUT" 2>/dev/null && ok "$(t "lib copiada para" "lib copied to") $OUT" || { err "$(t "não consegui gravar $OUT" "could not write $OUT")"; exit 5; }
fi
exit 0
