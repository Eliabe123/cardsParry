--!strict
-- Menu de exploração (tecla M). Aqui: a janela, as abas que já abriram, o "NOVO!", os pedidos ao servidor e os avisos.
-- O desenho de cada aba mora em Lib/Menu*; o que aparece e quando sai de Logic/MenuRules. Todo pedido passa pelo servidor.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local MarketplaceService = game:GetService("MarketplaceService")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local K = require(Lib.MenuKit)
local Input = require(Lib.Input)
local Sfx = require(Lib.Sfx)
local Icons = require(Lib.Icons)
local Notices = require(Lib.Notices)
local Camp = require(Lib.MenuCamp)
local CardsM = require(Lib.MenuCards)
local Trainer = require(Lib.MenuTrainer)
local Album = require(Lib.MenuAlbum)
local More = require(Lib.MenuMore)
local Net = require(RS.Shared.NetClient)
local Flags = require(RS.Shared.Configs.Flags)
local Text = require(RS.Shared.Configs.Text)
local Rules = require(RS.Shared.Logic.MenuRules)
local Unlocks = require(RS.Shared.Logic.Unlocks)
local DataC = require(script.Parent.DataController)
local Intro = require(script.Parent.IntroController)
local WorldCamera = require(script.Parent.WorldCamera)
local T, L = UI.T, K.L
local lp = Players.LocalPlayer
local H = {}

local WIN_W, WIN_H, RAIL = 614, 330, 108
local HEAD = 50 -- faixa do título. No celular os botões do Roblox ficam em cima dela, e nada nosso pode ficar embaixo deles
local WAIT = 4 -- segundos: resposta que não veio não segura botão nenhum
local gui: ScreenGui
local win: Frame
local body: Frame
local title: TextLabel
local chips: { TextLabel } = {}
local levelChip: { GuiObject } = {} -- estrela e nível: saem quando a faixa está apertada
local tabBtns: { [string]: TextButton } = {}
local menuBtn: TextButton? = nil -- some enquanto a janela está aberta (em celular estreito cobria o X)
local menuBadge: Frame? = nil
local open = false
local tab = "camp"
local pageAt: { [string]: string? } = {}
local mem: { [string]: any } = {}
local info: { [string]: any } = {}
local waiting: { [string]: number } = {} -- pedido feito e ainda sem resposta
local draw: () -> ()

local DRAW: { [string]: (K.Ctx) -> () } = { camp = Camp.draw, cards = CardsM.draw, trainer = Trainer.draw, shop = More.shop, album = Album.draw, party = More.party, options = More.options }
local PAGES: { [string]: (K.Ctx) -> { K.Page } } = { camp = Camp.pages, trainer = Trainer.pages, album = Album.pages }

-- em luta, ou ainda olhando o resultado dela
local function busy(): boolean return lp:GetAttribute("InBattle") ~= nil or lp:GetAttribute("Arena") ~= nil or lp:GetAttribute("Cinema") ~= nil end

-- conversa, criação e passado: o Menu não abre por cima, e o botão dele sai da frente
local function talking(): boolean return lp:GetAttribute("Dialog") ~= nil end

-- ===== Descobertas =====
local seen: { [string]: boolean } = {} -- já olhou nesta sessão (o servidor pode demorar a confirmar)
local showing: { [string]: boolean } = {} -- está olhando agora: o "NOVO!" fica até sair da página
local adventure: string? = nil
local had: { [string]: boolean }? = nil
local queued: { string } = {}
local function isFresh(s: any, key: string): boolean return Unlocks.isNew(s, key) and not seen[key] and Rules.open(s, key, Flags.isOn) end
local function look(s: any, key: string): boolean
	if isFresh(s, key) then
		seen[key], showing[key] = true, true
		Net.fire("MarkSeen", { key = key })
	end
	return showing[key] == true
