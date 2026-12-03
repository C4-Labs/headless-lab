#!/usr/bin/env bash
# install.sh - instala os comandos do Headless Lab como atalhos (symlinks) em $PREFIX/bin.
#
# Uso:  ./install.sh [--uninstall] [--lang en|pt] [-h]
# Env:  INSTALL_BIN=DIR  muda o destino (padrão: $PREFIX/bin do Termux)
#       SKIP_PIP=1       não tenta instalar o 'rich'
set -eu

# Idioma: --lang en|pt (qualquer posição) ou HL_LANG=en|pt. Padrão: pt.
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

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
SRC="$REPO/bin"
DEST="${INSTALL_BIN:-${PREFIX:-/data/data/com.termux/files/usr}/bin}"
MODE=install

for a in "$@"; do
  case "$a" in
    --uninstall) MODE=uninstall ;;
    -h|--help)
      if [ "$LANG_" = en ]; then
        cat <<'EOT'
install.sh - installs the Headless Lab commands as shortcuts (symlinks) in $PREFIX/bin.

Usage:  ./install.sh [--uninstall] [--lang en|pt] [-h]
Env:    INSTALL_BIN=DIR  changes the destination (default: Termux $PREFIX/bin)
        SKIP_PIP=1       do not try to install 'rich'
EOT
      else sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'; fi
      exit 0 ;;
    *) echo "$(t "argumento desconhecido: $a (use -h)" "unknown argument: $a (use -h)")" >&2; exit 64 ;;
  esac
done

[ -d "$SRC" ] || { echo "[-] $(t "pasta bin/ não encontrada em $REPO" "bin/ folder not found in $REPO")" >&2; exit 1; }
[ -d "$DEST" ] || { echo "[-] $(t "destino não existe: $DEST" "destination does not exist: $DEST")" >&2; exit 1; }

if [ "$MODE" = uninstall ]; then
  n=0
  for f in "$SRC"/*; do
    [ -f "$f" ] || continue
    name="$(basename "$f")"; link="$DEST/$name"
    if [ -L "$link" ] && [ "$(readlink "$link")" = "$f" ]; then rm -f "$link"; echo "[-] $(t "removido" "removed") $name"; n=$((n+1)); fi
  done
  echo "[+] $(t "$n atalhos removidos de $DEST" "$n shortcuts removed from $DEST")"; exit 0
fi

[ -d /data/data/com.termux ] || echo "[!] $(t "não parece ser o Termux; seguindo mesmo assim." "this does not look like Termux; continuing anyway.")" >&2
command -v python3 >/dev/null 2>&1 || { echo "[-] $(t "python3 não encontrado (pkg install python)" "python3 not found (pkg install python)")" >&2; exit 1; }

if ! python3 -c 'import rich' >/dev/null 2>&1; then
  if [ "${SKIP_PIP:-0}" = 1 ]; then
    echo "[!] $(t "'rich' ausente (SKIP_PIP=1): instale com  pip install rich" "'rich' missing (SKIP_PIP=1): install with  pip install rich")" >&2
  else
    echo "[*] $(t "instalando o 'rich'..." "installing 'rich'...")"
    pip install rich >/dev/null 2>&1 || pip install --break-system-packages rich >/dev/null 2>&1 \
      || echo "[!] $(t "não consegui instalar o 'rich'; rode:  pip install --break-system-packages rich" "could not install 'rich'; run:  pip install --break-system-packages rich")" >&2
  fi
fi

for f in "$SRC"/*; do [ -f "$f" ] && chmod +x "$f"; done
n=0
for f in "$SRC"/*; do
  [ -f "$f" ] || continue
  name="$(basename "$f")"; link="$DEST/$name"
  if [ -e "$link" ] && [ ! -L "$link" ]; then echo "[!] $(t "$link já existe e não é atalho; pulando $name" "$link already exists and is not a shortcut; skipping $name")" >&2; continue; fi
  ln -sfn "$f" "$link"; echo "[+] $name"; n=$((n+1))
done
echo "[+] $(t "$n comandos instalados em $DEST" "$n commands installed in $DEST")"
echo "[*] $(t "teste" "try"):  appctl --help   |   battery   |   createswap --status"
