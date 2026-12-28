--!strict
-- A tela OBRAS DO LUME: as 8 construções à esquerda, a escolhida à direita (o que cada degrau dá, o preço e o botão Construir).
-- Quem abre, fecha e pede ao servidor é Controllers/WorksController.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Lib = script.Parent
local UI = require(Lib.UI)
local Icons = require(Lib.Icons)
local Input = require(Lib.Input)
local Sfx = require(Lib.Sfx)
local Text = require(RS.Shared.Configs.Text)
local Cards = require(RS.Shared.Configs.Cards)
local World = require(RS.Shared.Configs.World)
local W = require(RS.Shared.Configs.Works)
local R = require(RS.Shared.Logic.WorkRules)
local P = {}
local T = UI.T
local lp = Players.LocalPlayer
local rgb = Color3.fromRGB
local function L(pt: string, en: string): string return if Text.lang == "en" then en else pt end
local PAPER, DARK, GOLD = rgb(246, 236, 212), rgb(58, 42, 38), rgb(255, 226, 150)
-- onde cai cada elemento (as zonas de Configs/World)
local HOME = { Fire = "ruins_fire", Water = "pond", Lightning = "hill", Wind = "meadow", Earth = "forest" } :: { [string]: string }

type Win = { gui: ScreenGui, hold: Frame, list: Frame, detail: Frame, total: TextLabel, fill: Frame, sel: string, act: TextButton?, busy: number, ask: (string, number) -> (), done: () -> () }
local win: Win? = nil

function P.isOpen(): boolean return win ~= nil end
function P.close()
	local w = win
	if not w then return end
	win = nil
	lp:SetAttribute("Dialog", nil)
	Sfx.play("close", 0.03)
	w.gui:Destroy()
	w.done()
end

local function where(id: string): string
	local out = {}
	for _, el in W.Buildings[id].elements do
		for _, z in World.Zones do if z.id == HOME[el] then table.insert(out, Text.pick(z.name)) end end
	end
	return table.concat(out, L(" ou ", " or "))
end

local function pips(parent: Instance, level: number, x: number, y: number, tone: Color3)
	for i = 1, 3 do
		local f = UI.frame(parent, { Name = "Pip", Size = UDim2.fromOffset(16, 9), Position = UDim2.fromOffset(x + (i - 1) * 20, y), BackgroundColor3 = if i <= level then tone else rgb(34, 26, 34) })
		UI.px(f, if i <= level then PAPER else T.line, 1)
	end
end

