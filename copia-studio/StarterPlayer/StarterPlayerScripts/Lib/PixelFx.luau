--!strict
-- Efeitos da luta em quadradinhos, no mesmo traço dos personagens: estouro, anel, corte, projétil por elemento, poeira e subida.
-- Cada efeito é uma tela pequena presa num ponto do mundo; tudo anda numa grade e some sozinho.
local RunService = game:GetService("RunService")
local F = {}
F.less = false -- "Menos clarão": metade dos quadradinhos

type Bit = { f: Frame, x: number, y: number, vx: number, vy: number, g: number, s: number, t0: number, life: number }
type Fx = { part: BasePart, bb: BillboardGui, t: number, life: number, step: (number, number) -> () }
local live: { Fx } = {}
local conn: RBXScriptConnection? = nil
local GRID = 40

local function snap(v: number): number return math.floor(v * GRID + 0.5) / GRID end
-- BillboardGui com AlwaysOnTop não é desenhado neste jogo: o efeito fica à frente chegando para perto da câmera
local function front(pos: Vector3): Vector3
	local cam = workspace.CurrentCamera
	return if cam then pos - cam.CFrame.LookVector * 3 else pos
end
local function canvas(pos: Vector3, studs: number, life: number, step: (number, number) -> ()): (BillboardGui, Fx)
	pos = front(pos)
	local p = Instance.new("Part")
	p.Name = "PixelFx" p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false p.Transparency = 1 p.Size = Vector3.one * 0.2 p.Position = pos
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(studs, studs) bb.AlwaysOnTop = false bb.LightInfluence = 0 bb.Brightness = 1.3 bb.Adornee = p bb.Parent = p
	p.Parent = workspace
	local fx: Fx = { part = p, bb = bb, t = 0, life = life, step = step }
	table.insert(live, fx)
	if not conn then
		conn = RunService.RenderStepped:Connect(function(dt)
			for i = #live, 1, -1 do
				local e = live[i]
				e.t += dt
				if e.t >= e.life or not e.part.Parent then
					e.part:Destroy()
					table.remove(live, i)
				else e.step(e.t, dt) end
			end
			if #live == 0 and conn then conn:Disconnect() conn = nil end
		end)
	end
	return bb, fx
end
local function dot(parent: Instance, color: Color3, size: number, x: number, y: number, z: number?): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0 f.BackgroundColor3 = color f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Size = UDim2.fromScale(size, size) f.Position = UDim2.fromScale(snap(x), snap(y)) f.ZIndex = z or 1
	f.Parent = parent
	return f
end
local WHITE = Color3.new(1, 1, 1)

-- estouro: voa para todo lado e cai. opt.up = sobe em vez de cair (cura); opt.dir = -1 ou 1 empurra para um lado
function F.burst(pos: Vector3, color: Color3, n: number, studs: number?, opt: { up: boolean?, dir: number?, life: number? }?)
	if F.less then n = math.ceil(n / 2) end
	local o = opt or {} :: any
	local bits: { Bit } = {}
	local life = o.life or 0.6
	local bb = canvas(pos, studs or 12, life, function(t, dt)
		for _, b in bits do
			b.vy += b.g * dt
			b.x += b.vx * dt b.y += b.vy * dt
			b.vx *= math.exp(-2.4 * dt)
			local a = t / b.life
			if a >= 1 then b.f.Visible = false
			else
				local s = b.s * (if a < 0.55 then 1 elseif a < 0.8 then 0.66 else 0.4)
				b.f.Size = UDim2.fromScale(s, s)
				b.f.Position = UDim2.fromScale(snap(b.x), snap(b.y))
			end
		end
	end)
	for i = 1, n do
		local a = i / n * math.pi * 2 + math.random() * 0.5
		local v = 0.45 + math.random() * 0.75
		local s = ({ 0.025, 0.04, 0.055 })[math.random(1, 3)]
		local c = if i % 4 == 0 then WHITE elseif i % 3 == 0 then color:Lerp(WHITE, 0.45) else color
		if o.up then
			local x = 0.5 + (math.random() - 0.5) * 0.4
			table.insert(bits, { f = dot(bb, c, s, x, 0.7), x = x, y = 0.62 + math.random() * 0.15, vx = 0, vy = -0.35 - math.random() * 0.5, g = 0, s = s, t0 = 0, life = life * (0.6 + math.random() * 0.4) })
		else
			table.insert(bits, { f = dot(bb, c, s, 0.5, 0.5), x = 0.5, y = 0.5, vx = math.cos(a) * v + (o.dir or 0) * 0.5, vy = math.sin(a) * v - 0.15, g = 1.7, s = s, t0 = 0, life = life * (0.55 + math.random() * 0.45) })
		end
	end
