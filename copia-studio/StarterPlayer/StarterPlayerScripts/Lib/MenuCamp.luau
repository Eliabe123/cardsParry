--!strict
-- Aba Fogueira: Descanso (Frasco, bolsa e a aula), Cozinha (Banquete, comida e óleo) e Memória do Dia.
local RS = game:GetService("ReplicatedStorage")
local UI = require(script.Parent.UI)
local Icons = require(script.Parent.Icons)
local K = require(script.Parent.MenuKit)
local B = require(RS.Shared.Configs.BalanceConfig)
local Gear = require(RS.Shared.Configs.Gear)
local Cards = require(RS.Shared.Configs.Cards)
local Text = require(RS.Shared.Configs.Text)
local Rules = require(RS.Shared.Logic.MenuRules)
local Unlocks = require(RS.Shared.Logic.Unlocks)
local T, L, nm = UI.T, K.L, K.nm
local M = {}

-- ===== Descanso =====
local function bag(l: Instance, s: any)
	local pouch, kept = Rules.total(s.pouch), Rules.total(s.materials)
	if pouch > 0 then
		K.section(l, L("NA BOLSA", "IN YOUR POUCH"))
		local risk = s.pouchRisk == true
		local f = UI.frame(l, { BackgroundColor3 = if risk then Color3.fromRGB(70, 28, 38) else T.panel2, LayoutOrder = K.next() })
		UI.px(f, if risk then T.bad else T.line)
		K.chips(f, s.pouch, 12, 9)
		local _, h = K.text(f, if risk then L("EM RISCO! Vença quem te derrotou para salvar. Descansar ou lutar com outro perde metade.", "AT RISK! Beat whoever beat you to save it. Resting or fighting someone else loses half.") else L("Descanse para guardar.", "Rest to keep it safe."), 12, 34, K.W - 32, 12, { TextColor3 = if risk then Color3.fromRGB(255, 190, 180) else T.dim })
		f.Size = UDim2.fromOffset(K.W - 8, 42 + h)
	end
	if kept > 0 then
		K.section(l, L("GUARDADO", "STORED"))
		local f = UI.frame(l, { BackgroundColor3 = T.bg, Size = UDim2.fromOffset(K.W - 8, 38), LayoutOrder = K.next() })
		UI.px(f, T.line)
		K.chips(f, s.materials, 12, 9, true)
	end
end
local function rest(c: K.Ctx, y: number)
	local s = c.slot
	local l = K.list(c.body, "rest", 0, y, K.W, K.H - y)
	local flask = string.rep("●", s.campfire.flask) .. string.rep("○", math.max(0, B.Combat.FlaskCharges - s.campfire.flask))
	local safe = Rules.total(s.pouch) > 0 and not s.pouchRisk
	-- o preço do descanso (a Sequência) é dito antes do toque
	local streak = s.stats.streak or 0
	K.row(l, L("Descansar", "Rest") .. "  ·  " .. L("Frasco ", "Flask ") .. flask, L("Enche o Frasco. É de graça.", "Refills the Flask. Free.") .. (if safe then L(" Guarda a sua bolsa.", " Stores your pouch.") else "") .. (if streak > 1 then L((" Sua Sequência de %d recomeça."):format(streak), (" Your Streak of %d starts over."):format(streak)) else ""), L("Descansar", "Rest"), function() c.ask("rest", "CampRest", true) end, { mark = true, icon = "camp", off = c.waiting("rest") })
	bag(l, s)
	-- o que ainda não abriu: um só, com o motivo
	if c.open("meals") and not c.open("daily") and c.on("DailyMemory") then
		K.row(l, nm(Unlocks.Items.daily.name), L("Trancada: abre no nível 6 ou ao vencer o 1º Chefe.", "Locked: opens at level 6 or by beating the 1st Boss."), nil, nil, { icon = "lock", tint = T.dim })
	end
	if s.tutorialDone and c.on("Tutorial") then
		K.row(l, L("Refazer a aula", "Replay the lesson"), L("A luta do começo, passo a passo. Você não perde nada.", "The first fight, step by step. You lose nothing."), L("Treinar", "Train"), function() c.ask("lesson", "TutorialStart", { again = true }) end, { icon = "parry", off = c.waiting("lesson") })
	end
