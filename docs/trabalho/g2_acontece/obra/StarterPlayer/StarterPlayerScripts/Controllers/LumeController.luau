--!strict
-- O Lume na tela de cada pessoa: os braços acesos, a cor das três casas, quem voltou a morar na vila e a cena de acender uma chama.
-- O mapa é o mesmo para todos e nasce apagado; aqui cada um vê a SUA vila, pelo save dela (Configs/Journey e Logic/JourneyRules).
-- Quem acende de verdade é o servidor (LumeService): o botão só pede.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Sfx = require(Lib.Sfx)
local Fx = require(Lib.PixelFx)
local Fire = require(Lib.PixelFlame)
local Balloon = require(Lib.Balloon)
local EndCard = require(Lib.EndCard)
local Animator = require(Lib.SpriteAnimator)
require(Lib.WorldPoses)
local Text = require(RS.Shared.Configs.Text)
local Flags = require(RS.Shared.Configs.Flags)
local J = require(RS.Shared.Configs.Journey)
local Road = require(RS.Shared.Configs.Road)
local Happen = require(RS.Shared.Configs.Happenings)
local R = require(RS.Shared.Logic.JourneyRules)
local Net = require(RS.Shared.NetClient)
local Data = require(script.Parent.DataController)
local Cutscene = require(script.Parent.CutsceneController)
local WorldCamera = require(script.Parent.WorldCamera)
local Music = require(script.Parent.Music)
local M = {}
local T = UI.T
local lp = Players.LocalPlayer
local rng = Random.new()
local SEEN = 13 -- passos: o morador olha para você e mostra o nome
local CLIMB = 1.2 -- segundos que a cor leva do chão ao telhado
local WAIT = 4 -- sem notícia da cena neste tempo, a vila muda sem ela
local shown = -1 -- quantas chamas a tela mostra agora (-1 = ainda não sabe)
local scene = false
-- quem muda junto com o Lume (Pavio, placas) se inscreve aqui; fn recebe quantas chamas estão acesas
local listeners: { (number) -> () } = {}
local told = -1
local function tell(n: number)
	if n == told then return end
	told = n
	Music.setLume(n)
	for _, fn in listeners do task.spawn(fn, n) end
end
function M.onChange(fn: (number) -> ()) table.insert(listeners, fn) if told >= 0 then task.spawn(fn, told) end end

-- ===== as casas =====
-- tabelas comuns, de propósito: com chave fraca o Roblox apaga a anotação de uma peça que continua no mapa, e a cor dela se perdia para sempre
local base: { [BasePart]: Color3 } = {} -- cor de verdade de cada peça
local worn: { [BasePart]: Color3 } = {} -- cor cinza que esta tela pôs (lida de volta: o Roblox arredonda)
-- cinza de giz, puxado para o quente: a luz do mapa joga azul por cima, e um cinza neutro lia como "casa azul"
local function gray(c: Color3): Color3
	local g = 0.26 + 0.6 * (c.R * 0.3 + c.G * 0.59 + c.B * 0.11)
	return Color3.new(g, g * 0.93, g * 0.8)
end
local function paint(p: BasePart, gone: boolean, wait: number?)
	if p:GetAttribute("Keep") then return end
	if CollectionService:HasTag(p, "NightLight") then -- janela: quem acende é AmbientLife, e na cena ela espera a cor chegar até lá
		if wait then task.delay(wait + 0.25, function() p:SetAttribute("Forgot", nil) end) else p:SetAttribute("Forgot", if gone then true else nil) end
		return
	end
	if gone then
		if worn[p] == nil or p.Color ~= worn[p] then base[p] = p.Color end -- veio do servidor de novo (saiu e voltou para perto)
		p.Color = gray(base[p])
		worn[p] = p.Color
	elseif base[p] then
		local to = base[p]
		base[p] = nil
		worn[p] = nil
		if wait then task.delay(wait, function() UI.tween(p, 0.35, { Color = to }) end) else p.Color = to end
	end
end
local houses: { [Instance]: number } = {}
local function dress(h: Instance, gone: boolean, climb: boolean?)
	h:SetAttribute("Gone", if gone then true else nil) -- sem fumaça na chaminé (AmbientLife)
	local low, high = math.huge, -math.huge
	if climb then for _, p in h:GetDescendants() do if p:IsA("BasePart") then low = math.min(low, p.Position.Y) high = math.max(high, p.Position.Y) end end end
	for _, p in h:GetDescendants() do
		if p:IsA("BasePart") then paint(p, gone, if climb then (p.Position.Y - low) / math.max(1, high - low) * CLIMB else nil) end
	end
