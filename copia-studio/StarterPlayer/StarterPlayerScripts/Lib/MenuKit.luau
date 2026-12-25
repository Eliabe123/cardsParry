--!strict
-- Peças do Menu: linha, título, páginas, escolha, carta e a etiqueta "NOVO!". As páginas (Lib/Menu*) dizem o que mostrar; aqui mora o como.
-- Toda altura sai da medida do texto: com a letra maior (opção do jogador) as linhas crescem juntas e nada fica cortado.
local RS = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local UI = require(script.Parent.UI)
local Icons = require(script.Parent.Icons)
local Animator = require(script.Parent.SpriteAnimator)
local CardFace = require(script.Parent.CardFace)
local Text = require(RS.Shared.Configs.Text)
local Cards = require(RS.Shared.Configs.Cards)
local Ops = require(RS.Shared.Logic.CardOps)
local T = UI.T
local K = {}
K.W, K.H = 490, 268 -- área das páginas
K.Warm = Color3.fromRGB(66, 56, 44) -- fundo do que está valendo
K.Pick = Color3.fromRGB(104, 78, 30) -- fundo do que está escolhido
-- o desenho de cada atributo de Talento, igual no Menu e no passado
K.Attr = { vit = "heart", arm = "crossbow", mae = "overdrive", esp = "cards", ref = "dodge" } :: { [string]: string }
-- o que o Menu entrega para cada página
export type Ctx = {
	body: Frame, slot: any, account: any, settings: any, now: number, page: string?,
	on: (flag: string) -> boolean, -- chave ligada?
	open: (key: string) -> boolean, -- descoberta liberada e com a chave ligada?
	look: (key: string) -> boolean, -- a pessoa está vendo esta descoberta agora; devolve se é a 1ª vez
	fresh: (key: string) -> boolean, -- ainda não olhou?
	go: (tab: string, page: string?) -> (), draw: () -> (), close: () -> (),
	ask: (id: string, remote: string, data: any) -> (), -- pede ao servidor e segura o botão até a resposta, no máximo 4 s
	waiting: (id: string) -> boolean,
	near: { fire: boolean, stall: boolean, name: string, dist: number }, -- dá para usar a fogueira e a banca daqui? name e dist: a fogueira mais perto
	way: (to: string) -> (), -- fecha o Menu e a seta do mapa leva até lá ("fire" ou "stall")
	mem: { [string]: any }, -- memória da tela (some ao fechar)
	info: { [string]: any }, -- o que chegou do servidor: grupo, Memória do Dia
}

function K.L(pt: string, en: string): string return if Text.lang == "en" then en else pt end
function K.nm(t: any): string return Text.pick(t) end
local L = K.L

-- ===== Medida =====
local big = 1 -- quanto a letra cresce nesta tela
local tab, order = "", 0
local scrollAt: { [string]: Vector2 } = {}
function K.begin(body: Instance, name: string)
	big = UI.textK(body)
	tab, order = name, 0
end
function K.fs(size: number): number return math.floor(size * big + 0.5) end
function K.big(): number return big end
function K.next(): number order += 1 return order end
function K.wide(text: string, size: number, bold: boolean?): number return TextService:GetTextSize(text, K.fs(size), if bold then T.fontBold else T.font, Vector2.new(4000, 100)).X end
function K.height(text: string, w: number, size: number, bold: boolean?): number return TextService:GetTextSize(text, K.fs(size), if bold == false then T.font else T.fontBold, Vector2.new(w, 4000)).Y end
-- texto na largura dada; devolve a altura que ele ocupou. max = no máximo tantas linhas (o resto vira "...")
function K.text(parent: Instance, text: string, x: number, y: number, w: number, size: number, props: { [string]: any }?, max: number?): (TextLabel, number)
	local font = props and props.Font or T.font
	local s = K.fs(size)
	local h = TextService:GetTextSize(text, s, font, Vector2.new(w, 4000)).Y
	local p: { [string]: any } = { TextSize = s, Font = font, TextYAlignment = Enum.TextYAlignment.Top, Own = true }
	if max and h > s * max + 1 then h = s * max p.TextTruncate = Enum.TextTruncate.AtEnd end
	h += 2
	p.Size, p.Position = UDim2.fromOffset(w, h), UDim2.fromOffset(x, y)
	if props then for k, v in props do p[k] = v end end
	return UI.label(parent, text, p), h
