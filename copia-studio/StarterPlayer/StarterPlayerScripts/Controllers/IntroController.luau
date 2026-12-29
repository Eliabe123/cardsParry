--!strict
-- #05 Abertura. Primeira vez: três cenas curtas (o mundo perde a cor, um Eco aparece, a carta devolve a cor), o nome do jogo e
-- a luta guiada (Controllers/Coach). Quem volta cai na tela de título, de noite, com o Treinador, a carta e os amigos na fogueira.
-- A cena do título mora em Lib/TitleScene; as páginas (aventuras, aula, criação, passado) em Lib/TitlePages.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Sfx = require(Lib.Sfx)
local Input = require(Lib.Input)
local Fx = require(Lib.PixelFx)
local Logo = require(Lib.Logo)
local Animator = require(Lib.SpriteAnimator)
local Scene = require(Lib.TitleScene)
local Pages = require(Lib.TitlePages)
local Trainer = require(Lib.MenuTrainer)
local Net = require(RS.Shared.NetClient)
local Flags = require(RS.Shared.Configs.Flags)
local Looks = require(RS.Shared.Configs.Looks)
local Story = require(RS.Shared.Configs.Story)
local Renown = require(RS.Shared.Configs.Renown)
local Text = require(RS.Shared.Configs.Text)
local W = require(RS.Shared.Configs.World)
local Rules = require(RS.Shared.Logic.MenuRules)
local DataC = require(script.Parent.DataController)
local WorldCamera = require(script.Parent.WorldCamera)
local T = UI.T
local C: any = {}
local lp = Players.LocalPlayer
local V = Vector3.new
local function L(pt: string, en: string): string return if Text.lang == "en" then en else pt end
local function root(): BasePart? return lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart? end

local gui: ScreenGui? = nil
local function screen(): ScreenGui
	if not gui or not gui.Parent then
		gui = UI.gui("Intro", 50)
		UI.scaleToFit(gui :: ScreenGui, 820, 400)
	end
	return gui :: ScreenGui
end
local onStage = false -- filme ou título na tela
local asking = false -- criação ou passado na tela

