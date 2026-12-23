--!strict
-- Regras puras da coleção: Sync que vale na luta, fundir repetidas e soltar carta.
local B = require(script.Parent.Parent.Configs.BalanceConfig)
local Cards = require(script.Parent.Parent.Configs.Cards)
local Sync = require(script.Parent.SyncRate)
local O = {}
-- Sync de nascença + uso + fusão. É este número que abre galhos do Focus e o Ápice.
function O.sync(card: any): number return Sync.effective(card.sync, card.affinity or 0, card.fusion or 0) end

function O.inDeck(slot: any, uuid: string): boolean return table.find(slot.deck, uuid) ~= nil end

-- Funde "copy" dentro de "keep". Devolve ok e o motivo.
function O.canFuse(slot: any, keep: string, copy: string): (boolean, string?)
	local a, b = slot.cards[keep], slot.cards[copy]
	if not a or not b then return false, "missing" end
	if keep == copy then return false, "same" end
	if a.species ~= b.species then return false, "species" end
	if O.inDeck(slot, copy) then return false, "indeck" end
	if a.sync >= 100 or (a.fusion or 0) >= B.SyncRate.MaxFusionBonus then return false, "maxed" end
	if O.sync(a) >= B.SyncRate.MaxWithBonus then return false, "maxed" end
	return true, nil
end
-- A melhor cópia para gastar: fora do deck, sem brilho, a de menor Sync. Nunca escolhe uma brilhante ou melhor que a que fica.
function O.bestCopy(slot: any, keep: string): string?
	local k = slot.cards[keep]
	if not k then return nil end
	local best: string?, bs = nil, math.huge
	for u, c in slot.cards do
		if u ~= keep and not c.shiny and O.canFuse(slot, keep, u) and c.sync <= k.sync then
			local s = O.sync(c)
			if s < bs or (s == bs and best ~= nil and u < best) then best, bs = u, s end
		end
	end
	return best
end
O.ReleaseGold = { Common = 8, Rare = 20, Epic = 45 } :: { [string]: number }
function O.canRelease(slot: any, uuid: string): (boolean, string?)
	local c = slot.cards[uuid]
	if not c then return false, "missing" end
	if O.inDeck(slot, uuid) then return false, "indeck" end
	if not O.ReleaseGold[Cards.Species[c.species].rarity] then return false, "unique" end
	-- carta de história, amizade ou Boss só existe uma vez: não dá para soltar
	if Cards.Species[c.species].source ~= "map" then return false, "unique" end
	return true, nil
end
return table.freeze(O)