end

-- ===== Cozinha =====
local MEALS = {
	{ "stew", "Ensopado", "Stew", "+10% de vida", "+10% health", 30 },
	{ "roast", "Assado", "Roast", "+8% de Postura", "+8% Posture", 30 },
	{ "tea", "Chá", "Tea", "Frasco cura +20%", "Flask heals +20%", 20 },
}
local function cook(c: K.Ctx, y: number)
	local s = c.slot
	local new = c.look("meals")
	local l = K.list(c.body, "cook", 0, y, K.W, K.H - y)
	if c.on("Feast") then
		local st, secs = Rules.feast(s, c.now)
		local t = Rules.clock(secs, Text.lang)
		local sub = if st == "on" then L("Valendo! Faltam ", "Active! Time left: ") .. t .. L(". Chance de prêmio raro em dobro.", ". Rare prize chance doubled.")
			elseif st == "used" then L("O de hoje já foi. Volta em ", "Today's is done. Back in ") .. t .. "."
			else L(("Grátis, 1 vez por dia: 2x a chance de prêmio raro, %d min."):format(B.Feast.Minutes), ("Free, once a day: 2x rare prize chance for %d min."):format(B.Feast.Minutes))
		K.row(l, L("Banquete do Caçador", "Hunter's Feast"), sub, if st == "ready" then L("Servir", "Serve") else nil, function() c.ask("feast", "Cook", { id = "feast" }) end, { icon = "gift", mark = st == "ready", on = st == "on", fresh = new, off = c.waiting("feast") })
	end
	local left = math.ceil(Rules.mealLeft(s, c.now) / 60)
	local big = K.big()
	local tall = math.floor(18 * big + 16 * big + 60)
	local mr = UI.frame(l, { Size = UDim2.fromOffset(K.W - 8, tall), BackgroundTransparency = 1, LayoutOrder = K.next() })
	local w = (K.W - 8 - 12) / 3
	for i, d in MEALS do
		local id, price = d[1] :: string, d[6] :: number
		local on = left > 0 and s.campfire.meal.id == id
		local f = UI.frame(mr, { Size = UDim2.fromOffset(w, tall), Position = UDim2.fromOffset((i - 1) * (w + 6), 0), BackgroundColor3 = if on then K.Warm else T.panel2 })
		UI.px(f, if on then T.accent else T.line)
		local _, h = K.text(f, L(d[2] :: string, d[3] :: string), 8, 5, w - 50, 14, { Font = T.fontBold })
		K.text(f, L(d[4] :: string, d[5] :: string), 8, 5 + h, w - 46, 12, { TextColor3 = T.dim }, if big > 1 then 2 else 1)
		Icons.put(f, id, 30, UDim2.new(1, -38, 0, 7), 2)
		local b = UI.button(f, if on then L(("mais %d min"):format(left), ("%d min left"):format(left)) else tostring(price), function() c.ask("cook", "Cook", { id = id }) end, { Size = UDim2.new(1, -12, 0, 44), Position = UDim2.new(0, 6, 1, -49), TextSize = 14 })
		if not on then UI.cap(b, "coin", "mid", 18) end
		if s.gold < price or c.waiting("cook") then UI.off(b, true) end
	end
	-- óleo feito na hora com o que caiu das lutas
	K.section(l, L(("ÓLEO: junte %d de um elemento para a sua Mira usar por 3 lutas"):format(B.Materials.OilCost), ("OIL: gather %d of one element and your Aim uses it for 3 fights"):format(B.Materials.OilCost)))
	local ow = (K.W - 8 - 4 * 5) / 5
	local ot = 50 + K.fs(12)
	local oil = UI.frame(l, { Size = UDim2.fromOffset(K.W - 8, ot), BackgroundTransparency = 1, LayoutOrder = K.next() })
	for i, el in K.Elements do
		local have = s.materials[el] or 0
		local left3 = (s.campfire.oils or {})[el] or 0
		local b = UI.button(oil, "", function() c.ask("oil", "MakeOil", { element = el }) end, { Name = "Oil_" .. el, Size = UDim2.fromOffset(ow, ot), Position = UDim2.fromOffset((i - 1) * (ow + 5), 0), BackgroundColor3 = if left3 > 0 then K.Warm else T.panel2 })
		Icons.put(b, "oil", 26, UDim2.fromOffset(9, 6), 2, Cards.Elements[el])
		local enough = have >= B.Materials.OilCost
		Icons.put(b, el, 16, UDim2.fromOffset(40, 11), 2)
		UI.label(b, ("%d/%d"):format(have, B.Materials.OilCost), { Size = UDim2.new(1, -60, 0, 20), Position = UDim2.fromOffset(59, 9), TextSize = 12, Font = T.fontBold, TextColor3 = if enough then T.good else T.dim, TextWrapped = false })
		K.text(b, if left3 > 0 then L(("mais %d lutas"):format(left3), ("%d fights left"):format(left3)) else nm(Gear.Oils[el]), 4, 36, ow - 8, 12, { TextXAlignment = Enum.TextXAlignment.Center, Font = T.fontBold, TextColor3 = if left3 > 0 then T.accent else T.text }, 1)
		if left3 > 0 then UI.gold(b, true) end
		if not enough or c.waiting("oil") then UI.off(b, true) end
	end
