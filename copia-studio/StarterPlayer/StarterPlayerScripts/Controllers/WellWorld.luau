--!strict
-- O Poço na praça: antes da 1ª chama ele ronca e responde a quem grita; depois acorda, brilha e deixa pular. Aqui moram o pulo, a queda, a volta,
-- o saco devolvido e a plaquinha. O que acontece lá embaixo é do WellController; quem decide tudo é o servidor (Plugins/WellService, mensagem "Well").
-- Peças em Lib/WellArt, a queda em Lib/WellFall, textos em Configs/Well. Cena montada só perto. Todo filme tem dono: arrumação atrasada nunca mexe no seguinte.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Sfx = require(Lib.Sfx)
local Fx = require(Lib.PixelFx)
local Sense = require(Lib.WorldSense)
local Balloon = require(Lib.Balloon)
local Animator = require(Lib.SpriteAnimator)
require(Lib.WorldPoses)
local Step = require(Lib.StepArt)
local Art = require(Lib.WellArt)
local Fall = require(Lib.WellFall)
local PavioArt = require(Lib.PavioArt)
local W = require(RS.Shared.Configs.Well)
local J = require(RS.Shared.Configs.Journey)
local Text = require(RS.Shared.Configs.Text)
local Flags = require(RS.Shared.Configs.Flags)
local R = require(RS.Shared.Logic.JourneyRules)
local Net = require(RS.Shared.NetClient)
local Data = require(script.Parent.DataController)
local Interact = require(script.Parent.Interact)
local WorldCamera = require(script.Parent.WorldCamera)
local Pavio = require(script.Parent.PavioController)
local HD = require(script.Parent.HD2D)
local M = {}
local lp = Players.LocalPlayer
local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local WHITE, GOLD, WATER = Color3.new(1, 1, 1), rgb(255, 208, 92), W.Stages[1].glow

local IN, OUT = 110, 130 -- passos: a cena monta e desmonta
local HEAR = 30 -- passos: até onde se ouve o ronco
local BREATH = 4.2 -- segundos de cada ronco
local CHOKE = 4 -- a cada tantos roncos ele engasga
local STAGE = 16 -- passos: a volta só é encenada para quem saiu perto do poço
local BOARD, AGAIN = 18, 60 -- passos para pedir o placar; segundos entre um pedido e outro
local LATE = 6 -- segundos que a água segura a tela se a luta não vier
local RIM, MOUTH = 3.15, W.Pos + V(0, 3.4, 0) -- altura da borda; o ar logo acima da boca
local HINGE = Art.At * CF(0.4, 6.6, 0) -- onde a corda está presa
local ROPE = 1.75 -- do pau até o balde parado
local SUB = {
	listen = { pt = "Escutar", en = "Listen" }, who = { pt = "Tem alguém roncando aí", en = "Somebody's snoring in there" },
	jump = { pt = "Pular no poço", en = "Jump in the well" }, again = { pt = "Descer de novo", en = "Go down again" },
	party = { pt = "Quem vem? Eu vou PULAR!", en = "Who's coming? I'm going to JUMP!" },
	down = { pt = "%s está no andar %d", en = "%s is on floor %d" },
	hiccup = { pt = "hic... hic... tenta de novo.", en = "hic... hic... try again." },
	back = { pt = "+%d de ouro", en = "+%d gold" },
	skip = { pt = "Toque para pular", en = "Tap to skip" },
}

-- ===== ferramentas =====
local function rootPart(p: Player?): BasePart?
	local q = p or lp
	return q.Character and q.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
end
local function rootPos(p: Player?): Vector3? local r = rootPart(p) return if r then r.Position else nil end
local function flat(a: Vector3, b: Vector3): number return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude end
local function level(a: Vector3, b: Vector3): Vector3
	local d = V(b.X - a.X, 0, b.Z - a.Z)
	return if d.Magnitude > 0.05 then d.Unit else V(0, 0, 1)
end
local function smooth(k: number): number return k * k * (3 - 2 * k) end
local function arc(a: Vector3, b: Vector3, k: number, high: number): Vector3 return a:Lerp(b, k) + V(0, math.sin(k * math.pi) * high, 0) end
-- na arena o mapa não se ouve. Durante a queda a pessoa já está InBattle (o servidor marca antes de avisar), mas ainda está aqui
local function inside(): boolean return lp:GetAttribute("Arena") ~= nil end
local function away(): boolean return lp:GetAttribute("Arena") ~= nil or lp:GetAttribute("InBattle") ~= nil end
-- o narrador (Telling) e o nome do lugar (Naming) não contam: passam por cima e a pessoa continua andando. Botão que está à vista sempre responde
local function busy(): boolean
	return Interact.blocked() or lp:GetAttribute("Cinema") ~= nil
end
local function calmFlash(): boolean return Data.settings().reducedFlash == true end
local function snd(name: string, loud: number, tone: number?, reach: number?)
	local me = rootPos()
	local k = if me and not inside() then math.clamp(1 - flat(me, W.Pos) / (reach or 60), 0, 1) * loud else 0
	if k > 0.02 then Sfx.play(name, 0.04, k, tone or 1) end
