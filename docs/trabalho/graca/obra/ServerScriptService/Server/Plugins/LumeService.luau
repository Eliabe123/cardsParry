--!strict
-- O Lume (docs/trabalho/graca/DESENHO.md): a pessoa venceu o Chefe, trouxe a chama e acende um braço do lampião com a própria mão.
-- Quem confere é o servidor: a chama é dela, é a próxima da ordem, e ela está ao lado do Lume. A tela só desenha (Controllers/LumeController).
local RS = game:GetService("ReplicatedStorage")
local J = require(RS.Shared.Configs.Journey)
local R = require(RS.Shared.Logic.JourneyRules)
local Core = script.Parent.Parent.Core
local Router = require(Core.NetworkRouter)
local Data = require(Core.DataService)
local Registry = require(Core.Registry)
local S = {}
local CALM = 30 -- segundos em que nenhuma criatura persegue quem está vendo a cena

local function near(pl: Player): boolean
	local r = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return r ~= nil and Vector2.new(r.Position.X - J.Pos.X, r.Position.Z - J.Pos.Z).Magnitude <= J.Near
end
-- devolve a chama acesa, ou nil e o motivo
function S.light(pl: Player): (number?, string?)
	local slot = Data.slot(pl)
	if not slot then return nil, "save" end
	if pl:GetAttribute("InBattle") then return nil, "battle" end
	if not near(pl) then return nil, "far" end
	local n = R.carrying(slot)
	if not n then return nil, "none" end
	slot.lume = n
	local Spawns = Registry.WorldSpawns
	if Spawns and Spawns.calm then Spawns.calm(pl, CALM) end
	Data.save(pl, false)
	Data.push(pl)
	return n, nil
end
function S.init()
	Router.declare("LumeLit")
	Router.register("LumeLight", {
		limit = { MaxRequests = 2, WindowSeconds = 2 }, flag = "Lume",
		validate = function(_, d) return d == true end,
		handler = function(pl: Player)
			local n = S.light(pl)
			if n then Router.send("LumeLit", pl, { flame = n }) end
		end,
	})
end
return S