end

-- ===== Listas =====
function K.scroller(parent: Instance, key: string, x: number, y: number, w: number, h: number): ScrollingFrame
	local f = UI.new("ScrollingFrame", parent, { Size = UDim2.fromOffset(w, h), Position = UDim2.fromOffset(x, y), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5, ScrollBarImageColor3 = T.accent, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, Selectable = false })
	f:SetAttribute("W", w)
	-- a rolagem não volta ao topo quando os dados mudam
	local id = tab .. key
	task.defer(function()
		if not f.Parent then return end
		if scrollAt[id] then f.CanvasPosition = scrollAt[id] end
		f:GetPropertyChangedSignal("CanvasPosition"):Connect(function() scrollAt[id] = f.CanvasPosition end)
	end)
	return f
end
function K.list(parent: Instance, key: string, x: number, y: number, w: number, h: number): ScrollingFrame
	local f = K.scroller(parent, key, x, y, w, h)
	UI.new("UIListLayout", f, { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder })
	return f
end
function K.top(key: string) scrollAt[tab .. key] = nil end
local function widthOf(parent: Instance): number return ((parent:GetAttribute("W") :: number?) or K.W) - 8 end

-- ===== Etiqueta "NOVO!" =====
function K.badge(parent: Instance, pos: UDim2, z: number?): Frame
	local text = L("NOVO!", "NEW!")
	local f = UI.frame(parent, { Name = "Badge", Size = UDim2.fromOffset(TextService:GetTextSize(text, 11, T.fontBold, Vector2.new(200, 50)).X + 10, 16), Position = pos, BackgroundColor3 = T.accent, ZIndex = z or 8 })
	UI.corner(f, 3)
	UI.stroke(f, T.ink, 1.5)
	UI.label(f, text, { Size = UDim2.fromScale(1, 1), TextSize = 11, Font = T.fontBold, TextColor3 = T.ink, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false, ZIndex = 9, Own = true })
	return f
end

-- na aba e na página basta um ponto: a palavra fica só na linha ou na carta que é nova
function K.dot(parent: Instance, pos: UDim2?, z: number?): Frame
	local f = UI.frame(parent, { Name = "Badge", Size = UDim2.fromOffset(10, 10), Position = pos or UDim2.new(1, -12, 0, 2), BackgroundColor3 = T.accent, ZIndex = z or 12 })
	UI.stroke(f, T.ink, 2)
	return f
end

-- ===== Linha: desenho, título, explicação e um botão à direita =====
-- opts: icon, tone, species, look (Treinador), on, mark, main (o botão principal da tela), off, coin, bw (largura do botão), fresh, tint (cor do título), min (altura),
-- also = { palavra, função }: um segundo botão, à esquerda do primeiro
function K.row(parent: Instance, head: string, sub: string?, btn: string?, cb: (() -> ())?, opts: any?): Frame
	local o = opts or {}
	local w = widthOf(parent)
	local r = UI.frame(parent, { BackgroundColor3 = if o.on then K.Warm else T.panel2, LayoutOrder = K.next() })
	UI.px(r, if o.on or o.mark or (o.main and not o.off) then T.accent else T.line)
	local x = 12
	if o.icon or o.species or o.look then x = if o.icon then 54 else 62 end
	local bw = if btn then o.bw or 110 else 0
	local tw = w - x - (if btn then bw + 12 else 10) - (if o.also then bw + 6 else 0)
	local fw = if o.fresh then 52 else 0
	local h1, hs, h2, ss
	h1, hs = K.text(r, head, x, 0, tw - fw, 14, { Font = T.fontBold, TextColor3 = o.tint or T.text }, 2)
	if sub and sub ~= "" then h2, ss = K.text(r, sub, x, 0, tw, 12, { TextColor3 = T.dim }) end
	local all = hs + (if ss then ss + 1 else 0)
	local h = math.max(o.min or 52, all + 14)
	r.Size = UDim2.fromOffset(w, h)
	local y = (h - all) / 2
	h1.Position = UDim2.fromOffset(x, y)
	if h2 then h2.Position = UDim2.fromOffset(x, y + hs + 1) end
	if o.fresh then K.badge(r, UDim2.fromOffset(x + math.min(tw - fw, K.wide(head, 14, true)) + 6, y)) end
	if o.icon then Icons.put(r, o.icon, 32, UDim2.new(0, 12, 0.5, -16), 2, o.tone)
	elseif o.species then
		local hold = UI.frame(r, { Size = UDim2.fromOffset(46, 46), Position = UDim2.new(0, 8, 0.5, -23), BackgroundTransparency = 1 })
		Animator.new(hold, { kind = "creature", species = o.species, shiny = o.shiny } :: any)
	elseif o.look then
		Animator.new(UI.frame(r, { Size = UDim2.fromOffset(46, 46), Position = UDim2.new(0, 8, 0.5, -23), BackgroundTransparency = 1 }), { kind = "trainer", appearance = o.look } :: any)
	end
	if btn then
		local b = UI.button(r, btn, cb, { Name = "Go", Size = UDim2.fromOffset(bw, if o.main then 48 else 44), Position = UDim2.new(1, -bw - 4, 0.5, if o.main then -24 else -22), TextSize = if o.main then 15 else 13, TextWrapped = not o.coin })
		if o.main then
			b:SetAttribute("PadFirst", true)
			if not o.off then UI.main(b) end
		end
		if o.also then UI.button(r, o.also[1], o.also[2], { Name = "Also", Size = UDim2.fromOffset(bw, 44), Position = UDim2.new(1, -bw * 2 - 10, 0.5, -22), TextSize = 13 }) end
		if o.coin then UI.cap(b, "coin", "mid", 18) end
		if o.off then UI.off(b, true) end
		if o.mark and not o.off then UI.gold(b, true) end
	end
	return r
