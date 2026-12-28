#!/bin/bash
# Obra G5 (Vila): fotografa as páginas de G5_vila_foto com o Edge sem janela. uso: bash G5_vila_foto.sh <pasta>
WIN=$(cygpath -m "$1")
for f in "$1"/G5_*.html; do
  n=$(basename "$f" .html)
  case $n in G5_queda*|G5_agua|G5_fim*) S=666,374 ;; *) S=900,500 ;; esac
  "/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe" --headless=new --disable-gpu --hide-scrollbars --allow-file-access-from-files --user-data-dir="$WIN/perfil" --force-device-scale-factor=1 --window-size=$S --screenshot="$WIN/$n.png" "file:///$WIN/$n.html" >/dev/null 2>&1
done
