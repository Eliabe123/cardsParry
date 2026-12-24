--!strict
-- Menu de exploração (tecla M): Fogueira, Cartas, Treinador, Loja, Álbum, Grupo e Opções. Todo pedido passa pelo servidor.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Input = require(Lib.Input)
local Sfx = require(Lib.Sfx)
local Animator = require(Lib.SpriteAnimator)
local Icons = require(Lib.Icons)
local Net = require(RS.Shared.NetClient)
local B = require(RS.Shared.Configs.BalanceConfig)
local Text = require(RS.Shared.Configs.Text)
local Cards = require(RS.Shared.Configs.Cards)
local Gear = require(RS.Shared.Configs.Gear)
local Talents = require(RS.Shared.Configs.Talents)
local Story = require(RS.Shared.Configs.Story)
local Looks = require(RS.Shared.Configs.Looks)
local CM = require(RS.Shared.Logic.CombatMath)
local DeckV = require(RS.Shared.Logic.DeckValidator)
local Focus = require(RS.Shared.Logic.Focus)
local Ops = require(RS.Shared.Logic.CardOps)
local Rules = require(RS.Shared.Logic.SettingsRules)
local DataC = require(script.Parent.DataController)
local T = UI.T
local lp = Players.LocalPlayer
local H = {}

local WIN_W, WIN_H, RAIL = 614, 330, 108
local gui: ScreenGui
local win: Frame
local body: Frame
local title: TextLabel
local chips: { TextLabel } = {}
local tabBtns: { [string]: TextButton } = {}
local menuBtn: TextButton? = nil -- some enquanto a janela está aberta (em celular estreito cobria o X)
local tab = "camp"
local open = false
local pick: string? = nil -- carta aberta na aba Cartas
local albumPick: string? = nil
local scrollAt: { [string]: Vector2 } = {}
local party: { { name: string, leader: boolean } } = {}
local daily: any = nil
local dailyAsked = 0
local render: () -> ()

local function L(pt: string, en: string): string return if Text.lang == "en" then en else pt end
local function nm(t: any): string return Text.pick(t) end
local TABS = {
	{ "camp", "Fogueira", "Campfire" }, { "cards", "Cartas", "Cards" }, { "trainer", "Treinador", "Trainer" }, { "shop", "Loja", "Shop" },
	{ "album", "Álbum", "Album" }, { "party", "Grupo", "Party" }, { "options", "Opções", "Options" },
}
-- aviso do servidor: texto pt, texto en, é ruim?
local NOTICE: { [string]: { any } } = {
	far = { "Chegue perto da fogueira ou da banca.", "Get close to the campfire or the stall.", true },
	rested = { "Você descansou. Frasco cheio.", "You rested. Flask is full." },
	calmed = { "Você descansou. Frasco cheio, e as criaturas se acalmaram: a Sequência recomeça.", "You rested. Flask is full, and the creatures calmed down: your Streak starts over." },
	locked = { "Você ainda não tem isso.", "You don't have that yet.", true },
	poor = { "Ouro insuficiente.", "Not enough gold.", true },
	cooked = { "Refeição pronta! Dura 30 minutos.", "Meal ready! Lasts 30 minutes." },
	owned = { "Você já tem isso.", "You already have that.", true },
	bought = { "Comprado!", "Bought!" },
	upgraded = { "Tlim! A arma ficou mais forte.", "Clang! Your weapon is stronger." },
	maxweapon = { "Esta arma já está no máximo.", "This weapon is already maxed.", true },
	notalent = { "Sem Talento novo por enquanto. Suba de nível.", "No new Talent yet. Level up.", true },
	talent = { "Talento aprendido!", "Talent learned!" },
	pending = { "Primeiro escolha o Talento que já está na mesa.", "First pick the Talent already on the table.", true },
	swapping = { "Talento devolvido. Escolha outro.", "Talent returned. Pick another." },
	baddeck = { "Esse deck não vale: confira custo e espécies repetidas.", "Invalid deck: check cost and repeated species.", true },
	focus = { "Focus salvo.", "Focus saved." },
	badfocus = { "Não dá: faltam pontos, Sync ou o galho de baixo.", "Not possible: missing points, Sync or the lower branch.", true },
	fused = { "Cartas fundidas! +1 de Sync.", "Cards fused! +1 Sync." },
	released = { "A carta foi solta.", "The card was set free." },
	nocopy = { "Você precisa de uma repetida fora do deck.", "You need a duplicate outside the deck.", true },
	fusemax = { "Esta carta já fundiu tudo o que podia.", "This card is already fully fused.", true },
	indeck = { "Tire a carta do deck antes.", "Remove it from the deck first.", true },
	unique = { "Esta carta é única. Ela fica com você.", "This card is unique. It stays with you.", true },
}

-- ===== Peças =====
local function clear()
	for _, c in body:GetChildren() do c:Destroy() end
end
local function scroller(key: string, x: number, y: number, w: number, h: number): ScrollingFrame
	local f = UI.new("ScrollingFrame", body, { Size = UDim2.fromOffset(w, h), Position = UDim2.fromOffset(x, y), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5, ScrollBarImageColor3 = T.accent, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y })
	-- a rolagem não volta ao topo quando os dados mudam
	local id = tab .. key
	task.defer(function() if f.Parent and scrollAt[id] then f.CanvasPosition = scrollAt[id] end
		f:GetPropertyChangedSignal("CanvasPosition"):Connect(function() scrollAt[id] = f.CanvasPosition end) end)
	return f
end
local function list(key: string, x: number, y: number, w: number, h: number): ScrollingFrame
	local f = scroller(key, x, y, w, h)
	UI.new("UIListLayout", f, { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder })
	return f
