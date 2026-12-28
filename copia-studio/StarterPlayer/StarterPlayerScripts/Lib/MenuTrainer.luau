--!strict
-- Aba Treinador: Talentos, Itens (arma e relíquias) e Estilo (visual, título, moldura e gestos). O boneco fica sempre à vista.
local RS = game:GetService("ReplicatedStorage")
local UI = require(script.Parent.UI)
local K = require(script.Parent.MenuKit)
local Net = require(RS.Shared.NetClient)
local B = require(RS.Shared.Configs.BalanceConfig)
local Works = require(RS.Shared.Logic.WorkRules)
local Cosmetics = require(RS.Shared.Configs.Cosmetics)
local Gear = require(RS.Shared.Configs.Gear)
local Looks = require(RS.Shared.Configs.Looks)
local Story = require(RS.Shared.Configs.Story)
local Talents = require(RS.Shared.Configs.Talents)
local Text = require(RS.Shared.Configs.Text)
local CM = require(RS.Shared.Logic.CombatMath)
local Rules = require(RS.Shared.Logic.MenuRules)
local T, L, nm = UI.T, K.L, K.nm
local M = {}
local LIST_X, LIST_W = 160, 330

-- "Arco Curto +2"
function M.weaponName(tr: any, id: string): string
	local lv = Gear.weaponLevel(tr, id)
	return nm(Gear.Weapons[id].name) .. (if lv > 0 then " +" .. lv else "")
end
function M.allowed(tr: any): number return math.min(20, math.floor(tr.level / 2)) end
-- há Talento esperando escolha?
function M.waiting(s: any): boolean return #s.trainer.talentRolls > 0 or #s.trainer.talents < M.allowed(s.trainer) end