-- ===== Palco: a câmera é nossa até o close =====
type Shot = { a: CFrame, b: CFrame, t0: number, secs: number, fov: number }
local function stage(covered: boolean): any
	onStage = true
	lp:SetAttribute("Cinema", true) -- esconde o botão Menu e os painéis
	local g = screen()
	local cam = workspace.CurrentCamera
	local st: any = { gui = g }
	st.dark = UI.frame(g, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(14, 10, 24), BackgroundTransparency = if covered then 0 else 1, ZIndex = 40 })
	local tint = Instance.new("ColorCorrectionEffect")
	tint.Name = "IntroTint"
	tint.Parent = Lighting
	st.tint = tint
	-- câmera: sempre de A para B, devagar
	local shot: Shot? = nil
	-- subject = o que a cena mostra: o que ficar entre ele e a câmera some (Cutaway). Vista aberta não tem
	function st.go(a: CFrame, b: CFrame, secs: number, fov: number?, subject: Vector3?)
		shot = { a = a, b = b, t0 = os.clock(), secs = secs, fov = fov or 44 }
		WorldCamera.shot, WorldCamera.cast = subject, {}
	end
	local conn = RunService.RenderStepped:Connect(function()
		local s = shot
		if not s then return end
		local k = math.clamp((os.clock() - s.t0) / s.secs, 0, 1)
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = s.fov
		cam.CFrame = s.a:Lerp(s.b, k * k * (3 - 2 * k))
	end)
	function st.fade(to: number, secs: number)
		st.dark.Visible = true
		UI.tween(st.dark, secs, { BackgroundTransparency = to })
		task.wait(secs)
		if to >= 1 then st.dark.Visible = false end
	end
	local over = false
	-- solta tudo; blend = a câmera desliza até o jogador. Se ele está longe da cena, uma piscada escura no lugar do voo
	function st.close(blend: boolean)
		if over then return end
		over = true
		WorldCamera.shot = nil
		for _, d in g:GetChildren() do
			if d:IsA("GuiObject") and d ~= st.dark and d.Name ~= "Leaving" and d.Visible then
				if blend then UI.leave(d, UDim2.fromScale(-1, 0)) end -- puxada para uma luta: a cortina dela já cobre
				d.Visible = false
			end
		end
		local r = root()
		if blend and r then
			if (WorldCamera.home(r).Position - cam.CFrame.Position).Magnitude > 70 then
				st.fade(0, 0.3)
				if st.scene then st.scene.close() st.scene = nil end
				st.go(WorldCamera.home(r), WorldCamera.home(r), 1, WorldCamera.FOV)
				tint.Saturation, tint.Brightness = 0, 0
				task.wait(0.3)
				st.fade(1, 0.35)
			else
				if st.scene then st.scene.close() st.scene = nil end
				shot = nil
				UI.tween(tint, 0.6, { Saturation = 0, Brightness = 0 })
				local a, fov, t0 = cam.CFrame, cam.FieldOfView, os.clock()
				while os.clock() - t0 < 0.9 and r.Parent do
					local k = math.clamp((os.clock() - t0) / 0.9, 0, 1)
					k = k * k * (3 - 2 * k)
					cam.CameraType = Enum.CameraType.Scriptable
					cam.CFrame, cam.FieldOfView = a:Lerp(WorldCamera.home(r), k), fov + (WorldCamera.FOV - fov) * k
					RunService.RenderStepped:Wait()
				end
			end
		end
		if st.scene then st.scene.close() st.scene = nil end
		shot = nil
		conn:Disconnect()
		tint:Destroy()
		onStage = false
		lp:SetAttribute("Cinema", nil)
		if lp:GetAttribute("InBattle") == nil then
			cam.CameraType = Enum.CameraType.Custom
			cam.FieldOfView = WorldCamera.FOV
			if r then task.spawn(WorldCamera.settle, r) end
		end
		for _, d in g:GetChildren() do if d:IsA("GuiObject") then d:Destroy() end end
	end
	return st
end

-- ===== Criação e passado: só com a pessoa de volta ao mundo, nunca por cima da carta nova =====
local function askPast()
	if asking then return end
	asking = true
	local function missing(): any -- a aventura de agora, se ainda falta o passado dela
		local s = DataC.slot()
		return if s and s.trainer.past == "" and not onStage then s else nil
	end
	-- quadro a quadro: o mapa não pode acender os botões dele entre a luta e a página
	repeat task.wait() until lp:GetAttribute("InBattle") == nil and lp:GetAttribute("Arena") == nil and lp:GetAttribute("Cinema") == nil and lp:GetAttribute("Dialog") == nil
	if not missing() then asking = false return end
	-- "past" e não true: na saída só se apaga o que é nosso, nunca a conversa de outra tela
	lp:SetAttribute("Dialog", "past")
	local watch: { RBXScriptConnection } = {}
	local function free()
		for _, w in watch do w:Disconnect() end
		if lp:GetAttribute("Dialog") == "past" then lp:SetAttribute("Dialog", nil) end
		asking = false
	end
	task.wait(0.3) -- a cortina da luta abre com a página já chegando
	local s = missing()
	if not s then return free() end
	local g = screen()
	-- outra tela abriu e fechou por cima (um aviso da história): a página continua dona da vez
	table.insert(watch, lp:GetAttributeChangedSignal("Dialog"):Connect(function() if asking and lp:GetAttribute("Dialog") == nil then lp:SetAttribute("Dialog", "past") end end))
	-- se uma luta começar no meio, a página espera escondida e volta depois
	local function hide()
		local free = lp:GetAttribute("InBattle") == nil and lp:GetAttribute("Arena") == nil
		for _, p in g:GetChildren() do if p.Name == "TitlePage" then (p :: Frame).Visible = free end end
	end
	for _, a in { "InBattle", "Arena" } do table.insert(watch, lp:GetAttributeChangedSignal(a):Connect(hide)) end
	Pages.create(g, { slot = DataC.slot, account = DataC.account, onChange = DataC.onChange }, function()
		Pages.past(g, DataC.slot() or s, function(id: string)
			Net.fire("SetPast", { id = id })
			free()
			UI.toast(L("Siga a seta: a Mara, da lagoa, precisa de você.", "Follow the arrow: Mara, by the pond, needs you."), T.good, 5)
		end)
		hide() -- o nome pode ter respondido já no meio da luta
	end)
	hide()
