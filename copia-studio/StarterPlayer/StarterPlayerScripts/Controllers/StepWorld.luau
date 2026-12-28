--!strict
-- Os dez passos da Jornada no mapa: quem está lá, o que reage, o que se ouve e o que muda para sempre. O servidor decide (Plugins/StepService)
-- e avisa por "Step"; a tela 2D é do StepView; aqui estão o lugar, as falas de Configs/Steps em balão de quem fala, e as peças (Lib/StepArt).
-- Cena = o passo da vez, montada só perto dela. Marca que fica (tocha, catavento, baú, raiz) = sai de slot.steps, nunca de mensagem.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Sfx = require(Lib.Sfx)
local Songs = require(Lib.Songs)
local Fx = require(Lib.PixelFx)
local Fire = require(Lib.PixelFlame)
local Icons = require(Lib.Icons)
local Pixel = require(Lib.Pixel)
local Gen = require(Lib.SpriteGen)
local Sense = require(Lib.WorldSense)
local Balloon = require(Lib.Balloon)
local Animator = require(Lib.SpriteAnimator)
require(Lib.WorldPoses)
local Find = require(Lib.FindArt)
local Art = require(Lib.StepArt)
local S = require(RS.Shared.Configs.Steps)
local J = require(RS.Shared.Configs.Journey)
local W = require(RS.Shared.Configs.World)
local Road = require(RS.Shared.Configs.Road)
local Text = require(RS.Shared.Configs.Text)
local Flags = require(RS.Shared.Configs.Flags)
local R = require(RS.Shared.Logic.StepRules)
local Net = require(RS.Shared.NetClient)
local Data = require(script.Parent.DataController)
local Interact = require(script.Parent.Interact)
local World = require(script.Parent.WorldController)
local Pavio = require(script.Parent.PavioController)
local Marks = require(script.Parent.Landmarks)
local M = {}
local lp = Players.LocalPlayer
local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local GRAY, WIND, GOLD, BARK = rgb(150, 144, 150), rgb(214, 242, 255), rgb(255, 208, 92), rgb(140, 104, 76)

local IN, OUT = 122, 145 -- passos: a cena monta e desmonta. A chaminha se vê a 120
local HIDE, SHOW = 13, 17 -- a chaminha some para quem chegou e volta para quem se afastou
local LEAD = 25 -- o Pavio nunca corre mais à frente do que isto
local LATE = 1.6 -- segundos que uma mudança do save espera a mensagem dela, para a festa não ser pulada
local STALE = 14 -- fala que não coube na tela por tanto tempo não interessa mais
-- falas a mais de quem está preso, além das de Configs/Steps: quem está longe precisa ouvir alguém
local CALL = {
	cida = { S.ById.socorro.say.start[1], { pt = "Esta chaleira já derrubou coisa maior!", en = "This kettle has dropped bigger things than you!" }, { pt = "Alguém aí? Traz açúcar!", en = "Anybody there? Bring sugar!" } },
	nilo = { { pt = "Psiu! Aqui em cima! Não. MAIS em cima!", en = "Psst! Up here! No. MORE up!" }, { pt = "São três. Contei de novo. Ainda são três.", en = "There are three. I counted again. Still three." }, { pt = "Não olha para baixo. Era para mim, essa.", en = "Don't look down. That one was for me." } },
	pavio = { { pt = "Aqui! Eu sou a luzinha pulando!", en = "Over here! I'm the little light jumping!" }, { pt = "Vem! Eu espero. Estou esperando MUITO depressa.", en = "Come on! I'll wait. I'm waiting VERY fast." } },
}

type Anim = { t: number, secs: number, step: (number) -> (), done: (() -> ())?, own: any }
type Actor = { part: BasePart, bb: BillboardGui, an: any }
type View = {
	id: string, d: S.Def, n: number, folder: Folder, alive: boolean, closing: boolean, till: number, show: number, stale: number, hopped: boolean, low: number?,
	mark: BasePart, flame: BillboardGui, spot: Vector3?, lift: number, near: boolean, actors: { Actor },
	frame: ((number, number, Vector3) -> ())?, slow: ((number, Vector3) -> ())?, on: { [string]: (any) -> () }, off: (() -> ())?,
}
local view: View? = nil
local fresh: { [string]: boolean } = {} -- começo que ainda não teve a cena dele
local flown = "" -- papel que já fugiu ("mapa1"): a cena pode sair e voltar, e ele continua onde pousou
local anims: { Anim } = {}
local root: Folder
local steps: Folder -- a cena de agora
local keep: Folder -- o que fica
local BUILD: { [string]: (View, boolean) -> () } = {}

-- ===== ferramentas =====
local function rootPos(): Vector3?
	local r = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return if r then r.Position else nil
end
local function flat(a: Vector3, b: Vector3): number return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude end
local function level(a: Vector3, b: Vector3): Vector3
	local d = V(b.X - a.X, 0, b.Z - a.Z)
	return if d.Magnitude > 0.05 then d.Unit else Vector3.xAxis
end
local function away(): boolean return lp:GetAttribute("Arena") ~= nil or lp:GetAttribute("InBattle") ~= nil end
local function busy(): boolean
	return Interact.blocked() or lp:GetAttribute("Cinema") ~= nil or lp:GetAttribute("Telling") ~= nil or lp:GetAttribute("Naming") ~= nil
end
-- o chão (ou o alto de um muro) naquele ponto
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
local function ground(p: Vector3, from: number?, none: number?): Vector3
	local w = workspace:FindFirstChild("World")
	if w then ray.FilterDescendantsInstances = { w } end
	local hit = if w then workspace:Raycast(V(p.X, from or 6, p.Z), V(0, -14, 0), ray) else nil
	return V(p.X, if hit then hit.Position.Y else none or 0.55, p.Z)
end
-- o som mora no lugar: longe, mais baixo
local function vol(p: Vector3, reach: number): number
	local me = rootPos()
	return if me and not away() then math.clamp(1 - flat(me, p) / reach, 0, 1) else 0
end
local function snd(name: string, p: Vector3, reach: number, loud: number, tone: number?, jit: number?)
	local k = vol(p, reach) * loud
	if k > 0.02 then Sfx.play(name, jit or 0.03, k, tone or 1) end
end
local function note(midi: number, loud: number) if loud > 0.02 and not away() then Sfx.play("note", 0, loud, Art.tone(midi)) end end
local function run(own: any, secs: number, step: (number) -> (), done: (() -> ())?) table.insert(anims, { t = 0, secs = secs, step = step, done = done, own = own }) end
local function after(v: View, secs: number, fn: () -> ()) task.delay(secs, function() if v.alive then fn() end end) end
-- espera a pessoa voltar da luta, da conversa ou da cena. false = a cena acabou antes
local function calm(v: View, secs: number): boolean
	local t = os.clock()
	while v.alive and busy() and os.clock() - t < secs do task.wait(0.2) end
	return v.alive
end
local function smooth(k: number): number return k * k * (3 - 2 * k) end
local function arc(a: Vector3, b: Vector3, k: number, high: number): Vector3 return a:Lerp(b, k) + V(0, math.sin(k * math.pi) * high, 0) end