end

-- anel que abre em degraus
function F.ring(pos: Vector3, color: Color3, studs: number?)
	local n = if F.less then 12 else 22
	local dots: { Frame } = {}
	local bb = canvas(pos, studs or 11, 0.3, function(t)
		local a = t / 0.3
		local r = 0.08 + 0.4 * (1 - (1 - a) ^ 2)
		local s = 0.07 * (1 - a) + 0.012
		for i, f in dots do
			local g = i / n * math.pi * 2
			f.Position = UDim2.fromScale(snap(0.5 + math.cos(g) * r), snap(0.5 + math.sin(g) * r))
			f.Size = UDim2.fromScale(s, s)
		end
	end)
	for i = 1, n do dots[i] = dot(bb, if i % 2 == 0 then color else color:Lerp(WHITE, 0.6), 0.07, 0.5, 0.5) end
end

-- corte em meia-lua, grosso no meio. flip = vem da direita (golpe do inimigo)
function F.slash(pos: Vector3, color: Color3, studs: number?, flip: boolean?)
	local n = 16
	local dots: { { f: Frame, s: number } } = {}
	local bb = canvas(pos, studs or 8, 0.24, function(t)
		local a = t / 0.24
		for i, d in dots do
			local k = i / #dots
			-- a ponta corre na frente e a cauda some atrás
			local on = a * 1.9 >= k and a * 1.9 - 0.95 < k
			d.f.Visible = on
		end
	end)
	for layer = 1, 2 do
		for i = 1, n do
			local k = i / n
			local g = math.rad(-125 + 150 * k)
			local r = 0.36 - (layer - 1) * 0.045
			local s = (0.02 + 0.1 * math.sin(k * math.pi)) * (if layer == 1 then 1 else 0.6)
			local x = 0.42 + math.cos(g) * r * (if flip then -1 else 1) + (if flip then 0.16 else 0)
			local f = dot(bb, if layer == 1 then color else WHITE, s, x, 0.5 + math.sin(g) * r, layer)
			f.Visible = false
			table.insert(dots, { f = f, s = k })
		end
	end
	-- a camada branca corre junto com a colorida
	table.sort(dots, function(p, q) return p.s < q.s end)
end

-- projétil por elemento. Desenho 7 x 5 visto de lado, voando para a direita: # cor, + claro, o branco
local SHAPES: { [string]: { string } } = {
	Fire = { "..##...", ".##+##.", "##++oo#", ".##+##.", "..##..." },
	Water = { ".......", "..###..", "##++oo#", "..###..", "......." },
	Lightning = { "..##...", ".##....", "#+oo+##", "....##.", "...##.." },
	Wind = { ".####..", "#...+#.", "..##+o#", "#...+#.", ".####.." },
	Earth = { "..###..", ".#++##.", "##+o+##", ".##+##.", "..###.." },
	Aim = { ".......", ".......", "##++ooo", ".......", "......." },
}
function F.bolt(from: Vector3, to: Vector3, kind: string, color: Color3, dur: number, onHit: (() -> ())?)
	local shape = SHAPES[kind] or SHAPES.Aim
	local arc = if kind == "Earth" then 4 elseif kind == "Water" then 2 elseif kind == "Aim" then 0 else 0.8
	local fx: Fx
	local trail: { Frame } = {}
	local bb
	to = front(to)
	local from0 = front(from)
	bb, fx = canvas(from, 7, dur, function(t)
		local a = t / dur
		fx.part.Position = from0:Lerp(to, a) + Vector3.new(0, math.sin(a * math.pi) * arc, 0)
		for i, f in trail do
			local k = i / #trail
			f.Position = UDim2.fromScale(snap(0.36 - k * 0.34 * math.min(1, a * 3)), snap(0.5 + math.sin(t * 60 + i * 2.1) * 0.05 * k))
		end
	end)
	local px = 0.052
	for i = 1, if F.less then 3 else 6 do table.insert(trail, dot(bb, color:Lerp(WHITE, 0.2), px * (1.3 - i * 0.13), 0.36, 0.5)) end
	for y, row in shape do
		for x = 1, #row do
			local c = row:sub(x, x)
			if c ~= "." then
				local f = dot(bb, if c == "#" then color elseif c == "+" then color:Lerp(WHITE, 0.5) else WHITE, px * 1.06, 0, 0, 3)
				f.Position = UDim2.fromScale(0.5 + (x - 4) * px, 0.5 + (y - 3) * px)
			end
		end
	end
	if onHit then task.delay(dur, onHit) end
