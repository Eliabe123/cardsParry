--!strict
-- Obras do Lume na tela de cada pessoa: os prédios sobem pelo save dela (só de perto), o quadro na praça, a festa de cada obra,
-- o que cada prédio faz no mapa e a vila que lembra da patente (Lib/FameWorld). Quem constrói e paga é o WorkService.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Sfx = require(Lib.Sfx)
local Fx = require(Lib.PixelFx)
local Balloon = require(Lib.Balloon)
local Animator = require(Lib.SpriteAnimator)
local Sense = require(Lib.WorldSense)
local Art = require(Lib.WorksArt)
local Panel = require(Lib.WorksPanel)
local Fame = require(Lib.FameWorld)
require(Lib.WorldPoses)
local Text = require(RS.Shared.Configs.Text)
local Flags = require(RS.Shared.Configs.Flags)
local Cards = require(RS.Shared.Configs.Cards)
local Cosmetics = require(RS.Shared.Configs.Cosmetics)
local Road = require(RS.Shared.Configs.Road)
local W = require(RS.Shared.Configs.Works)
local R = require(RS.Shared.Logic.WorkRules)
local Net = require(RS.Shared.NetClient)
local Data = require(script.Parent.DataController)
local Interact = require(script.Parent.Interact)
local WorldCamera = require(script.Parent.WorldCamera)
local M = {}
local T = UI.T
local lp = Players.LocalPlayer
local V = Vector3.new
local rgb = Color3.fromRGB
local function L(pt: string, en: string): string return if Text.lang == "en" then en else pt end
local CONFETTI = { rgb(255, 208, 92), rgb(122, 212, 250), rgb(112, 214, 128), rgb(232, 90, 120), rgb(246, 236, 212) }

-- um prédio desenhado. key = o que está nele agora (degrau e o que muda por cima)
type Built = { model: Model, level: number, anchor: BasePart, pp: ProximityPrompt, key: string, extra: { Instance }, anims: { any }, walkers: { BasePart } }
local built: { [string]: Built } = {}
local board: { model: Model, anchor: BasePart, pp: ProximityPrompt, count: TextLabel, mark: BillboardGui, key: string }? = nil
local seen: { [string]: number } = {} -- o degrau que a tela já mostrou (subiu = anima)
local slotId: any = nil
local raising: { [string]: boolean } = {}
local told: { [string]: boolean } = {} -- "já dá para levantar" dito nesta visita
local warned: { [Instance]: boolean } = {}
local bonus: { string } = {}
local intro = false
local nextElite, nextTell = 0, 0
local follower: { part: BasePart, an: any, species: string, pos: Vector3? }? = nil

local function root(): BasePart? local c = lp.Character return c and c:FindFirstChild("HumanoidRootPart") :: BasePart? end
local function flat(a: Vector3, b: Vector3): number return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude end
local function home(): Instance return workspace:FindFirstChild("World") or workspace end
-- tocar num botão: só conversa, cena, luta ou Menu seguram. Aviso, balão e festa esperam também o nome da área sair da tela
local function can(): boolean return not Interact.blocked() and lp:GetAttribute("Cinema") == nil and not Panel.isOpen() end
local function free(): boolean return can() and lp:GetAttribute("Telling") == nil and lp:GetAttribute("Naming") == nil end

local floors: { [string]: number } = {}
local function floor(key: string, at: Vector3): number
	if floors[key] then return floors[key] end
	local q = RaycastParams.new()
	q.FilterType = Enum.RaycastFilterType.Exclude
	local skip: { Instance } = {}
	if lp.Character then table.insert(skip, lp.Character) end
	for _, m in home():GetChildren() do if m.Name == "Work" then table.insert(skip, m) end end
	q.FilterDescendantsInstances = skip
	local hit = workspace:Raycast(V(at.X, 30, at.Z), V(0, -40, 0), q)
	local y = if hit then math.min(hit.Position.Y, 2) else 0.5
	if hit then floors[key] = y end
	return y
end

local function part(parent: Instance, cf: CFrame, size: Vector3, color: Color3, name: string?): Part
	local p = Instance.new("Part")
	p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic p.Color = color p.Size = size p.CFrame = cf
	if name then p.Name = name end
	p.Parent = parent
	return p
