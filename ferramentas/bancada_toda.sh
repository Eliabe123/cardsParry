#!/bin/bash
# Roda todos os testes fora do Studio e mostra uma linha por teste. uso: bash bancada_toda.sh <pasta do codigo> [so estes testes]   (PAR=3 na frente roda 3 por vez, para PC com pouca memoria)
B="$1/bancada"; shift
cd "$B" || exit 1
L=~/.rokit/tool-storage/lune-org/lune/0.11.2/lune.exe
T=$(mktemp -d)
TESTES=("testes" "a_regras" "a_tela" "a_social" "liga" "luta_uma" "b1_grupo" "b1_telas" "b1_amizade" "b1_contrato" "b1_textos" "b1_aperto" "B2_criaturas" "B2_mapa" "B2_mundo" "B2_telas" "c_aventuras" "c_chaves" "c_dados" "c_grupo" "D_telas" "D_inteiro" "lixo" "vigia 1 6" "musica" "promessas" "revisao" "R1_regras" "R1_tela" "R1_aula 60" "R1_servidor 400 5" "R2_streaming" "R2_cena" "R2_roda" "R2_sentado" "R2_objetivo" "R2_mapa" "R2_historia 1 12" "R3_abuso" "R3_caos" "R3_chances" "R3_chaves" "R3_ganancia" "R3_lento" "R3_lotado" "R3_saves" "R3_saves campo 1 0" "R4_controle" "R4_sete quieto" "N1_luta" "N2_vivos" "N3_trocas" "N3_lugar" "N3_levanta" "N2_arte" "P3_conta" "G1_jornada" "G1_mapa" "G1_tela" "G2_achados" "G2_achados_mapa" "G2_achados_tela" "G2_acontece" "G2_acontece_tela" "G2_juntos" "G2_juntos_tela" "G3_lembrancas" "G3_tela" "G3_procurados" "G3_procurados_tela" "G3_mural" "G3_mural_tela" "G4_golpe" "G4_passos" "G4_passos_tela" "G4_lutas_tela" "G4_mundo" "G4_ajuda" "G5_poco" "G5_descida_tela" "G5_arena" "G5_vila" "G5_junto - 7 1" "G5_junto - 7 3")
[ $# -gt 0 ] && TESTES=("$@")
n=0
for t in "${TESTES[@]}"; do
  f="$T/$(echo $t | tr ' ' '_').txt"
  ( s=$(date +%s); timeout 420 $L run $t > "$f" 2>&1; r=$?; e=$(( $(date +%s) - s ))
    ruim=$(grep -cE "^ *(FALHOU|FALHA|falhou|ERRO)|runtime error|syntax error" "$f")
    echo "$t|saida $r|${e}s|$(grep -E "ok, |conferidos|conferidas|invariantes|provas" "$f" | tail -1 | sed 's/^ *//' | cut -c1-120)$( [ $ruim -gt 0 ] && echo " <<< $ruim linhas ruins")$( [ $r -eq 124 ] && echo " <<< NAO TERMINOU em 420 s: pode ser travamento" )$( [ $r -ne 0 ] && [ $r -ne 124 ] && [ $ruim -eq 0 ] && echo " <<< saiu com erro $r" )"
    [ $ruim -gt 0 ] && grep -E "^ *(FALHOU|FALHA|falhou|ERRO)|runtime error|syntax error" "$f" | head -6 | cut -c1-240 | sed 's/^/      /' ) &
  n=$((n+1)); [ $((n % ${PAR:-7})) -eq 0 ] && wait
done
wait
echo "arquivos em $T (cada linha marcada com tres setas e um problema)"
