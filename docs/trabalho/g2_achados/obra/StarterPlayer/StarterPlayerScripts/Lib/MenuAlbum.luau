--!strict
-- Aba Álbum: as 20 espécies com o que já se descobriu de cada uma, o guia das Elites e as metas.
local RS = game:GetService("ReplicatedStorage")
local UI = require(script.Parent.UI)
local Icons = require(script.Parent.Icons)
local CardFace = require(script.Parent.CardFace)
local K = require(script.Parent.MenuKit)
local B = require(RS.Shared.Configs.BalanceConfig)
local Cards = require(RS.Shared.Configs.Cards)
local Cosmetics = require(RS.Shared.Configs.Cosmetics)
local Enemies = require(RS.Shared.Configs.Enemies)
local Story = require(RS.Shared.Configs.Story)
local Text = require(RS.Shared.Configs.Text)
local Drops = require(RS.Shared.Logic.Drops)
local Pattern = require(RS.Shared.Logic.Pattern)
local Rules = require(RS.Shared.Logic.MenuRules)
local Finds = require(RS.Shared.Configs.Finds)
local FindRules = require(RS.Shared.Logic.FindRules)
local T, L, nm = UI.T, K.L, K.nm
local M = {}

-- elemento que bate mais forte nesta espécie
local function weakTo(element: string): string?
	for el, beats in B.Elements.StrongAgainst do if beats == element then return el end end
	return nil
end
-- "3%", "4,5%"
local function pct(p: number): string
	local v = math.floor(p * 1000 + 0.5) / 10
	local s = if v % 1 == 0 then ("%d%%"):format(v) else ("%.1f%%"):format(v)
	return if Text.lang == "en" then s else (s:gsub("%.", ","))
end
local WHEN = { any = nil, night = { pt = " (de noite)", en = " (at night)" }, storm = { pt = " (na tempestade)", en = " (in storms)" } } :: { [string]: any }
local function whereFrom(id: string): string
	local sp = Cards.Species[id]
	local kind, who = string.match(sp.source, "^(%a+):?(.*)$")
	if kind == "friendship" then return L("Presente de amizade: ", "Friendship gift: ") .. Story.Npcs[who :: string].name .. "." end
	if kind == "contract" then return L("Contrato: ", "Contract: ") .. nm(Story.Contracts[who :: string].title) .. "." end
	if kind == "boss" then
		local b = Enemies.Bosses["boss" .. (who :: string)]
		return L("Fica com quem vence: ", "Belongs to whoever beats: ") .. nm((b :: any).name or sp.name) .. "."
	end
	local names = {}
	for _, p in Rules.places(id) do table.insert(names, nm(p.name) .. (if WHEN[p.when] then nm(WHEN[p.when]) else "")) end
	local text = if #names > 0 then table.concat(names, ", ") .. "." else L("Anda solta pelo mapa.", "Roams the map.")
	return text .. (if sp.condition then L(" Só de noite ou na tempestade.", " Only at night or in storms.") else "")
end