end
local function off(b: TextButton) UI.off(b, true) end
local order = 0
-- linha com título, explicação e um botão à direita
local function row(parent: Instance, head: string, sub: string?, btn: string?, cb: (() -> ())?, opts: any?): Frame
	order += 1
	local o = opts or {}
	local r = UI.frame(parent, { Size = UDim2.new(1, -8, 0, 52), BackgroundColor3 = if o.on then Color3.fromRGB(66, 56, 44) else T.panel2, LayoutOrder = order })
	UI.px(r, if o.on or o.mark then T.accent else T.line)
	local right = if btn then 118 else 0
	-- desenho na ponta: um ícone ou a própria criatura
	local x = 12
	if o.icon then Icons.put(r, o.icon, 32, UDim2.fromOffset(12, 9), 2, o.tone) x = 54
	elseif o.species then Animator.new(UI.frame(r, { Size = UDim2.fromOffset(46, 46), Position = UDim2.fromOffset(8, 2), BackgroundTransparency = 1 }), { kind = "creature", species = o.species }) x = 62 end
	right += x - 10
	UI.label(r, head, { Size = UDim2.new(1, -16 - right, 0, if sub then 20 else 52), Position = UDim2.fromOffset(x, if sub then 5 else 0), TextSize = 14, Font = T.fontBold, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = sub == nil })
	if sub then UI.label(r, sub, { Size = UDim2.new(1, -16 - right, 0, 25), Position = UDim2.fromOffset(x, 25), TextSize = 12, TextColor3 = T.dim, TextYAlignment = Enum.TextYAlignment.Top }) end
	if btn then
		local b = UI.button(r, btn, cb, { Size = UDim2.fromOffset(110, 44), Position = UDim2.new(1, -114, 0.5, -22), TextSize = 13 })
		if o.coin then UI.cap(b, "coin", "mid", 18) end
		if o.off then off(b) end
		if o.mark and not o.off then UI.gold(b, true) end
	end
	return r
end
local function section(parent: Instance, text: string)
	order += 1
	UI.label(parent, text, { Size = UDim2.new(1, -8, 0, 20), TextSize = 12, Font = T.fontBold, TextColor3 = T.accent, LayoutOrder = order })
end
local function sprite(parent: Instance, spec: any, size: number, pos: UDim2, live: boolean?): any
	local h = UI.frame(parent, { Size = UDim2.fromOffset(size, size), Position = pos, AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1 })
	local an = Animator.new(h, spec)
	if live then an:track() end
	return an
end
local function darken(root: Instance)
	for _, d in root:GetDescendants() do if d:IsA("Frame") and d.BackgroundTransparency < 1 then d.BackgroundColor3 = Color3.fromRGB(84, 74, 118) end end -- mais claro que o fundo: a silhueta tem de dar vontade de descobrir
end
local function syncColor(n: number): Color3
	return if n >= 95 then T.accent elseif n >= 85 then T.trap elseif n >= 70 then T.parry else T.dim
end
-- peça de carta: desenho, nome e Sync
local function tile(parent: Instance, c: any, cb: () -> (), lead: boolean?): TextButton
	local sp = Cards.Species[c.species]
	local b = UI.button(parent, "", cb, { Size = UDim2.fromOffset(74, 80), BackgroundColor3 = sp.color:Lerp(T.bg, 0.78) })
	local s = Ops.sync(c)
	UI.label(b, nm(sp.name), { Size = UDim2.new(1, -4, 0, 14), Position = UDim2.new(0, 2, 1, -32), TextSize = 11, TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false })
	UI.label(b, "Sync " .. s, { Size = UDim2.new(1, -4, 0, 13), Position = UDim2.new(0, 2, 1, -19), TextSize = 11, Font = T.fontBold, TextColor3 = syncColor(s), TextXAlignment = Enum.TextXAlignment.Center })
	UI.label(b, tostring(sp.cost), { Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(6, 4), TextSize = 12, Font = T.fontBold, TextColor3 = T.accent, ZIndex = 3 })
	Icons.put(b, sp.element, 14, UDim2.new(1, -19, 0, 5), 3)
	if lead then Icons.put(b, "star", 14, UDim2.new(1, -19, 0, 21), 3) UI.gold(b, true) end
	return b
end

-- ===== Fogueira =====
local MEALS = {
	{ "stew", "Ensopado", "Stew", "+10% de vida", "+10% health", 30 },
	{ "roast", "Assado", "Roast", "+8% de Postura", "+8% Posture", 30 },
	{ "tea", "Chá", "Tea", "Frasco cura +20%", "Flask heals +20%", 20 },
}
local function campTab(s: any)
	local l = list("", 0, 0, 490, 268)
	row(l, L("Descansar", "Rest") .. ("   %s %s"):format(L("Frasco", "Flask"), string.rep("●", s.campfire.flask) .. string.rep("○", math.max(0, B.Combat.FlaskCharges - s.campfire.flask))), L("Enche o Frasco e cura as cartas. É de graça.", "Refills the Flask and heals the cards. Free."), L("Descansar", "Rest"), function() Net.fire("CampRest", true) end, { mark = true, icon = "camp" })
	order += 1
	local mr = UI.frame(l, { Size = UDim2.new(1, -8, 0, 92), BackgroundTransparency = 1, LayoutOrder = order })
	local meal = s.campfire.meal
	local left = if meal and meal.untilTime then math.max(0, math.ceil((meal.untilTime - os.time()) / 60)) else 0
	for i, d in MEALS do
		local on = left > 0 and meal.id == d[1]
		local f = UI.frame(mr, { Size = UDim2.new(1 / 3, -4, 1, 0), Position = UDim2.new((i - 1) / 3, if i == 1 then 0 else 2 * (i - 1), 0, 0), BackgroundColor3 = if on then Color3.fromRGB(66, 56, 44) else T.panel2 })
		UI.px(f, if on then T.accent else T.line)
		UI.label(f, L(d[2] :: string, d[3] :: string), { Size = UDim2.new(1, -16, 0, 18), Position = UDim2.fromOffset(8, 4), TextSize = 14, Font = T.fontBold })
		UI.label(f, L(d[4] :: string, d[5] :: string), { Size = UDim2.new(1, -16, 0, 16), Position = UDim2.fromOffset(8, 22), TextSize = 12, TextColor3 = T.dim })
		Icons.put(f, d[1] :: string, 30, UDim2.new(1, -40, 0, 8), 2)
		local b = UI.button(f, if on then L(("mais %d min"):format(left), ("%d min left"):format(left)) else L(("Cozinhar  %d"):format(d[6] :: number), ("Cook  %d"):format(d[6] :: number)), function() Net.fire("Cook", { id = d[1] }) end, { Size = UDim2.new(1, -12, 0, 44), Position = UDim2.new(0, 6, 1, -49), TextSize = 13 })
		if not on then UI.cap(b, "coin", "mid", 18) end
		if s.gold < (d[6] :: number) then off(b) end
	end
	for el, n in s.campfire.oils or {} do
		if n > 0 and Gear.Oils[el] then row(l, L("Óleo de ", "Oil: ") .. Text.pick(Gear.Oils[el]), L(("Sua Mira aplica %s por mais %d luta(s)."):format(Text.get(el), n), ("Your Aim applies %s for %d more fight(s)."):format(Text.get(el), n)), nil, nil, { icon = "oil", tone = Cards.Elements[el] }) end
	end
	if os.clock() - dailyAsked > 5 then dailyAsked = os.clock() Net.fire("DailyStart", { info = true }) end
	section(l, L("MEMÓRIA DO DIA", "MEMORY OF THE DAY"))
	if daily then
		row(l, ("%s   " .. Text.get("lv") .. " %d"):format(nm(daily.boss), daily.level), if daily.claimed then L("Prêmio de hoje já é seu. Lutar de novo vale pelo placar.", "Today's prize is yours. Fight again for the board.") else L("1ª vitória do dia: 300 de ouro e 3 Selos.", "First win of the day: 300 gold and 3 Seals."), L("Lutar", "Fight"), function() H.toggle(false) Net.fire("DailyStart", true) end, { species = daily.species })
		for j, e in daily.board do row(l, ("%dº  %s"):format(j, e.name), L(("%d turnos"):format(e.turns), ("%d turns"):format(e.turns))) end
	else
		row(l, L("Buscando a memória de hoje...", "Looking for today's memory..."))
	end
