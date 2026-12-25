#!/bin/bash
# Fotografa a tela da luta com o Edge sem janela (FOTO=R1_foto troca o roteiro). uso: bash A_foto.sh <pasta de saída> [cena ou -] [largura] [altura]
cd "$(dirname "$0")"
OUT="$1"; mkdir -p "$OUT"; rm -f "$OUT"/*.html "$OUT"/*.png
WIN=$(cygpath -m "$OUT"); W="${3:-667}"; H="${4:-375}"
~/.rokit/tool-storage/lune-org/lune/0.11.2/lune.exe run "${FOTO:-A_foto}" "$WIN" "${2:--}" $W $H || exit 1
S=1.6; [ "$W" -gt 1000 ] && S=1
for f in "$OUT"/*.html; do
  n=$(basename "$f" .html)
  "/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe" --headless=new --disable-gpu --hide-scrollbars --allow-file-access-from-files --user-data-dir="$WIN/perfil" --force-device-scale-factor=$S --window-size=$W,$H --screenshot="$WIN/$n.png" "file:///$WIN/$n.html" >/dev/null 2>&1
done
rm -rf "$OUT/perfil"; ls "$OUT" | grep png | wc -l
