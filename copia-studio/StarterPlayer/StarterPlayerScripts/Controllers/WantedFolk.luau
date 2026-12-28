--!strict
-- Os Procurados no mapa: cada um tem o papelzinho em cima, o nome dourado e um jeito de esperar que já conta a piada sem texto.
-- O WorldController pula estas criaturas (atributo Wanted). Lugar e luta são do servidor (WantedService); as falas, de Configs/WantedBoard.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Sfx = require(Lib.Sfx)
local Fx = require(Lib.PixelFx)
local Icons = require(Lib.Icons)
local Pixel = require(Lib.Pixel)
local Gen = require(Lib.SpriteGen)
local Sense = require(Lib.WorldSense)
local Balloon = require(Lib.Balloon)
local Paper = require(Lib.WantedPaper)
local Animator = require(Lib.SpriteAnimator)
require(Lib.WorldPoses)
local W = require(RS.Shared.Configs.Wanted)
local B = require(RS.Shared.Configs.WantedBoard)
local Text = require(RS.Shared.Configs.Text)
local Data = require(script.Parent.DataController)
local Interact = require(script.Parent.Interact)
local F = {}
local lp = Players.LocalPlayer
local GOLD, WATER = Color3.fromRGB(255, 208, 92), Color3.fromRGB(150, 206, 232)
local FAR, TALK, AGAIN = 95, 10, 14 -- passos: além de FAR nada se mexe; fala a TALK; volta a falar quem foi além de AGAIN
local DARK_IN, DARK_OUT = 11, 14 -- o escuro acende e apaga
local FEET = 1.7 -- a peça da criatura fica a esta altura do chão (LIFT do WorldSpawns)
local TURN_IN, TURN_OUT = 8, 11 -- "Você?" vira para olhar

type Side = { part: Part, an: any, bb: BillboardGui, tag: Frame, label: TextLabel, said: boolean, line: number }
type View = { src: BasePart, id: string, base: Vector3, me: Side, extra: { Instance }, twin: Side?, other: BillboardGui?, zzz: TextLabel?, clock: BillboardGui?, light: PointLight?, hidden: boolean?, leaving: boolean,
	beat: number, at: number, dir: number, lit: boolean, queue: { { at: number, pose: string } }, push: number, conns: { RBXScriptConnection } }
local views: { [BasePart]: View } = {}
local folder: Folder

local function rootPart(): BasePart? return lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart? end
local function flat(a: Vector3, b: Vector3): number return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude end
local function busy(): boolean return Interact.blocked() or lp:GetAttribute("Cinema") ~= nil or lp:GetAttribute("Telling") ~= nil end
local function bit(name: string, cf: CFrame, size: Vector3, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic p.Size = size p.Color = color p.CFrame = cf p.Parent = folder
	return p
end

-- o desenho com nome dourado e o papelzinho de procurado em cima
local function side(id: string, pos: Vector3, size: number): Side
	local w = W.Posters[id]
	local part = bit("WantedView", CFrame.new(pos), Vector3.one, GOLD)
	part.Transparency = 1 part.Position = pos
	local s = Data.slot()
	local spec: any = if id == "voce" then { kind = "trainer", appearance = s and s.trainer.appearance or {} } else { kind = "creature", species = w.species }
	local bb, an = Animator.billboard(part, spec, size, size * 0.3, id ~= "voce")
	bb.Parent = part
	local label = UI.label(an.holder, Text.pick(w.name), { Name = "WantedName", Size = UDim2.new(1.9, 0, 0.2, 0), Position = UDim2.new(-0.45, 0, -0.28, 0), TextXAlignment = Enum.TextXAlignment.Center, TextScaled = true, Font = UI.T.fontBold, TextColor3 = GOLD, TextStrokeTransparency = 0.25, Visible = false })
	UI.new("UITextSizeConstraint", label, { MaxTextSize = 17 })
	local tag = UI.frame(an.holder, { Name = "WantedTag", Size = UDim2.fromScale(0.24, 0.3), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, -0.3), Rotation = -5, BackgroundColor3 = Paper.CREAM, ZIndex = 4 })
	UI.stroke(tag, Paper.INK, 1.5)
	UI.frame(tag, { Size = UDim2.fromScale(0.78, 0.16), Position = UDim2.fromScale(0.11, 0.09), BackgroundColor3 = Paper.RED, ZIndex = 5 })
	UI.frame(tag, { Size = UDim2.fromScale(0.5, 0.36), Position = UDim2.fromScale(0.25, 0.34), BackgroundColor3 = Paper.INK, ZIndex = 5 })
	UI.frame(tag, { Size = UDim2.fromScale(0.72, 0.07), Position = UDim2.fromScale(0.14, 0.8), BackgroundColor3 = Paper.FADE, ZIndex = 5 })
	return { part = part, an = an, bb = bb, tag = tag, label = label, said = false, line = 0 }
