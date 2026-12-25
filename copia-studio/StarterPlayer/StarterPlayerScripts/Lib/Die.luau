--!strict
-- O dado de vinte lados, em pixel: cai, quica, gira trocando de número e para com a cor do resultado.
local RunService = game:GetService("RunService")
local UI = require(script.Parent.UI)
local Pixel = require(script.Parent.Pixel)
local Sfx = require(script.Parent.Sfx)
local T = UI.T
local D = {}
local N = 25 -- lado do desenho em pixels

local grid: { string }? = nil
local function build(): { string }
	if grid then return grid end
	local c, r = (N - 1) / 2, (N - 1) / 2
	local hex, tri = {}, {}
	for i = 0, 5 do local a = math.rad(-90 + i * 60) hex[i + 1] = Vector2.new(math.cos(a), math.sin(a)) * r end
	for i = 0, 2 do local a = math.rad(-90 + i * 120) tri[i + 1] = Vector2.new(math.cos(a), math.sin(a)) * r * 0.62 end
	local lines: { { Vector2 } } = {}
	for i = 1, 6 do table.insert(lines, { hex[i], hex[i % 6 + 1] }) end
	for i = 1, 3 do table.insert(lines, { tri[i], tri[i % 3 + 1] }) end
	for i = 1, 3 do -- cada ponta da face da frente toca três cantos de fora
		local k = (i - 1) * 2
		for _, j in { k, k + 1, k - 1 } do table.insert(lines, { tri[i], hex[j % 6 + 1] }) end
	end
	local function near(p: Vector2, a: Vector2, b: Vector2): number
		local ab = b - a
		local t = math.clamp((p - a):Dot(ab) / ab:Dot(ab), 0, 1)
		return (p - (a + ab * t)).Magnitude
	end
	local function side(p: Vector2, a: Vector2, b: Vector2): number return (b.X - a.X) * (p.Y - a.Y) - (b.Y - a.Y) * (p.X - a.X) end
	local out = {}
	for y = 0, N - 1 do
		local row = {}
		for x = 0, N - 1 do
			local p = Vector2.new(x - c, y - c)
			local inside, front, ch = true, true, "."
			for i = 1, 6 do if side(p, hex[i], hex[i % 6 + 1]) < -r * 0.35 then inside = false end end
			for i = 1, 3 do if side(p, tri[i], tri[i % 3 + 1]) < 0 then front = false end end
			if inside then
				local best = math.huge
				for i, l in lines do best = math.min(best, near(p, l[1], l[2]) + (if i > 6 then 0.25 else -0.25)) end
				if best < 0.55 then ch = "k"
				elseif front then ch = "a"
				elseif p.Y < -r * 0.15 then ch = if p.X < 0 then "b" else "c"
				else ch = if p.X < -r * 0.3 then "c" elseif p.X > r * 0.3 then "e" else "d" end
			end
			table.insert(row, ch)
		end
		table.insert(out, table.concat(row))
	end
	grid = out
	return out
end
local function pal(h: number, s: number): { [string]: Color3 }
	local function v(b: number): Color3 return Color3.fromHSV(h, s, b) end
	return { k = Color3.fromRGB(30, 18, 44), a = v(0.95), b = v(0.82), c = v(0.68), d = v(0.56), e = v(0.46) }
end

-- rola e só volta quando o resultado já foi lido
function D.roll(gui: Instance, roll: number, need: number, ok: boolean, words: { need: string, good: string, bad: string })
	local SZ = 132
	local root = UI.frame(gui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.bg, BackgroundTransparency = 1, ZIndex = 50 })
	UI.tween(root, 0.2, { BackgroundTransparency = 0.45 })
	task.delay(6, function() root:Destroy() end) -- aconteça o que acontecer, a tela não fica escura
	local box = UI.frame(root, { Size = UDim2.fromOffset(SZ, SZ), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, -SZ), BackgroundTransparency = 1, ZIndex = 51 })
	local pop = UI.new("UIScale", box, { Scale = 1 }) :: UIScale
	local body = Pixel.render(build(), pal(0.74, 0.5), box, false)
	local num = UI.label(box, "20", { Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, 4), Font = Enum.Font.Arcade, TextSize = 34, TextColor3 = Color3.fromRGB(44, 26, 64), TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center, ZIndex = 60 })
	local cap = UI.label(root, words.need, { Size = UDim2.new(1, 0, 0, 34), Position = UDim2.new(0, 0, 0.5, 74), TextSize = 22, Font = T.fontBold, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.4, ZIndex = 60 })
	-- a legenda sobe para o lugar dela enquanto o dado cai
	cap.TextTransparency, cap.TextStrokeTransparency = 1, 1
	UI.tween(cap, UI.IN, { TextTransparency = 0, TextStrokeTransparency = 0.4 })
	UI.enter(cap, UDim2.fromOffset(0, 16))
	-- queda com três quiques, e a troca de número vai ficando lenta
	local t0, dur = os.clock(), 1.5
	local nextSwap, bounce = 0, 0
	while os.clock() - t0 < dur do
		local k = (os.clock() - t0) / dur
		local seg = if k < 0.3 then 0 elseif k < 0.62 then 1 elseif k < 0.86 then 2 else 3
		if seg > bounce then bounce = seg Sfx.play("hit", 0.05, 1.5, 0.35) end
		local h = if seg == 0 then (1 - (k / 0.3) ^ 2) * 1.0
			elseif seg == 1 then math.sin((k - 0.3) / 0.32 * math.pi) * 0.3
			elseif seg == 2 then math.sin((k - 0.62) / 0.24 * math.pi) * 0.12 else math.sin((k - 0.86) / 0.14 * math.pi) * 0.03
		box.Position = UDim2.new(0.5 - 0.16 * (1 - k) ^ 2, 0, 0.5 - h * 0.62, -10)
		body.Rotation = (1 - k) ^ 2 * -900
		if k > nextSwap then nextSwap = k + 0.03 + k * 0.09 num.Text = tostring(math.random(1, 20)) Sfx.play("hover", 0.1) end
		RunService.RenderStepped:Wait()
	end
	box.Position = UDim2.new(0.5, 0, 0.5, -10)
	body:Destroy()
	Pixel.render(build(), if ok then pal(0.125, 0.62) else pal(0.985, 0.62), box, false)
	num.Text = tostring(roll)
	pop.Scale = 1.45
	UI.tween(pop, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	Sfx.play(if ok then "good" else "bad")
	cap.Text = if ok then words.good else words.bad
	cap.TextColor3 = if ok then T.good else T.bad
	for i = 1, if ok then 18 else 8 do -- cacos de pixel
		local a = i / (if ok then 18 else 8) * math.pi * 2
		local p = UI.frame(root, { Size = UDim2.fromOffset(8, 8), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, math.cos(a) * 50, 0.5, math.sin(a) * 50 - 10), BackgroundColor3 = if ok then T.accent else T.bad, ZIndex = 50 })
		UI.tween(p, 0.6, { Position = UDim2.new(0.5, math.cos(a) * 170, 0.5, math.sin(a) * 120 - 10), Size = UDim2.fromOffset(2, 2), BackgroundTransparency = 1 })
	end
	task.wait(1.5)
	UI.tween(root, 0.25, { BackgroundTransparency = 1 })
	UI.tween(pop, 0.2, { Scale = 0 })
	UI.tween(cap, 0.2, { TextTransparency = 1, TextStrokeTransparency = 1 })
	task.wait(0.26)
	root:Destroy()
end
return D
