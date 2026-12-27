--!strict
-- Os Acontecimentos na tela de quem os vive (HappeningService): a Dourada que corre rindo, o cerco, a briga e a estrela que cai.
-- O servidor decide lugar, tempo e prêmio e avisa por "Happening"; aqui estão o aviso (som, Pavio e plaquinha com seta), o desenho e o fim de cada um.
-- O acontecimento dos outros não aparece nem tem botão. Textos e tempos: Configs/Happenings.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Sfx = require(Lib.Sfx)
local Fx = require(Lib.PixelFx)
local Icons = require(Lib.Icons)
local Sense = require(Lib.WorldSense)
local Balloon = require(Lib.Balloon)
local Animator = require(Lib.SpriteAnimator)
require(Lib.WorldPoses)
local H = require(RS.Shared.Configs.Happenings)
local Text = require(RS.Shared.Configs.Text)
local Cards = require(RS.Shared.Configs.Cards)
local Road = require(RS.Shared.Configs.Road)
local Journey = require(RS.Shared.Configs.Journey)
local Net = require(RS.Shared.NetClient)
local Data = require(script.Parent.DataController)
local Interact = require(script.Parent.Interact)
local Hud = require(script.Parent.WorldHud)
local World = require(script.Parent.WorldController)
local Pavio = require(script.Parent.PavioController)
local M = {}
local T = UI.T
local lp = Players.LocalPlayer
local GOLD, STARLIGHT, PINK = Color3.fromRGB(255, 208, 92), Color3.fromRGB(196, 226, 255), Color3.fromRGB(255, 140, 170)
local LATE = 3 -- segundos sem notícia do servidor depois do fim: a plaquinha sai sozinha
local FAR = 60 -- além disso ninguém fala em balão

-- o acontecimento de agora. told = a pessoa já foi avisada (menu, conversa e cena seguram o aviso)
type Cur = { id: string, kind: string, plate: string, pos: Vector3, till: number, land: number, told: boolean, who: string?, body: Instance?, cry: number, act: number, turn: number, shout: number }
local cur: Cur? = nil
type View = { src: BasePart, kind: string, part: Part, an: any, who: string?, going: boolean, done: boolean, glint: number, light: PointLight?, conns: { RBXScriptConnection } }
local views: { [Instance]: View } = {}
local folder: Folder

local function rootPos(): Vector3?
	local r = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return if r then r.Position else nil
end
local function steps(p: Vector3): number
	local me = rootPos()
	return if me then Vector2.new(me.X - p.X, me.Z - p.Z).Magnitude else math.huge
end
-- o som mora no lugar: longe, mais baixo
local function vol(p: Vector3, reach: number): number return math.clamp(1 - steps(p) / reach, 0, 1) end
local function rightward(way: Vector3): boolean
	local cam = workspace.CurrentCamera
	return cam == nil or way:Dot(cam.CFrame.RightVector) >= 0
end
local function toward(a: Vector3, b: Vector3): Vector3
	local d = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	return if d.Magnitude > 0.1 then d.Unit else Vector3.xAxis
end
local function busy(): boolean return Interact.blocked() or lp:GetAttribute("Cinema") ~= nil end
local function whenFree(secs: number, fn: () -> ())
	task.spawn(function()
		local till = os.clock() + secs
		while busy() and os.clock() < till do task.wait(0.25) end
		fn()
	end)