end
local function addHouse(h: Instance)
	local n = h:GetAttribute("Flame")
	if type(n) ~= "number" or houses[h] then return end
	houses[h] = n
	h.DescendantAdded:Connect(function(p) task.defer(function() if p:IsA("BasePart") and shown >= 0 then paint(p, shown < n) end end) end)
	if shown >= 0 then dress(h, shown < n) end
end
-- a placa da porta
local function label(l: Instance, n: number)
	local k = l:GetAttribute("Flame")
	if l:IsA("TextLabel") and type(k) == "number" then l.Text = if n >= k then Text.pick(J.Houses[k].name) else J.Unknown end
end
local function labels(n: number) for _, l in CollectionService:GetTagged("HousePlate") do label(l, n) end end

-- ===== os braços e o lampião =====
local GLASS_ON = Color3.fromRGB(255, 214, 130)
local arms: { [Instance]: number } = {}
local burning: { [Instance]: { Instance } } = {}
local function arm(cup: BasePart, on: boolean)
	local old = burning[cup]
	if on == (old ~= nil) then return end
	burning[cup] = nil
	if old then for _, x in old do x:Destroy() end return end
	local f = J.Flames[arms[cup]]
	local l = Instance.new("PointLight") l.Color = f.colors[2] l.Range = 16 l.Brightness = 1.3 l.Parent = cup
	burning[cup] = { l, Fire.attach(cup, 1.7, 2.5, 0.2, f.colors) }
end
local function glass(on: boolean)
	local all = CollectionService:GetTagged("LumeGlass")
	local lit = false -- uma luz só para os quatro vidros: as quatro somadas deixavam a praça branca de dia
	for _, g in all do if g:FindFirstChildOfClass("PointLight") then lit = true end end
	for _, g in all do
		if not g:IsA("BasePart") then continue end
		if on then
			if base[g] == nil then base[g] = g.Color end
			g.Material = Enum.Material.Neon g.Color = GLASS_ON
			if not lit then lit = true local l = Instance.new("PointLight") l.Color = GLASS_ON l.Range = 44 l.Brightness = 1.3 l.Parent = g end
		elseif base[g] then
			g.Material = Enum.Material.SmoothPlastic g.Color = base[g]
			local l = g:FindFirstChildOfClass("PointLight") if l then l:Destroy() end
		end
	end
end

-- ===== quem voltou =====
type Folk = { id: string, part: BasePart, bb: BillboardGui, an: any, tag: TextLabel, said: number, near: boolean }
local folk: { [string]: Folk } = {}
local folder: Folder
local function floor(p: Vector3): number
	local q = RaycastParams.new()
	q.FilterType = Enum.RaycastFilterType.Exclude
	q.FilterDescendantsInstances = if lp.Character then { lp.Character } else {}
	local hit = workspace:Raycast(Vector3.new(p.X, 30, p.Z), Vector3.new(0, -40, 0), q)
	return if hit then math.min(hit.Position.Y, 2) else 0.6
end
local function arrive(id: string, party: boolean)
	local n, meet = J.Folk[id], Road.Meets[id]
	if folk[id] or not n or not meet then return end
	local part = Instance.new("Part")
	part.Name = "Folk_" .. id
	part.Anchored = true part.CanCollide = false part.CanQuery = false part.CanTouch = false part.CastShadow = false part.Transparency = 1
	part.Size = Vector3.one
	part.Position = Vector3.new(n.pos.X, floor(n.pos) + 3, n.pos.Z)
	part.Parent = folder
	local bb, an = Animator.billboard(part, { kind = "trainer", appearance = meet.app }, 6.2, 0.1)
	bb.Parent = part
	local tag = UI.label(an.holder, Text.pick(meet.name), { Size = UDim2.new(2.4, 0, 0.14, 0), Position = UDim2.new(-0.7, 0, -0.17, 0), TextXAlignment = Enum.TextXAlignment.Center, TextScaled = true, Font = T.fontBold, TextStrokeTransparency = 0.3, Visible = false })
	UI.new("UITextSizeConstraint", tag, { MaxTextSize = 16 })
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = "Falar" pp.ObjectText = meet.name.pt pp.MaxActivationDistance = 9 pp.RequiresLineOfSight = false pp.Style = Enum.ProximityPromptStyle.Custom
	pp:SetAttribute("Pt", "Falar") pp:SetAttribute("En", "Talk")
	pp:SetAttribute("SubPt", meet.name.pt .. "  ·  " .. meet.trade.pt) pp:SetAttribute("SubEn", meet.name.en .. "  ·  " .. meet.trade.en)
	pp.Parent = part
	local f: Folk = { id = id, part = part, bb = bb, an = an, tag = tag, said = 0, near = false }
	folk[id] = f
	local thanked = false -- quem você salvou na estrada (Acontecimentos) lembra disso antes de qualquer outra fala
	pp.Triggered:Connect(function()
		local s, rescue = Data.slot(), Happen.Siege.Folk[id]
		local line = if not thanked and rescue and s and type(s.flags) == "table" and s.flags["saved_" .. id] == true then rescue.home else nil
		thanked = thanked or line ~= nil
		if not line then f.said = f.said % #n.lines + 1 line = n.lines[f.said] end
		an:play("talk")
		Balloon.say(part, Text.pick(line), { lift = 3.4, pitch = n.pitch })
	end)
	if party then
		local size = bb.Size
		bb.Size = UDim2.fromScale(0, 0)
		UI.tween(bb, 0.45, { Size = size }, Enum.EasingStyle.Back)
		Fx.burst(part.Position, GLASS_ON, 16, 9, { up = true, life = 0.8 })
		an:play("wave")
	end
