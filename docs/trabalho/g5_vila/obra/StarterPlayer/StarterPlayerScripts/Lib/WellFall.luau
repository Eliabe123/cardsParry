--!strict
-- A queda no Poço, na tela inteira: a parede redonda de pedra e os anéis de luz sobem em volta de quem cai, as lembranças perdidas passam,
-- e no fim a água engole tudo e segura a tela até a cortina da luta. Quem abre, dá os passos e fecha é Controllers/WellWorld.
local RS = game:GetService("ReplicatedStorage")
local UI = require(script.Parent.UI)
local Sfx = require(script.Parent.Sfx)
local Animator = require(script.Parent.SpriteAnimator)
local Art = require(script.Parent.WellArt)
local StepArt = require(script.Parent.StepArt)
local Text = require(RS.Shared.Configs.Text)
local W = require(RS.Shared.Configs.Well)
local F = {}
local WHITE = Color3.new(1, 1, 1)
local ROW, RING = 0.26, 0.78 -- altura de uma fileira de pedra e distância entre anéis, em telas
local SLOW, FAST = 0.7, 2.5 -- telas por segundo: no começo e no fim
local TUNE = { 60, 64, 67, 71, 72, 76 } -- cada anel que passa toca uma nota, sempre subindo
type Brick = { f: Frame, bend: number }
type Row = { y: number, list: { Brick }, h: number }
type Who = { hold: Frame, an: any, x: number, y: number, seed: number }
type Bit = { f: Frame, x: number, y: number, v: number }
export type Fall = { gui: ScreenGui, t: number, wet: number?, step: (number) -> (), splash: () -> (), close: () -> () }

