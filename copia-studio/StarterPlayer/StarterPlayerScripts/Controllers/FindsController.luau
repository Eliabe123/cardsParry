--!strict
-- Os Achados na tela de cada pessoa: baús, pedras de nome e lunetas (Configs/Finds), a cena de abrir, as luzes que giram no Lume,
-- os fachos da luneta, o faro do Pavio e o cartão "Achados 5 de 24". O botão só pede; quem confere e paga é o FindService.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Sfx = require(Lib.Sfx)
local Fx = require(Lib.PixelFx)
local Art = require(Lib.FindArt)
local Icons = require(Lib.Icons)
local Balloon = require(Lib.Balloon)
local Sense = require(Lib.WorldSense)
local Animator = require(Lib.SpriteAnimator)
local F = require(RS.Shared.Configs.Finds)
local Cards = require(RS.Shared.Configs.Cards)
local Flags = require(RS.Shared.Configs.Flags)
local Gear = require(RS.Shared.Configs.Gear)
local J = require(RS.Shared.Configs.Journey)
local Road = require(RS.Shared.Configs.Road)
local Text = require(RS.Shared.Configs.Text)
local R = require(RS.Shared.Logic.FindRules)
local Net = require(RS.Shared.NetClient)
local Data = require(script.Parent.DataController)
local Cutscene = require(script.Parent.CutsceneController)
local Interact = require(script.Parent.Interact)
local Pavio = require(script.Parent.PavioController)
local WorldCamera = require(script.Parent.WorldCamera)
local M = {}
local T = UI.T
local lp = Players.LocalPlayer
local rng = Random.new()
local rgb, WHITE = Color3.fromRGB, Color3.new(1, 1, 1)
local pick = Text.pick
local LIGHTS = { rgb(255, 214, 120), rgb(255, 170, 110), rgb(196, 150, 255), rgb(130, 214, 255) } -- as luzes dos nomes
local LAMP = J.Pos + Vector3.new(0, 10.4, 0) -- o meio do lampião
local FAR = 118 -- as luzes do Lume só giram com alguém para ver
local PATIENCE = 3 -- segundos esperando a resposta do servidor
type Live = { f: F.Find, k: Art.Piece, taken: boolean, awake: boolean, busy: boolean, glint: number, prompt: ProximityPrompt? }
local live: { [string]: Live } = {}
local folder: Folder
local gui: ScreenGui
local asked: { id: string, at: number }? = nil
local scene = false -- luneta ou cena dos doze nomes com a tela
local held = 0 -- luzes de nome ainda no ar: só entram na roda quando chegam

local function rootOf(): BasePart? return lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart? end
local function bright(n: number): number return if Data.settings().reducedFlash then n * 0.3 else n end
local function now(): R.Now
	local s = Data.slot()
	local c = s and s.vanguard and s.cards[s.vanguard]
	local sp = c and Cards.Species[c.species]
	local w = RS:GetAttribute("Weather")
	return { night = RS:GetAttribute("Night") == true, rain = w == "Rain" or w == "Storm", still = not Flags.isOn("WorldLife"), element = if sp then sp.element else nil, battle = lp:GetAttribute("InBattle") ~= nil }
end
-- baú que espera a hora certa: está de olho aberto?
local function awakeNow(f: F.Find, n: R.Now): boolean return (f.lock ~= "night" and f.lock ~= "rain") or R.locked(f, n) == nil end
local function waiting(): boolean return asked ~= nil and os.clock() - (asked :: any).at < PATIENCE end
-- anima de 0 a 1 em "secs"
local function play(secs: number, fn: (number) -> ())
	local t0 = os.clock()
	repeat
		RunService.RenderStepped:Wait()
		local k = math.min(1, (os.clock() - t0) / secs)
		fn(k)
	until k >= 1
end
local function wide(t: string, size: number): number return TextService:GetTextSize(t, size, T.fontBold, Vector2.new(1000, 100)).X end

-- ===== o que está no mapa =====
local function promptFor(v: Live, n: R.Now)
	local f = v.f
	if v.busy or scene or (v.taken and f.kind ~= "scope") then
		if v.prompt then v.prompt:Destroy() v.prompt = nil end
		return
	end
	local pp = v.prompt
	if not pp then
		local new = Instance.new("ProximityPrompt")
		new.Name = "Find" new.HoldDuration = 0 new.RequiresLineOfSight = false new.Style = Enum.ProximityPromptStyle.Custom
		new.MaxActivationDistance = if f.lock == "guard" then F.Nap.touch else F.Near
		local verb = F.Kinds[f.kind]
		new.ActionText = verb.pt new.ObjectText = f.name.pt
		new:SetAttribute("Pt", verb.pt) new:SetAttribute("En", verb.en) new:SetAttribute("Tint", if f.kind == "name" then Art.VIOLET else Art.GOLD)
		new.Triggered:Connect(function() M.ask(f.id) end)
		new.Parent = v.k.root
		v.prompt = new
		pp = new
	end
	-- segunda linha: o nome dele e como está agora. A pedra não entrega o nome antes da hora
	local lock = f.lock
	local shut = R.locked(f, n) ~= nil
	local more: F.T? = nil
	if lock then more = if shut then F.Shut[lock] elseif lock == "Water" or lock == "Fire" then Road.Elements[lock] else F.Hint[lock] end
	local name = if f.kind == "name" then F.Unknown else f.name
	local sub = name.pt .. (if more then "  ·  " .. more.pt else "")
	if (pp :: ProximityPrompt):GetAttribute("SubPt") == sub then return end
	(pp :: ProximityPrompt):SetAttribute("SubPt", sub);
	(pp :: ProximityPrompt):SetAttribute("SubEn", name.en .. (if more then "  ·  " .. more.en else ""))
