--!strict
-- O que o jogador pode mudar no visual do Treinador. Os limites têm de bater com as listas de Lib/SpriteGen.
local L = {}
L.Order = { "hair", "hairColor", "outfit", "skin" }
L.Max = { hair = 3, hairColor = 6, outfit = 5, skin = 5 } :: { [string]: number }
L.Names = {
	hair = { pt = "Cabelo", en = "Hair" }, hairColor = { pt = "Tinta", en = "Dye" }, outfit = { pt = "Roupa", en = "Outfit" }, skin = { pt = "Pele", en = "Skin" },
} :: { [string]: { pt: string, en: string } }
-- só aceita número inteiro dentro da faixa; devolve nil se não serve
function L.clean(key: string, v: any): number?
	local max = L.Max[key]
	if not max or type(v) ~= "number" or v ~= math.floor(v) or v < 1 or v > max then return nil end
	return v
end
return L
