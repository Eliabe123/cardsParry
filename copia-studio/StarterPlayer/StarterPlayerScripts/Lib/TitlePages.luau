--!strict
-- As páginas em volta da tela de título: as três aventuras, "aprender a lutar?", a criação (nome e visual) e o passado.
-- Cada uma desenha dentro do gui recebido e avisa quando acaba. Nenhuma espera o servidor por mais de 4 s.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TextService = game:GetService("TextService")
local UI = require(script.Parent.UI)
local Icons = require(script.Parent.Icons)
local Input = require(script.Parent.Input)
local Sfx = require(script.Parent.Sfx)
local Animator = require(script.Parent.SpriteAnimator)
local K = require(script.Parent.MenuKit)
local Trainer = require(script.Parent.MenuTrainer)
local Notices = require(script.Parent.Notices)
local Net = require(RS.Shared.NetClient)
local Cards = require(RS.Shared.Configs.Cards)
local Renown = require(game:GetService("ReplicatedStorage").Shared.Configs.Renown)
local Looks = require(RS.Shared.Configs.Looks)
local Story = require(RS.Shared.Configs.Story)
local Text = require(RS.Shared.Configs.Text)
local Rules = require(RS.Shared.Logic.MenuRules)
local T, L = UI.T, K.L
local P = {}
local WAIT = 4
local MID = Enum.TextXAlignment.Center

-- pede e espera a resposta certa; devolve nil se em 4 s ela não vier
function P.reply(remote: string, data: any, back: string, secs: number?, match: ((any) -> boolean)?): any?
	local got: any = nil
	local conn = Net.on(back, function(d) if got == nil and (not match or match(d)) then got = d end end)
	Net.fire(remote, data)
	local t0 = os.clock()
	while got == nil and os.clock() - t0 < (secs or WAIT) do task.wait(0.05) end
	conn:Disconnect()
	return got
end
-- texto centralizado que bateria nos botões do Roblox (canto de cima à esquerda) anda para a direita só o que falta
local function clear(gui: Instance, l: TextLabel)
	local base = l.Position
	local function fit()
		if not workspace.CurrentCamera then return end
		local sc = gui:FindFirstChildOfClass("UIScale")
		local view = workspace.CurrentCamera.ViewportSize.X / (if sc then sc.Scale else 1)
		local w = TextService:GetTextSize(l.Text, l.TextSize, l.Font, Vector2.new(4000, 200)).X
		local shift = math.clamp((UI.topbar(gui)) + 8 - (view - w) / 2, 0, math.max(0, (view - w) / 2 - 8))
		l.Position = base + UDim2.fromOffset(shift, 0)
	end
	fit()
	for _, k in { "Text", "TextSize" } do l:GetPropertyChangedSignal(k):Connect(fit) end
