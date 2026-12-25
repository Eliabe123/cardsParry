--!strict
-- Janela da votação do grupo: as opções com quantos votos cada uma tem, o tempo que falta e quem ganhou.
-- O servidor manda o estado inteiro a cada mudança; aqui só se desenha. Quem liga é o StoryController.
local RS = game:GetService("ReplicatedStorage")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Icons = require(Lib.Icons)
local Sfx = require(Lib.Sfx)
local Net = require(RS.Shared.NetClient)
local Text = require(RS.Shared.Configs.Text)
local T = UI.T
local V = {}
local W, ROW = 470, 50
local gui: ScreenGui
local win: Frame? = nil
local contract = "" -- de qual contrato é a janela aberta
local round = 0
local changed: () -> () = function() end
type Row = { b: TextButton, votes: TextLabel, pop: UIScale, mine: GuiObject, n: number }
local rows: { [string]: Row } = {}
local head: TextLabel
local foot: TextLabel
local clock: TextLabel
local bar: any
local ends = 0
local function L(pt: string, en: string): string return if Text.lang == "en" then en else pt end

-- a janela vem de baixo da tela e volta para lá
local function away(h: number): UDim2 return UDim2.fromOffset(0, UI.view(gui).Y / 2 + h / 2 + 10) end
-- a cara de uma escolha, igual na conversa e na votação: o desenho diz o que ela é antes da palavra, em qualquer língua.
-- Contrato novo: só "accept" e "friend_yes" ganham o dourado. Nos três finais nenhum ganha: nenhuma escolha é a certa.
local ICON: { [string]: string } = { accept = "check", friend_yes = "check", friend = "heart", talk_npc = "talk", back = "back", close = "exit", end_fight = "attack", end_capture = "seal", end_talk = "heart" }
-- right = o que já ocupa a ponta direita do botão (os votos). Devolve a altura que o botão pede
function V.face(b: TextButton, o: any, right: number?): number
	local parts = string.split(o.label, "\n")
	local tall = if #parts > 2 then 64 elseif #parts > 1 then 50 else 44
	Icons.put(b, ICON[o.id] or "gift", 26, UDim2.new(0, 10, 0.5, -14), 3)
	-- o número do dado sai da frase e vira uma peça
	local head, room = parts[1], (right or 0) + 10
	local need = head:match("d20: (%d+)")
	if need then
		head = head:gsub("%s*·%s*d20:.*$", "")
		room += 52
	end
	local y = if #parts > 2 then 4 elseif #parts > 1 then 6 else 11
	for i, s in { head, parts[2] or "", parts[3] or "" } do
		if s == "" then continue end
		local size = if i == 1 then 15 else 12
		UI.label(b, s, { Size = UDim2.new(1, -46 - room, 0, size + 5), Position = UDim2.fromOffset(46, y), TextSize = size, Font = if i == 1 then T.fontBold else T.font, TextColor3 = if i == 1 then T.text elseif i == 2 then T.dim else T.accent, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3 })
		y += size + 5
	end
	if need then
		local die = UI.frame(b, { Name = "Die", Size = UDim2.fromOffset(44, 28), Position = UDim2.new(1, -(right or 0) - 52, 0.5, -15), BackgroundColor3 = T.bg, ZIndex = 3 })
		UI.px(die, T.accent, 2, 3)
		UI.label(die, need .. "+", { Size = UDim2.fromScale(1, 1), Font = T.fontBold, TextSize = 15, TextColor3 = T.accent, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false, ZIndex = 4 })
	end
	if o.id == "accept" or o.id == "friend_yes" then
		UI.main(b)
		b:SetAttribute("PadFirst", true)
	end
	return tall
end
function V.open(): boolean return win ~= nil end
function V.hide()
	local f = win
	if not f then return end
	win = nil
	round += 1
	table.clear(rows)
	UI.leave(f, away(f.Size.Y.Offset), nil, "close")
	f:Destroy()
	changed()
