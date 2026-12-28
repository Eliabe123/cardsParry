#!/bin/bash
# Obra G3: fotografa as telas das Lembranças com o Edge sem janela. uso: bash G3_foto.sh <pasta de saída NOVA>
[ -n "$1" ] || { echo "falta a pasta de saída"; exit 1; }
cd "$(dirname "$0")" || exit 1
OUT="$1"; mkdir -p "$OUT"
WIN=$(cygpath -m "$OUT")
~/.rokit/tool-storage/lune-org/lune/0.11.2/lune.exe run G3_tela "$WIN"
for f in "$OUT"/*.html; do
  n=$(basename "$f" .html); SIZE="667,375"
  case "$n" in *1067x600) SIZE="1067,600";; *1920x1080) SIZE="1920,1080";; *1024x768) SIZE="1024,768";; *812x375) SIZE="812,375";; esac
  "/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe" --headless=new --disable-gpu --hide-scrollbars --allow-file-access-from-files --user-data-dir="$WIN/perfil" --force-device-scale-factor=1.4 --window-size=$SIZE --screenshot="$WIN/$n.png" "file:///$WIN/$n.html" >/dev/null 2>&1
done
