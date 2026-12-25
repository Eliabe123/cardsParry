--!strict
-- Aba Cartas: o deck em cima, a coleção embaixo. Tocar numa carta abre o cartão dela (Carta e Focus).
local RS = game:GetService("ReplicatedStorage")
local UI = require(script.Parent.UI)
local Icons = require(script.Parent.Icons)
local CardFace = require(script.Parent.CardFace)
local K = require(script.Parent.MenuKit)
local Net = require(RS.Shared.NetClient)
local B = require(RS.Shared.Configs.BalanceConfig)
local Cards = require(RS.Shared.Configs.Cards)
local Gear = require(RS.Shared.Configs.Gear)
local Text = require(RS.Shared.Configs.Text)
local DeckV = require(RS.Shared.Logic.DeckValidator)
local Domains = require(RS.Shared.Configs.Domains)
local Focus = require(RS.Shared.Logic.Focus)
local Ops = require(RS.Shared.Logic.CardOps)
local Rules = require(RS.Shared.Logic.MenuRules)
local Unlocks = require(RS.Shared.Logic.Unlocks)
local T, L, nm = UI.T, K.L, K.nm
local M = {}

local function pct(x: number): string return ("%d%%"):format(x * 100 + 0.5) end
local function sendDeck(s: any, uuid: string, add: boolean, lead: string?)
	local nd = table.clone(s.deck)
	local at = table.find(nd, uuid)
	if add and not at then table.insert(nd, uuid) elseif not add and at then table.remove(nd, at) end
	Net.fire("SetDeck", { deck = nd, vanguard = lead })
end

-- ===== Página Carta =====
-- as contas são as mesmas da luta: Bênção, Cura e escudo saem da configuração
local function techLine(t: any): string
	if t.kind == "heal" then return L(("Cura %s da vida de todos."):format(pct(B.Combat.MendHeal)), ("Heals everyone for %s of health."):format(pct(B.Combat.MendHeal))) end
	if t.kind == "buff" then return L(("O grupo causa %s a mais por 2 turnos."):format(pct(B.Combat.BoonDamage - 1)), ("The party deals %s more for 2 turns."):format(pct(B.Combat.BoonDamage - 1))) end
	return L(("Força %d"):format(t.power), ("Power %d"):format(t.power)) .. (if t.kind == "shield" then L(" e escudo.", " and shield.") elseif t.kind == "react" then L(", forte com reação.", ", strong with reactions.") else ".")