end
local function plain(part: BasePart, studs: number, up: number): BillboardGui
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(studs, studs) bb.StudsOffset = Vector3.new(0, up, 0) bb.LightInfluence = 0 bb.MaxDistance = 160 bb.Adornee = part bb.Parent = part
	return bb
end

-- "Você?" de costas: o próprio desenho da pessoa, com o rosto coberto de cabelo
local function back(app: any): (Pixel.Grid, { [string]: Color3 })
	local spec: any = { kind = "trainer", appearance = app or {} }
	local out = {}
	for y, row in Gen.grid(spec, "stand", "open", 1) do
		if y <= 14 then row = row:gsub("[abcdKWPR]", function(ch) return if ch == "a" then "f" elseif ch == "d" or ch == "c" then "h" else "g" end) end
		out[y] = row
	end
	return out, Gen.palette(spec)
end

-- ===== o cenário de cada um =====
local dress: { [string]: (View) -> () } = {
	brasao = function(v)
		local stone = Color3.fromRGB(122, 118, 130)
		local g = v.base
		for i, e in { { 5.2, 1.3, 4.2, 0.65, 0.1 }, { 4, 1.2, 3.2, 1.85, -0.2 }, { 2.9, 0.9, 2.3, 2.85, 0.15 } } do
			table.insert(v.extra, bit("WantedRock", CFrame.new(g.X, g.Y - FEET + e[4], g.Z - 0.4) * CFrame.Angles(0, e[5], 0), Vector3.new(e[1], e[2], e[3]), stone:Lerp(Color3.new(1, 1, 1), (i - 1) * 0.08)))
		end
		v.me.part.Position = g + Vector3.new(0, 2.6, 0)
		v.me.an:setBase("victory")
	end,
	gemeas = function(v)
		v.twin = side("gemeas", Vector3.new(W.Twin.X, v.base.Y, W.Twin.Z), (v.src:GetAttribute("Size") :: number?) or 6)
		v.me.an:setMirror(false) -- uma de frente para a outra
	end,
	dorminhoco = function(v)
		v.me.an:setBase("sleep")
		v.zzz = UI.label(v.me.an.holder, "z", { Size = UDim2.fromScale(0.5, 0.18), Position = UDim2.fromScale(0.68, 0), TextScaled = true, Font = UI.T.fontBold, TextStrokeTransparency = 0.4, TextColor3 = Color3.fromRGB(210, 220, 255) })
	end,
	atrasado = function(v)
		local bb = plain(v.me.part, 1.7, 1)
		bb.StudsOffset = Vector3.new(2.6, 3.2, 0)
		bb.Name = "WantedClock"
		Icons.put(bb, "clock", 12, UDim2.new()).Size = UDim2.fromScale(1, 1)
		v.clock = bb
	end,
	escuro = function(v)
		local bb = plain(v.me.part, 3, 1.4)
		bb.Name = "WantedEyes"
		for _, x in { 0.2, 0.62 } do
			local e = UI.frame(bb, { Name = "Eye", Size = UDim2.fromScale(0.18, 0.24), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(x, 0.5), BackgroundColor3 = Color3.fromRGB(255, 244, 170) })
			UI.frame(e, { Size = UDim2.fromScale(0.45, 0.5), Position = UDim2.fromScale(0.3, 0.28), BackgroundColor3 = Color3.fromRGB(30, 20, 40), ZIndex = 2 })
		end
		v.other = bb
		v.me.bb.Enabled = false
		local l = Instance.new("PointLight") l.Color = GOLD l.Range = 16 l.Brightness = 1.4 l.Enabled = false l.Parent = v.me.part
		v.light = l
	end,
	chumbo = function(v)
		-- o buraco: uma pena deitada, haste e cinco pares de barbas, com a borda de terra revirada
		local g, soil = Vector3.new(v.base.X, v.base.Y - FEET, v.base.Z), Color3.fromRGB(96, 70, 50)
		local function rows(pad: number, y: number, color: Color3)
			table.insert(v.extra, bit("WantedHole", CFrame.new(g.X, g.Y + y, g.Z) * CFrame.Angles(0, 0.5, 0), Vector3.new(9.4 + pad, 0.06, 0.7 + pad), color))
			for i, len in { 2.6, 3.9, 4.6, 4.1, 2.7 } do
				table.insert(v.extra, bit("WantedHole", CFrame.new(g.X, g.Y + y + 0.01, g.Z) * CFrame.Angles(0, 0.5, 0) * CFrame.new(-2.2 + (i - 1) * 1.25, 0, 0) * CFrame.Angles(0, 0.35, 0), Vector3.new(1.3 + pad, 0.06, len + pad), color))
			end
		end
		rows(0.7, 0.03, soil) rows(0, 0.08, Color3.fromRGB(26, 18, 24))
		v.base -= Vector3.new(0, 1.3, 0)
		v.me.part.Position = v.base
	end,
	espelho = function(v)
		for _, x in { -4.2, 4.2 } do
			for i, e in { { 4.6, WATER:Lerp(Color3.new(1, 1, 1), 0.45), 0.03 }, { 4, WATER, 0.07 } } do
				local p = bit("WantedPuddle", CFrame.new(v.base.X + x, v.base.Y - FEET + e[3] :: number, v.base.Z + 0.6) * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(0.06, e[1] :: number, (e[1] :: number) * 0.86), e[2] :: Color3)
				p.Shape = Enum.PartType.Cylinder
				if i == 2 then p.Transparency = 0.25 p.Reflectance = 0.25 end
				table.insert(v.extra, p)
			end
		end
	end,
	voce = function(v)
		local s = Data.slot()
		local grid, pal = back(s and s.trainer.appearance)
		local size = v.me.an.size
		local bb = plain(v.me.part, size * 2.4, size * 0.3) -- folga: o nome e o papel ficam acima da cabeça
		bb.Name = "WantedBack"
		local hold = UI.frame(bb, { Size = UDim2.fromScale(1 / 2.4, 1 / 2.4), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1 })
		Pixel.render(grid, pal, hold)
		v.me.tag:Clone().Parent = hold
		local name = v.me.label:Clone()
		name.Visible = true
		name.Parent = hold
		v.other = bb
		v.me.bb.Enabled = false
	end,
}

