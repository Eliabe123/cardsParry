--!strict
-- Menu de exploração (tecla M): Fogueira, Treinador, Loja, Álbum. Todo pedido passa pelo servidor.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Input = require(Lib.Input)
local Net = require(RS.Shared.NetClient)
local Text = require(RS.Shared.Configs.Text)
local Cards = require(RS.Shared.Configs.Cards)
local Gear = require(RS.Shared.Configs.Gear)
local Talents = require(RS.Shared.Configs.Talents)
local Story = require(RS.Shared.Configs.Story)
local DataC = require(script.Parent.DataController)
local DeckV = require(RS.Shared.Logic.DeckValidator)
local Focus = require(RS.Shared.Logic.Focus)
local T = UI.T
local H = {}
local gui: ScreenGui
local win: Frame
local body: Frame
local tab = "camp"
local open = false
local menuBtn: TextButton? = nil -- botão 'Menu (M)': some enquanto a janela está aberta (em celular estreito cobria o X)
local lp = Players.LocalPlayer
local NOTICE = {
	far = "Chegue perto da fogueira ou da banca.", rested = "Você descansou. Frasco cheio.", locked = "Você ainda não tem isso.", poor = "Ouro insuficiente.", cooked = "Refeição pronta! Dura 30 minutos.",
	owned = "Você já tem isso.", bought = "Comprado!", notalent = "Sem Talento novo por enquanto. Suba de nível.", talent = "Talento aprendido!", baddeck = "Deck inválido.", focus = "Focus salvo.", badfocus = "Combinação inválida (pontos, Sync ou galho).",
}

local function clear() for _, c in body:GetChildren() do c:Destroy() end end
local function nm(t: any): string return Text.pick(t) end
local function list(): Frame
	local f = UI.new("ScrollingFrame", body, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y })
	UI.new("UIListLayout", f, { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder })
	return f :: any
end
local function row(parent: Instance, text: string, btn: string?, cb: (() -> ())?, order: number?): Frame
	local r = UI.frame(parent, { Size = UDim2.new(1, -8, 0, 52), BackgroundColor3 = T.panel2, LayoutOrder = order or 0 })
	UI.new("UICorner", r, { CornerRadius = UDim.new(0, 6) })
	UI.label(r, text, { Size = UDim2.new(1, -130, 1, 0), Position = UDim2.fromOffset(8, 0), TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left })
	if btn and cb then UI.button(r, btn, cb, { Size = UDim2.fromOffset(112, 44), Position = UDim2.new(1, -118, 0.5, -22), TextSize = 14 }) end
	return r
end