end

-- raios que caem do céu, todos de uma vez (um clarão só): n riscos em zigue-zague que descem até o ponto e afinam
function F.strike(pos: Vector3, color: Color3, n: number, studs: number?)
	local px, rows = 0.026, 19
	local parts: { { f: Frame, row: number, core: boolean } } = {}
	local bb = canvas(pos, studs or 26, 0.32, function(t)
		for _, p in parts do
			p.f.Visible = p.row <= t / 0.06 * rows and (t < 0.17 or (t < 0.25 and p.core) or (t >= 0.25 and p.core and p.row % 2 == 0))
		end
	end)
	for i = 1, n do
		local x = 0.5 + (i - (n + 1) / 2) * 0.09
		local dx = if i % 2 == 0 then 1 else -1
		for row = 0, rows do
			-- vai e volta em pernas de 3 linhas, e termina no alvo
			if row % 3 == 0 then dx = -dx end
			local k = 1 - row / rows
			local at = x * k + 0.5 * (1 - k) + dx * (row % 3 - 1) * px * 0.9
			local y = 0.5 - (rows - row) * px
			table.insert(parts, { f = dot(bb, color, px * 2.1, at, y, 1), row = row, core = false })
			table.insert(parts, { f = dot(bb, WHITE, px * 1.05, at, y, 2), row = row, core = true })
		end
	end
	for _, p in parts do p.f.Visible = false end
end

-- cartinha do Selo: voa girando, e quem chamou decide o resto. move(posição) e destroy()
function F.card(pos: Vector3, color: Color3): any
	local p = Instance.new("Part")
	p.Name = "PixelFx" p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false p.Transparency = 1 p.Size = Vector3.one * 0.2 p.Position = front(pos)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(6, 6) bb.LightInfluence = 0 bb.Brightness = 1.2 bb.Adornee = p bb.Parent = p
	local body = Instance.new("Frame")
	body.AnchorPoint = Vector2.new(0.5, 0.5) body.Position = UDim2.fromScale(0.5, 0.5) body.Size = UDim2.fromScale(0.36, 0.5) body.BackgroundColor3 = Color3.fromRGB(24, 16, 34) body.BorderSizePixel = 0 body.Parent = bb
	local function sub(w: number, h: number, c: Color3, rot: number, z: number)
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5) f.Position = UDim2.fromScale(0.5, 0.5) f.Size = UDim2.fromScale(w, h) f.BackgroundColor3 = c f.BorderSizePixel = 0 f.Rotation = rot f.ZIndex = z f.Parent = body
	end
	sub(0.84, 0.88, Color3.fromRGB(240, 190, 90), 0, 2)
	sub(0.64, 0.72, Color3.fromRGB(58, 40, 96), 0, 3)
	sub(0.42, 0.302, color, 45, 4)
	sub(0.2, 0.144, WHITE, 45, 5)
	p.Parent = workspace
	return {
		body = body, part = p,
		move = function(q: Vector3) p.Position = front(q) end,
		destroy = function() p:Destroy() end,
	}
