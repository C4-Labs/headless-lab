#!/usr/bin/env bash
# install.sh - instala os comandos do Headless Lab como atalhos (symlinks) em $PREFIX/bin.
#
# Uso:  ./install.sh [--uninstall] [-h]
# Env:  INSTALL_BIN=DIR  muda o destino (padrão: $PREFIX/bin do Termux)
#       SKIP_PIP=1       não tenta instalar o 'rich'
set -eu

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
SRC="$REPO/bin"
DEST="${INSTALL_BIN:-${PREFIX:-/data/data/com.termux/files/usr}/bin}"
MODE=install

for a in "$@"; do
  case "$a" in
    --uninstall) MODE=uninstall ;;
    -h|--help) sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "argumento desconhecido: $a (use -h)" >&2; exit 64 ;;
  esac
done

[ -d "$SRC" ] || { echo "[-] pasta bin/ não encontrada em $REPO" >&2; exit 1; }
[ -d "$DEST" ] || { echo "[-] destino não existe: $DEST" >&2; exit 1; }

if [ "$MODE" = uninstall ]; then
  n=0
  for f in "$SRC"/*; do
    name="$(basename "$f")"; link="$DEST/$name"
    if [ -L "$link" ] && [ "$(readlink "$link")" = "$f" ]; then rm -f "$link"; echo "[-] removido $name"; n=$((n+1)); fi
  done
  echo "[+] $n atalhos removidos de $DEST"; exit 0
fi

[ -d /data/data/com.termux ] || echo "[!] não parece ser o Termux; seguindo mesmo assim." >&2
command -v python3 >/dev/null 2>&1 || { echo "[-] python3 não encontrado (pkg install python)" >&2; exit 1; }

if ! python3 -c 'import rich' >/dev/null 2>&1; then
  if [ "${SKIP_PIP:-0}" = 1 ]; then
    echo "[!] 'rich' ausente (SKIP_PIP=1): instale com  pip install rich" >&2
  else
    echo "[*] instalando o 'rich'..."
    pip install rich >/dev/null 2>&1 || pip install --break-system-packages rich >/dev/null 2>&1 \
      || echo "[!] não consegui instalar o 'rich'; rode:  pip install --break-system-packages rich" >&2
  fi
fi

chmod +x "$SRC"/*
n=0
for f in "$SRC"/*; do
  name="$(basename "$f")"; link="$DEST/$name"
  if [ -e "$link" ] && [ ! -L "$link" ]; then echo "[!] $link já existe e não é atalho; pulando $name" >&2; continue; fi
  ln -sfn "$f" "$link"; echo "[+] $name"; n=$((n+1))
done
echo "[+] $n comandos instalados em $DEST"
echo "[*] teste:  appctl --help   |   battery   |   createswap --status"
