#!/bin/bash
# Obra G4 (Mundo): fotografa os dez passos no mapa com o Edge sem janela. uso: bash G4_mundo_foto.sh <pasta com as páginas de G4_mundo_foto>
WIN=$(cygpath -m "$1")
for f in "$1"/G4_*.html; do
  n=$(basename "$f" .html)
  "/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe" --headless=new --disable-gpu --hide-scrollbars --allow-file-access-from-files --user-data-dir="$WIN/perfil" --force-device-scale-factor=1 --window-size=900,500 --screenshot="$WIN/$n.png" "file:///$WIN/$n.html" >/dev/null 2>&1
done