end
-- o que abriu durante a luta ou a conversa espera a pessoa voltar ao mapa; várias juntas viram um aviso só
local function tellNew()
	if #queued == 0 or busy() or talking() then return end
	local names, tip = {}, ""
	Sfx.play("good", 0.02, 0.6)
	for _, k in queued do
		local it = Unlocks.Items[k]
		if Rules.Home[k] then
			table.insert(names, Text.pick(it.name))
			tip = " " .. Text.pick(it.tip)
		else
			-- não é coisa do Menu (golpe novo da luta): o aviso já é o "visto"
			look(DataC.slot(), k)
			UI.toast(L("NOVO: ", "NEW: ") .. Text.pick(it.name) .. ". " .. Text.pick(it.tip), T.accent, 5)
		end
	end
	table.clear(queued)
	if #names > 0 then UI.toast(L("ABRIU NO MENU: ", "NEW IN THE MENU: ") .. table.concat(names, ", ") .. "." .. (if #names == 1 then tip else ""), T.accent, 4.5) end
end
local function follow(s: any)
	local id = Rules.current(DataC.account()) or "?"
	if id ~= adventure then
		-- outra aventura: o que já tinha aberto nela não é novidade
		adventure, had = id, nil
		table.clear(seen) table.clear(showing) table.clear(queued) table.clear(waiting) table.clear(mem) table.clear(pageAt)
		info.daily, info.dailyAsked = nil, nil
		tab = "camp"
	end
	local fresh, now = Rules.opened(had, s, Flags.isOn)
	had = now
	for _, k in fresh do if isFresh(s, k) then table.insert(queued, k) end end
	tellNew()
end

-- ===== Pedidos =====
local function settle(match: (string) -> boolean)
	for id in table.clone(waiting) do if match(id) then waiting[id] = nil end end
end
local function ownReply(id: string): boolean return id == "code" or id == "name" or id == "kick" or id == "dailyinfo" or id:sub(1, 6) == "invite" end
local function ask(id: string, remote: string, data: any)
	if waiting[id] then return end
	local at = os.clock()
	waiting[id] = at
	Net.fire(remote, data)
	draw()
	task.delay(WAIT, function()
		if waiting[id] ~= at then return end
		waiting[id] = nil
		if open and id ~= "dailyinfo" then UI.toast(L("O servidor demorou. Tente de novo.", "The server was slow. Try again."), T.bad) end
		draw()
	end)
end

-- ===== Desenho =====
local invite: Frame? = nil
local inviteNo = 0
-- a plaquinha sai da frente da luta e da própria aba Grupo, que já mostra o convite
local function placeInvite()
	if invite then invite.Visible = not busy() and not (open and tab == "party") end
end
local function slide(down: boolean)
	-- a página nova chega do lado para onde o dedo foi
	body.Position = UDim2.fromOffset(RAIL + 6, 54 + (if down then 14 else -14))
	UI.tween(body, 0.16, { Position = UDim2.fromOffset(RAIL + 6, 54) })
end
local function mark(b: Instance, on: boolean, pos: UDim2)
	local old = b:FindFirstChild("Badge")
	if old then old:Destroy() end
	if on then K.badge(b, pos, 12) end
end
local function rail(s: any)
	local tabs = Rules.tabs(s, Flags.isOn)
	local news = Rules.news(s, Flags.isOn, seen)
	local hot: { [string]: boolean } = {}
	for _, k in news do hot[Rules.Home[k].tab] = true end
	for _, b in tabBtns do b.Visible = false end
	local row = 0
	for _, id in tabs do
		local b = tabBtns[id]
		local def = nil
		for _, t in Rules.Tabs do if t.id == id then def = t end end
		b.Visible = true
		-- Opções é a engrenagem ao lado do X; as outras seis cabem inteiras na coluna
		if id ~= "options" then
			b.Position = UDim2.fromOffset(6, HEAD + row * 46)
			row += 1
		end
		b.Text = L((def :: any).pt, (def :: any).en)
		b.BackgroundColor3 = if id == tab then K.Pick else T.panel2
		UI.gold(b, id == tab)
		if id == tab then title.Text = b.Text end
		mark(b, hot[id] == true, UDim2.new(1, -44, 0, -5))
	end
	-- Talento esperando ou convite na mesa: a aba avisa com uma estrela
	for id, on in { trainer = Trainer.waiting(s) and not hot.trainer, party = info.invite ~= nil } :: { [string]: boolean } do
		local b = tabBtns[id]
		local old = b:FindFirstChild("Ask")
		if old and not on then old:Destroy() elseif on and not old then Icons.put(b, "star", 14, UDim2.new(1, -18, 0, 4), 12).Name = "Ask" end
	end
	return tabs, news
