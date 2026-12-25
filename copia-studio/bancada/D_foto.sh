#!/bin/bash
# Obra D: fotografa as cenas com o Edge sem janela. uso: bash D_foto.sh <pasta de saída> [cena] [LxA]
cd "$(dirname "$0")"
OUT="$1"; mkdir -p "$OUT"
WIN=$(cygpath -m "$OUT")
~/.rokit/tool-storage/lune-org/lune/0.11.2/lune.exe run D_foto "$WIN" $2 || exit 1
SIZE="${3:-667,375}"
for f in "$OUT"/*${2}*.html; do
  n=$(basename "$f" .html)
  "/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe" --headless=new --disable-gpu --hide-scrollbars --allow-file-access-from-files --user-data-dir="$WIN/perfil" --force-device-scale-factor=1.6 --window-size=$SIZE --screenshot="$WIN/$n.png" "file:///$WIN/$n.html" >/dev/null 2>&1
done