local function detail(w: Win, s: any)
	for _, c in w.detail:GetChildren() do c:Destroy() end
	w.act = nil
	local id = w.sel
	local b, lv, cost = W.Buildings[id], R.level(s, id), R.cost(s, id)
	UI.label(w.detail, Text.pick(b.name), { Size = UDim2.new(1, -4, 0, 24), Position = UDim2.fromOffset(2, 0), Font = T.fontBold, TextSize = 19, TextColor3 = b.tint, TextWrapped = false })
	for i, st in b.stages do
		local done, now = i <= lv, i == lv + 1
		local row = UI.frame(w.detail, { Name = "Stage" .. i, Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, 28 + (i - 1) * 43), BackgroundColor3 = if now then rgb(92, 66, 38) elseif done then rgb(42, 70, 48) else rgb(46, 36, 46) })
		UI.px(row, if now then T.accent else T.line, 1)
		if done then Icons.put(row, "check", 22, UDim2.fromOffset(7, 9), 3)
		else UI.label(row, tostring(i), { Size = UDim2.fromOffset(22, 22), Position = UDim2.fromOffset(7, 9), Font = T.fontBold, TextSize = 16, TextColor3 = if now then T.accent else T.dim, TextXAlignment = Enum.TextXAlignment.Center }) end
		UI.label(row, Text.pick(st.gain), { Size = UDim2.new(1, -42, 1, 0), Position = UDim2.fromOffset(36, 0), TextSize = 14, TextColor3 = if now or done then PAPER else T.dim })
	end
	local y = 160
	local foot: string
	local label, ready = "", false
	if not cost then
		label = L("Obra completa", "All done")
		foot = L("Até a Dona Brasa ficou sem ter o que martelar.", "Even Dona Brasa ran out of things to hammer.")
	else
		local have, bag = R.stock(s, id)
		local gold = s.gold >= cost.gold
		local mats = have >= cost.mats
		local coin = UI.frame(w.detail, { Name = "CostGold", Size = UDim2.fromOffset(106, 34), Position = UDim2.fromOffset(0, y), BackgroundColor3 = if gold then rgb(42, 70, 48) else rgb(88, 40, 46) })
		UI.px(coin, T.line, 1)
		Icons.put(coin, "coin", 20, UDim2.fromOffset(6, 7), 3)
		UI.label(coin, ("%d %s"):format(cost.gold, if gold then "✓" else "✗"), { Size = UDim2.new(1, -32, 1, 0), Position = UDim2.fromOffset(30, 0), Font = T.fontBold, TextSize = 15, TextWrapped = false })
		local mat = UI.frame(w.detail, { Name = "CostMats", Size = UDim2.new(1, -112, 0, 34), Position = UDim2.fromOffset(112, y), BackgroundColor3 = if mats then rgb(42, 70, 48) else rgb(88, 40, 46) })
		UI.px(mat, T.line, 1)
		for k, el in b.elements do Icons.put(mat, el, 18, UDim2.fromOffset(6 + (k - 1) * 20, 8), 3, Cards.Elements[el]) end
		local x = 10 + #b.elements * 20
		UI.label(mat, ("%d/%d %s %s"):format(math.min(have, cost.mats), cost.mats, R.kinds(id, Text.lang), if mats then "✓" else "✗"), { Size = UDim2.new(1, -x - 4, 1, 0), Position = UDim2.fromOffset(x, 0), Font = T.fontBold, TextSize = 14 })
		if not mats then
			label = L(("Faltam %d de %s"):format(cost.mats - have, R.kinds(id, Text.lang)), ("%d %s short"):format(cost.mats - have, R.kinds(id, Text.lang)))
			foot = if bag > 0 then L(("Na bolsa: %d. Descanse numa fogueira para guardar."):format(bag), ("In your pouch: %d. Rest at a campfire to store it."):format(bag)) else L("Cai nas lutas: ", "Drops in fights: ") .. where(id) .. "."
		elseif not gold then
			label = L(("Faltam %d de ouro"):format(cost.gold - s.gold), ("%d gold short"):format(cost.gold - s.gold))
			foot = L("Uma luta ou um contrato resolvem. Os dois resolvem com folga.", "A fight or a contract will do. Both will do nicely.")
		else
			label, ready = L("Construir", "Build"), true
			foot = L("A obra sobe na hora. O povo gosta de assistir.", "It goes up on the spot. Folks love to watch.")
		end
	end
	local go = UI.button(w.detail, label, function()
		if not win or not ready or os.clock() - w.busy < 2 then return end
		w.busy = os.clock()
		Sfx.play("anvil", 0.03)
		w.ask(id, lv + 1)
	end, { Name = "Build", Size = UDim2.new(1, 0, 0, 52), Position = UDim2.fromOffset(0, y + 40), TextSize = 18 })
	go:SetAttribute("PadFirst", true)
	if ready then UI.main(go) else UI.off(go, true) end
	w.act = go
	UI.label(w.detail, foot, { Name = "Foot", Size = UDim2.new(1, -4, 0, 34), Position = UDim2.fromOffset(2, y + 96), TextSize = 14, TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Center })
end

