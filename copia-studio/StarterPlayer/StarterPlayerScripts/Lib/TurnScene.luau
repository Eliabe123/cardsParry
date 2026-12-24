--!strict
-- "Um Treinador sem memória. Um Eco que alguém invocou." A virada da história em três quadros, um por fala.
-- 1: o olho do Forjão, com você refletido. 2: a moldura de carta se fecha em volta de você. 3: suas cartas chegam, em volta do fogo.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UI = require(script.Parent.UI)
local Sfx = require(script.Parent.Sfx)
local Animator = require(script.Parent.SpriteAnimator)
local T = UI.T
local S = {}
local rgb = Color3.fromRGB
local MID = Vector2.new(0.5, 0.5)

export type Scene = { step: (number) -> (), close: () -> () }

function S.new(gui: Instance, appearance: any, deck: { string }, calm: boolean, lang: string): Scene
	local root = UI.frame(gui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(6, 4, 10), BackgroundTransparency = 1, ZIndex = 0, Active = true })
	-- o palco é só a janela entre as faixas pretas (46 em cima, 100 embaixo). Tudo é desenhado para 324 de altura e encolhe junto.
	local stage = UI.frame(root, { Size = UDim2.new(1, 0, 1, -146), Position = UDim2.fromOffset(0, 46), BackgroundTransparency = 1, ClipsDescendants = true })
	local outer = gui:FindFirstChildOfClass("UIScale")
	local k = math.clamp(stage.AbsoluteSize.Y / (if outer then outer.Scale else 1) / 324, 0.5, 2)
	UI.tween(root, 0.4, { BackgroundTransparency = 0 })
	local ans: { any } = {}
	local conns: { RBXScriptConnection } = {}
	local box: Frame? = nil
	local function fresh(color: Color3): Frame
		for _, a in ans do a:untrack() a:destroy() end table.clear(ans)
		for _, c in conns do c:Disconnect() end table.clear(conns)
		if box then box:Destroy() end
		local f = UI.frame(stage, { Size = UDim2.fromScale(1 / k, 1 / k), BackgroundColor3 = color, ClipsDescendants = true })
		UI.new("UIScale", f, { Scale = k })
		box = f
		return f
	end
	local function actor(parent: Instance, spec: any, w: number, pos: UDim2, z: number, mirror: boolean?): (Frame, any)
		local h = UI.frame(parent, { Size = UDim2.fromOffset(w, w), AnchorPoint = MID, Position = pos, BackgroundTransparency = 1, ZIndex = z })
		local a = Animator.new(h, spec, mirror):track()
		table.insert(ans, a)
		return h, a
	end
	local you = { kind = "trainer", appearance = appearance }
	local steps: { () -> () } = {}

	-- 1. o olho: o Chefe gigante no escuro, a câmera entra devagar e o seu reflexo aparece nos olhos dele
	steps[1] = function()
		local f = fresh(rgb(20, 8, 14))
		local cam = UI.frame(f, { Size = UDim2.fromOffset(620, 620), AnchorPoint = Vector2.new(0.5, 0.36), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1 })
		local h = UI.frame(cam, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1 })
		local a = Animator.new(h, { kind = "creature", species = "forjao" }):track()
		table.insert(ans, a)
		-- os olhos ocupam 2 x 3 quadradinhos da grade de 24: o reflexo fica recortado dentro deles
		for _, x in { 8 / 24, 15 / 24 } do
			local eye = UI.frame(cam, { Size = UDim2.fromScale(2 / 24, 3 / 24), AnchorPoint = MID, Position = UDim2.fromScale(x, 8.5 / 24), BackgroundColor3 = rgb(250, 238, 150), ClipsDescendants = true, ZIndex = 4 })
			local face = UI.frame(eye, { Size = UDim2.fromScale(1.7, 1.7), SizeConstraint = Enum.SizeConstraint.RelativeXX, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.08), BackgroundTransparency = 1, ZIndex = 5 })
			local r = Animator.new(face, you):track()
			table.insert(ans, r)
			local veil = UI.frame(eye, { Size = UDim2.fromScale(1.5, 1.5), AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = rgb(250, 214, 120), BackgroundTransparency = 0.62, ZIndex = 9 })
			eye.Visible = false
			task.delay(1, function() if eye.Parent then eye.Visible = true UI.tween(veil, 1.6, { BackgroundTransparency = 0.8 }) end end)
		end
		task.delay(1, function() if f.Parent then Sfx.play("reveal", 0, 0.8, 0.6) end end)
		UI.tween(cam, 4.4, { Size = UDim2.fromOffset(1100, 1100) }, Enum.EasingStyle.Sine)
	end

	-- 2. a carta: quatro traços fecham uma moldura em volta de você, e o nome fica em branco
	steps[2] = function()
		local f = fresh(rgb(24, 16, 44))
		for i = 1, 9 do UI.frame(f, { Size = UDim2.new(1, 0, 0.12, 0), Position = UDim2.fromScale(0, (i - 1) * 0.12), BackgroundColor3 = rgb(24, 16, 44):Lerp(rgb(74, 46, 116), 1 - math.abs(i - 5) / 4.5) }) end
		local W, H = 170, 238
		local c = UI.frame(f, { Size = UDim2.fromOffset(W, H), AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 2 })
		local bg = UI.frame(c, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(44, 30, 72), BackgroundTransparency = 1, ZIndex = 1 })
		local win = UI.frame(c, { Size = UDim2.new(1, -20, 0, 142), Position = UDim2.fromOffset(10, 38), BackgroundColor3 = rgb(150, 128, 196), BackgroundTransparency = 1, ZIndex = 1 })
		local _, a = actor(c, you, 128, UDim2.new(0.5, 0, 0, 112), 4)
		local lines = {
			{ UDim2.fromOffset(0, 5), UDim2.new(1, 5, 0, 5), UDim2.fromOffset(-2, -2), Vector2.zero },
			{ UDim2.fromOffset(5, 0), UDim2.new(0, 5, 1, 5), UDim2.new(1, -2, 0, -2), Vector2.zero },
			{ UDim2.fromOffset(0, 5), UDim2.new(1, 5, 0, 5), UDim2.new(1, 3, 1, -2), Vector2.new(1, 0) },
			{ UDim2.fromOffset(5, 0), UDim2.new(0, 5, 1, 5), UDim2.new(0, -2, 1, 3), Vector2.new(0, 1) },
		}
		task.spawn(function()
			task.wait(0.7)
			for i, l in lines do
				if not c.Parent then return end
				local s = UI.frame(c, { Size = l[1], Position = l[3], AnchorPoint = l[4], BackgroundColor3 = T.accent, ZIndex = 6 })
				UI.tween(s, 0.2, { Size = l[2] })
				Sfx.play("click", 0, 0.9, 0.8 + i * 0.12)
				task.wait(0.2)
			end
			if not c.Parent then return end
			Sfx.play("break_", 0, 0.7, 0.7) Sfx.play("reveal")
			if not calm then a:flash(0.3) end
			UI.tween(bg, 0.25, { BackgroundTransparency = 0 }) UI.tween(win, 0.25, { BackgroundTransparency = 0 })
			UI.label(c, "? ? ?", { Size = UDim2.new(1, 0, 0, 28), Position = UDim2.fromOffset(0, 7), Font = Enum.Font.Arcade, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 6 })
			UI.label(c, if lang == "en" then "Echo  ·  Trainer" else "Eco  ·  Treinador", { Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 188), Font = T.fontBold, TextSize = 14, TextColor3 = T.accent, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 6 })
			UI.label(c, "Sync  ? %", { Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 210), TextSize = 13, TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 6 })
			c.Size = UDim2.fromOffset(W, H)
			for k = 1, 3 do if c.Parent then c.Rotation = if k % 2 == 1 then 2.5 else -2.5 task.wait(0.06) end end
			if c.Parent then c.Rotation = 0 end
		end)
		-- poeira de luz subindo
		local motes = {}
		for i = 1, 22 do motes[i] = { f = UI.frame(f, { Size = UDim2.fromOffset(4, 4), BackgroundColor3 = if i % 3 == 0 then T.accent else rgb(196, 170, 255), BackgroundTransparency = 0.35, ZIndex = 1 }), x = math.random(), y = math.random(), v = 0.03 + math.random() * 0.07 } end
		table.insert(conns, RunService.RenderStepped:Connect(function(dt)
			for i, m in motes do m.y = (m.y - m.v * dt) % 1 m.f.Position = UDim2.new(m.x, math.floor(math.sin(m.y * 20 + i) * 3) * 4, m.y, 0) end
		end))
	end

	-- 3. o bando: noite quente, o fogo no meio e as suas cartas chegando uma a uma
	steps[3] = function()
		local f = fresh(rgb(26, 20, 46))
		for i = 1, 8 do UI.frame(f, { Size = UDim2.new(1, 0, 0.105, 0), Position = UDim2.fromScale(0, (i - 1) * 0.1), BackgroundColor3 = rgb(24, 20, 52):Lerp(rgb(112, 62, 84), (i / 8) ^ 1.6) }) end
		for i = 1, 26 do UI.frame(f, { Size = UDim2.fromOffset(3, 3), Position = UDim2.fromScale(math.random(), 0.02 + math.random() ^ 1.4 * 0.42), BackgroundColor3 = rgb(255, 240, 214), BackgroundTransparency = 0.2 + (i % 4) * 0.18 }) end
		-- lua, morros em degraus e a vila ao longe, com as janelas acesas
		for _, m in { { 34, 22 }, { 26, 30 }, { 22, 34 } } do UI.frame(f, { Size = UDim2.fromOffset(m[1], m[2]), AnchorPoint = MID, Position = UDim2.new(0.76, 0, 0.17, 0), BackgroundColor3 = rgb(255, 238, 200) }) end
		for i = 0, 7 do
			for k = 0, 2 do UI.frame(f, { Size = UDim2.new(0.2 - k * 0.055, 0, 0, 24), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(i / 7 + ((i * 37) % 9 - 4) * 0.008, 0, 0.74, -k * 22 + (i * 53) % 21), BackgroundColor3 = rgb(62, 42, 74):Lerp(rgb(84, 54, 86), k / 2) }) end
		end
		for i, x in { 0.1, 0.16, 0.21, 0.85, 0.91 } do
			UI.frame(f, { Size = UDim2.fromOffset(34, 22), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(x, 0.74), BackgroundColor3 = rgb(44, 32, 56) })
			UI.frame(f, { Size = UDim2.fromOffset(42, 8), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(x, 0, 0.74, -22), BackgroundColor3 = rgb(74, 40, 62) }) UI.frame(f, { Size = UDim2.fromOffset(26, 7), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(x, 0, 0.74, -30), BackgroundColor3 = rgb(74, 40, 62) })
			UI.frame(f, { Size = UDim2.fromOffset(6, 8), Position = UDim2.new(x, (i % 2) * 8 - 10, 0.74, -16), BackgroundColor3 = rgb(255, 206, 110) })
		end
		UI.frame(f, { Size = UDim2.fromScale(1, 0.42), Position = UDim2.fromScale(0, 0.735), BackgroundColor3 = rgb(58, 46, 60), ZIndex = 1 })
		UI.frame(f, { Size = UDim2.fromOffset(720, 22), AnchorPoint = MID, Position = UDim2.new(0.5, 0, 0.89, 0), BackgroundColor3 = rgb(124, 78, 62), ZIndex = 1 })
		UI.frame(f, { Size = UDim2.fromOffset(560, 52), AnchorPoint = MID, Position = UDim2.new(0.5, 0, 0.89, 0), BackgroundColor3 = rgb(124, 78, 62), ZIndex = 1 })
		actor(f, you, 172, UDim2.new(0.5, -108, 0.64, 0), 3)
		-- fogo em colunas, no mesmo traço da praça
		local base = UDim2.new(0.5, 0, 0.92, 0)
		UI.frame(f, { Size = UDim2.fromOffset(92, 12), AnchorPoint = Vector2.new(0.5, 0), Position = base, BackgroundColor3 = rgb(92, 56, 44), ZIndex = 5 })
		local cols = {}
		for i = 1, 7 do
			for k, c in { rgb(214, 66, 34), rgb(255, 146, 48), rgb(255, 226, 140) } do
				table.insert(cols, { f = UI.frame(f, { AnchorPoint = Vector2.new(0, 1), Position = base + UDim2.fromOffset(-38.5 + (i - 1) * 11, 0), BackgroundColor3 = c, ZIndex = 5 + k }), i = i, k = k })
			end
		end
		local shape, t0, last = { 0.3, 0.6, 0.85, 1, 0.8, 0.5, 0.25 }, os.clock(), 0
		table.insert(conns, RunService.RenderStepped:Connect(function()
			local now = os.clock() - t0
			if now - last < 0.09 then return end
			last = now
			for _, c in cols do
				local h = math.max(0, shape[c.i] * (0.8 + 0.14 * math.sin(now * 8 + c.i * 1.9) + 0.1 * math.sin(now * 13.7 + c.i * 3)) * (1.15 - c.k * 0.3) - (if c.k == 3 and (c.i < 3 or c.i > 5) then 1 else 0))
				c.f.Size = UDim2.fromOffset(11, math.floor(h * 9) * 11)
			end
		end))
		local spots = { { 116, 0.71, 128 }, { -236, 0.735, 118 }, { 238, 0.7, 112 }, { 338, 0.76, 104 } }
		for i, sp in deck do
			local q = spots[i]
			if not q then break end
			task.delay(0.35 + i * 0.32, function()
				if not f.Parent then return end
				local h, a = actor(f, { kind = "creature", species = sp }, q[3], UDim2.new(0.5, q[1] + (if q[1] > 0 then 240 else -240), q[2], 0), 3, q[1] > 0)
				a:setBase("walk")
				UI.tween(h, 0.55, { Position = UDim2.new(0.5, q[1], q[2], 0) }, Enum.EasingStyle.Quad)
				task.wait(0.55)
				if not f.Parent then return end
				a:setBase("idle") a:play("victory")
				Sfx.play("good", 0.12, 0.45, 0.9 + i * 0.12)
			end)
		end
	end

	return {
		step = function(i: number) if steps[i] and root.Parent then steps[i]() end end,
		close = function()
			-- o quadro inteiro apaga por cima; só então some
			local black = UI.frame(root, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, ZIndex = 50 })
			UI.tween(black, 0.3, { BackgroundTransparency = 0 })
			task.wait(0.32)
			for _, a in ans do a:untrack() a:destroy() end table.clear(ans)
			for _, c in conns do c:Disconnect() end table.clear(conns)
			if box then box:Destroy() box = nil end
			root.BackgroundColor3 = Color3.new(0, 0, 0)
			root.BackgroundTransparency = 0
			black:Destroy()
			UI.tween(root, 0.35, { BackgroundTransparency = 1 })
			task.delay(0.4, function() root:Destroy() end)
		end,
	}
end
return S