end
-- véu escuro, título e frase: a base das páginas. O véu escurece parado e o que se lê chega de fora (from).
-- Devolve a página e o quadro onde as peças dela moram.
P.RIGHT, P.LEFT = UDim2.fromScale(1, 0), UDim2.fromScale(-1, 0)
local function page(gui: Instance, dim: number, head: string, line: string?, from: UDim2?): (Frame, Frame)
	local f = UI.frame(gui, { Name = "TitlePage", Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.bg, BackgroundTransparency = 1, Active = true, ZIndex = 8 }) -- Active: o toque não passa para o que está atrás
	UI.tween(f, UI.IN, { BackgroundTransparency = dim })
	local c = UI.frame(f, { Name = "Hold", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	clear(gui, UI.label(c, head, { Size = UDim2.new(1, 0, 0, 32), Position = UDim2.new(0, 0, 0.5, -168), TextSize = 24, Font = T.fontBold, TextXAlignment = MID }))
	if line then clear(gui, UI.label(c, line, { Size = UDim2.new(1, -40, 0, 20), Position = UDim2.new(0, 20, 0.5, -137), TextSize = 14, TextColor3 = T.dim, TextXAlignment = MID })) end
	UI.enter(c, from or P.RIGHT, "open")
	return f, c
end
-- a página velha ainda cobre enquanto a nova escurece: sem isto o mapa piscava entre as duas
local function out(f: Frame)
	UI.leave(f, P.LEFT)
	f:Destroy()
end
local function put(parent: Instance, spec: any, size: number, pos: UDim2)
	local h = UI.frame(parent, { Size = UDim2.fromOffset(size, size), Position = pos, BackgroundTransparency = 1, ZIndex = 3 })
	local an = Animator.new(h, spec):track()
	h.Destroying:Once(function() an:untrack() end)
end

-- ===== As três aventuras =====
-- o: get() devolve a conta; enter(id, criar?) devolve o texto do problema, ou nil quando entrou; back()
function P.adventures(gui: Instance, o: { get: () -> any, onChange: (() -> ()) -> (() -> ()), enter: (string, boolean) -> string?, back: () -> () }): Frame
	local f, c0 = page(gui, 0.3, L("Qual aventura?", "Which adventure?"), nil)
	local says = UI.label(c0, "", { Size = UDim2.new(1, -40, 0, 20), Position = UDim2.new(0, 20, 0.5, -137), TextSize = 14, TextColor3 = T.dim, TextXAlignment = MID })
	clear(gui, says)
	local hold = UI.frame(c0, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	local opening: string? = nil
	local draw: () -> ()
	local function choose(id: string, create: boolean)
		if opening then return end
		opening = id
		says.Text = L("Abrindo...", "Opening...")
		says.TextColor3 = T.dim
		draw()
		task.spawn(function()
			local ok, why = pcall(o.enter, id, create)
			if not ok then why = L("Não deu para trocar agora. Tente de novo.", "Couldn't switch right now. Try again.") end -- um defeito aqui não pode prender ninguém na tela
			if not f.Parent then return end
			opening = nil
			if why then
				says.Text = why
				says.TextColor3 = Color3.fromRGB(255, 160, 150)
				Sfx.play("close")
			end
			draw()
		end)
	end
	local cw, gap, ch = 186, 12, 230
	local drawn = ""
	draw = function()
		local acc = o.get()
		local cur = Rules.current(acc)
		local list = Rules.adventures(acc)
		-- sem mudança, sem piscar
		local key = tostring(opening) .. Text.lang
		for _, a in list do local i = a.info key ..= "|" .. a.id .. (if i then `{i.name}{i.level}{i.bosses}{i.front}{i.rank}{i.togo}` else "-") .. (if a.id == cur then "*" else "") end
		if key == drawn then return end
		drawn = key
		for _, c in hold:GetChildren() do c:Destroy() end
		for i, a in list do
			local x = (i - 2) * (cw + gap) - cw / 2
			local info, here = a.info, a.id == cur
			local go = if not info then L("Começar", "Start") elseif here then L("Continuar", "Continue") else L("Entrar", "Enter")
			local b = UI.button(hold, go, function() choose(a.id, info == nil) end, { TextTransparency = 1, Name = "Slot_" .. a.id, Size = UDim2.fromOffset(cw, ch), Position = UDim2.new(0.5, x, 0.5, -116), BackgroundColor3 = if here then K.Pick else T.panel2 })
			if here or (cur == nil and i == 1) then b:SetAttribute("PadFirst", true) end
			UI.gold(b, here)
			local function line(text: string, y: number, h: number, props: { [string]: any })
				props.Size, props.Position, props.TextXAlignment, props.ZIndex = UDim2.new(1, -16, 0, h), UDim2.fromOffset(8, y), MID, 4
				UI.label(b, text, props)
			end
			if info then
				local front = info.front and Cards.Species[info.front]
				put(b, { kind = "trainer", appearance = info.appearance or {} }, 104, UDim2.fromOffset(if front then 14 else 41, 10))
				if front then put(b, { kind = "creature", species = info.front, shiny = info.shiny }, 64, UDim2.fromOffset(108, 50)) end
				line(info.name, 120, 24, { TextSize = 18, Font = T.fontBold, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
				line(L("Nível ", "Level ") .. (info.level or 1), 144, 18, { TextSize = 14, TextColor3 = T.dim })
				local rank = info.rank and Renown.Ranks[info.rank]
				if rank then
					-- o nome que o vale dá à pessoa e o que falta para o próximo
					line(Text.pick(rank.name), 160, 16, { TextSize = 13, Font = T.fontBold, TextColor3 = T.accent, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
					line(if not info.togo then Text.pick(Renown.Text.top) elseif info.togo == 0 then Text.pick(Renown.Text.ready) else Text.pick(Renown.Text.short):format(info.togo), 175, 13, { TextSize = 11, TextColor3 = T.dim, TextWrapped = false })
				else
					local bosses = math.min(3, info.bosses or 0)
					line(L("Chefes ", "Bosses ") .. bosses .. "/3", 162, 18, { TextSize = 14, Font = T.fontBold, TextColor3 = if bosses > 0 then T.accent else T.dim })
				end
			else
				Icons.put(b, "plus", 60, UDim2.new(0.5, -30, 0, 34), 3)
				line(L("Nova aventura", "New adventure"), 120, 24, { TextSize = 18, Font = T.fontBold })
				line(L("Outro Treinador, do começo. As suas ficam guardadas.", "Another Trainer, from the start. Yours stay safe."), 144, 36, { TextSize = 12, TextColor3 = T.dim })
			end
			local foot = UI.frame(b, { Size = UDim2.new(1, -20, 0, 34), Position = UDim2.new(0, 10, 1, -44), BackgroundColor3 = if here then T.main else T.bg, ZIndex = 3 })
			UI.px(foot, if here then T.accent else T.line, 2, 3)
			UI.label(foot, if opening == a.id then "..." else go, { Size = UDim2.fromScale(1, 1), TextSize = 15, Font = T.fontBold, TextXAlignment = MID, ZIndex = 5 })
			if opening and opening ~= a.id then UI.off(b, true) end
		end
	end
	draw()
	local stop = o.onChange(function() if f.Parent then draw() end end)
	f.Destroying:Once(stop)
	local function leave() if not opening then o.back() end end
	local exit = UI.button(c0, L("Voltar", "Back"), leave, { Name = "BackBtn", Size = UDim2.fromOffset(140, 44), Position = UDim2.new(0.5, -70, 0.5, 120), TextSize = 15 })
	UI.cap(exit, "back", "mid", 18)
	Input.backs(exit, leave)
	return f
end

-- ===== Pular o filme não pula a aula =====
function P.lesson(gui: Instance, done: (boolean) -> ()): Frame
	local f, c0 = page(gui, 0.25, L("Já sabe lutar?", "Do you know how to fight?"), L("A luta aqui é na hora certa. A aula leva 1 minuto.", "Fighting here is all about timing. The lesson takes 1 minute."))
	local sent = false
	local function card(i: number, icon: string, head: string, sub: string, learn: boolean)
		local b = UI.button(c0, "", function()
			if sent then return end
			sent = true
			Sfx.play("good", 0.02, 0.5)
			out(f)
			done(learn)
		end, { Size = UDim2.fromOffset(240, 168), Position = UDim2.new(0.5, (i - 1) * 256 - 248, 0.5, -90), BackgroundColor3 = if learn then K.Pick else T.panel2 })
		Icons.put(b, icon, 60, UDim2.new(0.5, -30, 0, 18), 3)
		UI.label(b, head, { Size = UDim2.new(1, -16, 0, 26), Position = UDim2.fromOffset(8, 90), TextSize = 19, Font = T.fontBold, TextXAlignment = MID, ZIndex = 3 })
		UI.label(b, sub, { Size = UDim2.new(1, -20, 0, 36), Position = UDim2.fromOffset(10, 118), TextSize = 13, TextColor3 = T.dim, TextXAlignment = MID, ZIndex = 3 })
		if learn then UI.gold(b, true) b:SetAttribute("PadFirst", true) end
	end
	card(1, "parry", L("Aprender a lutar", "Learn to fight"), L("Uma luta de verdade, com ajuda em cada passo.", "A real fight, with help at every step."), true)
	card(2, "north", L("Já sei jogar", "I know how to play"), L("Direto para a vila. A aula fica na fogueira.", "Straight to the village. The lesson stays at the campfire."), false)
	return f
end

-- guarda o nome e pede de novo daqui a um minuto, se a pessoa ainda estiver na mesma aventura e não tiver trocado sozinha
local wish = 0
local function nameSoon(name: string, o: { slot: () -> any, account: () -> any })
	wish += 1
	local mine, id, old = wish, Rules.current(o.account()), (o.slot() or { name = "" }).name
	task.delay(62, function()
		local s = o.slot()
		if wish ~= mine or not s or Rules.current(o.account()) ~= id or s.name ~= old then return end
		local d = P.reply("SetName", { name = name }, "NameResult")
		if d and d.ok then UI.toast(L("Pronto: agora você é ", "Done: you are now ") .. d.name .. ".", T.good, 4)
		else UI.toast(L("O nome não foi. Troque em Menu, Treinador, Visual.", "The name didn't go through. Change it in Menu, Trainer, Look."), T.bad, 4) end
	end)
end

-- ===== Criação: nome e visual =====
function P.create(gui: Instance, o: { slot: () -> any, account: () -> any, onChange: (() -> ()) -> (() -> ()) }, done: () -> ()): Frame
	local s0 = o.slot()
	-- o save nasce com um nome qualquer: quem escolhe é a pessoa, e o ponto de partida é o nome dela
	local first = if s0.name:match("^Treinador") then Players.LocalPlayer.DisplayName else s0.name
	local name = Rules.name(first)
	local f, c0 = page(gui, 0.2, L("Quem é você?", "Who are you?"), nil)
	local side = UI.frame(c0, { Size = UDim2.fromOffset(196, 236), Position = UDim2.new(0.5, -290, 0.5, -126), BackgroundColor3 = T.bg, ZIndex = 2 })
	UI.px(side, T.edge)
	local art = UI.frame(side, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	local tag = UI.label(side, name, { Size = UDim2.new(1, -12, 0, 26), Position = UDim2.new(0, 6, 1, -34), TextSize = 17, Font = T.fontBold, TextXAlignment = MID, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4 })
	local right = UI.frame(c0, { Size = UDim2.fromOffset(372, 236), Position = UDim2.new(0.5, -82, 0.5, -126), BackgroundTransparency = 1, ZIndex = 2 })
	UI.label(right, L("SEU NOME NESTA AVENTURA", "YOUR NAME IN THIS ADVENTURE"), { Size = UDim2.new(1, 0, 0, 16), TextSize = 12, Font = T.fontBold, TextColor3 = T.accent })
	local says = UI.label(right, "", { Size = UDim2.fromOffset(270, 16), Position = UDim2.fromOffset(100, 0), TextSize = 12, Font = T.fontBold, TextColor3 = Color3.fromRGB(255, 160, 150), TextXAlignment = Enum.TextXAlignment.Right })
	local box = K.field(right, 0, 18, 372, L("Toque e escreva", "Tap and type"), name, 16, function(text)
		name = Rules.name(text)
		tag.Text = name
		says.Text = ""
	end)
	UI.label(right, L("SEU VISUAL", "YOUR LOOK"), { Size = UDim2.new(1, 0, 0, 16), Position = UDim2.fromOffset(0, 72), TextSize = 12, Font = T.fontBold, TextColor3 = T.accent })
	-- o desenho muda na hora; o servidor confirma depois
	local look = table.clone(s0.trainer.appearance)
	local values: { [string]: TextLabel } = {}
	local function show()
		for _, c in art:GetChildren() do c:Destroy() end
		put(art, { kind = "trainer", appearance = table.clone(look) }, 176, UDim2.new(0.5, -88, 0, 10))
		for k, l in values do local max = Looks.max(k, o.account()) l.Text = ("%d/%d"):format(math.clamp(look[k] or 1, 1, max), max) end
	end
	local turn = 0
	for i, k in Looks.Order do
		values[k] = Trainer.stepper(right, ((i - 1) % 2) * 190, 90 + (i - 1) // 2 * 50, 182, Text.pick(Looks.Names[k]), "", function(d)
			look = Trainer.step(look, o.account(), k, d)
			show()
			-- vários toques seguidos viram um pedido só
			turn += 1
			local mine = turn
			task.delay(0.35, function() if mine == turn then Net.fire("SetAppearance", table.clone(look)) end end)
		end, 3)
	end
	show()
	local busy = false
	local ok: TextButton
	local function finish()
		if busy then return end
		if (utf8.len(name) or 0) < 2 then
			says.Text = Notices.name("short")
			return K.focus(box)
		end
		busy = true
		if turn > 0 then turn += 1 Net.fire("SetAppearance", table.clone(look)) end
		local s = o.slot()
		if s and s.name ~= name then
			ok.Text = "..."
			local d = P.reply("SetName", { name = name }, "NameResult")
			if not f.Parent then return end
			if d and d.why == "later" then
				-- só passa um nome por minuto: ninguém fica parado aqui por isso
				nameSoon(name, o)
				UI.toast(L("Seu nome novo entra daqui a 1 minuto. Pode jogar!", "Your new name goes in within a minute. Go play!"), T.accent, 4)
			elseif d and not d.ok then
				says.Text = Notices.name(d.why)
				ok.Text = L("Pronto", "Done")
				busy = false
				return
			end
			-- sem resposta: segue o jogo; o nome troca depois em Treinador, Visual
			if not d then UI.toast(L("O nome não foi agora. Troque em Menu, Treinador, Visual.", "The name didn't go through. Change it in Menu, Trainer, Look."), T.bad, 4) end
		end
		Sfx.play("good", 0.02, 0.6)
		out(f)
		done()
	end
	ok = UI.button(c0, L("Pronto", "Done"), function() task.spawn(finish) end, { Size = UDim2.fromOffset(372, 50), Position = UDim2.new(0.5, -82, 0.5, 74), TextSize = 19, ZIndex = 3 })
	UI.main(ok)
	ok:SetAttribute("PadFirst", true)
	return f
end

-- ===== O passado: três versões de você =====
function P.past(gui: Instance, slot: any, done: (string) -> ()): Frame
	-- a pergunta desce do alto e as três lembranças sobem do chão, uma depois da outra
	local f = page(gui, 0.35, L("Quem você era antes?", "Who were you before?"), L("Você acordou sem memória. Só isto ficou.", "You woke up with no memory. Only this remained."), UDim2.fromScale(0, -0.5))
	local cw, gap = 186, 12
	local picked = false
	for i, id in Story.PastOrder do
		local p = Story.Past[id]
		local x = (i - 2) * (cw + gap) - cw / 2
		local b: TextButton
		b = UI.button(f, "", function()
			if picked or not f.Parent then return end
			picked = true
			Sfx.play("good", 0.02, 0.6)
			-- a lembrança escolhida acende antes de a página ir embora
			b.BackgroundColor3 = K.Pick
			UI.gold(b, true)
			task.wait(0.12)
			if not f.Parent then return end
			UI.leave(f, UDim2.fromScale(0, -1), UI.IN, "close")
			f:Destroy()
			done(id)
		end, { Size = UDim2.fromOffset(cw, 256), Position = UDim2.new(0.5, x, 0.5, -104), ZIndex = 2 })
		if i == 1 then b:SetAttribute("PadFirst", true) end
		UI.enter(b, UDim2.fromScale(0, 0.85), nil, 0.18 + i * 0.04)
		local look = table.clone(slot.trainer.appearance)
		look.prop = p.prop
		put(b, { kind = "trainer", appearance = look }, 112, UDim2.new(0.5, -56, 0, 8))
		local function line(text: string, y: number, h: number, props: { [string]: any })
			props.Size, props.Position, props.TextXAlignment = UDim2.new(1, -16, 0, h), UDim2.fromOffset(8, y), MID
			UI.label(b, text, props)
		end
		line(Text.pick(p), 122, 26, { TextSize = 21, Font = T.fontBold, TextColor3 = T.accent })
		line(Text.pick(p.line), 148, 38, { TextSize = 15 })
		-- o que muda, em desenho: quem já gosta de você, e o que o 1º Talento melhora. Os nomes a pessoa conhece depois
		local npc = nil
		for _, n in Story.Npcs do if n.name == p.who then npc = n end end
		if npc then
			K.face(b, npc.app, 48, UDim2.new(0.5, -66, 1, -62), 3)
			Icons.put(b, "heart", 22, UDim2.new(0.5, -32, 1, -32), 5)
		end
		Icons.put(b, K.Attr[p.attr], 40, UDim2.new(0.5, 16, 1, -58), 3)
		Icons.put(b, "plus", 20, UDim2.new(0.5, 46, 1, -30), 5)
	end
	return f
end
return P