-- ===== falas: uma de cada vez, nunca por cima de conversa, cena, menu ou luta =====
type Line = { who: () -> BasePart?, text: S.T, at: number, far: boolean, lift: number, pitch: number, color: Color3? }
local lines: { Line } = {}
local quiet = 0
local function readTime(text: string): number return (utf8.len(text) or #text) * 0.0175 + Balloon.seconds(text) end
type Say = { lift: number?, pitch: number?, color: Color3?, far: boolean? }
local function say(who: (() -> BasePart?) | BasePart, text: S.T?, o: Say?)
	if not text then return end
	local q = o or {} :: Say
	local fn = if type(who) == "function" then who else function(): BasePart? return if (who :: BasePart).Parent then who :: BasePart else nil end
	table.insert(lines, { who = fn :: any, text = text, at = os.clock(), far = q.far == true, lift = q.lift or 3.4, pitch = q.pitch or 1, color = q.color })
end
-- o Pavio, ou o próprio lugar quando ele não está (chave desligada ou "guia calado")
local function spirit(v: View?): () -> BasePart?
	return function() return Pavio.mouth() or (if v and v.alive then v.mark else nil) end
end
local function wick(v: View?, text: S.T?) say(spirit(v), text, { lift = 2.2, pitch = 1.7, color = Fire.WARM[2] }) end
local function pump(now: number)
	local l = lines[1]
	if not l or now < quiet then return end
	if now - l.at > STALE and not away() then table.remove(lines, 1) return end
	if busy() then if away() then l.at = now end return end -- na luta o relógio da fala para
	local part = l.who()
	if part and part:FindFirstChild("Balloon") and now - l.at < 4 then return end -- quem vai falar está no meio de outra frase
	table.remove(lines, 1)
	if not part then return end
	local text = Text.pick(l.text)
	local secs = readTime(text)
	quiet = now + secs + 0.35
	Pavio.hold(secs + 1.5)
	Balloon.say(part, text, { lift = l.lift, pitch = l.pitch, color = l.color })
	local bb = part:FindFirstChild("Balloon")
	if l.far and bb then (bb :: BillboardGui).MaxDistance = 150 end
end
-- a criatura do passo cansou junto com a pessoa: o Pavio conta (Steps.Mercy.say, na ordem das derrotas)
local function mercy(m: any)
	local tired = tonumber(m.tired) or 0
	if tired > 0 then wick(view, S.Mercy.say[math.clamp(tired, 1, #S.Mercy.say)]) end
end

-- ===== gente em pixel =====
local function actor(v: View, spec: any, pos: Vector3, size: number, lift: number): Actor
	local part = Art.ghost(v.folder, "StepFolk", pos)
	local bb, an = Animator.billboard(part, spec, size, lift, spec.kind == "creature")
	bb.Parent = part
	local a: Actor = { part = part, bb = bb, an = an }
	table.insert(v.actors, a)
	return a
end
local function folk(v: View, id: string, feet: Vector3): Actor return actor(v, { kind = "trainer", appearance = Road.Meets[id].app }, feet + V(0, 3, 0), 6.2, 0.1) end
local function camRight(): Vector3
	local cam = workspace.CurrentCamera
	local r = if cam then cam.CFrame.RightVector else Vector3.xAxis
	return if Vector2.new(r.X, r.Z).Magnitude > 0.05 then V(r.X, 0, r.Z).Unit else Vector3.xAxis
end
local function turn(a: Actor, way: Vector3) local d = way:Dot(camRight()) if math.abs(d) > 0.15 then a.an:setMirror(d < 0) end end
local function walkOff(v: View, a: Actor, to: Vector3, secs: number)
	local from = a.part.Position
	turn(a, to - from)
	a.an:setBase("idle")
	a.an:play("walk")
	run(v, secs, function(k) a.part.Position = from:Lerp(to, k) end)
	after(v, secs - 0.7, function() UI.tween(a.bb, 0.7, { Size = UDim2.fromScale(0, 0) }) end)
end
-- a criatura deste passo que é minha e abre a luta
local function foeOf(id: string): BasePart?
	for _, c in CollectionService:GetTagged("Creature") do
		if c:GetAttribute("Step") == id and c:GetAttribute("Owner") == lp.UserId and c:GetAttribute("StepExtra") == nil and c:IsA("BasePart") then return c end
	end
	return nil
end

-- ===== o que fica no mapa =====
local slotKey: string? = nil
local torches: { Art.Kit } = {}
local roots: { Art.Root } = {}
local rootsOpen = false -- a festa das raízes já começou
local chest: { k: Find.Piece, open: boolean }? = nil
local spun: { [number]: boolean } = {} -- cataventos que já giram nesta tela
local inside: { [number]: boolean } = {}
local wants: { [string]: number } = {} -- mudança do save que está esperando a mensagem dela
-- a luta do passo acabou bem: a festa dele espera o painel da vitória fechar e a Lembrança da luta ser escolhida. Antes ela passava inteira atrás da janela.
-- A Lembrança que é prêmio do próprio passo vem depois da festa (StepView segura a escolha pelo atributo StepParty)
local held: { m: any, at: number, free: number }? = nil
local HOLD = 90 -- segundos: quem largou a escolha aberta não segura a festa para sempre
local function offers(m: any): boolean return R.fromFight(Data.slot(), m.id) end
local sad = 0
local function vaneHub(i: number): Vector3 local p = W.Marks["vane" .. i].pos return V(p.X, 8.2 + i * 0.8, p.Z + 0.9) end
local function vaneNote(i: number): Art.Note return Art.Stones[S.Melody[i]] end
local function settled(key: string, now: number, alive: boolean): boolean
	wants[key] = wants[key] or now
	if alive and view and (view.closing or held) then return false end -- a festa ainda vai chegar nessa parte
	return not alive or now - (wants[key] :: number) > LATE
end
local function forget()
	for _, k in torches do k.model:Destroy() end
	for _, r in roots do r.kit.model:Destroy() end
	if chest then chest.k.model:Destroy() end
	for _, m in CollectionService:GetTagged("Mover") do for _, p in m:GetChildren() do if p.Name == "StepRibbon" then p:Destroy() end end end
	torches, roots, chest, rootsOpen = {}, {}, nil, false
	table.clear(spun) table.clear(inside) table.clear(wants) table.clear(Marks.vanes)
end
local function lightTorch(i: number, loud: boolean)
	local k = torches[i]
	if not k or Art.lit(k) then return end
	Art.light(k, Fire.WARM)
	if not loud then return end
	local p = k.parts[5].Position
	snd("open", p, 60, 1, 0.7) snd("hit", p, 60, 0.5, 1.7) -- "fuup"
	note(Art.Rise[i], 0.9) after(view :: View, 0.13, function() note(Art.Rise[i] + 12, 0.35) end)
	Fx.ring(p, Fire.WARM[2], 9)
	Fx.burst(p + V(0, 1, 0), Fire.WARM[2], 18, 11, { up = true, life = 1 })
	Fx.burst(p + V(0, 0.6, 0), Fire.WARM[3], 8, 7, { life = 0.5 })
end
local function ribbons()
	for _, m in CollectionService:GetTagged("Mover") do
		local hub = m:GetAttribute("Hub")
		if m.Name ~= "Vane" or typeof(hub) ~= "CFrame" then continue end
		for i in spun do if flat(hub.Position, vaneHub(i)) < 2 then Art.ribbons(m, i, vaneNote(i).color) end end
	end
end
-- o catavento solta a voz: nota, brilho e um empurrão
local function sing(i: number, loud: number, drop: number?)
	local p, n = vaneHub(i), vaneNote(i)
	note(n.midi - (drop or 0), loud)
	Marks.kicks[i] = 0.7
	Fx.burst(p, n.color, 7, 9, { life = 0.6 })
end
local function spin(i: number, loud: boolean)
	if spun[i] then return end
	spun[i] = true
	inside[i] = true -- acabou de cantar: só canta de novo para quem sair e voltar
	Marks.vanes[i] = "free"
	ribbons()
	if not loud then return end
	local p, n = vaneHub(i), vaneNote(i)
	snd("hold", p, 70, 0.5, 0.5) -- o rangido que vira nota
	Marks.kicks[i] = 1.6
	task.delay(0.45, function()
		if not spun[i] then return end
		note(n.midi, 1) note(n.midi + 7, 0.35) note(n.midi + 12, 0.4)
		Fx.ring(p, n.color, 16)
		Fx.burst(p, n.color, 22, 14, { life = 0.9 })
		snd("open", p, 80, 0.8, 0.8)
	end)
end
local function openChest(loud: boolean)
	local c = chest
	if not c or c.open then return end
	c.open = true
	local k = c.k
	if not loud then Find.pose(k, Find.OPEN) return end
	local p = k.base.Position
	run(nil, 0.45, function(t) if k.model.Parent then Find.pose(k, 0, ANG(0, 0, math.sin(t * 24) * 0.05 * t) * CF(0, t * 0.12, 0)) end end, function()
		if not k.model.Parent then return end
		snd("break_", p, 60, 0.35, 1.7) snd("reveal", p, 60, 0.7, 1.2)
		local l = Art.glow(k.root, GOLD, 22, 2.4)
		Fx.burst(p + V(0, 2, 0), GOLD, 26, 14, { up = true, life = 1 })
		run(nil, 0.4, function(t) if k.model.Parent then Find.pose(k, Find.OPEN * (1 - (1 - t) ^ 3) + math.sin(t * math.pi) * 14) end end, function() if k.model.Parent then Find.pose(k, Find.OPEN) end end)
		task.delay(3, function() if l.Parent then UI.tween(l, 1, { Brightness = 0.5, Range = 9 }) end end)
	end)
end
local function unroll()
	if rootsOpen then return end
	rootsOpen = true
	for i, r in roots do
		task.delay(i * 0.3, function()
			if not r.kit.model.Parent then return end
			snd("hold", r.base.Position, 70, 0.35, 0.55 + i * 0.05) snd("step", r.base.Position, 70, 1.6, 0.5)
			Fx.burst(r.base.Position + V(0, 1, 0), BARK, 8, 8, { life = 0.6 })
			run(nil, 0.7, function(k) Art.uncurl(r, smooth(k) + math.sin(k * math.pi) * 0.12) end, function()
				run(nil, 3, function(k) Art.uncurl(r, 1, 0, smooth(k) * 4.5) end) -- e a terra engole
			end)
		end)
	end
end
-- quatro vezes por segundo: o mapa fica igual ao save, com ou sem mensagem
local function tend(now: number, slot: any, me: Vector3)
	if away() then return end -- na arena nada some nem se completa: o baú se desmontava lá e voltava aberto, antes da festa dele
	local wins = type(slot.stats) == "table" and slot.stats.bossWins or {}
	local function beaten(b: string): boolean return (tonumber(wins[b]) or 0) >= 1 end
	local at = view
	-- tochas da rua velha
	local far = math.huge
	local P = S.ById.fuga.places
	for _, p in P do far = math.min(far, flat(me, p)) end
	if #torches == 0 and far < 90 then for i, p in P do torches[i] = Art.torch(keep, CF(ground(p)) * ANG(0, i * 1.1, if i % 2 == 0 then 0.05 else -0.05)) end
	elseif #torches > 0 and far > 104 then for _, k in torches do k.model:Destroy() end torches = {} end
	local lit = if beaten("boss1") then #P else R.count(slot, "fuga")
	for i, k in torches do if i <= lit and not Art.lit(k) and settled("torch" .. i, now, at ~= nil and at.id == "fuga") then lightTorch(i, false) end end
	if #torches > 0 and now > sad and far < 60 and not away() then -- apagada, ela só suspira
		sad = now + 1.1
		for i, k in torches do if not Art.lit(k) and (math.floor(now) + i) % 3 == 0 then Fx.burst(k.parts[5].Position + V(0, 0.5, 0), GRAY, 2, 4, { up = true, life = 1.2 }) end end
	end
	-- raízes na entrada da toca: só desenho, nunca prendem ninguém
	local gate = Art.Gate.a:Lerp(Art.Gate.b, 0.5)
	local shut = not beaten("boss2") and not R.done(slot, "pedras")
	local d = flat(me, gate)
	if shut and #roots == 0 and d < IN then roots = Art.roots(keep) rootsOpen = false
	elseif #roots > 0 and (d > OUT or not shut and settled("roots", now, at ~= nil and at.id == "pedras") and not (at and at.id == "pedras")) then
		for _, r in roots do r.kit.model:Destroy() end
		roots = {}
	end
	-- cataventos
	for i, id in { "ninho", "corrida", "vento", "bau", "melodia" } do
		if spun[i] then continue end
		if (R.done(slot, id) or beaten("boss3")) and settled("vane" .. i, now, at ~= nil and at.id == id) then spin(i, false) else Marks.vanes[i] = "still" end
	end
	ribbons()
	for i in spun do
		local gap = flat(me, vaneHub(i))
		if gap < 13 and not inside[i] and not busy() then inside[i] = true sing(i, 0.7) elseif gap > 20 then inside[i] = nil end
	end
	-- baú do quarto catavento: fechado no passo dele, aberto para sempre depois
	local B = S.ById.bau
	local done = R.done(slot, "bau")
	local want = flat(me, B.places[1]) < IN and (done or at ~= nil and at.id == "bau")
	if want and not chest then
		chest = { k = Find.chest(ground(B.places[1]), 0, nil), open = false }
		;(chest :: any).k.model.Parent = keep
		if done and settled("bau", now, at ~= nil and at.id == "bau") then openChest(false) end
	elseif chest and not want then chest.k.model:Destroy() chest = nil
	elseif chest and done and settled("bau", now, at ~= nil and at.id == "bau") then openChest(false) end
end

-- ===== a cena da vez =====
local function unmount()
	local v = view
	if not v then return end
	view = nil
	v.alive = false
	Pavio.lead = nil
	table.clear(World.raise)
	if v.off then pcall(v.off) end
	for i = #anims, 1, -1 do if anims[i].own == v then table.remove(anims, i) end end
	for _, a in v.actors do Balloon.hush(a.part, true) a.an:untrack() end
	Balloon.hush(v.mark, true)
	for _, p in v.folder:GetDescendants() do if p:IsA("BasePart") then Balloon.hush(p, true) end end
	v.folder:Destroy()
end
local function finish(v: View, secs: number, show: number?) -- a cena do fim ainda tem tanto para mostrar; show = depois disto já se pode abrir outra coisa por cima
	v.closing = true
	v.till = os.clock() + secs
	v.show = os.clock() + (show or secs)
end
-- parada no começo e nada começou (perdeu a corrida, fechou a pergunta, uma tela interrompeu a roda): um botão recomeça, sem sair e voltar
local function again(v: View, verb: () -> S.T, reach: number): (boolean, number, Vector3) -> ()
	local since, post = 0, nil :: BasePart?
	return function(idle, now, me)
		if not idle or v.closing or away() or Interact.blocked() or flat(me, v.d.places[1]) > reach then
			since = 0
			if post then post:Destroy() post = nil end
			return
		end
		if since == 0 then since = now end
		if post or now - since < 1.2 then return end
		local p = Art.ghost(v.folder, "StepAgain", ground(v.d.places[1]) + V(0, 2.4, 0))
		local t = verb()
		local pp = Instance.new("ProximityPrompt")
		pp.Name = "Again" pp.HoldDuration = 0 pp.RequiresLineOfSight = false pp.Style = Enum.ProximityPromptStyle.Custom
		pp.MaxActivationDistance = reach + 4
		pp.ActionText = t.pt
		pp:SetAttribute("Pt", t.pt) pp:SetAttribute("En", t.en) pp:SetAttribute("Tint", WIND)
		pp.Triggered:Connect(function() Net.fire("StepAct", { id = v.id, what = "go" }) end)
		pp.Parent = p
		post = p
	end
end
local function mount(id: string, n: number, new: boolean)
	local d = S.ById[id]
	local f = Instance.new("Folder")
	f.Name = "Step_" .. id
	f.Parent = steps
	local mark = Art.ghost(f, "StepMark", d.places[1])
	local hopped = flown == id .. n
	local spot = R.place(id, n, hopped)
	local colors = J.Flames[d.chapter].colors
	local flame = Fire.attach(mark, 2.6, 3.8, 0, colors)
	flame.Enabled = false
	local v: View = {
		id = id, d = d, n = n, folder = f, alive = true, closing = false, till = 0, show = 0, stale = 0, hopped = hopped, low = ground(spot or d.places[1]).Y,
		mark = mark, flame = flame, spot = spot, lift = 8, near = true, actors = {}, frame = nil, slow = nil, on = {}, off = nil,
	}
	view = v
	BUILD[if BUILD[id] then id else d.kind](v, new)
end

-- ---------- 1. fuga ----------
-- o filme: a câmera sobe até a clareira. O Forjão de costas, martelando, com a chama laranja presa no martelo. Um toque pula
local function clearing(v: View)
	local cam, body = workspace.CurrentCamera, lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not cam or not body or busy() or cam.CameraType ~= Enum.CameraType.Custom then return end
	local at = ground(W.Bosses.boss1.pos)
	local set = Instance.new("Folder")
	set.Name = "StepFilm" set.Parent = v.folder
	-- o Chefe do mapa sai de cena enquanto o de costas trabalha
	local real: GuiObject? = nil
	for _, c in CollectionService:GetTagged("Creature") do
		if c:GetAttribute("Boss") == "boss1" and c:IsA("BasePart") then
			local drawn = World.drawn(c)
			local bb = drawn and drawn:FindFirstChildOfClass("BillboardGui")
			real = if bb then bb:FindFirstChildOfClass("Frame") else nil
		end
	end
	if real then real.Visible = false end
	local size = 13
	local spec: any = { kind = "creature", species = "forjao" }
	local actorPart = Art.ghost(set, "StepSmith", at + V(-1.5, size / 2, 0))
	local bb = Instance.new("BillboardGui")
	bb.Name = "Back" bb.Size = UDim2.fromScale(size, size) bb.LightInfluence = 0 bb.MaxDistance = 300 bb.Adornee = actorPart bb.Parent = actorPart
	local hold = UI.frame(bb, { Size = UDim2.fromScale(1, 1), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), BackgroundTransparency = 1 })
	Pixel.render(Art.behind(Gen.grid(spec, "stand", "open", 1), "b", "KWGnqpijklmr"), Gen.palette(spec), hold)
	local anvil = Art.anvil(set, CF(at + V(8.2, 0, 1.4)))
	local core = anvil.parts[3].Position
	local grip = CF(at + V(3.4, 5, 1.6))
	local hammer = Art.hammer(set, grip)
	local flame = J.Flames[1].colors
	Fire.attach(hammer.parts[3], 3.4, 4.8, 0.6, flame)
	Art.glow(hammer.parts[3], flame[2], 40, 2.2)
	local ang, strikes = 0.35, { 1.15, 1.95 }
	local gui = UI.gui("StepFilm", 40)
	local bars = {}
	for i = 0, 1 do bars[i + 1] = UI.frame(gui, { Size = UDim2.new(1, 0, 0, 0), AnchorPoint = Vector2.new(0, i), Position = UDim2.fromScale(0, i), BackgroundColor3 = Color3.new(0, 0, 0) }) UI.tween(bars[i + 1], 0.3, { Size = UDim2.new(1, 0, 0, 30) }) end
	UI.label(gui, if Text.lang == "en" then "Tap to skip" else "Toque para pular", { Size = UDim2.fromOffset(200, 18), Position = UDim2.new(1, -212, 0, 6), TextSize = 12, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = UI.T.dim })
	local skipped = false
	local tap = UserInputService.InputBegan:Connect(function(i: InputObject)
		local t = i.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch or i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.Return or i.KeyCode == Enum.KeyCode.ButtonA or i.KeyCode == Enum.KeyCode.ButtonB then skipped = true end
	end)
	lp:SetAttribute("Cinema", true)
	local home, from = cam.CFrame.Rotation + (cam.CFrame.Position - body.Position), cam.CFrame
	cam.CameraType = Enum.CameraType.Scriptable
	local look = at + V(2, 7, 0)
	local t0, struck = os.clock(), 0
	local ok, err = pcall(function()
		while v.alive and not away() do
			RunService.RenderStepped:Wait()
			local t = os.clock() - t0
			if t >= 2.5 or (skipped and t > 0.15) then break end
			local eye = CFrame.lookAt(at + V(5, 13.5, 30) - V(0, 0, 2.4) * math.clamp((t - 0.9) / 1.6, 0, 1), look)
			local k = smooth(math.min(1, t / 0.95))
			local pos = arc(from.Position, eye.Position, k, 9)
			cam.CFrame = from:Lerp(eye, k).Rotation + pos
			-- sobe devagar, desce de uma vez e a chama salta
			local next = strikes[struck + 1]
			if next then
				local w = t - (next - 0.62)
				if w > 0 then ang = if w < 0.46 then 0.35 + smooth(w / 0.46) * 0.75 else 1.1 - math.min(1, (w - 0.46) / 0.12) ^ 2 * 2.25 end
				if t >= next then
					struck += 1
					Sfx.play("anvil", 0.03, 3, 0.9) Sfx.play("hit", 0.03, 0.8, 0.55)
					Fx.burst(core + V(0, 0.6, 0), flame[2], 18, 12, { up = true, life = 0.7 })
					hold.Size = UDim2.fromScale(1.05, 0.93)
					UI.tween(hold, 0.3, { Size = UDim2.fromScale(1, 1) })
				end
			else ang += (0.35 - ang) * 0.12 end
			Art.move(hammer, grip * ANG(0, 0, ang))
		end
	end)
	if not ok then warn("[StepWorld] filme: " .. tostring(err)) end
	tap:Disconnect()
	if real and real.Parent then real.Visible = true end
	-- a volta: curta, e só se a câmera ainda for desta cena
	if not away() then
		local a, b0 = cam.CFrame, os.clock()
		repeat
			RunService.RenderStepped:Wait()
			local k = math.min(1, (os.clock() - b0) / 0.45)
			if away() or not body.Parent then break end
			cam.CFrame = a:Lerp(home + body.Position, smooth(k))
		until k >= 1
	end
	if not away() then cam.CameraType = Enum.CameraType.Custom end
	set:Destroy()
	gui:Destroy()
	lp:SetAttribute("Cinema", nil)
end

function BUILD.fuga(v, new)
	local P = v.d.places
	local pos: Vector3? = nil
	local stop: Vector3? = nil
	local born, spark, since, call, dive = os.clock(), 0, os.clock(), 0, 0
	local cup: Vector3? = nil
	v.lift = 9
	if new then
		wick(v, v.d.say.start[1])
		task.delay(0.1, function() Sfx.play("cry", 0.03, 1, 1.5) Sfx.play("click", 0.02, 0.8, 1.6) end)
	end
	-- a próxima parada: a tocha da vez ou, se ela está longe, um ponto a menos de 25 passos da pessoa
	local function aim(me: Vector3): Vector3
		local p = P[math.min(v.n + 1, #P)]
		local d = flat(me, p)
		if d <= LEAD then return ground(p) + level(p, me) * 2.2 + V(0, 3, 0) end
		return ground(me + level(me, p) * (LEAD - 3)) + V(0, 3.4, 0)
	end
	Pavio.lead = function(me, cur, dt)
		local now = os.clock()
		if v.closing and not cup then Pavio.lead = nil return nil end
		pos = pos or cur or me + V(0, 2, 0)
		if flat(me, pos :: Vector3) > 45 then pos = me + V(0, 2, 0) stop = nil end -- ela viajou: ele chega junto
		local at = pos :: Vector3
		if new and now - born < 1.25 then -- o susto: pula, treme e só então dispara
			local k = now - born
			return me + camRight() * 2.6 + V(math.sin(now * 46) * (if k < 0.7 then 0.16 else 0), 1.7 + math.sin(math.min(1, k / 0.4) * math.pi) * 2.6, 0)
		end
		local goal: Vector3
		if cup and now < dive then goal = cup -- mergulha no pavio da tocha
		else
			cup = nil
			local s = stop
			local torch = P[math.min(v.n + 1, #P)]
			local gap = if s then flat(me, s) else math.huge
			if not s or (gap < 10 and flat(s, torch) > 4) or gap > LEAD + 7 then
				local back = s ~= nil and gap > LEAD + 7
				stop = aim(me)
				since = now
				if not back and vol(at, 60) > 0 and s then Sfx.play("dodge", 0.05, 0.5, 1.4) end
				call = if back then now else call
			end
			goal = stop :: Vector3
			-- parado e ninguém veio: pula e chama
			local wait = now - since
			if wait > 5 then
				goal += V(0, math.abs(math.sin(now * 7)) * 1.8, 0)
				if now - call > 13 and flat(me, at) > 12 and not busy() then
					call = now
					Sfx.play("talk", 0.05, 1, 2)
					Fx.ring(at, Fire.WARM[2], 6)
					wick(v, CALL.pavio[math.random(1, #CALL.pavio)])
				end
			else goal += V(0, math.sin(now * 3) * 0.25, 0) end
		end
		local d = goal - at
		local fast = math.min(40, 6 + d.Magnitude * 5) * dt
		at = if d.Magnitude <= fast then goal else at + d.Unit * fast
		pos = at
		if d.Magnitude > 2.5 and now > spark then
			spark = now + (if Sense.less() then 0.16 else 0.06)
			Fx.burst(at, Fire.WARM[2 + math.random(0, 1)], 3, 4, { life = 0.5 })
		end
		return at
	end
	v.on.touch = function(m)
		local i = math.clamp(tonumber(m.i) or v.n, 1, #P)
		local k = torches[i]
		stop = nil
		if k then cup, dive = k.parts[5].Position + V(0, 0.8, 0), os.clock() + 0.5 end
		after(v, 0.32, function()
			lightTorch(i, true)
			since = os.clock()
			if i < #P then wick(v, v.d.say.touch[i]) end
		end)
		if i < #P then return end
		-- a quinta: ela vê o que quer
		finish(v, 40)
		lp:SetAttribute("StepFilm", true) -- o cartão do prêmio (StepView) espera por isto
		task.spawn(function()
			task.wait(1)
			if calm(v, 12) then clearing(v) end -- o nome do lugar ou uma conversa estava na tela: o filme espera
			lp:SetAttribute("StepFilm", nil)
			if not v.alive then return end
			wick(nil, v.d.say.touch[i])
			v.till = os.clock() + 0.2
		end)
	end
	v.on.done = function() if not v.closing then finish(v, 1) end end
end

-- ---------- 2. socorro ----------
function BUILD.socorro(v, new)
	local d = v.d
	local who = (d.who :: any).pos :: Vector3
	local top = V(who.X, 3.75, who.Z) -- o alto do muro (Map/Wilds, TeaWall). Medido na hora, dava o chão se o muro ainda não tinha chegado
	local along = CFrame.Angles(0, math.rad(6), 0).RightVector
	local cida = folk(v, "cida", top)
	local kettle = Art.kettle(v.folder, CF(top + V(1.5, 3, 0)))
	local x, dir, rest, swing, beat, call = 0, 1, 0, -9, os.clock() + 2, os.clock() + (if new then 0 else 3)
	local state, line = "wall", 1
	v.lift = 11
	local function mouth(): BasePart? return if cida.part.Parent then cida.part else nil end
	local VOICE: Say = { lift = 3.6, pitch = 1.1, far = true }
	v.frame = function(dt, now)
		if state == "wall" then
			if now > rest then
				x += dir * 2.3 * dt
				if math.abs(x) >= 1.7 then x, dir, rest = math.clamp(x, -1.7, 1.7), -dir, now + 0.7 cida.an:play("idle")
				elseif cida.an.pose ~= "walk" then turn(cida, along * dir) cida.an:play("walk") end
			end
			cida.part.Position = top + along * x + V(0, 3, 0)
		end
		-- a chaleira anda com a mão e, na hora de brandir, dá a volta por cima
		local right, k = camRight(), math.clamp((now - swing) / 0.7, 0, 1)
		local face = if cida.an.mirror then -1 else 1
		local whirl = if k < 1 then math.sin(k * math.pi) else 0
		local front = right:Cross(Vector3.yAxis) * 1.1 -- para o lado da câmera: não some atrás do desenho dela
		local p = cida.part.Position + right * face * (2.2 + whirl * 1.1) + front + V(0, -0.6 + whirl * 2.9, 0)
		Art.move(kettle, CFrame.fromMatrix(p, right * face, Vector3.yAxis) * ANG(0, 0, math.sin(now * 5) * 0.06 - whirl * 1.1))
	end
	v.slow = function(now, me)
		if state ~= "wall" or away() then return end
		local src = foeOf(d.id)
		if src and now > beat and src:GetAttribute("Engaged") ~= true and flat(me, who) < 80 then
			-- a Fagulha tenta subir; a chaleira responde
			beat = now + 3.4 + math.random()
			local way = level(src.Position, who)
			World.act(src, "attack", way:Dot(camRight()) > 0, way * 1.7 + V(0, 1.6, 0), 0.4)
			after(v, 0.25, function()
				if state ~= "wall" then return end
				swing, rest = os.clock(), os.clock() + 1.1
				turn(cida, src.Position - who)
				cida.an:play("wave")
				snd("dodge", who, 60, 0.6, 0.8)
				Fx.burst(kettle.at.Position + V(0, 1.4, 0), rgb(236, 240, 246), 6, 6, { up = true, life = 0.9 })
			end)
			after(v, 0.55, function() snd("cry", who, 60, 0.6, 1.4) end)
		end
		if now > call and flat(me, who) < 115 and not away() and not v.closing then
			call = now + 13 + math.random() * 5
			say(mouth, CALL.cida[line], VOICE)
			line = line % #CALL.cida + 1
			swing = now
			snd("grunt", who, 115, 1.6, 1.45)
		end
	end
	v.on.lost = function(m) call = os.clock() + 14 say(mouth, d.say.lost[1], VOICE) mercy(m) end
	v.on.done = function()
		finish(v, 60)
		task.spawn(function()
			if not calm(v, 40) then return end
			task.wait(0.4)
			local me = rootPos()
			if not me or not v.alive then finish(v, 0) return end
			state = "down"
			local a = cida.part.Position
			local b = ground(who + V(-0.6, 0, 4.9)) + V(0, 3, 0) -- do lado da pessoa, sem ficar em cima dela
			turn(cida, me - a)
			cida.an:play("dodge")
			snd("open", a, 60, 0.5, 1.5)
			run(v, 0.55, function(k) cida.part.Position = arc(a, b, k, 2.4) end, function()
				Fx.dust(b - V(0, 2.6, 0), 1, 4) Fx.dust(b - V(0, 2.6, 0), -1, 4)
				snd("step", b, 60, 2, 0.8)
				cida.an:play("victory")
			end)
			task.wait(1)
			if not v.alive then return end
			cida.an:play("talk")
			local total = 0
			for _, l in d.say.done do say(mouth, l, { lift = 3.6, pitch = 1.1 }) total += readTime(Text.pick(l)) + 0.7 end
			task.wait(total)
			if not v.alive then return end
			cida.an:setBase("idle") cida.an:play("wave")
			task.wait(1)
			if not v.alive then return end
			walkOff(v, cida, b + V(7, 0, 14), 3.6)
			for _, p in kettle.parts do UI.tween(p, 3.4, { Transparency = 1 }) end
			finish(v, 3.7, 0.9)
		end)
	end
end

-- ---------- 3. mapa ----------
function BUILD.mapa(v)
	local d = v.d
	local kit: Art.Kit? = nil
	local base, flying, rustle, glint, size = Vector3.zero, false, 0, 0, 1
	v.lift = 4.6
	local function put()
		if kit then kit.model:Destroy() kit = nil end
		if v.n >= d.total then v.spot = nil return end
		local p = R.place(d.id, v.n, v.hopped) :: Vector3
		v.spot = p
		base = ground(p) + V(0, 2.7, 0)
		local k = Art.paper(v.folder, CF(base))
		Art.glow(k.parts[1], rgb(255, 232, 170), 16, 1.5)
		kit = k
		Fx.burst(base, rgb(255, 240, 200), 10, 7, { up = true, life = 0.8 })
		snd("page", base, 80, 6, 0.9)
	end
	put()
	v.frame = function(_, now)
		local k = kit
		if not k or flying then return end
		-- pendurado no vento: balança e quase vai
		Art.move(k, CF(base + V(0, math.sin(now * 1.9) * 0.28, 0)) * ANG(math.sin(now * 2.7) * 0.2, math.sin(now * 0.9) * 0.55, math.sin(now * 2.1) * 0.24))
	end
	v.slow = function(now, me)
		if not kit or flying or away() then return end
		local g = flat(me, base)
		if now > rustle then rustle = now + 1.5 + math.random() * 1.2 snd("page", base, 60, 6, 1.1 + math.random() * 0.5) end
		if now > glint and g < 110 then glint = now + 0.9 Fx.burst(base + V(math.random() - 0.5, 0.8, 0.3), rgb(255, 246, 214), 3, 5, { up = true, life = 0.8 }) end
	end
	v.on.hop = function(m)
		local k = kit
		if not k then return end
		v.hopped, flying = true, true
		local secs = tonumber(m.secs) or S.Hop
		local a, b = base, ground(m.to) + V(0, 2.7, 0)
		v.spot = m.to
		Sfx.play("open", 0.03, 1, 1.5) task.delay(0.16, function() Sfx.play("dodge", 0.03, 0.8, 0.7) end)
		for i = 0, 4 do after(v, 0.1 + i * 0.13, function() note(84 + i * 2 - (if i > 2 then (i - 2) * 5 else 0), 0.22) end) end -- o assobio sobe e cai
		local nth = 0 -- cada fuga tem a sua fala
		for i in d.hops :: any do if i <= v.n + 1 then nth += 1 end end
		wick(v, d.say.hop[math.clamp(nth, 1, #d.say.hop)])
		local leaves, trail = {}, {}
		for i = 1, if Sense.less() then 3 else 6 do leaves[i] = Art.leaf(v.folder, i) end
		run(v, secs * 0.86, function(t)
			local e = smooth(t)
			local p = arc(a, b, e, 7.5) + V(math.sin(t * 13) * 0.8, 0, 0)
			table.insert(trail, 1, p)
			Art.move(k, CF(p) * ANG(math.sin(t * 17) * 0.9, t * 9, math.cos(t * 12) * 0.6))
			for i, l in leaves do
				local q = trail[math.min(#trail, i * 3)]
				l.CFrame = CF(q + V(math.sin(t * 20 + i) * 0.7, math.cos(t * 16 + i * 2) * 0.6 - 0.4, 0)) * ANG(t * 14 + i, i, t * 9)
			end
		end, function()
			-- pousa quicando duas vezes
			snd("page", b, 60, 7, 0.8)
			run(v, secs * 0.36, function(t) local h = if t < 0.6 then math.sin(t / 0.6 * math.pi) * 1.5 else math.sin((t - 0.6) / 0.4 * math.pi) * 0.5 Art.move(k, CF(b + V(0, h, 0)) * ANG(h * 0.3, t * 2, h * 0.2)) end, function()
				base, flying = b, false
				Fx.dust(b - V(0, 1.6, 0), 1, 3)
			end)
			for _, l in leaves do
				local to = ground(l.Position)
				UI.tween(l, 0.9, { Position = to + V(0, 0.1, 0) })
				after(v, 1.4, function() l:Destroy() end)
			end
		end)
	end
	v.on.touch = function(m)
		local i = math.clamp(tonumber(m.i) or v.n, 1, d.total)
		v.hopped, flying = false, false
		local k, a = kit, base
		kit, v.spot = nil, nil
		-- abre para ler, dobra em quatro e voa para o bolso
		local ghost = Art.ghost(v.folder, "StepNote", a)
		say(ghost, d.say.touch[i], { lift = 2.2, pitch = 1.15, color = rgb(250, 240, 214) })
		after(v, 9, function() ghost:Destroy() end)
		Sfx.play("page", 0.02, 7, 1) note(Art.Rise[i], 0.8)
		if k then
			local face = CFrame.fromMatrix(a, camRight(), Vector3.yAxis)
			run(v, 0.45, function(t) Art.move(k, face * CF(0, smooth(t) * 1.2, 0) * ANG(0, (1 - t) * 3, 0)) end, function()
				Fx.burst(a + V(0, 1.2, 0), GOLD, 12, 8, { life = 0.6 })
				for _, p in { k.parts[2], k.parts[3], k.parts[4], k.parts[5] } do p.Transparency = 1 end
				local from = a + V(0, 1.2, 0)
				run(v, 0.5, function(t)
					local me = rootPos() or from
					local half = 1 - t * 0.75
					k.parts[1].Size = V(2.5 * half, 3 * (if t > 0.35 then half * 0.6 else half), 0.1)
					Art.move(k, CF(arc(from, me + V(0, 0.8, 0), t * t, 2)) * ANG(t * 5, t * 7, 0))
				end, function()
					k.model:Destroy()
					Sfx.play("reveal", 0.02, 0.5, 1.4)
				end)
			end)
		end
		size += 1
		if i < d.total then after(v, 0.9, put) end
	end
	v.on.done = function() finish(v, 9) end
end

-- ---------- 4. arvore ----------
function BUILD.arvore(v)
	local d = v.d
	local seat = Art.Seat
	local nilo = folk(v, "nilo", seat)
	nilo.an:setBase("sit")
	local shins = {}
	for i = 1, 2 do
		local k = Art.kit(v.folder, "StepLeg", CF(seat))
		Art.add(k, 0, -0.75, 0, 0.5, 1.4, 0.5, rgb(84, 66, 74)) Art.add(k, 0.16, -1.55, 0, 0.84, 0.42, 0.56, rgb(58, 40, 48))
		shins[i] = k
	end
	local leaf: BasePart? = nil
	local up, drop, call, line, poke = true, 0, os.clock() + 1.5, 1, os.clock() + 2
	v.lift = 17
	local function mouth(): BasePart? return if nilo.part.Parent then nilo.part else nil end
	v.frame = function(_, now)
		if not up then return end
		-- balança no galho e as pernas vão uma para cada lado
		nilo.part.Position = seat + V(math.sin(now * 1.3) * 0.12, 3, 0)
		local right = camRight()
		local face = if nilo.an.mirror then -1 else 1
		for i, k in shins do Art.move(k, CFrame.fromMatrix(seat + right * face * (0.75 + i * 0.62) + V(0, 0.55, 0.95), right * face, Vector3.yAxis) * ANG(0, 0, math.sin(now * 3.1 + i * 1.7) * 0.55)) end
	end
	v.slow = function(now, me)
		if not up or away() then return end
		local g = flat(me, d.places[1])
		if g < 60 then turn(nilo, me - seat) end
		if now > drop and g < 70 then -- uma folha cai, porque ele se mexeu
			drop = now + 2.6
			local l = leaf or Art.leaf(v.folder, 2)
			leaf = l
			local a = seat + V(math.random(-3, 3), 4, math.random(0, 2))
			local b = ground(V(a.X, 0, a.Z + 1))
			run(v, 2.3, function(t) l.CFrame = CF(a:Lerp(b + V(0, 0.1, 0), t) + V(math.sin(t * 9) * 1.2, 0, 0)) * ANG(math.sin(t * 9) * 0.6, t * 4, 0) end)
		end
		if now > call and g < 95 and not away() and not v.closing then
			call = now + 12 + math.random() * 5
			say(mouth, CALL.nilo[line], { lift = 3.4, pitch = 1.15, far = true })
			line = line % #CALL.nilo + 1
		end
		-- os três pulam embaixo, cada um na sua vez, e não alcançam
		if now > poke and g < 80 then
			poke = now + 1.9
			local mine = {}
			for _, c in CollectionService:GetTagged("Creature") do if c:GetAttribute("Step") == d.id and c:GetAttribute("Owner") == lp.UserId and c:IsA("BasePart") and c:GetAttribute("Engaged") ~= true then table.insert(mine, c) end end
			local c = mine[math.random(1, math.max(1, #mine))]
			if c then
				World.act(c, "look", (seat - c.Position):Dot(camRight()) > 0, V(0, 1.7, -0.6), 0.32)
				snd("step", c.Position, 50, 1.4, 0.7)
			end
		end
	end
	v.on.lost = function(m) call = os.clock() + 13 say(mouth, d.say.lost[1], { lift = 3.4, pitch = 1.15, far = true }) mercy(m) end
	v.on.done = function()
		finish(v, 60)
		task.spawn(function()
			if not calm(v, 40) then return end
			task.wait(0.6)
			local me = rootPos()
			if not v.alive or not me then finish(v, 0) return end
			up = false
			for _, k in shins do k.model:Destroy() end
			-- escorrega pelo tronco, cai sentado, finge que foi de propósito
			local a, trunk = seat + V(0, 3, 0), V(168.4, 12.6, 7)
			local b = ground(V(166.9, 0, 13.8)) + V(0, 3, 0) -- à esquerda da pessoa: atrás dela o tombo não se via
			nilo.an:setBase("fear")
			snd("cry", a, 60, 0.8, 1.7)
			run(v, 0.35, function(k) nilo.part.Position = a:Lerp(trunk, smooth(k)) end, function()
				snd("hold", trunk, 60, 0.6, 0.6)
				run(v, 0.75, function(k)
					local p = trunk:Lerp(V(trunk.X, b.Y + 0.6, trunk.Z + 1.4), k * k)
					nilo.part.Position = p
					if math.random() < 0.3 then Fx.burst(p - V(0, 1, 1), BARK, 2, 4, { life = 0.5 }) end
				end, function()
					local c = nilo.part.Position
					run(v, 0.22, function(k) nilo.part.Position = arc(c, b, k, 1) end, function()
						nilo.an:setBase("sit")
						Fx.dust(b - V(0, 2.6, 0), 1, 5) Fx.dust(b - V(0, 2.6, 0), -1, 5)
						snd("hit", b, 60, 0.8, 0.6)
						Fx.burst(b, rgb(104, 166, 88), 8, 7, { life = 0.7 })
					end)
				end)
			end)
			task.wait(2.6)
			if not v.alive then return end
			nilo.an:setBase("idle") nilo.an:play("victory")
			snd("click", b, 60, 1, 1.3)
			turn(nilo, (rootPos() or me) - b)
			task.wait(0.8)
			if not v.alive then return end
			nilo.an:play("talk")
			say(mouth, d.say.done[1], { lift = 3.4, pitch = 1.15 })
			task.wait(readTime(Text.pick(d.say.done[1])) + 0.5)
			if not v.alive then return end
			nilo.an:setBase("idle") nilo.an:play("wave")
			task.wait(1)
			if not v.alive then return end
			walkOff(v, nilo, b + V(-13, 0, 7), 3.4)
			finish(v, 3.5, 0.9)
		end)
	end
end

-- ---------- 5. pedras e 10. melodia: a mesma roda ----------
type Tune = { tiles: { Art.Tile }, stop: () -> (), all: (number, number) -> () }
local function tune(v: View, each: ((number, number) -> ())?): Tune
	local t = v.d.tune :: S.Tune
	local tiles: { Art.Tile } = {}
	for i, p in t.stones do tiles[i] = Art.tile(v.folder, i, CF(ground(p) + V(0, 0.02, 0))) end
	local turnOf, busyTill = 0, {} :: { [number]: number }
	-- a pedra acende, o desenho dela sobe e a nota toca
	local function flash(i: number, secs: number, loud: number, down: boolean)
		local s = tiles[i]
		if not s then return end
		local till = os.clock() + secs
		busyTill[i] = till
		Art.glowTile(s, true)
		note(Art.Stones[i].midi, loud)
		local g = Art.ghost(v.folder, "StepSign", s.at.Position + V(0, 1.2, 0))
		local bb = Art.sign(g, i, 2.4)
		run(v, math.max(0.5, secs), function(k)
			g.Position = s.at.Position + V(0, 1.2 + (1 - (1 - k) ^ 2) * 3.4, 0)
			local z = 2.4 * (if k < 0.2 then 0.6 + k * 2 else 1 - math.max(0, k - 0.7) * 2.4)
			bb.Size = UDim2.fromScale(z, z)
		end, function() g:Destroy() end)
		if down then
			Fx.ring(s.at.Position + V(0, 0.6, 0), s.color, 8)
			Fx.burst(s.at.Position + V(0, 0.8, 0), s.color, 10, 7, { up = true, life = 0.7 })
			run(v, 0.32, function(k) Art.move(s.kit, s.at * CF(0, -math.sin(k * math.pi) * 0.2, 0)) end, function() Art.move(s.kit, s.at) end)
		end
		after(v, secs, function() if (busyTill[i] or 0) <= till + 0.01 then Art.glowTile(s, false) end end)
	end
	local function stop()
		turnOf += 1
		for _, s in tiles do Art.glowTile(s, false) end
	end
	local function all(gap: number, loud: number)
		local my = turnOf
		for k, i in { 1, 4, 2, 3 } do after(v, (k - 1) * gap, function() if my == turnOf then flash(i, gap * 1.6, loud, false) end end) end
	end
	v.lift = 9
	-- parada: pegadas pulsam no meio da roda, e quem espera ali ganha um botão. Valendo: somem
	local on, dim = false, false
	local feet = Art.feet(v.folder, CF(ground(t.center) + V(0, 0.03, 0)))
	v.frame = function(_, now)
		local hide = on or v.closing
		if not hide then Art.fade(feet, 0.4 + math.sin(now * 3.2) * 0.25) elseif not dim then Art.fade(feet, 1) end
		dim = hide
	end
	local offer = again(v, function() return { pt = "Ouvir", en = "Listen" } end, S.Tune.touch + 3)
	v.slow = function(now, me) offer(not on, now, me) end
	v.on.show = function(m)
		on = true
		stop()
		if type(m.seq) ~= "table" then return end
		local my = turnOf
		local lead, gap = tonumber(m.lead) or 0.8, tonumber(m.gap) or 0.55
		-- antes da primeira: todas respiram juntas, para o olho achar as quatro
		for _, s in tiles do s.light.Brightness = 0.9 end
		after(v, lead * 0.55, function() if my == turnOf then for _, s in tiles do s.light.Brightness = 0 end end end)
		for k, i in m.seq do
			after(v, lead + (k - 1) * gap, function()
				if my ~= turnOf then return end
				flash(i, gap * 0.72, 0.95, false)
				if each then each(k, i) end
			end)
		end
	end
	v.on.play = function()
		stop()
		for _, s in tiles do Fx.burst(s.at.Position + V(0, 0.6, 0), s.color, 3, 4, { up = true, life = 0.6 }) end
	end
	v.on.good = function(m) flash(m.i, 0.42, 1, true) end
	v.on.bad = function(m)
		stop()
		local s = tiles[m.i]
		if not s then return end
		-- suspira: murcha, perde a cor e solta um "ffff"
		Art.glowTile(s, false, true)
		Sfx.play("close", 0.03, 0.8, 0.6) Sfx.play("dodge", 0.03, 0.4, 0.45)
		Fx.burst(s.at.Position + V(0, 0.8, 0), GRAY, 14, 8, { life = 0.9 })
		run(v, 0.8, function(k) Art.move(s.kit, s.at * CF(0, -math.sin(k * math.pi) * 0.26, 0) * ANG(math.sin(k * 20) * 0.03 * (1 - k), 0, 0)) end, function() Art.move(s.kit, s.at) Art.glowTile(s, false) end)
		say(s.face[1], v.d.say.bad[1], { lift = 2, pitch = 0.6, color = GRAY })
	end
	v.on.off = function() on = false stop() end
	return { tiles = tiles, stop = stop, all = all }
end
function BUILD.pedras(v)
	local w = tune(v)
	local gate = Art.Gate.a:Lerp(Art.Gate.b, 0.5)
	v.on.touch = function(m)
		after(v, 0.45, function() w.all(0.34, 0.6) end)
		-- cada rodada certa, a entrada estremece: ela está ouvindo
		if (tonumber(m.i) or 0) < v.d.total then
			for i, r in roots do run(v, 0.7, function(k) Art.uncurl(r, math.sin(k * math.pi) * 0.12, math.sin(k * 30 + i) * 0.05 * (1 - k)) end, function() Art.uncurl(r, 0) end) end
			snd("rumble", gate, 90, 0.35, 0.8)
		end
	end
	v.on.done = function()
		finish(v, 14)
		task.spawn(function()
			task.wait(0.9)
			if not v.alive then return end
			unroll()
			task.wait(1.9)
			if not v.alive then return end
			-- o bafo: folhas mornas vêm lá de dentro, e o Chefe cantarola no fundo
			local out = level(gate, v.d.places[1])
			for i = 1, if Sense.less() then 3 else 6 do
				local l = Art.leaf(v.folder, i)
				l.Color = rgb(255, 170 - i * 6, 84)
				local a = gate + V(0, 1 + i % 4, 0) + V(-out.Z, 0, out.X) * (i - 3.5) * 2.6
				run(v, 1.7 + i * 0.12, function(k) l.CFrame = CF(a + out * k * 27 + V(0, math.sin(k * 7 + i) * 1.3, 0)) * ANG(k * 11, i, k * 7) l.Transparency = math.max(0, k * 2 - 1) end, function() l:Destroy() end)
			end
			snd("close", gate, 100, 1.4, 0.4) snd("growl", gate, 100, 0.35, 0.7)
			say(v.mark, v.d.say.done[1], { lift = 1, pitch = 0.8, color = J.Flames[2].colors[2] })
			for i = 0, 15 do
				local q = Songs.lair.melody[i]
				if q then after(v, i * Songs.lair.step, function() note(q.midi - 24, 0.4 * vol(gate, 120)) end) end
			end
		end)
	end
end
function BUILD.melodia(v)
	local w = tune(v, function(_, i) -- quem canta é o catavento
		Marks.kicks[5] = 0.8
		Fx.burst(vaneHub(5), Art.Stones[i].color, 9, 10, { life = 0.6 })
	end)
	v.lift = 15
	v.on.touch = function() end
	v.on.done = function()
		finish(v, 12)
		task.spawn(function()
			task.wait(0.8)
			if not v.alive then return end
			w.all(0.34, 0.4)
			spin(5, true)
			task.wait(1.3)
			if not v.alive then return end
			-- o pico responde: um clarão que nasce e se apaga devagar, e as cinco notas de volta, mais graves
			local at = W.Bosses.boss3.pos + V(0, 34, 0)
			local ball = Find.part(V(1, 1, 1), rgb(206, 236, 255), true) :: Part
			ball.Name = "StepPeak" ball.Shape = Enum.PartType.Ball ball.Position = at ball.Transparency = 0.5 ball.Parent = v.folder
			local soft = Data.settings().reducedFlash == true or Sense.less()
			local l = Art.glow(ball, rgb(190, 230, 255), 60, 0)
			run(v, 5.4, function(k)
				local e = math.sin(math.min(1, k * 1.15) * math.pi * 0.5) ^ 2 * (1 - math.max(0, k - 0.6) / 0.4)
				ball.Size = Vector3.one * (4 + e * 30)
				ball.Transparency = 1 - e * (if soft then 0.18 else 0.4)
				l.Brightness = e * (if soft then 0.6 else 2)
			end, function() ball:Destroy() end)
			for k, i in S.Melody do after(v, 0.3 + (k - 1) * 0.62, function() note(Art.Stones[i].midi - 12, 0.75) note(Art.Stones[i].midi - 24, 0.45) end) end
			after(v, 3.6, function() wick(v, v.d.say.done[1]) end)
		end)
	end
end

-- ---------- 6. ninho ----------
function BUILD.ninho(v)
	local d = v.d
	local hub = vaneHub(1)
	local at = CF(hub + V(0, 1.1, 1.3))
	local nest = Art.nest(v.folder, at)
	local said, shed = false, 0
	v.lift = 15
	v.frame = function(_, now) if not v.closing then Art.move(nest, at * ANG(0, 0, math.cos(now * 0.8) * 0.06)) end end
	v.slow = function(now, me)
		local g = flat(me, hub)
		if g < 24 and not said and not busy() then said = true wick(v, d.say.start[1]) end
		if now > shed and g < 60 and not away() then shed = now + 2.8 Fx.burst(hub, BARK, 2, 4, { life = 0.8 }) end
	end
	v.on.lost = function(m) wick(v, d.say.lost[1]) mercy(m) end
	v.on.done = function()
		finish(v, 60)
		task.spawn(function()
			if not calm(v, 40) then return end
			task.wait(0.4)
			if not v.alive then return end
			-- pega o ninho, resmunga e se muda
			local a = ground(d.places[1]) + V(0, 2.6, 0)
			local z = actor(v, { kind = "creature", species = "zunido" }, a, 5, 1.2)
			z.an:play("look")
			local top = at.Position + V(0, 0.9, 0.3)
			turn(z, Vector3.xAxis)
			run(v, 0.9, function(k) z.part.Position = arc(a, top, smooth(k), 2) end, function()
				snd("hold", top, 60, 0.6, 0.8)
				Fx.burst(top, BARK, 12, 8, { life = 0.7 })
				run(v, 0.5, function(k) local s = V(math.sin(k * 40) * 0.12, k * 0.5, 0) z.part.Position = top + s Art.move(nest, at + s) end, function()
					z.an:play("walk")
					local from = z.part.Position
					run(v, 4.2, function(k)
						local p = from + V(k * k * 46, k * 13 + math.sin(k * 26) * 0.7, k * 9)
						z.part.Position = p
						Art.move(nest, CF(p + V(0, -2.3, 0)) * ANG(0, 0, math.sin(k * 26) * 0.12))
					end, function() z.bb.Enabled = false Art.fade(nest, 1) end)
				end)
			end)
			for i = 0, 7 do after(v, 1.2 + i * 0.38, function() snd("cry", top, 70, 0.7, 0.75 + (i % 3) * 0.12) end) end -- resmungo
			after(v, 1.5, function() spin(1, true) wick(v, d.say.done[1]) end)
			finish(v, 6.2)
		end)
	end
end

-- ---------- 7. corrida ----------
function BUILD.corrida(v)
	local d = v.d
	local rings = d.rings :: { Vector3 }
	local pts = { d.places[1], rings[1], rings[2], rings[3] }
	local kits: { { k: Art.Kit, base: CFrame, gone: boolean } } = {}
	local arrows: { { k: Art.Kit, leg: number, nth: number } } = {}
	local live, at, chase = false, 1, 0
	local tried = false
	local offer = again(v, function() return if tried then { pt = "De novo!", en = "Again!" } else { pt = "Correr", en = "Race" } end, S.Race.go - 1)
	v.lift = 7
	local C = Art.Stones[S.Melody[2]].color
	for i, p in rings do
		local g = ground(p)
		local base = CFrame.lookAt(g + V(0, Art.RingY, 0), g + V(0, Art.RingY, 0) + (level(pts[i], p) + level(p, pts[i + 2] or p + level(pts[i], p))) / 2)
		kits[i] = { k = Art.ring(v.folder, base, WIND:Lerp(C, 0.35)), base = base, gone = false }
	end
	for leg, n in { 1, 2, 2 } do
		local a, b = pts[leg], pts[leg + 1]
		for j = 1, n do
			local q = ground(a:Lerp(b, if n == 1 then 0.5 else j * 0.36 - 0.02 + (leg - 2) * 0.02)) + V(0, 0.12, 0)
			table.insert(arrows, { k = Art.arrow(v.folder, CFrame.lookAt(q, q + level(a, b)), C), leg = leg, nth = j })
		end
	end
	-- parada: um convite apagado. Valendo: acesas, a da vez pulsando
	local function dress()
		for i, r in kits do Art.fade(r.k, if r.gone then 1 elseif not live then 0.72 elseif i == at then 0 else 0.35) end
		for _, a in arrows do Art.fade(a.k, if live and a.leg == at then 0 else 0.7) end
	end
	local function reset()
		live, at = false, 1
		for i, r in kits do r.gone = false Art.move(r.k, r.base) end
		dress()
	end
	dress()
	v.frame = function(_, now)
		for i, r in kits do
			if r.gone then continue end
			local hot = live and i == at
			local z = if hot then now * 1.5 else now * 0.3 + i
			Art.move(r.k, r.base * CF(0, math.sin(now * 1.4 + i) * 0.2, 0) * ANG(0, 0, z))
		end
		if live and now > chase and Data.settings().reducedFlash ~= true then -- as setas correm para a argola da vez
			chase = now + 0.16
			local beat = math.floor(now / 0.16) % 4 + 1
			for _, a in arrows do if a.leg == at then Art.fade(a.k, if a.nth == beat or a.nth + 2 == beat then 0 else 0.5) end end
		end
	end
	v.slow = function(now, me)
		offer(not live, now, me)
		if not live and not away() and flat(me, pts[1]) < 45 and math.random() < 0.12 then snd("close", pts[1], 45, 0.35, 0.7) end
	end
	v.on.race = function(m)
		reset()
		live = true
		dress()
		Sfx.play("open", 0.02, 1, 0.7)
		local lead = tonumber(m.lead) or 1
		for k = 0, 2 do after(v, k * lead / 3, function() note(72, 0.4) end) end
		after(v, lead, function() note(84, 0.8) Sfx.play("dodge", 0.02, 0.9, 0.8) Marks.kicks[2] = 0.8 end)
		local me = rootPos()
		if me then Fx.burst(me, WIND, 14, 12, { life = 0.6 }) end
	end
	v.on.good = function(m)
		local r = kits[m.i]
		if not r or r.gone then return end
		r.gone = true
		at = m.i + 1
		note(Art.Rise[m.i] + 12, 0.9) Sfx.play("parry", 0.03, 0.35, 1.3) Sfx.play("open", 0.02, 0.9, 1.3)
		-- estoura: cada pedaço voa e o vento passa com ela
		local way = level(pts[m.i], rings[m.i])
		local c = r.base.Position
		Fx.ring(c, C, 18)
		Fx.burst(c, WIND, 24, 16, { life = 0.8 })
		Fx.burst(c + way * 4, rgb(150, 196, 104), 10, 14, { life = 1 })
		local from: { CFrame }, push = {}, {}
		for i, p in r.k.parts do from[i] = p.CFrame push[i] = (p.Position - c) * 1.3 + way * (9 + i % 3 * 3) + V(0, 3, 0) end
		run(v, 0.75, function(k)
			local e = 1 - (1 - k) ^ 2
			for i, p in r.k.parts do p.CFrame = from[i] * ANG(k * 6, k * 4, 0) + push[i] * e p.Transparency = k end
		end)
		for i = 1, if Sense.less() then 1 else 3 do
			local s = Art.streak(v.folder, 7)
			local side = V(-way.Z, 0, way.X) * (i - 2) * 2.4 + V(0, i * 0.9 - 3, 0)
			run(v, 0.5 + i * 0.08, function(k) local q = c + side + way * (k * 34 - 10) s.CFrame = CFrame.lookAt(q, q + way) s.Transparency = 0.3 + k * 0.7 end, function() s:Destroy() end)
		end
		dress()
	end
	v.on.late = function(m)
		live, tried = false, true
		Sfx.play("close", 0.02, 1, 0.55)
		for i, r in kits do if not r.gone then run(v, 0.9, function(k) Art.move(r.k, r.base * CF(0, -smooth(k) * 2.4, 0) * ANG(smooth(k) * 0.5, 0, i)) end) end end
		after(v, 1, function() if not live then reset() end end) -- já correndo de novo: a corrida nova não é apagada
		wick(v, d.say.late[1])
	end
	v.on.off = function() reset() end
	v.on.touch = function() end
	v.on.done = function()
		finish(v, 5)
		after(v, 0.9, function() live = false for _, a in arrows do Art.fade(a.k, 1) end spin(2, true) wick(nil, d.say.done[1]) end)
	end
end

-- ---------- 8. vento ----------
function BUILD.vento(v)
	local d = v.d
	local hub = Art.ghost(v.folder, "StepWind", vaneHub(3))
	local gust: { BasePart } = {}
	local wild, spinT, howl, hat, hatAt = 1, 0, 0, nil :: BasePart?, nil :: Vector3?
	local WINDY: Say = { lift = 2.5, pitch = 0.7, color = WIND }
	v.lift = 16
	local asking = false -- da pergunta até o chapéu voltar
	local offer = again(v, function() return { pt = "Falar com o vento", en = "Talk to the wind" } end, S.Ask.touch + 3)
	local function calmDown() for _, p in gust do p:Destroy() end gust = {} wild = 1 end
	v.frame = function(dt, now, me)
		-- a rajada dá a volta na pessoa: ele está olhando você de todos os lados
		spinT += dt * 2.6 * wild
		for i, p in gust do
			local a = spinT * (if i % 2 == 0 then 1 else 0.8) + i / #gust * math.pi * 2
			local r = 4.4 + math.sin(now * 0.9 + i) * 0.9
			local q = me + V(math.cos(a) * r, -1.4 + (i % 4) * 1.35 + math.sin(now * 2 + i) * 0.5, math.sin(a) * r)
			p.CFrame = CFrame.lookAt(q, q + V(-math.sin(a), 0.1, math.cos(a))) * ANG(0, 0, now * 5 + i)
		end
		if hat and hatAt then hat.Position = hatAt + V(math.sin(now * 1.1) * 0.7, math.sin(now * 2.2) * 0.45, 0) end
	end
	v.slow = function(now, me)
		offer(not asking, now, me)
		if #gust > 0 and now > howl and not away() then howl = now + 1.3 Sfx.play("close", 0.06, 0.4 * wild, 0.5 + math.random() * 0.2) end
		if hatAt and now > howl then howl = now + 2 snd("open", hatAt, 60, 0.35, 1.7) end
	end
	v.on.ask = function()
		calmDown() -- quem escreve a pergunta é a janela do StepView
		asking = true
		for i = 1, if Sense.less() then 4 else 9 do gust[i] = if i % 3 == 0 then Art.streak(v.folder, 2.2) else Art.leaf(v.folder, i) end
		Marks.kicks[3] = 0.4
		Sfx.play("close", 0.03, 0.9, 0.6)
	end
	v.on.roll = function() wild = 2.4 Sfx.play("dodge", 0.03, 0.6, 0.5) end
	v.on.off = function() asking = false calmDown() if hat then hat:Destroy() end hat, hatAt = nil, nil v.spot = d.places[1] end
	v.on.hat = function(m)
		calmDown() -- e a frase do resultado também é dele, na faixa ou no cartão
		local me = rootPos() or d.places[1]
		if hat then hat:Destroy() end
		local h = Art.ghost(v.folder, "StepHat", me + V(0, 3.4, 0))
		Art.hat(h, 3.6)
		Art.glow(h, WIND, 12, 1)
		hat, hatAt = h, nil
		local a, b = h.Position, ground(m.pos) + V(0, 3.2, 0)
		v.spot = m.pos
		Sfx.play("open", 0.02, 1, 1.5) Sfx.play("cry", 0.04, 0.5, 1.9)
		run(v, 1.9, function(k)
			if hat ~= h then return end
			local e = smooth(k)
			h.Position = arc(a, b, e, 6) + V(math.sin(k * 14) * 1.6, math.cos(k * 10) * 0.8, 0) * (1 - k)
			if math.random() < 0.25 then Fx.burst(h.Position, WIND, 2, 4, { life = 0.4 }) end
		end, function() if hat == h then hatAt = b end end)
		wick(v, d.say.hat[1])
		say(function() return lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart? end, d.say.hat[2], { lift = 3.6 })
		say(hub, d.say.hat[3], WINDY)
	end
	v.on.done = function(m)
		calmDown()
		table.clear(lines) -- quem já pegou o chapéu não quer mais ouvir sobre ele
		quiet = math.min(quiet, os.clock() + 0.3)
		finish(v, 5)
		local h = hat
		if h then
			hatAt = nil
			local a = h.Position
			run(v, 0.6, function(k) h.Position = arc(a, (rootPos() or a) + V(0, 3.6, 0), k, 2) end, function()
				Fx.burst(h.Position, WIND, 16, 8, { life = 0.6 })
				Sfx.play("reveal", 0.02, 0.8, 1.5)
				h:Destroy()
				hat = nil
			end)
		end
		wick(nil, if m.how == "hat" then d.say.got[1] else nil)
		after(v, 0.7, function() spin(3, true) end)
	end
end

-- ---------- 9. bau ----------
-- quem lutou de frente para o baú fica entre ele e a câmera: ele pula para o lado da pessoa antes de abrir
local function hopChest(v: View)
	local c, me, cam = chest, rootPos(), workspace.CurrentCamera
	if not c or c.open or not me or not cam then return end
	local k = c.k
	local from = k.base.Position
	local right = V(cam.CFrame.RightVector.X, 0, cam.CFrame.RightVector.Z).Unit
	local deep = V(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z).Unit
	local gap = V(from.X - me.X, 0, from.Z - me.Z)
	if gap:Dot(deep) < 0.5 or math.abs(gap:Dot(right)) > 3.4 then return end -- já está à vista
	local to = ground(me + right * 4.8 + deep * 0.3)
	snd("open", from, 60, 0.6, 1.5)
	run(v, 0.5, function(t) Find.pose(k, math.sin(t * math.pi) * 22, CF(arc(from, to, t, 3.6) - from) * ANG(0, 0, -math.sin(t * math.pi * 2) * 0.16)) end, function()
		if not k.model.Parent then return end
		k.base = k.base.Rotation + to
		k.root.Position = to + V(0, 1.4, 0)
		Find.pose(k, 0)
		snd("step", to, 60, 1.4, 0.7)
		Fx.dust(to + V(0, 0.4, 0), 1, 5)
	end)
	task.wait(0.65)
end
function BUILD.bau(v)
	local d = v.d
	local base = ground(d.places[1])
	local hub = vaneHub(4)
	local jam: Art.Kit? = Art.jam(v.folder, base + V(3.4, 0.7, 0.4), hub + V(0.4, -0.3, 0.7))
	local raised: BasePart? = nil
	v.lift = 11
	v.slow = function(now)
		local src = foeOf(d.id)
		if src ~= raised then table.clear(World.raise) raised = src end
		if src then World.raise[src] = 1.95 end -- sentado em cima da tampa
		if not v.closing and not away() and math.random() < 0.1 then snd("hold", hub, 45, 0.25, 0.45) Marks.kicks[4] = 0.06 end -- o eixo tenta e não vai
	end
	v.on.lost = function(m) wick(v, d.say.lost[1]) mercy(m) end
	v.on.done = function()
		finish(v, 60)
		task.spawn(function()
			if not calm(v, 40) then return end
			task.wait(0.4)
			if not v.alive then return end
			hopChest(v)
			if not v.alive then return end
			openChest(true)
			task.wait(0.5)
			local k = jam
			if not v.alive or not k then return end
			local box = if chest then chest.k.base.Position else base
			-- moedas saltam e caem em volta, tilintando
			local n = if Sense.less() then 4 else 9
			for i = 1, n do
				local a = i / n * math.pi * 2
				local g = Art.ghost(v.folder, "StepCoin", box + V(0, 2, 0))
				local bb = Instance.new("BillboardGui")
				bb.Size = UDim2.fromScale(1.3, 1.3) bb.LightInfluence = 0 bb.Brightness = 1.4 bb.MaxDistance = 160 bb.Adornee = g bb.Parent = g
				Icons.put(bb, "coin", 12, UDim2.new()).Size = UDim2.fromScale(1, 1)
				local from, to = g.Position, box + V(math.cos(a) * (2.6 + i % 3), 0.8, math.sin(a) * (2.2 + i % 3) + 0.8)
				run(v, 0.6 + i * 0.05, function(t) g.Position = arc(from, to, t, 4.5) end, function()
					Sfx.play("reveal", 0.03, 0.22, 1.5 + i * 0.05)
					run(v, 0.5, function(t) local me = rootPos() or to g.Position = to:Lerp(me, t * t) end, function() g:Destroy() end)
				end)
			end
			-- sem peso na tampa, o pau escorrega e o eixo se solta
			local at = k.at
			snd("hold", hub, 70, 0.7, 0.7)
			run(v, 0.6, function(t) Art.move(k, at * CF(0, -t * t * 5, 0) * ANG(t * t * 0.9, 0, t * 0.7)) end, function()
				snd("hit", base, 60, 0.6, 1.3)
				Fx.dust(base + V(2, 0.5, 0), 1, 4)
				k.model:Destroy()
			end)
			jam = nil
			after(v, 0.8, function() spin(4, true) wick(v, d.say.done[1]) end)
			finish(v, 6)
		end)
	end
end

-- ===== o laço =====
local function stage(now: number, slot: any, me: Vector3)
	local want = R.current(slot)
	local v = view
	if v then
		-- na arena a pessoa fica longe do lugar, mas a cena espera aqui: a festa da luta é na volta
		if away() and v.id ~= "fuga" or held and held.m.id == v.id then return end
		if v.closing then if now < v.till then return end unmount() v = nil
		elseif v.id ~= want then -- o save andou: espera a mensagem do fim; sem ela, sai quieta
			if v.stale == 0 then v.stale = now end
			if now - v.stale < LATE then return end
			unmount() v = nil
		else
			v.stale = 0
			local at = R.place(v.id, v.n, v.hopped) or v.d.places[1]
			local g = flat(me, at)
			if v.id ~= "fuga" and g > OUT then unmount() return end
			if not v.low or g > 45 then return end
			-- chegando perto: o chão daqui pode ter vindo depois da cena. Se mudou de altura, monta de novo em cima dele
			local low = v.low
			v.low = nil
			if v.id == "fuga" or math.abs(ground(at).Y - low) < 0.05 then return end
			unmount()
		end
	end
	if not want or away() then return end
	local n = R.count(slot, want)
	local at = R.place(want, n, flown == want .. n) or S.ById[want].places[1]
	if want ~= "fuga" and flat(me, at) > IN then return end
	if fresh[want] and Interact.blocked() then return end -- a abertura espera a conversa que entregou o passo
	mount(want, n, fresh[want] == true)
	fresh[want] = nil
end
-- a chaminha em cima do lugar
local function marker(v: View, now: number, me: Vector3)
	local s = v.spot
	if v.id == "fuga" then s = R.place(v.id, v.n) end
	local g = if s then flat(me, s) else 0
	if v.near and g > SHOW then v.near = false elseif not v.near and g < HIDE then v.near = true end
	local on = s ~= nil and not v.near and not v.closing and g < 135 and lp:GetAttribute("Cinema") == nil
	if v.flame.Enabled ~= on then
		v.flame.Enabled = on
		if on then v.flame.Size = UDim2.fromScale(0, 0) UI.tween(v.flame, 0.35, { Size = UDim2.fromScale(2.6, 3.8) }) end
	end
	if s then v.mark.Position = V(s.X, 0.5 + v.lift + math.sin(now * 2.2) * 0.35, s.Z) end
end
local function clearAll()
	held = nil
	unmount()
	forget()
	table.clear(lines)
	table.clear(fresh)
	flown = ""
end
local hear: (any, boolean?) -> ()
local function look()
	local now, snap, slot = os.clock(), Data.get(), Data.slot()
	local acc = snap and snap.account
	local key = if slot then tostring(acc and (acc.slotId or acc.lastSlot) or slot.id) else nil
	if key ~= slotKey then
		local was = fresh
		if slotKey ~= nil then clearAll() else fresh = was end
		slotKey = key
	end
	local me = rootPos()
	if not slot or not me then return end
	if not Flags.isOn("Steps") or slot.tutorialDone ~= true then
		if view or next(Marks.vanes) or #torches > 0 then clearAll() end
		if lp:GetAttribute("StepParty") then lp:SetAttribute("StepParty", nil) end
		return
	end
	local h = held
	if h then
		h.free = if busy() or offers(h.m) and now - h.at < HOLD then 0 else h.free + 0.25
		if not view or view.id ~= h.m.id then held = nil
		elseif h.free >= 0.5 then held = nil hear(h.m, true) end
	end
	tend(now, slot, me)
	stage(now, slot, me)
	pump(now)
	local v = view
	if v then
		marker(v, now, me)
		if v.slow and not held and (v.id == "fuga" or not away()) then v.slow(now, me) end
	end
	v = view
	local party = v ~= nil and (v.closing and now < v.show or held ~= nil and held.m.id == v.id)
	if party ~= (lp:GetAttribute("StepParty") == true) then lp:SetAttribute("StepParty", if party then true else nil) end
end
local BEGIN = { show = true, race = true, ask = true, hat = true }
function hear(m: any, late: boolean?)
	if type(m) ~= "table" or type(m.id) ~= "string" or not S.ById[m.id] or type(m.what) ~= "string" then return end
	if m.what == "hop" then flown = m.id .. (tonumber(m.i) or 1) - 1 end
	if m.what == "start" then
		flown = "" -- no servidor o papel também voltou ao lugar dele
		if m.fresh == true then fresh[m.id] = true end
		local v = view
		if v and v.id == m.id and not v.closing then v.n, v.hopped = tonumber(m.n) or v.n, false end
		return
	end
	local v = view
	if m.what == "off" and m.why == "gone" then
		if v and v.id == m.id and not v.closing then unmount() end
		fresh[m.id] = nil
		return
	end
	-- a festa do passo anterior ainda está na tela, mas este já começou: ela sai (o que fica no mapa o tend completa)
	if BEGIN[m.what] and lp:GetAttribute("Cinema") == nil and (not v or v.id ~= m.id) then
		unmount()
		mount(m.id, tonumber(m.n) or 0, false)
		fresh[m.id] = nil
		v = view
	end
	if not v or v.id ~= m.id or v.closing then return end
	if v.d.kind == "fight" and not late and (m.what == "done" or m.what == "lost") then table.clear(lines) end -- o que se dizia antes da luta já não vale
	if m.what == "done" and v.d.kind == "fight" and not late and (busy() or offers(m)) then
		if not held then held = { m = m, at = os.clock(), free = 0 } end
		return
	end
	if type(m.n) == "number" then v.n = m.n end
	local fn = v.on[m.what]
	if not fn then return end
	local ok, err = pcall(fn, m)
	if not ok then warn("[StepWorld] " .. m.id .. " " .. m.what .. ": " .. tostring(err)) end
end

-- para os testes: a cena de agora e o que está no mapa
function M.peek(): any return { view = view, torches = torches, roots = roots, chest = chest, spun = spun, lines = lines, anims = anims } end
function M.start()
	root = Instance.new("Folder") root.Name = "StepWorld" root.Parent = workspace
	steps = Instance.new("Folder") steps.Name = "Scene" steps.Parent = root
	keep = Instance.new("Folder") keep.Name = "Keep" keep.Parent = root
	Net.on("Step", function(m) hear(m) end)
	task.spawn(function()
		while true do
			task.wait(0.25)
			local ok, err = pcall(look)
			if not ok then warn("[StepWorld] " .. tostring(err)) task.wait(3) end
		end
	end)
	RunService.RenderStepped:Connect(function(dt)
		if #anims > 0 then
			for _, a in table.clone(anims) do
				a.t += dt
				local k = math.min(1, a.t / a.secs)
				a.step(k)
				if k >= 1 then
					local i = table.find(anims, a)
					if i then
						table.remove(anims, i)
						if a.done then a.done() end
					end
				end
			end
		end
		local v = view
		if not v or not v.frame or away() then return end
		local me = rootPos()
		if me and flat(me, v.spot or v.d.places[1]) < 100 then v.frame(dt, os.clock(), me) end
	end)
end
return M