end
local function ghost(parent: Instance, pos: Vector3, name: string): Part
	local p = part(parent, CFrame.new(pos), V(1, 1, 1), rgb(0, 0, 0), name)
	p.Transparency = 1
	return p
end
local function surface(p: BasePart, per: number): SurfaceGui
	local g = Instance.new("SurfaceGui") g.Face = Enum.NormalId.Back g.PixelsPerStud = per g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud g.MaxDistance = 110 g.LightInfluence = 0.3 g.Parent = p
	return g
end
local function words(p: Instance, text: string, y: number, h: number, color: Color3): TextLabel
	local l = Instance.new("TextLabel") l.BackgroundTransparency = 1 l.Size = UDim2.fromScale(0.94, h) l.Position = UDim2.fromScale(0.03, y) l.Text = text l.TextScaled = true l.Font = Enum.Font.GothamBold l.TextColor3 = color l.Parent = p
	return l
end
local function prompt(parent: BasePart, reach: number): ProximityPrompt
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = "Obra" pp.ObjectText = "" pp.MaxActivationDistance = reach pp.RequiresLineOfSight = false pp.Style = Enum.ProximityPromptStyle.Custom
	pp.Parent = parent
	return pp
end
-- troca o texto do aviso (o Interact lê quando o aviso aparece: apaga e acende para ler de novo)
local function label(pp: ProximityPrompt, pt: string, en: string, subPt: string, subEn: string, tint: Color3)
	if pp:GetAttribute("Pt") == pt and pp:GetAttribute("SubPt") == subPt and pp:GetAttribute("En") == en then return end
	pp:SetAttribute("Pt", pt) pp:SetAttribute("En", en) pp:SetAttribute("SubPt", subPt) pp:SetAttribute("SubEn", subEn) pp:SetAttribute("Tint", tint)
	if pp.Enabled then pp.Enabled = false task.defer(function() pp.Enabled = true end) end
end

-- ===== abrir a tela =====
function M.open(sel: string?)
	local s = Data.slot()
	if not s or not R.on() or not can() or lp:GetAttribute("InBattle") ~= nil then return end
	Panel.open(s, sel, function(id, stage) Net.fire("WorkBuild", { id = id, stage = stage }) end, function() end)
end

local function use(id: string)
	local s = Data.slot()
	if not s or not can() then return end
	if R.daily(s, id, os.time()) and (id == "cais" or id == "sino") then Net.fire("WorkUse", { what = id }) else M.open(id) end
end

-- ===== desenho =====
local function drop(id: string)
	local e = built[id]
	if not e then return end
	built[id] = nil
	for _, an in e.anims do an:untrack() end
	e.model:Destroy()
end

local function sprite(e: Built, spec: any, pos: Vector3, size: number, name: string): (BasePart, any)
	local p = ghost(e.model, pos, name)
	local bb, an = Animator.billboard(p, spec, size, 0.1)
	bb.Parent = p
	table.insert(e.anims, an)
	return p, an
end