local function tiles(w: Win, s: any)
	for _, c in w.list:GetChildren() do c:Destroy() end
	for i, id in W.Order do
		local b, lv = W.Buildings[id], R.level(s, id)
		local col, row = (i - 1) % 2, (i - 1) // 2
		local btn = UI.button(w.list, "", function()
			if not win then return end
			w.sel = id
			Sfx.play("page", 0.04)
			P.refresh(s)
		end, { Name = "Work_" .. id, Size = UDim2.fromOffset(104, 66), Position = UDim2.fromOffset(col * 108, row * 70), BackgroundColor3 = if id == w.sel then rgb(104, 78, 30) else rgb(66, 48, 48) })
		UI.label(btn, Text.pick(b.short), { Size = UDim2.new(1, -8, 0, 20), Position = UDim2.fromOffset(4, 10), Font = T.fontBold, TextSize = 15, TextColor3 = PAPER, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false })
		pips(btn, lv, 24, 44, b.tint)
		if id == w.sel then UI.gold(btn, true) end
		-- dá para levantar: selo com "!" (forma, além da cor)
		if R.can(s, id) then
			local mark = UI.label(btn, "!", { Name = "Can", Size = UDim2.fromOffset(20, 20), Position = UDim2.new(1, -18, 0, -4), BackgroundTransparency = 0, BackgroundColor3 = T.accent, TextColor3 = DARK, Font = T.fontBold, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 6 })
			UI.px(mark, PAPER, 1)
		end
	end
end

function P.refresh(s: any)
	local w = win
	if not w or not s then return end
	local n = R.total(s)
	w.total.Text = L(("Vila: %d de %d"):format(n, R.Max), ("Village: %d of %d"):format(n, R.Max))
	w.fill.Size = UDim2.fromScale(n / R.Max, 1)
	tiles(w, s)
	detail(w, s)
end

-- ask(id, degrau) pede ao servidor; done() é chamado quando a tela fecha
function P.open(s: any, sel: string?, ask: (string, number) -> (), done: () -> ())
	if win or not s then return end
	UI.clearToasts()
	local g = UI.gui("Works", 45)
	UI.scaleToFit(g, 820, 400)
	lp:SetAttribute("Dialog", true)
	local veil = UI.frame(g, { Name = "Shade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(8, 6, 14), BackgroundTransparency = 1, Active = true })
	UI.tween(veil, 0.25, { BackgroundTransparency = 0.35 })
	local hold = UI.panel(g, { Name = "Panel", Size = UDim2.fromOffset(600, 342), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = rgb(92, 64, 48), Active = true, ZIndex = 2 })
	UI.tint(hold, rgb(62, 42, 32))
	-- em tela estreita os botões do Roblox moram em cima deste canto: o título anda para a direita
	local tx = math.clamp(UI.topbar(g) + 8 - (UI.view(g).X - 600) / 2, 14, 176)
	UI.label(hold, L("OBRAS DO LUME", "LUME WORKS"), { Name = "Title", Size = UDim2.fromOffset(196, 28), Position = UDim2.fromOffset(tx, 10), Font = T.fontBold, TextSize = 19, TextColor3 = GOLD, TextWrapped = false })
	local total = UI.label(hold, "", { Name = "Total", Size = UDim2.fromOffset(150, 18), Position = UDim2.fromOffset(384, 10), Font = T.fontBold, TextSize = 15, TextColor3 = PAPER, TextXAlignment = Enum.TextXAlignment.Right, TextWrapped = false })
	local bar = UI.frame(hold, { Size = UDim2.fromOffset(150, 9), Position = UDim2.fromOffset(384, 33), BackgroundColor3 = rgb(34, 26, 34) })
	UI.px(bar, T.line, 1)
	local fill = UI.frame(bar, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = T.accent })
	local close = UI.button(hold, "X", function() P.close() end, { Name = "Close", TextSize = 18, TextColor3 = PAPER, Size = UDim2.fromOffset(48, 46), Position = UDim2.fromOffset(546, 4), BackgroundColor3 = rgb(82, 54, 34), ZIndex = 4 })
	Input.backs(close, function() P.close() end)
	local list = UI.frame(hold, { Name = "List", Size = UDim2.fromOffset(212, 276), Position = UDim2.fromOffset(10, 56), BackgroundTransparency = 1 })
	local det = UI.frame(hold, { Name = "Detail", Size = UDim2.fromOffset(354, 290), Position = UDim2.fromOffset(234, 52), BackgroundTransparency = 1 })
	win = { gui = g, hold = hold, list = list, detail = det, total = total, fill = fill, sel = sel or R.ready(s)[1] or W.Order[1], act = nil, busy = 0, ask = ask, done = done }
	P.refresh(s)
	UI.enter(hold, UDim2.fromOffset(0, 40), "open")
end
return P