local function say(s: Side, key: string, pitch: number?)
	local list = B.Say[key]
	s.line = s.line % #list + 1
	Balloon.say(s.part, Text.pick(list[s.line]), { lift = 4.6, color = GOLD, pitch = pitch })
end
local VOICE = { brasao = 0.8, gemeas = 1.5, dorminhoco = 0.55, atrasado = 1.7, escuro = 1.25, chumbo = 0.6, espelho = 1.1, voce = 1 }

-- ===== o que cada um faz parado. d = passos até a pessoa =====
local live: { [string]: (View, number, number, BasePart, number) -> () } = {
	brasao = function(v, now)
		if now < v.beat then return end
		v.beat = now + 3.4
		v.me.an:setMirror(math.random() < 0.5) -- cada pose para uma plateia
		if not Sense.less() then Fx.burst(v.me.part.Position + Vector3.new(0, 2, 0), GOLD, 4, 6, { up = true, life = 0.6 }) end
	end,
	-- a da outra beira faz tudo igual, um tiquinho depois
	gemeas = function(v, now, _, me)
		local t = v.twin :: Side
		if now >= v.beat then
			v.beat = now + 2.2 + math.random() * 1.2
			local pose = ({ "look", "talk", "victory", "dodge" })[math.random(1, 4)]
			v.me.an:play("idle") v.me.an:play(pose)
			table.insert(v.queue, { at = now + 0.45, pose = pose })
			if pose == "talk" or pose == "victory" then table.insert(v.queue, { at = now + 1.6, pose = "idle" }) v.push = now + 1.15 end
		end
		if v.push > 0 and now >= v.push then v.push = 0 v.me.an:play("idle") end
		local q = v.queue[1]
		if q and now >= q.at then table.remove(v.queue, 1) t.an:play("idle") if q.pose ~= "idle" then t.an:play(q.pose) end end
		local far = flat(me.Position, t.part.Position)
		t.label.Visible = far < 60 and lp:GetAttribute("Naming") == nil
		if far > AGAIN then t.said = false elseif far < TALK and not t.said and not busy() then t.said = true say(t, "twin", 1.6) end
	end,
	dorminhoco = function(v, now, _, _, d)
		local z = v.zzz :: TextLabel
		z.Text = ({ "z", "z z", "z z z" })[math.floor(now / 0.7) % 3 + 1]
		if now < v.beat then return end
		v.beat = now + 3.6
		if not busy() then Sfx.play("growl", 0.05, 0.4 * math.clamp(1 - d / 70, 0, 1), 0.7) end -- o ronco se ouve antes de se ver
	end,
	atrasado = function(v, now, dt)
		local an = v.me.an
		if now < v.at then return end -- parado, olhando o relógio
		local x = v.me.part.Position.X - v.base.X + v.dir * 5.2 * dt
		if math.abs(x) >= 3.6 then
			x, v.dir, v.at = math.clamp(x, -3.6, 3.6), -v.dir, now + 0.9
			an:play("idle") an:play("look")
			if v.clock then v.clock.Size = UDim2.fromScale(2.5, 2.5) UI.tween(v.clock, 0.3, { Size = UDim2.fromScale(1.7, 1.7) }) end
			Sfx.play("talk", 0.02, 0.8 * math.clamp(1 - (Vector2.new(v.base.X, v.base.Z) - Vector2.new(workspace.CurrentCamera.CFrame.X, workspace.CurrentCamera.CFrame.Z)).Magnitude / 60, 0, 1), 1.8)
		else
			if an.pose ~= "walk" then an:play("walk") end
			an:setMirror(v.dir < 0)
		end
		v.me.part.Position = v.base + Vector3.new(x, 0, 0)
	end,
	escuro = function(v, now, _, _, d)
		local bb = v.other :: BillboardGui
		if not v.lit and d < DARK_IN then
			v.lit = true
			bb.Enabled = false v.me.bb.Enabled = true
			if v.light then v.light.Enabled = not Sense.less() end
			v.me.an:play("appear")
			Sfx.play("click", 0.02, 1, 0.8)
		elseif v.lit and d > DARK_OUT then v.lit = false bb.Enabled = true v.me.bb.Enabled = false if v.light then v.light.Enabled = false end end
		if v.lit or now < v.beat then return end
		-- pisca: fecha rápido, abre, e às vezes pisca duas vezes
		local shut = v.at == 0
		v.at = if shut then 1 else 0
		v.beat = now + (if shut then 0.13 elseif math.random() < 0.3 then 0.18 else 1.6 + math.random() * 2)
		for _, e in bb:GetChildren() do if e.Name == "Eye" then (e :: Frame).Size = UDim2.fromScale(0.18, if shut then 0.03 else 0.24) end end
	end,
	-- tenta voar. Sobe um palmo. Cai. O chão sente
	chumbo = function(v, now, _, _, d)
		if now >= v.beat then v.beat, v.at = now + 4.5, now v.me.an:play("idle") v.me.an:play("dodge") end
		if v.at == 0 then return end
		local t = (now - v.at) / 0.55
		v.me.part.Position = v.base + Vector3.new(0, if t < 1 then math.sin(t * math.pi) * 1.1 else 0, 0)
		if t >= 1 then
			v.at = 0
			local k = math.clamp(1 - d / 60, 0, 1)
			if not busy() then Sfx.play("hit", 0.03, 0.7 * k, 0.55) end
			if d < 60 then Fx.dust(v.base + Vector3.new(0, -0.4, 0), 1, 3) Fx.dust(v.base + Vector3.new(0, -0.4, 0), -1, 3) end
		end
	end,
	-- vira quando a pessoa vira, anda no lugar quando ela anda e pula quando ela pula
	espelho = function(v, now, _, me)
		local an, cam = v.me.an, workspace.CurrentCamera
		local face = me.CFrame.LookVector:Dot(cam.CFrame.RightVector)
		if math.abs(face) > 0.25 then an:setMirror(face < 0) end
		local vel = me.AssemblyLinearVelocity
		if vel.Y > 12 and v.at == 0 then v.at = now end
		local t = if v.at > 0 then (now - v.at) / 0.6 else 2
		if t >= 1 then v.at = 0 end
		v.me.part.Position = v.base + Vector3.new(0, if t < 1 then math.sin(t * math.pi) * 2.4 else 0, 0)
		local want = if Vector2.new(vel.X, vel.Z).Magnitude > 2 then "walk" else "idle"
		if an.pose ~= want then an:play(want) end
	end,
	voce = function(v, _, _, _, d)
		local bb = v.other :: BillboardGui
		if not v.lit and d < TURN_IN then
			v.lit = true
			bb.Enabled = false v.me.bb.Enabled = true
			v.me.an:play("look")
			Sfx.play("reveal", 0.02, 0.5, 0.6)
		elseif v.lit and d > TURN_OUT then v.lit = false bb.Enabled = true v.me.bb.Enabled = false end
	end,
}