-- o que o save põe por cima do desenho: cartas passeando no ninho, o time no muro da arena
local function extras(id: string, e: Built, s: any, y: number)
	local b = W.Buildings[id]
	if id == "ninho" and e.level >= 1 then
		local deck: { [string]: boolean } = {}
		for _, u in s.deck do local c = s.cards[u] if c then deck[c.species] = true end end
		local bench = {}
		for _, c in s.cards do if not deck[c.species] and Cards.Species[c.species] and not table.find(bench, c.species) then table.insert(bench, c.species) end end
		table.sort(bench)
		for i = 1, math.min(3, #bench) do
			local a = i / 3 * math.pi * 2
			local p = sprite(e, { kind = "creature", species = bench[i] }, b.pos + V(math.cos(a) * 2.4, y + 1.9, math.sin(a) * 2.4), 2.2, "Walker")
			table.insert(e.walkers, p)
		end
	elseif id == "arena" and e.level >= 3 then
		local wall = e.model:FindFirstChild("Wall") :: BasePart?
		if not wall then return end
		local g = surface(wall, 24)
		words(g, L("SEU TIME", "YOUR TEAM"), 0.02, 0.2, rgb(255, 236, 190))
		local n = 0
		for _, u in s.deck do
			local c = s.cards[u]
			if c and Cards.Species[c.species] and n < 4 then
				local f = UI.frame(g, { Name = "Painted", Size = UDim2.fromScale(0.23, 0.68), Position = UDim2.fromScale(0.02 + n * 0.245, 0.26), BackgroundColor3 = Cards.Elements[Cards.Species[c.species].element], BackgroundTransparency = 0.45 })
				table.insert(e.anims, Animator.new(f, { kind = "creature", species = c.species } :: any))
				n += 1
			end
		end
	end
end

local function extraKey(id: string, level: number, s: any): string
	if id == "ninho" and level >= 1 then local n = 0 for _ in s.cards do n += 1 end return n .. table.concat(s.deck, ",") end
	if id == "arena" and level >= 3 then return table.concat(s.deck, ",") end
	return ""
end

local function draw(id: string, s: any)
	local b, level = W.Buildings[id], R.level(s, id)
	local key = level .. "|" .. extraKey(id, level, s) .. "|" .. Text.lang
	local old = built[id]
	if old and old.key == key then return end
	drop(id)
	local model = Instance.new("Model")
	model.Name = "Work"
	model:SetAttribute("Work", id)
	model.Parent = home()
	local y = floor(id, b.pos)
	local anchor = ghost(model, b.pos + V(0, y + 1.2, b.size.Z / 2 + 0.6), "Anchor")
	local pp = prompt(anchor, 9)
	pp.Triggered:Connect(function() use(id) end)
	local e: Built = { model = model, level = level, anchor = anchor, pp = pp, key = key, extra = {}, anims = {}, walkers = {} }
	built[id] = e
	local rise = raising[id]
	raising[id] = nil
	local k = 0
	for _, q in Art.specs(id) do
		if (q.s == 0 and level == 0) or (q.s >= 1 and q.s <= level) then
			local cf = CFrame.new(b.pos.X + q.x, y + q.y + q.sy / 2, b.pos.Z + q.z) * CFrame.Angles(math.rad(q.tilt or 0), math.rad(q.yaw or 0), 0)
			local p = part(model, cf, V(q.sx, q.sy, q.sz), q.c, q.name)
			if q.neon then p.Material = Enum.Material.Neon end
			if q.name == "Sign" then
				local g = surface(p, 40)
				words(g, Text.pick(b.short), 0.04, 0.56, rgb(58, 36, 34))
				words(g, L("obra parada", "not built yet"), 0.6, 0.34, rgb(96, 62, 48))
			end
			-- o degrau novo cai peça por peça
			if rise and q.s == level then
				k += 1
				local n, wait = k, math.min(1.7, k * (1.7 / 26))
				p.CFrame = cf + V(0, 14, 0)
				p.Transparency = 1
				task.delay(wait, function()
					if not p.Parent then return end
					p.Transparency = 0
					UI.tween(p, 0.28, { CFrame = cf }, Enum.EasingStyle.Back)
					if n % 3 == 1 then Sfx.play(if n % 2 == 0 then "anvil" else "creak", 0.12, 0.6, 0.9 + (n % 5) * 0.08) end
					if n % 4 == 1 and not Sense.less() then task.delay(0.26, function() Fx.dust(V(cf.Position.X, y + 0.2, cf.Position.Z), if n % 2 == 0 then 1 else -1, 2.4) end) end
				end)
			end
		end
	end
	extras(id, e, s, y)
end

local function drawBoard(s: any)
	if not board then
		local model = Instance.new("Model")
		model.Name = "Work"
		model:SetAttribute("Work", "board")
		model.Parent = home()
		local at, y = W.Board.pos, floor("board", W.Board.pos)
		local function box(x: number, h: number, z: number, sx: number, sy: number, sz: number, c: Color3, name: string?): Part return part(model, CFrame.new(at.X + x, y + h + sy / 2, at.Z + z), V(sx, sy, sz), c, name) end
		for _, x in { -2.6, 2.6 } do box(x, 0, 0, 0.45, 5.4, 0.45, rgb(84, 56, 48)) end
		local face = box(0, 1.9, 0.05, 5, 3.2, 0.3, rgb(164, 116, 76), "WorkBoard")
		box(0, 5.2, 0, 6, 0.4, 1.3, rgb(206, 78, 70)) box(0, 5.6, 0, 4.4, 0.35, 0.8, rgb(228, 108, 92))
		box(-2.1, 0, 0.7, 1.2, 0.8, 0.9, rgb(136, 134, 148)) box(2, 0, 0.8, 1.6, 0.35, 0.7, rgb(188, 140, 96))
		local g = surface(face, 40)
		words(g, L("OBRAS DO LUME", "LUME WORKS"), 0.05, 0.3, rgb(58, 36, 34))
		local count = words(g, "", 0.38, 0.54, rgb(72, 40, 30))
		local anchor = ghost(model, at + V(0, y + 1.4, 1.4), "Anchor")
		local pp = prompt(anchor, 9)
		pp.Triggered:Connect(function() M.open() end)
		-- o "!" que boia quando dá para levantar alguma coisa
		local mark = Instance.new("BillboardGui")
		mark.Name = "Ready" mark.Size = UDim2.fromOffset(34, 34) mark.StudsOffsetWorldSpace = V(0, 3.6, 0) mark.LightInfluence = 0 mark.MaxDistance = 80 mark.AlwaysOnTop = true mark.Enabled = false mark.Adornee = face mark.Parent = face
		local m = UI.label(mark, "!", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0, BackgroundColor3 = T.accent, TextColor3 = T.bg, Font = T.fontBold, TextSize = 24, TextXAlignment = Enum.TextXAlignment.Center, Own = true })
		UI.px(m, rgb(246, 236, 212))
		board = { model = model, anchor = anchor, pp = pp, count = count, mark = mark, key = "" }
	end
	local b = board :: any
	local n, ready = R.total(s), #R.ready(s)
	local key = n .. "|" .. ready .. "|" .. Text.lang
	if b.key == key then return end
	b.key = key
	b.count.Text = L(("Vila: %d de %d\n%d para levantar"):format(n, R.Max, ready), ("Village: %d of %d\n%d ready to build"):format(n, R.Max, ready))
	b.mark.Enabled = ready > 0
	label(b.pp, "Obras", "Works", if ready > 0 then ready .. " para levantar" else "a vila, de volta", if ready > 0 then ready .. " ready to build" else "bring the village back", T.accent)
