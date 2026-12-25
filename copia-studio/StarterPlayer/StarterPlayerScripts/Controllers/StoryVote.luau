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

function V.open(): boolean return win ~= nil end
function V.hide()
	local f = win
	if not f then return end
	win = nil
	round += 1
	table.clear(rows)
	UI.leave(f, 20)
	f:Destroy()
	Sfx.play("close")
	changed()
end
local function build(d: any)
	local h = 78 + #d.options * (ROW + 6) + 34
	local f = UI.panel(gui, { Size = UDim2.fromOffset(W, h), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 18), Active = true })
	win = f
	contract = d.contract
	-- o título fica abaixo dos botões do Roblox, sem sair da tela
	local _, th = UI.topbar(gui)
	local sc = gui:FindFirstChildOfClass("UIScale")
	local spare = (workspace.CurrentCamera.ViewportSize.Y / (if sc then sc.Scale else 1) - h) / 2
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
		local part = string.split(o.label, "\n")
		UI.label(b, part[1], { Size = UDim2.new(1, -100, 0, 20), Position = UDim2.fromOffset(14, 5), Font = T.fontBold, TextSize = 14, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
		UI.label(b, part[2] or "", { Size = UDim2.new(1, -100, 0, 17), Position = UDim2.fromOffset(14, 25), TextSize = 12, TextColor3 = T.dim, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
		local votes = UI.label(b, "", { Size = UDim2.fromOffset(60, 24), Position = UDim2.new(1, -70, 0.5, -14), Font = T.fontPixel, TextSize = 18, TextColor3 = T.accent, TextXAlignment = Enum.TextXAlignment.Right })
		rows[id] = { b = b, votes = votes, pop = UI.new("UIScale", votes, { Scale = 1 }) :: UIScale, mine = Icons.put(b, "star", 18, UDim2.new(1, -82, 0.5, -11), 2), n = 0 }
	end
	foot = UI.label(f, "", { Size = UDim2.new(1, -28, 0, 20), Position = UDim2.new(0, 14, 1, -28), TextSize = 13, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false })
	UI.tween(f, 0.2, { Position = UDim2.new(0.5, 0, 0.5, down) })
	Sfx.play("open")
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
