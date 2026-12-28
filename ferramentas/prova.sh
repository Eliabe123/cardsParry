#!/bin/bash
# Uma prova por vez no PC inteiro, mesmo com vários construtores trabalhando: espera a vez, espera ter memória e roda em prioridade baixa.
# uso: bash /c/cardsParry/ferramentas/prova.sh <copia, ex. C:/cardsParry/.obra/g4_tela> <teste> [argumentos]     (LINHAS=60 na frente mostra mais linhas)
# a saída inteira fica em <copia>/bancada/_saida_<teste>.txt
COPIA="$1"; T="$2"; shift 2
cd "$COPIA/bancada" || exit 1
FILA=/c/cardsParry/.obra/.fila_da_prova
espera=0
until mkdir "$FILA" 2>/dev/null; do
  # dono morto (mais de 15 min) solta a fila
  [ -d "$FILA" ] && [ $(( $(date +%s) - $(stat -c %Y "$FILA" 2>/dev/null || date +%s) )) -gt 900 ] && rmdir "$FILA" 2>/dev/null && continue
  sleep 3; espera=$((espera+3))
  [ $espera -gt 1500 ] && { echo "<<< fila cheia ha 25 min: tente depois"; exit 3; }
done
trap 'rmdir "$FILA" 2>/dev/null' EXIT INT TERM
livre() { powershell.exe -NoProfile -Command "[int]((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory/1KB)" | tr -d '\r'; }
for vez in $(seq 1 40); do
  M=$(livre); [ "${M:-9999}" -ge 1800 ] && break
  [ $vez = 1 ] && echo "(so $M MB livres: esperando memoria)"
  sleep 15
done
[ "${M:-9999}" -lt 1800 ] && { echo "<<< sem memoria ($M MB livres): NAO rodei"; exit 4; }
powershell.exe -NoProfile -Command "(Get-Process -Id $(cat /proc/$$/winpid)).PriorityClass='BelowNormal'" 2>/dev/null
S="_saida_$(echo "$T $*" | tr ' /' '__' | sed 's/_*$//').txt"; s=$(date +%s)
timeout "${LIMITE:-420}" ~/.rokit/tool-storage/lune-org/lune/0.11.2/lune.exe run "$T" "$@" > "$S" 2>&1; r=$?
grep -nE "^ *(FALHOU|FALHA|falhou|ERRO)|runtime error|syntax error|attempt to" "$S" | head -${LINHAS:-20} | cut -c1-300
tail -3 "$S" | cut -c1-300
echo "== $T: saida $r, $(( $(date +%s) - s )) s, $(wc -l < "$S") linhas em $COPIA/bancada/$S $([ $r = 124 ] && echo '<<< PASSOU DO TEMPO')"
exit $r
