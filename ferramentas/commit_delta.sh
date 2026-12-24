#!/bin/bash
# uso: commit_delta.sh <pasta dos resultados> <quantas partes> "<mensagem>"
set -e
cd /c/cardsParry
.venv-video/Scripts/python.exe -I ferramentas/importa_copia.py $(ls -t "$1"/toolu_*.txt | head -"$2") | tail -4
C:/Users/Eliabe/.rokit/tool-storage/lune-org/lune/0.11.2/lune.exe run C:/cardsParry/ferramentas/confere_sintaxe.luau C:/cardsParry/copia-studio | tail -4 || true
git add -A copia-studio ferramentas docs
git commit -q -m "$3" -m "Co-Authored-By: Claude Code <noreply@anthropic.com>"
git log --oneline | head -1
