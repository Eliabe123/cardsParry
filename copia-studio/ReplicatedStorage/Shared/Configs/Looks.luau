--!strict
-- O que o jogador pode mudar no visual do Treinador. Os limites têm de bater com as listas de Lib/SpriteGen.
local Cosmetics = require(script.Parent.Cosmetics)
local L = {}
L.Order = { "hair", "hairColor", "outfit", "skin" }
L.Max = { hair = 3, hairColor = 6, outfit = 5, skin = 5 } :: { [string]: number }
L.Names = {
	hair = { pt = "Cabelo", en = "Hair" }, hairColor = { pt = "Tinta", en = "Dye" }, outfit = { pt = "Roupa", en = "Outfit" }, skin = { pt = "Pele", en = "Skin" },
} :: { [string]: { pt: string, en: string } }
-- roupa a mais: só entra na roda de quem ganhou o visual (Configs/Cosmetics)
L.Extra = { outfit = "manto" } :: { [string]: string }
-- até que número esta conta pode ir
function L.max(key: string, account: any): number
	local id = L.Extra[key]
	return L.Max[key] + (if id and Cosmetics.owns(account, id) then 1 else 0)
end
-- Cada pessoa nasce com um visual seu, sempre o mesmo para a mesma conta: num grupo de novatos ninguém é gêmeo de ninguém.
function L.first(userId: number): { [string]: number }
	local r = Random.new(userId)
	return { body = 1, hair = r:NextInteger(1, L.Max.hair), hairColor = r:NextInteger(1, L.Max.hairColor), outfit = r:NextInteger(1, L.Max.outfit), skin = 1 }
end
-- tons de Lib/SpriteGen, na mesma ordem
L.Tones = { Color3.fromRGB(255, 220, 185), Color3.fromRGB(235, 185, 140), Color3.fromRGB(190, 135, 95), Color3.fromRGB(120, 80, 55), Color3.fromRGB(245, 205, 205) }
-- o tom mais perto do avatar da pessoa; avatar verde, azul ou roxo fica com o primeiro
function L.skinFor(c: Color3): number
	local best, bd = 1, 0.35
	for i, t in L.Tones do
		local d = math.sqrt((c.R - t.R) ^ 2 + (c.G - t.G) ^ 2 + (c.B - t.B) ^ 2)
		if d < bd then best, bd = i, d end
	end
	return best
end
-- só aceita número inteiro dentro da faixa; devolve nil se não serve. Sem a conta, vale só o que é de todos.
function L.clean(key: string, v: any, account: any?): number?
	if not L.Max[key] then return nil end
	local max = L.max(key, account)
	if type(v) ~= "number" or v ~= math.floor(v) or v < 1 or v > max then return nil end
	return v
end
return L