-- ===== Uma espécie =====
local function detail(c: K.Ctx, id: string, y: number)
	local s = c.slot
	local sp = Cards.Species[id]
	local seen, got = s.album.seen[id] == true, s.album.captured[id] or 0
	local h = K.H - y
	local side = UI.frame(c.body, { Size = UDim2.fromOffset(152, h - 50), Position = UDim2.fromOffset(0, y), BackgroundColor3 = if seen then sp.color:Lerp(T.bg, 0.78) else T.bg })
	UI.px(side, if got > 0 and CardFace.myFrame then CardFace.myFrame else T.line)
	local art = math.floor(h - 50 - K.fs(16) - K.fs(11) * 2 - 26)
	local an = K.sprite(side, { kind = "creature", species = id }, art, UDim2.new(0.5, 0, 0, 6), seen)
	if not seen then K.darken(an.holder) end
	local _, nh = K.text(side, if seen then nm(sp.name) else "???", 4, art + 9, 144, 16, { Font = T.fontBold, TextXAlignment = Enum.TextXAlignment.Center }, 1)
	K.text(side, if seen then ("%s · %s\n%s"):format(Text.get(sp.element), Text.get(sp.class), Text.get(sp.rarity)) else L("Ainda não vista", "Not seen yet"), 4, art + 9 + nh, 144, 11, { TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Center }, 2)
	UI.cap(UI.button(c.body, L("Voltar", "Back"), function() c.mem.species = nil c.go("album", "species") end, { Name = "BackBtn", Size = UDim2.fromOffset(152, 44), Position = UDim2.fromOffset(0, K.H - 44), TextSize = 14 }), "back", "mid", 18)

	local l = K.list(c.body, "sp" .. id, 160, y, 330, h)
	local wild = sp.source == "map"
	if wild and seen then
		local on = s.album.tracked == id
		K.row(l, if on then L("Seguindo o rastro!", "On its trail!") else L("Seguir o rastro", "Follow its trail"), L("Ela aparece bem mais vezes perto de você.", "It shows up much more often near you."), if on then L("Parar", "Stop") else L("Rastrear", "Track"), function() c.ask("track", "TrackSpecies", { id = if on then false else id }) end, { icon = "lens", on = on, mark = not on, bw = 92, off = c.waiting("track") })
	end
	local weak = weakTo(sp.element)
	if weak and s.album.weakness[id] then K.fact(l, weak, L("FRAQUEZA: ", "WEAKNESS: ") .. Text.upper(Text.get(weak)), L(("Leva %d%% a mais de dano e perde mais Postura."):format((B.Elements.AdvantageMultiplier - 1) * 100 + 0.5), ("Takes %d%% more damage and loses more Posture."):format((B.Elements.AdvantageMultiplier - 1) * 100 + 0.5)))
	else K.fact(l, "lock", L("FRAQUEZA: ???", "WEAKNESS: ???"), L("Acerte com o elemento certo para descobrir.", "Hit it with the right element to find out."), { dim = true, tint = T.dim }) end
	if got > 0 then K.fact(l, "clock", L("RITMO DOS GOLPES", "ATTACK RHYTHM"), nm(Pattern.Rhythms[sp.class].text))
	else K.fact(l, "lock", L("RITMO DOS GOLPES: ???", "ATTACK RHYTHM: ???"), if wild then L("Capture uma para aprender o ritmo.", "Capture one to learn its rhythm.") else L("Tenha esta carta para aprender o ritmo.", "Own this card to learn its rhythm."), { dim = true, tint = T.dim }) end
	-- o que o Tito anotou dela: só para quem já a tem
	local note = got > 0 and (Cards :: any).Notes and (Cards :: any).Notes[id]
	if note then K.fact(l, "pencil", L("CADERNO DO TITO", "TITO'S NOTEBOOK"), nm(note), { on = true }) end
	K.fact(l, "north", L("ONDE ACHAR", "WHERE TO FIND"), whereFrom(id))
	-- a mesma conta do sorteio (Logic/Drops); com o Banquete valendo, já dobrada
	if wild and c.on("Drops") then
		local dbl = if Rules.feast(s, c.now) == "on" and c.on("Feast") then 2 else 1
		local function ch(tier: string, kind: string): string local _, p = Drops.chance(tier, kind, 1, dbl) return pct(p) end
		K.fact(l, "gift", L("PRÊMIO RARO", "RARE PRIZE") .. (if dbl > 1 then L("  ·  BANQUETE: EM DOBRO", "  ·  FEAST: DOUBLED") else ""), L(("Carta: %s a cada vitória. Elite: %s, e relíquia %s. Estilo alto aumenta."):format(ch("mob", "card"), ch("elite", "card"), ch("elite", "relic")), ("Card: %s per win. Elite: %s, plus relic %s. High Style raises it."):format(ch("mob", "card"), ch("elite", "card"), ch("elite", "relic"))), { on = dbl > 1 })
	end
	if got > 0 then K.fact(l, "seal", L("SUA HISTÓRIA", "YOUR STORY"), if got == 1 then L("Você tem 1 registro dela.", "You have 1 record of it.") else L(("Você já registrou %d vezes."):format(got), ("You have recorded it %d times."):format(got))) end
end

-- ===== As 20 espécies =====
local function species(c: K.Ctx, y: number)
	c.look("album")
	local s = c.slot
	local id = c.mem.species
	if id and Cards.Species[id] then return detail(c, id, y) end
	local f = K.scroller(c.body, "all", 0, y, K.W + 2, K.H - y)
	UI.new("UIGridLayout", f, { CellSize = UDim2.fromOffset(74, 74), CellPadding = UDim2.fromOffset(8, 6), SortOrder = Enum.SortOrder.LayoutOrder })
	UI.new("UIPadding", f, { PaddingLeft = UDim.new(0, 2), PaddingTop = UDim.new(0, 2) })
	for i, sid in Cards.Order do
		local sp = Cards.Species[sid]
		local seen, got = s.album.seen[sid], s.album.captured[sid]
		local b = UI.button(f, "", function() c.mem.species = sid c.go("album", "species") end, { BackgroundColor3 = if got then sp.color:Lerp(T.bg, 0.72) else T.bg, LayoutOrder = i })
		if got and CardFace.myFrame then b:SetAttribute("Edge", CardFace.myFrame) end
		local an = K.sprite(b, { kind = "creature", species = sid }, 48, UDim2.new(0.5, 0, 0, 4))
		if not seen then K.darken(an.holder) end
		UI.label(b, if seen then nm(sp.name) else "???", { Size = UDim2.new(1, -4, 0, 14), Position = UDim2.new(0, 2, 1, -18), TextSize = 11, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = if got then T.text else T.dim, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false })
		if got then Icons.put(b, "check", 14, UDim2.new(1, -19, 0, 5), 3) end
		if s.album.tracked == sid then Icons.put(b, "lens", 18, UDim2.fromOffset(4, 4), 3) UI.gold(b, true) end
	end