end
-- fato curto com um ícone pequeno: não é botão
function K.fact(parent: Instance, icon: string, head: string, text: string, opts: any?): Frame
	local o = opts or {}
	local w = widthOf(parent)
	local r = UI.frame(parent, { BackgroundColor3 = if o.on then K.Warm else T.bg, LayoutOrder = K.next() })
	UI.px(r, if o.on then T.accent else T.line)
	local x = 38
	local h1, hs = K.text(r, head, x, 5, w - x - 10, 11, { Font = T.fontBold, TextColor3 = o.tint or T.accent })
	local _, ss = K.text(r, text, x, 5 + hs, w - x - 10, 13, { TextColor3 = if o.dim then T.dim else T.text })
	if o.fresh then K.badge(r, UDim2.fromOffset(x + K.wide(head, 11, true) + 6, 1)) end
	h1.Name = "Head"
	r.Size = UDim2.fromOffset(w, math.max(38, hs + ss + 10))
	Icons.put(r, icon, 22, UDim2.new(0, 9, 0.5, -11), 2, o.tone)
	return r
end
function K.section(parent: Instance, text: string, fresh: boolean?)
	local w = widthOf(parent)
	local f = UI.frame(parent, { BackgroundTransparency = 1, LayoutOrder = K.next() })
	local _, h = K.text(f, text, 2, 3, w - 60, 12, { Font = T.fontBold, TextColor3 = T.accent })
	if fresh then K.badge(f, UDim2.fromOffset(K.wide(text, 12, true) + 10, 2)) end
	f.Size = UDim2.fromOffset(w, h + 5)
end
-- isto só se faz na fogueira e ela está longe: diz qual é, a que distância, e o botão principal da tela vira o caminho
function K.camp(parent: Instance, c: Ctx, head: string)
	K.row(parent, head, ("%s  ·  %d m"):format(c.near.name, c.near.dist), L("Ver o caminho", "Show the way"), function() c.way("fire") end, { icon = "north", main = true, bw = math.min(158, math.floor(K.fs(15) * 8.4)) })
end
function K.note(parent: Instance, text: string, color: Color3?)
	local w = widthOf(parent)
	local f = UI.frame(parent, { BackgroundTransparency = 1, LayoutOrder = K.next() })
	local _, h = K.text(f, text, 2, 0, w - 4, 12, { TextColor3 = color or T.dim })
	f.Size = UDim2.fromOffset(w, h + 2)
end

