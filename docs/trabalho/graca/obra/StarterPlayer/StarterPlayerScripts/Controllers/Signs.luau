--!strict
-- Placas do mapa no idioma de cada um: o servidor escreve em português (etiqueta SignText) e cada tela traduz as suas.
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local Text = require(RS.Shared.Configs.Text)
local W = require(RS.Shared.Configs.World)
local J = require(RS.Shared.Configs.Journey)
local JR = require(RS.Shared.Logic.JourneyRules)
local DataC = require(script.Parent.DataController)
local Lume = require(script.Parent.LumeController)
local M = {}
local DICT: { [string]: string } = { ["Fogueira da Mata"] = "Deepwood Campfire" }
local function learn(v: any)
	if type(v) ~= "table" then return end
	if type(v.pt) == "string" and type(v.en) == "string" then DICT[v.pt] = v.en DICT[v.pt:upper()] = v.en:upper() return end
	for _, x in v do learn(x) end
end

function M.start()
	learn(W)
	local shown = ""
	local function paint(l: Instance)
		if not l:IsA("TextLabel") then return end
		local pt = l:GetAttribute("Pt") :: string?
		if not pt then pt = l.Text l:SetAttribute("Pt", pt) end
		local full = if Text.lang == "en" then DICT[pt :: string] or pt :: string else pt :: string
		l.Text = if Lume.stage() < J.LettersBack then JR.forget(full) else full -- o vale está esquecendo os nomes
	end
	CollectionService:GetInstanceAddedSignal("SignText"):Connect(paint)
	local function all() for _, l in CollectionService:GetTagged("SignText") do paint(l) end end
	DataC.onChange(function()
		if shown == Text.lang then return end
		shown = Text.lang
		all()
	end)
	Lume.onChange(all)
end
return M
