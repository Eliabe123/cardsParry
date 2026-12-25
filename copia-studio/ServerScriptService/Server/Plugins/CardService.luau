--!strict
-- Coleção: fundir repetidas (+1 de Sync por cópia, até +10) e soltar cartas. Só perto da fogueira.
local RS = game:GetService("ReplicatedStorage")
local Core = script.Parent.Parent.Core
local Router = require(Core.NetworkRouter)
local Data = require(Core.DataService)
local Fires = require(Core.Fires)
local Ops = require(RS.Shared.Logic.CardOps)
local Cards = require(RS.Shared.Configs.Cards)
local S = {}

-- Devolvem a chave do aviso. Separadas do Remote para os testes chamarem direto.
function S.fuse(pl: Player, keep: string, copy: string?): string?
	local slot = Data.slot(pl)
	if not slot or pl:GetAttribute("InBattle") then return nil end
	if not Fires.near(pl) then return "far" end
	local use = copy or Ops.bestCopy(slot, keep)
	if not use then return "nocopy" end
	local ok, why = Ops.canFuse(slot, keep, use)
	if not ok then return if why == "maxed" then "fusemax" else "nocopy" end
	local card = slot.cards[keep]
	card.fusion = (card.fusion or 0) + 1
	if slot.cards[use].paidOrigin then card.paidOrigin = true end -- a marca de sorte paga passa para quem recebeu a cópia
	if not card.relic then card.relic = slot.cards[use].relic end -- e a passiva aprendida que morava na cópia não se perde
	Data.removeCard(pl, use)
	Data.save(pl, false)
	return "fused"
end
function S.release(pl: Player, uuid: string): string?
	local slot = Data.slot(pl)
	if not slot or pl:GetAttribute("InBattle") then return nil end
	if not Fires.near(pl) then return "far" end
	local ok, why = Ops.canRelease(slot, uuid)
	if not ok then return if why == "indeck" then "indeck" else "unique" end
	local gold = Ops.ReleaseGold[Cards.Species[slot.cards[uuid].species].rarity]
	if not Data.removeCard(pl, uuid) then return nil end
	Data.gold(pl, gold, "soltar")
	Data.save(pl, false)
	return "released"
end
function S.init() for _, n in { "CardFuse", "CardRelease", "TrainerNotice" } do Router.declare(n) end end
function S.start()
	local function reg(name: string, flag: string, fn: (Player, any) -> string?)
		Router.register(name, {
			flag = flag,
			limit = { MaxRequests = 4, WindowSeconds = 1 },
			validate = function(_, d) return type(d) == "table" and type(d.uuid) == "string" and #d.uuid < 64 end,
			handler = function(pl, d)
				local key = fn(pl, d)
				if key then Router.send("TrainerNotice", pl, { key = key }) end
			end,
		})
	end
	reg("CardFuse", "Fusion", function(pl, d) return S.fuse(pl, d.uuid, nil) end)
	reg("CardRelease", "Fogueira", function(pl, d) return S.release(pl, d.uuid) end)
end
return S
