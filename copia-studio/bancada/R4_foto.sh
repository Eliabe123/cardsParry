#!/bin/bash
# uso: bash R4_foto.sh <saída> <L> <A> <pt|en> <letra> <colunas> <por folha> [cenas...]
cd "$(dirname "$0")"
mkdir -p "$1"; rm -rf "$1"/*; O=$(cygpath -m "$1"); shift
~/.rokit/tool-storage/lune-org/lune/0.11.2/lune.exe run R4_foto "$O" "$@" > "$O/log.txt" 2>&1
for f in "$O"/folha*.htm; do
  n=$(basename "$f" .htm); s=${n#*_}
  "/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe" --headless=new --disable-gpu --hide-scrollbars --allow-file-access-from-files --user-data-dir="$O/perfil" --window-size=${s/x/,} --screenshot="$O/$n.png" "file:///$f" >/dev/null 2>&1
done
rm -rf "$O/perfil"; cat "$O/log.txt"; ls "$O"/*.png
