#!/bin/bash
# Da obra para o Studio, sem confusão de ordem.
#   leva.sh pronto [obra]        confere e monta as partes; mostra o que colar (execute_luau, Edit) e a soma que tem de dar
#   leva.sh colado <soma> [obra] depois de colar: só espelha em copia-studio se a soma que o Studio devolveu é a da obra; guarda a obra e a bancada
cd /c/cardsParry
PY="$LOCALAPPDATA/Programs/Python/Python312/python.exe"
case "$1" in
pronto) O="${2:-C:/cardsParry/.obra/graca}"
  bash ferramentas/confere.sh "$O" 2>&1 | tail -6 | cut -c1-300
  rm -rf .obra/partes_agora; "$PY" -X utf8 ferramentas/leva_ao_studio.py C:/cardsParry/.obra/partes_agora "$O" | tail -2
  echo "tem de dar: $("$PY" -X utf8 ferramentas/soma_geral.py "$O")"; ls .obra/partes_agora/curta*.luau | xargs wc -c;;
colado) O="${3:-C:/cardsParry/.obra/graca}"
  D=$("$PY" -X utf8 ferramentas/soma_geral.py "$O" | grep -o '[0-9]*$')
  if [ "$D" != "$2" ]; then echo "NAO espelhei: Studio $2, obra $D"; exit 1; fi
  "$PY" -X utf8 ferramentas/espelha.py "$O"; mkdir -p copia-studio/bancada; cp "$O"/bancada/*.luau copia-studio/bancada/
  "$PY" -X utf8 ferramentas/guarda_obra.py "$(basename "$O")" | tail -1; "$PY" -X utf8 ferramentas/soma_geral.py;;
esac
