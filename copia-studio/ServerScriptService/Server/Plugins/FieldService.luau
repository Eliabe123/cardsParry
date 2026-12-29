--!strict
-- Ajuda das cartas no mapa: "Pé Ligeiro" (Cards.Species[id].field = "speed") deixa a pessoa 10% mais rápida enquanto a carta está no deck.
-- Quem decide é o servidor. O "Faro" é desenhado na tela (WorldHud) e o "Catador" entra no prêmio da luta.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local B = require(RS.Shared.Configs.BalanceConfig)
local Cards = require(RS.Shared.Configs.Cards)
local Core = script.Parent.Parent.Core
local Data = require(Core.DataService)
local S = {}
local BASE = 23 -- a câmera é alta e o mapa é grande: 16 parecia arrastado (StarterPlayer.CharacterWalkSpeed igual)
local watch: { [Player]: { RBXScriptConnection } } = {}

-- o atributo é o caminho rápido; o deck do save confirma mesmo se ele ainda não chegou
function S.carries(pl: Player, kind: string): boolean
	if pl:GetAttribute("Field_" .. kind) == true then return true end
	local slot = Data.slot(pl)
	if not slot then return false end
	for _, uuid in slot.deck do
		local c = slot.cards[uuid]
		local sp = c and Cards.Species[c.species]
		if sp and sp.field == kind then return true end
	end
	return false
end
function S.apply(pl: Player)
	local hum = pl.Character and pl.Character:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	-- Sneak = na ponta dos pés, perto de uma criatura que dorme ao lado de um baú (FindService)
	local want = (pl:GetAttribute("Sneak") :: number?) or BASE * (if S.carries(pl, "speed") then B.Field.Speed else 1)
	if math.abs(hum.WalkSpeed - want) > 0.01 then hum.WalkSpeed = want end
end

function S.start()
	local function join(pl: Player)
		if watch[pl] then return end
		watch[pl] = {
			pl:GetAttributeChangedSignal("Field_speed"):Connect(function() S.apply(pl) end),
			pl.CharacterAdded:Connect(function(ch) ch:WaitForChild("Humanoid", 10) S.apply(pl) end),
		}
		S.apply(pl)
	end
	Players.PlayerAdded:Connect(join)
	for _, pl in Players:GetPlayers() do join(pl) end
	Players.PlayerRemoving:Connect(function(pl)
		for _, c in watch[pl] or {} do c:Disconnect() end
		watch[pl] = nil
	end)
	-- mudou o deck, trocou de aventura, nasceu de novo: uma conferida leve pega todos os casos
	task.spawn(function()
		while true do
			task.wait(2)
			for _, pl in Players:GetPlayers() do S.apply(pl) end
		end
	end)
end
return S
