--!strict
-- O que as telas do mapa precisam saber e que muda de lugar: onde está o morador, de quem é a criatura, que ajuda a carta dá,
-- e se a pessoa pediu "Menos efeitos". Tudo em um lugar para a seta, o radar e o desenho nunca discordarem.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Text = require(RS.Shared.Configs.Text)
local Cards = require(RS.Shared.Configs.Cards)
local Enemies = require(RS.Shared.Configs.Enemies)
local W = require(RS.Shared.Configs.World)
local Rules = require(RS.Shared.Logic.WorldRules)
local Data = require(script.Parent.Parent.Controllers.DataController)
local S = {}

function S.L(pt: string, en: string): string return if Text.lang == "en" then en else pt end

-- onde o morador está agora (ele anda entre o trabalho, a fogueira e a casa)
function S.npc(id: string): Vector3
	for _, p in CollectionService:GetTagged("NpcSpot") do
		if p:GetAttribute("NpcId") == id and p:IsA("BasePart") then return p.Position end
	end
	-- longe demais: a peça dele nem existe neste aparelho. A hora do vale diz onde ele está
	local n = (W.Npcs :: any)[id]
	local clock = RS:GetAttribute("Clock")
	local place = Rules.routine(if type(clock) == "number" then clock else 12)
	return if place == "fire" then n.seat elseif place == "home" then n.home else n.pos
end

-- criatura do contrato de alguém que não sou eu nem é do meu grupo
function S.foreign(src: Instance): boolean
	local owner = src:GetAttribute("Owner")
	local me = Players.LocalPlayer
	if owner == nil or owner == me.UserId then return false end
	if src:GetAttribute("NapFor") then return true end -- a que dorme ao lado do baú é uma por pessoa: a do amigo ronca em outra hora
	if src:GetAttribute("Only") then return true end -- acontecimento de outra pessoa: nem o grupo vê
	local mine = me:GetAttribute("PartyId")
	if mine == nil then return true end
	for _, p in Players:GetPlayers() do if p.UserId == owner then return p:GetAttribute("PartyId") ~= mine end end
	return true
end

-- a carta que ajuda no mapa está no deck? O servidor avisa por atributo; sem o aviso, o próprio deck responde
function S.carries(kind: string): boolean
	if Players.LocalPlayer:GetAttribute("Field_" .. kind) == true then return true end
	local s = Data.slot()
	if not s then return false end
	for _, uuid in s.deck do
		local c = s.cards[uuid]
		local sp = c and Cards.Species[c.species]
		if sp and sp.field == kind then return true end
	end
	return false
end

-- "Elite Veloz" · "Swift Elite"
function S.eliteName(elite: string): string
	local e = Enemies.Elites[elite]
	if not e then return S.L("Elite", "Elite") end
	return if Text.lang == "en" then e.en .. " Elite" else "Elite " .. e.pt
end

-- "Menos efeitos" das Opções. fn é chamada já com o valor de agora e de novo a cada mudança, na hora.
function S.less(): boolean
	local st = Data.settings()
	return st ~= nil and st.lowFx == true
end
function S.onLess(fn: (boolean) -> ()): () -> ()
	local last = S.less()
	fn(last)
	return Data.onChange(function()
		local now = S.less()
		if now ~= last then last = now fn(now) end
	end)
end
-- lampiões e janelas acendem antes de escurecer (a noite das regras só começa às 19h, e o mapa ficava uma hora no escuro)
function S.lamps(): boolean
	if RS:GetAttribute("Weather") == "Storm" then return true end
	local c = RS:GetAttribute("Clock")
	if type(c) ~= "number" then return RS:GetAttribute("Night") == true end
	return c >= 17.3 or c < 6
end
return S
