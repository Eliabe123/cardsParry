--!strict
local RS = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Core = script.Parent.Parent.Core
local Router = require(Core.NetworkRouter)
local Data = require(Core.DataService)
local Focus = require(RS.Shared.Logic.Focus)
local Ops = require(RS.Shared.Logic.CardOps)
local S = { Flag = "FocusTree" }
local RESPEC = 50
local function nearFire(pl: Player): boolean
	local r = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not r then return false end
	for _, f in CollectionService:GetTagged("Fogueira") do if (f.Position - r.Position).Magnitude <= 16 then return true end end
	return false
end
function S.init() Router.declare("FocusSet") Router.declare("TrainerNotice") end
function S.start()
	Router.register("FocusSet", { limit = { MaxRequests = 4, WindowSeconds = 1 },
		validate = function(_, d) return type(d) == "table" and type(d.uuid) == "string" and type(d.focus) == "table" end,
		handler = function(pl, d)
			local slot = Data.slot(pl)
			if not slot or pl:GetAttribute("InBattle") then return end
			local card = slot.cards[d.uuid]
			if not card then return end
			if not nearFire(pl) then return Router.send("TrainerNotice", pl, { key = "far" }) end
			local clean = {}
			for br, pick in d.focus do if type(br) == "string" and type(pick) == "string" then clean[br] = pick end end
			local ok = Focus.validate(clean, Ops.sync(card))
			if not ok then return Router.send("TrainerNotice", pl, { key = "badfocus" }) end
			-- só cobra quando um galho feito sai ou muda; acrescentar galho é de graça
			local old = card.focus or {}
			local undo, same = false, true
			for br, pick in old do if clean[br] ~= pick then undo = true same = false end end
			for br, pick in clean do if old[br] ~= pick then same = false end end
			if same then return end
			if undo then
				if slot.gold < RESPEC then return Router.send("TrainerNotice", pl, { key = "poor" }) end
				slot.gold -= RESPEC
			end
			card.focus = clean
			Data.save(pl, false) Data.push(pl)
			Router.send("TrainerNotice", pl, { key = "focus" })
		end })
end
return S