end
local function build(d: any)
	local h = 78 + #d.options * (ROW + 6) + 34
	local f = UI.panel(gui, { Size = UDim2.fromOffset(W, h), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Active = true })
	win = f
	contract = d.contract
	-- o título fica abaixo dos botões do Roblox, sem sair da tela
	local _, th = UI.topbar(gui)
	local spare = (UI.view(gui).Y - h) / 2
	local down = math.clamp(th + 4 - spare, 0, math.max(0, spare - 4))
	head = UI.label(f, "", { Size = UDim2.new(1, -90, 0, 24), Position = UDim2.fromOffset(14, 8), Font = T.fontBold, TextSize = 16, TextColor3 = T.accent, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
	UI.label(f, L("Vale a maioria. Empate vai para o dado.", "Majority wins. A tie goes to the die."), { Size = UDim2.new(1, -28, 0, 18), Position = UDim2.fromOffset(14, 32), TextSize = 12, TextColor3 = T.dim, TextWrapped = false })
	clock = UI.label(f, "", { Size = UDim2.fromOffset(60, 24), Position = UDim2.new(1, -74, 0, 8), Font = T.fontPixel, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Right })
	bar = UI.bar(f, T.accent, { Size = UDim2.new(1, -28, 0, 10), Position = UDim2.fromOffset(14, 56) })
	for i, o in d.options do
		local id = o.id
		local b = UI.button(f, "", function()
			Net.fire("StoryVote", { contract = contract, opt = id })
		end, { Size = UDim2.new(1, -28, 0, ROW), Position = UDim2.fromOffset(14, 74 + (i - 1) * (ROW + 6)) })
		V.face(b, o, 74)
		local votes = UI.label(b, "", { Size = UDim2.fromOffset(60, 24), Position = UDim2.new(1, -70, 0.5, -14), Font = T.fontPixel, TextSize = 18, TextColor3 = T.accent, TextXAlignment = Enum.TextXAlignment.Right })
		rows[id] = { b = b, votes = votes, pop = UI.new("UIScale", votes, { Scale = 1 }) :: UIScale, mine = Icons.put(b, "star", 18, UDim2.new(1, -82, 0.5, -11), 2), n = 0 }
	end
	foot = UI.label(f, "", { Size = UDim2.new(1, -28, 0, 20), Position = UDim2.new(0, 14, 1, -28), TextSize = 13, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false })
	UI.enter(f, away(h), "open", nil, UDim2.new(0.5, 0, 0.5, down))
	-- o relógio anda uma vez por segundo, só com a janela aberta
	round += 1
	local my = round
	task.spawn(function()
		local last = -1
		while my == round do
			local s = math.max(0, math.ceil(ends - os.clock()))
			if s ~= last then
				last = s
				clock.Text = tostring(s)
				clock.TextColor3 = if s <= 5 then T.bad else T.text
				if s > 0 and s <= 5 then Sfx.play("cue", 0, 0.5) end
			end
			-- o servidor sempre fecha; se a rede falhar, a janela não fica presa
			if os.clock() > ends + 8 then V.hide() return end
			task.wait(0.2)
		end
	end)
	changed()
end
-- estado novo vindo do servidor (StoryVoteState). total = 0 fecha.
function V.show(d: any)
	if d.total == 0 then return V.hide() end
	if win and contract ~= d.contract then V.hide() end
	ends = os.clock() + d.left
	if not win then
		if d.done then return end -- a decisão chegou com a janela já fechada
		build(d)
	end
	head.Text = L("Decisão do grupo", "Party decision") .. "  ·  " .. d.title
	bar.set(d.left / 15, false)
	UI.tween(bar.fill, math.max(0.1, d.left), { Size = UDim2.fromScale(0, 1) }, Enum.EasingStyle.Linear)
	local all = 0
	local best = 0 -- votos de quem ganhou (ou empatou)
	for _, o in d.options do if o.id == d.done then best = o.n end end
	for _, o in d.options do
		local r = rows[o.id]
		if not r then continue end
		all += o.n
		if o.n > r.n then r.pop.Scale = 1.5 UI.tween(r.pop, 0.2, { Scale = 1 }, Enum.EasingStyle.Back) Sfx.play("click", 0.05, 0.7, 1.2) end
		r.n = o.n
		-- o seu voto tem moldura dourada E uma estrela: não depende só da cor
		r.votes.Text = tostring(o.n)
		r.mine.Visible = d.mine == o.id
		UI.gold(r.b, d.mine == o.id)
		if d.done then UI.off(r.b, not (o.id == d.done or d.tie and o.n > 0 and o.n >= best)) r.b.Active = false end
	end
	if d.done then
		foot.Text = if d.tie then L("Empate! O dado decide.", "A tie! The die decides.") else L("Decidido!", "Decided!")
		foot.TextColor3 = T.accent
		Sfx.play("reveal")
	else
		foot.Text = L(("%d de %d votaram. Dá para trocar o voto."):format(all, d.total), ("%d of %d voted. You can change your vote."):format(all, d.total))
	end
end
function V.setup(g: ScreenGui, onChange: () -> ())
	gui = g
	changed = onChange
end
return V