local function talents(c: K.Ctx, l: ScrollingFrame)
	c.look("trainer")
	local s = c.slot
	local tr = s.trainer
	local allowed = M.allowed(tr)
	if tr.past == "" then
		K.section(l, L("QUEM VOCÊ ERA ANTES?", "WHO WERE YOU BEFORE?"))
		for _, id in Story.PastOrder do K.row(l, nm(Story.Past[id]), nm(Story.Past[id].line), L("Escolher", "Choose"), function() c.ask("past", "SetPast", { id = id }) end, { icon = K.Attr[Story.Past[id].attr], bw = 84, off = c.waiting("past") }) end
	end
	if #tr.talentRolls > 0 then
		K.section(l, L("ESCOLHA 1 TALENTO", "PICK 1 TALENT"))
		for _, id in tr.talentRolls do
			local t = Talents.Talents[id]
			if t then K.row(l, nm(t.name) .. (if t.team then " ◆" else ""), nm(t.desc), L("Aprender", "Learn"), function() c.ask("talent", "ChooseTalent", { id = id }) end, { icon = K.Attr[t.attr], bw = 88, off = c.waiting("talent") }) end
		end
	end
	K.section(l, L(("TALENTOS %d/%d"):format(#tr.talents, allowed), ("TALENTS %d/%d"):format(#tr.talents, allowed)))
	if #tr.talents < allowed and #tr.talentRolls == 0 then K.row(l, L("Talento novo!", "New Talent!"), L("Três opções. Você fica com uma.", "Three options. You keep one."), L("Ver", "See"), function() c.ask("talent", "OfferTalents", true) end, { main = true, icon = "star", bw = 80, off = c.waiting("talent") })
	elseif #tr.talents == 0 and allowed == 0 then K.row(l, L("O primeiro Talento vem no nível 2.", "Your first Talent comes at level 2."), nil, nil, nil, { icon = "lock" }) end
	for _, id in tr.talents do
		local t = Talents.Talents[id]
		if t then K.row(l, nm(t.name) .. (if t.team then " ◆" else ""), nm(t.desc), tostring(Works.talentSwap(c.slot)), function() c.ask("talent", "SwapTalent", { id = id }) end, { icon = K.Attr[t.attr], coin = true, bw = 84, off = not c.near.fire or s.gold < Works.talentSwap(c.slot) or #tr.talentRolls > 0 or c.waiting("talent") }) end
	end
	if #tr.talents > 0 and not c.near.fire and not M.waiting(s) then K.camp(l, c, L("Troca só na fogueira", "Swaps: campfire only"))
	elseif #tr.talents > 0 then K.note(l, L("O botão com ouro troca o Talento por outro do mesmo sorteio. ◆ ajuda o grupo todo.", "The gold button swaps the Talent for another from the same draw. ◆ helps the whole party.")) end
	if Story.Past[tr.past] then K.fact(l, "trainer", L("SEU PASSADO: ", "YOUR PAST: ") .. Text.upper(nm(Story.Past[tr.past])), nm(Story.Past[tr.past].line)) end
end

local function gear(c: K.Ctx, l: ScrollingFrame)
	local s = c.slot
	local tr = s.trainer
	K.section(l, L("ARMA", "WEAPON"))
	for _, id in Gear.WeaponOrder do
		if id == "crossbow" or s.flags["own_" .. id] then
			local on = tr.weapon == id
			K.row(l, M.weaponName(tr, id), nm(Gear.Weapons[id].desc), if not on then L("Usar", "Use") else nil, function() c.ask("weapon", "EquipWeapon", { id = id }) end, { on = on, icon = id, bw = 72, off = c.waiting("weapon") })
		end
	end
	if not c.open("relics") then
		K.row(l, L("Relíquias", "Relics"), L("Você ainda não achou nenhuma. Moradores guardam algumas.", "You haven't found any yet. Villagers keep some."), nil, nil, { icon = "lock", tint = T.dim })
		return
	end
	local new, learned = c.look("relics"), if c.open("learn") then c.look("learn") else false
	-- a palavra NOVO! fica na relíquia que é nova; só vai para o título se nenhuma linha a levar
	local first = false
	for _, id in Gear.RelicOrder do if s.flags["relic_" .. id] then first = true end end
	K.section(l, L(("RELÍQUIAS %d/2"):format(#tr.relics), ("RELICS %d/2"):format(#tr.relics)), new and not first)
	local any = false
	for _, id in Gear.RelicOrder do
		if s.flags["relic_" .. id] then
			any = true
			local on = table.find(tr.relics, id)
			local n, done = Rules.learn(s, id)
			local sub = nm(Gear.Relics[id].desc)
			if done then sub ..= L(" Aprendida: já pode ir para uma carta.", " Learned: it can go into a card.")
			elseif n > 0 then sub ..= L((" Aprendendo: %d de %d vitórias."):format(n, B.Relics.LearnWins), (" Learning: %d of %d wins."):format(n, B.Relics.LearnWins)) end
			K.row(l, nm(Gear.Relics[id].name), sub, if on then L("Tirar", "Remove") else L("Usar", "Use"), function()
				c.ask("gear", "EquipRelic", if on then { id = "", idx = on } else { id = id, idx = if #tr.relics >= 2 then 2 else #tr.relics + 1 })
			end, { on = on ~= nil, icon = id, bw = 72, fresh = done and learned or new and first, off = c.waiting("gear") })
			first = false
		end
	end
	if not any then K.row(l, L("Nenhuma ainda.", "None yet."), L("Contratos, amizades e a Dona Brasa têm algumas.", "Contracts, friendships and Dona Brasa have some."), nil, nil, { icon = "gift" })
	elseif c.open("learn") then K.note(l, L("Para usar uma passiva aprendida: abra Cartas e toque na carta.", "To use a learned passive: open Cards and tap the card."), T.good)
	else K.note(l, L(("Vença %d lutas com uma relíquia no corpo para aprender a passiva dela."):format(B.Relics.LearnWins), ("Win %d fights wearing a relic to learn its passive."):format(B.Relics.LearnWins))) end
end

-- ◀ Cabelo 2/3 ▶ (a tela de criação usa a mesma peça)
function M.stepper(parent: Instance, x: number, y: number, w: number, name: string, label: string, cb: (number) -> (), z: number?): TextLabel
	local f = UI.frame(parent, { Size = UDim2.fromOffset(w, 44), Position = UDim2.fromOffset(x, y), BackgroundTransparency = 1, ZIndex = z or 1 })
	UI.button(f, "◀", function() cb(-1) end, { Size = UDim2.fromOffset(44, 44), TextSize = 15 })
	local mid = UI.frame(f, { Size = UDim2.new(1, -92, 1, 0), Position = UDim2.fromOffset(46, 0), BackgroundColor3 = T.bg })
	UI.px(mid, T.line)
	UI.label(mid, name, { Size = UDim2.new(1, -4, 0, 18), Position = UDim2.fromOffset(2, 5), TextSize = 12, TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false })
	local value = UI.label(mid, label, { Size = UDim2.new(1, -4, 0, 18), Position = UDim2.fromOffset(2, 21), TextSize = 13, Font = T.fontBold, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false })
	UI.button(f, "▶", function() cb(1) end, { Size = UDim2.fromOffset(44, 44), Position = UDim2.new(1, -44, 0, 0), TextSize = 15 })
	return value
end
-- próximo visual: a roupa ganha no Álbum só entra na roda de quem a tem
function M.step(appearance: any, account: any, k: string, d: number): any
	local a = table.clone(appearance)
	local max = Looks.max(k, account)
	a[k] = (math.clamp(a[k] or 1, 1, max) - 1 + d) % max + 1
	return a
end
-- o visual muda na hora no Menu; toques seguidos viram um pedido só, e depois vale o que o servidor gravou
local turn = 0
local function wearLook(c: K.Ctx, k: string, d: number)
	local nx = M.step(c.mem.look or c.slot.trainer.appearance, c.account, k, d)
	c.mem.look = nx
	turn += 1
	local mine = turn
	task.delay(0.35, function()
		if mine ~= turn then return end
		Net.fire("SetAppearance", nx)
		task.wait(2)
		if mine == turn and c.mem.look == nx then
			c.mem.look = nil
			c.draw()
		end
	end)
	c.draw()
end
local function style(c: K.Ctx, l: ScrollingFrame)
	local s = c.slot
	local ap = c.mem.look or s.trainer.appearance
	local look = UI.frame(l, { Size = UDim2.fromOffset(322, 94), BackgroundTransparency = 1, LayoutOrder = K.next() })
	for i, k in Looks.Order do
		local max = Looks.max(k, c.account)
		M.stepper(look, ((i - 1) % 2) * 164, (i - 1) // 2 * 50, 158, nm(Looks.Names[k]), ("%d/%d"):format(math.clamp(ap[k] or 1, 1, max), max), function(d) wearLook(c, k, d) end)
	end
	-- nome desta aventura (o servidor passa pelo filtro do Roblox)
	K.section(l, L("NOME", "NAME"))
	local nr = UI.frame(l, { Size = UDim2.fromOffset(322, 54), BackgroundColor3 = T.panel2, LayoutOrder = K.next() })
	UI.px(nr, T.line)
	local box = K.field(nr, 5, 5, 214, L("Toque e escreva", "Tap and type"), c.mem.name or s.name, 16, function(text) c.mem.name = text end)
	local nb = UI.button(nr, if c.waiting("name") then "..." else L("Trocar", "Change"), function()
		local name = Rules.name(box.Text)
		if name == s.name then return K.focus(box) end
		c.mem.nameSays = nil
		c.ask("name", "SetName", { name = name })
	end, { Size = UDim2.fromOffset(90, 44), Position = UDim2.new(1, -96, 0, 5), TextSize = 13 })
	if c.waiting("name") then UI.off(nb, true) end
	if c.mem.nameSays then K.note(l, c.mem.nameSays, if c.mem.nameOk then T.good else Color3.fromRGB(255, 150, 140)) end
	local titles: { any }, frames: { any }, emotes: { any } = {}, {}, {}
	-- a obra dos visuais pode trazer peças de passe: só entram na lista de quem já as tem
	local all: { string } = if (Cosmetics :: any).visible then (Cosmetics :: any).visible(c.account) else Cosmetics.Order
	for _, id in all do
		local it = Cosmetics.Items[id]
		if it.kind == "title" then table.insert(titles, it) elseif it.kind == "frame" then table.insert(frames, it) elseif it.kind == "emote" then table.insert(emotes, it) end
	end
	-- gesto: fecha o Menu para todo mundo ver
	K.section(l, L("GESTOS", "EMOTES"))
	for _, it in emotes do
		local has = Cosmetics.owns(c.account, it.id)
		K.row(l, nm(it.name), if has then L("Faz no mapa, para todos verem.", "Do it on the map for all to see.") else L("Como ganhar: ", "How to get: ") .. nm(it.how) .. ".", if has then L("Fazer", "Do it") else nil, function() c.close() Net.fire("Emote", { id = it.id }) end, { icon = if has then "party" else "lock", bw = 72, tint = if has then nil else T.dim })
	end
	local function wear(list: { any }, key: string)
		for _, it in list do
			local has, on = Cosmetics.owns(c.account, it.id), s.look[key] == it.id
			K.row(l, nm(it.name), if has then (if on then L("Em uso.", "In use.") else L("É seu.", "It's yours.")) else L("Como ganhar: ", "How to get: ") .. nm(it.how) .. ".", if has then (if on then L("Tirar", "Remove") else L("Usar", "Use")) else nil, function() c.ask("look", "SetLook", { [key] = if on then false else it.id }) end, { icon = if has then "star" else "lock", on = on, bw = 72, tint = if has then nil else T.dim, off = c.waiting("look") })
		end
	end
	K.section(l, L("TÍTULO (embaixo do seu nome no mapa)", "TITLE (under your name on the map)"))
	wear(titles, "title")
	K.section(l, L("MOLDURA DAS SUAS CARTAS", "FRAME FOR YOUR CARDS"))
	wear(frames, "frame")
end

function M.pages(c: K.Ctx): { K.Page }
	return {
		{ id = "talents", pt = "Talentos", en = "Talents", icon = "star", fresh = c.fresh("trainer") },
		{ id = "gear", pt = "Itens", en = "Gear", icon = c.slot.trainer.weapon, fresh = c.fresh("relics") or c.fresh("learn") },
		{ id = "style", pt = "Visual", en = "Look", icon = "trainer" },
	}
end
function M.draw(c: K.Ctx)
	local s = c.slot
	local tr = s.trainer
	local side = UI.frame(c.body, { Size = UDim2.fromOffset(152, K.H), BackgroundColor3 = T.bg })
	UI.px(side, T.line)
	local title = s.look.title and Cosmetics.Items[s.look.title]
	local foot = K.fs(15) + K.fs(12) * (if title then 2 else 1) + 46
	K.sprite(side, { kind = "trainer", appearance = c.mem.look or tr.appearance }, math.min(148, K.H - foot - 14), UDim2.new(0.5, 0, 0, math.max(8, (K.H - foot - 148) / 2 + 4)), true)
	local y = K.H - foot
	local center = Enum.TextXAlignment.Center
	local _, h = K.text(side, s.name, 6, y, 140, 15, { Font = T.fontBold, TextXAlignment = center, TextScaled = true, TextTruncate = Enum.TextTruncate.None }, 1) -- nome comprido encolhe em vez de cortar
	y += h
	if title then
		local _, th = K.text(side, nm(title.name), 6, y, 140, 12, { Font = T.fontBold, TextColor3 = T.accent, TextXAlignment = center }, 1)
		y += th
	end
	local _, lh = K.text(side, L("Nível ", "Level ") .. tr.level, 6, y, 140, 12, { TextColor3 = T.dim, TextXAlignment = center }, 1)
	local xb = UI.bar(side, T.accent, { Size = UDim2.new(1, -20, 0, 16), Position = UDim2.fromOffset(10, y + lh + 4) })
	if tr.level >= B.Progression.MaxLevel then
		xb.set(1, false)
		xb.text(L("nível máximo", "max level"))
	else
		local need = CM.xpForLevel(tr.level)
		xb.set(tr.xp / need, false)
		xb.text(("%d / %d XP"):format(tr.xp, need))
	end
	local top = K.pages(c, M.pages(c), LIST_X, LIST_W - 8)
	local l = K.list(c.body, c.page or "", LIST_X, top, LIST_W, K.H - top)
	if c.page == "gear" then gear(c, l) elseif c.page == "style" then style(c, l) else talents(c, l) end
end
return M