end
local function ghost(name: string, pos: Vector3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false p.Transparency = 1
	p.Size = Vector3.one
	p.Position = pos
	p.Parent = folder
	return p
end
local function glow(part: BasePart, color: Color3, range: number, bright: number): PointLight
	local l = Instance.new("PointLight")
	l.Color = color l.Range = range l.Brightness = bright l.Enabled = not Sense.less() l.Parent = part
	return l
end
local function icon(part: BasePart, name: string, studs: number): BillboardGui
	local bb = Instance.new("BillboardGui")
	bb.Name = "Icon" bb.Size = UDim2.fromScale(studs, studs) bb.LightInfluence = 0 bb.Brightness = 1.4 bb.MaxDistance = 200 bb.Adornee = part
	Icons.put(bb, name, 12, UDim2.new()).Size = UDim2.fromScale(1, 1)
	bb.Parent = part
	return bb
end
local function any(list: { any }): any return list[math.random(1, #list)] end
local function gift(g: any): string
	local out = {}
	if type(g) ~= "table" then return "" end
	if g.gold then table.insert(out, Text.pick(H.Gift.gold):format(g.gold)) end
	if g.seals then table.insert(out, Text.pick(H.Gift.seals):format(g.seals)) end
	if g.mat then table.insert(out, Text.pick(H.Gift.mat):format(g.n or 1, Text.pick(Road.Elements[g.mat]))) end
	return table.concat(out, "  ·  ")
end

-- ===== o prêmio voa até a pessoa: salta para os lados e depois é puxado, um por um, com um tilintar que sobe =====
type Bit = { part: Part, t: number, from: Vector3, out: Vector3, dur: number, n: number }
local flying: { Bit } = {}
local HOP = 0.32 -- segundos do salto antes do puxão
local function fly(from: Vector3, name: string, n: number)
	if Sense.less() then n = math.ceil(n / 2) end
	for i = 1, n do
		local a = i / n * math.pi * 2 + math.random() * 0.6
		local p = ghost("HappeningCoin", from)
		icon(p, name, if n == 1 then 2.2 else 1.25)
		local wide = if n == 1 then 0 else 2.5 + math.random() * 3
		table.insert(flying, { part = p, t = 0, from = from, out = from + Vector3.new(math.cos(a) * wide, 3 + math.random() * 3.5, math.sin(a) * wide), dur = 0.72 + i * 0.05, n = i })
	end
end
local function moveBits(dt: number)
	local me = rootPos()
	for i = #flying, 1, -1 do
		local b = flying[i]
		b.t += dt
		if not me or b.t >= b.dur then
			b.part:Destroy()
			table.remove(flying, i)
			if me then
				Sfx.play("reveal", 0.02, 0.3, 1.35 + math.min(b.n, 14) * 0.06)
				if b.n % 3 == 1 then Fx.burst(me + Vector3.new(0, 1, 0), GOLD, 4, 5, { life = 0.35 }) end
			end
		elseif b.t < HOP then b.part.Position = b.from:Lerp(b.out, 1 - (1 - b.t / HOP) ^ 2)
		else b.part.Position = b.out:Lerp(me + Vector3.new(0, 0.6, 0), ((b.t - HOP) / (b.dur - HOP)) ^ 2) end
	end
end
-- um ícone por Selo e por material, moedas de sobra
local function shower(from: Vector3, g: any)
	if type(g) ~= "table" then return end
	if g.gold then fly(from, "coin", math.clamp(math.floor(g.gold / 4), 4, 14)) end
	if g.seals then fly(from, "seal", 1) end
	if g.mat then fly(from, g.mat, g.n or 1) end
end

-- ===== plaquinha embaixo do painel do objetivo =====
type Plate = { f: Frame, icon: Frame, name: TextLabel, sub: TextLabel, bar: Frame, aim: (Vector3, Vector3) -> (), of: string, up: boolean }
local plate: Plate? = nil
local AWAY = UDim2.fromOffset(-215, 0)
local NAME_W = 126
local function getPlate(): Plate?
	local host, arrow = Hud.below, Hud.arrow
	if plate or not host or not arrow then return plate end
	local f = UI.panel(host, { Name = "HappeningPlate", Size = UDim2.fromOffset(196, 50), BackgroundTransparency = 0.1, Visible = false })
	UI.tint(f, T.accent)
	local _, aim = arrow(f, 28, UDim2.fromOffset(6, 9))
	local name = UI.label(f, "", { Size = UDim2.fromOffset(NAME_W + 2, 18), Position = UDim2.fromOffset(62, 5), Font = T.fontBold, TextSize = 13, TextColor3 = T.accent, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
	name:SetAttribute("TextOwn", true) -- a letra é medida aqui, como a do objetivo
	plate = {
		f = f, name = name, icon = UI.frame(f, { Size = UDim2.fromOffset(15, 15), Position = UDim2.fromOffset(42, 6), BackgroundTransparency = 1 }),
		sub = UI.label(f, "", { Size = UDim2.fromOffset(150, 16), Position = UDim2.fromOffset(42, 24), TextSize = 12, Font = T.fontBold, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd }),
		bar = UI.frame(f, { Name = "Time", Size = UDim2.fromOffset(180, 3), Position = UDim2.fromOffset(8, 42), BackgroundColor3 = T.accent, ZIndex = 3 }), aim = aim, of = "", up = false,
	}
	return plate
end
local function hidePlate()
	local p = plate
	if not p or not p.up then return end
	p.up = false
	UI.show(p.f, false, UDim2.new(), AWAY)
end
local function placeOf(c: Cur): Vector3
	local v = c.body and views[c.body]
	return if v then v.part.Position else c.pos
end
local WHOLE: { [string]: number } = { golden = H.Golden.Seconds, drop = H.Golden.DropSeconds, siege = H.Siege.Seconds, brawl = H.Brawl.Seconds, star = H.Star.Seconds }
local function drawPlate(c: Cur)
	local p = getPlate()
	if not p then return end
	local text = Text.pick(H.Plate[c.plate].name)
	if c.who then text = text:format(Text.pick(Road.Meets[c.who].name)) end
	local key = c.id .. c.plate .. text .. UI.textScale
	if p.of ~= key then
		p.of = key
		p.icon:ClearAllChildren()
		Icons.put(p.icon, H.Plate[c.plate].icon, 15, UDim2.new())
		local px = math.floor(13 * UI.textScale + 0.5)
		while px > 11 and TextService:GetTextSize(text, px, T.fontBold, Vector2.new(4000, 40)).X > NAME_W do px -= 1 end
		p.name.TextSize = px
		p.name.Text = text
	end
	local left, d = math.max(0, c.till - os.clock()), steps(placeOf(c))
	local secs = math.ceil(left)
	p.sub.Text = if d < 9 then Text.pick(H.Here):format(secs) else Text.pick(H.Steps):format(secs, math.floor(d + 0.5))
	p.bar.Size = UDim2.fromOffset(math.floor(180 * math.clamp(left / WHOLE[c.plate], 0, 1)), 3)
	-- acabando: a barra fica vermelha e os segundos piscam, uma vez por segundo
	p.sub.TextColor3 = if left < 8 and math.floor(left * 2) % 2 == 0 then T.bad else T.text
	p.bar.BackgroundColor3 = if left < 8 then T.bad else T.accent
	if not p.up then p.up = true UI.show(p.f, true, UDim2.new(), AWAY) end
end

-- ===== sons de cada um: dá para saber o que é sem olhar =====
local function laugh(p: Vector3, reach: number, n: number)
	local v = vol(p, reach)
	if v <= 0.03 then return end
	for i = 0, n - 1 do task.delay(i * 0.12, function() Sfx.play("cry", 0.03, v, 1.15 + (i % 2) * 0.18 + i * 0.03) end) end
end
local function scream(p: Vector3)
	local v = math.max(0.35, vol(p, 90))
	Sfx.play("grunt", 0.04, v * 1.8, 1.35)
	task.delay(0.22, function() Sfx.play("grunt", 0.04, v * 1.8, 1.6) end)
end

-- ===== a estrela =====
type Star = { at: Vector3, outer: Part, inner: Part, icon: Part, light: PointLight, pop: number }
local star: Star? = nil
local TALL = 150
local function dropStar(slow: number)
	local s = star
	if not s then return end
	star = nil
	for _, p in { s.outer, s.inner } do UI.tween(p, slow, { Size = Vector3.new(0.1, TALL, 0.1), Transparency = 1 }) end
	s.icon:Destroy()
	task.delay(slow + 0.05, function() s.outer:Destroy() s.inner:Destroy() end)
end
-- tremor leve, na medida das Opções. Só com a câmera de andar: numa cena ou na luta quem manda na câmera é outra tela
local function quake(at: Vector3)
	local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid") :: Humanoid?
	local k = (tonumber(Data.settings().shake) or 1) * math.clamp(1 - steps(at) / 130, 0.2, 1)
	if not hum or Sense.less() or k < 0.05 or busy() then return end
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < 0.45 and not busy() do
			local a = 0.42 * k * (1 - (os.clock() - t0) / 0.45)
			hum.CameraOffset = Vector3.new((math.random() - 0.5) * 2 * a, (math.random() - 0.5) * 2 * a, 0)
			RunService.RenderStepped:Wait()
		end
		hum.CameraOffset = Vector3.zero
	end)
end
local function column(at: Vector3, wide: number, tr: number, color: Color3): Part
	local p = ghost("HappeningBeam", at + Vector3.new(0, TALL / 2, 0))
	p.Size = Vector3.new(0.1, TALL, 0.1)
	p.Color = color
	p.Material = Enum.Material.Neon
	UI.tween(p, 0.35, { Size = Vector3.new(wide, TALL, wide), Transparency = tr })
	return p
end
-- caiu: pancada, poeira, tremor e o facho que se vê de longe
local function landed(c: Cur, loud: boolean)
	if star then return end
	local ground = c.pos
	local ic = ghost("HappeningStar", ground + Vector3.new(0, 2.6, 0))
	icon(ic, "star", 3)
	star = { at = ground, outer = column(ground, 5, 0.8, STARLIGHT), inner = column(ground, 1.8, 0.4, Color3.fromRGB(255, 246, 214)), icon = ic, light = glow(ic, STARLIGHT, 26, 2.2), pop = 0 }
	if not loud then return end
	local v = math.max(0.4, vol(ground, 130))
	Sfx.play("break_", 0.05, v, 0.8)
	task.delay(0.08, function() Sfx.play("rumble", 0.05, v, 0.9) end)
	quake(ground)
	Fx.ring(ground + Vector3.new(0, 1, 0), STARLIGHT, 20)
	Fx.burst(ground + Vector3.new(0, 1.5, 0), STARLIGHT, 26, 18, { life = 0.9 })
	Fx.burst(ground + Vector3.new(0, 1, 0), Color3.fromRGB(214, 200, 178), 14, 14, { life = 0.7 })
end
-- o risco passa por cima da cabeça da pessoa (a câmera olha para baixo: no céu alto ninguém veria) com um assobio que desce
local function fall(c: Cur)
	local me = rootPos()
	local secs = c.land - os.clock()
	if not me or secs < 0.5 then landed(c, false) return end
	local way = toward(me, c.pos)
	local from, to = me - way * 34 + Vector3.new(0, 46, 0), c.pos + Vector3.new(0, 1, 0)
	local over = me + way * 8 + Vector3.new(0, 15, 0) -- por aqui ela passa bem à vista
	local p = ghost("HappeningStreak", from)
	p.Size, p.Color, p.Material, p.Transparency = Vector3.new(1.3, 1.3, 7), Color3.fromRGB(255, 250, 226), Enum.Material.Neon, 0
	glow(p, STARLIGHT, 40, 3) -- a luz corre pelo chão junto com ela
	icon(p, "star", 3.4)
	for i = 0, 11 do task.delay(i * secs / 13, function() Sfx.play("reveal", 0.01, 0.32, 1.9 - i * 0.115) end) end
	task.spawn(function()
		local t0, spark = os.clock(), 0
		while cur == c do
			local k = (os.clock() - t0) / secs
			if k >= 1 then break end
			local a = k * k * 0.55 + k * 0.45 -- cai cada vez mais depressa
			local q = from:Lerp(over, a):Lerp(over:Lerp(to, a), a)
			local d = q - p.Position
			if d.Magnitude > 0.05 then p.CFrame = CFrame.lookAt(q, q + d) end
			if os.clock() > spark then spark = os.clock() + 0.08 Fx.burst(q, STARLIGHT, 4, 6, { life = 0.45 }) end
			RunService.RenderStepped:Wait()
		end
		p:Destroy()
		if cur == c then landed(c, true) end
	end)
end
-- respira devagar; perto do fim afina e esfria
local function tendStar(c: Cur)
	local s = star
	if not s then return end
	local now = os.clock()
	local k = math.clamp((c.till - now) / H.Star.Cooling, 0.2, 1)
	local wide = 5 * k * (1 + math.sin(now * 2.2) * 0.08)
	UI.tween(s.outer, 0.3, { Size = Vector3.new(wide, TALL, wide) })
	UI.tween(s.inner, 0.3, { Size = Vector3.new(1.8 * k, TALL, 1.8 * k) })
	if now > s.pop and steps(s.at) < H.Draw then s.pop = now + 0.9 Fx.burst(s.at + Vector3.new(0, 2, 0), STARLIGHT, 5, 8, { up = true, life = 1 }) end
end

-- ===== desenhos: a Dourada, o troco dela e quem está cercado =====
local function detach(src: Instance)
	local v = views[src]
	if not v then return end
	views[src] = nil
	for _, c in v.conns do c:Disconnect() end
	local function off() if v.an then v.an:untrack() end v.part:Destroy() end
	if v.going then task.delay(1.5, off) else off() end -- indo embora: termina a caminhada antes de sumir
end
-- um buraco redondo que abre no chão, engole a Dourada e fecha
local function hole(at: Vector3)
	local d = ghost("HappeningHole", Vector3.new(at.X, at.Y - 1.62, at.Z))
	d.Shape = Enum.PartType.Cylinder
	d.CFrame = CFrame.new(d.Position) * CFrame.Angles(0, 0, math.rad(90))
	d.Color, d.Material, d.Transparency = Color3.fromRGB(34, 22, 40), Enum.Material.SmoothPlastic, 0
	d.Size = Vector3.new(0.12, 0.2, 0.2)
	UI.tween(d, 0.18, { Size = Vector3.new(0.12, 5.4, 5.4) }, Enum.EasingStyle.Back)
	task.delay(1.1, function() UI.tween(d, 0.2, { Size = Vector3.new(0.12, 0.1, 0.1) }) end)
	task.delay(1.4, function() d:Destroy() end)
end
local function shrink(v: View, secs: number)
	local bb = v.part:FindFirstChild("Sprite")
	if bb then UI.tween(bb, secs, { Size = UDim2.fromScale(0, 0) }) end
end
local function attachGolden(v: View)
	local src = v.src
	local species = src:GetAttribute("Species") :: string
	local size = Cards.Species[species].size * 2 -- menor do que as soltas
	local bb, an = Animator.billboard(v.part, { kind = "creature", species = species, gold = true }, size, size * 0.3, true)
	bb.Name = "Sprite"
	bb.Parent = v.part
	v.an = an
	v.light = glow(v.part, GOLD, 16, 2)
	local function face()
		local me = rootPos()
		if me then an:setMirror(not rightward(me - v.part.Position)) end
	end
	local function speak(list: { any }, quiet: boolean)
		if steps(v.part.Position) < FAR and not busy() then Balloon.say(v.part, Text.pick(any(list)), { lift = size * 0.6, pitch = 1.9, color = GOLD, quiet = quiet }) end
	end
	local function on(name: string, fn: () -> ()) table.insert(v.conns, src:GetAttributeChangedSignal(name):Connect(fn)) end
	on("Look", function()
		if v.done then return end
		face()
		an:play("victory")
		laugh(v.part.Position, 80, 3)
		speak(H.Golden.taunt, true)
	end)
	on("Dodge", function()
		Sfx.play("dodge", 0.08, vol(v.part.Position, 60), 1.25)
		Fx.dust(v.part.Position - Vector3.new(0, 1, 0), if math.random() < 0.5 then 1 else -1, 9)
	end)
	on("Caught", function()
		if v.done then return end
		v.done = true
		face()
		an:play("stunned")
		local at = v.part.Position
		Sfx.play("parry", 0.04, 0.6, 1.2)
		Fx.ring(at, GOLD, 14)
		Fx.burst(at + Vector3.new(0, 1, 0), GOLD, 28, 16, { life = 0.8 })
		speak(H.Golden.caught, false)
		task.delay(2.4, function()
			if not v.part.Parent then return end
			an:play("victory")
			Fx.burst(v.part.Position, GOLD, 12, 9, { up = true, life = 0.7 })
			shrink(v, 0.35)
		end)
	end)
	on("Fled", function()
		if v.done then return end
		v.done = true
		face()
		an:play("victory")
		hole(v.part.Position)
		laugh(v.part.Position, 110, 5)
		speak(H.Golden.fled, true)
		task.delay(0.75, function()
			if not v.part.Parent then return end
			Sfx.play("open", 0.05, vol(v.part.Position, 80), 1.3)
			UI.tween(v.part, 0.32, { Position = v.part.Position - Vector3.new(0, 4.5, 0) })
			shrink(v, 0.32)
		end)
	end)
	-- a peça voltou a existir neste aparelho depois do fim: nada a mostrar
	if src:GetAttribute("Caught") or src:GetAttribute("Fled") then v.done = true shrink(v, 0) return end
	face()
	an:play("appear")
	Fx.burst(v.part.Position, GOLD, 16, 10, { life = 0.6 })
end
local function attachDrop(v: View)
	v.part.Position = v.src.Position - Vector3.new(0, 0.9, 0)
	for i, x in { -0.8, 0.8, 0 } do icon(v.part, "coin", 1.4).StudsOffset = Vector3.new(x, if i == 3 then 0.8 else 0, i * 0.05) end
	v.light = glow(v.part, GOLD, 10, 1.4)
	table.insert(v.conns, v.src:GetAttributeChangedSignal("Took"):Connect(function() detach(v.src) end))
end
local function attachFolk(v: View)
	local id = v.src:GetAttribute("Who")
	local meet = if type(id) == "string" then Road.Meets[id] else nil
	if not meet then return end
	v.who = id :: string
	v.part.Position = v.src.Position + Vector3.new(0, 1.3, 0) -- o meio da peça do servidor fica a 1,7 do chão; o do boneco, a 3
	local bb, an = Animator.billboard(v.part, { kind = "trainer", appearance = meet.app }, 6.2, 0.1)
	bb.Name = "Sprite"
	bb.Parent = v.part
	v.an = an
	an:setBase("fear")
	local tag = UI.label(an.holder, Text.pick(meet.name), { Size = UDim2.new(2.4, 0, 0.14, 0), Position = UDim2.new(-0.7, 0, -0.17, 0), TextXAlignment = Enum.TextXAlignment.Center, TextScaled = true, Font = T.fontBold, TextStrokeTransparency = 0.3 })
	UI.new("UITextSizeConstraint", tag, { MaxTextSize = 16 })
end
local function attach(src: Instance)
	if views[src] or not src.Parent or not src:IsA("BasePart") then return end
	if src:GetAttribute("Owner") ~= lp.UserId then
		-- o de outra pessoa: nem desenho nem botão (tirado só nesta tela)
		local pp = src:FindFirstChildOfClass("ProximityPrompt")
		if pp then pp:Destroy() end
		return
	end
	local kind = src:GetAttribute("Kind")
	if kind ~= "golden" and kind ~= "drop" and kind ~= "folk" then return end -- a estrela é desenhada pelo aviso: de longe a peça pode nem existir aqui
	local v: View = { src = src, kind = kind, part = ghost("HappeningView", src.Position), an = nil, who = nil, going = false, done = false, glint = 0, light = nil, conns = {} }
	views[src] = v
	if kind == "golden" then attachGolden(v) elseif kind == "drop" then attachDrop(v) else attachFolk(v) end
	local c = cur
	if c and c.id == src:GetAttribute("Hap") and (c.plate == "drop") == (kind == "drop") then c.body = src end
end

-- quem foi cercado segue viagem: anda para longe da pessoa e some no caminho
local function depart(v: View)
	if v.going or not v.part.Parent then return end
	v.going = true
	v.an:setBase("idle")
	v.an:play("wave")
	task.delay(1, function()
		if not v.part.Parent then return end
		local me, at = rootPos(), v.part.Position
		local away = if me then toward(me, at) else Vector3.xAxis
		v.an:setMirror(not rightward(away))
		v.an:play("walk")
		UI.tween(v.part, 3, { Position = at + away * 13 }, Enum.EasingStyle.Linear)
		task.delay(2.2, function() shrink(v, 0.7) end)
	end)
end
local function folkOf(id: string): View?
	for src, v in views do if v.kind == "folk" and src:GetAttribute("Hap") == id then return v end end
	return nil
end
local function pitchOf(who: string): number local f = Journey.Folk[who] return if f then f.pitch else 1 end
-- o fim do cerco: agradece e dá o presente, ou conta como se virou
local function siegeEnd(id: string, d: any)
	if d.how == "saved" then lp:SetAttribute("HapEnd", os.clock() + 60) end -- a janela de Lembrança espera o agradecimento (o prazo vence sozinho)
	whenFree(50, function()
		local folk = if type(d.who) == "string" then H.Siege.Folk[d.who] else nil
		local won = d.how == "saved"
		if won then task.wait(0.5) end -- a volta da luta assenta antes
		local v = folkOf(id)
		if v and folk and v.an and not v.done then
			v.done = true
			local at = v.part.Position
			v.an:setBase("idle")
			local line = Text.pick(if not won then folk.alone elseif d.again then folk.again else folk.thanks)
			if won then
				v.an:play("victory")
				Fx.burst(at + Vector3.new(0, 2, 0), PINK, 16, 9, { up = true, life = 0.9 })
				Sfx.play("good", 0.03, 0.6)
				shower(at + Vector3.new(0, 1, 0), d.give)
			else
				v.an:play("attack")
				Sfx.play("hit", 0.05, math.max(0.3, vol(at, 90)), 1.2)
				Fx.burst(at + Vector3.new(0, 1, 0), T.text, 12, 9, { life = 0.45 })
			end
			if steps(at) < FAR then Balloon.say(v.part, line, { lift = 3.4, pitch = pitchOf(d.who), hold = 0.6 }) end
			task.delay(Balloon.seconds(line) + 1.4, function() depart(v) end)
		end
		if won then
			lp:SetAttribute("HapEnd", os.clock() + 4.2)
			UI.toast(gift(d.give), T.accent, 4)
			task.delay(6, function() Pavio.say("siege_saved") end)
		end
	end)
end

-- ===== a briga e o cerco se mexem =====
local function foes(id: string): { BasePart }
	local out: { BasePart } = {}
	for _, c in CollectionService:GetTagged("Creature") do if c:IsA("BasePart") and c:GetAttribute("Hap") == id and not c:GetAttribute("Leaving") then table.insert(out, c) end end
	table.sort(out, function(a, b) return ((a:GetAttribute("Side") :: number?) or 0) < ((b:GetAttribute("Side") :: number?) or 0) end)
	return out
end
local function colorOf(c: BasePart): Color3 local sp = Cards.Species[c:GetAttribute("Species") :: string] return if sp then sp.color else T.text end
-- fala de uma, resposta da outra
local function banter(list: { BasePart }, pair: any)
	for i, c in list do
		local line = pair[i]
		if not line then break end
		task.delay((i - 1) * 1.6, function()
			local v = if c.Parent then World.drawn(c) else nil
			if v and steps(v.Position) < FAR and not busy() then Balloon.say(v, Text.pick(line), { lift = 4, pitch = if i == 1 then 1.3 else 0.9, color = colorOf(c) }) end
		end)
	end
end
local function brawl(c: Cur)
	local list = foes(c.id)
	if #list < 2 or steps(c.pos) > H.Draw then return end
	c.turn += 1
	local hitter, other = list[c.turn % 2 + 1], list[(c.turn + 1) % 2 + 1]
	local way = toward(hitter.Position, other.Position)
	local gap = (other.Position - hitter.Position).Magnitude
	World.act(hitter, "attack", rightward(way), way * math.max(0, gap - 3.4), 0.34)
	task.delay(0.13, function()
		if not other.Parent or not hitter.Parent then return end
		World.act(other, "hurt", not rightward(way), way * 1.4, 0.32)
		local mid = hitter.Position:Lerp(other.Position, 0.62)
		Fx.burst(mid + Vector3.new(0, 1, 0), colorOf(hitter), 10, 9, { life = 0.45 })
		Fx.dust(mid - Vector3.new(0, 1, 0), if rightward(way) then 1 else -1, 9)
		Sfx.play("hit", 0.1, vol(mid, 85) * 0.7, if c.turn % 2 == 0 then 1.25 else 0.95)
		if c.turn % 3 == 0 then Sfx.play("cry", 0.1, vol(mid, 85), if c.turn % 2 == 0 then 0.8 else 1.2) end
	end)
	if os.clock() > c.shout and steps(c.pos) < FAR then c.shout = os.clock() + 7 banter(list, any(H.Brawl.shout)) end
end
local function siege(c: Cur)
	local v, list = folkOf(c.id), foes(c.id)
	if not v or not v.an or v.done or steps(c.pos) > H.Draw then return end
	local beast = list[1]
	if beast then
		local way = toward(beast.Position, v.part.Position)
		v.an:setMirror(rightward(way)) -- de frente para a criatura
		World.act(beast, "attack", rightward(way), way * 1.8, 0.4)
		Sfx.play("growl", 0.12, vol(c.pos, 70) * 0.5, 1.5)
		Fx.dust(beast.Position - Vector3.new(0, 1, 0), if rightward(way) then 1 else -1, 7)
	end
	if os.clock() > c.cry and steps(c.pos) < 70 then
		c.cry = os.clock() + H.Siege.Cry
		Balloon.say(v.part, Text.pick(H.Siege.Folk[v.who :: string].help), { lift = 3.4, pitch = pitchOf(v.who :: string) * 1.25, color = T.bad })
	end
end

-- ===== avisos do servidor =====
local function clear()
	cur = nil
	hidePlate()
	dropStar(0.2)
end
-- a pessoa está livre: agora sim o aviso
local function announce(c: Cur)
	c.told = true
	local at = placeOf(c)
	if c.kind == "golden" then
		Sfx.play("reveal", 0.02, 0.7, 1.5)
		laugh(at, 110, 4)
		local v = c.body and views[c.body]
		if v and not v.done and v.an and steps(at) < FAR then
			v.an:play("victory")
			Balloon.say(v.part, Text.pick(any(H.Golden.hello)), { lift = 4, pitch = 1.9, color = GOLD, quiet = true })
		end
	elseif c.kind == "siege" then scream(at)
	elseif c.kind == "brawl" then
		Sfx.play("hit", 0.05, 0.6, 0.9)
		task.delay(0.15, function() Sfx.play("growl", 0.05, 0.5, 1.7) end)
	elseif c.kind == "star" then fall(c) end
	drawPlate(c)
	task.delay(if c.kind == "star" then 2.4 else 1.2, function() if cur == c then Pavio.say(c.kind) end end)
end
local function begin(d: any)
	if type(d.id) ~= "string" or typeof(d.pos) ~= "Vector3" or type(d.kind) ~= "string" or not H.Plate[d.kind] then return end
	clear()
	local now = os.clock()
	local c: Cur = { id = d.id, kind = d.kind, plate = d.kind, pos = d.pos, till = now + (tonumber(d.secs) or 30), land = now + (tonumber(d.fall) or 0), told = false, who = if d.who and Road.Meets[d.who] then d.who else nil, body = nil, cry = 0, act = 0, turn = 0, shout = now + 3 }
	cur = c
	for src, v in views do if v.kind ~= "drop" and src:GetAttribute("Hap") == c.id then c.body = src end end
	-- a peça e o aviso viajam separados: um instante para o desenho existir e a risada sair dele
	task.delay(0.1, function() if cur == c and not c.told and not busy() then announce(c) end end)
end
local function ended(d: any)
	local c = cur
	if not c or c.id ~= d.id then return end
	local how = d.how
	local near = steps(placeOf(c)) < H.Draw
	cur = nil
	hidePlate()
	if how == "caught" then
		shower(placeOf(c) + Vector3.new(0, 1, 0), d.give)
		UI.toast(gift(d.give), T.accent, 4)
		task.delay(1, function() Sfx.play("good", 0.03, 0.5, 1.15) end)
		task.delay(3, function() Pavio.say("golden_got") end)
	elseif how == "drop" then
		shower(placeOf(c), d.give)
		UI.toast(Text.pick(H.Golden.dropped) .. "  " .. gift(d.give), T.accent, 3)
	elseif how == "saved" or how == "lost" or how == "alone" then siegeEnd(c.id, d)
	elseif how == "chosen" then
		local sp = Cards.Species[d.other]
		if sp and d.won then whenFree(50, function() task.wait(1.5) while lp:GetAttribute("Dialog") do task.wait(0.4) end UI.toast(Text.pick(any(H.Brawl.relief)):format(Text.pick(sp.name)), sp.color, 4) end) end
	elseif how == "peace" then
		local list = foes(c.id)
		if near and #list == 2 then
			banter(list, any(H.Brawl.hug))
			for i, f in list do
				local way = toward(f.Position, list[3 - i].Position)
				World.act(f, "victory", rightward(way), way * 1.2, H.Brawl.Hug)
				Fx.burst(f.Position + Vector3.new(0, 3, 0), PINK, 10, 8, { up = true, life = 1 })
			end
			Sfx.play("good", 0.03, vol(c.pos, 90) * 0.5, 1.2)
			task.delay(4, function() Pavio.say("brawl_peace") end)
		end
	elseif how == "took" then
		local at = if star then star.icon.Position else c.pos
		dropStar(0.35)
		fly(at, "star", 1)
		Fx.burst(at, GOLD, 24, 14, { life = 0.8 })
		Fx.ring(at, STARLIGHT, 14)
		Sfx.play("good", 0.03, 0.7, 1.1)
		task.delay(0.35, function() shower(at, d.give) end)
		UI.toast(Text.pick(any(H.Star.took)) .. "\n" .. gift(d.give), T.accent, 5)
		task.delay(3, function() Pavio.say("star_got") end)
	elseif how == "cold" and star and near then
		Fx.burst(c.pos + Vector3.new(0, 2, 0), Color3.fromRGB(150, 146, 160), 14, 9, { up = true, life = 1.1 })
		Sfx.play("close", 0.03, vol(c.pos, 120), 0.6)
		if steps(c.pos) < 45 then UI.toast(Text.pick(H.Star.cold), T.dim, 3) end
		task.delay(1.5, function() Pavio.say("star_cold") end)
		dropStar(0.8)
	else dropStar(0.2) end
end
-- a Dourada sumiu no buraco: a plaquinha passa a apontar o que caiu
local function spilled(d: any)
	local c = cur
	if not c or c.id ~= d.id or typeof(d.pos) ~= "Vector3" then return end
	c.plate, c.pos, c.till, c.body = "drop", d.pos, os.clock() + (tonumber(d.secs) or 10), nil
	for src, v in views do if v.kind == "drop" and src:GetAttribute("Hap") == c.id then c.body = src end end
	task.delay(2.5, function() Pavio.say("golden_lost") end)
end

-- o que a tela mostra agora (testes)
function M.now(): any return cur end
function M.star(): any return star end

function M.start()
	folder = Instance.new("Folder") folder.Name = "HappeningViews" folder.Parent = workspace
	CollectionService:GetInstanceAddedSignal("Happening"):Connect(function(i) task.defer(attach, i) end)
	CollectionService:GetInstanceRemovedSignal("Happening"):Connect(detach)
	for _, i in CollectionService:GetTagged("Happening") do attach(i) end
	Net.on("Happening", function(d)
		if type(d) ~= "table" then return end
		if d.s == "on" then begin(d) elseif d.s == "end" then ended(d) elseif d.s == "drop" then spilled(d) elseif d.s == "off" then clear() end
	end)
	Sense.onLess(function(less)
		for _, v in views do if v.light then v.light.Enabled = not less end end
		if star then star.light.Enabled = not less end
	end)
	task.spawn(function()
		while true do
			task.wait(0.25)
			local c = cur
			if not c then continue end
			local now = os.clock()
			if busy() then
				if lp:GetAttribute("InBattle") then c.till += 0.25 end -- lutando, o relógio dela para, como no servidor
				continue
			end
			if now > c.till + LATE then clear() continue end -- o fim se perdeu na rede: nada fica na tela
			if not c.told then announce(c) continue end -- um menu segurou o aviso
			drawPlate(c)
			if c.kind == "star" then
				if not star and now > c.land + 0.3 then landed(c, false) end
				tendStar(c)
			elseif now > c.act and (c.kind == "brawl" or c.kind == "siege") then
				c.act = now + (if c.kind == "brawl" then H.Brawl.Every else 2.3)
				if c.kind == "brawl" then brawl(c) else siege(c) end
			end
		end
	end)
	RunService.RenderStepped:Connect(function(dt)
		if #flying > 0 then moveBits(dt) end
		local c, p = cur, plate
		if c and p and p.up then
			local me = rootPos()
			if me then p.aim(me, placeOf(c)) end
		end
		if star then star.icon.Position = star.at + Vector3.new(0, 2.6 + math.sin(os.clock() * 2.6) * 0.35, 0) end
		for src, v in views do
			if v.kind ~= "golden" or v.done or not v.an then continue end
			local at = v.part.Position
			local nxt = at:Lerp((src :: BasePart).Position, 1 - math.exp(-12 * dt))
			v.part.Position = nxt
			local vel = Vector3.new(nxt.X - at.X, 0, nxt.Z - at.Z) / math.max(dt, 1e-3)
			if vel.Magnitude > 2 then
				if math.abs(vel.Unit:Dot(workspace.CurrentCamera.CFrame.RightVector)) > 0.2 then v.an:setMirror(not rightward(vel)) end
				v.an.rate = math.clamp(vel.Magnitude / 7, 0.8, 1.9)
				if v.an.pose ~= "walk" then v.an:play("walk") end
			elseif v.an.pose == "walk" then v.an:play("idle") end
			if os.clock() > v.glint and steps(nxt) < H.Draw then
				v.glint = os.clock() + (if Sense.less() then 0.7 else 0.24)
				Fx.burst(nxt, GOLD, 3, 6, { up = true, life = 0.6 })
			end
		end
	end)
end
return M