end

local function refreshPrompt(id: string, e: Built, s: any)
	local b = W.Buildings[id]
	local daily = (id == "cais" or id == "sino") and R.daily(s, id, os.time())
	if daily and id == "cais" then label(e.pp, "Pegar cesta", "Take basket", "Cesta da Mara", "Mara's basket", b.tint)
	elseif daily then label(e.pp, "Tocar o sino", "Ring the bell", "festa uma vez por dia", "a party once a day", b.tint)
	elseif R.can(s, id) then
		local c = R.cost(s, id) :: any
		label(e.pp, if e.level == 0 then "Construir" else "Melhorar", if e.level == 0 then "Build" else "Upgrade", b.short.pt .. "  ·  " .. c.gold .. " de ouro", b.short.en .. "  ·  " .. c.gold .. " gold", T.accent)
	else label(e.pp, "Ver obra", "See works", b.short.pt .. "  ·  " .. e.level .. "/3", b.short.en .. "  ·  " .. e.level .. "/3", b.tint) end
	if id == "cais" then
		for _, p in e.model:GetChildren() do if p.Name == "Basket" and p:IsA("BasePart") and p.Transparency < 1 ~= daily then p.Transparency = if daily then 0 else 1 end end
	end
end

local function unfollow() if follower then follower.an:untrack() follower.part:Destroy() follower = nil end end
local function clear()
	for id in table.clone(built) do drop(id) end
	if board then board.model:Destroy() board = nil end
	unfollow()
	Fame.sync(nil)
	Panel.close()
end