end
local typing: RBXScriptConnection? = nil
draw = function()
	local s = DataC.slot()
	if not s then return end
	if menuBtn and menuBadge then
		menuBadge.Visible = #Rules.news(s, Flags.isOn, seen) > 0 or info.invite ~= nil
		local word = menuBadge:FindFirstChildOfClass("TextLabel")
		if word then word.Text = L("NOVO!", "NEW!") end -- nasceu antes de o idioma do save chegar
	end
	placeInvite()
	if not open then return end
	-- no meio da digitação nada é redesenhado: o teclado fecharia. Espera a pessoa terminar
	local box = UserInputService:GetFocusedTextBox()
	if box and box:IsDescendantOf(body) then
		if not typing then typing = box.FocusLost:Once(function() typing = nil task.delay(0.3, draw) end) end
		return
	end
	tab = Rules.settle(Rules.tabs(s, Flags.isOn), tab)
	for _, c in body:GetChildren() do c:Destroy() end
	K.begin(body, tab)
	local c: K.Ctx
	c = {
		body = body, slot = s, account = DataC.account(), settings = DataC.settings(), now = H.now(), page = pageAt[tab], mem = mem, info = info,
		on = Flags.isOn,
		open = function(key) return Rules.open(s, key, Flags.isOn) end,
		look = function(key) return look(s, key) end,
		fresh = function(key) return isFresh(s, key) or showing[key] == true end,
		waiting = function(id) return waiting[id] ~= nil end,
		ask = ask, draw = function() draw() end, close = function() H.toggle(false) end,
		go = function(t, p)
			local same = t == tab and p == pageAt[t]
			if not same then table.clear(showing) end
			tab = t
			pageAt[t] = p
			Sfx.play("page")
			draw()
			slide(true)
		end,
	}
	-- página pedida que não existe (mais) cai na primeira
	local pages = PAGES[tab] and PAGES[tab](c)
	if pages then
		local ok = false
		for _, p in pages do if p.id == c.page then ok = true end end
		if not ok then c.page = pages[1].id end
		pageAt[tab] = c.page
	end
	DRAW[tab](c)
	rail(s) -- por último: a página pode ter acabado de marcar uma novidade como vista
	chips[1].Text, chips[2].Text, chips[3].Text = Text.get("lv") .. " " .. s.trainer.level, Text.num(s.gold), Text.num(s.seals)
end
-- hora do servidor: é ela que vale para comida e Banquete
function H.now(): number
	local ok, t = pcall(function() return workspace:GetServerTimeNow() end)
	return if ok and type(t) == "number" and t > 1e6 then math.floor(t) else os.time()
end

-- lugar da janela: no meio. Descansando numa tela com espaço, ela encosta à direita ou embaixo e a roda da fogueira
-- aparece inteira no resto (WorldCamera.free). No celular a roda aparece inteira ao fechar.
local GAP, RING_W, RING_H = 12, 20, 13 -- a roda, em passos
local function place(): UDim2
	local sc = gui:FindFirstChildOfClass("UIScale")
	local k = if sc then sc.Scale else 1
	local view = workspace.CurrentCamera.ViewportSize / k
	local x, y = (view.X - WIN_W) / 2, (view.Y - WIN_H) / 2
	WorldCamera.free = nil
	if open and lp:GetAttribute("Resting") ~= nil then
		local side, above = view.X - WIN_W - GAP * 2, view.Y - WIN_H - GAP * 2
		local a, b = math.min(side / RING_W, view.Y / RING_H), math.min(view.X / RING_W, above / RING_H)
		if math.max(a, b) * k >= 14 then -- pixels por passo: menos que isto ninguém reconhece ninguém
			if a >= b then
				x = view.X - WIN_W - GAP
				WorldCamera.free = { 0, 0, side / view.X, 1 }
			else
				y = view.Y - WIN_H - GAP
				WorldCamera.free = { 0, 0, 1, above / view.Y }
			end
		end
	end
	-- título da página: ao lado dos botões do Roblox quando eles cobrem o canto da janela
	local bw, bh = UI.topbar(gui)
	local over = bw - x
	local tight = over > 12 and bh > y + 6
	title.Position = UDim2.fromOffset(if tight then over + 10 else 14, 4)
	for _, o in levelChip do o.Visible = not tight end
	return UDim2.fromOffset(x, y)