end

-- ===== Cartas =====
local function sendDeck(s: any, uuid: string, add: boolean, lead: string?)
	local nd = table.clone(s.deck)
	local at = table.find(nd, uuid)
	if add and not at then table.insert(nd, uuid) elseif not add and at then table.remove(nd, at) end
	Net.fire("SetDeck", { deck = nd, vanguard = lead })
end
local function cardDetail(s: any, u: string)
	local c = s.cards[u]
	local sp = Cards.Species[c.species]
	local sync = Ops.sync(c)
	local inDeck = Ops.inDeck(s, u)
	local side = UI.frame(body, { Size = UDim2.fromOffset(152, 268), BackgroundColor3 = sp.color:Lerp(T.bg, 0.8) })
	UI.px(side, T.line)
	sprite(side, { kind = "creature", species = c.species, shiny = c.shiny }, 116, UDim2.new(0.5, 0, 0, 8), true)
	UI.label(side, nm(sp.name) .. (if c.shiny then " ✦" else ""), { Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 128), TextSize = 18, Font = T.fontBold, TextXAlignment = Enum.TextXAlignment.Center })
	UI.label(side, ("%s · %s\n%s · %s %d"):format(Text.get(sp.element), Text.get(sp.class), Text.get(sp.rarity), L("custo", "cost"), sp.cost), { Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 150), TextSize = 12, TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Center })
	local bar = UI.bar(side, syncColor(sync), { Size = UDim2.new(1, -20, 0, 16), Position = UDim2.fromOffset(10, 184) })
	bar.set(sync / 100, false)
	local extra = sync - c.sync
	bar.text("Sync " .. sync .. (if extra > 0 then (" (%d+%d)"):format(c.sync, extra) else ""))
	UI.button(side, L("Voltar", "Back"), function() pick = nil render() end, { Size = UDim2.new(1, -20, 0, 44), Position = UDim2.new(0, 10, 1, -52), TextSize = 14 })

	local l = list("card" .. u, 160, 0, 330, 268)
	order += 1
	local acts = UI.frame(l, { Size = UDim2.new(1, -8, 0, 94), BackgroundTransparency = 1, LayoutOrder = order })
	local function act(i: number, text: string, cb: () -> (), on: boolean): TextButton
		local b = UI.button(acts, text, cb, { Size = UDim2.new(0.5, -3, 0, 44), Position = UDim2.new(if i % 2 == 1 then 0 else 0.5, if i % 2 == 1 then 0 else 3, 0, if i <= 2 then 0 else 50), TextSize = 13 })
		if not on then off(b) end
		return b
	end
	act(1, if inDeck then L("Tirar do deck", "Remove from deck") else L("Pôr no deck", "Add to deck"), function() sendDeck(s, u, not inDeck) end, true)
	local lead = s.vanguard == u
	act(2, if lead then L("★ Entra primeiro", "★ Goes first") else L("Entrar primeiro", "Go first"), function() if not lead then sendDeck(s, u, true, u) end end, inDeck and not lead)
	local copy = Ops.bestCopy(s, u)
	act(3, L("Fundir repetida +1", "Fuse duplicate +1"), function() Net.fire("CardFuse", { uuid = u }) end, copy ~= nil)
	local canRel = Ops.canRelease(s, u)
	local gold = Ops.ReleaseGold[sp.rarity] or 0
	local sure = false
	local relB: TextButton
	relB = act(4, L(("Soltar (+%d)"):format(gold), ("Release (+%d)"):format(gold)), function()
		if not sure then
			sure = true relB.Text = L("Soltar mesmo?", "Really release?") relB.BackgroundColor3 = T.bad
			task.delay(3, function() if relB.Parent then sure = false relB.Text = L(("Soltar (+%d)"):format(gold), ("Release (+%d)"):format(gold)) relB.BackgroundColor3 = T.panel2 end end)
			return
		end
		pick = nil
		Net.fire("CardRelease", { uuid = u })
	end, canRel)
	local pa = Cards.passiveOf(c.species)
	row(l, nm(pa.name), nm(pa.desc))
	for _, t in sp.techs do row(l, ("%s   %d AP"):format(nm(t.name), t.ap), if t.kind == "heal" then L(("Cura %d%% da vida de todos."):format(B.Combat.MendHeal * 100 + 0.5), ("Heals everyone for %d%% of health."):format(B.Combat.MendHeal * 100 + 0.5)) elseif t.kind == "buff" then L("Aumenta o ataque do grupo.", "Raises the group's attack.") else L(("Poder %d"):format(t.power), ("Power %d"):format(t.power)) .. (if t.kind == "shield" then L(" e escudo", " and shield") elseif t.kind == "react" then L(", forte com reação", ", strong with reactions") else "")) end
	-- Focus
	local cur: { [string]: string } = table.clone(c.focus or {})
	section(l, ("FOCUS   %d/%d "):format(Focus.spent(cur), Focus.points(sync)) .. L("pontos. Refazer um galho custa 50.", "points. Redoing a branch costs 50."))
	local brName = { root = L("Raiz", "Root"), A = L("Ramo A", "Branch A"), B = L("Ramo B", "Branch B"), apex = L("Ápice", "Apex") }
	for _, br in Focus.Order do
		local def = Focus.Branches[br]
		local locked = sync < def.minSync
		order += 1
		local r = UI.frame(l, { Size = UDim2.new(1, -8, 0, 66), BackgroundTransparency = 1, LayoutOrder = order })
		UI.label(r, brName[br] .. ("  ·  %s %d"):format(L("custo", "cost"), def.cost) .. (if locked then ("  ·  Sync %d+"):format(def.minSync) else ""), { Size = UDim2.new(1, 0, 0, 16), TextSize = 12, TextColor3 = if locked then T.dim else T.text })
		for i, k in { "a", "b" } do
			local p = def.picks[k]
			local on = cur[br] == k
			local bonus = (if p.atk then ("+%d%% %s "):format(p.atk * 100 + 0.5, L("ataque", "attack")) else "") .. (if p.hp then ("+%d%% %s"):format(p.hp * 100 + 0.5, L("vida", "health")) else "")
			local b = UI.button(r, (if on then "● " else "") .. nm(p.name) .. "\n" .. bonus, function()
				local nf = table.clone(cur)
				nf[br] = if on then nil else k
				Net.fire("FocusSet", { uuid = u, focus = nf })
			end, { Size = UDim2.new(0.5, -3, 0, 46), Position = UDim2.new((i - 1) / 2, (i - 1) * 3, 0, 18), TextSize = 12, BackgroundColor3 = if on then Color3.fromRGB(104, 78, 30) else T.panel2 })
			if locked then off(b) end
		end
	end