-- ===== festas =====
local function confetti(at: Vector3, n: number)
	for i = 1, n do
		task.delay((i - 1) * 0.16, function()
			Fx.burst(at + V(math.random(-4, 4), math.random(-1, 3), math.random(-3, 3)), CONFETTI[(i - 1) % #CONFETTI + 1], if Sense.less() then 6 else 12, 7, { up = true, life = 0.9 })
		end)
	end
end

-- a festa dos 16 degraus: fogos e a vila na praça por um tempo
local function party()
	local folder = Instance.new("Folder") folder.Name = "WorksParty" folder.Parent = workspace
	local anims = {}
	for i, id in { "cida", "bento", "rufo", "aurora", "nilo" } do
		local meet = (Road.Meets :: any)[id]
		if meet then
			local p = ghost(folder, V(-9 + i * 3.4, 3.4, 17 + (i % 2) * 2), "Guest")
			local bb, an = Animator.billboard(p, { kind = "trainer", appearance = meet.app }, 6.2, 0.1)
			bb.Parent = p
			table.insert(anims, an)
			task.delay(i * 0.25, function() if p.Parent then an:play("wave") end end)
		end
	end
	local shots = if Sense.less() or Data.settings().reducedFlash then 4 else 9
	for i = 1, shots do
		task.delay(i * 0.55, function()
			local at = V(math.random(-18, 16), math.random(14, 22), math.random(-4, 22))
			Sfx.play("thunder", 0.1, 0.25, 1.8)
			Fx.ring(at, CONFETTI[i % #CONFETTI + 1], 8)
			Fx.burst(at, CONFETTI[i % #CONFETTI + 1], 16, 10, { life = 1.1 })
		end)
	end
	UI.toast(Text.pick(W.Party), T.accent, 4)
	task.delay(14, function() for _, an in anims do an:untrack() end folder:Destroy() end)
end

local function title(id: string)
	local it = Cosmetics.Items[id]
	if it then Sfx.play("seal", 0.02) UI.toast(L("Título novo: ", "New title: ") .. Text.pick(it.name) .. L(". Veja no Menu, em Visuais.", ". See it in the Menu, under Looks."), T.accent, 4) end
end

local function celebrate(d: any)
	local b = W.Buildings[d.id]
	if not b then return end
	Panel.close()
	local st = b.stages[d.stage]
	local y = floors[d.id] or 0.5
	local top = b.pos + V(0, y + math.min(b.size.Y, 9) * 0.62, b.size.Z / 2)
	if can() then WorldCamera.show(b.pos + V(0, 3, 0), 24 + b.size.X, 0, b.size.X) end
	Sfx.play("open", 0.02)
	task.delay(1.9, function()
		Sfx.play("reveal", 0.02)
		Fx.ring(b.pos + V(0, y + 0.5, 0), b.tint, b.size.X * 1.6)
		confetti(top, if d.stage == 3 then 10 else 6)
		UI.toast(("%s %d/3: %s"):format(Text.pick(b.name), d.stage, Text.pick(st.gain)), b.tint, 4)
		local e = built[d.id]
		if e then Balloon.say(ghost(e.model, top, "Voice"), Text.pick(st.who) .. ": " .. Text.pick(st.line), { lift = 1.5, pitch = 1.1, hold = 1.2, color = b.tint }) end
	end)
	task.delay(4.8, function()
		WorldCamera.back()
		for _, m in W.Marks do
			if m.n == d.mark then
				if m.title then title(m.title) end
				if m.party then party() end
				if m.statue then
					Sfx.play("good", 0.02)
					local p = workspace:FindFirstChild("Fame")
					local at = ghost(if p then p else home(), W.Statue + V(0, 9, 0), "Otto")
					Balloon.say(at, Text.pick(W.Otto.who) .. ": " .. Text.pick(W.Otto.line), { lift = 1, pitch = 0.85, hold = 3 })
					confetti(W.Statue + V(0, 7, 0), 12)
				end
			end
		end
	end)
end

local NO: { [string]: { string } } = {
	used = { "Hoje já foi. Amanhã tem mais.", "Done for today. More tomorrow." },
	far = { "Chegue mais perto da obra ou do quadro.", "Get closer to the site or the board." },
	gold = { "Ouro insuficiente.", "Not enough gold." },
	mats = { "Faltam materiais guardados. Descanse numa fogueira.", "Not enough stored materials. Rest at a campfire." },
	max = { "Essa obra já está completa.", "That building is already complete." },
}
local function answer(d: any)
	if type(d) ~= "table" then return end
	if d.s == "built" then celebrate(d)
	elseif d.s == "basket" then
		Sfx.play("good", 0.03)
		local got = {}
		if d.n > 0 then table.insert(got, d.n .. " " .. Text.get(d.element)) end
		if d.gold > 0 then table.insert(got, d.gold .. L(" de ouro", " gold")) end
		if d.seals > 0 then table.insert(got, d.seals .. L(" Selos", " Seals")) end
		UI.toast(if #got > 0 then L("Cesta da Mara: ", "Mara's basket: ") .. table.concat(got, ", ") .. "." else L("Seu depósito está cheio. A Mara guardou a cesta vazia, rindo.", "Your storage is full. Mara kept the empty basket, laughing."), T.good, 3.4)
		local e = built.cais
		if e then confetti(e.anchor.Position + V(0, 1, -2), 3) end
	elseif d.s == "bell" then
		local e = built.sino
		-- badalada: três batidas e o sino balança
		for i = 0, 2 do task.delay(i * 0.55, function() Sfx.play("anvil", 0.02, 0.9, 1.7) Sfx.play("seal", 0.02, 0.5, 0.7) end) end
		if e then
			local pivot = CFrame.new(W.Buildings.sino.pos + V(0, (floors.sino or 0.5) + 8, 0))
			for _, p in e.model:GetChildren() do
				if p.Name ~= "Bell" or not p:IsA("BasePart") then continue end
				local rest = pivot:ToObjectSpace(p.CFrame)
				for i, a in { 24, -20, 14, -9, 4, 0 } do task.delay((i - 1) * 0.28, function() if p.Parent then UI.tween(p, 0.27, { CFrame = pivot * CFrame.Angles(0, 0, math.rad(a)) * rest }) end end) end
			end
			Fx.ring(W.Buildings.sino.pos + V(0, 8, 0), W.Buildings.sino.tint, 14)
		end
		local t = if d.mins > 0 then L(("BLÉM! Banquete servido por %d min."):format(d.mins), ("DONG! Feast served for %d min."):format(d.mins)) else L("BLÉM! A vila ouviu.", "DONG! The village heard.")
		if d.seals > 0 then t ..= L((" Caíram %d Selos do telhado."):format(d.seals), (" %d Seals fell off the roof."):format(d.seals)) end
		UI.toast(t, T.accent, 3.6)
	elseif d.s == "bonus" then
		local got = {}
		if d.xp > 0 then table.insert(got, "+" .. d.xp .. " XP") end
		if d.gold > 0 then table.insert(got, "+" .. d.gold .. L(" ouro", " gold")) end
		if d.seals > 0 then table.insert(got, "+" .. d.seals .. L(" Selo", " Seal")) end
		if #got > 0 then table.insert(bonus, L("A vila mandou: ", "From the village: ") .. table.concat(got, ", ")) end
	elseif d.s == "no" and NO[d.why] then
		Sfx.play("note", 0, 0.7)
		UI.toast(L(NO[d.why][1], NO[d.why][2]), T.bad)
	end
end

-- ===== o passo a passo =====
local function elites(s: any, me: Vector3)
	if not R.has(s, "sino", 1) or os.clock() < nextElite then return end
	nextElite = os.clock() + 2 -- olha de 2 em 2 s; achou, fica 30 s quieto
	for c in table.clone(warned) do if not c.Parent then warned[c] = nil end end
	for _, c in CollectionService:GetTagged("Creature") do
		if c:IsA("BasePart") and c:GetAttribute("Elite") and not warned[c] and flat(c.Position, me) < 110 and flat(c.Position, me) > 18 then
			warned[c] = true
			nextElite = os.clock() + 30
			local sp = Cards.Species[c:GetAttribute("Species") :: string]
			Sfx.play("anvil", 0.02, 0.5, 1.9)
			Fx.ring(c.Position, W.Buildings.sino.tint, 9)
			UI.toast(L("Blém! O sino viu uma Elite perto: ", "Dong! The bell spotted an Elite nearby: ") .. (if sp then Text.pick(sp.name) else "?"), W.Buildings.sino.tint, 3.2)
			return
		end
	end
end

local function follow(s: any)
	local c = if R.has(s, "ninho", 3) and s.vanguard then s.cards[s.vanguard] else nil
	local species = c and Cards.Species[c.species] and c.species
	if follower and follower.species ~= species then unfollow() end
	if species and not follower then
		local p = ghost(workspace, V(0, -50, 0), "WorkFollower")
		local bb, an = Animator.billboard(p, { kind = "creature", species = species }, 2.8, 0.1)
		bb.Parent = p
		follower = { part = p, an = an, species = species, pos = nil }
	end
end

local ticks = 0
local function tick()
	ticks += 1
	local s, r = Data.slot(), root()
	if not R.on() or not s or s.tutorialDone ~= true then clear() return end
	if not r then return end
	local me = r.Position
	local busy = lp:GetAttribute("InBattle") ~= nil or lp:GetAttribute("Arena") ~= nil
	if busy then
		Panel.close()
		if follower then (follower.part :: any).Position = V(0, -50, 0) follower.pos = nil end
		return
	end
	for _, id in W.Order do
		if flat(me, W.Buildings[id].pos) <= W.Draw then
			draw(id, s)
			local e = built[id]
			if e then
				refreshPrompt(id, e, s)
				-- quem está no banco passeia em volta do ninho
				if #e.walkers > 0 and ticks % 6 == 0 then
					for i, p in e.walkers do
						local a = ticks / 30 + i / #e.walkers * math.pi * 2
						UI.tween(p, 1.5, { Position = V(W.Buildings[id].pos.X + math.cos(a) * 2.6, p.Position.Y, W.Buildings[id].pos.Z + math.sin(a) * 2.6) }, Enum.EasingStyle.Linear)
					end
				end
			end
		else drop(id) end
	end
	local close = flat(me, W.Board.pos) <= W.Draw
	if close then drawBoard(s) elseif board then board.model:Destroy() board = nil end
	follow(s)
	Fame.sync(s)
	Fame.tick(me, not free())
	if not free() then return end
	if #bonus > 0 then UI.toast(table.remove(bonus, 1) :: string, T.good, 2.8) end
	elites(s, me)
	if not close then return end
	-- quem chama para a primeira obra
	if not intro and board and R.total(s) == 0 and flat(me, W.Board.pos) < 24 then
		intro = true
		local who = if (s.lume or 0) >= 1 then W.Intro.bento else W.Intro.brasa
		Balloon.say(board.anchor, Text.pick(who) .. ": " .. Text.pick(W.Intro.line), { lift = 6, pitch = 0.95, hold = 2.5 })
	end
	-- "já dá para levantar": uma vez por obra e degrau, sem enfileirar
	if os.clock() >= nextTell then
		for _, id in R.ready(s) do
			local k = id .. R.level(s, id)
			if not told[k] then
				told[k] = true
				nextTell = os.clock() + 45
				Sfx.play("page", 0.03)
				UI.toast(L("Já dá para levantar: ", "Ready to build: ") .. Text.pick(W.Buildings[id].name) .. L(". Quadro das obras, na praça.", ". Works board, in the plaza."), W.Buildings[id].tint, 3.6)
				break
			end
		end
	end
end

-- o save chegou: quem subiu de degrau anima
local function changed()
	local s = Data.slot()
	if not s then return end
	local same = s.id == slotId
	slotId = s.id
	if not same then table.clear(seen) table.clear(told) intro = false end
	for _, id in W.Order do
		local lv = R.level(s, id)
		if seen[id] and lv > seen[id] then raising[id] = true end
		seen[id] = lv
	end
	if Panel.isOpen() then Panel.refresh(s) end
	task.defer(function() local ok, err = pcall(tick) if not ok then warn("[Works] " .. tostring(err)) end end)
end

function M.start()
	Net.on("WorkDone", answer)
	Data.onChange(changed)
	Flags.onChange("Works", function() task.defer(tick) end)
	lp:GetAttributeChangedSignal("InBattle"):Connect(function() if lp:GetAttribute("InBattle") ~= nil then Panel.close() end end)
	task.spawn(function()
		while true do
			task.wait(0.25)
			local ok, err = pcall(tick)
			if not ok then warn("[Works] " .. tostring(err)) task.wait(5) end
		end
	end)
	-- a carta da frente atrás da pessoa (Ninho III): é uma peça só, perto, então anda a cada quadro
	RunService.RenderStepped:Connect(function(dt)
		local f, r = follower, root()
		if not f or not r then return end
		if lp:GetAttribute("InBattle") ~= nil or lp:GetAttribute("Arena") ~= nil or lp:GetAttribute("Cinema") ~= nil then (f.part :: any).Position = V(0, -50, 0) f.pos = nil return end
		local look = r.CFrame.LookVector
		local want = r.Position - V(look.X, 0, look.Z) * 4.5 + V(0, -0.9, 0)
		local cur = f.pos or want
		if (cur - want).Magnitude > 40 then cur = want end
		cur = cur:Lerp(want, 1 - math.exp(-5 * dt))
		f.pos = cur
		f.part.Position = cur
	end)
end
return M
