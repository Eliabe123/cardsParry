--!strict
-- O que os outros veem de cada pessoa no mapa: carta da frente, título, gesto, nível, ajuda das cartas e quem está sentado na fogueira.
-- Tudo em atributos do Player, escritos só aqui. Quem desenha é o mapa (obra B2) e as telas (obra D).
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Core = script.Parent.Parent.Core
local Router = require(Core.NetworkRouter)
local Data = require(Core.DataService)
local Fires = require(Core.Fires)
local Cards = require(RS.Shared.Configs.Cards)
local Cosmetics = require(RS.Shared.Configs.Cosmetics)
local Flags = require(RS.Shared.Configs.Flags)
local S = {}
local FIELDS = { "speed", "radar", "gather" }
local resting: { [Player]: Vector3 } = {}
local emotes: { [Player]: { n: number, at: number } } = {}

local function put(pl: Player, k: string, v: any) if pl:GetAttribute(k) ~= v then pl:SetAttribute(k, v) end end
-- "bolha" ou "bolha*" (brilhante); nil sem carta
function S.front(slot: any): string?
	local c = slot.vanguard and slot.cards[slot.vanguard]
	return c and (c.species .. (if c.shiny then "*" else "")) or nil
end
function S.fields(slot: any): { [string]: boolean }
	local on = {}
	for _, u in slot.deck do
		local c = slot.cards[u]
		local sp: any = c and Cards.Species[c.species]
		if sp and sp.field then on[sp.field] = true end
	end
	return on
end
-- chamado a cada mudança do save que vai para a tela (o mesmo pacote de 0,15 s do DataSnapshot)
function S.refresh(pl: Player, slot: any)
	put(pl, "Front", S.front(slot))
	put(pl, "Level", slot.trainer.level)
	-- a patente aparece embaixo do nome de quem não escolheu título (Controllers/HD2D)
	local rank = if Flags.isOn("Renown") and type(slot.renown) == "table" then slot.renown.rank else nil
	put(pl, "Rank", if rank and rank > 1 then rank else nil)
	local title = slot.look.title
	put(pl, "Title", if title and Data.owns(pl, title) then title else nil)
	local on = S.fields(slot)
	for _, f in FIELDS do put(pl, "Field_" .. f, if on[f] then true else nil) end
end

-- Sentar na fogueira: do botão Descansar até andar, conversar, sair de perto ou entrar em luta (fechar o menu não levanta)
function S.rest(pl: Player)
	local id, pos = Fires.at(pl)
	if not id or not pos then return end
	resting[pl] = pos
	put(pl, "Resting", id)
end
function S.stand(pl: Player) resting[pl] = nil put(pl, "Resting", nil) end

-- id = false tira. Devolve a chave do aviso ou nil
function S.setLook(pl: Player, kind: "title" | "frame", id: any): string?
	local slot = Data.slot(pl)
	if not slot then return nil end
	if id == false then slot.look[kind] = nil Data.touch(pl) return if kind == "title" then "titleset" else nil end
	local it = Cosmetics.Items[id]
	if not it or it.kind ~= kind or not Data.owns(pl, id) then return "locked" end
	slot.look[kind] = id
	Data.touch(pl)
	return if kind == "title" then "titleset" else nil
end
function S.emote(pl: Player, id: string): boolean
	local it = Cosmetics.Items[id]
	if not it or it.kind ~= "emote" or pl:GetAttribute("InBattle") or not Data.owns(pl, id) then return false end
	local e = emotes[pl] or { n = 0, at = -10 }
	emotes[pl] = e
	if os.clock() - e.at < 1 then return false end
	e.n += 1 e.at = os.clock()
	pl:SetAttribute("Emote", id .. ":" .. e.n)
	return true
end

function S.init() for _, n in { "HubClosed", "SetLook", "Emote", "TrainerNotice" } do Router.declare(n) end end
function S.start()
	Data.onChange(S.refresh)
	Router.register("HubClosed", { limit = { MaxRequests = 6, WindowSeconds = 1 }, validate = function(_, d) return d == true end, handler = function(pl) S.stand(pl) end })
	local function id(v: any): boolean return v == nil or v == false or type(v) == "string" and #v <= 24 end
	Router.register("SetLook", { limit = { MaxRequests = 5, WindowSeconds = 1 },
		validate = function(_, d) return type(d) == "table" and id(d.title) and id(d.frame) and (d.title ~= nil or d.frame ~= nil) end,
		handler = function(pl, d)
			for _, kind in { "title", "frame" } :: { "title" | "frame" } do
				if d[kind] ~= nil then
					local key = S.setLook(pl, kind, d[kind])
					if key then Router.send("TrainerNotice", pl, { key = key, extra = d[kind] }) end
				end
			end
		end })
	Router.register("Emote", { limit = { MaxRequests = 3, WindowSeconds = 2 },
		validate = function(_, d) return type(d) == "table" and type(d.id) == "string" and #d.id <= 24 end,
		handler = function(pl, d) S.emote(pl, d.id) end })
	Players.PlayerRemoving:Connect(function(pl) resting[pl] = nil emotes[pl] = nil end)
	task.spawn(function()
		while true do
			task.wait(0.5)
			for pl, pos in resting do
				local r = Fires.root(pl)
				if not r or pl:GetAttribute("InBattle") or (r.Position - pos).Magnitude > Fires.RANGE then S.stand(pl) end
			end
		end
	end)
end
return S