end
local function dress(v: Live, n: R.Now)
	local f = v.f
	v.taken, v.awake = R.has(Data.slot(), f.id), awakeNow(f, n)
	if f.kind == "chest" then Art.dress(v.k, f.lock, v.taken, v.awake)
	elseif f.kind == "name" then Art.write(v.k, f.name, 0, v.taken) end
end
local function build(f: F.Find): Live
	local k = if f.kind == "chest" then Art.chest(f.pos, f.yaw, f.lock) elseif f.kind == "name" then Art.stone(f.pos, f.yaw) else Art.scope(f.pos, f.yaw)
	local v: Live = { f = f, k = k, taken = false, awake = false, busy = false, glint = os.clock() + rng:NextNumber() * F.Glint, prompt = nil }
	k.model.Parent = folder
	dress(v, now())
	return v
end
local function drop(id: string)
	local v = live[id]
	if not v then return end
	live[id] = nil
	Balloon.hush(v.k.root, true)
	v.k.model:Destroy()
end
-- "ainda não": o baú diz por quê e balança a cabeça
local function deny(id: string, why: string)
	local v = live[id]
	local text = F.Why[why]
	if not text then return end
	Sfx.play("fake", 0.06, 0.6, 0.8)
	if not v then UI.toast(pick(text), T.accent, 3) return end
	Balloon.say(v.k.root, pick(text), { lift = 2.6, pitch = 0.8, hold = 0.8 })
	if v.busy or v.f.kind ~= "chest" then return end
	v.busy = true
	task.spawn(function()
		local open = v.k.open
		play(0.4, function(k) if v.k.model.Parent then Art.pose(v.k, open, CFrame.Angles(0, math.sin(k * math.pi * 4) * 0.12 * (1 - k), 0)) end end)
		v.busy = false
	end)
end
function M.ask(id: string)
	local v = live[id]
	local s = Data.slot()
	if not v or not s or scene or waiting() then return end
	local n = now()
	n.dist = 0 -- a distância quem confere é o servidor
	local why = R.why(s, id, n)
	if why and why ~= "again" then deny(id, why) return end
	asked = { id = id, at = os.clock() }
	Net.fire("FindOpen", { id = id })
end

-- ===== o cartão =====
local CARD_W = 336
local cardFrame: Frame? = nil
type Chip = { icon: string, text: string }
local function chips(prize: any): { Chip }
	local out: { Chip } = {}
	if type(prize) ~= "table" then return out end
	if prize.relic and Gear.Relics[prize.relic] then table.insert(out, { icon = prize.relic, text = pick(Gear.Relics[prize.relic].name) }) end
	if prize.gold then table.insert(out, { icon = "coin", text = "+" .. prize.gold }) end
	if prize.seals then table.insert(out, { icon = "seal", text = "+" .. prize.seals }) end
	if prize.mat then table.insert(out, { icon = prize.mat, text = "+" .. (prize.n or 0) }) end
	return out
