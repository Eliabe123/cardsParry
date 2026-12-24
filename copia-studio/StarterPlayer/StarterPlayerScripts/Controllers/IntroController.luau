--!strict
-- #05 Abertura. Primeira vez: três cenas curtas (o mundo perde a cor, um Eco aparece, a carta devolve a cor), o nome do jogo e
-- a luta guiada (Controllers/Coach). Quem volta cai na tela de título, com o Treinador ao lado da fogueira.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Sfx = require(Lib.Sfx)
local Fx = require(Lib.PixelFx)
local Logo = require(Lib.Logo)
local Animator = require(Lib.SpriteAnimator)
local Net = require(RS.Shared.NetClient)
local Story = require(RS.Shared.Configs.Story)
local Text = require(RS.Shared.Configs.Text)
local W = require(RS.Shared.Configs.World)
local Looks = require(RS.Shared.Configs.Looks)
local DataC = require(script.Parent.DataController)
local WorldCamera = require(script.Parent.WorldCamera)
local T = UI.T
local Talents = require(RS.Shared.Configs.Talents)
local C: any = {}
local lp = Players.LocalPlayer
local V = Vector3.new
local function L(pt: string, en: string): string return if Text.lang == "en" then en else pt end
local function root(): BasePart? return lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart? end

function C.start()
	if RS:GetAttribute("NoIntro") then lp:SetAttribute("Ready", true) return end
	lp:SetAttribute("Cinema", true) -- esconde o botão Menu e os painéis
	local gui = UI.gui("Intro", 50)
	UI.scaleToFit(gui, 820, 400)
	local cam = workspace.CurrentCamera
	local dark = UI.frame(gui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(14, 10, 24), ZIndex = 40 })
	local top = UI.frame(gui, { Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = Color3.new(0, 0, 0), ZIndex = 30 })
	local bot = UI.frame(gui, { Size = UDim2.new(1, 0, 0, 74), Position = UDim2.fromScale(0, 1), AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = Color3.new(0, 0, 0), ZIndex = 30 })
	local lore = UI.label(gui, "", { Size = UDim2.new(1, -240, 0, 74), Position = UDim2.new(0, 120, 1, -74), TextSize = 21, Font = Enum.Font.Merriweather, TextColor3 = Color3.fromRGB(240, 232, 255), TextXAlignment = Enum.TextXAlignment.Center, TextTransparency = 1, ZIndex = 41 })
	local tint = Instance.new("ColorCorrectionEffect") tint.Name = "IntroTint" tint.Parent = Lighting

	-- câmera: sempre de A para B, devagar
	local shot: { a: CFrame, b: CFrame, t0: number, secs: number, fov: number }? = nil
	local function go(a: CFrame, b: CFrame, secs: number, fov: number?) shot = { a = a, b = b, t0 = os.clock(), secs = secs, fov = fov or 44 } end
	local conn: RBXScriptConnection? = RunService.RenderStepped:Connect(function()
		local s = shot
		if not s then return end
		local k = math.clamp((os.clock() - s.t0) / s.secs, 0, 1)
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = s.fov
		cam.CFrame = s.a:Lerp(s.b, k * k * (3 - 2 * k))
	end)
	local function fade(to: number, secs: number) UI.tween(dark, secs, { BackgroundTransparency = to }) task.wait(secs) end
	local over = false
	-- solta tudo; blend = a câmera desliza até o jogador
	local function close(blend: boolean)
		if over then return end
		over = true
		local r = root()
		if blend and r then
			for _, d in gui:GetChildren() do if d:IsA("GuiObject") then d.Visible = false end end
			go(cam.CFrame, WorldCamera.home(r), 0.9, WorldCamera.FOV)
			UI.tween(tint, 0.6, { Saturation = 0, Brightness = 0 })
			task.wait(0.95)
		end
		shot = nil
		if conn then conn:Disconnect() conn = nil end
		tint:Destroy()
		lp:SetAttribute("Cinema", nil)
		if lp:GetAttribute("InBattle") == nil then
			cam.CameraType = Enum.CameraType.Custom
			cam.FieldOfView = WorldCamera.FOV
			if r then task.spawn(WorldCamera.settle, r) end
		end
		for _, d in gui:GetChildren() do if d:IsA("GuiObject") then d:Destroy() end end
	end

	-- o Treinador na fogueira, à direita; o lado esquerdo fica livre para o menu
	local function titleShot(secs: number)
		local r = root()
		local p = if r then r.Position else V(-4, 3, 12)
		go(CFrame.lookAt(p + V(-9, 3.6, 17), p + V(-6, 2.6, 0)), CFrame.lookAt(p + V(-5, 3.2, 16), p + V(-6, 2.4, 0)), secs, 40)
	end

	local function title()
		top.Visible, bot.Visible = false, false
		titleShot(14)
		local shade = UI.frame(gui, { Size = UDim2.fromScale(0.62, 1), BackgroundColor3 = T.bg, ZIndex = 1 })
		UI.new("UIGradient", shade, { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(0.55, 0.45), NumberSequenceKeypoint.new(1, 1) }) })
		local logo = Logo.new(gui, { Position = UDim2.fromOffset(10, 22), ZIndex = 5 })
		local menu = UI.frame(gui, { Size = UDim2.fromOffset(230, 160), Position = UDim2.fromOffset(52, 204), BackgroundTransparency = 1, ZIndex = 5 })
		local sub = UI.frame(gui, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 6 })
		fade(1, 0.5)
		dark.Visible = false
		logo.slam()
		Sfx.play("parry")
		local function back()
			for _, c in sub:GetChildren() do c:Destroy() end
			sub.Visible = false menu.Visible = true logo.frame.Visible = true
			titleShot(14)
		end
		local function open(): ()
			menu.Visible = false logo.frame.Visible = false sub.Visible = true
			UI.button(sub, L("Voltar", "Back"), back, { Size = UDim2.fromOffset(120, 44), Position = UDim2.new(0, 52, 1, -58), TextSize = 16, ZIndex = 7 })
		end
		local function item(i: number, text: string, color: Color3?, cb: () -> ()): TextButton
			local b = UI.button(menu, text, cb, { Size = UDim2.fromOffset(230, 46), Position = UDim2.fromOffset(-30, (i - 1) * 53), TextSize = 20, BackgroundColor3 = color or T.panel2, ZIndex = 6 })
			UI.tween(b, 0.3, { Position = UDim2.fromOffset(0, (i - 1) * 53) }, Enum.EasingStyle.Back)
			return b
		end
		item(1, L("JOGAR", "PLAY"), Color3.fromRGB(150, 84, 34), function()
			Sfx.play("good", 0.02, 0.5)
			close(true)
			local s = DataC.slot()
			if s and s.trainer.past == "" and C.askPast then C.askPast() end
		end):SetAttribute("PadFirst", true)
		item(2, L("Visual", "Look"), nil, function()
			open()
			local r = root()
			if r then go(cam.CFrame, CFrame.lookAt(r.Position + V(-3, 2, 12), r.Position + V(-3.4, 1.4, 0)), 0.6, 40) end
			local rows = UI.frame(sub, { Size = UDim2.fromOffset(300, 220), Position = UDim2.new(0, 52, 0.5, -130), BackgroundTransparency = 1, ZIndex = 7 })
			local labels: { [string]: TextLabel } = {}
			local function refresh()
				local a = DataC.slot().trainer.appearance
				for _, k in Looks.Order do labels[k].Text = ("%s  %d/%d"):format(Text.pick(Looks.Names[k]), math.min(a[k] or 1, Looks.Max[k]), Looks.Max[k]) end
			end
			local function step(k: string, d: number)
				local a = table.clone(DataC.slot().trainer.appearance)
				a[k] = (math.min(a[k] or 1, Looks.Max[k]) - 1 + d) % Looks.Max[k] + 1
				Net.fire("SetAppearance", a)
			end
			for i, k in Looks.Order do
				local y = (i - 1) * 52
				UI.button(rows, "◀", function() step(k, -1) end, { Size = UDim2.fromOffset(48, 44), Position = UDim2.fromOffset(0, y), TextSize = 16, ZIndex = 7 })
				labels[k] = UI.label(rows, "", { Size = UDim2.fromOffset(180, 44), Position = UDim2.fromOffset(54, y), TextSize = 17, Font = T.fontBold, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.5, ZIndex = 7 })
				UI.button(rows, "▶", function() step(k, 1) end, { Size = UDim2.fromOffset(48, 44), Position = UDim2.fromOffset(240, y), TextSize = 16, ZIndex = 7 })
			end
			refresh()
			local stop = DataC.onChange(function() if sub.Visible then pcall(refresh) end end)
			rows.Destroying:Once(stop)
		end)
		item(3, L("Créditos", "Credits"), nil, function()
			open()
			local st = DataC.slot().stats
			local bw = 0 for _ in st.bossWins do bw += 1 end
			local lines = {}
			for _, c in Story.Credits do table.insert(lines, Text.pick(c)) end
			table.insert(lines, "")
			table.insert(lines, L("Seus recordes", "Your records"))
			table.insert(lines, (L("%d vitórias   %d chefes   %d Parrys", "%d wins   %d bosses   %d Parries")):format(st.wins, bw, st.parries))
			UI.label(sub, table.concat(lines, "\n"), { Size = UDim2.fromOffset(330, 220), Position = UDim2.fromOffset(52, 60), TextSize = 16, LineHeight = 1.25, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 7 })
		end)
	end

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
		go(CFrame.lookAt(at + V(11.5, 1.4, 14.5), at + V(0, 1, 0)), CFrame.lookAt(at + V(8.4, 1.5, 11.4), at + V(0, 0.8, 0)), 7.4, 40)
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
		line(L("Você é um Treinador. Proteja-os.", "You are a Trainer. Protect them."))
		hold(2.2)
		logo.frame:Destroy()
	end

	local started = false
	local function begin(slot: any)
		if started then return end
		started = true
		-- só abre a cortina com o mapa e o Treinador no lugar
		local t0 = os.clock()
		repeat task.wait(0.1) until (workspace:FindFirstChild("World") and workspace.World:GetAttribute("Built") and root()) or os.clock() - t0 > 12
		task.wait(0.5)
		lp:SetAttribute("Ready", true) -- apaga a tela de carregamento (ReplicatedFirst/Loader)
		task.wait(0.4)
		if slot.tutorialDone or (RunService:IsStudio() and RS:GetAttribute("DevReturning")) then title() return end
		local skip = UI.button(gui, L("Pular", "Skip"), function() skipped = true end, { Size = UDim2.fromOffset(92, 44), Position = UDim2.new(1, -104, 1, -58), TextSize = 14, ZIndex = 46 })
		film()
		skip:Destroy()
		if skipped then
			Net.fire("TutorialStart", { skip = true })
			dark.Visible = false
			close(true)
			return
		end
		Net.fire("TutorialStart", true)
		-- a cortina só sai quando a luta já está armada
		local w0 = os.clock()
		repeat task.wait(0.05) until lp:GetAttribute("InBattle") ~= nil or os.clock() - w0 > 4
		task.wait(0.35)
		close(false)
	end
	local off
	off = DataC.onChange(function(s)
		if s and s.slot then task.spawn(begin, s.slot) if off then off() end end
	end)

	-- o passado: três versões de você. Só aparece com a pessoa de volta ao mundo, nunca por cima da carta nova
	local asking = false
	local function askPast()
		if asking then return end
		asking = true
		repeat task.wait(0.2) until lp:GetAttribute("InBattle") == nil and lp:GetAttribute("Arena") == nil and lp:GetAttribute("Cinema") == nil
		task.wait(0.7)
		local s = DataC.slot()
		if not s or s.trainer.past ~= "" then asking = false return end
		lp:SetAttribute("Dialog", true)
		local shade = UI.frame(gui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.bg, BackgroundTransparency = 1 })
		UI.tween(shade, 0.25, { BackgroundTransparency = 0.35 })
		UI.label(shade, L("Quem você era antes?", "Who were you before?"), { Size = UDim2.new(1, 0, 0, 34), Position = UDim2.new(0, 0, 0.5, -166), TextSize = 26, Font = T.fontBold, TextXAlignment = Enum.TextXAlignment.Center })
		UI.label(shade, L("Você acordou sem memória. Só isto ficou.", "You woke up with no memory. Only this remained."), { Size = UDim2.new(1, 0, 0, 20), Position = UDim2.new(0, 0, 0.5, -132), TextSize = 15, TextColor3 = T.sub, TextXAlignment = Enum.TextXAlignment.Center })
		local cw, gap = 186, 12
		for i, id in Story.PastOrder do
			local p = Story.Past[id]
			local x = (i - 2) * (cw + gap) - cw / 2
			local b = UI.button(shade, "", function()
				if not shade.Parent then return end
				Net.fire("SetPast", { id = id })
				Sfx.play("good", 0.02, 0.6)
				lp:SetAttribute("Dialog", nil)
				shade:Destroy()
				-- depois da frase do narrador, para os dois não se atropelarem
				task.delay(4, function() UI.toast(L("Bem-vindo à Vila do Lume. Quem tem um ! precisa de você.", "Welcome to Ember Village. Whoever has a ! needs you."), T.good, 6) end)
			end, { Size = UDim2.fromOffset(cw, 256), Position = UDim2.new(0.5, x, 0.5, -60) })
			if i == 1 then b:SetAttribute("PadFirst", true) end
			UI.tween(b, 0.3 + i * 0.06, { Position = UDim2.new(0.5, x, 0.5, -100) }, Enum.EasingStyle.Back)
			local look = table.clone(s.trainer.appearance)
			look.prop = p.prop
			local h = UI.frame(b, { Size = UDim2.fromOffset(112, 112), Position = UDim2.new(0.5, -56, 0, 8), BackgroundTransparency = 1 })
			local an = Animator.new(h, { kind = "trainer", appearance = look }):track()
			h.Destroying:Once(function() an:untrack() end)
			local function line(text: string, y: number, h2: number, props: { [string]: any })
				props.Size = UDim2.new(1, -16, 0, h2) props.Position = UDim2.fromOffset(8, y) props.TextXAlignment = Enum.TextXAlignment.Center
				UI.label(b, text, props)
			end
			line(Text.pick(p), 122, 26, { TextSize = 21, Font = T.fontBold, TextColor3 = T.accent })
			line(Text.pick(p.line), 148, 38, { TextSize = 15 })
			line(L("+2 no dado com ", "+2 on the die with ") .. p.who, 192, 20, { TextSize = 13, Font = T.fontBold, TextColor3 = T.good })
			line(L("Talento: ", "Talent: ") .. Text.pick(Talents.Attributes[p.attr]), 212, 20, { TextSize = 13, Font = T.fontBold, TextColor3 = T.good })
		end
	end
	Net.on("TutorialDone", function() task.spawn(askPast) end)
	C.askPast = askPast
end
return C
