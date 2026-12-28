--!strict
-- O que contratos, votação e amizade usam em comum: idioma, avisos, distância, grupo e entrega de prêmio.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Shared = RS.Shared
local B = require(Shared.Configs.BalanceConfig)
local Cards = require(Shared.Configs.Cards)
local W = require(Shared.Configs.World)
local Core = script.Parent.Parent.Core
local Router = require(Core.NetworkRouter)
local Data = require(Core.DataService)
local Registry = require(Core.Registry)
local C = {}
-- ouro de contrato: o passe Ganhos 2x vale aqui também, e a tela mostra o mesmo número que entra
local function gold(pl: Player, n: number): number return n * (if Registry.ShopService then Registry.ShopService.gainsMult(pl) else 1) end

-- texto { pt, en } no idioma da pessoa
function C.text(t: any, pl: Player): string
	local a = Data.account(pl)
	return if a and a.settings and a.settings.language == "en" then t.en or t.pt else t.pt
end
-- recado do narrador; title aparece em cima da frase
function C.say(pl: Player, text: string, title: string?) Router.send("Narrator", pl, { text = text, title = title }) end

function C.root(pl: Player): BasePart?
	return pl.Character and pl.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
end
-- distância no chão: subir num telhado não conta
function C.near(pl: Player, pos: Vector3, radius: number): boolean
	local r = C.root(pl)
	return r ~= nil and Vector2.new(r.Position.X - pos.X, r.Position.Z - pos.Z).Magnitude <= radius
end
-- onde o morador está AGORA (de noite ele anda até a fogueira)
function C.npcPos(id: string): Vector3
	for _, p in CollectionService:GetTagged("NpcSpot") do
		if p:GetAttribute("NpcId") == id then return (p :: BasePart).Position end
	end
	return W.Npcs[id].pos
end
function C.together(a: Player, b: Player): boolean
	local id = a:GetAttribute("PartyId")
	return a == b or (id ~= nil and id == b:GetAttribute("PartyId"))
end
-- o grupo inteiro, perto ou longe, começando pela própria pessoa
function C.team(pl: Player): { Player }
	local out = { pl }
	for _, o in Players:GetPlayers() do if o ~= pl and C.together(pl, o) then table.insert(out, o) end end
	return out
end

-- Prêmio de contrato ou de amizade. from = de quem veio a carta (ela abre em cena); sem from é entrega atrasada, só um aviso.
-- Devolve quanto ouro saiu no lugar da relíquia repetida, ou nil.
function C.give(pl: Player, r: any, origin: string, from: any?): number?
	local slot = Data.slot(pl)
	if not slot then return nil end
	local instead: number? = nil
	if r.gold then Data.gold(pl, gold(pl, r.gold), origin) end
	if r.seals then slot.seals += r.seals end
	if r.xp and Registry.CombatService then Registry.CombatService.giveXP(pl, r.xp) end
	if r.relic and not Data.giveGear(pl, "relic", r.relic, origin) then
		instead = B.Economy.Prices.relic
		Data.gold(pl, instead :: number, origin)
	end
	-- carta única de amizade ou contrato: só entra se ele ainda não conseguiu essa espécie por aqui
	if r.card and not slot.flags["card_" .. r.card] then
		slot.flags["card_" .. r.card] = true
		local card = Data.newCard(r.card, { origin = "story" })
		Data.addCard(pl, card, "story", true)
		if from then Router.send("CardGift", pl, { species = r.card, sync = card.sync, shiny = card.shiny, from = C.text(from, pl) })
		else
			local nm = Cards.Species[r.card].name
			task.delay(3, function() if pl.Parent then C.say(pl, C.text({ pt = "Carta nova: " .. nm.pt .. "!", en = "New card: " .. nm.en .. "!" }, pl)) end end)
		end
	end
	Data.touch(pl)
	return instead
end
-- Grava e mostra. A gravação pode demorar: ninguém do grupo espera pela dos outros
function C.keep(pl: Player)
	task.spawn(Data.save, pl, false)
	Data.push(pl)
end
-- "+160 de ouro · +2 Selos", para a tela dizer o que chegou
function C.prize(pl: Player, r: any, extraSeals: number?): string
	local parts = {}
	if r.gold then local g = gold(pl, r.gold) table.insert(parts, C.text({ pt = ("+%d de ouro"):format(g), en = ("+%d gold"):format(g) }, pl)) end
	local seals = (r.seals or 0) + (extraSeals or 0)
	if seals > 0 then table.insert(parts, C.text({ pt = ("+%d Selo%s"):format(seals, if seals > 1 then "s" else ""), en = ("+%d Seal%s"):format(seals, if seals > 1 then "s" else "") }, pl)) end
	return table.concat(parts, "  ·  ")
end
return C