end
C.askPast = askPast

-- ===== A primeira luta =====
local function lesson(st: any, learn: boolean)
	st.title = false -- daqui em diante a luta é a da aula, e a cortina espera por ela
	if not learn or not Flags.isOn("Tutorial") then
		Net.fire("TutorialStart", { skip = true })
		st.close(true)
	else
		st.fade(0, 0.3)
		Net.fire("TutorialStart", true)
		-- a cortina só sai quando a luta já está armada; se ela não vier, a pessoa cai no mapa e segue
		local w0 = os.clock()
		repeat task.wait(0.05) until lp:GetAttribute("InBattle") ~= nil or os.clock() - w0 > 4
		task.wait(0.35)
		st.close(lp:GetAttribute("InBattle") == nil)
	end
	-- a aula avisa quando acaba (TutorialDone). Sem luta nenhuma, a criação começa daqui mesmo
	task.wait(1.5)
	if lp:GetAttribute("InBattle") == nil then askPast() end
end

-- ===== Tela de título =====
local function title(st: any, first: string?)
	local g = st.gui
	st.scene = Scene.new()
	st.scene.set(DataC.slot())
	local function titleShot(secs: number)
		local a, b = Scene.shot()
		st.go(a, b, secs, 40, Scene.subject())
	end
	titleShot(14)
	-- um amigo ou uma criatura puxou a pessoa para uma luta: o título sai da frente na hora
	st.title = true
	local pulled = lp:GetAttributeChangedSignal("InBattle"):Connect(function()
		if not st.title or lp:GetAttribute("InBattle") == nil then return end
		st.title = false
		task.spawn(st.close, false)
		-- quem ainda não escolheu o passado escolhe depois dessa luta
		local s = DataC.slot()
		if s and s.tutorialDone and s.trainer.past == "" then task.spawn(askPast) end
	end)
	local shade = UI.frame(g, { Size = UDim2.fromScale(0.62, 1), BackgroundColor3 = T.bg, ZIndex = 1 })
	UI.new("UIGradient", shade, { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(0.55, 0.45), NumberSequenceKeypoint.new(1, 1) }) })
	local logo = Logo.new(g, { Position = UDim2.fromOffset(math.clamp((UI.topbar(g)) - 128, 10, 44), 12), ZIndex = 5 }) -- a palavra sai de baixo dos botões do Roblox
	local menu = UI.frame(g, { Size = UDim2.fromOffset(230, 160), Position = UDim2.fromOffset(52, 184), BackgroundTransparency = 1, ZIndex = 5 })
	local sub = UI.frame(g, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 6 })
	-- o boneco e a carta da cena acompanham a aventura escolhida e o visual
	local stop = DataC.onChange(function(s) if st.scene and s and s.slot then st.scene.set(s.slot) end end)
	menu.Destroying:Once(function() stop() pulled:Disconnect() end)
	-- o nome do jogo e os botões saem pela esquerda, a página entra pela direita; Voltar desfaz o mesmo caminho
	local AWAY = UDim2.fromScale(-0.7, 0)
	local logoAt, menuAt = logo.frame.Position, menu.Position
	local function face(on: boolean, now: boolean?)
		UI.show(logo.frame, on, logoAt, AWAY, now)
		UI.show(menu, on, menuAt, AWAY, now)
	end
	local tried = 0 -- toques no visual: o último é o que vale
	local function back()
		UI.leave(sub, Pages.RIGHT, nil, "close")
		for _, c in sub:GetChildren() do c:Destroy() end
		local mine = tried
		task.delay(1.5, function() if st.scene and mine == tried then st.scene.wear(nil) end end) -- daqui em diante vale o que o servidor gravou
		sub.Visible = false
		face(true)
		titleShot(14)
	end
	local function open(withBack: boolean, now: boolean?)
		face(false, now)
		sub.Visible = true
		if not withBack then return end -- a página das aventuras chega sozinha (TitlePages)
		UI.enter(sub, Pages.RIGHT, "open", nil, UDim2.new())
		local b = UI.button(sub, L("Voltar", "Back"), back, { Name = "BackBtn", Size = UDim2.fromOffset(140, 44), Position = UDim2.new(0, 52, 1, -58), TextSize = 16, ZIndex = 7 })
		UI.cap(b, "back", "mid", 18)
		Input.backs(b, back)
	end
	local function item(i: number, text: string, color: Color3?, cb: () -> ()): TextButton
		local b = UI.button(menu, text, cb, { Size = UDim2.fromOffset(230, 46), Position = UDim2.fromOffset(-30, (i - 1) * 51), TextSize = 20, BackgroundColor3 = color or T.panel2, ZIndex = 6 })
		UI.tween(b, 0.3, { Position = UDim2.fromOffset(0, (i - 1) * 51) }, Enum.EasingStyle.Back)
		return b
	end
	-- entra na aventura; devolve o motivo quando não deu
	local function enter(id: string, create: boolean): string?
		if not create and lp:GetAttribute("InBattle") then return L("Termine a luta antes.", "Finish the fight first.") end
		if st.scene then st.scene.wear(nil) end
		local here = Rules.current(DataC.account()) == id
		local d = Pages.reply("RequestSelectSlot", { id = id, create = if create then true else nil }, "SlotResult", if here then 1.5 else 4, function(x) return x.id == nil or x.id == id end)
		if d and not d.ok and not (here and d.why ~= "busy") then
			if d.why == "busy" then return L("Espere um instante e tente de novo.", "Wait a moment and try again.") end
			Net.fire("RequestSnapshot", true)
			return L("Essa vaga mudou. Escolha de novo.", "That slot changed. Pick again.")
		end
		-- a aventura de sempre abre mesmo sem resposta; as outras precisam do save certo
		if not d and not here then return L("Não deu para trocar agora. Tente de novo.", "Couldn't switch right now. Try again.") end
		local t0 = os.clock()
		while Rules.current(DataC.account()) ~= id and os.clock() - t0 < 3 do task.wait(0.05) end
		local s = DataC.slot()
		if not s or Rules.current(DataC.account()) ~= id then return L("Não deu para trocar agora. Tente de novo.", "Couldn't switch right now. Try again.") end
		if not s.tutorialDone and Flags.isOn("Tutorial") then
			UI.leave(sub, Pages.LEFT)
			for _, c in sub:GetChildren() do c:Destroy() end
			Pages.lesson(sub, function(learn: boolean) task.spawn(lesson, st, learn) end)
			return nil
		end
		-- o servidor põe a pessoa na última fogueira daquela aventura: a cortina abre com ela já lá
		local fire = (W.Fires :: any)[s.campfire.lastFire or ""] or W.Fires.village
		local w0 = os.clock()
		repeat
			task.wait(0.15)
			local r = root()
		until here or (r and (r.Position - fire.pos).Magnitude < 20) or os.clock() - w0 > 1.5
		Sfx.play("close")
		st.close(true)
		if not s.tutorialDone then Net.fire("TutorialStart", { skip = true }) end
		if s.trainer.past == "" then task.spawn(askPast) end
		return nil
	end
	local function adventures(now: boolean?)
		open(false, now)
		Pages.adventures(sub, { get = DataC.account, onChange = DataC.onChange, enter = enter, back = back })
	end
	item(1, L("JOGAR", "PLAY"), T.main, function()
		Sfx.play("good", 0.02, 0.5)
		adventures()
	end):SetAttribute("PadFirst", true)
	item(2, L("Visual", "Look"), nil, function()
		if not DataC.slot() then return end
		open(true)
		st.go(workspace.CurrentCamera.CFrame, Scene.close(), 0.6, 40, Scene.subject())
		local rows = UI.frame(sub, { Size = UDim2.fromOffset(300, 220), Position = UDim2.new(0, 52, 0.5, -118), BackgroundTransparency = 1, ZIndex = 7 })
		local labels: { [string]: TextLabel } = {}
		-- o desenho muda na hora; toques seguidos viram um pedido só
		local a = table.clone(DataC.slot().trainer.appearance)
		local function refresh()
			for k, l in labels do local max = Looks.max(k, DataC.account()) l.Text = ("%d/%d"):format(math.clamp(a[k] or 1, 1, max), max) end
		end
		for i, k in Looks.Order do
			labels[k] = Trainer.stepper(rows, 0, (i - 1) * 52, 240, Text.pick(Looks.Names[k]), "", function(d)
				a = Trainer.step(a, DataC.account(), k, d)
				refresh()
				if st.scene then st.scene.wear(a) end
				tried += 1
				local mine = tried
				task.delay(0.35, function() if mine == tried then Net.fire("SetAppearance", a) end end)
			end, 7)
		end
		refresh()
	end)
	item(3, L("Créditos", "Credits"), nil, function()
		open(true)
		local s = DataC.slot()
		local bw = 0
		if s then for _ in s.stats.bossWins do bw += 1 end end
		local lines = {}
		for _, c in Story.Credits do table.insert(lines, Text.pick(c)) end
		if s then
			table.insert(lines, "")
			table.insert(lines, L("Seus recordes", "Your records"))
			table.insert(lines, (L("%d vitórias   %d Chefes   %d Parries", "%d wins   %d Bosses   %d Parries")):format(s.stats.wins, bw, s.stats.parries))
		end
		UI.label(sub, table.concat(lines, "\n"), { Size = UDim2.fromOffset(330, 220), Position = UDim2.fromOffset(52, 60), TextSize = 16, LineHeight = 1.25, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 7 })
	end)
	if first == "adventures" then adventures(true) end
	st.fade(1, 0.35)
	if first ~= "adventures" then
		logo.slam()
		Sfx.play("parry")
	end