end
-- um aviso só, com tudo: o que era, a frase, o prêmio e quantos já achou
local function card(o: { icon: string, tone: Color3, title: string, line: string, prize: any?, count: number, extra: string? })
	if lp:GetAttribute("InBattle") then return end -- entrou na luta de um amigo no meio da cena: o cartão taparia os botões
	if cardFrame then cardFrame:Destroy() end
	local k = UI.textK(gui)
	local big, mid, small = math.floor(16 * k + 0.5), math.floor(14 * k + 0.5), math.floor(12 * k + 0.5)
	local tw = CARD_W - 76
	local f = UI.panel(gui, { Name = "Card", Size = UDim2.fromOffset(CARD_W, 10), AnchorPoint = Vector2.new(0.5, 1), BackgroundColor3 = T.panel, BackgroundTransparency = 0.04 })
	UI.tint(f, o.tone)
	Icons.put(f, o.icon, 40, UDim2.fromOffset(12, 14), 2)
	UI.label(f, o.title, { Name = "Title", Size = UDim2.fromOffset(tw, big + 4), Position = UDim2.fromOffset(64, 8), Font = T.fontBold, TextSize = big, TextColor3 = o.tone, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, Own = true })
	local y = 8 + big + 6
	local lh = TextService:GetTextSize(o.line, mid, T.font, Vector2.new(tw, 400)).Y + 2
	UI.label(f, o.line, { Name = "Line", Size = UDim2.fromOffset(tw, lh), Position = UDim2.fromOffset(64, y), TextSize = mid, TextYAlignment = Enum.TextYAlignment.Top, Own = true })
	y += lh + 5
	if o.extra then
		local eh = TextService:GetTextSize(o.extra, small, T.fontBold, Vector2.new(tw, 400)).Y + 2
		UI.label(f, o.extra, { Name = "Extra", Size = UDim2.fromOffset(tw, eh), Position = UDim2.fromOffset(64, y), Font = T.fontBold, TextSize = small, TextColor3 = Art.VIOLET, TextYAlignment = Enum.TextYAlignment.Top, Own = true })
		y += eh + 4
	end
	local list = chips(o.prize)
	local x = 64
	for _, c in list do
		local w = wide(c.text, mid) + 4
		Icons.put(f, c.icon, 20, UDim2.fromOffset(x, y), 2)
		UI.label(f, c.text, { Name = "Prize", Size = UDim2.fromOffset(w, 20), Position = UDim2.fromOffset(x + 25, y), Font = T.fontBold, TextSize = mid, TextColor3 = T.accent, TextWrapped = false, Own = true })
		x += w + 40
	end
	if #list > 0 then y += 25 end
	-- a conta: o texto e uma régua fininha
	local _, all = R.count(nil)
	local count = pick(F.Count):format(o.count, all)
	local cw = wide(count, small) + 6
	UI.label(f, count, { Name = "Count", Size = UDim2.fromOffset(cw, small + 4), Position = UDim2.fromOffset(64, y), Font = T.fontBold, TextSize = small, TextColor3 = T.dim, TextWrapped = false, Own = true })
	local rail = UI.frame(f, { Size = UDim2.fromOffset(tw - cw - 8, 6), Position = UDim2.fromOffset(64 + cw + 8, y + (small - 2) // 2), BackgroundColor3 = T.line })
	local fill = UI.frame(rail, { Size = UDim2.fromScale(math.max(0, o.count - 1) / all, 1), BackgroundColor3 = o.tone })
	UI.tween(fill, 0.7, { Size = UDim2.fromScale(o.count / all, 1) })
	y += small + 14
	f.Size = UDim2.fromOffset(CARD_W, y)
	cardFrame = f
	UI.enter(f, UDim2.fromOffset(0, y + 30), nil, 0.28, UDim2.new(0.5, 0, 1, -12))
	task.delay(3 + (utf8.len(o.line) or #o.line) * 0.05 + (if o.extra then 1.5 else 0), function()
		if cardFrame ~= f then return end
		cardFrame = nil
		UI.tween(f, 0.25, { Position = UDim2.new(0.5, 0, 1, y + 30) })
		task.delay(0.3, function() f:Destroy() end)
	end)
end
local function hideCard() if cardFrame then cardFrame:Destroy() cardFrame = nil end end

-- ===== abrir um baú =====
local function spot(name: string, at: Vector3): BasePart
	local p = Art.part(Vector3.one * 0.2, WHITE)
	p.Name = name p.Transparency = 1 p.Position = at p.Parent = folder
	return p
end
-- clarão que se apaga sozinho
local function flash(at: Vector3, color: Color3, range: number, power: number, secs: number)
	local p = spot("Flash", at)
	local l = Instance.new("PointLight") l.Color = color l.Range = range l.Brightness = bright(power) l.Parent = p
	UI.tween(l, secs, { Brightness = 0 })
	task.delay(secs + 0.1, function() p:Destroy() end)
end
-- o prêmio salta do baú com o número, para no ar e corre para a pessoa
local function leap(from: Vector3, list: { Chip })
	for i, c in list do
		task.delay((i - 1) * 0.16, function()
			local p = spot("Prize", from)
			local w = 38 + wide(c.text, 20)
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(w + 30, 44) bb.LightInfluence = 0 bb.Adornee = p bb.Parent = p
			local hold = UI.frame(bb, { Size = UDim2.fromOffset(w, 32), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1 })
			local pop = UI.new("UIScale", hold, { Scale = 0.3 }) :: UIScale
			Icons.put(hold, c.icon, 30, UDim2.fromOffset(0, 1), 3)
			UI.label(hold, c.text, { Size = UDim2.fromOffset(w - 34, 32), Position = UDim2.fromOffset(36, 0), Font = T.fontBold, TextSize = 20, TextColor3 = rgb(255, 240, 190), TextStrokeTransparency = 0, TextStrokeColor3 = T.ink, TextWrapped = false, Own = true })
			UI.tween(pop, 0.25, { Scale = 1.1 }, Enum.EasingStyle.Back)
			Sfx.play("seal", 0.03, 0.8, 1.1 + i * 0.16)
			local to = from + Vector3.new((i - (#list + 1) / 2) * 3.4, 2.6, 0)
			play(0.45, function(k) p.Position = from:Lerp(to, k) + Vector3.new(0, math.sin(k * math.pi) * 1.8, 0) end)
			task.wait(0.75)
			local r = rootOf()
			if r then
				play(0.3, function(k) p.Position = to:Lerp(r.Position, k * k) pop.Scale = 1.1 - k * 0.75 end)
				Fx.burst(r.Position, Art.GOLD, 6, 5, { up = true, life = 0.5 })
				Sfx.play("reveal", 0.03, 0.4, 1.3 + i * 0.12)
			end
			p:Destroy()
		end)
	end
end
-- a carta da frente aparece ao lado da pessoa e resolve o fecho
local function helper(v: Live, species: string)
	local r, sp = rootOf(), Cards.Species[species]
	if not r or not sp then return end
	local cam = workspace.CurrentCamera
	local at = r.Position + (if cam then cam.CFrame.RightVector else Vector3.xAxis) * -2.6
	local p = spot("Helper", Vector3.new(at.X, v.f.pos.Y + 1.4, at.Z))
	local bb, an = Animator.billboard(p, { kind = "creature", species = species } :: any, sp.size * 2.4, 0.4, true)
	bb.Parent = p
	an:play("appear")
	Fx.burst(p.Position, sp.color, 12, 7)
	Sfx.play("cry", 0.05, 0.8, 1)
	Balloon.say(p, pick(F.Tricked):format(pick(sp.name), pick(Road.Elements[sp.element])), { lift = 2.8, quiet = true })
	task.wait(0.55)
	an:play("cast")
	Sfx.play("open", 0.05, 1, 0.9)
	local lock = v.k.root.Position
	Fx.bolt(p.Position, lock, sp.element, sp.color, 0.4)
	task.wait(0.42)
	Fx.burst(lock, sp.color, 20, 9)
	Sfx.play(if sp.element == "Water" then "hit" else "break_", 0.05, 0.6, 1.3)
	if v.f.lock == "Water" then -- chiado: o fecho esfria e solta vapor
		for i = 0, 2 do task.delay(i * 0.12, function() Fx.burst(lock + Vector3.new(0, 0.6, 0), rgb(226, 232, 240), 7, 7, { up = true, life = 0.9 }) end) end
		if v.k.flame then v.k.flame:Destroy() v.k.flame = nil end
	else -- as raízes soltam o abraço
		Art.show(v.k, "root", false)
		for i = 0, 2 do task.delay(i * 0.1, function() Fx.burst(lock, rgb(120, 92, 64), 8, 7) end) end
	end
	task.delay(1.9, function()
		Fx.burst(p.Position, sp.color, 8, 6, { up = true })
		an:untrack()
		p:Destroy()
	end)
	task.wait(0.35)
end
local function openChest(v: Live, d: any)
	local k, f = v.k, v.f
	if type(d.by) == "string" then helper(v, d.by) end
	-- treme cada vez mais, com o tique subindo
	local beat = 0
	play(0.55, function(a)
		local s = 0.03 + a * 0.07
		Art.pose(k, a * a * 7 * math.abs(math.sin(a * 40)), CFrame.new((rng:NextNumber() - 0.5) * s, 0, 0) * CFrame.Angles(0, 0, math.sin(a * 46) * s * 0.7))
		if a > beat then
			beat += 0.27 - a * 0.12
			Sfx.play("hover", 0.02, 2, 0.7 + a * 0.7)
			Fx.burst(f.pos + Vector3.new(0, 0.4, 0), rgb(214, 200, 178), 3, 4)
		end
	end)
	-- estouro: a tampa passa do ponto e volta, o corpo dá um pulinho
	local mouth = f.pos + Vector3.new(0, 1.6, 0)
	Sfx.play("break_", 0.05, 0.4, 1.5) Sfx.play("open", 0.05, 1, 1.1) Sfx.play("reveal", 0.03, 0.9, 1.2)
	Fx.ring(mouth, Art.GOLD, 11) Fx.burst(mouth, Art.GOLD, 24, 13, { up = true, life = 1 }) Fx.burst(mouth, WHITE, 8, 9)
	flash(mouth, Art.GOLD, 20, 4, 1.6)
	leap(mouth, chips(d.prize))
	Art.dress(k, f.lock, true, true)
	play(0.5, function(a)
		local over = 1 + math.sin(a * math.pi * 3) * 0.24 * (1 - a) * (1 - a)
		Art.pose(k, Art.OPEN * math.min(1, a * 4) * over, CFrame.new(0, math.sin(math.min(1, a * 1.6) * math.pi) * 0.7, 0))
	end)
	Art.pose(k, Art.OPEN)
	task.wait(0.35)
	card({ icon = "gift", tone = Art.GOLD, title = pick(f.name), line = pick(f.text), prize = d.prize, count = d.count })
	Sfx.play("good", 0.02, 0.5, 1.1)
end

-- ===== lembrar um nome =====
local function orb(name: string, color: Color3, size: number): BasePart
	local p = Art.part(Vector3.one * size, color, true)
	p.Name = name p.Parent = folder
	return p
end
-- a luzinha sai da pedra, sobe e vai para o Lume (de longe, some no caminho e chega sozinha)
local function send(from: Vector3, color: Color3)
	held += 1
	local p = orb("NameLight", color, 0.5)
	p.Position = from
	local l = Instance.new("PointLight") l.Color = color l.Range = 12 l.Brightness = bright(1.6) l.Parent = p
	Sfx.play("reveal", 0.02, 0.8, 1.45)
	play(0.7, function(k) p.CFrame = CFrame.new(from + Vector3.new(math.sin(k * 7) * 0.8, k * 4, math.cos(k * 7) * 0.8)) * CFrame.Angles(k * 4, k * 5, 0) end)
	local a = p.Position
	local way = LAMP - a
	local gone = way.Magnitude > 110
	local b = if gone then a + way.Unit * 90 + Vector3.new(0, 18, 0) else LAMP
	local spark = 0
	Sfx.play("open", 0.03, 0.7, 1.3)
	play(1.5, function(k)
		local e = k * k * (3 - 2 * k)
		p.Position = a:Lerp(b, e) + Vector3.new(0, math.sin(e * math.pi) * 9, 0)
		if gone then p.Transparency = math.max(0, k - 0.7) / 0.3 end
		if k > spark then spark += 0.07 Fx.burst(p.Position, color, 2, 3, { life = 0.5 }) end
	end)
	if not gone then
		Fx.burst(LAMP, color, 14, 9, { up = true, life = 0.8 })
		Sfx.play("seal", 0.03, 0.7, 1.5)
	end
	p:Destroy()
	held -= 1
end
local function remember(v: Live, d: any)
	local k, f = v.k, v.f
	local name = pick(f.name)
	local n = utf8.len(name) or #name
	Sfx.play("page", 0.04, 3, 0.8)
	Fx.burst(k.root.Position, Art.VIOLET, 8, 6, { up = true, life = 0.9 })
	for i = 1, n do
		Art.write(k, f.name, i, false)
		Sfx.play("perfect", 0.01, 0.35, 0.5 + i * 0.07)
		Fx.burst(k.root.Position + Vector3.new(0, 0.2, 0), Art.VIOLET, 3, 4, { up = true, life = 0.5 })
		task.wait(0.17)
	end
	task.wait(0.12)
	Art.write(k, f.name, n, true)
	local color = LIGHTS[(d.names - 1) % #LIGHTS + 1]
	Fx.ring(k.root.Position, color, 9)
	Sfx.play("good", 0.02, 0.45, 1.25)
	task.spawn(send, k.root.Position + Vector3.new(0, 1.4, 0), color)
	local extra = pick(F.NameCount):format(d.names, #F.Names)
	if d.names >= #F.Names then extra ..= ". " .. pick(F.Waiting) end
	card({ icon = "camp", tone = Art.VIOLET, title = name, line = pick(f.text), prize = d.bonus, count = d.count, extra = extra })
	for _, m in F.Marks do if m.at == d.mark then task.delay(2.4, Pavio.say, m.say) end end
end

-- ===== luneta =====
local beams: { BasePart } = {}
local shining = 0
local function clearBeams()
	shining += 1
	for _, b in beams do b:Destroy() end
	table.clear(beams)
end
-- um facho em cima de cada achado que falta por perto. Baú = coluna cheia; nome = três pedaços, para não depender da cor
local function shine(from: Vector3)
	clearBeams()
	local my = shining
	local list = R.around(Data.slot(), from, F.Spy.reach)
	for i, f in list do
		task.delay(i * 0.18, function()
			if my ~= shining then return end
			local color = if f.kind == "name" then Art.VIOLET else Art.GOLD
			local cuts = if f.kind == "name" then 3 else 1
			local h = 54 / cuts
			for c = 1, cuts do
				local p = Art.part(Vector3.new(0.5, 0.2, 0.5), color, true)
				p.Name = "Beam" p.Transparency = 0.35 p.Position = f.pos + Vector3.new(0, 4 + (c - 0.5) * h, 0) p.Parent = folder
				p:SetAttribute("For", f.id)
				UI.tween(p, 0.5, { Size = Vector3.new(0.7, h * (if cuts > 1 then 0.72 else 1), 0.7) })
				table.insert(beams, p)
			end
			Sfx.play("perfect", 0.01, 0.4, 0.5 + math.min(i, 9) * 0.08)
		end)
	end
	task.delay(F.Spy.beams, function()
		if my ~= shining then return end
		for _, b in beams do UI.tween(b, 0.8, { Transparency = 1 }) end
		task.wait(0.9)
		if my == shining then clearBeams() end
	end)
	return #list
end
local function spy(f: F.Find, d: any)
	scene = true
	hideCard()
	lp:SetAttribute("Dialog", true) -- a cena é a dona da tela: sem Menu, sem aviso do mapa, sem balão
	local band = UI.frame(gui, { Name = "Spy", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	local ok, err = pcall(function()
		for y = 0, 1 do
			local h = if y == 0 then 40 else 72
			local b = UI.frame(band, { Size = UDim2.new(1, 0, 0, h), AnchorPoint = Vector2.new(0, y), Position = UDim2.new(0, 0, y, if y == 0 then -h else h), BackgroundColor3 = Color3.new(0, 0, 0) })
			UI.tween(b, 0.3, { Position = UDim2.fromScale(0, y) })
			if y == 1 then UI.label(b, pick(f.text), { Name = "SpyLine", Size = UDim2.new(1, -40, 1, -8), Position = UDim2.fromOffset(20, 4), Font = Enum.Font.Merriweather, TextSize = 17, TextColor3 = rgb(230, 220, 255), TextXAlignment = Enum.TextXAlignment.Center }) end
		end
		Sfx.play("open", 0.03, 1, 0.8)
		local views = f.views or {}
		for i, w in views do
			if lp:GetAttribute("InBattle") then break end
			WorldCamera.show(w.pos, w.dist, w.yaw)
			if i > 1 then Sfx.play("page", 0.04, 2) end
			task.wait(F.Spy.secs / #views)
		end
	end)
	band:Destroy()
	if not ok then warn("[Achados] luneta: " .. tostring(err)) end
	pcall(WorldCamera.back)
	lp:SetAttribute("Dialog", nil)
	scene = false
	local n = shine(f.pos)
	local say = pick(if n > 0 then F.Beams else F.NoBeams)
	if d.again then UI.toast(say, T.accent, 4) return end
	card({ icon = "lens", tone = Art.GOLD, title = pick(f.name), line = say, prize = d.prize, count = d.count })
	Sfx.play("good", 0.02, 0.5, 1.1)
end

-- ===== as luzes em volta do Lume =====
local swarm: { BasePart } = {}
local gather = 0 -- 0 = girando; 1 = todas dentro do lampião (cena dos doze nomes)
local function spin(t: number)
	local s, r = Data.slot(), rootOf()
	local on = s ~= nil and r ~= nil and Flags.isOn("Finds") and lp:GetAttribute("Arena") == nil and R.flat((r :: BasePart).Position, J.Pos) < FAR
	local n = if on then math.max(0, R.names(s) - held) else 0
	while #swarm > n do (table.remove(swarm) :: BasePart):Destroy() end
	while #swarm < n do table.insert(swarm, orb("LumeLight", LIGHTS[#swarm % #LIGHTS + 1], 0.42)) end
	if n == 0 then return end
	-- depois da cena, giram mais perto e mais devagar, como uma coroa em cima do lampião
	local crown = R.has(s, F.Last) and not scene
	local cfs = {}
	for i = 1, n do
		local a = t * (if crown then 0.45 else 0.7) + i / n * math.pi * 2
		local rad = if crown then 3.4 else 5 + math.sin(t * 0.6 + i) * 0.6
		local high = if crown then 7.4 else -1.5 + (i % 3) * 1.7
		local at = LAMP + Vector3.new(math.cos(a) * rad, high + math.sin(t * 1.7 + i * 2) * 0.35, math.sin(a) * rad)
		cfs[i] = CFrame.new(at:Lerp(LAMP, math.clamp(gather * n - (i - 1), 0, 1))) * CFrame.Angles(t + i, t * 1.3, 0)
	end
	workspace:BulkMoveTo(swarm, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end
-- cada nome sai do lampião e fica um instante no ar
local function shout(i: number)
	-- duas alas viradas para a câmera, três fileiras de cada lado: nenhum nome fica atrás de outro
	local side, k = if i % 2 == 1 then -1 else 1, (i - 1) // 2
	local cam = workspace.CurrentCamera.CFrame
	local right, back = cam.RightVector * Vector3.new(1, 0, 1), cam.LookVector * Vector3.new(-1, 0, -1)
	local at = LAMP + right.Unit * side * (if k % 2 == 0 then 6.6 else 13.4) + back.Unit * 3 + Vector3.new(0, 6 - k // 2 * 2.9 - k % 2 * 1.2, 0)
	local color = LIGHTS[(i - 1) % #LIGHTS + 1]
	local p = spot("NameTag", LAMP)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(7, 1.7) bb.LightInfluence = 0 bb.Adornee = p bb.Parent = p
	local l = UI.label(bb, pick(F.Names[i].name), { Size = UDim2.fromScale(1, 1), Font = T.fontBold, TextScaled = true, TextColor3 = color, TextStrokeTransparency = 0.1, TextStrokeColor3 = T.ink, TextXAlignment = Enum.TextXAlignment.Center })
	Sfx.play("perfect", 0.005, 0.5, 0.5 + i * 0.05)
	Fx.burst(LAMP, color, 8, 9)
	UI.tween(p, 0.9, { Position = at })
	task.delay(5.5, function()
		UI.tween(l, 0.5, { TextTransparency = 1, TextStrokeTransparency = 1 })
		task.wait(0.55)
		p:Destroy()
	end)
end
-- os doze nomes voltaram: as luzes entram no lampião, os nomes aparecem e o título chega
function M.last()
	if scene then return end
	scene = true
	hideCard()
	lp:SetAttribute("Dialog", true)
	local view = { pos = J.Pos + Vector3.new(0, 7, 0), dist = 34, star = 6 }
	local acts = {
		function() Sfx.play("reveal", 0.02, 0.8, 0.8) end,
		function()
			for i = 1, #F.Names do
				play(0.16, function(k) if scene then gather = (i - 1 + k) / #F.Names end end)
				if not scene then return end
				shout(i)
			end
		end,
		function()
			gather = 1
			Sfx.play("break_", 0.02, 0.6, 1.2) Sfx.play("good", 0.02, 0.9)
			Fx.ring(LAMP, Art.GOLD, 26) Fx.burst(LAMP, Art.GOLD, 30, 22, { up = true, life = 1.3 })
			flash(LAMP, Art.GOLD, 60, 3, 2)
		end,
	}
	local lines = {}
	for i, l in F.Scene.lines do table.insert(lines, { text = pick(l), npc = false, cam = "spot", at = view, on = acts[i] }) end
	local ok, err = pcall(Cutscene.scene, { title = pick(F.Scene.title), name = "", app = Road.Meets.cida.app, pitch = 1, lines = lines, act = function() end } :: any)
	if not ok then warn("[Achados] cena: " .. tostring(err)) end
	pcall(WorldCamera.back)
	lp:SetAttribute("Dialog", nil)
	scene, gather = false, 0
	UI.toast(pick(F.Scene.won), T.accent, 5)
	Sfx.play("good", 0.02, 0.8, 1.1)
end

-- ===== a criatura que dorme =====
local signs: { [BasePart]: BillboardGui } = {}
local function mineNap(): BasePart?
	for _, c in CollectionService:GetTagged("Creature") do
		if c:IsA("BasePart") and c:GetAttribute("NapFor") and c:GetAttribute("Owner") == lp.UserId then return c end
	end
	return nil
end
-- placa em cima dela: redonda, com olho fechado, quando o ronco para; quadrada, com um olho aberto, quando ela espia
local function sign(c: BasePart, phase: string)
	if signs[c] then signs[c]:Destroy() signs[c] = nil end
	if phase ~= "warn" and phase ~= "peek" and phase ~= "wake" then return end
	local alarm = phase ~= "warn"
	local text = pick(if phase == "warn" then F.Listen elseif phase == "peek" then F.Peek else F.Woke)
	local color = if alarm then T.bad else T.accent
	local w = 52 + wide(text, 15)
	local bb = Instance.new("BillboardGui")
	bb.Name = "NapSign" bb.LightInfluence = 0 bb.MaxDistance = 60 bb.StudsOffsetWorldSpace = Vector3.new(0, 4.4, 0) bb.Size = UDim2.fromOffset(w + 12, 48) bb.Adornee = c
	local box = UI.frame(bb, { Size = UDim2.fromOffset(w, 36), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = T.bg })
	if alarm then UI.px(box, color, 3) else UI.corner(box, 18) UI.stroke(box, color, 2) end
	local eye = UI.frame(box, { Size = UDim2.fromOffset(24, if alarm then 20 else 4), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), BackgroundColor3 = if alarm then rgb(255, 246, 214) else color })
	if alarm then
		UI.corner(eye, 8)
		UI.corner(UI.frame(eye, { Size = UDim2.fromOffset(9, 12), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = T.ink, ZIndex = 2 }), 4)
	end
	UI.label(box, text, { Name = "Say", Size = UDim2.fromOffset(w - 42, 36), Position = UDim2.fromOffset(41, 0), Font = T.fontBold, TextSize = 15, TextColor3 = color, TextWrapped = false, Own = true })
	local pop = UI.new("UIScale", box, { Scale = 0.5 }) :: UIScale
	UI.tween(pop, 0.14, { Scale = 1 }, Enum.EasingStyle.Back)
	bb.Parent = c
	signs[c] = bb
end
local lastNap, nextSnore, toldRule = "", 0, false
local napConn: RBXScriptConnection? = nil
local napOf: BasePart? = nil
local function loudness(c: BasePart): number
	local r = rootOf()
	return if r then math.clamp(1 - ((c.Position - r.Position).Magnitude - 8) / 40, 0, 1) else 0
end
-- a placa e o som saem na hora em que o servidor muda, sem esperar a próxima conferida
local function turn(c: BasePart)
	local phase = if c:GetAttribute("Engaged") or lp:GetAttribute("InBattle") or lp:GetAttribute("StepParty") then "" else (c:GetAttribute("Nap") :: string?) or ""
	if phase == lastNap then return end
	lastNap = phase
	local loud = loudness(c)
	sign(c, if loud > 0 then phase else "")
	if loud <= 0 then return end
	if phase == "warn" then Sfx.play("fake", 0.02, 0.9 * loud, 0.9) elseif phase == "peek" then Sfx.play("cue", 0.01, 0.45 * loud, 0.8) end
end
local function nap()
	local c = mineNap()
	if c ~= napOf then
		if napConn then napConn:Disconnect() napConn = nil end
		for p, s in signs do s:Destroy() signs[p] = nil end
		napOf, lastNap = c, ""
		if c then napConn = c:GetAttributeChangedSignal("Nap"):Connect(function() turn(c) end) end
	end
	if not c then return end
	turn(c)
	local loud = loudness(c)
	if (lastNap == "snore" or lastNap == "deep") and loud > 0 and os.clock() >= nextSnore then
		nextSnore = os.clock() + 1.35
		Sfx.play("growl", 0.04, 0.26 * loud, 0.75)
		task.delay(0.62, function() if lastNap == "snore" or lastNap == "deep" then Sfx.play("growl", 0.04, 0.13 * loud, 1.05) end end)
	end
	if not toldRule and lastNap ~= "deep" and lastNap ~= "" and loud > 0.35 then
		-- a regra é dita uma vez: pelo Pavio, ou no aviso de cima para quem o deixou calado
		toldRule = true
		if not Flags.isOn("Pavio") or Data.settings().quietGuide == true then UI.toast(pick(F.Rule), T.accent, 4) else Pavio.say("guard") end
	end
end

-- ===== o faro do Pavio =====
local nextTrail, nextWord = 0, 0
local function sniff(me: Vector3, n: R.Now)
	local f: F.Find? = nil
	if not scene and lp:GetAttribute("InBattle") == nil then f = R.nearest(Data.slot(), me, F.Sniff, n) end
	Pavio.sense(if f then f.pos else nil)
	if not f or not Flags.isOn("Pavio") then return end
	local t = os.clock()
	local from = Pavio.where()
	if from and t >= nextTrail and not Interact.blocked() then
		nextTrail = t + 2
		local way = f.pos + Vector3.new(0, 1.6, 0) - from
		local len = way.Magnitude
		if len > 1 then
			local color = if f.kind == "name" then Art.VIOLET else Art.GOLD
			for i = 1, 4 do task.delay(i * 0.09, function() Fx.burst(from + way.Unit * math.min(len, i * 1.7), color, 2, 2.6, { life = 0.6 }) end) end
		end
	end
	if t >= nextWord and Pavio.say("sniff") then nextWord = t + F.SniffTalk end
end

-- ===== ligar tudo =====
local function look()
	local s, r = Data.slot(), rootOf()
	if s == nil or lp:GetAttribute("Arena") or not Flags.isOn("Finds") then
		for id, v in live do if not v.busy then drop(id) end end
		if #beams > 0 then clearBeams() end
		Pavio.sense(nil)
		return
	end
	if not r then return end
	local me, n, t = r.Position, now(), os.clock()
	for _, f in F.List do
		local d = R.flat(me, f.pos)
		local v = live[f.id]
		if not v then
			if d >= F.Draw then continue end
			v = build(f)
			live[f.id] = v
		elseif d > F.Draw + 14 and not v.busy then
			drop(f.id)
			continue
		end
		if not v.busy and not scene then
			local taken, awake = R.has(s, f.id), awakeNow(f, n)
			if taken ~= v.taken or awake ~= v.awake then
				local rise = awake and not v.awake and not taken
				dress(v, n)
				if rise and d < 60 then -- a hora dele chegou à vista da pessoa: abre os olhos
					Fx.burst(f.pos + Vector3.new(0, 2, 0), Art.GOLD, 10, 8, { up = true, life = 0.9 })
					Sfx.play("reveal", 0.03, 0.4, 0.9)
				end
			end
		end
		promptFor(v, n)
		if t >= v.glint and not v.taken and not v.busy then
			v.glint = t + F.Glint
			if d < 70 then Fx.burst(f.pos + Vector3.new(rng:NextNumber(-0.9, 0.9), 1.9, 0.5), if f.kind == "name" then Art.VIOLET else rgb(255, 240, 180), 3, 3.4, { up = true, life = 0.7 }) end
		end
	end
	nap()
	sniff(me, n)
	-- os doze nomes voltaram e a pessoa chegou ao Lume, com a tela livre: a cena toca
	if held == 0 and not scene and not cardFrame and not waiting() and R.ready(s) and R.flat(me, J.Pos) < F.LastReach and not Interact.blocked()
		and lp:GetAttribute("Cinema") == nil and lp:GetAttribute("Telling") == nil and lp:GetAttribute("Naming") == nil then
		asked = { id = F.Last, at = t }
		Net.fire("FindLast", true)
	end
end
local function got(d: any)
	asked = nil
	local f = if type(d) == "table" then F.ById[d.id] else nil
	if not f then return end
	if f.kind == "scope" then if not scene then spy(f, d) end return end
	local v = live[f.id]
	if not v then -- a peça não está nesta tela: fica só o cartão
		card({ icon = "gift", tone = Art.GOLD, title = pick(f.name), line = pick(f.text), prize = d.prize, count = d.count })
		return
	end
	v.busy = true
	if v.prompt then v.prompt:Destroy() v.prompt = nil end
	local ok, err = pcall(if f.kind == "name" then remember else openChest, v, d)
	if not ok then warn("[Achados] " .. f.id .. ": " .. tostring(err)) end
	v.taken, v.awake = true, true
	-- o save costuma chegar durante a cena; se demorar, a peça fica do jeito novo até ele chegar
	if not R.has(Data.slot(), f.id) then task.wait(1) end
	v.busy = false
end

function M.start()
	folder = Instance.new("Folder") folder.Name = "Finds" folder.Parent = workspace
	gui = UI.gui("Finds", 14)
	UI.scaleToFit(gui, 820, 400)
	Net.on("FindGot", function(d) task.spawn(got, d) end)
	Net.on("FindNo", function(d)
		asked = nil
		if type(d) == "table" and type(d.id) == "string" and type(d.why) == "string" then deny(d.id, d.why) end
	end)
	Net.on("FindWoke", function()
		local c = mineNap()
		Sfx.play("roar", 0.03, 0.8, 1.2)
		if c then Fx.burst(c.Position, T.bad, 18, 10) Fx.ring(c.Position, T.bad, 10) end
	end)
	Net.on("FindWon", function()
		task.spawn(function() -- só depois da tela de resultado
			repeat task.wait(0.4) until lp:GetAttribute("InBattle") == nil and lp:GetAttribute("Arena") == nil
			task.wait(0.8)
			while lp:GetAttribute("Dialog") do task.wait(0.4) end -- a escolha da Lembrança vem primeiro
			UI.toast(pick(F.Won), T.good, 4)
		end)
	end)
	Net.on("FindLit", function() asked = nil task.spawn(M.last) end)
	lp:GetAttributeChangedSignal("InBattle"):Connect(function() if lp:GetAttribute("InBattle") then hideCard() clearBeams() end end)
	for _, a in { "MenuOpen", "Cinema" } do lp:GetAttributeChangedSignal(a):Connect(function() if lp:GetAttribute(a) then hideCard() end end) end
	task.spawn(function()
		while true do
			task.wait(0.25)
			local ok, err = pcall(look)
			if not ok then warn("[Achados] " .. tostring(err)) task.wait(3) end
		end
	end)
	local acc = 0
	RunService.RenderStepped:Connect(function(dt)
		acc += dt
		if acc < (if Sense.less() then 1 / 12 else 1 / 30) then return end
		acc = 0
		spin(os.clock())
	end)
end
return M