end
function H.toggle(v: boolean?)
	local was = open
	open = if v == nil then not open else v
	if was ~= open then Sfx.play(if open then "open" else "close") end
	if was and not open and not busy() then UI.leave(win, 16) end
	win.Visible = open
	lp:SetAttribute("MenuOpen", if open then true else nil)
	if menuBtn then menuBtn.Visible = not open and not busy() and not talking() end
	table.clear(showing)
	if open then
		local at = place()
		win.Position = at + UDim2.fromOffset(0, 14)
		UI.tween(win, 0.18, { Position = at })
		draw()
	else
		WorldCamera.free = nil
		table.clear(mem)
		if typing then typing:Disconnect() typing = nil end
		for _, c in body:GetChildren() do c:Destroy() end
		-- sentado na fogueira, continua sentado até andar (CampCircle avisa)
		if was and lp:GetAttribute("Resting") == nil then Net.fire("HubClosed", true) end
		draw()
	end
end
-- t = aba, ou uma descoberta ("daily" abre a Memória do Dia)
function H.openTab(t: string)
	if busy() then return end
	local home = Rules.Home[t]
	if home and not DRAW[t] then tab, pageAt[home.tab] = home.tab, home.page
	elseif DRAW[t] then tab = t
	else return end
	mem.card, mem.species = nil, nil
	table.clear(showing)
	if open then draw() else H.toggle(true) end
end

-- ===== Convite para o grupo =====
local function closeInvite()
	local f = invite
	if not f then return end
	invite = nil
	if f.Visible then UI.leave(f, -14) end
	f:Destroy()
end
local function answer(accept: boolean)
	if not info.invite then return end
	info.invite = nil
	inviteNo += 1
	closeInvite()
	Net.fire(if accept then "PartyAccept" else "PartyDecline", true)
	draw()
end
info.answer = answer
info.title = function()
	H.toggle(false)
	Intro.openTitle()
end
local function showInvite(from: string, secs: number?)
	closeInvite()
	inviteNo += 1
	local mine = inviteNo
	info.invite = from
	local pad = Input.mode() == "pad"
	local f = UI.panel(gui, { Size = UDim2.fromOffset(300, if pad then 74 else 98), Position = UDim2.new(0.5, -150, 0, 36), ZIndex = 20 })
	invite = f
	placeInvite()
	Sfx.play("good", 0.02, 0.5)
	UI.tween(f, 0.22, { Position = UDim2.new(0.5, -150, 0, 60) }, Enum.EasingStyle.Back)
	UI.label(f, from .. L(" chamou você para o grupo.", " invited you to the party."), { Size = UDim2.new(1, -16, 0, 34), Position = UDim2.fromOffset(8, 6), TextSize = 14, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 21 })
	-- no controle a plaquinha não rouba o direcional de quem está andando: o botão do Menu abre direto no convite
	if pad then UI.label(f, L(("Aperte %s para responder."):format(Input.keyLabel("Menu")), ("Press %s to answer."):format(Input.keyLabel("Menu"))), { Size = UDim2.new(1, -16, 0, 22), Position = UDim2.fromOffset(8, 44), TextSize = 14, Font = T.fontBold, TextColor3 = T.accent, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 21 })
	else
		UI.button(f, L("Aceitar", "Accept"), function() answer(true) end, { Size = UDim2.fromOffset(134, 44), Position = UDim2.fromOffset(10, 46), TextSize = 14, BackgroundColor3 = Color3.fromRGB(40, 96, 62), ZIndex = 21 })
		UI.button(f, L("Agora não", "Not now"), function() answer(false) end, { Size = UDim2.fromOffset(134, 44), Position = UDim2.fromOffset(156, 46), TextSize = 14, ZIndex = 21 })
	end
	-- a plaquinha não fica na frente para sempre: depois dela, o convite espera na aba Grupo até vencer
	task.delay(20, function() if inviteNo == mine then closeInvite() end end)
	task.delay(secs or 28, function()
		if inviteNo ~= mine then return end
		if secs then
			info.invite = nil
			closeInvite()
			draw()
		else answer(false) end
	end)
	draw()