-- ===== entra e sai do aparelho =====
local function mine(src: BasePart): boolean return src:GetAttribute("Owner") == lp.UserId end
local function detach(src: BasePart)
	local v = views[src]
	if not v then return end
	views[src] = nil
	for _, c in v.conns do c:Disconnect() end
	for _, s in { v.me, v.twin :: any } do s.an:untrack() s.part:Destroy() end
	for _, e in v.extra do e:Destroy() end
end
local function hush(src: BasePart) -- o Procurado de outra pessoa: sem desenho e sem botão nesta tela
	local pp = src:FindFirstChildOfClass("ProximityPrompt")
	if pp and not mine(src) and pp.Enabled then pp.Enabled = false end
end
local function attach(src: BasePart, born: boolean)
	local id = src:GetAttribute("Wanted")
	if views[src] or not src.Parent or type(id) ~= "string" or not W.Posters[id] then return end
	if not mine(src) then hush(src) return end
	local v: View = { src = src, id = id, base = src.Position, me = side(id, src.Position, if id == "voce" then 6.2 else (src:GetAttribute("Size") :: number?) or 6), extra = {}, leaving = src:GetAttribute("Leaving") == true, beat = os.clock() + 0.6, at = 0, dir = 1, lit = false, queue = {}, push = 0, conns = {} }
	views[src] = v
	dress[id](v)
	table.insert(v.conns, src:GetAttributeChangedSignal("Leaving"):Connect(function()
		v.leaving = true
		for _, s in { v.me, v.twin :: any } do UI.tween(s.bb, 1, { Size = UDim2.fromScale(0, 0) }) end
		if v.other then v.other.Enabled = false end
	end))
	if born and v.me.bb.Enabled and src:GetAttribute("Away") ~= true then v.me.an:play("appear") end
