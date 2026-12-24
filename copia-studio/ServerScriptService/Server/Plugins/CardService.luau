--!strict
-- Coleção: fundir repetidas (+1 de Sync por cópia, até +10) e soltar cartas. Só perto da fogueira.
local RS = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Core = script.Parent.Parent.Core
local Router = require(Core.NetworkRouter)
local Data = require(Core.DataService)
local Ops = require(RS.Shared.Logic.CardOps)
local Cards = require(RS.Shared.Configs.Cards)
local S = { Flag = "Fogueira" }

local function nearFire(pl: Player): boolean
	local r = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not r then return false end
	for _, f in CollectionService:GetTagged("Fogueira") do if (f.Position - r.Position).Magnitude <= 16 then return true end end
	return false
end
-- Devolvem a chave do aviso. Separadas do Remote para os testes chamarem direto.
function S.fuse(pl: Player, keep: string, copy: string?): string?
	local slot = Data.slot(pl)
	if not slot or pl:GetAttribute("InBattle") then return nil end
	if not nearFire(pl) then return "far" end
	local use = copy or Ops.bestCopy(slot, keep)
	if not use then return "nocopy" end
	local ok, why = Ops.canFuse(slot, keep, use)
	if not ok then return if why == "maxed" then "fusemax" else "nocopy" end
	local card = slot.cards[keep]
	card.fusion = (card.fusion or 0) + 1
	Data.removeCard(pl, use)
	Data.save(pl, false)
	return "fused"
end
function S.release(pl: Player, uuid: string): string?
	local slot = Data.slot(pl)
	if not slot or pl:GetAttribute("InBattle") then return nil end
	if not nearFire(pl) then return "far" end
	local ok, why = Ops.canRelease(slot, uuid)
	if not ok then return if why == "indeck" then "indeck" else "unique" end
	slot.gold += Ops.ReleaseGold[Cards.Species[slot.cards[uuid].species].rarity]
	Data.removeCard(pl, uuid)
	Data.save(pl, false)
	return "released"
end
function S.init() for _, n in { "CardFuse", "CardRelease", "TrainerNotice" } do Router.declare(n) end end
function S.start()
	local function reg(name: string, fn: (Player, any) -> string?)
		Router.register(name, {
			limit = { MaxRequests = 4, WindowSeconds = 1 },
			validate = function(_, d) return type(d) == "table" and type(d.uuid) == "string" and #d.uuid < 64 end,
			handler = function(pl, d)
				local key = fn(pl, d)
				if key then Router.send("TrainerNotice", pl, { key = key }) end
			end,
		})
	end
	reg("CardFuse", function(pl, d) return S.fuse(pl, d.uuid, nil) end)
	reg("CardRelease", function(pl, d) return S.release(pl, d.uuid) end)
end
return S