-- people = aparências, a de quem joga primeiro. color = a chama que acende os anéis; a água é sempre a do primeiro lugar do poço. less = "menos efeitos"
function F.open(o: { people: { any }, color: Color3, less: boolean }): Fall
	local stage = W.Stages[1]
	local wet = stage.glow
	local gui = UI.gui("WellFall", 80)
	local dark = UI.frame(gui, { Name = "Dark", Size = UDim2.fromScale(1, 1), BackgroundColor3 = stage.dark, BackgroundTransparency = 1, ClipsDescendants = true })
	local pipe = UI.frame(dark, { Name = "Pipe", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false })
	-- a parede: cada coluna é um pedaço da volta do poço. Nas pontas ela está mais perto de quem olha: mais escura e mais curva
	local cols = if o.less then 5 else 9
	local rows: { Row }, rings: { Row } = {}, {}
	local function band(y: number, h: number, shift: number, z: number, paint: (number, number) -> Color3, alpha: number): Row
		local list = {}
		for c = if shift > 0 then -1 else 0, cols - 1 do
			local a0, a1 = (-0.5 + (c + shift) / cols) * math.pi, (-0.5 + (c + 1 + shift) / cols) * math.pi
			a0, a1 = math.clamp(a0, -math.pi / 2, math.pi / 2), math.clamp(a1, -math.pi / 2, math.pi / 2)
			local x0, x1 = 0.5 + math.sin(a0) * 0.56, 0.5 + math.sin(a1) * 0.56
			local mid = math.cos((a0 + a1) / 2)
			local f = UI.frame(pipe, { Size = UDim2.new(x1 - x0, -3, h, -3), Position = UDim2.fromScale(x0, 2), BackgroundColor3 = paint(c, mid), BackgroundTransparency = alpha, ZIndex = z })
			table.insert(list, { f = f, bend = (1 - mid) * 0.75 })
		end
		return { y = y, list = list, h = h }
	end
	for r = 0, 5 do
		rows[r + 1] = band(r * ROW, ROW, if r % 2 == 0 then 0 else 0.5, 1, function(c, mid)
			local tone = (r * 7 + c * 5) % 4 * 0.05
			return stage.dark:Lerp(stage.stone, math.clamp(mid * 0.85 + tone, 0.05, 1))
		end, 0)
	end
	for r = 0, 2 do rings[r + 1] = band(0.9 + r * RING, 0.035, 0, 3, function(_, mid) return stage.dark:Lerp(o.color:Lerp(WHITE, 0.25), 0.35 + mid * 0.65) end, 0.05) end
	-- o fundo brilha cada vez mais
	local glow = UI.frame(pipe, { Name = "Glow", Size = UDim2.fromScale(1, 0.6), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), BackgroundColor3 = wet, BackgroundTransparency = 0.2, ZIndex = 2 })
	local fade = UI.new("UIGradient", glow, { Rotation = 90, Transparency = NumberSequence.new(1, 0.45) })
	local things: { { f: Frame, y: number, x: number, turn: number, said: boolean } } = {}
	for i, name in Art.Memories do
		if o.less and i > 3 then break end
		local x = ({ 0.2, 0.8, 0.3, 0.7, 0.16 })[i]
		things[i] = { f = Art.pic(pipe, name, UDim2.fromScale(0.2, 0.2), UDim2.fromScale(x, 2), 4), y = 0.72 + (i - 1) * 0.34, x = x, turn = if i % 2 == 0 then 60 else -75, said = false }
		UI.new("UIAspectRatioConstraint", things[i].f, { AspectRatio = 1, DominantAxis = Enum.DominantAxis.Height })
	end
	local streaks: { Bit } = {}
	if not o.less then for i = 1, 8 do streaks[i] = { f = UI.frame(pipe, { Size = UDim2.new(0, 3, 0.14, 0), Position = UDim2.fromScale(0.5, 2), BackgroundColor3 = WHITE, BackgroundTransparency = 0.72, ZIndex = 3 }), x = (i * 0.381) % 1, y = i / 8, v = 1.4 + i % 3 * 0.35 } end end
	-- quem cai
	local who: { Who } = {}
	for i, app in o.people do
		if i > 4 then break end
		local big = if i == 1 then 0.4 else 0.28
		local hold = UI.frame(dark, { Name = "Faller" .. i, Size = UDim2.fromScale(big, big), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, -0.4), BackgroundTransparency = 1, ZIndex = if i == 1 then 7 else 5 })
		UI.new("UIAspectRatioConstraint", hold, { AspectRatio = 1, DominantAxis = Enum.DominantAxis.Height })
		local an = Animator.new(hold, { kind = "trainer", appearance = app })
		an:track()
		an.rate = 1.6
		an:play("walk") -- as pernas ainda correm no ar
		who[i] = { hold = hold, an = an, x = ({ 0.5, 0.26, 0.74, 0.36 })[i], y = ({ 0.48, 0.36, 0.42, 0.72 })[i], seed = i * 1.9 }
	end
	-- a água do fundo: um tapete com a crista em degraus
	local water = UI.frame(dark, { Name = "Water", Size = UDim2.fromScale(1, 1.3), Position = UDim2.fromScale(0, 1.25), BackgroundColor3 = wet:Lerp(stage.dark, 0.62), ZIndex = 8 })
	for i = 0, 15 do UI.frame(water, { Size = UDim2.fromScale(1 / 16 + 0.004, 0.03 + (i * 5 % 4) * 0.022), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(i / 16, 0.005), BackgroundColor3 = if i % 3 == 0 then WHITE:Lerp(wet, 0.25) else wet, ZIndex = 8 }) end
	local foam: { Bit } = {}
	local hint = UI.label(dark, if Text.lang == "en" then "Tap to skip" else "Toque para pular", { Name = "Hint", Size = UDim2.fromOffset(220, 24), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 8), TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right, TextWrapped = false, TextStrokeTransparency = 0.5, ZIndex = 12 })

	local self: Fall = { gui = gui, t = 0, wet = nil, step = nil :: any, splash = nil :: any, close = nil :: any }
	local gone, tuned = 0, 0
	local function put(r: Row, y: number)
		for _, b in r.list do
			local s = 1 + b.bend -- perto dos lados tudo se afasta do meio da tela mais depressa
			local p, z = b.f.Position, b.f.Size
			b.f.Position = UDim2.fromScale(p.X.Scale, 0.5 + (y - 0.5) * s)
			b.f.Size = UDim2.new(z.X.Scale, z.X.Offset, r.h * s, z.Y.Offset)
		end
	end
	function self.splash()
		if self.wet then return end
		self.wet = self.t
		hint.Visible = false
		Sfx.play("splash", 0.03, 1.1) Sfx.play("bloop", 0.03, 0.8, 0.8)
		water.Position = UDim2.fromScale(0, math.min(water.Position.Y.Scale, 1.05))
		UI.tween(water, 0.26, { Position = UDim2.fromScale(0, -0.14) })
		for i = 1, if o.less then 6 else 16 do
			local s = 0.012 + (i % 3) * 0.008
			local f = UI.frame(dark, { Name = "Foam", Size = UDim2.fromScale(s, s), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 1.2), BackgroundColor3 = if i % 2 == 0 then WHITE else wet:Lerp(WHITE, 0.4), ZIndex = 10 })
			UI.new("UIAspectRatioConstraint", f, { AspectRatio = 1, DominantAxis = Enum.DominantAxis.Height })
			foam[i] = { f = f, x = 0.5 + ((i * 0.618) % 1 - 0.5) * 0.7, y = 0.55 + (i * 0.37 % 1) * 0.6, v = 0.35 + (i * 0.53 % 1) * 0.5 }
		end
		for _, w in who do w.an:play("fear") end
	end
	function self.step(dt)
		self.t += dt
		local t = self.t
		dark.BackgroundTransparency = math.clamp(1 - t / 0.12, 0, 1)
		if t >= 0.12 and not pipe.Visible then pipe.Visible = true Sfx.play("open", 0.03, 0.9, 0.6) end
		local k = math.clamp(t / math.max(0.5, W.Fall - 0.6), 0, 1)
		if not self.wet then gone += dt * (SLOW + (FAST - SLOW) * k * k) end
		for i, r in rows do put(r, (r.y - gone) % (#rows * ROW) - ROW) end
		for _, r in rings do
			local y = r.y - gone
			while y < -0.5 do y += #rings * RING end
			put(r, y)
		end
		local pass = math.floor((gone - 0.4) / RING + 1)
		if pass > tuned and not self.wet then tuned = pass Sfx.play("note", 0, 0.3, StepArt.tone(TUNE[math.min(pass, #TUNE)])) Sfx.play("dodge", 0.05, 0.3, 0.7 + pass * 0.08) end
		glow.BackgroundTransparency = 0.75 - k * 0.6
		fade.Rotation = 90
		for i, q in things do
			local y = q.y - gone * 1.12 + 0.35
			q.f.Position = UDim2.fromScale(q.x + math.sin(t * 2.2 + i) * 0.02, y)
			q.f.Rotation = t * q.turn
			if not q.said and y < 0.75 then q.said = true if i % 2 == 1 then Sfx.play("page", 0.05, 0.8, 0.8 + i * 0.08) end end
		end
		for _, s in streaks do s.y = (s.y - dt * s.v * (0.6 + k * 2.4)) % 1.3 s.f.Position = UDim2.fromScale(s.x, s.y - 0.15) end
		for i, w in who do
			local inWell = math.clamp((t - 0.1) / 0.35, 0, 1)
			local y = -0.35 + (w.y + 0.35) * (1 - (1 - inWell) ^ 2)
			if t > 0.55 + i * 0.05 and not self.wet and w.an.pose == "walk" then w.an:play("fear") end -- olhou para baixo
			-- primeiro balança, depois dá cambalhota. Na água, boia devagar
			if self.wet then
				w.hold.Position = UDim2.fromScale(w.x + math.sin(t * 1.4 + w.seed) * 0.015, w.y + math.min(0.1, (t - self.wet) * 0.12))
				w.hold.Rotation *= math.exp(-5 * dt)
			else
				w.hold.Position = UDim2.fromScale(w.x + math.sin(t * 5 + w.seed) * 0.018, y + math.sin(t * 9 + w.seed) * 0.012)
				w.hold.Rotation = math.sin(t * 6 + w.seed) * 12 + math.max(0, t - 0.6) ^ 2 * (if i % 2 == 0 then -230 else 230)
			end
		end
		for _, b in foam do
			b.y -= dt * b.v
			if b.y < -0.05 then b.y = 1.05 b.v = 0.12 + b.v * 0.4 end -- depois do susto, só bolhas subindo
			b.f.Position = UDim2.fromScale(math.floor((b.x + math.sin(t * 3 + b.x * 9) * 0.012) * 90) / 90, math.floor(b.y * 60) / 60)
		end
	end
	function self.close()
		for _, w in who do w.an:untrack() end
		table.clear(who)
		gui:Destroy()
	end
	return self
end
return F
