#!/bin/bash
# Obra G3b: fotografa o mural, a janela e os Procurados no mapa com o Edge sem janela. uso: bash G3_foto_mural.sh <pasta de saída NOVA>
[ -n "$1" ] || { echo "falta a pasta de saída"; exit 1; }
cd "$(dirname "$0")" || exit 1
OUT="$1"; mkdir -p "$OUT"
WIN=$(cygpath -m "$OUT")
~/.rokit/tool-storage/lune-org/lune/0.11.2/lune.exe run G3_mural_tela "$WIN"
for f in "$OUT"/*.html; do
  n=$(basename "$f" .html); SIZE="667,375"
  case "$n" in *1334x750) SIZE="1334,750";; *_844_*) SIZE="844,390";; mapa_*|mural_*) SIZE="900,500";; esac
  "/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe" --headless=new --disable-gpu --hide-scrollbars --allow-file-access-from-files --user-data-dir="$WIN/perfil" --force-device-scale-factor=1.3 --window-size=$SIZE --screenshot="$WIN/$n.png" "file:///$WIN/$n.html" >/dev/null 2>&1
done