local function campTab(s: any)
	local l = list()
	row(l, ("Frasco: %d carga(s). Descansar enche o Frasco e cura as cartas."):format(s.campfire.flask), "Descansar", function() Net.fire("CampRest", true) end, 1)
	-- Refeições: preço e efeito vêm do servidor (TrainerService.MEALS); aqui só os botões
	local meal = s.campfire.meal
	local left = if meal and meal.untilTime then math.max(0, math.ceil((meal.untilTime - os.time()) / 60)) else 0
	if left > 0 then
		local names = { stew = "Ensopado", roast = "Assado", tea = "Chá" }
		row(l, ("Refeição ativa: %s (mais %d min)."):format(names[meal.id] or meal.id, left), nil, nil, 3)
	end
	for i, d in { { "stew", "Ensopado (30 ouro): vida +10%" }, { "roast", "Assado (30 ouro): Postura +8%" }, { "tea", "Chá (20 ouro): Frasco cura +20%" } } do
		row(l, d[2], "Cozinhar", function() Net.fire("Cook", { id = d[1] }) end, 3 + i)
	end
	local cards = {}
	for u, c in s.cards do table.insert(cards, { u = u, c = c }) end
	table.sort(cards, function(a, b) return a.u < b.u end)
	local inDeck: { [string]: boolean } = {}
	for _, u in s.deck do inDeck[u] = true end
	local res = DeckV.validate(s.deck, s.cards, s.trainer.level)
	row(l, ("Deck: %d/6 cartas. Custo %d/%d."):format(#s.deck, res.cost, res.limit), nil, nil, 2)
	for i, e in cards do
		local sp = Cards.Species[e.c.species]
		local inD = inDeck[e.u]
		row(l, ("%s%s  Sync %d  Nv%d"):format(if inD then "● " else "○ ", nm(sp.name), e.c.sync, e.c.level or 1), if inD then "Tirar" else "Pôr no deck", function()
			local nd = table.clone(s.deck)
			local at = table.find(nd, e.u)
			if at then table.remove(nd, at) else table.insert(nd, e.u) end
			Net.fire("SetDeck", { deck = nd })
		end, 10 + i)
	end
end

local function trainerTab(s: any)
	local l = list()
	local tr = s.trainer
	row(l, ("Nível %d   XP %d   Ouro %d   Selos %d"):format(tr.level, tr.xp, s.gold, s.seals), nil, nil, 1)
	for i, id in Gear.WeaponOrder do
		local w = Gear.Weapons[id]
		local owned = id == "crossbow" or s.flags["own_" .. id]
		row(l, ("%s %s — %s"):format(if tr.weapon == id then "▶" else " ", nm(w.name), nm(w.desc)), if owned and tr.weapon ~= id then "Equipar" else nil, function() Net.fire("EquipWeapon", { id = id }) end, 10 + i)
	end
	for i, id in Gear.RelicOrder do
		local r = Gear.Relics[id]
		if s.flags["relic_" .. id] then
			local on = table.find(tr.relics, id)
			row(l, ("%s %s — %s"):format(if on then "◆" else "◇", nm(r.name), nm(r.desc)), if on then "Tirar" else "Equipar", function()
				if on then Net.fire("EquipRelic", { id = "", idx = on }) else Net.fire("EquipRelic", { id = id, idx = if #tr.relics >= 2 then 2 else #tr.relics + 1 }) end
			end, 30 + i)
		end
	end
	if tr.past == "" then
		row(l, "Seu passado (muda falas e dá bônus em um contrato):", nil, nil, 40)
		for i, id in Story.PastOrder do row(l, nm(Story.Past[id]), "Escolher", function() Net.fire("SetPast", { id = id }) end, 40 + i) end
	else
		row(l, "Passado: " .. nm(Story.Past[tr.past]), nil, nil, 40)
	end
	do
		local look = { { "body", "Corpo", 4 }, { "hair", "Cabelo", 4 }, { "outfit", "Roupa", 4 }, { "skin", "Pele", 4 }, { "hairColor", "Cor do cabelo", 5 } }
		for i, e in look do
			local cur = tr.appearance[e[1]] or 1
			row(l, ("Visual — %s: %d/%d"):format(e[2], cur, e[3]), "Próximo", function() local ap = table.clone(tr.appearance) ap[e[1]] = cur % e[3] + 1 Net.fire("SetAppearance", ap) end, 45 + i)
		end
	end
	local allowed = math.min(20, math.floor(tr.level / 2))
	row(l, ("Talentos %d/%d"):format(#tr.talents, allowed), if #tr.talents < allowed and #tr.talentRolls == 0 then "Escolher novo" else nil, function() Net.fire("OfferTalents", true) end, 50)
	for i, id in tr.talents do
		local t = Talents.Talents[id]
		row(l, ("★ %s — %s"):format(nm(t.name), nm(t.desc)), nil, nil, 51 + i)
	end
	if #tr.talentRolls > 0 then
		row(l, "Escolha 1 destes (outro sorteio custa 80 ouro):", "Sortear de novo", function() Net.fire("RerollTalents", true) end, 70)
		for i, id in tr.talentRolls do
			local t = Talents.Talents[id]
			row(l, ("%s — %s"):format(nm(t.name), nm(t.desc)), "Aprender", function() Net.fire("ChooseTalent", { id = id }) end, 70 + i)
		end
	end
end

local function shopTab(s: any)
	local l = list()
	row(l, ("Ouro: %d. Fale com a banca da Dona Brasa (chegue perto)."):format(s.gold), nil, nil, 1)
	row(l, "Carta de Selo (+1)  —  40", "Comprar", function() Net.fire("Buy", { item = "seal" }) end, 2)
	for i, el in { "Fire", "Water", "Wind", "Earth", "Lightning" } do
		row(l, ("Óleo de %s (3 lutas)  —  60"):format(Gear.Oils[el]), "Comprar", function() Net.fire("Buy", { item = "oil", element = el }) end, 3 + i)
	end
	row(l, "Funda Veloz  —  250", "Comprar", function() Net.fire("Buy", { item = "sling" }) end, 20)
	row(l, "Arco Curto  —  250", "Comprar", function() Net.fire("Buy", { item = "bow" }) end, 21)
	for i, id in Gear.RelicOrder do
		local r = Gear.Relics[id]
		row(l, ("%s — %s  —  180"):format(nm(r.name), nm(r.desc)), "Comprar", function() Net.fire("Buy", { item = id }) end, 30 + i)
	end
end

local focusUuid: string? = nil
local function focusTab(s: any)
	local l = list()
	if not focusUuid or not s.cards[focusUuid] then
		row(l, "Escolha uma carta. Sync alto abre mais galhos; os pontos não dão para a árvore toda.", nil, nil, 1)
		local i = 1
		for u, c in s.cards do
			i += 1
			row(l, ("%s  Sync %d  (%d pontos)"):format(nm(Cards.Species[c.species].name), c.sync, Focus.points(c.sync)), "Abrir", function() focusUuid = u render() end, i)
		end
		return
	end
	local c = s.cards[focusUuid]
	local cur: { [string]: string } = table.clone(c.focus or {})
	local pts = Focus.points(c.sync)
	row(l, ("%s — Sync %d — pontos %d/%d. Mudar um Focus já feito custa 50 ouro."):format(nm(Cards.Species[c.species].name), c.sync, Focus.spent(cur), pts), "Voltar", function() focusUuid = nil render() end, 1)
	for i, br in Focus.Order do
		local def = Focus.Branches[br]
		for _, k in { "a", "b" } do
			local p = def.picks[k]
			local bonus = (if p.atk then ("+%d%% ATK "):format(p.atk * 100) else "") .. (if p.hp then ("+%d%% Vida"):format(p.hp * 100) else "")
			local on = cur[br] == k
			local locked = c.sync < def.minSync
			row(l, ("%s [%s | custo %d | Sync %d+]  %s  %s"):format(if on then "●" else "○", br, def.cost, def.minSync, nm(p.name), bonus), if locked then nil else (if on then "Tirar" else "Pôr"), function()
				local nf = table.clone(cur)
				nf[br] = if on then nil else k
				Net.fire("FocusSet", { uuid = focusUuid, focus = nf })
			end, 10 + i * 3 + (if k == "a" then 0 else 1))
		end
	end
end

local party: { { name: string, leader: boolean } } = {}
local daily: any = nil
local function partyTab(s: any)
	local l = list()
	if #party > 0 then
		row(l, "Seu grupo:", "Sair do grupo", function() Net.fire("PartyLeave", true) end, 1)
		for i, m in party do row(l, (if m.leader then "★ " else "• ") .. m.name, nil, nil, 1 + i) end
	else
		row(l, "Chegue perto de um amigo e chame. Máximo de 4.", nil, nil, 1)
	end
	local i = 10
	for _, p in Players:GetPlayers() do
		if p ~= lp then
			i += 1
			row(l, p.DisplayName, "Convidar", function() Net.fire("PartyInvite", { userId = p.UserId }) end, i)
		end
	end
	row(l, "Memória do Dia: um Boss igual para todos, uma vez por dia, perto da fogueira.", "Ver desafio", function() Net.fire("DailyStart", { info = true }) end, 40)
	if daily then
		row(l, ("Hoje: %s (nível %d). %s"):format(nm(daily.boss), daily.level, if daily.claimed then "Prêmio de hoje já coletado." else "Prêmio da 1ª vitória: 300 ouro + 3 Selos."), "Lutar", function() Net.fire("DailyStart", true) H.toggle(false) end, 41)
		for j, e in daily.board do row(l, ("%d. %s — %d turnos"):format(j, e.name, e.turns), nil, nil, 42 + j) end
	end
end

local function albumTab(s: any)
	local l = list()
	local seen, cap = 0, 0
	for id in s.album.seen do seen += 1 end
	for id in s.album.captured do cap += 1 end
	row(l, ("Álbum: %d vistas, %d capturadas de %d espécies."):format(seen, cap, #Cards.Order), nil, nil, 1)
	for i, id in Cards.Order do
		local sp = Cards.Species[id]
		local has = s.album.seen[id]
		local line = if has then ("%s  [%s/%s]  %s%s"):format(nm(sp.name), Text.get(sp.element), Text.get(sp.class), if s.album.captured[id] then "capturada" else "vista", if s.album.weakness[id] then "  • fraqueza revelada" else "") else "???"
		row(l, line, nil, nil, 10 + i)
	end
end

local function render()
	if not open then return end
	local s = DataC.slot()
	if not s then return end
	clear()
	if tab == "camp" then campTab(s) elseif tab == "trainer" then trainerTab(s) elseif tab == "shop" then shopTab(s) elseif tab == "party" then partyTab(s) elseif tab == "focus" then focusTab(s) else albumTab(s) end
end

function H.toggle(v: boolean?)
	open = if v == nil then not open else v
	win.Visible = open
	if menuBtn then menuBtn.Visible = not open and lp:GetAttribute("InBattle") == nil end
	if open then render() end
end

function H.start()
	gui = UI.gui("Hub", 20)
	UI.scaleToFit(gui, 820, 400)
	win = UI.panel(gui, { Size = UDim2.fromOffset(560, 320), Position = UDim2.new(0.5, -280, 0.5, -160), Visible = false })
	local bar = UI.frame(win, { Size = UDim2.new(1, -16, 0, 46), Position = UDim2.fromOffset(8, 6), BackgroundTransparency = 1 })
	UI.new("UIListLayout", bar, { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6) })
	for _, t in { { "camp", "Fogueira" }, { "trainer", "Treinador" }, { "shop", "Loja" }, { "album", "Álbum" }, { "party", "Grupo" }, { "focus", "Focus" } } do
		UI.button(bar, t[2], function() tab = t[1] render() end, { Size = UDim2.fromOffset(78, 44), TextSize = 14 })
	end
	UI.button(bar, "X", function() H.toggle(false) end, { Size = UDim2.fromOffset(44, 44), TextSize = 14 })
	body = UI.frame(win, { Size = UDim2.new(1, -16, 1, -66), Position = UDim2.fromOffset(8, 58), BackgroundTransparency = 1 })
	Input.onPressed("Menu", function() if lp:GetAttribute("InBattle") == nil then H.toggle() end end)
	local mb = UI.button(gui, "Menu (M)", function() if lp:GetAttribute("InBattle") == nil then H.toggle() end end, { Size = UDim2.fromOffset(100, 44), Position = UDim2.new(1, -108, 0, 8), TextSize = 14 })
	menuBtn = mb
	lp:GetAttributeChangedSignal("InBattle"):Connect(function() local b = lp:GetAttribute("InBattle") ~= nil mb.Visible = not b and not open if b then H.toggle(false) end end)
	DataC.onChange(function() render() end)
	Net.on("PartyState", function(d) party = d.members render() end)
	Net.on("DailyInfo", function(d) daily = d render() end)
	Net.on("PartyInvited", function(d)
		local f = UI.panel(gui, { Size = UDim2.fromOffset(300, 80), Position = UDim2.new(0.5, -150, 0, 60) })
		UI.label(f, d.from .. " convidou você para o grupo.", { Size = UDim2.new(1, -10, 0, 30), Position = UDim2.fromOffset(5, 4), TextSize = 14, TextXAlignment = Enum.TextXAlignment.Center })
		UI.button(f, "Aceitar", function() Net.fire("PartyAccept", true) f:Destroy() end, { Size = UDim2.fromOffset(120, 30), Position = UDim2.fromOffset(20, 40), TextSize = 14 })
		UI.button(f, "Recusar", function() f:Destroy() end, { Size = UDim2.fromOffset(120, 30), Position = UDim2.fromOffset(160, 40), TextSize = 14 })
		task.delay(30, function() if f.Parent then f:Destroy() end end)
	end)
	Net.on("TrainerNotice", function(d)
		local msg = NOTICE[d.key]
		if msg then UI.toast(msg, if d.key == "poor" or d.key == "far" or d.key == "locked" or d.key == "baddeck" then T.bad else T.good, 2.4) end
	end)
end
return H