end
local function note(midi: number, loud: number) if not inside() then Sfx.play("note", 0, loud, Step.tone(midi)) end end
local function depth(s: any): number return if s and type(s.well) == "table" then tonumber(s.well.best) or 0 else 0 end
local function isOpen(s: any): boolean return R.lit(s) >= W.Flames end
local function glowOf(s: any): Color3 return J.Flames[math.clamp(R.lit(s), 1, #J.Flames)].colors[2] end

-- ===== a cena =====
type View = {
	folder: Folder, mouth: BasePart, voice: BasePart, air: Art.Air, light: PointLight, open: boolean?, color: Color3, hot: { BasePart }, ripples: { BasePart }, beam: { BasePart }, post: BasePart?, key: string, boost: number,
	breath: number, half: boolean, count: number, shake: number,
}
type Waiter = { part: BasePart, bb: BillboardGui, lean: Frame, spot: Vector3, till: number? }
local root: Folder
local view: View? = nil
local slotKey: string? = nil
local gear: { [BasePart]: CFrame } = {} -- corda e balde do mapa, no lugar de descanso
local ropes: { [BasePart]: Vector3 } = {}
local lift, swing = 0, 0 -- quanto o balde desceu ou subiu e quanto balança
local quiet = 0 -- até quando ele não ronca
local asked = 0 -- até quando o botão espera a resposta do servidor
local heard = 0 -- quantas vezes a pessoa já escutou
local chat = 0 -- geração da conversa com o poço
local again = false -- o painel do fim pediu "Descer de novo"
local waking = false -- a cena da 1ª chama está passando
local waiters: { [Player]: Waiter } = {} -- o Pavio de quem está lá embaixo espera na borda
local floors: { [Player]: number } = {}

local function rested() -- corda e balde voltam ao lugar
	lift, swing = 0, 0
	for p, home in gear do if p.Parent then p.CFrame = home end end
	for p, size in ropes do if p.Parent then p.Size = size end end
end
local function hang()
	local parts, cfs = {}, {}
	local turn = ANG(0, 0, swing)
	for p, home in gear do
		if not p.Parent then -- saiu do mapa: volta ao descanso, para nascer certa se vier de novo
			p.CFrame = home
			if ropes[p] then p.Size = ropes[p] end
			gear[p] = nil ropes[p] = nil
			continue
		end
		local at = HINGE:ToObjectSpace(home)
		if ropes[p] then
			local long = math.max(0.2, ROPE - lift)
			p.Size = V(ropes[p].X, long + 0.2, ropes[p].Z)
			table.insert(cfs, HINGE * turn * CF(at.X, -long / 2, at.Z))
		else table.insert(cfs, HINGE * turn * CF(0, lift, 0) * at) end
		table.insert(parts, p)
	end
	for i, p in parts do p.CFrame = cfs[i] end
end
local function box(parent: Instance, cf: CFrame, size: Vector3, color: Color3, alpha: number): BasePart
	local p = Step.ghost(parent, "WellGlow", cf.Position)
	p.Size = size p.CFrame = cf p.Color = color p.Transparency = alpha p.Material = Enum.Material.Neon
	return p
end
-- põe a cena no estado dela, sem festa
local function dress(v: View, open: boolean, color: Color3)
	v.open, v.color = open, color
	for _, p in v.hot do p:Destroy() end
	v.hot, v.ripples, v.beam = {}, {}, {}
	v.light.Enabled = open
	v.light.Color = color
	if not open then Art.asleep(v.air) return end
	Art.awake(v.air, color, Sense.less())
	-- a água acesa, dois degraus de luz subindo dela e o reflexo que dança na parede de dentro
	v.hot[1] = box(v.folder, Art.At * CF(0, 2.17, 0), V(3.3, 0.06, 3.3), color:Lerp(WHITE, 0.15), 0.15)
	v.hot[2] = box(v.folder, Art.At * CF(0, 2.75, 0), V(2.7, 1.1, 2.7), color, 0.78)
	v.hot[3] = box(v.folder, Art.At * CF(0, 3.9, 0), V(2.2, 1.6, 2.2), color, 0.88)
	-- de noite, uma coluna de luz por cima do telhado: o poço se acha de qualquer canto da vila
	for i = 0, if Sense.less() then 0 else 2 do
		v.beam[i + 1] = box(v.folder, Art.At * CF(0, 13.4 + i * 8, 0), V(2.6 - i * 0.5, 8, 2.6 - i * 0.5), color:Lerp(WHITE, 0.1), 1)
		table.insert(v.hot, v.beam[i + 1])
	end
	if Sense.less() then return end
	for i = 0, 3 do v.ripples[i + 1] = box(v.folder, Art.At * ANG(0, i * math.pi / 2, 0) * CF(0, 2.5, 1.63), V(2.6, 0.14, 0.05), color:Lerp(WHITE, 0.5), 0.3) end
	for _, p in v.ripples do table.insert(v.hot, p) end
end
local function mount(): View
	if view then return view end
	local f = Instance.new("Folder") f.Name = "Scene" f.Parent = root
	local mouth = Step.ghost(f, "WellMouth", W.Pos + V(0, 2.3, 0))
	local v: View = {
		folder = f, mouth = mouth, voice = Step.ghost(f, "WellVoice", MOUTH), air = Art.air(mouth), light = Step.glow(mouth, WATER, 24, 1.4), open = nil, color = WATER, hot = {}, ripples = {}, beam = {}, post = nil, key = "", boost = 1,
		breath = 0, half = false, count = 0, shake = 0,
	}
	v.light.Enabled = false
	view = v
	return v
end
local function unmount()
	local v = view
	if not v then return end
	view = nil
	chat += 1
	quiet = 0
	Balloon.hush(v.voice, true)
	v.folder:Destroy()
	rested()
	table.clear(waiters)
end

-- ===== o ronco =====
-- puxa o ar (o balde sobe tremendo), solta (o balde cai, "z" sobem). De vez em quando engasga: silêncio... e um ronco enorme
local function snore(v: View, now: number)
	if now < quiet then v.breath = 0 return end
	if v.breath == 0 then
		v.breath, v.half = now, false
		v.count += 1
		snd("snore_in", 0.9, 1, HEAR)
		return
	end
	local t = now - v.breath
	local choke = v.count % CHOKE == 0
	local hold = if choke then 2.9 else 1.5
	if not v.half and t >= hold then
		v.half = true
		v.shake = if choke then 1.7 else 1
		if choke then snd("snort", 1, 1, HEAR) snd("bloop", 0.8, 0.7, HEAR) Fx.burst(MOUTH, WATER, 8, 7, { up = true, life = 0.7 }) end
		snd("snore_out", if choke then 1.2 else 1, if choke then 0.9 else 1, HEAR)
		snd("creak", 0.25, 1.2, HEAR)
		for i = 1, if Sense.less() then 1 elseif choke then 3 else 2 do Art.zee(v.air, i) end
	elseif v.half and t >= hold + BREATH - 1.5 then v.breath = 0 end
end
local function breathe(v: View, now: number, dt: number)
	if v.open then
		lift += (math.sin(now * 0.9) * 0.05 - lift) * math.min(1, dt * 3)
		swing = math.sin(now * 1.1) * 0.03
	elseif v.breath > 0 and not v.half then
		local k = math.min(1, (now - v.breath) / 1.4)
		lift = smooth(k) * 0.3 + math.sin(now * 31) * 0.012 * k
		swing = math.sin(now * 19) * 0.012 * k
	else
		v.shake *= math.exp(-1.5 * dt)
		lift += (math.sin(now * 38) * 0.09 * v.shake - lift) * math.min(1, dt * 14)
		swing = math.sin(now * 24) * 0.09 * v.shake
	end
end

-- ===== escutar: a graça é a pausa =====
local function say(part: BasePart?, text: W.T, o: any) if part and part.Parent then Balloon.say(part, Text.pick(text), o) end end
-- "oi... oi... quem é?": cada eco sai menor e mais apagado; a resposta de verdade vem num balão, depois do silêncio
local function echo(v: View, text: string, alive: () -> boolean)
	local bits = text:split("... ")
	for i = 1, #bits - 1 do
		if not alive() then return end
		local bb = Instance.new("BillboardGui")
		bb.Name = "Echo" bb.Size = UDim2.fromOffset(200, 40) bb.LightInfluence = 0 bb.AlwaysOnTop = true bb.MaxDistance = 70 bb.StudsOffsetWorldSpace = V(0, 1.2, 0) bb.Adornee = v.voice
		bb.Parent = v.voice
		local l = UI.label(bb, bits[i] .. "...", { Size = UDim2.fromScale(1, 1), TextSize = math.max(13, 24 - i * 4), Font = UI.T.fontBold, TextColor3 = WATER, TextStrokeTransparency = 0.3, TextTransparency = math.min(0.6, (i - 1) * 0.25), TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false })
		UI.tween(bb, 1.5, { StudsOffsetWorldSpace = V(0, 5 + i * 0.6, 0) })
		UI.tween(l, 1.5, { TextTransparency = 1, TextStrokeTransparency = 1 })
		task.delay(1.55, function() bb:Destroy() end)
		snd("talk", math.max(0.4, 1.6 - i * 0.4), math.max(0.3, 0.55 - i * 0.06), 40)
		task.wait(0.75)
	end
	task.wait(0.9) -- ele pensa
	if not alive() then return end
	Balloon.say(v.voice, bits[#bits], { lift = 1.4, pitch = 0.45, color = WATER })
end
local function listen()
	local v = view
	if not v or v.open then return end
	chat += 1
	local my = chat
	local function alive(): boolean return my == chat and view == v and v.open == false end
	quiet = math.huge
	v.breath = 0
	heard += 1
	local line, first = W.Listen[(heard - 1) % #W.Listen + 1], heard == 1
	Pavio.hold(12)
	task.spawn(function()
		local rig = HD.rig(lp)
		if rig then rig.anim:play("look") end
		task.wait(0.35)
		if alive() then say(rootPart(), line.me, { lift = 3.6, hold = 0.4 }) end
		task.wait(2.2 + #Text.pick(line.me) * 0.03) -- nada. Nem o ronco
		if alive() then snd("bloop", 0.5, 0.9, 40) Fx.burst(MOUTH, WATER, 5, 5, { up = true, life = 0.6 }) end
		task.wait(0.5)
		if alive() then echo(v, Text.pick(line.well), alive) end
		task.wait(1.8)
		if my ~= chat then return end
		quiet = os.clock() + 1.2 -- e volta a dormir
		Pavio.release()
		if first then Pavio.say("well_shut") end
	end)
end

-- ===== gente em pixel e filmes =====
type Actor = { part: BasePart, bb: BillboardGui, an: any }
type Film = { kind: string, folder: Folder, tap: RBXScriptConnection?, skipped: boolean, cinema: boolean, cam: boolean, actors: { Actor }, fall: Fall.Fall?, gui: ScreenGui? }
local film: Film? = nil
type Show = { kind: string, how: string?, data: any }
local shows: { Show } = {} -- voltas e sacos à espera da vez
-- desenho de alguém escondido enquanto o dublê aparece. till = volta sozinho nessa hora, aconteça o que acontecer
local hidden: { [BillboardGui]: { p: Player, till: number } } = {}
local function hide(p: Player, secs: number)
	local r = HD.rig(p)
	if not r or not r.bb then return end
	local h = hidden[r.bb]
	if h then h.till = os.clock() + secs return end
	if not r.bb.Enabled then return end
	hidden[r.bb] = { p = p, till = os.clock() + secs }
	r.bb.Enabled = false
end
local function unhide(p: Player?) -- nil = todo mundo
	for bb, h in hidden do
		if p == nil or h.p == p then hidden[bb] = nil if bb.Parent then bb.Enabled = true end end
	end
end
local function actor(parent: Instance, p: Player, at: Vector3): Actor
	local part = Step.ghost(parent, "WellActor", at)
	local bb, an = Animator.billboard(part, { kind = "trainer", appearance = HD.appearanceOf(p) }, 6.2, 0.1)
	bb.Parent = part
	return { part = part, bb = bb, an = an }
end
-- um Pavio parado na borda, debruçado para dentro
local function wick(parent: Instance, spot: Vector3): (BasePart, BillboardGui, Frame)
	local part = Step.ghost(parent, "WellWaiter", spot)
	local bb = Instance.new("BillboardGui")
	bb.Name = "WaiterFace" bb.Size = UDim2.fromScale(1.7, 2.5) bb.LightInfluence = 0 bb.Brightness = 1.2 bb.MaxDistance = 90 bb.Adornee = part bb.Parent = part
	local lean, eyes = PavioArt.draw(bb, 1)
	local side = if spot.X < W.Pos.X then 1 else -1
	for i, e in eyes do e.Position = UDim2.fromScale(PavioArt.EYES[i] + 0.06 * side, PavioArt.LOOK + 0.1) end
	lean.Rotation = 24 * side
	return part, bb, lean
end
local function drop(a: Actor) a.an:untrack() a.part:Destroy() end
local function endFilm()
	local f = film
	if not f then return end
	film = nil
	if f.tap then f.tap:Disconnect() end
	if f.fall then f.fall.close() end
	if f.gui then f.gui:Destroy() end
	for _, a in f.actors do drop(a) end
	f.folder:Destroy()
	Pavio.sit(nil)
	unhide(lp)
	if f.cinema then lp:SetAttribute("Cinema", nil) end
	if f.cam then
		local cam, body = workspace.CurrentCamera, rootPart()
		if lp:GetAttribute("Arena") == nil and cam.CameraType == Enum.CameraType.Scriptable then
			cam.CameraType = Enum.CameraType.Custom
			if body then task.spawn(WorldCamera.settle, body) end
		end
	else WorldCamera.back() end
	lift, swing = 0, 0
end
local function newFilm(kind: string): Film
	endFilm()
	local folder = Instance.new("Folder") folder.Name = "Film" folder.Parent = root
	local f: Film = { kind = kind, folder = folder, tap = nil, skipped = false, cinema = false, cam = false, actors = {}, fall = nil, gui = nil }
	f.tap = UserInputService.InputBegan:Connect(function(i: InputObject)
		local t = i.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch or i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.Return or i.KeyCode == Enum.KeyCode.ButtonA or i.KeyCode == Enum.KeyCode.ButtonB then f.skipped = true end
	end)
	film = f
	return f
end
local function tchibum(loud: number)
	if inside() then return end
	snd("splash", loud, 1, 70) snd("bloop", loud * 0.7, 0.8, 50)
	Fx.burst(MOUTH, WATER, 20, 13, { up = true, life = 0.8 })
	Fx.ring(MOUTH, WHITE, 9)
end
-- dois passos, o pulo por cima da borda e some lá dentro. alive = ainda vale mexer
local RUN, HOP, SINK = 0.26, 0.36, 0.16
local function leap(a: Actor, alive: () -> boolean, splash: () -> ())
	local from = a.part.Position
	local dir, floor = level(W.Pos, from), from.Y - W.Pos.Y
	from = W.Pos + dir * math.min(flat(from, W.Pos), 9) + V(0, floor, 0)
	local edge, over = W.Pos + dir * 3.9 + V(0, floor, 0), W.Pos + V(0, floor + 2.6, 0)
	local cam = workspace.CurrentCamera
	local side = if cam then -dir:Dot(cam.CFrame.RightVector) else 0
	if math.abs(side) > 0.1 then a.an:setMirror(side < 0) end
	a.an.rate = 1.6
	a.an:play("walk")
	snd("step", 2.4, 1.3) task.delay(0.13, snd, "step", 2.4, 1.45)
	local t0 = os.clock()
	local hopped, sunk = false, false
	while alive() and a.part.Parent do
		local t = os.clock() - t0
		if t < RUN then a.part.Position = from:Lerp(edge, t / RUN)
		elseif t < RUN + HOP then
			if not hopped then hopped = true a.an:play("victory") snd("dodge", 0.8, 1.1) Fx.dust(edge - V(0, 2.6, 0), 0, 5) end
			a.part.Position = arc(edge, over, (t - RUN) / HOP, 2.4)
		else
			local k = (t - RUN - HOP) / SINK
			a.part.Position = over - V(0, math.min(1.4, k * k) * 7.5, 0)
			if k > 0.55 and not sunk then sunk = true splash() end
			if k >= 1 then break end
		end
		RunService.RenderStepped:Wait()
	end
	if a.part.Parent then a.bb.Enabled = false end
end
local function byId(id: any): Player? for _, p in Players:GetPlayers() do if p.UserId == id then return p end end return nil end
-- quem fica vê os outros pularem. O aviso do pulo só chega a quem vai: aqui vale a marca que o servidor põe na pessoa (InBattle = "well", veja crowd)
local dips: { [Player]: { on: boolean, at: number } } = {}
local function others(list: { Player })
	local v = view
	if not v or away() then return end
	for i, p in list do
		local at, dip = rootPos(p), dips[p]
		if dip then if os.clock() - dip.at < 4 then continue end dip.at = os.clock() end
		if not at or flat(at, W.Pos) > W.Party + 5 then continue end
		task.delay((i - 1) * 0.3, function()
			if view ~= v then return end
			local a = actor(v.folder, p, at)
			hide(p, 5)
			leap(a, function() return view == v end, function() tchibum(0.9) end)
			drop(a)
		end)
	end
end

-- ===== a queda =====
local function plunge(ids: { any })
	local list = {}
	for _, id in ids do local p = byId(id) if p then table.insert(list, p) end end
	local mine = table.find(list, lp)
	if not mine then others(list) return end
	again, asked = false, 0
	for i = #shows, 1, -1 do if shows[i].kind == "back" then table.remove(shows, i) end end
	-- o grupo pulou de novo com o painel da descida anterior ainda aberto: a cortina dele fecha primeiro, e a queda pega do meio
	local t0 = os.clock()
	while inside() do
		if os.clock() - t0 > 1.2 then return end -- a luta já abriu: não há mais queda para mostrar
		task.wait()
	end
	local late = os.clock() - t0 > 0.05
	if late then t0 = math.min(t0, os.clock() - 0.75) end
	chat += 1
	local f = newFilm("fall")
	local function alive(): boolean return film == f end
	if lp:GetAttribute("Cinema") == nil then f.cinema = true lp:SetAttribute("Cinema", true) end
	f.cam = true
	local cam, here = workspace.CurrentCamera, rootPos()
	local near = here ~= nil and flat(here, W.Pos) < W.Party + 5
	if near then mount() wick(f.folder, W.Pos + V(-2.6, RIM + 1.25, 2.2)) end -- o Pavio não vem
	-- um atrás do outro; quem joga vê o próprio pulo inteiro
	for i, p in list do
		local at = rootPos(p)
		if not at or not near or late then continue end
		task.delay(math.abs(i - mine) * 0.13, function()
			if not alive() then return end
			local a = actor(f.folder, p, at)
			table.insert(f.actors, a)
			hide(p, W.Fall + LATE)
			leap(a, alive, function() if p ~= lp then tchibum(0.6) end end)
		end)
	end
	local people, less = { HD.appearanceOf(lp) }, Sense.less()
	for _, p in list do if p ~= lp then table.insert(people, HD.appearanceOf(p)) end end
	local color = glowOf(Data.slot())
	cam.CameraType = Enum.CameraType.Scriptable
	local from = cam.CFrame
	local eye, target = W.Pos + V(1, 12.5, 15), W.Pos + V(0, 3.4, 0)
	local lost, last, key = 0, os.clock(), slotKey
	local JUMP = RUN + HOP + SINK * 0.6
	local ok, err = pcall(function()
		while alive() do
			RunService.RenderStepped:Wait()
			if not alive() then return end
			local now = os.clock()
			local dt, t = math.min(0.1, now - last), now - t0
			last = now
			lost = if rootPart() then 0 else lost + dt
			-- toda situação tem saída: a luta não veio, ficou sem corpo, trocou de aventura ou a chave caiu
			if t > W.Fall + LATE or lost > 1.5 or slotKey ~= key or not Flags.isOn("Well") then break end
			if cam.CameraType ~= Enum.CameraType.Scriptable then cam.CameraType = Enum.CameraType.Scriptable end
			if not f.fall then
				if near then
					local dip = math.clamp((t - RUN - HOP) / 0.2, 0, 1) ^ 2
					cam.CFrame = from:Lerp(CFrame.lookAt(eye:Lerp(W.Pos + V(0, 6, 3.2), dip), target), smooth(math.min(1, t / 0.5)))
				end
				if t >= JUMP or f.skipped or not near then f.fall = Fall.open({ people = people, color = color, less = less }) end
			end
			local g = f.fall
			if g then
				g.step(dt)
				if t >= W.Fall or f.skipped then g.splash() end
			end
		end
	end)
	if not ok then warn("[Well] queda: " .. tostring(err)) end
	if not alive() then return end -- a cortina da luta já fechou tudo
	endFilm()
	local v = view
	if slotKey == key and Flags.isOn("Well") and v then
		snd("snort", 0.8, 1.3)
		say(v.voice, SUB.hiccup, { lift = 1.4, pitch = 0.5, color = WATER })
	end
end

-- ===== a volta =====
-- um passo da cena por quadro, k de 0 a 1. Diz se ainda vale continuar: um toque encurta tudo
local function act(f: Film, secs: number, step: ((number) -> ())?): boolean
	local t0 = os.clock()
	while film == f and not f.skipped do
		local k = math.min(1, (os.clock() - t0) / secs)
		if step then step(k) end
		if k >= 1 then break end
		RunService.RenderStepped:Wait()
	end
	return film == f and not f.skipped
end
local function party()
	for i, s in W.Stages do
		task.delay((i - 1) * 0.16, function()
			if away() then return end
			Fx.burst(MOUTH + V((i - 2.5) * 2.4, 4, 1), s.glow, 18, 15, { life = 1.1 })
			Fx.ring(MOUTH + V((i - 2.5) * 2.4, 4, 1), s.glow, 8)
			note(Step.Rise[i], 0.7)
		end)
	end
	task.delay(0.7, function() if not away() then note(Step.Rise[5], 0.9) Sfx.play("good", 0.02, 0.7) end end)
end
local function comment(how: string, best: boolean)
	Pavio.hop(1.8)
	Pavio.say(if best then "well_best" elseif how == "fell" then "well_fell" else "well_rope")
end
-- um jato de água cospe a pessoa, que cai sentada, molhada
local function spat(f: Film, v: View, a: Actor, land: Vector3)
	lift = -1.2
	if not act(f, 0.9, function(k) swing = math.sin(k * 60) * 0.08 * k v.boost = 1 + k * 5 end) then return end -- o poço incha, segura...
	snd("snort", 1, 0.7)
	tchibum(1.2)
	local way, jet = level(W.Pos, land), {}
	for i = 1, 3 do jet[i] = box(f.folder, CF(MOUTH), V(1.9 - i * 0.4, 0.5, 1.9 - i * 0.4), if i == 3 then WHITE else WATER, 0.1 + i * 0.12) end
	a.bb.Enabled = true
	a.an:play("fear")
	local spin = if way.X >= 0 then 720 else -720
	local flew = act(f, 0.85, function(k)
		a.part.Position = arc(W.Pos + V(0, 3, 0), land, k, 8)
		a.an.holder.Rotation = k * spin
		local high = math.sin(math.min(1, k * 1.5) * math.pi) * 7 + 0.3
		for i, p in jet do p.Size = V(p.Size.X, high * (1.1 - i * 0.12), p.Size.Z) p.CFrame = CF(W.Pos + way * (i * 0.35 * k) + V(0, 2.2 + p.Size.Y / 2, 0)) * ANG(0, i * 0.5, 0) end
	end)
	for _, p in jet do p:Destroy() end
	if not flew then return end
	-- sentou. Molhada. Olhando para a frente
	a.an.holder.Rotation = 0
	a.part.Position = land
	a.an:setBase("sit") a.an:play("sit")
	snd("hit", 0.8, 1.2) snd("splash", 0.6, 1.5)
	Fx.dust(land - V(0, 2.6, 0), 0, 6)
	Fx.burst(land, WATER, 18, 11, { life = 0.6 })
	for i = 1, 5 do
		if not act(f, 0.3) then return end
		Fx.burst(land + V((i % 3 - 1) * 0.8, 1, 0.4), WATER, 4, 5, { life = 0.6 })
		snd("bloop", 0.25, 1.6 + i * 0.12)
	end
	a.an:setBase("idle") a.an:play("look")
	act(f, 0.5)
end
-- cinco puxadas de corda, cada uma com o seu rangido, e a cabeça aparece
local function pulled(f: Film, a: Actor, land: Vector3, best: boolean)
	local DEEP, TOP, PULLS = -8, -2.2, 5
	local pull = 0
	lift = DEEP
	a.bb.Enabled = true
	if not act(f, 1.7, function(k)
		local p = k * PULLS
		local n = math.min(PULLS - 1, math.floor(p))
		if n >= pull then pull = n + 1 snd("creak", 0.8, 0.85 + n * 0.09) Fx.burst(HINGE.Position, rgb(214, 190, 150), 3, 4, { life = 0.4 }) end
		lift = DEEP + (TOP - DEEP) * (n + smooth(math.min(1, (p - n) * 1.5))) / PULLS
		swing = math.sin(k * 21) * 0.05
		a.part.Position = (HINGE * ANG(0, 0, swing) * CF(0, -ROPE + lift + 1.9, 0)).Position
	end) then return end
	snd("bloop", 0.6, 1.2)
	a.an:play("look")
	if not act(f, 0.45) then return end
	a.an:play("victory")
	snd("dodge", 0.8, 1.2)
	local from = a.part.Position
	if not act(f, 0.5, function(k) a.part.Position = arc(from, land, k, 3.4) swing = math.sin(k * 25) * 0.12 * (1 - k) end) then return end
	snd("hit", 0.5, 1.5)
	Fx.dust(land - V(0, 2.6, 0), 0, 5)
	a.an:play("victory")
	act(f, if best then 1.5 else 0.8)
end
local function dressed(): View
	local v = mount()
	if v.open == nil then dress(v, isOpen(Data.slot()), glowOf(Data.slot())) end
	return v
end
local function comeBack(s: Show)
	local how, d = s.how or "rope", if type(s.data) == "table" then s.data else {}
	local best = d.record == true
	if d.again == true then again = true end
	local me = rootPos()
	if how == "left" or not me or away() then unhide(lp) return end
	if flat(me, W.Pos) > STAGE then unhide(lp) comment(how, best) return end -- saiu longe daqui: o Pavio conta, e pronto
	local v = dressed()
	local f = newFilm("back")
	hide(lp, 9)
	local land = me
	if flat(land, W.Pos) < 4.2 then land = V(W.Pos.X, land.Y, W.Pos.Z) + level(W.Pos, land) * 5 end
	Pavio.sit(W.Pos + V(-2.6, RIM, 2.2))
	WorldCamera.show(W.Pos + V(0, 4, 0), 25, -0.25, 9)
	local gui = UI.gui("WellBack", 30)
	f.gui = gui
	UI.label(gui, Text.pick(SUB.skip), { Size = UDim2.fromOffset(220, 24), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 8), TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right, TextWrapped = false, TextStrokeTransparency = 0.5 })
	local a = actor(f.folder, lp, W.Pos + V(0, -4, 0))
	table.insert(f.actors, a)
	a.bb.Enabled = false
	local ok, err = pcall(function() if how == "fell" then spat(f, v, a, land) else pulled(f, a, land, best) end end)
	if not ok then warn("[Well] volta: " .. tostring(err)) end
	v.boost = 1
	if film ~= f then return end -- pulou de novo, ou a tela trocou
	endFilm()
	if best then party() end
	comment(how, best)
end
-- o servidor caiu no meio da descida: o poço arrota e devolve o saco. Sem prender a tela: a pessoa pode andar, e o ouro vai até ela
local function giveBack(s: Show)
	local paid = math.floor(tonumber(s.data and s.data.paid) or 0)
	local plus = if paid > 0 then Text.pick(SUB.back):format(paid) else ""
	local me = rootPos()
	if not me or flat(me, W.Pos) > 60 then UI.toast(Text.pick(W.Refund) .. "  " .. plus, GOLD, 5) Sfx.play("reveal", 0.02, 0.8) return end
	local v = dressed()
	local folder = Instance.new("Folder") folder.Name = "Refund" folder.Parent = v.folder
	local function move(secs: number, step: (number) -> ())
		local t0 = os.clock()
		while view == v do
			local k = math.min(1, (os.clock() - t0) / secs)
			step(k)
			if k >= 1 then break end
			RunService.RenderStepped:Wait()
		end
	end
	quiet = math.max(quiet, os.clock() + 7)
	local function bill(name: string, size: number): (BasePart, BillboardGui)
		local p = Step.ghost(folder, name, MOUTH)
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromScale(size, size) bb.LightInfluence = 0 bb.Brightness = 1.2 bb.MaxDistance = 120 bb.Adornee = p bb.Parent = p
		return p, bb
	end
	-- a bolha incha devagar...
	local bub, skin = bill("WellBubble", 0)
	for i, e in { { 0.2, 0, 0.6, 1 }, { 0, 0.2, 1, 0.6 } } do UI.frame(skin, { Size = UDim2.fromScale(e[3], e[4]), Position = UDim2.fromScale(e[1], e[2]), BackgroundColor3 = WATER, BackgroundTransparency = 0.45, ZIndex = i }) end
	UI.frame(skin, { Size = UDim2.fromScale(0.16, 0.16), Position = UDim2.fromScale(0.28, 0.24), BackgroundColor3 = WHITE, ZIndex = 4 })
	snd("bloop", 0.6, 0.6)
	move(1, function(k) local size = 3.4 * smooth(k) + math.sin(k * 40) * 0.1 skin.Size = UDim2.fromScale(size, size) bub.Position = MOUTH + V(0, 0.6 + k * 1.4, 0) end)
	if view ~= v then UI.toast(Text.pick(W.Refund) .. "  " .. plus, GOLD, 5) return end
	-- ...e estoura num arroto
	bub:Destroy()
	snd("snort", 1.1, 1.35) task.delay(0.08, snd, "snort", 0.9, 0.95) snd("splash", 0.4, 1.6)
	Fx.burst(MOUTH + V(0, 2, 0), WATER, 18, 12, { life = 0.7 })
	v.shake = 1.4
	local rim = W.Pos + level(W.Pos, rootPos() or me) * 3.1 + V(0, RIM + 1, 0)
	local sack, bag = bill("WellSack", 2.3)
	Art.pic(bag, "sack", UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5))
	move(0.55, function(k) sack.Position = arc(MOUTH, rim, k, 3.6) end)
	snd("hit", 0.7, 1.4) snd("reveal", 0.6, 0.8) Fx.dust(rim - V(0, 0.9, 0), 0, 4)
	if view == v then Balloon.say(v.voice, Text.pick(W.Refund), { lift = 3, pitch = 0.5, color = GOLD, hold = 1 }) end
	move(1.9, function(k) local b = math.sin(math.min(1, k * 5) * math.pi) bag.Size = UDim2.fromScale(2.3 + b * 0.5, 2.3 - b * 0.6) end)
	move(0.5, function(k) sack.Position = arc(rim, rootPos() or rim, k * k, 2) bag.Size = UDim2.fromScale(2.3 - k * 1.4, 2.3 - k * 1.4) end)
	if paid > 0 then UI.toast(plus, GOLD, 4) end
	if view ~= v then return end
	snd("reveal", 0.9, 1.3)
	Fx.burst(sack.Position, GOLD, 14, 9, { up = true, life = 0.8 })
	folder:Destroy()
end
-- a 1ª chama acendeu: o ronco para no meio, silêncio, e a cor dela sobe lá de dentro
local function wake(v: View)
	local color = glowOf(Data.slot())
	chat += 1
	quiet = math.huge
	snd("snore_in", 1, 1, 60)
	task.wait(1)
	if view ~= v then return end
	snd("snort", 0.9, 1.6) -- hã?
	v.breath, v.shake = 0, 1.2
	task.wait(1.5)
	if view ~= v then return end
	dress(v, true, color)
	v.boost = 7
	for i, p in v.hot do local at = p.Transparency p.Transparency = 1 UI.tween(p, 0.5 + i * 0.15, { Transparency = at }) end
	v.light.Brightness = 0
	snd("open", 1, 0.6) snd("splash", 0.5, 0.8)
	for i, m in { 60, 64, 67, 72 } do
		task.delay((i - 1) * 0.14, function()
			if view == v then note(m, 0.6) Fx.burst(MOUTH + V(0, i * 0.8, 0), color, if i == 4 then 20 else 8, 8 + i * 2, { up = true, life = 1 }) end
		end)
	end
	task.delay(0.6, function() if view == v then Fx.ring(MOUTH, color, 18) end end)
	Pavio.release()
	Pavio.say("well_open")
	task.delay(4, function() if view == v then v.boost = 1 end end)
end

-- ===== o botão =====
local function button(v: View, s: any, now: number)
	local open = v.open == true
	local want = v.open ~= nil and s.tutorialDone == true and film == nil and #shows == 0 and not waking and now >= asked and (open or quiet < math.huge)
	local best = depth(s)
	local key = if not want then "" elseif open then "jump" .. best .. tostring(again) .. tostring(v.color) else "listen"
	if key == v.key and (key == "") == (v.post == nil) then return end
	v.key = key
	if v.post then v.post:Destroy() v.post = nil end
	if not want then return end
	local verb = if not open then SUB.listen elseif again then SUB.again else SUB.jump
	local sub: W.T = if not open then SUB.who elseif best > 0 then { pt = W.Goal.line.pt:format(best), en = W.Goal.line.en:format(best) } else W.Goal.first
	local post = Step.ghost(v.folder, "WellPost", W.Pos + V(0, 3, 0))
	local pp = Instance.new("ProximityPrompt")
	pp.Name = if open then "Jump" else "Listen"
	pp.ActionText = verb.pt pp.ObjectText = sub.pt pp.MaxActivationDistance = W.Near pp.RequiresLineOfSight = false pp.HoldDuration = 0 pp.Style = Enum.ProximityPromptStyle.Custom
	pp:SetAttribute("Pt", verb.pt) pp:SetAttribute("En", verb.en) pp:SetAttribute("SubPt", sub.pt) pp:SetAttribute("SubEn", sub.en) pp:SetAttribute("Tint", if open then v.color else WATER)
	pp:SetAttribute("At", W.Pos + V(0, 2.6, 4)) -- na frente dele, sem tapar a boca
	pp.Triggered:Connect(function()
		if busy() or film then return end
		if not open then listen() return end
		local group = lp:GetAttribute("PartyId") ~= nil
		asked = os.clock() + (if group then W.Ready + 1.5 else 2)
		if group then say(rootPart(), SUB.party, { lift = 3.6 }) end
		Net.fire("WellAct", { what = "jump" })
	end)
	pp.Parent = post
	v.post = post
end

-- ===== a plaquinha =====
local boards: { [BasePart]: Art.Board } = {}
local score: Art.Data = { rows = {}, mine = { n = 0, place = nil }, here = false, known = false, live = nil }
local wrote = -math.huge -- quando pediu o placar pela última vez
local function hearBoard(m: any)
	local rows: { Art.Row } = {}
	if type(m.rows) == "table" then for _, r in m.rows do if type(r) == "table" and type(r.name) == "string" and tonumber(r.n) then table.insert(rows, { name = r.name, n = tonumber(r.n) :: number }) end end end
	local mine = if type(m.mine) == "table" then m.mine else {}
	score.rows, score.mine, score.here, score.known = rows, { n = tonumber(mine.n) or 0, place = tonumber(mine.place) }, m.here == true, true
end
local function addBoard(face: Instance)
	if not face:IsA("BasePart") or boards[face] then return end
	boards[face] = Art.board(face)
	boards[face].fill(score)
end
local function boardTick(now: number, me: Vector3)
	-- quem está lá embaixo agora, um de cada vez
	local live = {}
	for p, n in floors do if p ~= lp then table.insert(live, Text.pick(SUB.down):format(p.DisplayName, n)) end end
	table.sort(live)
	score.best = depth(Data.slot())
	score.live = if #live > 0 then live[math.floor(now / 4) % #live + 1] else nil
	for face, b in boards do
		if not face.Parent then boards[face] = nil continue end
		if not b.gui.Parent then boards[face] = nil task.defer(addBoard, face) continue end
		local g = flat(face.Position, me)
		if g < 95 then b.fill(score) end
		if g < BOARD and now - wrote > AGAIN and Flags.isOn("Well") then wrote = now Net.fire("WellAct", { what = "board" }) end
	end
end

-- ===== quem está lá embaixo: o Pavio de cada um espera na borda, olhando para dentro =====
local SPOTS = { V(-2.2, 0, 2), V(2.2, 0, 2), V(-2.2, 0, -2), V(2.2, 0, -2) }
local function wait4(v: View, p: Player) -- arruma um canto livre da borda para o Pavio dela
	local spot = nil :: Vector3?
	for _, s in SPOTS do
		local at, free = (Art.At * CF(s + V(0, RIM + 1.25, 0))).Position, true
		for _, w in waiters do if (w.spot - at).Magnitude < 0.5 then free = false end end
		if free then spot = at break end
	end
	if not spot then return end
	local part, bb, lean = wick(v.folder, spot)
	waiters[p] = { part = part, bb = bb, lean = lean, spot = spot, till = nil }
end
local function crowd(v: View?, now: number)
	for _, p in Players:GetPlayers() do
		local n, was = p:GetAttribute("InWell"), floors[p]
		if p ~= lp then
			local on, dip = p:GetAttribute("InBattle") == "well", dips[p]
			if not dip then dips[p] = { on = on, at = -math.huge } -- já estava lá quando eu cheguei
			elseif dip.on ~= on then dip.on = on if on and n == nil and v then others({ p }) end end
		end
		if type(n) == "number" then
			if n ~= was then
				floors[p] = n
				if p ~= lp and was and v and not away() then snd("bloop", 0.35, 0.7 + (n % 5) * 0.08, 40) Fx.burst(MOUTH, v.color, 5, 6, { up = true, life = 0.7 }) end
			end
			if p ~= lp and v and not waiters[p] and Flags.isOn("Pavio") then wait4(v, p) end
			local w = waiters[p]
			if w then w.till = nil end
		elseif was then
			floors[p] = nil
			local w = waiters[p]
			if w then w.till = now + 2.2 tchibum(0.5) end -- voltou: ele pula de alegria
		end
	end
	for p in floors do if not p.Parent then floors[p] = nil end end
	for p in dips do if not p.Parent then dips[p] = nil end end
	for p, w in waiters do
		if not p.Parent then w.till = w.till or now end
		if w.till and now > w.till then w.part:Destroy() waiters[p] = nil end
	end
end

-- ===== o laço =====
local function clearAll()
	table.clear(shows)
	endFilm()
	unmount()
	unhide()
	again, asked, heard, quiet = false, 0, 0, 0
end
local function look()
	local now, snap, s = os.clock(), Data.get(), Data.slot()
	for bb, h in hidden do -- ninguém fica invisível: passou da hora ou saiu do jogo
		if now > h.till or not bb.Parent then hidden[bb] = nil if bb.Parent then bb.Enabled = true end end
	end
	local acc = snap and snap.account
	local key = if s then tostring(acc and (acc.slotId or acc.lastSlot) or s.id) else nil
	if key ~= slotKey then
		if slotKey ~= nil then
			clearAll()
			score.rows, score.mine, score.known, wrote = {}, { n = 0, place = nil }, false, -math.huge
		end
		slotKey = key
	end
	local me = rootPos()
	if not s or not me then return end
	crowd(if away() then nil else view, now)
	boardTick(now, me)
	if not Flags.isOn("Well") then if view or film or #shows > 0 then clearAll() end return end
	if away() then return end
	local g = flat(me, W.Pos)
	local v = view
	if v and g > OUT and not film then unmount() v = nil
	elseif not v and g < IN then v = mount() end
	-- o que chegou enquanto a pessoa estava em outra coisa espera aqui, na ordem, e nunca se perde
	local show = shows[1]
	if show and not film and not waking and not busy() then
		table.remove(shows, 1)
		task.spawn(function()
			local ok, err = pcall(if show.kind == "back" then comeBack else giveBack, show)
			if not ok then warn("[Well] " .. show.kind .. ": " .. tostring(err)) endFilm() end
		end)
	end
	if not v or view ~= v then return end
	local open = isOpen(s)
	if v.open == nil or (v.open and not open) then dress(v, open, glowOf(s))
	elseif open and not v.open then
		if not waking and not busy() and not film then -- a cerimônia do Lume já acabou
			waking = true
			task.spawn(function()
				local ok, err = pcall(wake, v)
				waking = false
				if not ok then warn("[Well] acordar: " .. tostring(err)) if view == v then dress(v, true, glowOf(Data.slot())) end end
			end)
		end
	elseif open and v.color ~= glowOf(s) then dress(v, true, glowOf(s)) end -- outra chama: a cor é sempre a da última
	if again and g > 24 then again = false end
	button(v, s, now)
	if not v.open and not waking and g < 60 then snore(v, now) end
end
local saved = 0
local function frame(dt: number)
	local v = view
	if not v or inside() or (away() and not film) then return end
	local cam = workspace.CurrentCamera
	local gap = if cam then flat(cam.CFrame.Position, W.Pos) else 0
	saved += dt
	if gap > 90 and saved < 0.12 then return end -- longe, oito quadros por segundo bastam
	local step, now = saved, os.clock()
	saved = 0
	local down = 0
	for p in floors do if p ~= lp then down += 1 end end
	Art.airStep(v.air, step, now, v.boost * (1 + math.min(down, 3) * 0.5))
	if film == nil then breathe(v, now, step) end
	if gap < 60 or film then hang() end
	if v.open then
		-- a luz respira; com gente lá embaixo ela pisca um pouco, devagar (nunca com "menos clarão")
		local pulse = 0.5 + 0.5 * math.sin(now * 1.7)
		if down > 0 and not calmFlash() then pulse = pulse * 0.5 + 0.5 * (0.5 + 0.5 * math.sin(now * 5.3) * math.sin(now * 3.1)) end
		local dusk = Sense.lamps()
		v.light.Range = if dusk then 38 else 22
		local goal = (if dusk then 2.3 else 1.1) * (0.78 + 0.22 * pulse) * (if v.boost > 3 and not calmFlash() then 1.4 else 1)
		v.light.Brightness += (goal - v.light.Brightness) * math.min(1, step * 4)
		for i, p in v.beam do
			local clear = if dusk then 0.76 + i * 0.06 + (1 - pulse) * 0.05 else 1
			p.Transparency += (clear - p.Transparency) * math.min(1, step * 1.5)
		end
		for i, p in v.ripples do
			local k = math.sin(now * (1.6 + i * 0.23) + i * 1.9)
			p.CFrame = Art.At * ANG(0, i * math.pi / 2, 0) * CF(math.sin(now * 0.8 + i) * 0.3, 2.48 + k * 0.18, 1.63)
			if v.boost < 3 then p.Transparency = 0.45 - k * 0.25 end
		end
	end
	for _, w in waiters do
		local joy = if w.till then math.abs(math.sin(now * 9)) * 1.6 else 0
		w.part.Position = w.spot + V(0, joy + math.sin(now * 2.6 + w.spot.X) * 0.1, 0)
		w.lean.Rotation = if w.till then math.sin(now * 14) * 10 else (if w.spot.X < W.Pos.X then 24 else -24) + math.sin(now * 1.9) * 5
	end
end

-- a tela do fim fechou (WellController.onBack)
function M.back(how: any, data: any)
	if how == "best" then how, data = "rope", { record = true } end
	if type(how) ~= "string" then return end
	for i = #shows, 1, -1 do if shows[i].kind == "back" then table.remove(shows, i) end end -- só existe uma volta de cada vez
	table.insert(shows, 1, { kind = "back", how = how, data = data })
	if how ~= "left" then hide(lp, 3) end -- a cortina abre com o lugar vazio: é de dentro do poço que ela vem
	local n = if type(data) == "table" then tonumber(data.n) else nil
	if n and n > score.mine.n then score.mine = { n = n, place = nil } end
end
local function hear(m: any)
	if type(m) ~= "table" then return end
	if m.s == "jump" and type(m.who) == "table" then
		if Flags.isOn("Well") then plunge(m.who) end
	elseif m.s == "refund" then table.insert(shows, { kind = "refund", how = nil, data = m })
	elseif m.s == "board" then hearBoard(m) end
end

-- para os testes
function M.peek(): any return { view = view, film = film, shows = shows, hidden = hidden, waiters = waiters, floors = floors, score = score, lift = lift, again = again, waking = waking, boards = boards, gear = gear, quiet = quiet } end
function M.start()
	root = Instance.new("Folder") root.Name = "WellWorld" root.Parent = workspace
	local function known(tag: string, fn: (Instance) -> ())
		for _, i in CollectionService:GetTagged(tag) do fn(i) end
		CollectionService:GetInstanceAddedSignal(tag):Connect(function(i) task.defer(fn, i) end)
	end
	local function rig(i: Instance)
		if not i:IsA("BasePart") or gear[i] then return end
		gear[i] = i.CFrame
		if CollectionService:HasTag(i, "WellRope") then ropes[i] = i.Size end
	end
	known("WellBucket", rig) known("WellRope", rig)
	known("WellBoard", addBoard)
	Net.on("Well", hear)
	-- a cortina da luta cobre a tela no mesmo instante em que a arena existe: a queda acaba aí
	lp:GetAttributeChangedSignal("Arena"):Connect(function()
		if lp:GetAttribute("Arena") == nil then return end
		endFilm()
		unhide()
		chat += 1
		if quiet == math.huge then quiet = 0 end
	end)
	-- renasceu no meio de um filme de volta: o corpo novo manda
	lp.CharacterAdded:Connect(function() if film and film.kind == "back" then endFilm() end end)
	-- quem faz a parte de dentro avisa quando o painel do fim fechou. Sem ela, o poço da praça vive do mesmo jeito
	local ok, inside = pcall(function(): any return (require :: any)((script.Parent :: any).WellController) end)
	if ok and type(inside) == "table" and type(inside.onBack) == "function" then inside.onBack(M.back) end
	task.spawn(function()
		while true do
			task.wait(0.25)
			local good, err = pcall(look)
			if not good then warn("[Well] " .. tostring(err)) task.wait(3) end
		end
	end)
	RunService.RenderStepped:Connect(frame)
end
return M
