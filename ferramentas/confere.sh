#!/bin/bash
# Confere uma pasta de scripts: sintaxe (Lune) e nomes que não existem (Selene). uso: confere.sh [pasta] (padrão: .lab)
D="${1:-C:/cardsParry/.lab}"
cd /c/cardsParry
~/.rokit/tool-storage/lune-org/lune/0.11.2/lune.exe run C:/cardsParry/ferramentas/confere_sintaxe.luau "$D" | tail -5
~/.rokit/tool-storage/kampfkarren/selene/0.27.1/selene.exe --allow-warnings --quiet "$D/StarterPlayer" "$D/ServerScriptService" "$D/ReplicatedStorage" 2>&1 | grep "error\[" | head -40
echo "conferido: $D"
# chave fraca com peça do Roblox: o coletor apaga a anotação com a peça ainda viva (foi assim que o varal perdeu a cor, 26/12). Só estes três usos foram conferidos um a um
grep -rln '__mode' "$D/StarterPlayer" "$D/ServerScriptService" "$D/ReplicatedStorage" --include=*.luau | grep -vE 'Core/DataService.luau|Lib/Pixel.luau|Lib/UI.luau' | sed 's/^/PERIGO chave fraca: /'
