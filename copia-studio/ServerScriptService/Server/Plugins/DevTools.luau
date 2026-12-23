--!strict
-- Ferramentas do painel de teste. Só existem no Studio. Cada Issue acrescenta o seu botão no cliente.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Router = require(script.Parent.Parent.Core.NetworkRouter)
local Data = require(script.Parent.Parent.Core.DataService)
local Registry = require(script.Parent.Parent.Core.Registry)
local Cards = require(RS.Shared.Configs.Cards)
local CM = require(RS.Shared.Logic.CombatMath)
local D = {}
function D.start()
	if not RunService:IsStudio() then return end
	Router.register("DevCommand", {
		limit = { MaxRequests = 10, WindowSeconds = 1 },
		validate = function(_, d) return type(d) == "table" and type(d.cmd) == "string" end,
		handler = function(pl, d)
			local slot = Data.slot(pl)
			if not slot then return end
			local C = Registry.CombatService
			if d.cmd == "battle" then
				local spec
				if d.boss then spec = { kind = "boss", bossId = d.boss, level = require(RS.Shared.Configs.Enemies).Bosses[d.boss].level }
				else spec = { kind = "mob", species = d.species or "gotinha", level = d.level or slot.trainer.level, elite = d.elite, firstStrike = d.first == true } end
				if C then C.begin({ pl }, spec) end
			elseif d.cmd == "level" and type(d.level) == "number" then
				slot.trainer.level = math.clamp(d.level, 1, 20) slot.trainer.xp = 0 Data.touch(pl)
			elseif d.cmd == "give" and type(d.species) == "string" and Cards.Species[d.species] then
				Data.addCard(pl, Data.newCard(d.species, { origin = "dev" }), "dev")
			elseif d.cmd == "gold" then slot.gold += 500 slot.seals += 10 Data.touch(pl)
			elseif d.cmd == "reset" then Data.restoreTestProfile(pl)
			elseif d.cmd == "fillDeck" then
				for _, id in { "gotinha", "pluma", "cascalho", "fagulha" } do
					local has = false
					for _, c in slot.cards do if c.species == id then has = true end end
					if not has then Data.addCard(pl, Data.newCard(id, { origin = "dev" }), "dev") end
				end
				slot.deck = {}
				for u, c in slot.cards do if #slot.deck < 5 then table.insert(slot.deck, u) end end
				slot.vanguard = slot.deck[1]
				Data.touch(pl)
			end
		end,
	})
end
return D