end

-- ===== Elites =====
local function elites(c: K.Ctx, y: number)
	c.look("elites")
	local l = K.scroller(c.body, "elites", 0, y, K.W, K.H - y)
	local _, nh = K.text(l, L("A cor da aura conta o poder. Todas valem o dobro de ouro.", "The aura color tells the power. All give double gold."), 2, 0, K.W - 12, 12, { TextColor3 = T.dim })
	local w = (K.W - 8 - 6) / 2
	local at = nh + 5
	for i = 1, #Enemies.EliteOrder, 2 do
		local tall, pair = 0, {}
		for j = 0, 1 do
			local id = Enemies.EliteOrder[i + j]
			local e = id and Enemies.Elites[id]
			if not e then continue end
			local f = UI.frame(l, { Position = UDim2.fromOffset(j * (w + 6), at), BackgroundColor3 = T.panel2 })
			UI.px(f, e.color:Lerp(T.line, 0.4))
			-- a mesma cor da aura no mapa, em losango (forma além da cor)
			local g = UI.frame(f, { Size = UDim2.fromOffset(22, 22), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 26, 0.5, 0), Rotation = 45, BackgroundColor3 = e.color, ZIndex = 2 })
			UI.stroke(g, e.color:Lerp(Color3.new(1, 1, 1), 0.5), 2)
			local _, h1 = K.text(f, L(e.pt, e.en), 50, 7, w - 58, 14, { Font = T.fontBold, TextColor3 = e.color:Lerp(Color3.new(1, 1, 1), 0.35) })
			local _, h2 = K.text(f, nm(e.tip), 50, 8 + h1, w - 58, 12)
			tall = math.max(tall, h1 + h2 + 16)
			table.insert(pair, f)
		end
		for _, f in pair do f.Size = UDim2.fromOffset(w, tall) end
		at += tall + 5
	end
end

-- ===== Achados: quantos já pegou e em que região faltam =====
local function finds(c: K.Ctx, l: Instance)
	local n, all = FindRules.count(c.slot)
	local lines = {}
	for _, r in FindRules.regions(c.slot) do table.insert(lines, nm(r.name) .. ": " .. (if r.left > 0 then nm(Finds.Menu.left):format(r.left) else nm(Finds.Menu.done))) end
	local head = nm(Finds.Menu.title) .. ("  ·  %d %s %d"):format(n, L("de", "of"), all)
	K.fact(l, "lens", head, if n >= all then nm(Finds.Menu.all) else table.concat(lines, "\n"), { on = n >= all })
	if n < all then K.note(l, nm(Finds.Menu.tip)) end
end

-- ===== Metas =====
local function goals(c: K.Ctx, y: number)
	local s = c.slot
	local n, all = Rules.registered(s), #Cards.Order
	local bar = UI.bar(c.body, T.accent, { Size = UDim2.fromOffset(K.W - 8, 20), Position = UDim2.fromOffset(0, y + 2) })
	bar.set(n / all, false)
	bar.text(L(("%d de %d espécies"):format(n, all), ("%d of %d species"):format(n, all)))
	local l = K.list(c.body, "goals", 0, y + 28, K.W, K.H - y - 28)
	for _, g in Rules.goals(s) do
		local it = g.cosmetic and Cosmetics.Items[g.cosmetic]
		local kind = if it then ({ title = L("Título: ", "Title: "), outfit = L("Roupa: ", "Outfit: "), frame = L("Moldura: ", "Frame: "), emote = L("Gesto: ", "Emote: ") })[it.kind] else ""
		local prize = if it then (kind or "") .. nm(it.name) else L(("%d Selos"):format(g.seals or 0), ("%d Seals"):format(g.seals or 0))
		K.row(l, prize, if g.paid then L("Recebido!", "Received!") elseif g.done then L("Completo. O prêmio já está a caminho.", "Complete. The prize is on its way.") else L(("Registre %d espécies: faltam %d."):format(g.n, g.n - g.have), ("Record %d species: %d to go."):format(g.n, g.n - g.have)), nil, nil, { icon = if g.done then "check" elseif it then "gift" else "seal", on = g.done })
	end
	if c.on("Finds") then finds(c, l) end
end

function M.pages(c: K.Ctx): { K.Page }
	local out: { K.Page } = { { id = "species", pt = "Espécies", en = "Species", icon = "album", fresh = c.fresh("album") } }
	if c.open("elites") then table.insert(out, { id = "elites", pt = "Elites", en = "Elites", icon = "attack", fresh = c.fresh("elites") }) end
	table.insert(out, { id = "goals", pt = "Metas", en = "Goals", icon = "gift" })
	return out
end
function M.draw(c: K.Ctx)
	local y = K.pages(c, M.pages(c))
	if c.page == "elites" then elites(c, y) elseif c.page == "goals" then goals(c, y) else species(c, y) end
end
return M
