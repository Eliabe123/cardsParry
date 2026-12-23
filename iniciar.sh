#!/bin/sh
# Mac e Linux: abrir o terminal nesta pasta e rodar  sh iniciar.sh
cd "$(dirname "$0")" || exit 1
exec python3 scripts/piloto.py "$@"