end
local function leave(id: string)
	local f = folk[id]
	if not f then return end
	folk[id] = nil
	Balloon.hush(f.part, true)
	f.an:untrack() f.part:Destroy()
end

-- ===== a vila inteira =====
local function folkOf(n: number, party: boolean) for id, f in J.Folk do if f.flame == n then arrive(id, party) end end end
local function apply(n: number)
	if n == shown then return end
	shown = n
	for h, k in houses do if h.Parent then dress(h, n < k) else houses[h] = nil end end
	for cup, k in arms do if cup.Parent then arm(cup :: BasePart, n >= k) else arms[cup] = nil end end
	glass(n >= #J.Flames)
	labels(n)
	for id, f in J.Folk do if n >= f.flame then arrive(id, false) else leave(id) end end
	tell(n)
end
-- a chama sai da mão da pessoa e voa até o braço dela
local function thing(size: Vector3): BasePart
	local p = Instance.new("Part")
	p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false p.Size = size p.Parent = folder
	return p
end
local function fly(n: number)
	local r = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local cup = nil :: BasePart?
	for c, k in arms do if k == n and c.Parent then cup = c :: BasePart end end
	if not r or not cup then return end
	local f = J.Flames[n]
	local a, b = r.Position + Vector3.new(0, 1.5, 0), cup.Position + Vector3.new(0, 0.6, 0)
	local p = thing(Vector3.one)
	p.Transparency = 1 p.Position = a
	local l = Instance.new("PointLight") l.Color = f.colors[2] l.Range = 18 l.Brightness = 2 l.Parent = p
	Fire.attach(p, 1.7, 2.5, -1, f.colors)
	Sfx.play("open", 0.02, 1, 0.8)
	task.wait(0.55) -- a câmera chega antes
	local t0, spark = os.clock(), 0
	repeat
		local k = math.min(1, (os.clock() - t0) / 1.25)
		local e = k * k * (3 - 2 * k)
		p.Position = a:Lerp(b, e) + Vector3.new(0, math.sin(e * math.pi) * 5, 0)
		if os.clock() - spark > 0.07 then spark = os.clock() Fx.burst(p.Position, f.colors[2], 2, 3, { life = 0.45 }) end
		RunService.RenderStepped:Wait()
	until k >= 1
	p:Destroy()
end
-- quando a chama pega, um anel de luz corre pela praça inteira
local RING, REACH = 30, 62
local function wave(c: Color3)
	for i = 1, RING do
		local dir = CFrame.Angles(0, i / RING * math.pi * 2, 0)
		local p = thing(Vector3.new(1.4, 0.5, 1.2))
		p.Material = Enum.Material.Neon p.Color = c p.Transparency = 0.15
		p.CFrame = CFrame.new(J.Pos + Vector3.new(0, 1.5, 0)) * dir * CFrame.new(0, 0, -5)
		UI.tween(p, 1.4, { CFrame = CFrame.new(J.Pos + Vector3.new(0, 1.5, 0)) * dir * CFrame.new(0, 0, -REACH), Size = Vector3.new(REACH * 2 * math.pi / RING + 0.6, 0.35, 0.7), Transparency = 1 })
		task.delay(1.45, function() p:Destroy() end)
	end
	local s = thing(Vector3.one)
	s.Transparency = 1 s.Position = J.Pos + Vector3.new(0, 14, 0)
	local l = Instance.new("PointLight") l.Color = c l.Range = 60 l.Brightness = if Data.settings().reducedFlash then 1 else 3 l.Parent = s
	UI.tween(l, 1.6, { Brightness = 0 })
	task.delay(1.7, function() s:Destroy() end)
end
local function lights(n: number)
	fly(n)
	wave(J.Flames[n].colors[2])
	for cup, k in arms do
		if k ~= n or not cup.Parent then continue end
		arm(cup :: BasePart, true)
		local c = J.Flames[n].colors[2]
		Fx.burst((cup :: BasePart).Position + Vector3.new(0, 1, 0), c, 26, 12, { up = true, life = 1 })
	end
	Sfx.play("break_", 0.02, 0.7, 1.2)
	Sfx.play("reveal", 0.02, 1)
	tell(n)
end
local function restore(n: number)
	for h, k in houses do
		if k ~= n or not h.Parent then continue end
		dress(h, false, true)
		-- faíscas sobem junto com a cor
		local all = h:GetDescendants()
		for i = 1, 12 do
			local p = all[rng:NextInteger(1, math.max(1, #all))]
			if p and p:IsA("BasePart") then task.delay(rng:NextNumber() * CLIMB, function() Fx.burst(p.Position + Vector3.new(0, 0.5, 0), J.Flames[n].colors[2 + i % 2], 4, 5, { up = true, life = 0.7 }) end) end
		end
	end
	task.delay(CLIMB, labels, n)
	Sfx.play("reveal", 0.02, 0.9, 1.25)
	if n >= #J.Flames then glass(true) end
end

local ENDING = {
	{ pt = "Um por um, os nomes voltam: Mara, Tito, Brasa, Cida, Bento, Nilo, Íris, Rufo, Otto, Aurora, Lia.", en = "One by one, the names come back: Mara, Tito, Brasa, Cida, Bento, Nilo, Iris, Rufo, Otto, Aurora, Lia." },
	{ pt = "O último nome do Lume é o seu.", en = "The last name on the Lume is yours." },
	{ pt = "Pavio chega bem perto. 'Eu só tinha luz para chamar uma pessoa. Chamei você.'", en = "Wick floats up close. 'I only had enough light to call one person. I called you.'" },
	{ pt = "'Dá para morar aqui e passear também. Eu perguntei. Para mim mesmo.'", en = "'I can live here and still go for walks. I asked. Myself.'" },
}
local function ceremony(n: number)
	local f, h = J.Flames[n], J.Houses[n]
	local to = J.Square - h.pos
	local lume = { pos = J.Pos + Vector3.new(0, 3, 0), dist = 40, star = 6 } -- mira baixa: a pessoa aparece inteira em cima da faixa do texto
	-- de frente para a porta: a câmera fica do lado da praça
	local house = { pos = h.pos + Vector3.new(0, 4.5, 0), dist = 38, yaw = math.atan2(to.X, to.Z) - 0.12 + math.rad(h.turn), star = 11 }
	local lines: { any } = {
		{ text = Text.pick(f.scene[1]), npc = false, cam = "spot", at = lume, on = function() lights(n) end },
		{ text = Text.pick(f.scene[2]), npc = false, cam = "spot", at = house, on = function() restore(n) end },
		{ text = Text.pick(f.back), npc = false, cam = "spot", at = house, on = function() folkOf(n, true) end },
	}
	if n >= #J.Flames then
		for i, l in ENDING do
			local s = Data.slot()
			local text = Text.pick(l)
			if i == 2 and s and s.name ~= "" then text = text:sub(1, -2) .. ": " .. s.name .. "." end
			table.insert(lines, { text = text, npc = false, cam = "spot", at = lume, on = function() Fx.burst(J.Pos + Vector3.new(0, 14, 0), GLASS_ON, 18, 10, { up = true, life = 1.2 }) end })
		end
	end
	scene = true
	lp:SetAttribute("Dialog", true) -- a cena é a dona da tela: sem Menu, sem aviso do mapa, sem balão
	local ok, err = pcall(Cutscene.scene, { title = Text.pick(f.name), name = "", app = Road.Meets.cida.app, pitch = 1, lines = lines, act = function() end } :: any)
	if not ok then warn("[Lume] cena: " .. tostring(err)) end
	pcall(WorldCamera.back)
	scene = false
	lp:SetAttribute("Dialog", nil)
	apply(R.lit(Data.slot())) -- pulou a cena: a vila fica do jeito certo mesmo assim
	local s = Data.slot()
	if n >= #J.Flames and s then
		local good, why = pcall(EndCard.show, s)
		if not good then lp:SetAttribute("Cinema", nil) warn("[Lume] fim: " .. tostring(why)) end
	end
end

function M.stage(): number return math.max(0, told) end
function M.start()
	folder = Instance.new("Folder") folder.Name = "LumeFolk" folder.Parent = workspace
	for _, tag in { "House", "LumeGray" } do -- LumeGray: o que mais perdeu a cor (o varal)
		for _, h in CollectionService:GetTagged(tag) do addHouse(h) end
		CollectionService:GetInstanceAddedSignal(tag):Connect(function(h) task.defer(addHouse, h) end)
	end
	CollectionService:GetInstanceAddedSignal("HousePlate"):Connect(function(l) task.defer(label, l, M.stage()) end)
	local function addArm(c: Instance)
		local n = c:GetAttribute("Flame")
		if type(n) ~= "number" or not c:IsA("BasePart") then return end
		arms[c] = n
		if shown >= 0 then arm(c, shown >= n) end
	end
	for _, c in CollectionService:GetTagged("LumeArm") do addArm(c) end
	CollectionService:GetInstanceAddedSignal("LumeArm"):Connect(function(c) task.defer(addArm, c) end)
	CollectionService:GetInstanceAddedSignal("LumeGlass"):Connect(function() task.defer(function() if shown >= #J.Flames then glass(true) end end) end)
	-- o botão "Acender" só existe para quem traz uma chama e chegou perto. Fica preso na própria pessoa (distância zero):
	-- assim um morador que passa na frente não rouba o botão bem nesta hora
	local ask: ProximityPrompt? = nil
	local function prompt()
		local s = Data.slot()
		local r = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local n = if s and r and not scene and Flags.isOn("Lume") and ((r.Position - J.Pos) * Vector3.new(1, 0, 1)).Magnitude < J.Near - 3 then R.carrying(s) else nil
		if ask and (not n or ask.Parent ~= r or ask.Name ~= "Light" .. n) then ask:Destroy() ask = nil end
		if not n or ask then return end
		local pp = Instance.new("ProximityPrompt")
		pp.Name = "Light" .. n
		pp.ActionText = "Acender" pp.ObjectText = J.Flames[n].name.pt pp.MaxActivationDistance = 6 pp.RequiresLineOfSight = false pp.HoldDuration = 0 pp.Style = Enum.ProximityPromptStyle.Custom
		pp:SetAttribute("Pt", "Acender") pp:SetAttribute("En", "Light it")
		pp:SetAttribute("SubPt", J.Flames[n].name.pt) pp:SetAttribute("SubEn", J.Flames[n].name.en) pp:SetAttribute("Tint", J.Flames[n].colors[2])
		pp:SetAttribute("At", J.Pos + Vector3.new(0, 7.6, 1)) -- na coluna, sem tapar o rosto de quem chega
		pp.Triggered:Connect(function() if not scene then Net.fire("LumeLight", true) end end)
		pp.Parent = r
		ask = pp
	end
	local late = 0
	local function look()
		local s = Data.slot()
		if not s then return end
		prompt()
		local n = R.lit(s)
		if shown < 0 or n < shown then apply(n) return end -- entrou agora, ou trocou de aventura
		if n > shown and not scene then
			-- a cena vem logo atrás do save; se ela não vier, a vila muda sem ela
			late += 1
			local my = late
			task.delay(WAIT, function() if my == late and not scene then apply(R.lit(Data.slot())) end end)
		end
	end
	Data.onChange(look)
	look()
	Net.on("LumeLit", function(d) if type(d) == "table" and J.Flames[d.flame] and not scene then task.spawn(ceremony, d.flame) end end)
	-- os moradores olham para quem chega
	task.spawn(function()
		while true do
			task.wait(0.3)
			prompt()
			local r = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local cam = workspace.CurrentCamera
			local film = lp:GetAttribute("Cinema") ~= nil
			for _, f in folk do
				local near = r ~= nil and (r.Position - f.part.Position).Magnitude < SEEN
				if near and r and cam then f.an:setMirror((r.Position - f.part.Position):Dot(cam.CFrame.RightVector) < 0) end
				if near and not f.near then f.an:play("look") end
				f.near = near
				local want = near and not film and not Balloon.busy(f.part)
				if f.tag.Visible ~= want then f.tag.Visible = want end
			end
		end
	end)
end
return M