end
local ELS = { "Fire", "Water", "Lightning", "Wind", "Earth" }
local function cardsTab(s: any)
	if pick and s.cards[pick] then return cardDetail(s, pick) end
	pick = nil
	local res = DeckV.validate(s.deck, s.cards, s.trainer.level, if table.find(s.trainer.talents, "laco_forte") then B.Deck.StrongBond else 1)
	for i = 1, B.Deck.Size do
		local u = s.deck[i]
		local x = (i - 1) * 82
		if u and s.cards[u] then
			local b = tile(body, s.cards[u], function() pick = u render() end, s.vanguard == u)
			b.Position = UDim2.fromOffset(x, 0)
			sprite(b, { kind = "creature", species = s.cards[u].species, shiny = s.cards[u].shiny }, 48, UDim2.new(0.5, 0, 0, 3), true)
		else
			local f = UI.frame(body, { Size = UDim2.fromOffset(74, 80), Position = UDim2.fromOffset(x, 0), BackgroundColor3 = T.bg })
			UI.px(f, T.line)
			UI.label(f, "+", { Size = UDim2.fromScale(1, 1), TextSize = 26, TextColor3 = T.panel2, TextXAlignment = Enum.TextXAlignment.Center })
		end
	end
	local syn = {}
	for _, y in res.synergies do table.insert(syn, ("%s ×%d +%d%%"):format(Text.get(y.key), y.count, y.bonus * 100 + 0.5)) end
	UI.label(body, ("%s %d/%d"):format(L("Custo", "Cost"), res.cost, res.limit) .. "    " .. (if #syn > 0 then L("Sinergia: ", "Synergy: ") .. table.concat(syn, "   ") else L("Duas cartas do mesmo elemento ou classe dão sinergia.", "Two cards of the same element or class give synergy.")), { Size = UDim2.fromOffset(484, 18), Position = UDim2.fromOffset(2, 84), TextSize = 12, TextColor3 = if res.ok then T.dim else T.bad, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false })
	-- coleção: fora do deck, por elemento, espécie e Sync
	local cards = {}
	for u, c in s.cards do if not Ops.inDeck(s, u) then table.insert(cards, { u = u, c = c, k = (table.find(ELS, Cards.Species[c.species].element) or 9) * 100 + (table.find(Cards.Order, c.species) or 0), y = Ops.sync(c) }) end end
	table.sort(cards, function(a, b) if a.k ~= b.k then return a.k < b.k end if a.y ~= b.y then return a.y > b.y end return a.u < b.u end)
	if #cards == 0 then
		UI.label(body, L("Sua coleção está vazia. Enfraqueça uma criatura e use um Selo para capturar.", "Your collection is empty. Weaken a creature and use a Seal to capture it."), { Size = UDim2.fromOffset(440, 60), Position = UDim2.fromOffset(25, 150), TextSize = 14, TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Center })
		return
	end
	local f = scroller("grid", 0, 106, 492, 162)
	UI.new("UIGridLayout", f, { CellSize = UDim2.fromOffset(74, 80), CellPadding = UDim2.fromOffset(8, 6), SortOrder = Enum.SortOrder.LayoutOrder })
	local tiles = {}
	for i, e in cards do
		local b = tile(f, e.c, function() pick = e.u render() end)
		b.LayoutOrder = i
		tiles[i] = { b = b, c = e.c, done = false }
	end
	-- só desenha as criaturas que estão à vista: coleção cheia (120) pesaria no celular
	local function visible()
		local top = f.CanvasPosition.Y / math.max(0.1, (f.AbsoluteSize.Y / 162))
		for i, t in tiles do
			local y = math.floor((i - 1) / 6) * 86
			if not t.done and y > top - 90 and y < top + 260 then
				t.done = true
				sprite(t.b, { kind = "creature", species = t.c.species, shiny = t.c.shiny }, 48, UDim2.new(0.5, 0, 0, 3))
			end
		end
	end
	visible()
	f:GetPropertyChangedSignal("CanvasPosition"):Connect(visible)
end

-- ===== Treinador =====
-- "Arco Curto +2"
local function weaponName(tr: any, id: string): string
	local lv = Gear.weaponLevel(tr, id)
	return nm(Gear.Weapons[id].name) .. (if lv > 0 then " +" .. lv else "")
end
local function trainerTab(s: any)
	local tr = s.trainer
	local side = UI.frame(body, { Size = UDim2.fromOffset(152, 268), BackgroundColor3 = T.bg })
	UI.px(side, T.line)
	sprite(side, { kind = "trainer", appearance = tr.appearance }, 124, UDim2.new(0.5, 0, 0, 6), true)
	local w = Gear.Weapons[tr.weapon]
	UI.label(side, if w then weaponName(tr, tr.weapon) else "", { Size = UDim2.new(1, 0, 0, 16), Position = UDim2.fromOffset(0, 132), TextSize = 12, TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Center })
	for i, k in Looks.Order do
		local cur = math.clamp(tr.appearance[k] or 1, 1, Looks.Max[k])
		UI.button(side, ("%s\n%d/%d"):format(nm(Looks.Names[k]), cur, Looks.Max[k]), function()
			local ap = table.clone(tr.appearance)
			ap[k] = cur % Looks.Max[k] + 1
			Net.fire("SetAppearance", ap)
		end, { Size = UDim2.fromOffset(68, 48), Position = UDim2.fromOffset(6 + ((i - 1) % 2) * 72, 156 + math.floor((i - 1) / 2) * 54), TextSize = 12 })
	end
	local l = list("", 160, 0, 330, 268)
	order += 1
	local xr = UI.frame(l, { Size = UDim2.new(1, -8, 0, 40), BackgroundTransparency = 1, LayoutOrder = order })
	UI.label(xr, L(("Nível %d"):format(tr.level), ("Level %d"):format(tr.level)), { Size = UDim2.new(1, 0, 0, 20), TextSize = 16, Font = T.fontBold })
	local xb = UI.bar(xr, T.accent, { Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 22) })
	if tr.level >= B.Progression.MaxLevel then xb.set(1, false) xb.text(L("nível máximo", "max level")) else local need = CM.xpForLevel(tr.level) xb.set(tr.xp / need, false) xb.text(("%d / %d XP"):format(tr.xp, need)) end
	-- Talentos
	local allowed = math.min(20, math.floor(tr.level / 2))
	if #tr.talentRolls > 0 then
		section(l, L("ESCOLHA 1 TALENTO", "PICK 1 TALENT"))
		for _, id in tr.talentRolls do
			local t = Talents.Talents[id]
			row(l, nm(t.name) .. (if t.team then " ◆" else ""), nm(t.desc), L("Aprender", "Learn"), function() Net.fire("ChooseTalent", { id = id }) end, { mark = true })
		end
	end
	section(l, L(("TALENTOS %d/%d"):format(#tr.talents, allowed), ("TALENTS %d/%d"):format(#tr.talents, allowed)))
	if #tr.talents < allowed and #tr.talentRolls == 0 then row(l, L("Talento novo!", "New Talent!"), L("Três opções. Você fica com uma.", "Three options. You keep one."), L("Ver opções", "See options"), function() Net.fire("OfferTalents", true) end, { mark = true })
	elseif #tr.talents == 0 and allowed == 0 then row(l, L("O primeiro Talento vem no nível 2.", "Your first Talent comes at level 2.")) end
	for _, id in tr.talents do
		local t = Talents.Talents[id]
		row(l, nm(t.name) .. (if t.team then " ◆" else ""), nm(t.desc), L("Trocar 150", "Swap 150"), function() Net.fire("SwapTalent", { id = id }) end, { off = s.gold < B.Economy.TalentSwapPrice or #tr.talentRolls > 0 })
	end
	section(l, L("ARMA", "WEAPON"))
	for _, id in Gear.WeaponOrder do
		local g = Gear.Weapons[id]
		local owned = id == "crossbow" or s.flags["own_" .. id]
		if owned then row(l, weaponName(tr, id), nm(g.desc), if tr.weapon ~= id then L("Equipar", "Equip") else nil, function() Net.fire("EquipWeapon", { id = id }) end, { on = tr.weapon == id, icon = id }) end
	end
	section(l, L(("RELÍQUIAS %d/2"):format(#tr.relics), ("RELICS %d/2"):format(#tr.relics)))
	local any = false
	for _, id in Gear.RelicOrder do
		if s.flags["relic_" .. id] then
			any = true
			local r = Gear.Relics[id]
			local on = table.find(tr.relics, id)
			row(l, nm(r.name), nm(r.desc), if on then L("Tirar", "Remove") else L("Equipar", "Equip"), function()
				if on then Net.fire("EquipRelic", { id = "", idx = on }) else Net.fire("EquipRelic", { id = id, idx = if #tr.relics >= 2 then 2 else #tr.relics + 1 }) end
			end, { on = on ~= nil, icon = id })
		end
	end
	if not any then row(l, L("Nenhuma ainda.", "None yet."), L("Contratos, amizades e a Dona Brasa têm algumas.", "Contracts, friendships and Dona Brasa have some.")) end
	section(l, L("PASSADO", "PAST"))
	if tr.past == "" then
		for _, id in Story.PastOrder do row(l, nm(Story.Past[id]), L("Muda falas e o primeiro Talento.", "Changes dialogue and your first Talent."), L("Escolher", "Choose"), function() Net.fire("SetPast", { id = id }) end) end
	elseif Story.Past[tr.past] then row(l, nm(Story.Past[tr.past])) end
end

-- ===== Loja =====
local function shopTab(s: any)
	local l = list("", 0, 0, 490, 268)
	local function item(head: string, sub: string, price: number, data: any, owned: boolean?, icon: string?, tone: Color3?)
		row(l, head, sub, if owned then L("Já é seu", "Owned") else tostring(price), function() if not owned then Net.fire("Buy", data) end end, { off = owned or s.gold < price, coin = not owned, icon = icon, tone = tone })
	end
	row(l, L("Banca da Dona Brasa", "Dona Brasa's stall"), L("Compre perto dela. De noite ela atende na fogueira.", "Buy next to her. At night she serves by the campfire."), nil, nil, { icon = "shop" })
	item(L("Carta de Selo", "Seal Card"), L("Prende uma criatura enfraquecida.", "Binds a weakened creature."), B.Economy.Prices.seal, { item = "seal" }, false, "seal")
	local tr = s.trainer
	local lv = Gear.weaponLevel(tr, tr.weapon)
	local cost = Gear.UpgradeCosts[lv + 1]
	if cost then
		local pct = math.floor(Gear.UpgradeStep * 100 * (lv + 1) + 0.5)
		item(L("Melhorar: ", "Upgrade: ") .. nm(Gear.Weapons[tr.weapon].name) .. " +" .. (lv + 1), L(("+%d%% no seu dano e na Postura dos tiros."):format(pct), ("+%d%% to your damage and shot Posture."):format(pct)), cost, { item = "upgrade" }, false, tr.weapon)
	else
		row(l, weaponName(tr, tr.weapon), L("No máximo. A Dona Brasa não acha mais onde bater.", "Maxed out. Dona Brasa can't find a spot left to hammer."), nil, nil, { icon = tr.weapon })
	end
	for _, el in ELS do item(L("Óleo de ", "Oil: ") .. Text.pick(Gear.Oils[el]), L(("Sua Mira aplica %s por 3 lutas. Só um óleo por vez."):format(Text.get(el)), ("Your Aim applies %s for 3 fights. One oil at a time."):format(Text.get(el))), B.Economy.Prices.oil, { item = "oil", element = el }, false, "oil", Cards.Elements[el]) end
	for _, id in { "sling", "bow" } do item(nm(Gear.Weapons[id].name), nm(Gear.Weapons[id].desc), B.Economy.Prices[id], { item = id }, s.flags["own_" .. id] == true, id) end
	for _, id in Gear.RelicOrder do item(nm(Gear.Relics[id].name), nm(Gear.Relics[id].desc), B.Economy.Prices.relic, { item = id }, s.flags["relic_" .. id] == true, id) end
end

-- ===== Álbum =====
local function whereFrom(sp: any): string
	local kind, who = string.match(sp.source, "^(%a+):?(.*)$")
	if kind == "friendship" then return L("Presente de amizade: ", "Friendship gift: ") .. Story.Npcs[who].name end
	if kind == "contract" then return L("Contrato: ", "Contract: ") .. nm(Story.Contracts[who].title) end
	if kind == "boss" then return L("Fica com quem vence um Chefe.", "Belongs to whoever beats a Boss.") end
	return if sp.condition then L("Aparece de noite ou na tempestade.", "Appears at night or in storms.") else L("Anda solta pelo mapa.", "Roams the map.")
end
local function albumTab(s: any)
	local cap = 0
	for _ in s.album.captured do cap += 1 end
	local f = scroller("", 0, 0, 312, 268)
	UI.new("UIGridLayout", f, { CellSize = UDim2.fromOffset(70, 72), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder })
	for i, id in Cards.Order do
		local sp = Cards.Species[id]
		local seen, got = s.album.seen[id], s.album.captured[id]
		local b = UI.button(f, "", function() albumPick = id render() end, { BackgroundColor3 = if got then sp.color:Lerp(T.bg, 0.75) else T.bg, LayoutOrder = i })
		local an = sprite(b, { kind = "creature", species = id }, 48, UDim2.new(0.5, 0, 0, 4))
		if not seen then darken(an.holder) end
		UI.label(b, if seen then nm(sp.name) else "???", { Size = UDim2.new(1, -4, 0, 14), Position = UDim2.new(0, 2, 1, -17), TextSize = 11, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = if got then T.text else T.dim, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false })
	end
	local side = UI.frame(body, { Size = UDim2.fromOffset(170, 268), Position = UDim2.fromOffset(320, 0), BackgroundColor3 = T.panel2 })
	UI.px(side, T.line)
	local id = albumPick
	if not id then
		UI.label(side, L(("%d de %d\ncapturadas"):format(cap, #Cards.Order), ("%d of %d\ncaptured"):format(cap, #Cards.Order)), { Size = UDim2.new(1, -16, 0, 70), Position = UDim2.fromOffset(8, 60), TextSize = 22, Font = T.fontBold, TextXAlignment = Enum.TextXAlignment.Center })
		UI.label(side, L("Toque numa criatura para saber mais.", "Tap a creature to learn more."), { Size = UDim2.new(1, -16, 0, 40), Position = UDim2.fromOffset(8, 140), TextSize = 13, TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Center })
		return
	end
	local sp = Cards.Species[id]
	local seen = s.album.seen[id]
	local an = sprite(side, { kind = "creature", species = id }, 104, UDim2.new(0.5, 0, 0, 8), seen)
	if not seen then darken(an.holder) end
	UI.label(side, if seen then nm(sp.name) else "???", { Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 116), TextSize = 18, Font = T.fontBold, TextXAlignment = Enum.TextXAlignment.Center })
	local info = if seen then ("%s · %s\n%s"):format(Text.get(sp.element), Text.get(sp.class), Text.get(sp.rarity)) else L("Você ainda não viu esta.", "You haven't seen this one yet.")
	UI.label(side, info, { Size = UDim2.new(1, -12, 0, 32), Position = UDim2.fromOffset(6, 140), TextSize = 12, TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Center })
	UI.label(side, whereFrom(sp) .. (if s.album.captured[id] then L(("\nCapturada %d vez(es)."):format(s.album.captured[id]), ("\nCaptured %d time(s)."):format(s.album.captured[id])) else ""), { Size = UDim2.new(1, -16, 0, 80), Position = UDim2.fromOffset(8, 178), TextSize = 13, TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Top })
end

-- ===== Grupo =====
local function partyTab(_: any)
	local l = list("", 0, 0, 490, 268)
	if #party > 0 then
		row(l, L("Seu grupo", "Your party") .. ("  %d/4"):format(#party), L("A luta de um chama quem está perto.", "One's fight brings in whoever is near."), L("Sair", "Leave"), function() Net.fire("PartyLeave", true) end, { mark = true })
		for _, m in party do row(l, (if m.leader then "★ " else "") .. m.name) end
	else
		row(l, L("Lutem juntos, até 4 pessoas.", "Fight together, up to 4 people."), L("Chegue perto de alguém e convide.", "Get close to someone and invite them."))
	end
	local others = 0
	for _, p in Players:GetPlayers() do
		local inside = false
		for _, m in party do if m.name == p.DisplayName then inside = true end end
		if p ~= lp and not inside then
			others += 1
			if others == 1 then section(l, L("NO SERVIDOR", "ON THIS SERVER")) end
			row(l, p.DisplayName, nil, L("Convidar", "Invite"), function() Net.fire("PartyInvite", { userId = p.UserId }) UI.toast(L("Convite enviado para ", "Invite sent to ") .. p.DisplayName, T.good) end)
		end
	end
	if others == 0 and #party == 0 then row(l, L("Só você por aqui agora.", "Just you here for now.")) end
end

-- ===== Opções =====
local function optionsTab(_: any)
	local l = list("", 0, 0, 490, 268)
	local st = DataC.settings()
	local names = {
		musicVolume = { L("Música", "Music"), L("Volume da trilha.", "Soundtrack volume.") },
		sfxVolume = { L("Efeitos", "Effects"), L("Golpes, botões e avisos.", "Hits, buttons and cues.") },
		reducedShake = { L("Menos tremor", "Less shake"), L("A câmera quase não treme nos golpes.", "The camera barely shakes on hits.") },
		reducedFlash = { L("Menos clarão", "Less flash"), L("Clarões fracos e sem faíscas.", "Dim flashes and no sparks.") },
		assisted = { L("Tempo assistido", "Assisted timing"), L("Janela maior para o Parry e duas tentativas por golpe.", "Wider Parry window and two tries per hit.") },
		language = { L("Idioma", "Language"), L("Vale para menus, nomes e história.", "For menus, names and story.") },
	}
	for _, k in Rules.Order do
		local v = st[k]
		local label: string, nextV: any
		if type(v) == "number" then
			label = ("%d%%"):format(v * 100 + 0.5)
			nextV = Rules.Volumes[1]
			for _, x in Rules.Volumes do if x > v + 0.01 then nextV = x break end end
		elseif k == "language" then label = if v == "en" then "English" else "Português" nextV = if v == "en" then "pt" else "en"
		else label = if v then L("Ligado", "On") else L("Desligado", "Off") nextV = not v end
		row(l, names[k][1], names[k][2], label, function() Net.fire("SetSetting", { key = k, value = nextV }) end, { on = v == true })
	end
end

local DRAW: { [string]: (any) -> () } = { camp = campTab, cards = cardsTab, trainer = trainerTab, shop = shopTab, album = albumTab, party = partyTab, options = optionsTab }
render = function()
	if not open then return end
	local s = DataC.slot()
	if not s then return end
	clear()
	order = 0
	for _, t in TABS do
		tabBtns[t[1]].Text = L(t[2], t[3])
		tabBtns[t[1]].BackgroundColor3 = if t[1] == tab then Color3.fromRGB(104, 78, 30) else T.panel2
		UI.gold(tabBtns[t[1]], t[1] == tab)
		if t[1] == tab then title.Text = L(t[2], t[3]) end
	end
	-- Talento esperando: a aba avisa
	if #s.trainer.talentRolls > 0 or #s.trainer.talents < math.min(20, math.floor(s.trainer.level / 2)) then tabBtns.trainer.Text ..= " ●" end
	chips[1].Text, chips[2].Text, chips[3].Text = Text.get("lv") .. " " .. s.trainer.level, tostring(s.gold), tostring(s.seals)
	DRAW[tab](s)
end

-- em luta, ou ainda olhando o resultado dela
local function busy(): boolean return lp:GetAttribute("InBattle") ~= nil or lp:GetAttribute("Arena") ~= nil or lp:GetAttribute("Cinema") ~= nil end
function H.toggle(v: boolean?)
	local was = open
	open = if v == nil then not open else v
	if was ~= open then Sfx.play(if open then "open" else "close") end
	if was and not open and not busy() then UI.leave(win, 16) end
	win.Visible = open
	lp:SetAttribute("MenuOpen", if open then true else nil)
	if menuBtn then menuBtn.Visible = not open and not busy() end
	if open then
		win.Position = UDim2.new(0.5, -WIN_W / 2, 0.5, -WIN_H / 2 + 14)
		UI.tween(win, 0.18, { Position = UDim2.new(0.5, -WIN_W / 2, 0.5, -WIN_H / 2) })
		render()
	else clear() end
end
function H.openTab(t: string)
	if busy() or not DRAW[t] then return end
	tab = t
	pick = nil
	if open then render() else H.toggle(true) end
end

local invite: Frame? = nil
local function showInvite(from: string)
	if invite then invite:Destroy() end
	local f = UI.panel(gui, { Size = UDim2.fromOffset(300, 98), Position = UDim2.new(0.5, -150, 0, 60), ZIndex = 20 })
	invite = f
	UI.label(f, from .. L(" chamou você para o grupo.", " invited you to the party."), { Size = UDim2.new(1, -16, 0, 34), Position = UDim2.fromOffset(8, 6), TextSize = 14, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 21 })
	local function close(accept: boolean)
		if invite ~= f then return end
		invite = nil
		f:Destroy()
		Net.fire(if accept then "PartyAccept" else "PartyDecline", true)
	end
	UI.button(f, L("Aceitar", "Accept"), function() close(true) end, { Size = UDim2.fromOffset(134, 44), Position = UDim2.fromOffset(10, 46), TextSize = 14, BackgroundColor3 = Color3.fromRGB(40, 96, 62), ZIndex = 21 })
	UI.button(f, L("Agora não", "Not now"), function() close(false) end, { Size = UDim2.fromOffset(134, 44), Position = UDim2.fromOffset(156, 46), TextSize = 14, ZIndex = 21 })
	task.delay(28, function() close(false) end)
end

function H.start()
	gui = UI.gui("Hub", 20)
	UI.scaleToFit(gui, 820, 400)
	-- o primeiro CanvasGroup da sessão demora uns quadros para aparecer: este, vazio, paga a conta antes da hora
	task.delay(2, function() local w = UI.frame(gui, { Size = UDim2.fromOffset(4, 4), BackgroundTransparency = 0.99 }) UI.leave(w, 0, 0.3) w:Destroy() end)
	win = UI.panel(gui, { Size = UDim2.fromOffset(WIN_W, WIN_H), Position = UDim2.new(0.5, -WIN_W / 2, 0.5, -WIN_H / 2), Visible = false })
	for i, t in TABS do
		local id = t[1]
		tabBtns[id] = UI.button(win, t[2], function()
			if tab == id then return end
			local down = false
			for _, k in TABS do if k[1] == tab then down = true elseif k[1] == id then break end end
			tab = id pick = nil albumPick = nil
			render()
			Sfx.play("page")
			-- a página nova chega do lado para onde o dedo foi
			body.Position = UDim2.fromOffset(RAIL + 6, 54 + (if down then 14 else -14))
			UI.tween(body, 0.16, { Position = UDim2.fromOffset(RAIL + 6, 54) })
		end, { Size = UDim2.fromOffset(RAIL - 8, 44), Position = UDim2.fromOffset(6, 5 + (i - 1) * 46), TextSize = 12 })
		UI.cap(tabBtns[id], id, "left", 20)
	end
	title = UI.label(win, "", { Size = UDim2.fromOffset(150, 44), Position = UDim2.fromOffset(RAIL + 10, 4), TextSize = 18, Font = T.fontPixel })
	-- nível, ouro e Selos, encostados no X
	local cr = UI.frame(win, { Size = UDim2.fromOffset(250, 44), Position = UDim2.new(1, -306, 0, 4), BackgroundTransparency = 1 })
	UI.new("UIListLayout", cr, { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder })
	for i, k in { "star", "coin", "seal" } do
		Icons.put(cr, k, 18, UDim2.new()).LayoutOrder = i * 2 - 1
		chips[i] = UI.label(cr, "", { Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, TextSize = 14, Font = T.fontBold, TextWrapped = false, LayoutOrder = i * 2 })
		if i < 3 then UI.new("UIPadding", chips[i], { PaddingRight = UDim.new(0, 8) }) end
	end
	UI.button(win, "X", function() H.toggle(false) end, { Size = UDim2.fromOffset(44, 44), Position = UDim2.new(1, -48, 0, 4), TextSize = 16 })
	body = UI.frame(win, { Size = UDim2.fromOffset(WIN_W - RAIL - 14, WIN_H - 58), Position = UDim2.fromOffset(RAIL + 6, 54), BackgroundTransparency = 1 })
	local function toggleIfFree() if not busy() then H.toggle() end end
	Input.onPressed("Menu", toggleIfFree)
	Input.onPressed("Cancel", function() if open and not UserInputService:GetFocusedTextBox() then H.toggle(false) end end)
	local mb = UI.button(gui, "Menu", toggleIfFree, { Size = UDim2.fromOffset(100, 44), Position = UDim2.new(1, -108, 0, 8), TextSize = 14 })
	menuBtn = mb
	local function hintMenu()
		local m = Input.mode()
		mb.Text = if m == "keys" then ("Menu (%s)"):format(Input.keyLabel("Menu")) elseif m == "pad" then ("Menu  [%s]"):format(Input.keyLabel("Menu")) else "Menu"
	end
	hintMenu()
	Input.onMode(hintMenu)
	local function busyChanged()
		local b = busy()
		if b then H.toggle(false) end
		mb.Visible = not b and not open
	end
	lp:GetAttributeChangedSignal("InBattle"):Connect(busyChanged)
	lp:GetAttributeChangedSignal("Cinema"):Connect(busyChanged)
	busyChanged()
	lp:GetAttributeChangedSignal("Arena"):Connect(busyChanged)
	-- vários avisos de dados no mesmo instante viram um desenho só
	local queued = false
	local function soon()
		if queued then return end
		queued = true
		task.defer(function() queued = false render() end)
	end
	DataC.onChange(soon)
	Players.PlayerAdded:Connect(function() if tab == "party" then soon() end end)
	Players.PlayerRemoving:Connect(function() if tab == "party" then soon() end end)
	Net.on("PartyState", function(d) party = d.members soon() end)
	Net.on("DailyInfo", function(d) daily = d if tab == "camp" then soon() end end)
	Net.on("HubOpen", function(d) H.openTab(d.tab) end)
	Net.on("PartyInvited", function(d) showInvite(d.from) end)
	Net.on("TrainerNotice", function(d)
		local n = NOTICE[d.key]
		if not n then return end
		local mins = if d.key == "cooked" then (if table.find((DataC.slot() :: any).trainer.talents, "banquete") then 2 else 1) * B.Economy.MealMinutes else 0
		UI.toast((L(n[1], n[2]):gsub("30", if mins > 0 then tostring(mins) else "30")), if n[3] then T.bad else T.good, 2.4)
	end)
end
return H
