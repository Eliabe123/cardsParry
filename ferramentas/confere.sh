#!/bin/bash
# Confere uma pasta de scripts: sintaxe (Lune) e nomes que não existem (Selene). uso: confere.sh [pasta] (padrão: .lab)
D="${1:-C:/cardsParry/.lab}"
cd /c/cardsParry
~/.rokit/tool-storage/lune-org/lune/0.11.2/lune.exe run C:/cardsParry/ferramentas/confere_sintaxe.luau "$D" | tail -5
# com pouca memória o Selene morria calado e parecia "sem erro" (27/12): sem a linha Results, avisa e tenta mais uma vez
O=$(mktemp)
for vez in 1 2; do
  ~/.rokit/tool-storage/kampfkarren/selene/0.27.1/selene.exe --allow-warnings --quiet "$D/StarterPlayer" "$D/ServerScriptService" "$D/ReplicatedStorage" > "$O" 2>&1
  grep -q "^Results:" "$O" && break
  echo "<<< SELENE NAO TERMINOU (vez $vez): $(tail -1 "$O" | cut -c1-160)"
done
grep "error\[" "$O" | head -40
rm -f "$O"
echo "conferido: $D"
# chave fraca com peça do Roblox: o coletor apaga a anotação com a peça ainda viva (foi assim que o varal perdeu a cor, 26/12). Só estes três usos foram conferidos um a um
grep -rln '__mode' "$D/StarterPlayer" "$D/ServerScriptService" "$D/ReplicatedStorage" --include=*.luau | grep -vE 'Core/DataService.luau|Lib/Pixel.luau|Lib/UI.luau' | sed 's/^/PERIGO chave fraca: /'