end

-- ===== Memória do Dia =====
local function daily(c: K.Ctx, y: number)
	c.look("daily")
	local s = c.slot
	local d = c.info.daily
	-- pede no máximo a cada 5 s; se em 4 s nada vier, a página diz e deixa tentar de novo
	local asked = c.info.dailyAsked or -99
	if os.clock() - asked > 5 and (not d or not c.mem.dailyFresh) then
		c.info.dailyAsked = os.clock()
		c.mem.dailyFresh = true
		c.ask("dailyinfo", "DailyStart", { info = true })
	end
	if not d then
		local l = K.list(c.body, "daily", 0, y, K.W, K.H - y)
		if c.waiting("dailyinfo") then K.row(l, L("Buscando a memória de hoje...", "Looking for today's memory..."), nil, nil, nil, { icon = "clock" })
		else K.row(l, L("A memória de hoje não respondeu.", "Today's memory did not answer."), L("O resto do jogo segue normal.", "The rest of the game works fine."), L("Tentar de novo", "Try again"), function() c.mem.dailyFresh = nil c.info.dailyAsked = nil c.draw() end, { icon = "clock", mark = true }) end
		return
	end
	local h = K.H - y
	local LW, RX = 158, 166
	local RW = K.W - RX - 4
	-- quem é o Chefe de hoje, e o botão de lutar embaixo dele
	local side = UI.frame(c.body, { Size = UDim2.fromOffset(LW, h), Position = UDim2.fromOffset(0, y), BackgroundColor3 = Cards.Species[d.species].color:Lerp(T.bg, 0.8) })
	UI.px(side, T.line)
	local art = h - 44 - K.fs(15) * 2 - K.fs(12) - 22
	K.sprite(side, { kind = "creature", species = d.species }, art, UDim2.new(0.5, 0, 0, 6), true)
	local _, nh = K.text(side, nm(d.boss), 6, art + 8, LW - 12, 15, { Font = T.fontBold, TextXAlignment = Enum.TextXAlignment.Center }, 2)
	K.text(side, Text.get("lv") .. " " .. d.level, 6, art + 8 + nh, LW - 12, 12, { TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Center })
	local locked = d.locked ~= nil or not c.open("daily")
	local go = UI.button(side, if c.waiting("dailygo") then L("Abrindo...", "Opening...") elseif locked then L("Trancada", "Locked") else L("Lutar", "Fight"), function() c.ask("dailygo", "DailyStart", true) end, { Size = UDim2.new(1, -16, 0, 44), Position = UDim2.new(0, 8, 1, -50), TextSize = 16, BackgroundColor3 = if locked then T.panel2 else Color3.fromRGB(150, 84, 34) })
	go:SetAttribute("PadFirst", true)
	if locked or c.waiting("dailygo") then UI.off(go, true) else UI.gold(go, true) end
	-- a regra de hoje é o que muda: vem primeiro
	local l = K.list(c.body, "daily", RX, y, RW, h)
	if locked then K.fact(l, "lock", L("TRANCADA", "LOCKED"), L("Chegue ao nível 6 ou vença o 1º Chefe.", "Reach level 6 or beat the 1st Boss."), { on = true }) end
	if d.rule then K.fact(l, "star", L("REGRA DE HOJE: ", "TODAY'S RULE: ") .. Text.upper(nm(d.rule.name)), nm(d.rule.desc), { on = true }) end
	local p = d.prize or { gold = 300, seals = 3 }
	K.fact(l, if d.claimed then "check" else "gift", L("PRÊMIO", "PRIZE"), if d.claimed then L("O de hoje já é seu. Lutar de novo vale pelo placar.", "Today's is yours. Fight again for the board.") else L(("1ª vitória: %d de ouro e %d Selos."):format(p.gold, p.seals), ("First win: %d gold and %d Seals."):format(p.gold, p.seals)))
	-- marca antiga vinha como tabela; a nova é só o número
	local best = if type(d.best) == "table" then d.best.turns else d.best
	local mine = if best then L(("Sua marca: %d turnos."):format(best), ("Your best: %d turns."):format(best)) else L("Você ainda não venceu hoje.", "You haven't won today yet.")
	if d.endsIn then mine ..= L(" Muda em ", " Changes in ") .. Rules.clock(math.max(0, d.endsIn - (os.clock() - (c.info.dailyAt or os.clock()))), Text.lang) .. "." end
	K.fact(l, "clock", L("VOCÊ", "YOU"), mine)
	local size = d.size or 1
	local who = if size <= 1 then L("sozinho", "solo") else L(("grupo de %d"):format(size), ("party of %d"):format(size))
	K.section(l, (if d.boardAll == false then L("PLACAR DESTE SERVIDOR", "THIS SERVER'S BOARD") else L("PLACAR DE HOJE", "TODAY'S BOARD")) .. "  ·  " .. who)
	local board = d.board or {}
	if #board == 0 then K.note(l, L("Ninguém venceu ainda. O 1º lugar está vazio.", "Nobody has won yet. First place is empty."), T.text) end
	for i, e in board do
		local line = UI.frame(l, { Size = UDim2.fromOffset(RW - 8, K.fs(13) + 8), BackgroundColor3 = if i % 2 == 0 then T.bg else T.panel2, LayoutOrder = K.next() })
		local rw = K.wide(L("00 turnos", "00 turns"), 13, true) + 8
		UI.label(line, ("%d. %s"):format(i, e.name), { Size = UDim2.new(1, -rw - 14, 1, 0), Position = UDim2.fromOffset(8, 0), TextSize = K.fs(13), TextColor3 = if i == 1 then T.accent else T.text, Font = if i == 1 then T.fontBold else T.font, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, Own = true })
		UI.label(line, L(("%d turnos"):format(e.turns), ("%d turns"):format(e.turns)), { Size = UDim2.new(0, rw, 1, 0), Position = UDim2.new(1, -rw - 6, 0, 0), TextSize = K.fs(13), Font = T.fontBold, TextXAlignment = Enum.TextXAlignment.Right, TextWrapped = false, Own = true })
	end
	if s.trainer.level < d.level - 3 then K.note(l, L("Ele é bem mais forte que você. Chame um amigo.", "It is much stronger than you. Bring a friend.")) end
end

function M.pages(c: K.Ctx): { K.Page }
	local out: { K.Page } = { { id = "rest", pt = "Descanso", en = "Rest", icon = "camp" } }
	if c.open("meals") then table.insert(out, { id = "cook", pt = "Cozinha", en = "Kitchen", icon = "stew", fresh = c.fresh("meals") }) end
	if c.open("daily") then table.insert(out, { id = "daily", pt = "Memória do Dia", en = "Daily Memory", icon = "star", fresh = c.fresh("daily") }) end
	return out
end
function M.draw(c: K.Ctx)
	local y = K.pages(c, M.pages(c))
	if c.page == "cook" then cook(c, y) elseif c.page == "daily" then daily(c, y) else rest(c, y) end
end
return M