end
-- volta ao título no meio do jogo (Opções, "Trocar de aventura")
function C.openTitle()
	if onStage or asking or lp:GetAttribute("InBattle") or lp:GetAttribute("Arena") or lp:GetAttribute("Cinema") then return end
	local st = stage(false)
	task.spawn(function()
		st.fade(0, 0.25)
		-- com o mapa vindo aos pedaços, a vila pode estar longe demais para já existir aqui
		task.spawn(function() pcall(function() lp:RequestStreamAroundAsync(Scene.FIRE, 3) end) end)
		title(st, "adventures")
	end)
end

function C.start()
	-- resposta que ninguém espera mais não pode ficar guardada para a próxima pergunta
	Net.on("SlotResult", function() end)
	Net.on("NameResult", function() end)
	Net.on("TutorialDone", function() task.spawn(askPast) end)
	if RS:GetAttribute("NoIntro") then lp:SetAttribute("Ready", true) return end
	local st = stage(true)
	local g, dark, tint, go = st.gui, st.dark, st.tint, st.go
	local top = UI.frame(g, { Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = Color3.new(0, 0, 0), Visible = false, ZIndex = 30 })
	local bot = UI.frame(g, { Size = UDim2.new(1, 0, 0, 74), Position = UDim2.fromScale(0, 1), AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = Color3.new(0, 0, 0), Visible = false, ZIndex = 30 })
	local lore = UI.label(g, "", { Size = UDim2.new(1, -240, 0, 74), Position = UDim2.new(0, 120, 1, -74), TextSize = 21, Font = Enum.Font.Merriweather, TextColor3 = Color3.fromRGB(240, 232, 255), TextXAlignment = Enum.TextXAlignment.Center, TextTransparency = 1, ZIndex = 41 })

	local skipped = false
	-- espera; devolve falso se pularam
	local function hold(secs: number): boolean
		local t0 = os.clock()
		while os.clock() - t0 < secs do
			if skipped then return false end
			RunService.RenderStepped:Wait()
		end
		return not skipped
	end
	local function line(text: string)
		lore.Text = text
		lore.TextTransparency = 1
		UI.tween(lore, 0.5, { TextTransparency = 0 })
	end
	local function hush() UI.tween(lore, 0.3, { TextTransparency = 1 }) end

	local function film()
		local ghost: Part? = nil
		local function cleanup() if ghost then ghost:Destroy() ghost = nil end end
		-- cena 1: o vale inteiro perde a cor
		go(CFrame.lookAt(V(-92, 50, 118), V(4, 2, -4)), CFrame.lookAt(V(-66, 36, 96), V(4, 6, -6)), 4.4)
		UI.tween(dark, 0.7, { BackgroundTransparency = 1 })
		if not hold(0.6) then return cleanup() end
		line(L("O mundo está sendo esquecido.", "The world is being forgotten."))
		if not hold(0.9) then return cleanup() end
		UI.tween(tint, 1.8, { Saturation = -1, Brightness = -0.06 }, Enum.EasingStyle.Sine)
		Sfx.play("seal", 0, 0.7, 0.5)
		if not hold(2.4) then return cleanup() end
		hush()
		if not hold(0.3) then return cleanup() end
		-- cena 2: na lagoa, o que sobra de quem foi esquecido
		local at = V(W.Pond.center.X + 6, 3.4, W.Pond.center.Z - 2)
		-- a mira desce no fim: com a faixa de baixo mais alta que a de cima, os pés do Eco ficavam cortados
		go(CFrame.lookAt(at + V(11.5, 1.4, 14.5), at + V(0, 0.5, 0)), CFrame.lookAt(at + V(8.4, 1.5, 11.4), at + V(0, -0.3, 0)), 7.4, 40, at)
		local g = Instance.new("Part")
		g.Name = "IntroEcho" g.Anchored = true g.CanCollide = false g.CanQuery = false g.CanTouch = false g.Transparency = 1 g.Size = Vector3.one g.Position = at g.Parent = workspace
		ghost = g
		local bb, an = Animator.billboard(g, { kind = "creature", species = "brasinha" }, 5.6, 0.1)
		bb.Parent = g
		an:flash(1e6) -- só a silhueta branca
		an:play("appear")
		Sfx.play("reveal", 0, 0.6, 0.6)
		Fx.burst(at, Color3.fromRGB(200, 180, 255), 22, 12, { up = true, life = 1.2 })
		local t0 = os.clock()
		local bob = RunService.RenderStepped:Connect(function() g.Position = at + V(0, math.sin((os.clock() - t0) * 2.2) * 0.35, 0) end)
		g.Destroying:Once(function() bob:Disconnect() end)
		line(L("Quando alguém é esquecido, sobra um Eco.", "When someone is forgotten, an Echo remains."))
		if not hold(1.4) then return cleanup() end
		Fx.burst(at, Color3.fromRGB(200, 180, 255), 14, 11, { up = true, life = 1.2 })
		if not hold(1.4) then return cleanup() end
		hush()
		if not hold(0.3) then return cleanup() end
		-- cena 3: a carta chega e a cor volta
		line(L("As cartas guardam Ecos. Eles confiam em quem lembra.", "Cards keep Echoes. They trust those who remember."))
		local from = at + V(12, 3, 8)
		local card = Fx.card(from, T.accent)
		Sfx.play("dodge", 0.02, 0.8)
		local c0 = os.clock()
		while os.clock() - c0 < 0.55 and not skipped do
			local a = (os.clock() - c0) / 0.55
			card.move(from:Lerp(at, a) + V(0, math.sin(a * math.pi) * 2.5, 0))
			card.body.Rotation = a * 720
			RunService.RenderStepped:Wait()
		end
		card.destroy()
		if skipped then return cleanup() end
		an.hurtFlash = 0.01
		an:play("victory")
		Fx.ring(at, T.accent, 18) Fx.burst(at, T.accent, 30, 18, { life = 0.9 }) Fx.burst(at, Color3.fromRGB(255, 120, 60), 16, 12, { up = true, life = 1 })
		Sfx.play("perfect") Sfx.play("good", 0.02, 0.7)
		tint.Brightness = 0.16
		UI.tween(tint, 0.9, { Saturation = 0.12, Brightness = 0 })
		if not hold(2.5) then return cleanup() end
		hush()
		-- o nome do jogo, batendo como um Parry
		dark.BackgroundTransparency = 0
		cleanup()
		local logo = Logo.new(gui, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), ZIndex = 45 })
		logo.slam()
		Sfx.play("parry") Sfx.play("break_", 0, 0.5)
		line(L("Você é Treinador. Lembre deles.", "You are a Trainer. Remember them."))
		hold(2.2)
		-- o objetivo de vida, dito logo: a escada de patentes (Configs/Renown)
		if Flags.isOn("Renown") then
			line(Text.pick(Renown.Text.promise))
			hold(2.2)
		end
		UI.leave(logo.frame, -40)
		logo.frame:Destroy()
	end

	local started = false
	local function begin()
		if started then return end
		started = true
		-- só abre a cortina com o mapa e o Treinador no lugar
		local t0 = os.clock()
		repeat task.wait(0.1) until (workspace:FindFirstChild("World") and workspace.World:GetAttribute("Built") and root()) or os.clock() - t0 > 12
		task.wait(0.5)
		lp:SetAttribute("Ready", true) -- apaga a tela de carregamento (ReplicatedFirst/Loader)
		task.wait(0.4)
		-- alguma aventura já passou da aula? então é a tela de título
		local back = DataC.slot().tutorialDone or (RunService:IsStudio() and RS:GetAttribute("DevReturning"))
		for _, a in Rules.adventures(DataC.account()) do if a.info and a.info.tutorialDone then back = true end end
		if back then title(st) return end
		top.Visible, bot.Visible = true, true
		local skip = UI.button(g, L("Pular", "Skip"), function() skipped = true end, { Size = UDim2.fromOffset(92, 44), Position = UDim2.new(1, -104, 1, -58), TextSize = 14, ZIndex = 46 })
		film()
		-- as faixas do filme se abrem, cada uma para o seu lado
		for o, by in { [skip] = 90, [bot] = 90, [lore] = 90, [top] = -50 } :: { [any]: number } do UI.leave(o, by) end
		skip:Destroy()
		top.Visible, bot.Visible, lore.Visible = false, false, false
		-- pular o filme não pula a aula: a pessoa diz se já sabe
		if skipped and Flags.isOn("Tutorial") then
			task.spawn(st.fade, 1, 0.25)
			Pages.lesson(g, function(learn: boolean) task.spawn(lesson, st, learn) end)
			return
		end
		lesson(st, true)
	end
	local off
	off = DataC.onChange(function(s)
		if not s or not s.slot then return end
		if not started then task.spawn(begin) end
		if off then off() end
	end)
	-- o save não veio: a tela de carregamento já saiu, então a cortina explica e continua tentando
	task.delay(20, function()
		if not started then line(L("O seu save ainda não chegou. Tentando de novo...", "Your save hasn't arrived yet. Trying again...")) end
	end)
end
return C
