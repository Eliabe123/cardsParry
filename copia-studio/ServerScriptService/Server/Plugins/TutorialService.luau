--!strict
-- #05 Primeira luta guiada: curta, com captura garantida, e só depois o jogador escolhe passado e nome.
-- Dá para refazer na fogueira quando quiser, sem prêmio. Quem pede sempre recebe uma resposta: a tela da abertura espera por ela.
local Core = script.Parent.Parent.Core
local Router = require(Core.NetworkRouter)
local Data = require(Core.DataService)
local Registry = require(Core.Registry)
local Fires = require(Core.Fires)
local Configs = game:GetService("ReplicatedStorage").Shared.Configs
local Flags = require(Configs.Flags)
local B = require(Configs.BalanceConfig)
local S = {}
-- a Gotinha cai só com ataque; a Pluma é fraca contra o Fogo da carta inicial: a primeira técnica da pessoa sai FORTE
local function lesson(extra: { [string]: any }): { [string]: any }
	local spec: { [string]: any } = { kind = "mob", species = B.Lesson.Second, level = 1, firstStrike = true, tutorial = true }
	for k, v in extra do spec[k] = v end
	return spec
end
function S.init() Router.declare("TutorialStart") Router.declare("TutorialDone") Router.declare("TrainerNotice") end
function S.start()
	local function finish(pl: Player, slot: any, how: { [string]: any })
		slot.tutorialDone = true
		Data.save(pl, false) Data.push(pl)
		Router.send("TutorialDone", pl, how)
	end
	Router.register("TutorialStart", { limit = { MaxRequests = 2, WindowSeconds = 3 }, validate = function(_, d) return d == true or type(d) == "table" and (d.skip == true or d.again == true) end, handler = function(pl, d)
		local slot = Data.slot(pl)
		local Combat = Registry.CombatService
		if not slot or not Combat or pl:GetAttribute("InBattle") then return end
		if type(d) == "table" and d.again then
			if not Flags.isOn("Tutorial") then return Router.maintenance(pl) end
			if not slot.tutorialDone then return end -- a primeira vez é a de verdade
			if not Fires.near(pl) then return Router.send("TrainerNotice", pl, { key = "far" }) end
			Combat.begin({ pl }, lesson({ lesson = true }))
			return
		end
		-- pulou, já tinha feito, ou a aula está desligada: a pessoa segue para o jogo
		if type(d) == "table" or slot.tutorialDone or not Flags.isOn("Tutorial") then return finish(pl, slot, { skipped = true }) end
		local began = Combat.begin({ pl }, lesson({ onEnd = function(result: string)
			-- perder também encerra a aula: antes, quem perdia ficava sem objetivo e sem escolher o passado
			if not pl.Parent then return end
			finish(pl, slot, { skipped = false, won = result == "Victory" or result == "Captured" })
		end }))
		if not began then Router.send("TutorialDone", pl, { skipped = true }) end -- a luta não abriu: não prende ninguém; a aula volta na próxima entrada
	end })
end
return S