end
local function cardPage(c: K.Ctx, l: ScrollingFrame, u: string)
	local s = c.slot
	local card = s.cards[u]
	local sp = Cards.Species[card.species]
	local inDeck, lead = Ops.inDeck(s, u), s.vanguard == u
	if not c.near.fire then K.camp(l, c, L("Deck: só na fogueira", "Deck: campfire only")) end
	local acts = UI.frame(l, { BackgroundTransparency = 1, LayoutOrder = K.next() })
	local n = 0
	local function act(text: string, cb: () -> (), on: boolean, gold: boolean?): TextButton
		n += 1
		local b = UI.button(acts, text, cb, { Size = UDim2.fromOffset(158, 44), Position = UDim2.fromOffset(if n % 2 == 1 then 0 else 164, (n - 1) // 2 * 50), TextSize = 13, TextWrapped = true })
		if gold then UI.gold(b, true) end
		if not on then UI.off(b, true) end
		return b
	end
	local fire = c.near.fire
	local put = act(if inDeck then L("Tirar do deck", "Remove from deck") else L("Pôr no deck", "Add to deck"), function() sendDeck(s, u, not inDeck) end, fire, not inDeck and fire)
	if not inDeck and fire then UI.main(put) end
	act(if lead then L("★ Entra primeiro", "★ Goes first") else L("Entrar primeiro", "Go first"), function() if not lead then sendDeck(s, u, true, u) end end, inDeck and not lead and fire)
	if c.open("fusion") then
		local new = c.look("fusion")
		local b = act(L("Fundir repetida: +1", "Fuse duplicate: +1"), function() c.ask("fuse", "CardFuse", { uuid = u }) end, fire and Ops.bestCopy(s, u) ~= nil and not c.waiting("fuse"))
		if new then K.badge(b, UDim2.new(1, -46, 0, -6), 24) end
	end
	local gold = Ops.ReleaseGold[sp.rarity] or 0
	local text = L(("Soltar (+%d ouro)"):format(gold), ("Release (+%d gold)"):format(gold))
	local sure = false
	local relB: TextButton
	relB = act(text, function()
		if not sure then
			sure = true relB.Text = L("Soltar mesmo?", "Really release?") relB.BackgroundColor3 = T.bad
			task.delay(3, function() if relB.Parent then sure = false relB.Text = text relB.BackgroundColor3 = T.panel2 end end)
			return
		end
		c.mem.card = nil
		Net.fire("CardRelease", { uuid = u })
		c.draw()
	end, fire and (Ops.canRelease(s, u)))
	acts.Size = UDim2.fromOffset(322, math.ceil(n / 2) * 50 - 6)
	local pa = Cards.passiveOf(card.species)
	K.fact(l, "star", Text.upper(nm(pa.name)), nm(pa.desc))
	for _, t in sp.techs do K.fact(l, "cards", ("%s  ·  %d AP"):format(Text.upper(nm(t.name)), t.ap), techLine(t)) end
	-- Domínio: o que a arena vira quando esta carta está na frente
	if c.open("domain") then
		local dom = Domains[sp.element]
		K.fact(l, sp.element, ("%s: %s  ·  %d AP"):format(L("DOMÍNIO", "DOMAIN"), Text.upper(nm(dom.name)), B.Domain.AP), nm(dom.text) .. " " .. L(("Dura %d turnos."):format(B.Domain.Turns), ("Lasts %d turns."):format(B.Domain.Turns)), { fresh = c.look("domain") })
	end
	-- ajuda no mapa: vale enquanto a carta está no deck
	local field = sp.field and Cards.FieldText[sp.field]
	if field then K.fact(l, "north", L("NO MAPA: ", "ON THE MAP: ") .. Text.upper(nm(field.name)), nm(field.desc), { on = inDeck }) end
	-- passiva aprendida: uma relíquia que esta carta carrega
	if c.open("learn") then
		local full = Rules.carrying(s) >= B.Relics.MaxLearned and card.relic == nil
		K.section(l, L(("PASSIVA APRENDIDA (até %d cartas)"):format(B.Relics.MaxLearned), ("LEARNED PASSIVE (up to %d cards)"):format(B.Relics.MaxLearned)))
		for _, id in Gear.RelicOrder do
			local _, done = Rules.learn(s, id)
			if done or card.relic == id then
				local on = card.relic == id
				K.row(l, nm(Gear.Relics[id].name), nm(Gear.Relics[id].desc), if on then L("Tirar", "Remove") else L("Usar", "Use"), function() c.ask("relic", "SetRelicPassive", { uuid = u, relic = if on then false else id }) end, { icon = id, on = on, bw = 72, off = c.waiting("relic") or full or not c.near.fire })
			end
		end
		if full then K.note(l, L("Duas cartas já carregam uma passiva. Tire de uma delas.", "Two cards already carry a passive. Remove one first.")) end
	end
end

-- ===== Página Focus =====
local function focusPage(c: K.Ctx, l: ScrollingFrame, u: string)
	c.look("focus")
	local s = c.slot
	local card = s.cards[u]
	local sp = Cards.Species[card.species]
	local sync = Ops.sync(card)
	local cur: { [string]: string } = table.clone(card.focus or {})
	local left = Focus.points(sync) - Focus.spent(cur)
	if not c.near.fire then K.camp(l, c, L("Focus: só na fogueira", "Focus: campfire only")) end
	K.note(l, L(("Pontos livres: %d de %d. Desfazer um galho custa 50 de ouro."):format(left, Focus.points(sync)), ("Free points: %d of %d. Undoing a branch costs 50 gold."):format(left, Focus.points(sync))), if left > 0 then T.good else T.dim)
	local names = { root = L("RAIZ", "ROOT"), A = L("RAMO A", "BRANCH A"), B = L("RAMO B", "BRANCH B"), apex = L("ÁPICE", "APEX") }
	for _, br in Focus.Order do
		local def = Focus.Branches[br]
		local low = sync < def.minSync
		-- por que ainda não dá: Sync, galho de baixo ou pontos
		local why: string? = nil
		if low then why = L("pede Sync ", "needs Sync ") .. def.minSync
		elseif def.requires == "root" and not cur.root then why = L("faça a Raiz antes", "pick the Root first")
		elseif def.requires == "AorB" and not (cur.A or cur.B) then why = L("faça um Ramo antes", "pick a Branch first")
		elseif not cur[br] and def.cost > left then why = L("faltam pontos", "not enough points") end
		local r = UI.frame(l, { BackgroundTransparency = 1, LayoutOrder = K.next() })
		local head = names[br] .. ("  ·  %d %s"):format(def.cost, L("pontos", "points")) .. (if why then "  ·  " .. why else "")
		local _, hh = K.text(r, head, if why then 18 else 0, 2, 300, 12, { Font = T.fontBold, TextColor3 = if why then T.dim else T.accent })
		if why then Icons.put(r, "lock", 14, UDim2.fromOffset(0, 2), 2) end
		local tall = 44
		local cells = {}
		for i, k in { "a", "b" } do
			local p = def.picks[k]
			local on = cur[br] == k
			local b = UI.button(r, "", function()
				local nf = table.clone(cur)
				nf[br] = if on then nil :: any else k
				c.ask("focus", "FocusSet", { uuid = u, focus = nf })
			end, { Name = "Pick_" .. br .. k, BackgroundColor3 = if on then K.Pick else T.panel2, Position = UDim2.fromOffset((i - 1) * 164, hh + 2) })
			local _, h1 = K.text(b, nm(p.name), 8, 6, if on then 122 else 142, 13, { Font = T.fontBold, ZIndex = 3 })
			local desc = nm(p.desc)
			if br == "apex" then desc = nm(Focus.ApexNames[sp.class][k]) .. ": " .. desc end
			-- trancado é justamente o que a pessoa quer ler para decidir: sem véu, com a letra um ponto maior
			local shut = why ~= nil and not on
			local _, h2 = K.text(b, desc, 8, 7 + h1, 142, if shut then 12 else 11, { TextColor3 = if on then T.text else T.dim, ZIndex = 3 })
			if on then Icons.put(b, "check", 18, UDim2.new(1, -26, 0, 5), 4) end
			tall = math.max(tall, h1 + h2 + 16)
			if on then UI.gold(b, true) end
			if shut or not c.near.fire then
				b.Active = false
				b.AutoButtonColor = false
				if not on then b.BackgroundColor3 = T.bg end
			end
			if c.waiting("focus") then UI.off(b, true) end
			cells[i] = b
		end
		for _, b in cells do b.Size = UDim2.fromOffset(158, tall) end
		r.Size = UDim2.fromOffset(322, hh + tall + 6)
	end
end

local function detail(c: K.Ctx, u: string)
	local s = c.slot
	local card = s.cards[u]
	local sp = Cards.Species[card.species]
	local sync = Ops.sync(card)
	local calm = c.settings.reducedFlash or c.settings.lowFx
	-- o cartão de verdade à esquerda: moldura, brilho e assinatura aparecem aqui
	CardFace.front(c.body, { species = card.species, shiny = card.shiny, sync = sync, frame = CardFace.myFrame, calm = calm }, 138, { Position = UDim2.fromOffset(8, 5) })
	local extra = sync - card.sync
	local line = ("%s  ·  %s %d"):format(Text.get(sp.rarity), L("custo", "cost"), sp.cost) .. (if extra > 0 then L(("  ·  +%d de uso"):format(extra), ("  ·  +%d from use"):format(extra)) else "")
	UI.label(c.body, line, { Size = UDim2.fromOffset(154, 16), Position = UDim2.fromOffset(0, 206), TextSize = 11, TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false })
	UI.cap(UI.button(c.body, L("Voltar", "Back"), function() c.mem.card = nil c.go("cards", nil) end, { Name = "BackBtn", Size = UDim2.fromOffset(154, 44), Position = UDim2.fromOffset(0, K.H - 44), TextSize = 14 }), "back", "mid", 18)
	local pages: { K.Page } = { { id = "card", pt = "Carta", en = "Card", icon = "cards", fresh = c.fresh("fusion") } }
	if c.open("focus") then table.insert(pages, { id = "focus", pt = "Focus", en = "Focus", icon = "star", fresh = c.fresh("focus") }) end
	if c.page ~= "focus" or #pages < 2 then c.page = "card" end
	local y = K.pages(c, pages, 164, 322)
	local l = K.list(c.body, c.page :: string .. u, 164, y, 330, K.H - y)
	if c.page == "focus" then focusPage(c, l, u) else cardPage(c, l, u) end
end

-- ===== Deck e coleção =====
function M.draw(c: K.Ctx)
	local s = c.slot
	local u0 = c.mem.card
	if u0 and s.cards[u0] then return detail(c, u0) end
	c.mem.card = nil
	local function openCard(u: string) return function() c.mem.card = u c.go("cards", c.page) end end
	local calmTop = 0
	local res = DeckV.validate(s.deck, s.cards, s.trainer.level, if table.find(s.trainer.talents, "laco_forte") then B.Deck.StrongBond else 1)
	for i = 1, B.Deck.Size do
		local u = s.deck[i]
		local x = (i - 1) * 82 + 2
		if u and s.cards[u] then
			local b = K.tile(c.body, s.cards[u], openCard(u), s.vanguard == u)
			b.Position = UDim2.fromOffset(x, calmTop)
			K.sprite(b, { kind = "creature", species = s.cards[u].species, shiny = s.cards[u].shiny }, 48, UDim2.new(0.5, 0, 0, 3), true)
		else
			local f = UI.frame(c.body, { Size = UDim2.fromOffset(74, 80), Position = UDim2.fromOffset(x, calmTop), BackgroundColor3 = T.bg })
			UI.px(f, T.line)
			UI.label(f, "+", { Size = UDim2.fromScale(1, 1), TextSize = 26, TextColor3 = T.panel2, TextXAlignment = Enum.TextXAlignment.Center })
		end
	end
	-- uma linha só embaixo do deck: a novidade, se houver; senão custo e sinergia
	local new = if c.fresh("domain") then "domain" elseif c.fresh("fusion") then "fusion" elseif c.fresh("focus") then "focus" else nil
	local line: string
	if new == "domain" then line = nm(Unlocks.Items.domain.name) .. ": " .. L("toque numa carta para ver o que ela faz com a arena.", "tap a card to see what it does to the arena.")
	elseif new then line = nm(Unlocks.Items[new].name) .. ": " .. L("toque numa carta. ", "tap a card. ") .. nm(Unlocks.Items[new].tip)
	else
		local syn = {}
		for _, y in res.synergies do table.insert(syn, ("%s ×%d +%s"):format(Text.get(y.key), y.count, pct(y.bonus))) end
		line = ("%s %d/%d"):format(L("Custo", "Cost"), res.cost, res.limit) .. "    " .. (if #syn > 0 then L("Sinergia: ", "Synergy: ") .. table.concat(syn, "   ") else L("Duas cartas do mesmo elemento ou classe dão sinergia.", "Two cards of the same element or class give synergy."))
	end
	local lx = if new then 56 else 2
	if new then K.badge(c.body, UDim2.fromOffset(2, 86)) end
	local _, lh = K.text(c.body, line, lx, 86, K.W - lx - 6, 12, { TextColor3 = if new then T.accent elseif res.ok then T.dim else T.bad }, 2)
	local top = 90 + lh
	-- coleção: fora do deck, por elemento, espécie e Sync
	local cards = {}
	for u, card in s.cards do if not Ops.inDeck(s, u) then table.insert(cards, { u = u, c = card, k = (table.find(K.Elements, Cards.Species[card.species].element) or 9) * 100 + (table.find(Cards.Order, card.species) or 0), y = Ops.sync(card) }) end end
	table.sort(cards, function(a, b) if a.k ~= b.k then return a.k < b.k end if a.y ~= b.y then return a.y > b.y end return a.u < b.u end)
	if #cards == 0 then
		K.text(c.body, L("Todas as suas cartas já estão no deck. Para ter mais, enfraqueça uma criatura e use um Selo.", "All your cards are in the deck. To get more, weaken a creature and use a Seal."), 25, top + 40, 440, 14, { TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Center })
		return
	end
	local h = K.H - top
	local f = K.scroller(c.body, "grid", 0, top, K.W + 2, h)
	UI.new("UIGridLayout", f, { CellSize = UDim2.fromOffset(74, 80), CellPadding = UDim2.fromOffset(8, 6), SortOrder = Enum.SortOrder.LayoutOrder })
	UI.new("UIPadding", f, { PaddingLeft = UDim.new(0, 2), PaddingTop = UDim.new(0, 2) })
	local tiles = {}
	for i, e in cards do
		local b = K.tile(f, e.c, openCard(e.u))
		b.LayoutOrder = i
		tiles[i] = { b = b, c = e.c, done = false }
	end
	-- só desenha as criaturas que estão à vista: coleção cheia (120) pesaria no celular
	local function visible()
		local y0 = f.CanvasPosition.Y / math.max(0.1, f.AbsoluteSize.Y / h)
		for i, t in tiles do
			local y = math.floor((i - 1) / 6) * 86
			if not t.done and y > y0 - 90 and y < y0 + h + 90 then
				t.done = true
				K.sprite(t.b, { kind = "creature", species = t.c.species, shiny = t.c.shiny }, 48, UDim2.new(0.5, 0, 0, 3))
			end
		end
	end
	visible()
	f:GetPropertyChangedSignal("CanvasPosition"):Connect(visible)
end
return M