end
local function show(v: View, on: boolean)
	v.hidden = not on
	for _, s in { v.me, v.twin :: any } do s.bb.Enabled = on Balloon.hush(s.part, true) end
	if v.other then v.other.Enabled = on v.me.bb.Enabled = false v.lit = false end
	if v.clock then v.clock.Enabled = on end
	if v.light then v.light.Enabled = false end
end
-- para os testes: o desenho de cada um que está no mapa
function F.views(): { [BasePart]: View } return views end

function F.start()
	folder = Instance.new("Folder") folder.Name = "WantedViews" folder.Parent = workspace
	CollectionService:GetInstanceAddedSignal("Creature"):Connect(function(i) if i:IsA("BasePart") then task.defer(attach, i, true) end end)
	CollectionService:GetInstanceRemovedSignal("Creature"):Connect(function(i) if i:IsA("BasePart") then detach(i) end end)
	for _, i in CollectionService:GetTagged("Creature") do if i:IsA("BasePart") then attach(i, false) end end
	task.spawn(function()
		local lang = Text.lang
		while true do
			task.wait(0.4)
			for _, i in CollectionService:GetTagged("Creature") do if i:GetAttribute("Wanted") and not views[i :: BasePart] then hush(i :: BasePart) end end
			if lang ~= Text.lang then
				lang = Text.lang
				for _, v in views do for _, s in { v.me, v.twin :: any } do s.label.Text = Text.pick(W.Posters[v.id].name) end end
			end
		end
	end)
	RunService.RenderStepped:Connect(function(dt)
		local me = rootPart()
		if not me or next(views) == nil then return end
		local now, naming = os.clock(), lp:GetAttribute("Naming") ~= nil
		for src, v in views do
			if not src.Parent then detach(src) continue end
			local on = src:GetAttribute("Engaged") ~= true and src:GetAttribute("Away") ~= true
			if v.hidden == nil then v.hidden = false if not on then show(v, false) end
			elseif on == v.hidden then
				show(v, on)
				if on and not v.other then v.me.an:play("appear") end
			end
			if v.hidden or v.leaving then continue end
			local d = flat(me.Position, v.base)
			local s = v.me
			s.label.Visible = d < 60 and not naming and (workspace.CurrentCamera.CFrame.Position - s.part.Position).Magnitude > 13 -- colado na câmera o nome tapava a cena
			if d > FAR then continue end
			live[v.id](v, now, dt, me, d)
			s.tag.Rotation = -5 + (if Sense.less() then 0 else math.sin(now * 2.2) * 4)
			if d > AGAIN then s.said = false
			elseif d < TALK and not s.said and not busy() then s.said = true say(s, v.id, VOICE[v.id]) end
		end
	end)
end
return F