-- ===== Páginas dentro da aba =====
export type Page = { id: string, pt: string, en: string, icon: string, fresh: boolean? }
-- faixa de botões; devolve quanto de altura ela tomou (0 quando só há uma página)
function K.pages(c: Ctx, list: { Page }, x: number?, w: number?): number
	if #list < 2 then return 0 end
	local x0, wide, gap = x or 0, w or K.W - 4, 6
	local each = (wide - gap * (#list - 1)) / #list
	for i, p in list do
		local on = p.id == c.page
		local b = UI.button(c.body, L(p.pt, p.en), function() if p.id ~= c.page then c.go(tab, p.id) end end, { Name = "Page_" .. p.id, Size = UDim2.fromOffset(each, 44), Position = UDim2.fromOffset(x0 + (i - 1) * (each + gap), 0), TextSize = 13, BackgroundColor3 = if on then K.Pick else T.panel2 })
		UI.cap(b, p.icon, "mid", 18)
		UI.gold(b, on)
		if p.fresh then K.dot(b) end
	end
	return 50
end
-- escolha entre poucos valores, todos à vista
function K.choice(parent: Instance, head: string, sub: string, labels: { string }, cur: number, cb: (number) -> (), bw: number?, icon: string?)
	local w = widthOf(parent)
	local r = UI.frame(parent, { BackgroundColor3 = T.panel2, LayoutOrder = K.next() })
	UI.px(r, T.line)
	local each = bw or 56
	local x = if icon then 50 else 12
	local tw = w - #labels * (each + 4) - x - 10
	local h1, hs = K.text(r, head, x, 0, tw, 14, { Font = T.fontBold })
	local h2, ss = K.text(r, sub, x, 0, tw, 12, { TextColor3 = T.dim })
	if icon then Icons.put(r, icon, 30, UDim2.new(0, 11, 0.5, -15), 2) end
	local h = math.max(54, hs + ss + 14)
	r.Size = UDim2.fromOffset(w, h)
	h1.Position, h2.Position = UDim2.fromOffset(x, (h - hs - ss) / 2), UDim2.fromOffset(x, (h - hs - ss) / 2 + hs)
	for i, t in labels do
		local on = i == cur
		local b = UI.button(r, t, function() if i ~= cur then cb(i) end end, { Size = UDim2.fromOffset(each, 44), Position = UDim2.new(1, -(#labels - i + 1) * (each + 4) - 2, 0.5, -22), TextSize = 12, BackgroundColor3 = if on then K.Pick else T.bg })
		UI.gold(b, on)
	end
end

-- ===== Caixa de escrever =====
function K.focus(box: TextBox) pcall(function() box:CaptureFocus() end) end
-- do tamanho de um botão. O botão invisível por cima abre o teclado: assim o direcional do controle também chega nela
function K.field(parent: Instance, x: number, y: number, w: number, hint: string, text: string, max: number, changed: (string) -> ()): TextBox
	local hold = UI.frame(parent, { Name = "Field", Size = UDim2.fromOffset(w, 44), Position = UDim2.fromOffset(x, y), BackgroundColor3 = T.ink, ZIndex = 3 })
	UI.px(hold, T.edge)
	local box = UI.new("TextBox", hold, { Size = UDim2.new(1, -20, 1, 0), Position = UDim2.fromOffset(10, 0), BackgroundTransparency = 1, Text = text, PlaceholderText = hint, PlaceholderColor3 = T.dim, TextColor3 = T.text, Font = T.fontBold, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4 }) :: TextBox
	box:GetPropertyChangedSignal("Text"):Connect(function()
		local n = utf8.len(box.Text)
		if n and n > max then box.Text = box.Text:sub(1, (utf8.offset(box.Text, max + 1) or max + 1) - 1) return end
		changed(box.Text)
	end)
	box.Focused:Connect(function() UI.tint(hold, T.accent) end)
	box.FocusLost:Connect(function() UI.tint(hold, T.edge) end)
	local b = UI.new("TextButton", hold, { Name = "Open", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5 }) :: TextButton
	b.Activated:Connect(function() K.focus(box) end)
	return box
end

-- ===== Desenhos =====
function K.sprite(parent: Instance, spec: any, size: number, pos: UDim2, live: boolean?): any
	local h = UI.frame(parent, { Size = UDim2.fromOffset(size, size), Position = pos, AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1 })
	local an = Animator.new(h, spec)
	if live then an:track() end
	return an
end
-- só o rosto, num quadrinho: quem é a pessoa, para quem ainda não sabe o nome
function K.face(parent: Instance, app: any, size: number, pos: UDim2, z: number?): Frame
	local h = UI.frame(parent, { Name = "Face", Size = UDim2.fromOffset(size, size), Position = pos, BackgroundColor3 = T.bg, ClipsDescendants = true, ZIndex = z or 3 })
	local art = math.floor(size * 1.8)
	Animator.new(UI.frame(h, { Size = UDim2.fromOffset(art, art), Position = UDim2.new(0.5, -art / 2, 0, -math.floor(size * 0.1)), BackgroundTransparency = 1, ZIndex = z or 3 }), { kind = "trainer", appearance = app } :: any)
	return h
end
-- silhueta de quem ainda não foi visto: mais clara que o fundo, para dar vontade de descobrir
function K.darken(root: Instance)
	for _, d in root:GetDescendants() do if d:IsA("Frame") and d.BackgroundTransparency < 1 then d.BackgroundColor3 = Color3.fromRGB(84, 74, 118) end end
end
function K.syncColor(n: number): Color3
	return if n >= 95 then T.accent elseif n >= 85 then T.trap elseif n >= 70 then T.parry else T.dim
end
-- peça de carta: desenho, nome e Sync. Sync 100 tem a borda e o nome em ouro; a moldura do Álbum vale para todas
function K.tile(parent: Instance, c: any, cb: () -> (), lead: boolean?): TextButton
	local sp = Cards.Species[c.species]
	local s = Ops.sync(c)
	local b = UI.button(parent, "", cb, { Size = UDim2.fromOffset(74, 80), BackgroundColor3 = sp.color:Lerp(T.bg, 0.78) })
	local gold = s >= 100
	UI.label(b, K.nm(sp.name), { Size = UDim2.new(1, -4, 0, 14), Position = UDim2.new(0, 2, 1, -32), TextSize = 11, TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false, TextColor3 = if gold then T.accent else T.text })
	UI.label(b, "Sync " .. s, { Size = UDim2.new(1, -4, 0, 13), Position = UDim2.new(0, 2, 1, -19), TextSize = 11, Font = T.fontBold, TextColor3 = K.syncColor(s), TextXAlignment = Enum.TextXAlignment.Center })
	UI.label(b, tostring(sp.cost), { Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(6, 4), TextSize = 12, Font = T.fontBold, TextColor3 = T.accent, ZIndex = 3 })
	Icons.put(b, sp.element, 14, UDim2.new(1, -19, 0, 5), 3)
	if CardFace.myFrame then b:SetAttribute("Edge", CardFace.myFrame) end
	if gold then
		b:SetAttribute("Edge", T.accent)
		local st = UI.stroke(b, T.accent, 2)
		st.Transparency = 0.45
	end
	if c.shiny then for _, at in { { 0.12, 0.42 }, { 0.88, 0.5 } } do CardFace.spark(b, 11, UDim2.fromScale(at[1], at[2]), Color3.fromRGB(214, 246, 255), 5) end end
	if c.relic then Icons.put(b, c.relic, 14, UDim2.new(0, 5, 0, 22), 3) end
	if lead then Icons.put(b, "star", 14, UDim2.new(1, -19, 0, 21), 3) if not gold and not CardFace.myFrame then UI.gold(b, true) end end
	return b
end
-- fileira de material: desenho do elemento e quanto há
K.Elements = { "Fire", "Water", "Lightning", "Wind", "Earth" }
function K.chips(parent: Instance, have: { [string]: number }, x: number, y: number, all: boolean?)
	for _, el in K.Elements do
		local n = have[el] or 0
		if n > 0 or all then
			Icons.put(parent, el, 20, UDim2.fromOffset(x, y), 2)
			local w = K.wide(tostring(n), 14, true) + 6
			UI.label(parent, tostring(n), { Size = UDim2.fromOffset(w, 20), Position = UDim2.fromOffset(x + 24, y), TextSize = K.fs(14), Font = T.fontBold, TextColor3 = if n > 0 then T.text else T.dim, TextWrapped = false, Own = true })
			x += 24 + w + 12
		end
	end
	return x
end
return K