end

-- Aviso de golpe em volta do inimigo: a forma diz o tipo, e ela se fecha até o impacto. Círculo = golpe comum; quadrado = ele está
-- segurando; losango com pontas = golpe especial. set(posição, 0 a 1, cor?, já?) e destroy()
-- Cada ponto tem um quadrado escuro atrás: branco puro sumia no dente, no osso e na pelagem clara dos Chefes.
local RIM = Color3.fromRGB(12, 9, 20)
function F.tell(kind: string, color: Color3, studs: number): any
	local n = if F.less then 12 else if kind == "special" then 20 else 16
	local p = Instance.new("Part")
	p.Name = "PixelFx" p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false p.Transparency = 1 p.Size = Vector3.one * 0.2
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(studs, studs) bb.LightInfluence = 0 bb.Brightness = 1.4 bb.Adornee = p bb.Parent = p
	local dots: { { f: Frame, rim: Frame, x: number, y: number, big: number } } = {}
	for i = 1, n do
		local a = i / n * math.pi * 2
		local x, y = math.cos(a), math.sin(a)
		local big = 1
		if kind ~= "ring" then
			-- quatro lados iguais, sempre com um ponto em cada canto: é o canto que diz qual é a forma
			local side, t = math.floor((i - 1) / (n / 4)), ((i - 1) % (n / 4)) / (n / 4) * 2 - 1
			if side == 0 then x, y = t, -1 elseif side == 1 then x, y = 1, t elseif side == 2 then x, y = -t, 1 else x, y = -1, -t end
			if kind == "special" then
				x, y = (x - y) * 0.6, (x + y) * 0.6
				if t == -1 then big = 1.6 end -- quatro pontas
			end
		end
		local rim = dot(bb, RIM, 0.04, 0.5, 0.5, 1)
		table.insert(dots, { f = dot(bb, if i % 3 == 0 then color:Lerp(WHITE, 0.55) else color, 0.04, 0.5, 0.5, 2), rim = rim, x = x, y = y, big = big })
	end
	p.Parent = workspace
	local step, was, painted = -1, false, nil :: Color3?
	return {
		part = p,
		-- now = o "já!": os pontos engrossam até se encostar, e a forma pontilhada vira linha cheia. Vale sem som, sem cor e sem clarão
		set = function(pos: Vector3, k: number, tone: Color3?, now: boolean?)
			p.Position = front(pos)
			local s60 = math.floor(math.clamp(k, 0, 1) * 60 + 0.5)
			local fat = now == true
			if s60 ~= step or fat ~= was then -- parado no alto, segurando, não refaz conta nenhuma
				step, was = s60, fat
				local a = s60 / 60
				local r = 0.41 - 0.23 * a
				local s = (0.042 + 0.008 * a) * (if fat then (if F.less then 1.9 else 1.55) else 1) -- com menos pontos, cada um engrossa mais
				local hide = 0.25 * (1 - math.min(1, a * 4))
				for _, d in dots do
					local at = UDim2.fromScale(0.5 + d.x * r, 0.5 + d.y * r)
					d.f.Position, d.rim.Position = at, at
					d.f.Size = UDim2.fromScale(s * d.big, s * d.big)
					d.rim.Size = UDim2.fromScale(s * d.big + 0.024, s * d.big + 0.024)
					d.f.BackgroundTransparency, d.rim.BackgroundTransparency = hide, hide
				end
			end
			if tone and tone ~= painted then
				painted = tone
				for i, d in dots do d.f.BackgroundColor3 = if i % 3 == 0 then tone:Lerp(WHITE, 0.55) else tone end
			end
		end,
		destroy = function() p:Destroy() end,
	}
end

-- poeira no pé de quem arranca
function F.dust(pos: Vector3, dir: number, studs: number?)
	F.burst(pos, Color3.fromRGB(214, 200, 178), 7, studs or 7, { dir = dir, life = 0.4 })
end
function F.clear() for _, e in live do e.part:Destroy() end end
return F