end

function H.start()
	gui = UI.gui("Hub", 20)
	UI.scaleToFit(gui, 820, 400)
	-- o primeiro CanvasGroup da sessão demora uns quadros para aparecer: este, vazio, paga a conta antes da hora
	task.delay(2, function() local w = UI.frame(gui, { Size = UDim2.fromOffset(4, 4), BackgroundTransparency = 0.99 }) UI.leave(w, 0, 0.3) w:Destroy() end)
	win = UI.panel(gui, { Size = UDim2.fromOffset(WIN_W, WIN_H), Position = UDim2.new(0.5, -WIN_W / 2, 0.5, -WIN_H / 2), Visible = false })
	for _, t in Rules.Tabs do
		local id = t.id
		tabBtns[id] = UI.button(win, t.pt, function()
			if tab == id and not mem.card and not mem.species then return end
			local down = tabBtns[id].Position.Y.Offset > tabBtns[tab].Position.Y.Offset
			tab = id
			mem.card, mem.species = nil, nil
			table.clear(showing)
			draw()
			Sfx.play("page")
			slide(down)
		end, { Name = "Tab_" .. id, Size = UDim2.fromOffset(if id == "options" then 44 else RAIL - 8, 44), Position = if id == "options" then UDim2.new(1, -96, 0, 4) else UDim2.fromOffset(6, HEAD), TextSize = 12, Visible = false })
		if id == "options" then
			tabBtns[id].TextTransparency = 1
			Icons.put(tabBtns[id], id, 24, UDim2.new(0.5, -12, 0.5, -13), 2)
		else UI.cap(tabBtns[id], id, "left", 20, 3) end
	end
	title = UI.label(win, "", { Size = UDim2.fromOffset(150, 44), Position = UDim2.fromOffset(14, 4), TextSize = 18, Font = T.fontPixel })
	-- nível, ouro e Selos, encostados na engrenagem
	local cr = UI.frame(win, { Size = UDim2.fromOffset(250, 44), Position = UDim2.new(1, -354, 0, 4), BackgroundTransparency = 1 })
	UI.new("UIListLayout", cr, { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder })
	for i, k in { "star", "coin", "seal" } do
		local ic = Icons.put(cr, k, 18, UDim2.new())
		ic.LayoutOrder = i * 2 - 1
		chips[i] = UI.label(cr, "", { Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, TextSize = 14, Font = T.fontBold, TextWrapped = false, LayoutOrder = i * 2 })
		if i < 3 then UI.new("UIPadding", chips[i], { PaddingRight = UDim.new(0, 8) }) end
		if i == 1 then levelChip = { ic, chips[i] } :: { any } end
	end
	UI.button(win, "X", function() H.toggle(false) end, { Size = UDim2.fromOffset(44, 44), Position = UDim2.new(1, -48, 0, 4), TextSize = 16 })
	body = UI.frame(win, { Name = "Body", Size = UDim2.fromOffset(WIN_W - RAIL - 14, WIN_H - 58), Position = UDim2.fromOffset(RAIL + 6, 54), BackgroundTransparency = 1 })
	local function toggleIfFree()
		if busy() or not DataC.slot() or (talking() and not open) then return end
		if invite and not open and Input.mode() == "pad" then H.openTab("party") else H.toggle() end
	end
	Input.onPressed("Menu", toggleIfFree)
	Input.onPressed("Cancel", function()
		if not open or UserInputService:GetFocusedTextBox() then return end
		-- dentro de uma carta ou espécie, voltar volta um passo
		if mem.card or mem.species then mem.card, mem.species = nil, nil draw() else H.toggle(false) end
	end)
	local mb = UI.button(gui, "Menu", toggleIfFree, { Size = UDim2.fromOffset(100, 44), Position = UDim2.new(1, -108, 0, 8), TextSize = 14 })
	menuBtn = mb
	local badge = K.badge(mb, UDim2.new(0, -6, 0, -5), 12)
	badge.Visible = false
	menuBadge = badge
	local function hintMenu()
		local m = Input.mode()
		mb.Text = if m == "keys" then ("Menu (%s)"):format(Input.keyLabel("Menu")) elseif m == "pad" then ("Menu  [%s]"):format(Input.keyLabel("Menu")) else "Menu"
	end
	hintMenu()
	Input.onMode(hintMenu)
	local function busyChanged()
		local b = busy()
		if b then
			settle(function(id) return id == "dailygo" or id == "lesson" end)
		end
		-- luta, conversa ou votação que chega com o Menu aberto: o Menu sai da frente
		if open and (b or talking()) then H.toggle(false) end
		mb.Visible = not b and not open and not talking()
		placeInvite()
		if not b then task.delay(1.2, tellNew) end
	end
	for _, a in { "InBattle", "Cinema", "Arena", "Dialog" } do lp:GetAttributeChangedSignal(a):Connect(busyChanged) end
	busyChanged()
	-- sentou, levantou ou girou a tela: a janela vai para o lugar certo
	local function settlePlace() if open then UI.tween(win, 0.25, { Position = place() }) end end
	lp:GetAttributeChangedSignal("Resting"):Connect(settlePlace)
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(settlePlace)
	-- vários avisos de dados no mesmo instante viram um desenho só
	local later = false
	local function soon()
		if later then return end
		later = true
		task.defer(function() later = false draw() end)
	end
	DataC.onChange(function(snap)
		if not snap or not snap.slot then return end
		settle(function(id) return not ownReply(id) and id ~= "dailygo" and id ~= "lesson" end)
		follow(snap.slot)
		soon()
	end)
	for name in Flags.Defaults do Flags.onChange(name, soon) end
	Players.PlayerAdded:Connect(function() if tab == "party" then soon() end end)
	Players.PlayerRemoving:Connect(function() if tab == "party" then soon() end end)
	Net.on("PartyState", function(d)
		info.party = if type(d) == "table" and type(d.members) == "table" then d.members else {}
		settle(function(id) return id == "kick" end)
		soon()
	end)
	Net.on("PartyInvited", function(d) showInvite(tostring(d.from), if type(d.seconds) == "number" then d.seconds else nil) end)
	Net.on("PartyNotice", function(d)
		settle(function(id) return id == "kick" or id:sub(1, 6) == "invite" end)
		-- quem acabou de entrar recebe o nome do líder
		local own = false
		for _, m in info.party or {} do if m.leader and m.name == d.name and m.name ~= lp.DisplayName then own = d.key == "joined" end end
		local n = if own then Notices.party("welcome", d.name) else Notices.party(d.key, d.name)
		if n then UI.toast(n.text, if n.bad then T.bad else T.good, n.secs) end
		soon()
	end)
	Net.on("DailyInfo", function(d)
		info.daily, info.dailyAt = d, os.clock()
		settle(function(id) return id == "dailyinfo" end)
		if tab == "camp" then soon() end
	end)
	Net.on("ShopInfo", function(d)
		info.passes = d
		if tab == "shop" then soon() end
	end)
	-- a janela de compra do Roblox fechou: a lista mostra na hora o que já é da pessoa
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function() task.delay(1, function() info.passesAt = nil if tab == "shop" then draw() end end) end)
	Flags.onChange("Shop", function() info.passes, info.passesAt = nil, nil end)
	Net.on("CodeResult", function(d)
		settle(function(id) return id == "code" end)
		mem.codeSays, mem.codeOk = Notices.code(d)
		if d.ok then mem.code = nil Sfx.play("good", 0.02, 0.7) end
		soon()
	end)
	Net.on("NameResult", function(d)
		if not waiting.name then return end -- a tela de criação cuida da resposta dela
		waiting.name = nil
		mem.nameOk, mem.nameSays = d.ok == true, if d.ok then L("Nome trocado!", "Name changed!") else Notices.name(d.why)
		if d.ok then mem.name = nil end
		soon()
	end)
	Net.on("HubOpen", function(d) H.openTab(d.tab) end)
	Net.on("TrainerNotice", function(d)
		settle(function(id) return not ownReply(id) end)
		local n = Notices.trainer(d.key, d.extra, DataC.slot())
		if n then UI.toast(n.text, if n.bad then T.bad else T.good, n.secs) end
		soon()
	end)
end
return H
