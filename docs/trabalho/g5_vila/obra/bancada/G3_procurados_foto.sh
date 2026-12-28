#!/bin/bash
# Obra G3: fotografa as oito lutas do mural com o Edge sem janela. uso: [TELA=1334x750] bash G3_procurados_foto.sh <pasta de saída NOVA> [cartaz]
[ -n "$1" ] || { echo "falta a pasta de saída"; exit 1; }
cd "$(dirname "$0")" || exit 1
OUT="$1"; mkdir -p "$OUT"
WIN=$(cygpath -m "$OUT"); T="${TELA:-666x374}"
TELA=$T ~/.rokit/tool-storage/lune-org/lune/0.11.2/lune.exe run G3_procurados_tela "$WIN" $2
for f in "$OUT"/*.html; do
  "/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe" --headless=new --disable-gpu --hide-scrollbars --allow-file-access-from-files --user-data-dir="$WIN/perfil" --force-device-scale-factor=1.4 --window-size=${T/x/,} --screenshot="${WIN}/$(basename "$f" .html).png" "file:///$WIN/$(basename "$f")" >/dev/null 2>&1
done
rm -rf "$OUT/perfil"; ls "$OUT" | grep -c png
