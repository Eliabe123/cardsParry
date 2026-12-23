--!strict
-- #05 Primeira luta guiada: curta, com captura garantida, e só depois o jogador escolhe passado e nome.
local Core = script.Parent.Parent.Core
local Router = require(Core.NetworkRouter)
local Data = require(Core.DataService)
local Registry = require(Core.Registry)
local S = { Flag = "Tutorial" }
function S.init() Router.declare("TutorialStart") Router.declare("TutorialDone") end
function S.start()
	Router.register("TutorialStart", { limit = { MaxRequests = 2, WindowSeconds = 3 }, validate = function(_, d) return d == true or type(d) == "table" end, handler = function(pl, d)
		local slot = Data.slot(pl)
		local Combat = Registry.CombatService
		if not slot or not Combat or pl:GetAttribute("InBattle") then return end
		if type(d) == "table" and d.skip then
			slot.tutorialDone = true Data.touch(pl) Data.push(pl)
			Router.send("TutorialDone", pl, { skipped = true })
			return
		end
		if slot.tutorialDone then return end
		Combat.begin({ pl }, { kind = "mob", species = "gotinha", level = 1, firstStrike = true, tutorial = true, onEnd = function(result: string)
			if result == "Victory" or result == "Captured" then
				slot.tutorialDone = true Data.save(pl, false) Data.push(pl)
				Router.send("TutorialDone", pl, { skipped = false })
			end
		end })
	end })
end
return S
