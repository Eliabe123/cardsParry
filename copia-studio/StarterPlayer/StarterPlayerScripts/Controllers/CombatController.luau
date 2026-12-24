--!strict
-- Interface e câmera da luta (#06, #07, #08). Em celular: 4 botões grandes (Atacar, Cartas, Mirar, Tática).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Input = require(Lib.Input)
local Sfx = require(Lib.Sfx)
local Music = require(script.Parent.Music)
local Animator = require(Lib.SpriteAnimator)
local Scene = require(Lib.ArenaScene)
local Fx = require(Lib.PixelFx)
local Icons = require(Lib.Icons)
local El = require(RS.Shared.Logic.Elements)
local CardReveal = require(Lib.CardReveal)
local Enemies = require(RS.Shared.Configs.Enemies)
local Net = require(RS.Shared.NetClient)
local J = require(RS.Shared.Logic.DefenseJudge)
local Cards = require(RS.Shared.Configs.Cards)
local B = require(RS.Shared.Configs.BalanceConfig)
local CM = require(RS.Shared.Logic.CombatMath)
local Text = require(RS.Shared.Configs.Text)
local Data = require(script.Parent.DataController)
local WorldCamera = require(script.Parent.WorldCamera)
local T = UI.T
local lp = Players.LocalPlayer
local StarterGui = game:GetService("StarterGui")
local C = {}

local active = false
local state: any = nil
local battleId = ""
local gui: ScreenGui? = nil
local els: { [string]: any } = {}
local view: { [string]: any } = {}
local mode = "wait" -- wait | player | defense | qte | result
local menu = "main"
local tookCam = false -- a câmera do mundo está com a luta
local conns: { RBXScriptConnection } = {}
local hitstopUntil = 0
local pattern: any = nil
local defense: any = nil
local qte: any = nil
local shakeAmt = 0
local punchAmt = 0 -- empurrão de câmera (graus de zoom que somem sozinhos)
local overdriveShown = false
local bound: { InputBinding } = {}

local function elColor(el: string?): Color3 return (el and Cards.Elements[el]) or T.dim end
local function L(k: string): string return Text.get(k) end
local function two(pt: string, en: string): string return if Text.lang == "en" then en else pt end
local function settings(): any return Data.settings() end
local function fire(action: string, extra: { [string]: any }?)
	local d: { [string]: any } = { battleId = battleId, action = action }
	if extra then for k, v in extra do d[k] = v end end
	Net.fire("CombatAction", d)
end

-- ===== Cena =====
local shown: { [number]: string } = {} -- carta que cada pessoa tem em campo
local function clearView()
	table.clear(shown)
	for _, v in view do
		if typeof(v) == "table" and v.destroy then v:destroy() elseif typeof(v) == "Instance" then v:Destroy() end
	end
	view = {}
end
-- números que saem juntos no mesmo lugar abrem em leque, em vez de virar um borrão (4 amigos batendo ao mesmo tempo)
local recent: { { at: number, pos: Vector3, lane: number } } = {}
local LANES = { Vector3.new(0, 0, 0), Vector3.new(3.4, -1.2, 0), Vector3.new(-3.4, -1.2, 0), Vector3.new(1.7, -2.8, 0), Vector3.new(-1.7, -2.8, 0), Vector3.new(5.2, -3.2, 0), Vector3.new(-5.2, -3.2, 0) }
local function freeLane(pos: Vector3): Vector3
	local now = os.clock()
	for i = #recent, 1, -1 do if now - recent[i].at > 0.8 then table.remove(recent, i) end end
	local taken: { [number]: boolean } = {}
	for _, r in recent do if (r.pos - pos).Magnitude < 6 then taken[r.lane] = true end end
	local lane = 1
	while taken[lane] and lane < #LANES do lane += 1 end
	table.insert(recent, { at = now, pos = pos, lane = lane })
	return LANES[lane]
end
-- o texto inteiro fica dentro da tela e fora do quadro de Turno (o nome da técnica saía cortado pela borda esquerda)
local function keepOnScreen(cam: Camera, pos: Vector3, text: string, big: boolean?): Vector3
	local size = cam.ViewportSize
	local at = cam:WorldToViewportPoint(pos)
	if at.Z <= 1 or size.Y < 10 then return pos end
	local k = size.Y / 400
	local half = math.clamp(utf8.len(text) or #text, 1, 18) * (if big then 11 else 7.5) * k + 6
	local x = math.clamp(at.X, half, math.max(half, size.X - half))
	local studs = 2 * at.Z * math.tan(math.rad(cam.FieldOfView / 2)) / size.Y
	-- conta também o quanto ele ainda vai subir (3,4 studs e mais 1 do próprio letreiro)
	local y = math.max(at.Y, (if x - half < 110 * k then 90 * k else 24 * k) + 4.4 / studs)
	return pos + cam.CFrame.RightVector * (x - at.X) * studs - cam.CFrame.UpVector * (y - at.Y) * studs
end
local function popup(worldPos: Vector3, text: string, color: Color3, big: boolean?)
	worldPos += freeLane(worldPos)
	local p = Instance.new("Part")
	local cam = workspace.CurrentCamera
	-- na frente dos sprites, na mesma linha do olhar: assim o número aparece em cima de quem levou, e não ao lado
	if cam then worldPos += (cam.CFrame.Position - worldPos).Unit * 2.5 worldPos = keepOnScreen(cam, worldPos, text, big) end
	p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Transparency = 1 p.Size = Vector3.one p.Position = worldPos
	p.Parent = workspace
	-- o tamanho acompanha a tela: no computador o número antigo ficava minúsculo
	local k = math.clamp((if cam then cam.ViewportSize.Y else 400) / 400, 0.9, 2.2)
	local number = text:match("^[%+%-]?%d+%%?$") ~= nil
	local bb = Instance.new("BillboardGui")
	-- sem AlwaysOnTop: neste jogo ele não é desenhado, e os números de dano nunca apareciam
	bb.Size = UDim2.fromOffset(260 * k, 70 * k) bb.LightInfluence = 0 bb.StudsOffset = Vector3.new(0, 1, 0) bb.Adornee = p bb.Parent = p
	local l = UI.label(bb, text, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = color, Font = if number then Enum.Font.Arcade else T.fontBold, TextSize = (if big then 34 else 25) * k * (if number then 1.15 else 0.8), TextStrokeTransparency = 0, TextStrokeColor3 = Color3.fromRGB(24, 14, 32), TextScaled = false })
	-- salta, segura para dar tempo de ler e some subindo
	local sc = Instance.new("UIScale") sc.Scale = 0.5 sc.Parent = l
	TweenService:Create(sc, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	TweenService:Create(p, TweenInfo.new(1.05, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = worldPos + Vector3.new(0, 3.4, 0) }):Play()
	TweenService:Create(l, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.7), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(1.1, function() p:Destroy() end)
end
local function userRig(userId: number): { anim: any, root: BasePart?, card: any? }?
	for _, p in Players:GetPlayers() do
		if p.UserId == userId then
			local h = require(script.Parent.HD2D)
			local r = h.rig(p)
			if r then return { anim = r.anim, root = r.root, card = view["card_" .. userId] } end
		end
	end
	return nil
end
local function dropCard(userId: number)
	local old = view["cardAn_" .. userId]
	if old then old:untrack() old:destroy() view["cardAn_" .. userId] = nil end
	local oldPart = view["card_" .. userId]
	if oldPart then oldPart:Destroy() view["card_" .. userId] = nil end
	shown[userId] = nil :: any
end
local function cardView(userId: number, species: string, pos: Vector3)
	dropCard(userId)
	shown[userId] = species
	local part = Instance.new("Part")
	part.Anchored = true part.CanCollide = false part.Transparency = 1 part.Size = Vector3.one part.Position = pos
	part.Parent = workspace
	local bb, an = Animator.billboard(part, { kind = "creature", species = species }, 4.4, 0)
	bb.MaxDistance = math.huge -- a arena fica longe do mapa
	bb.Parent = part
	view["card_" .. userId] = part
	view["home_" .. userId] = pos
	view["cardAn_" .. userId] = an
	an:play("appear")
	an:warm({ "idle", "attack" }, true)
end
local CARD_SPOT = Vector3.new(5.5, -0.8, 0) -- à frente do Treinador, com o pé no mesmo chão
-- a carta de cada pessoa do grupo fica na frente dela; some quando a última cai ou quando a pessoa sai
local function syncCards(s: any)
	local want: { [number]: string } = {}
	for _, c in s.you.deck do if c.front and not c.fallen then want[lp.UserId] = c.species end end
	for _, o in s.others do if o.card then want[o.userId] = o.card end end
	for id in table.clone(shown) do if not want[id] then dropCard(id) end end
	for id, sp in want do
		if shown[id] ~= sp then
			local r = userRig(id)
			-- na fila de trás a carta fica um pouco mais longe, para cair no vão entre os da frente
			local back = r and r.root and view.center and r.root.Position.Z - view.center.Z < -3
			if r and r.root then cardView(id, sp, r.root.Position + (if back then CARD_SPOT + Vector3.new(1.25, 0, 0) else CARD_SPOT)) end
		end
	end
end
-- pose de descanso conforme a situação: tonto com a Postura quebrada, cansado com pouca vida, no chão quando cai
local function restPoses(s: any)
	local e = s.enemy
	if view.enemyAn and mode ~= "result" then view.enemyAn:setBase(if e.broken then "stunned" elseif e.hp / e.maxHp < 0.25 then (if view.enemyBoss then "tired" else "fear") else "idle") end
	local function person(id: number, hp: number, maxHp: number, downed: boolean)
		local r = userRig(id)
		if r and r.root then view["spot_" .. id] = r.root.Position end -- onde fica o dublê no fim da luta
		if r then r.anim:setBase(if downed then "down" elseif hp / maxHp < 0.3 then "tired" else "idle") end
	end
	person(lp.UserId, s.you.hp, s.you.maxHp, s.you.downed)
	for _, o in s.others do person(o.userId, o.hp, o.maxHp, o.downed) end
end

-- No fim da luta o servidor devolve as pessoas ao mapa na hora, mas a câmera ainda está na arena.
-- Um dublê fica no lugar de cada uma: comemora se venceu, cai se perdeu.
local function standIn(userId: number, pose: string)
	local pos, r = view["spot_" .. userId], userRig(userId)
	if not pos or not r then return end
	local part = Instance.new("Part")
	part.Anchored = true part.CanCollide = false part.CanQuery = false part.Transparency = 1 part.Size = Vector3.one part.Position = pos
	part.Parent = workspace
	local bb, an = Animator.billboard(part, { kind = "trainer", appearance = r.anim.spec.appearance }, 6.2, 0.1)
	bb.MaxDistance = math.huge
	bb.Parent = part
	an:setBase(pose)
	view["stand_" .. userId] = part
	view["standAn_" .. userId] = an
end

-- A carta do jogador reage ao Parry: avança contra o inimigo e volta, com um brilho (Régua: "reação da carta")
local function cardPush(userId: number)
	local part = view["card_" .. userId] :: Part?
	if not part or not part.Parent then return end
	local home = view["home_" .. userId] or part.Position
	view.dash = (view.dash or 0) + 1
	local TS = game:GetService("TweenService")
	local fwd = TS:Create(part, TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = home + Vector3.new(2.2, 0.5, 0) })
	local back = TS:Create(part, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = home })
	fwd:Play()
	local an = view["cardAn_" .. userId]
	if an then an:flash(0.12) end
	fwd.Completed:Once(function() if part.Parent then back:Play() end end)
end

-- ===== Câmera da luta =====
-- Ela acompanha a ação: pende para quem ataca, desce e chega perto na defesa. (para o lado, para cima, mais perto)
local FOCUS = {
	idle = Vector3.new(2, 0, 0), qte = Vector3.new(4, 0, 2.5), defense = Vector3.new(0.4, -0.9, 2.2),
	hit = Vector3.new(5, 0, 3.6), tech = Vector3.new(4.6, 0.2, 4.4), big = Vector3.new(6.2, 0.4, 6),
}
local function arenaShot(f: Vector3): CFrame
	local v = workspace.CurrentCamera.ViewportSize
	-- a distância é a que mostra todos: depende da largura da tela e de quantos lutam
	local n = if state then #state.others + 1 else 1
	local many = n > 1
	local d = math.clamp((if many then 24.5 else 18.5) / (0.4877 * v.X / math.max(1, v.Y)), if many then 26 else 22.5, 42)
	if view.enemyBoss and v.Y < 500 then d *= 1.12 end -- tela baixa: a cabeça do Chefe não some atrás do painel
	d = if view.dist then view.dist + (d - view.dist) * 0.08 else d -- entrou mais gente: afasta aos poucos
	view.dist = d
	local c = view.center :: Vector3
	local sway = if settings().reducedShake then 0 else math.sin(os.clock() * 0.5) * 0.35
	-- com a fila de trás ocupada, a câmera sobe para as cabeças de trás aparecerem
	return CFrame.lookAt(c + Vector3.new(f.X * 0.9 + sway, 5 + d * (if n > 2 then 0.3 else 0.15) + f.Y, d - f.Z), c + Vector3.new(f.X, 5 + f.Y * 0.4, 0))
end
-- a câmera olha para um golpe por um instante e volta sozinha
local function lookFor(name: string, secs: number) view.hot = (FOCUS :: any)[name] view.hotUntil = os.clock() + secs end
-- a carta corre até o inimigo, bate e volta de um salto
local function cardDash(userId: number)
	local part, home = view["card_" .. userId] :: Part?, view["home_" .. userId] :: Vector3?
	local e = view.enemyPart :: BasePart?
	if not part or not part.Parent or not home or not e then return end
	local turn = (view.dash or 0) + 1
	view.dash = turn
	local TS = game:GetService("TweenService")
	local near = Vector3.new(e.Position.X - (view.enemySize or 5) * 0.42 - 2, home.Y, e.Position.Z + (home.Z - e.Position.Z) * 0.3 + 0.8)
	Fx.dust(home - Vector3.new(0.8, 2.2, 0), -1, 5)
	local go = TS:Create(part, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = near })
	go:Play()
	task.delay(0.3, function()
		if not part.Parent or view.dash ~= turn then return end
		local t0 = os.clock()
		while part.Parent and view.dash == turn do
			local a = math.clamp((os.clock() - t0) / 0.26, 0, 1)
			part.Position = near:Lerp(home, a) + Vector3.new(0, math.sin(a * math.pi) * 2.2, 0)
			if a >= 1 then break end
			RunService.RenderStepped:Wait()
		end
	end)
end

local function setupScene(info: any, enemyInfo: any)
	clearView()
	local cam = workspace.CurrentCamera
	tookCam = true
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 52
	local c = info.center :: Vector3
	view.center = c
	view.focus = FOCUS.idle
	view.baseCF = arenaShot(FOCUS.idle)
	cam.CFrame = view.baseCF
	Scene.build(c, enemyInfo.element or "Wind", enemyInfo.isBoss == true, battleId, if enemyInfo.isBoss then enemyInfo.species else nil, settings().reducedFlash == true)
	-- inimigo
	local part = Instance.new("Part")
	part.Anchored = true part.CanCollide = false part.Transparency = 1 part.Size = Vector3.one
	local size = if enemyInfo.isBoss then enemyInfo.scale * 5.6 else enemyInfo.scale * 2.5
	-- a altura depende do tamanho: assim o pé de qualquer criatura encosta no piso da arena
	local home = Vector3.new(info.enemyPos.X, c.Y + 1.4 + size * 0.22, info.enemyPos.Z)
	part.Position = home
	part.Parent = workspace
	view.enemyHome = home
	view.enemyPart = part
	view.enemyBoss = enemyInfo.isBoss
	local bb, an = Animator.billboard(part, { kind = "creature", species = enemyInfo.species }, size, size * 0.28, true)
	bb.MaxDistance = math.huge
	bb.Parent = part
	an:play("appear")
	an:warm({ "idle", "windup", "attack", "hurt" }, true)
	view.enemyAn = an
	view.enemySize = size
	-- elite: aura
	if enemyInfo.elite then
		local hl = Instance.new("PointLight") hl.Color = Color3.fromRGB(255, 80, 80) hl.Range = 26 hl.Brightness = 3 hl.Parent = part
	end
	view.enemy = part
end

local function enemyAnim(pose: string, onDone: (() -> ())?) if view.enemyAn then view.enemyAn:play(pose, onDone) end end

-- ===== HUD =====
local function destroyGui()
	for _, b in bound do b:Destroy() end
	table.clear(bound)
	if gui then gui:Destroy() gui = nil end
	els = {}
end

local function buildGui()
	destroyGui()
	local g = UI.gui("Combat", 10)
	gui = g
	UI.scaleToFit(g, 820, 400)
	local root = UI.frame(g, { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1 })
	els.root = root
	-- topo: inimigo
	local top = UI.panel(root, { Size = UDim2.fromOffset(330, 70), Position = UDim2.new(0.5, -165, 0, 6), BackgroundTransparency = 0.12 })
	els.top = top
	els.enemyName = UI.label(top, "", { Size = UDim2.new(1, -12, 0, 20), Position = UDim2.fromOffset(30, 5), Font = T.fontPixel, TextSize = 13, TextWrapped = false })
	els.enemyEl = UI.frame(top, { Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(8, 5), BackgroundTransparency = 1 })
	els.enemyTag = UI.label(top, "", { Size = UDim2.new(1, -12, 0, 16), Position = UDim2.fromOffset(4, 6), TextXAlignment = Enum.TextXAlignment.Right, TextSize = 12, TextColor3 = T.dim })
	els.hpE = UI.bar(top, T.bad, { Position = UDim2.fromOffset(8, 28), Size = UDim2.new(1, -16, 0, 14) })
	els.postE = UI.bar(top, T.break_, { Position = UDim2.fromOffset(8, 46), Size = UDim2.new(1, -16, 0, 12) })
	-- estado e escudo do inimigo: a faixa só aparece quando há algo para mostrar, e aí o painel cresce
	els.chipsE = UI.frame(top, { Size = UDim2.new(1, -16, 0, 18), Position = UDim2.fromOffset(8, 63), BackgroundTransparency = 1 })
	UI.new("UIListLayout", els.chipsE, { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder })
	-- topo esquerdo: turno e estilo
	local tl = UI.panel(root, { Size = UDim2.fromOffset(112, 54), Position = UDim2.fromOffset(6, 6), BackgroundTransparency = 0.12 })
	els.tl = tl
	-- os botões do Roblox ficam no canto de cima: o painel de estilo desce e a barra do inimigo se afasta deles
	local function dock()
		if not top.Parent then return end
		local bw, bh = UI.topbar(g)
		local sc = g:FindFirstChildOfClass("UIScale")
		local wide = workspace.CurrentCamera.ViewportSize.X / (if sc then sc.Scale else 1)
		tl.Position = UDim2.fromOffset(6, math.max(6, bh + 2))
		top.Position = UDim2.fromOffset(math.max(wide / 2 - 165, math.min(bw + 6, wide - 336)), 6)
	end
	dock()
	task.defer(dock)
	local dockConn = workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function() task.defer(dock) end)
	g.Destroying:Once(function() dockConn:Disconnect() end)
	els.turn = UI.label(tl, "", { Size = UDim2.new(1, -8, 0, 18), Position = UDim2.fromOffset(6, 2), TextSize = 13 })
	els.rank = UI.label(tl, "D", { Size = UDim2.fromOffset(40, 32), Position = UDim2.fromOffset(6, 18), Font = T.fontPixel, TextSize = 36, TextXAlignment = Enum.TextXAlignment.Center })
	els.rankLabel = UI.label(tl, L("rank"), { Size = UDim2.fromOffset(60, 14), Position = UDim2.fromOffset(48, 22), TextSize = 11, TextColor3 = T.dim })
	els.rankBar = UI.bar(tl, T.accent, { Position = UDim2.fromOffset(48, 38), Size = UDim2.fromOffset(56, 8) })
	-- topo direito: grupo
	els.party = UI.frame(root, { Size = UDim2.fromOffset(160, 96), Position = UDim2.new(1, -166, 0, 6), BackgroundTransparency = 1 })
	UI.new("UIListLayout", els.party, { Padding = UDim.new(0, 3) })
	-- base esquerda: o jogador
	local bl = UI.panel(root, { Size = UDim2.fromOffset(244, 104), Position = UDim2.new(0, 6, 1, -110), BackgroundTransparency = 0.12 })
	els.you = bl
	-- o que protege ou fortalece o jogador agora, logo acima do painel dele
	els.chipsY = UI.frame(bl, { Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, -25), BackgroundTransparency = 1 })
	UI.new("UIListLayout", els.chipsY, { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder })
	-- um símbolo na frente de cada linha: vida, AP, Overdrive e o elemento da carta
	Icons.put(bl, "heart", 16, UDim2.fromOffset(8, 8), 2)
	UI.label(bl, "AP", { Size = UDim2.fromOffset(20, 14), Position = UDim2.fromOffset(8, 30), TextSize = 11, Font = T.fontBold, TextColor3 = T.accent })
	Icons.put(bl, "overdrive", 16, UDim2.fromOffset(8, 48), 2)
	els.cardEl = UI.frame(bl, { Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(7, 74), BackgroundTransparency = 1 })
	els.hpY = UI.bar(bl, T.good, { Position = UDim2.fromOffset(30, 8), Size = UDim2.new(1, -38, 0, 16) })
	els.pips = UI.frame(bl, { Size = UDim2.new(1, -38, 0, 14), Position = UDim2.fromOffset(30, 30), BackgroundTransparency = 1 })
	UI.new("UIListLayout", els.pips, { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 3) })
	els.pipList = {}
	for i = 1, 9 do
		local pip = UI.frame(els.pips, { Size = UDim2.fromOffset(20, 14), BackgroundColor3 = Color3.fromRGB(40, 36, 60) })
		UI.corner(pip, 2)
		UI.frame(pip, { Name = "Hi", Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.6, Visible = false })
		els.pipList[i] = pip
	end
	els.od = UI.bar(bl, T.accent, { Position = UDim2.fromOffset(30, 50), Size = UDim2.new(1, -38, 0, 12) })
	els.cardName = UI.label(bl, "", { Size = UDim2.new(1, -38, 0, 16), Position = UDim2.fromOffset(30, 66), TextSize = 12 })
	els.hpC = UI.bar(bl, Color3.fromRGB(120, 190, 255), { Position = UDim2.fromOffset(30, 83), Size = UDim2.new(1, -38, 0, 10) })
	-- mensagem central
	els.banner = UI.label(root, "", { Size = UDim2.new(1, 0, 0, 44), Position = UDim2.new(0, 0, 0.17, 0), TextXAlignment = Enum.TextXAlignment.Center, Font = T.fontPixel, TextSize = 24, TextStrokeTransparency = 0.1, TextStrokeColor3 = T.ink, ZIndex = 5 })
	-- faixa escura atrás da mensagem: no céu claro o texto sumia
	local band = UI.frame(root, { Size = UDim2.new(0, 420, 0, 40), Position = UDim2.new(0.5, -210, 0.17, 2), BackgroundColor3 = T.ink, BackgroundTransparency = 0.45, ZIndex = 4, Visible = false })
	UI.new("UIGradient", band, { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0), NumberSequenceKeypoint.new(0.75, 0), NumberSequenceKeypoint.new(1, 1) }) })
	els.band = band
	local function bandOn() band.Visible = els.banner.Visible and els.banner.Text ~= "" end
	els.banner:GetPropertyChangedSignal("Text"):Connect(bandOn)
	els.banner:GetPropertyChangedSignal("Visible"):Connect(bandOn)
	els.hint = UI.label(root, "", { Size = UDim2.new(1, 0, 0, 20), Position = UDim2.new(0, 0, 0.17, 42), TextXAlignment = Enum.TextXAlignment.Center, TextSize = 14, TextColor3 = T.text, TextStrokeTransparency = 0.2, TextStrokeColor3 = T.ink, ZIndex = 5 })
	-- faixa da base direita: ações, submenu, defesa e QTE ocupam o MESMO lugar (a largura útil de projeto é 620). Nada disso cobre quem está lutando,
	-- nem num celular de 667 x 375 (antes os botões tapavam o inimigo).
	local STRIP = { size = UDim2.fromOffset(354, 104), pos = UDim2.new(1, -360, 1, -110) }
	els.actions = UI.frame(root, { Size = STRIP.size, Position = STRIP.pos, BackgroundTransparency = 1 })
	local small = { { "flask", "Flask" }, { "seal", "Seal" }, { "overdrive", "Overdrive" } }
	for i, s in small do
		local b = UI.button(els.actions, L(s[1]), function() fire(s[2]) end, { Size = UDim2.fromOffset(116, 48), Position = UDim2.fromOffset((i - 1) * 119, 0), TextSize = 13 })
		UI.cap(b, s[1], "left", 24)
		els["b_" .. s[1] ] = b
	end
	local function ab(name: string, i: number, color: Color3, cb: () -> ())
		els["b_" .. name] = UI.button(els.actions, L(name), cb, { Size = UDim2.fromOffset(86, 52), Position = UDim2.fromOffset((i - 1) * 89.3, 52), BackgroundColor3 = color, TextSize = 14 })
		UI.cap(els["b_" .. name], name, "top", 24)
	end
	ab("attack", 1, Color3.fromRGB(110, 50, 60), function() fire("Basic") end)
	els.b_attack:SetAttribute("PadFirst", true)
	ab("cards", 2, Color3.fromRGB(60, 70, 120), function() menu = "cards" C.refresh() end)
	ab("aim", 3, Color3.fromRGB(60, 100, 90), function() fire("Aim") end)
	ab("tactic", 4, Color3.fromRGB(90, 70, 120), function() menu = "tactic" C.refresh() end)
	-- defesa: dois alvos grandes para o polegar
	els.defense = UI.frame(root, { Size = STRIP.size, Position = STRIP.pos, BackgroundTransparency = 1, Visible = false })
	els.parryBtn = UI.button(els.defense, L("parry"), nil, { Size = UDim2.fromOffset(175, 104), Position = UDim2.fromOffset(0, 0), BackgroundColor3 = Color3.fromRGB(26, 90, 120), Font = T.fontPixel, TextSize = 20 })
	UI.cap(els.parryBtn, "parry", "top", 52)
	els.dodgeBtn = UI.button(els.defense, L("dodge"), nil, { Size = UDim2.fromOffset(175, 104), Position = UDim2.fromOffset(179, 0), BackgroundColor3 = Color3.fromRGB(110, 90, 30), Font = T.fontPixel, TextSize = 20 })
	UI.cap(els.dodgeBtn, "dodge", "top", 52)
	els.trapBtn = UI.button(els.defense, L("trap"), nil, { Size = UDim2.fromOffset(150, 46), Position = UDim2.fromOffset(-250, -52), BackgroundColor3 = Color3.fromRGB(90, 50, 130), TextSize = 14, Visible = false })
	UI.cap(els.trapBtn, "trap", "left", 26)
	-- no controle, defesa é direto no botão: nada fica selecionado
	for _, b in { els.parryBtn, els.dodgeBtn, els.trapBtn } do b.Selectable = false end
	bound[#bound + 1] = Input.bindButton("Parry", els.parryBtn)
	bound[#bound + 1] = Input.bindButton("Dodge", els.dodgeBtn)
	bound[#bound + 1] = Input.bindButton("Trap", els.trapBtn)
	-- QTE: a faixa em cima, o botão embaixo
	els.qte = UI.panel(root, { Size = UDim2.fromOffset(354, 46), Position = STRIP.pos, Visible = false, ZIndex = 8 })
	els.qteTrack = UI.frame(els.qte, { Size = UDim2.new(1, -20, 0, 24), Position = UDim2.fromOffset(10, 11), BackgroundColor3 = Color3.fromRGB(14, 12, 22), ZIndex = 9 })
	UI.px(els.qteTrack, T.edge, 2, 12)
	els.qteZone = UI.frame(els.qteTrack, { Size = UDim2.fromScale(0.1, 1), BackgroundColor3 = T.good, BackgroundTransparency = 0.25, ZIndex = 10 })
	els.qteMark = UI.frame(els.qteTrack, { Size = UDim2.new(0, 6, 1.4, 0), Position = UDim2.new(0, 0, -0.2, 0), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 11 })
	els.qteBtn = UI.button(root, L("nowQTE"), nil, { Size = UDim2.fromOffset(354, 54), Position = UDim2.new(1, -360, 1, -60), BackgroundColor3 = Color3.fromRGB(30, 110, 70), Font = T.fontPixel, TextSize = 20, Visible = false, ZIndex = 8 })
	els.qteBtn.Selectable = false
	bound[#bound + 1] = Input.bindButton("Confirm", els.qteBtn)
	-- submenu: troca de lugar com os botões; com mais de 6 opções, rola
	els.sub = UI.new("ScrollingFrame", root, { Size = STRIP.size, Position = STRIP.pos, BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 5, ScrollBarImageColor3 = T.accent, ClipsDescendants = true })
	els.subGrid = UI.new("UIGridLayout", els.sub, { CellSize = UDim2.fromOffset(112, 49), CellPadding = UDim2.fromOffset(4, 5), SortOrder = Enum.SortOrder.LayoutOrder })
	-- flash de tela
	els.flash = UI.frame(g, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, ZIndex = 40 })
end

local function flashScreen(color: Color3, alpha: number)
	if not els.flash then return end
	if settings().reducedFlash then alpha *= 0.25 end
	els.flash.BackgroundColor3 = color
	els.flash.BackgroundTransparency = 1 - alpha
	UI.tween(els.flash, 0.25, { BackgroundTransparency = 1 })
end
-- faíscas do Parry: 12 estilhaços que saem do centro e somem (Régua: parada de tempo + faísca + empurrão)
-- at (opcional): ponto do mundo onde o golpe acertou (Break/Overdrive saem do inimigo, não do meio da tela)
local function sparks(color: Color3, count: number?, at: Vector3?)
	if not els.flash or not els.flash.Parent or settings().reducedFlash then return end
	local parent = els.flash.Parent
	local cx, cy = 0.5, 0.45
	if at then
		local cam = workspace.CurrentCamera
		local p, onScreen = cam:WorldToViewportPoint(at)
		if onScreen then cx, cy = p.X / cam.ViewportSize.X, p.Y / cam.ViewportSize.Y end
	end
	for i = 1, count or 12 do
		local a = (i / (count or 12)) * math.pi * 2 + math.random() * 0.4
		local len = 0.10 + math.random() * 0.10
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Size = UDim2.fromOffset(4 + math.random(0, 4), 14 + math.random(0, 10))
		f.Rotation = math.deg(a) + 90
		f.Position = UDim2.fromScale(cx, cy)
		f.BackgroundColor3 = if i % 3 == 0 then Color3.new(1, 1, 1) else color
		f.BorderSizePixel = 0
		f.ZIndex = 41
		f.Parent = parent
		UI.tween(f, 0.28, { Position = UDim2.fromScale(cx + math.cos(a) * len * 0.6, cy + math.sin(a) * len), BackgroundTransparency = 1, Size = UDim2.fromOffset(2, 4) })
		task.delay(0.32, function() f:Destroy() end)
	end
end

local function shake(amount: number)
	if settings().reducedShake then amount *= 0.2 end
	shakeAmt = math.max(shakeAmt, amount)
end
local function punch(deg: number)
	if settings().reducedShake then deg *= 0.25 end
	punchAmt = math.max(punchAmt, deg)
end
-- onde o golpe do inimigo encosta: na frente dele, na altura do peito da carta
local function contactPos(): Vector3
	local e = view.enemyPart :: BasePart?
	local c = view["card_" .. lp.UserId] :: BasePart?
	if not e then return view.center or Vector3.zero end
	local size = view.enemySize or 6
	local y = if c then c.Position.Y + 0.6 else e.Position.Y
	return Vector3.new(e.Position.X - size * 0.42, y, e.Position.Z + 0.5)
end
local hsToken = 0
local function hitstop(ms: number)
	hitstopUntil = os.clock() + ms / 1000
	Animator.paused = true
	hsToken += 1
	local my = hsToken
	task.delay(ms / 1000, function() if hsToken == my then Animator.paused = false end end)
end
local function say(text: string, color: Color3?, hint: string?)
	if not els.banner then return end
	els.banner.Text = text
	els.banner.TextColor3 = color or T.text
	els.hint.Text = hint or ""
end
-- aviso grande que o "Seu turno" não apaga (Break, inimigo atordoado): pula na tela, segura e some sozinho.
-- Antes o QUEBRADO! ia no banner e era trocado no mesmo quadro pelo estado novo (0 quadros na tela).
local calloutLbl: TextLabel? = nil
local function callout(text: string, color: Color3, secs: number)
	if not gui or not els.root then return end
	if calloutLbl then calloutLbl:Destroy() end
	-- acima da faixa do Overdrive (30) e abaixo do flash (40): Overdrive que quebra mostra os dois
	-- ocupa o lugar do "Seu turno" enquanto dura, para não tapar nomes nem rostos
	if els.banner then els.banner.Visible = false els.hint.Visible = false end
	local down = if els.banner then els.banner.Position.Y.Offset else 0 -- com a faixa de estados aberta, desce junto
	local l = UI.label(gui :: ScreenGui, text, { Size = UDim2.new(1, 0, 0, 52), Position = UDim2.new(0, 0, 0.17, down - 4), TextXAlignment = Enum.TextXAlignment.Center, Font = T.fontBold, TextSize = 46, TextColor3 = color, TextStrokeTransparency = 0, ZIndex = 32 })
	calloutLbl = l
	-- faixa escura que some nas pontas: sem ela a fala do Chefe se perdia na lava
	local bg = UI.frame(gui :: ScreenGui, { Size = UDim2.new(0.8, 0, 0, 56), Position = UDim2.new(0.1, 0, 0.17, down - 6), BackgroundColor3 = T.ink, BackgroundTransparency = 0.25, ZIndex = 31 })
	l.Destroying:Once(function() bg:Destroy() end)
	UI.new("UIGradient", bg, { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0), NumberSequenceKeypoint.new(0.7, 0), NumberSequenceKeypoint.new(1, 1) }) })
	task.delay(secs, function() if bg.Parent then TweenService:Create(bg, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play() end end)
	local sc = Instance.new("UIScale") sc.Scale = 1.5 sc.Parent = l
	TweenService:Create(sc, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(secs, function()
		if calloutLbl ~= l then return end
		if not l.Parent then calloutLbl = nil return end
		local tw = TweenService:Create(l, TweenInfo.new(0.3), { TextTransparency = 1, TextStrokeTransparency = 1 })
		tw:Play()
		tw.Completed:Wait()
		if calloutLbl == l then
			calloutLbl = nil
			if els.banner then els.banner.Visible = true els.hint.Visible = true end
		end
		l:Destroy()
	end)
end

-- o que está acontecendo agora, para o professor da primeira luta (Controllers/Coach)
function C.peek(): any return { active = active, mode = mode, menu = menu, els = els, state = state, defense = defense } end

-- ===== Render =====
-- o elemento em desenho; só refaz quando muda
local function elIcon(slot: Frame, el: string?)
	if slot:GetAttribute("El") == el then return end
	slot:SetAttribute("El", el)
	slot:ClearAllChildren()
	if el then Icons.put(slot, el, slot.Size.X.Offset, UDim2.new(), 2) end
end
local SHIELD = Color3.fromRGB(160, 200, 255)
-- avisos pequenos com desenho e texto; só refaz quando muda
local function chips(row: Frame, list: { { any } })
	local key = ""
	for _, c in list do key ..= c[1] .. c[2] .. "|" end
	if row:GetAttribute("Key") == key then return end
	row:SetAttribute("Key", key)
	for _, k in row:GetChildren() do if k:IsA("Frame") then k:Destroy() end end
	for i, c in list do
		local f = UI.frame(row, { Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = i, BackgroundColor3 = T.ink, BackgroundTransparency = 0.2 })
		Icons.put(f, c[1], 14, UDim2.fromOffset(3, 2), 6)
		UI.label(f, c[2], { Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, Position = UDim2.fromOffset(21, 0), TextSize = 12, TextWrapped = false, Font = T.fontBold, TextColor3 = (c[3] :: Color3):Lerp(Color3.new(1, 1, 1), 0.35), ZIndex = 6 })
		UI.new("UIPadding", f, { PaddingRight = UDim.new(0, 6) })
	end
end
-- a técnica como carta: custo em pontos de AP, desenho do elemento, nome, força e se é forte contra este inimigo
local KIND: { [string]: string } = { heal = "heart", buff = "star", shield = "parry" }
local function techFace(b: TextButton, t: any, foe: string, status: string?)
	for i = 1, t.ap do
		local d = UI.frame(b, { Size = UDim2.fromOffset(9, 9), Position = UDim2.fromOffset(8 + (i - 1) * 12, 9), BackgroundColor3 = T.accent, ZIndex = 3 })
		UI.stroke(d, T.ink, 1.5)
	end
	Icons.put(b, KIND[t.kind] or t.element, 34, UDim2.new(0.5, -17, 0, 21), 2)
	UI.label(b, Text.pick(t.name), { Size = UDim2.new(1, -8, 0, 26), Position = UDim2.fromOffset(4, 56), Font = T.fontBold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3 })
	local pct = function(x: number): string return ("%d%%"):format(x * 100 + 0.5) end
	local what = if t.kind == "heal" then "+" .. pct(B.Combat.MendHeal) .. two(" de vida", " health") elseif t.kind == "buff" then "+" .. pct(B.Combat.BoonDamage - 1) .. two(" de dano", " damage")
		elseif t.kind == "shield" then two("Escudo ", "Shield ") .. pct(B.Combat.WallShield) else two("Força ", "Power ") .. t.power
	UI.label(b, what, { Size = UDim2.new(1, -8, 0, 13), Position = UDim2.fromOffset(4, 83), TextSize = 11, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = Color3.fromRGB(214, 208, 232), ZIndex = 3 })
	-- vai reagir com o estado que está no inimigo: a melhor hora de usar esta carta
	if t.power > 0 and t.kind ~= "shield" and status and (CM.reaction(status, t.element) or t.kind == "react" and status == "Mark") then
		b.BackgroundColor3 = b.BackgroundColor3:Lerp(T.accent, 0.22)
		UI.stroke(b, T.accent, 2)
		UI.label(b, two("REAGE!", "REACTS!"), { Size = UDim2.new(1, -4, 0, 15), Position = UDim2.fromOffset(0, 41), Font = T.fontBold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = T.accent, BackgroundColor3 = T.ink, BackgroundTransparency = 0.12, ZIndex = 4 })
	end
	local m = if t.power > 0 then El.multiplier(t.element, foe) else 1
	if m ~= 1 then
		UI.label(b, if m > 1 then two("▲ FORTE", "▲ STRONG") else two("▼ FRACA", "▼ WEAK"), { Size = UDim2.new(1, -10, 0, 12), Position = UDim2.fromOffset(4, 8), Font = T.fontBold, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = if m > 1 then T.good else T.bad, TextStrokeTransparency = 0.4, ZIndex = 3 })
	end
end
function C.refresh()
	if not active or not state or not gui then return end
	local s = state
	local e, y = s.enemy, s.you
	els.enemyName.Text = Text.pick(e.name)
	els.enemyTag.Text = (if e.isBoss then L("boss") else (if e.elite then L("elite") .. " " .. L(e.elite) else "")) .. "  " .. L("lv") .. " " .. e.level
	els.hpE.set(e.hp / e.maxHp) els.hpE.text(("%d / %d"):format(e.hp, e.maxHp))
	-- quebrado: barra cheia dourada com texto escuro (antes ficava vazia e preta, parecia "sem postura")
	els.postE.set(if e.broken then 1 else e.posture / e.maxPosture) els.postE.text(if e.broken then L("broken") else (L("posture") .. " " .. e.posture))
	els.postE.fill.BackgroundColor3 = if e.broken then T.accent else T.break_
	local postLab = els.postE.frame:FindFirstChildOfClass("TextLabel")
	if postLab then postLab.TextColor3 = if e.broken then T.bg else T.text end
	local list: { { any } } = {}
	if e.shield and e.shield > 0 then list[1] = { "parry", L("shieldN"):format(e.shield), SHIELD } end
	if (s.streak or 0) > 0 then list[#list + 1] = { "attack", ("%s %d  ·  +%d%%"):format(two("Sequência", "Streak"), s.streak, B.Streak.Hit * s.streak * 100 + 0.5), T.bad } end
	if e.status then
		local n = e.statusTurns or 1
		local left = n .. (if n == 1 then two(" turno", " turn") else two(" turnos", " turns"))
		list[#list + 1] = if e.status == "Mark" then { "aim", ("%s +%d%%  ·  %s"):format(L("Mark"), (B.Combat.MarkDamage - 1) * 100 + 0.5, left), T.accent }
			else { e.status, ("%s  ·  %s"):format(L(e.status), left), Cards.Elements[e.status] }
	end
	chips(els.chipsE, list)
	els.top.Size = UDim2.fromOffset(330, if #list > 0 then 88 else 70)
	-- a mensagem do meio desce junto, senão cai em cima do painel
	local low = if #list > 0 then 20 else 0
	els.banner.Position = UDim2.new(0, 0, 0.17, low) els.band.Position = UDim2.new(0.5, -210, 0.17, 2 + low) els.hint.Position = UDim2.new(0, 0, 0.17, 42 + low)
	-- marcas na vida do Chefe: é ali que ele muda de fase
	local def = e.isBoss and e.bossId and Enemies.Bosses[e.bossId]
	if def and not els.notched then
		els.notched = true
		for _, ph in def.phases do
			if ph.below < 1 then UI.frame(els.hpE.frame, { Name = "Fase", Size = UDim2.new(0, 3, 1, 4), Position = UDim2.new(ph.below, -1, 0, -2), BackgroundColor3 = T.accent, ZIndex = 6 }) end
		end
	end
	list = {}
	if (y.shield or 0) > 0 then list[1] = { "parry", L("shieldN"):format(y.shield), SHIELD } end
	if (y.boon or 0) > 0 then list[#list + 1] = { "star", ("%s +%d%%"):format(two("Bênção", "Blessing"), (B.Combat.BoonDamage - 1) * 100 + 0.5), T.accent } end
	if (y.grit or 0) > 0 then list[#list + 1] = { "heart", ("%s +%d%%"):format(two("Garra", "Grit"), B.Combat.GritHP * y.grit * 100 + 0.5), T.good } end
	chips(els.chipsY, list)
	view.turnColor = view.turnColor or els.turn.TextColor3
	view.turnLeft = -1 -- o laço da tela escreve o turno e o tempo
	if mode ~= "player" and mode ~= "qte" then els.turn.Text = L("turn") .. " " .. s.turn els.turn.TextColor3 = view.turnColor end
	els.rank.Text = s.style.rank
	els.rank.TextSize = if #s.style.rank > 1 then 24 else 36 -- "SS" passava por cima da palavra Estilo
	els.rank.TextColor3 = ({ T.dim, T.text, T.good, T.parry, T.accent, T.trap })[s.style.idx] or T.text
	els.rankBar.set(s.style.frac or 0)
	Music.setLife(y.hp / y.maxHp) els.hpY.set(y.hp / y.maxHp) els.hpY.text(("%d / %d"):format(y.hp, y.maxHp))
	for i, pip in els.pipList do pip.BackgroundColor3 = if i <= y.ap then T.accent else Color3.fromRGB(40, 36, 60) pip.Hi.Visible = i <= y.ap end
	elIcon(els.enemyEl, e.element)
	els.od.set(y.overdrive / y.overdriveMax) els.od.text("Overdrive")
	local front
	for _, c in y.deck do if c.front then front = c end end
	if front then
		els.cardName.Text = Text.pick(Cards.Species[front.species].name) .. (if y.trap then L("trapTag") else "")
		els.hpC.set(front.hp / front.maxHp)
		elIcon(els.cardEl, Cards.Species[front.species].element)
	else els.cardName.Text = "-" els.hpC.set(0) end
	-- grupo
	for _, c in els.party:GetChildren() do if c:IsA("Frame") then c:Destroy() end end
	for _, o in s.others do
		local f = UI.panel(els.party, { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 0.12 })
		-- quem é, como está e o que falta fazer, sem precisar perguntar
		local what, color = "", T.dim
		if o.downed then what, color = (if o.canRevive and mode == "player" and not y.downed and not y.mainDone then two("levante!", "revive!") else L("down")), T.bad
		elseif o.away then what = two("ausente", "away")
		elseif mode == "player" or mode == "wait" then
			if o.acted then what, color = two("pronto", "ready"), T.good else what = two("escolhendo", "choosing") end
		end
		UI.label(f, o.name, { Size = UDim2.new(1, -76, 0, 15), Position = UDim2.fromOffset(7, 3), TextSize = 12, Font = T.fontBold, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
		UI.label(f, what, { Size = UDim2.fromOffset(66, 15), Position = UDim2.new(1, -73, 0, 3), TextSize = 11, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Right, TextWrapped = false })
		local hb = UI.bar(f, if o.downed then T.dim elseif o.hp / o.maxHp < 0.3 then T.bad else T.good, { Position = UDim2.fromOffset(6, 20), Size = UDim2.new(1, -12, 0, 8) })
		hb.set(o.hp / o.maxHp)
	end
	-- botões conforme o modo
	local canAct = mode == "player" and not y.mainDone and not y.downed and not y.qte
	els.actions.Visible = (mode == "player" or mode == "wait") and menu ~= "none"
	local dis = UI.off
	dis(els.b_attack, not canAct) dis(els.b_cards, not canAct) dis(els.b_tactic, not canAct)
	-- alguém caiu: a Tática, onde fica o Levantar, acende
	local fallen = false
	for _, o in s.others do if o.canRevive then fallen = true end end
	UI.gold(els.b_tactic, canAct and fallen)
	dis(els.b_aim, not canAct or y.ap < 1 or y.aimShots >= y.aimMax)
	dis(els.b_flask, not canAct or y.flaskUsed or y.flask <= 0 or y.hp >= y.maxHp)
	els.b_flask.Text = L("flask") .. " " .. y.flask
	dis(els.b_seal, not canAct or e.isBoss or y.seals <= 0)
	els.b_seal.Text = if e.isBoss then L("seal") else (L("seal") .. " " .. math.floor(s.captureChance * 100 + 0.5) .. "% (" .. y.seals .. ")")
	local burst = y.overdrive >= y.overdriveMax and front ~= nil and not front.fallen -- sem carta de pé não há quem solte
	dis(els.b_overdrive, not canAct or not burst)
	els.b_overdrive.BackgroundColor3 = if burst then Color3.fromRGB(196, 118, 30) else T.panel2
	UI.gold(els.b_overdrive, burst)
	-- submenu
	for _, c in els.sub:GetChildren() do if c:IsA("TextButton") then c:Destroy() end end
	els.sub.Visible = false
	local order = 0
	local function opt(text: string, cb: () -> (), color: Color3?, icon: string?): TextButton
		order += 1
		local b = UI.button(els.sub, text, cb, { TextSize = if icon then 12 else 14, TextWrapped = true, LineHeight = 1.05, LayoutOrder = order, BackgroundColor3 = color or T.panel2 })
		if icon then UI.cap(b, icon, "left", 22) end
		return b
	end
	local function backBtn() opt(L("back"), function() menu = "main" C.refresh() end, nil, "back") end
	if canAct and menu == "cards" then
		els.sub.Visible = true
		-- poucas opções: ocupam a altura toda
		els.subGrid.CellSize = UDim2.fromOffset(112, 104)
		for _, t in y.techs do
			local can = t.ap <= y.ap
			local b = opt("", function() menu = "main" fire("Tech", { idx = t.idx }) end, (Cards.Elements[t.element] :: Color3):Lerp(T.bg, 0.62))
			techFace(b, t, e.element, e.status)
			UI.off(b, not can)
		end
		backBtn()
	elseif canAct and menu == "tactic" then
		els.sub.Visible = true
		els.subGrid.CellSize = UDim2.fromOffset(112, 49)
		opt(L("wait"), function() menu = "main" fire("Wait") end, nil, "wait")
		for i, c in y.deck do
			if not c.front and not c.fallen then
				opt(L("swap") .. "\n" .. Text.pick(Cards.Species[c.species].name), function() menu = "main" fire("Swap", { idx = i }) end, nil, "swap")
			end
			-- só aparece quando este inimigo tem golpe especial, que é o que a armadilha responde
			if s.trapUseful and Cards.Species[c.species].trap and not c.fallen and not c.trap then
				local cost = B.Combat.TrapCost - (if Cards.Species[c.species].class == "Trapper" then 1 else 0)
				opt(("%s  %d AP\n%s"):format(L("armTrap"), cost, Text.pick(Cards.Species[c.species].name)), function() menu = "main" fire("Trap", { idx = i }) end, Color3.fromRGB(74, 48, 110), "trap")
			end
		end
		for _, o in s.others do
			if o.canRevive then opt(L("revive") .. "\n" .. o.name, function() menu = "main" fire("Revive", { target = o.userId }) end, Color3.fromRGB(40, 90, 64), "heart") end
		end
		backBtn()
	end
	if els.sub.Visible then els.actions.Visible = false end
	els.trapBtn.Visible = y.trap and mode == "defense"
	if mode == "player" then
		if y.mainDone then say(if #s.others > 0 then L("waiting") else "", T.dim) elseif y.downed then say(L("down"), T.bad, if (y.revives or 0) > 0 then two("Um amigo pode te levantar.", "A friend can revive you.") else two("Você já foi levantado nesta luta. Torça pelo grupo!", "You were already revived this fight. Cheer for the group!")) else say(L("yourTurn"), T.text) end
	end
end

-- ===== Fase de defesa =====
local function progressOf(h: any, ms: number): number
	-- 0 = em repouso, 1 = impacto
	if h.FakeAtMs and ms >= h.FakeAtMs and ms < h.FakeAtMs + h.FakeLenMs then
		local t = (ms - h.FakeAtMs) / h.FakeLenMs
		return 0.5 * math.sin(t * math.pi)
	end
	if ms < h.CueMs then return 0 end
	local span = h.ImpactMs - h.CueMs
	if h.Kind == "Delayed" then
		if ms < h.CueMs + 450 then return 0.55 * (ms - h.CueMs) / 450 end
		if ms < h.ImpactMs - 250 then return 0.55 end
		return 0.55 + 0.45 * math.clamp((ms - (h.ImpactMs - 250)) / 250, 0, 1)
	end
	return math.clamp((ms - h.CueMs) / span, 0, 1)
end

local function endDefenseSend()
	if not defense then return end
	local d = defense
	defense = nil
	Net.fire("CombatDefenseReport", { battleId = battleId, nonce = d.nonce, turn = d.turn, presses = d.presses })
end

-- faixa do Overdrive: sai sozinha depois de 1 s, ou antes, quando o inimigo começa o preparo do 1º golpe
local odStrip: Frame? = nil
local function odOut()
	local f = odStrip
	if not f then return end
	odStrip = nil
	if not f.Parent then return end
	UI.tween(f, 0.2, { Position = UDim2.new(-0.75, 0, 0.37, 0) }).Completed:Wait()
	f:Destroy()
end
-- segundos até o 1º aviso de golpe da defesa em curso (nil se não há defesa)
local function secsToFirstCue(): number?
	local h = defense and defense.hits and defense.hits[1]
	if not h then return nil end
	return math.min(h.CueMs, h.FakeAtMs or h.CueMs) / 1000 - (os.clock() - defense.start)
end
local function onSeed(seed: any)
	if not active or seed.battleId ~= battleId then return end
	mode = "defense"
	Music.setDefense(true)
	menu = "none"
	qte = nil
	els.qte.Visible = false
	els.qteBtn.Visible = false
	defense = { canTrap = seed.canTrap == true, nonce = seed.nonce, turn = seed.turn, presses = {}, hits = seed.hits, start = os.clock(), windows = seed.windows, resolved = {}, duration = seed.durationMs, announced = {} }
	pattern = seed
	C.refresh()
	els.defense.Visible = true
	els.sub.Visible = false
	els.actions.Visible = false
	els.trapBtn.Visible = seed.canTrap
	say(L("defend"), T.bad, if Input.isTouch() then nil else ("%s: %s   %s: %s"):format(L("parry"), Input.keyLabel("Parry"), L("dodge"), Input.keyLabel("Dodge")))
	if odStrip then local s = secsToFirstCue() if s then task.delay(math.max(0, s - 0.1), odOut) end end
end

local function selfPose(pose: string)
	local r = userRig(lp.UserId)
	if r then r.anim:play(pose) end
end
local function judgeNow(action: string, t: number)
	local d = defense
	if not d then return end
	if action == "TrapTrigger" and not d.canTrap then return end -- sem armadilha armada a tecla não faz nada
	local ms = (t - d.start) * 1000
	if #d.presses < #d.hits * 4 then table.insert(d.presses, { AtMs = ms, Action = action }) end
	local from = 0
	for i, h in d.hits do
		local close = h.ImpactMs + d.windows.LateGraceMs
		if ms <= close then
			if d.resolved[i] or ms <= from then return end -- toque a mais (ou atrasado, do golpe que passou): não é do próximo
			local r = J.judgePress({ ImpactMs = h.ImpactMs, Telegraph = h.Telegraph }, { AtMs = ms, Action = action :: any }, d.windows :: any, true)
			if r == "TooEarly" then
				d.tries = d.tries or {}
				d.tries[i] = (d.tries[i] or 0) + 1
				if d.tries[i] >= d.windows.TriesPerHit then d.resolved[i] = "TooEarly" Sfx.play("fake") end
				return
			end
			d.resolved[i] = r
			if r == "Parry" then Sfx.play("parry") flashScreen(T.parry, 0.32) sparks(T.parry, 8, contactPos()) Fx.ring(contactPos(), T.parry, 13) Fx.burst(contactPos(), T.parry, 18, 13, { dir = 1 }) hitstop(70) shake(0.7) punch(4) cardPush(lp.UserId) selfPose("parry") if view.enemyAn then view.enemyAn:flash(0.15) view.enemyAn:play("hurt") end say("PARRY! +1 AP", T.parry)
			elseif r == "PerfectDodge" then selfPose("dodge") punch(2)
				local rr = userRig(lp.UserId) if rr and rr.root then Fx.ring(rr.root.Position, T.dodge, 9) end Sfx.play("dodge") Sfx.play("perfect") flashScreen(T.dodge, 0.25) say(L("perfect"), T.dodge)
			elseif r == "Dodge" then selfPose("dodge") Sfx.play("dodge") say(two("Esquiva", "Dodge"), T.dodge)
			elseif r == "TrapSuccess" then Sfx.play("break_") Fx.ring(contactPos(), T.trap, 16) Fx.burst(contactPos(), T.trap, 24, 15) punch(5) flashScreen(T.trap, 0.5) hitstop(90) if view.enemyAn then view.enemyAn:flash(0.2) view.enemyAn:play("hurt") end say(two("ARMADILHA!", "TRAP!"), T.trap)
			else Sfx.play("fake") end
			return
		end
		from = close + 250
	end
end

-- ===== QTE =====
local function onQTE(seed: any)
	if not active or seed.battleId ~= battleId then return end
	mode = "qte"
	qte = { nonce = seed.nonce, start = os.clock(), target = seed.targetMs, window = seed.windowMs, duration = seed.durationMs, sent = false }
	els.qte.Visible = true
	els.qteBtn.Visible = true
	els.sub.Visible = false
	els.actions.Visible = false
	local w = (seed.windowMs * 2) / seed.durationMs
	els.qteZone.Size = UDim2.fromScale(w, 1)
	els.qteZone.Position = UDim2.fromScale(seed.targetMs / seed.durationMs - w / 2, 0)
	say("", T.text)
end
local function qteSend(ms: number)
	if not qte or qte.sent then return end
	qte.sent = true
	local q = qte
	Net.fire("CombatQTEReport", { nonce = q.nonce, atMs = ms })
	local ok = math.abs(ms - q.target) <= q.window
	if ok then Sfx.play("perfect") flashScreen(T.good, 0.3) say(two("PERFEITO!", "PERFECT!"), T.good) else Sfx.play("fake") say("...", T.dim) end
	els.qte.Visible = false
	els.qteBtn.Visible = false
	task.delay(0.15, function() if qte == q then qte = nil end end)
	if mode == "qte" then mode = "wait" end -- a defesa pode ter começado no meio
end

-- ===== Eventos do servidor =====
local function worldPosOfUser(userId: number): Vector3
	local r = userRig(userId)
	if r and r.root then return r.root.Position + Vector3.new(0, 4, 0) end
	return (view.center or Vector3.zero) + Vector3.new(-15, 6, 0)
end
-- centro do sprite do inimigo (onde as faíscas do Break/Overdrive nascem)
local function enemySparkPos(): Vector3?
	local part = view.enemyPart :: BasePart?
	if not part then return nil end
	return part.Position + Vector3.new(0, (view.enemySize or 2.5) * 0.28, 0) -- mesmo StudsOffset do sprite
end
-- O Selo em cena: a carta voa, engole a criatura, treme três vezes e decide. Dura SEAL_SECS (o servidor espera quando falha).
local SEAL_SECS = 1.85
local function during(secs: number, fn: (number) -> ())
	local t0 = os.clock()
	while true do
		local a = math.clamp((os.clock() - t0) / secs, 0, 1)
		fn(a)
		if a >= 1 then return end
		RunService.RenderStepped:Wait()
	end
end
local function sealScene(ev: any)
	local part = view.enemyPart :: BasePart?
	local bb = part and part:FindFirstChildOfClass("BillboardGui")
	local to = enemySparkPos()
	if not part or not bb or not to then return end
	local mine = battleId
	local function alive(): boolean return active and battleId == mine and part.Parent ~= nil end
	local full = view.enemyFull or bb.Size
	view.enemyFull = full
	view.seals = (view.seals or 0) + 1
	view.sealUntil = os.clock() + SEAL_SECS
	local col = elColor(state and state.enemy.element)
	local home = worldPosOfUser(ev.userId) - Vector3.new(-1.5, 3.2, 0)
	local r = userRig(ev.userId)
	if r then r.anim:play("cast") end
	Sfx.play("dodge", 0.05)
	popup(home + Vector3.new(0, 4.5, 0), math.floor(ev.chance * 100 + 0.5) .. "%", T.accent)
	task.spawn(function()
		local card = Fx.card(home, col)
		during(0.34, function(a)
			card.move(home:Lerp(to, a) + Vector3.new(0, math.sin(a * math.pi) * 4, 0))
			card.body.Rotation = a * 720
		end)
		if alive() then
			Fx.ring(to, col, 13) Sfx.play("seal")
			if view.enemyAn then view.enemyAn:flash(0.4) end
			UI.tween(bb, 0.24, { Size = UDim2.fromScale(0.05, 0.05) })
			during(0.26, function(a) local k = 1 + math.sin(a * math.pi) * 0.35 card.body.Size = UDim2.fromScale(0.36 * k, 0.5 * k) end)
			if alive() then bb.Enabled = false end
			for i = 1, 3 do
				if not alive() then break end
				Sfx.play("cue", 0, 0.5 + i * 0.15)
				Fx.burst(to - Vector3.new(0, 1.6, 0), col, 3, 6, { life = 0.3 })
				during(0.3, function(a) card.body.Rotation = math.sin(a * math.pi * 2) * 20 * (1 - a * 0.4) end)
			end
		end
		view.seals -= 1
		if alive() then
			if ev.ok then
				Fx.ring(to, T.accent, 16) Fx.burst(to, T.accent, 26, 15, { life = 0.8 })
				popup(to + Vector3.new(0, 2, 0), L("captured"), T.accent, true)
				Sfx.play("perfect") Sfx.play("good") punch(3) flashScreen(T.accent, 0.25)
				during(0.32, function(a) card.move(to:Lerp(home, a) + Vector3.new(0, math.sin(a * math.pi) * 5, 0)) card.body.Rotation = -360 * a end)
				if active and battleId == mine then Fx.burst(home, T.accent, 10, 8, { up = true, life = 0.7 }) end
			else
				Fx.burst(to, Color3.fromRGB(240, 190, 90), 20, 13) Fx.ring(to, T.bad, 12)
				popup(to + Vector3.new(0, 2, 0), two("Escapou!", "It escaped!"), T.bad, true)
				Sfx.play("break_") shake(0.8)
			end
			-- falhou, ou o grupo ainda está jogando: a criatura continua em cena
			if alive() and mode ~= "result" and view.seals <= 0 then
				bb.Enabled = true
				UI.tween(bb, 0.2, { Size = full }, Enum.EasingStyle.Back)
				if view.enemyAn then view.enemyAn:play("appear") end
			end
		end
		card.destroy()
	end)
end
local onFx: (any) -> ()
onFx = function(ev: any)
	if not active then return end
	local ty = ev.type
	-- o servidor manda o dano junto com o golpe; aqui o dano espera o golpe chegar (3 quadros a 22 por segundo)
	if not ev.late and ((ty == "damage" and ev.target == "enemy" and (ev.kind == "basic" or ev.kind == "tech" or ev.kind == "aim")) or (ty == "break" and mode ~= "defense")) then
		ev.late = true
		if ty == "damage" then view.lastHit = os.clock() if ev.kind == "tech" then view.lastTech = os.clock() end end
		local mine = battleId
		-- técnica: o dano espera o projétil chegar
		task.delay(if ev.kind == "tech" or (ty == "break" and os.clock() - (view.lastTech or 0) < 0.1) then 0.3 else 0.136, function() if battleId == mine then onFx(ev) end end)
		return
	end
	local enemyPos = (view.enemyHome or Vector3.zero) + Vector3.new(0, 1 + (view.enemySize or 6) * 0.3, 0)
	if ty == "damage" then
		if ev.target == "enemy" then
			if ev.blocked then popup(enemyPos, L("blocked"), T.dim) Sfx.play("fake")
			elseif ev.amount > 0 then
				local col = if ev.advantage then T.accent else T.text
				popup(enemyPos, tostring(ev.amount), col, ev.qte or ev.kind == "counter")
				Sfx.play("hit", 0.08)
				if view.enemyAn then view.enemyAn:flash(0.18) view.enemyAn:play("hurt") end
				local at = enemySparkPos() or enemyPos
				if ev.kind == "tech" then
					local col2 = view.techColor or T.accent
					Fx.burst(at, col2, 20, 13) Fx.ring(at, col2, 11) punch(2.5)
				elseif ev.kind == "counter" then Fx.slash(at, T.parry, 11) Fx.burst(at, T.parry, 22, 14) punch(4)
				elseif ev.kind == "aim" then Fx.burst(at, T.accent, 8, 8)
				elseif ev.kind == "basic" then Fx.slash(at, Color3.fromRGB(255, 236, 190), 9) Fx.burst(at, Color3.fromRGB(255, 214, 140), 8, 9) end
				hitstop(if ev.kind == "counter" then 90 elseif ev.kind == "tech" then 60 else 45)
				shake(if ev.kind == "counter" then 1.2 else 0.5)
			end
		else
			popup(worldPosOfUser(ev.target), "-" .. ev.amount, T.bad)
			local r = userRig(ev.target)
			if r then
				r.anim:play("hurt") r.anim:flash(0.2)
				if r.root then Fx.slash(r.root.Position + Vector3.new(0.5, 0, 0.5), T.bad, 8, true) Fx.burst(r.root.Position, T.bad, 9, 9, { dir = -1 }) end
			end
			Sfx.play("hit", 0.05)
			if ev.target == lp.UserId then flashScreen(T.bad, 0.35) shake(1.1) hitstop(60) end
		end
	elseif ty == "heal" then
		popup(worldPosOfUser(ev.target), "+" .. ev.amount, T.good)
		if not ev.passive then Fx.burst(worldPosOfUser(ev.target) - Vector3.new(0, 4, 0), T.good, 14, 9, { up = true, life = 0.9 }) end
		if not ev.passive then Sfx.play("good") end -- a cura pequena de cada rodada é silenciosa
	elseif ty == "shieldSelf" then popup(worldPosOfUser(ev.userId), two("ESCUDO ", "SHIELD ") .. ev.amount, Color3.fromRGB(160, 200, 255)) Fx.ring(worldPosOfUser(ev.userId) - Vector3.new(0, 3.6, 0), Color3.fromRGB(160, 200, 255), 10) Sfx.play("seal")
	elseif ty == "captured" then
		-- a cena do Selo já mostra
	elseif ty == "inventoryFull" then
		if ev.userId == lp.UserId then UI.toast(two("Coleção cheia. Funda ou solte cartas na fogueira.", "Collection full. Fuse or release cards at the campfire."), T.bad, 4) end
	elseif ty == "away" then
		if ev.userId == lp.UserId then UI.toast(two("Você ficou parado: estamos atacando por você. Aja para voltar.", "You went idle: we attack for you. Act to come back."), T.bad, 5) end
	elseif ty == "break" then
		lookFor("big", 1.1)
		callout(L("broken"), T.accent, 1.8) Sfx.play("break_") flashScreen(Color3.new(1, 1, 1), 0.7) sparks(Color3.fromRGB(255, 230, 120), 12, enemySparkPos()) hitstop(140) shake(2) punch(6)
		do local at = enemySparkPos() if at then Fx.ring(at, T.accent, 20) Fx.burst(at, T.accent, 30, 18, { life = 0.9 }) end end
		if view.enemyAn then view.enemyAn:flash(0.4) end
	elseif ty == "breakEnd" then say("", T.text)
	elseif ty == "enemyStunned" then if not calloutLbl then callout(L("stunned"), T.accent, 1.4) end Sfx.play("good")
	elseif ty == "attack" then
		local r = userRig(ev.userId)
		-- golpe com dano: os dois batem; técnica de cura, escudo ou apoio: o Treinador ergue a carta e conjura
		local hits = ev.kind ~= "tech" or os.clock() - (view.lastHit or 0) < 0.1
		if r then r.anim:play(if hits then "attack" else "cast") end
		local ca = view["cardAn_" .. ev.userId]
		if ca then ca:play(if hits then "attack" else "cast") end
		if hits then lookFor(if ev.kind == "tech" then "tech" else "hit", if ev.kind == "tech" then 0.75 else 0.5) end
		if hits and ev.kind ~= "tech" then cardDash(ev.userId) end
		-- técnica de dano: o projétil do elemento sai da carta e chega com o dano
		if ev.kind == "tech" and hits then
			local sp = shown[ev.userId]
			local el = sp and Cards.Species[sp].element or "Aim"
			view.techColor = elColor(el)
			local cp, to = view["card_" .. ev.userId], enemySparkPos()
			local from = if cp then cp.Position + Vector3.new(1.6, 0.6, 0.5) else worldPosOfUser(ev.userId) - Vector3.new(-2, 4, 0)
			if to then task.delay(0.06, function() if active then Fx.bolt(from, to, el, elColor(el), 0.24) end end) end
		elseif ev.kind == "tech" then
			local sp = shown[ev.userId]
			Fx.burst(worldPosOfUser(ev.userId) - Vector3.new(0, 4, 0), if sp then elColor(Cards.Species[sp].element) else T.accent, 12, 9, { up = true, life = 0.8 })
		end
		if ev.kind == "tech" and ev.name then popup(worldPosOfUser(ev.userId) + Vector3.new(0, 0.6, 0), Text.pick(ev.name), T.parry) end
		Sfx.play("dodge", 0.1)
	elseif ty == "aim" then
		local r = userRig(ev.userId)
		if r then r.anim:play("attack") end
		local to = enemySparkPos()
		if r and r.root and to then Fx.bolt(r.root.Position + Vector3.new(2, 0.4, 0.5), to, "Aim", T.accent, 0.13) end
	elseif ty == "reaction" then say(L("reaction"), T.accent) popup(enemyPos + Vector3.new(0, 3, 0), L("reaction"), T.accent, true) Sfx.play("perfect") flashScreen(T.accent, 0.35)
	elseif ty == "counter" then lookFor("big", 0.8) say(if ev.group then L("groupCounter") else L("counter"), T.parry) Sfx.play("break_") flashScreen(T.parry, 0.5)
	elseif ty == "overdrive" then
		sparks(T.accent, 20, enemySparkPos())
		-- faixa só do lado do jogador (até ~62% da largura): a defesa começa logo depois e o inimigo (à direita) precisa ficar à vista.
		-- Antes a faixa cobria a tela toda por 1,25 s e saía pela direita, passando por cima do preparo do golpe inimigo.
		if odStrip then odStrip:Destroy() odStrip = nil end
		local f = UI.panel(gui :: ScreenGui, { Size = UDim2.new(0.56, 0, 0, 90), Position = UDim2.new(-0.75, 0, 0.37, 0), Rotation = -4, BackgroundColor3 = Color3.fromRGB(30, 20, 60), ZIndex = 30 })
		odStrip = f
		UI.label(f, "OVERDRIVE", { Size = UDim2.fromScale(0.68, 1), Position = UDim2.fromScale(0.3, 0), Font = T.fontBold, TextSize = 46, TextColor3 = T.accent, ZIndex = 31 })
		local hold = UI.frame(f, { Size = UDim2.fromOffset(70, 70), Position = UDim2.new(0.12, 0, 0, 10), BackgroundTransparency = 1, ZIndex = 31 })
		local an = Animator.new(hold, { kind = "creature", species = ev.species }):track() an:play("attack")
		UI.tween(f, 0.25, { Position = UDim2.new(-0.04, 0, 0.37, 0) }, Enum.EasingStyle.Back)
		Sfx.play("break_") hitstop(150)
		local s = secsToFirstCue()
		task.delay(if s then math.clamp(s - 0.1, 0.3, 1.0) else 1.0, function() if odStrip == f then odOut() end end)
	elseif ty == "seal" then sealScene(ev)
	elseif ty == "swap" then
		local r = userRig(ev.userId)
		if r and r.root then cardView(ev.userId, ev.species, r.root.Position + CARD_SPOT) r.anim:play("cast") end
	elseif ty == "cardFell" then
		local ca = view["cardAn_" .. ev.target]
		if ca then ca:play("down") end
		Sfx.play("bad") popup(worldPosOfUser(ev.target), "Zzz", T.dim)
	elseif ty == "down" then
		Sfx.play("bad")
		if ev.target == lp.UserId then say(L("down"), T.bad) end
		local r = userRig(ev.target)
		if r then r.anim:setBase("down") r.anim:play("down") end
	elseif ty == "revive" then
		local rr = userRig(ev.target)
		if rr then rr.anim:setBase("idle") rr.anim:play("appear") end Sfx.play("good") popup(worldPosOfUser(ev.target), L("revive") .. "!", T.good)
	elseif ty == "lastBreath" then say(L("lastBreath"), T.accent)
	elseif ty == "shield" then if ev.broken then say(L("shieldBroken"), T.accent) Sfx.play("break_") end
	elseif ty == "trapArmed" then popup(worldPosOfUser(ev.userId), "!", T.trap)
	elseif ty == "heat" then
		callout(two("A memória se rasga! Todo golpe fica mais forte.", "The memory is tearing! Every hit grows stronger."), Color3.fromRGB(255, 150, 120), 2.4) Sfx.play("break_", 0, 0.7) shake(1)
	elseif ty == "buff" then popup(worldPosOfUser(ev.userId), "+ATK", T.accent) Sfx.play("good")
	end
end

local function onState(s: any)
	if not active or s.id ~= battleId then return end
	state = s
	view.turnEnds = if s.phase == "player" then os.clock() + (s.timeLeft or 0) else nil
	if RunService:IsStudio() then
		lp:SetAttribute("DbgState", game:GetService("HttpService"):JSONEncode({ turn = s.turn, phase = s.phase, trapUseful = s.trapUseful, away = s.away, eHp = s.enemy.hp, eMax = s.enemy.maxHp, post = s.enemy.posture, broken = s.enemy.broken, ap = s.you.ap, hp = s.you.hp, od = s.you.overdrive, rank = s.style.rank, shield = s.enemy.shield, mainDone = s.you.mainDone, downed = s.you.downed, flask = s.you.flask }))
	end
	if s.phase == "player" and mode ~= "qte" then
		mode = "player"
		Music.setDefense(false)
		if els.defense then els.defense.Visible = false end
		if menu == "none" then menu = "main" end
	elseif s.phase == "enemy" then
		-- a defesa começa pelo Seed; o estado só atualiza as barras
	elseif s.phase == "resolve" then end
	syncCards(s)
	restPoses(s)
	-- Boss muda de fase: a arena, a música e o aviso mudam juntos
	local st = s.enemy.stage or 1
	if st ~= Scene.stage() and s.enemy.hp > 0 then
		local up = st > Scene.stage()
		Scene.setStage(st)
		Music.setStage(st)
		local def = s.enemy.bossId and Enemies.Bosses[s.enemy.bossId]
		local line = def and def.phases[st] and def.phases[st].line
		if up then
			if line then task.delay(if calloutLbl then 1.6 else 0.3, function() if active and s.id == battleId and mode ~= "result" then callout(Text.pick(line), Color3.fromRGB(255, 150, 120), 2) end end) end
			shake(1.6) Sfx.play("break_")
			if view.enemyAn then view.enemyAn:flash(0.25) end
		end
	end
	C.refresh()
end

-- ===== Fim =====
local function closeAll()
	for _, c in conns do c:Disconnect() end
	table.clear(conns)
	active = false
	pcall(function() StarterGui:SetCore("ResetButtonCallback", true) end)
	lp:SetAttribute("Arena", nil)
	mode = "wait"
	destroyGui()
	clearView()
	Scene.destroy()
	Fx.clear()
	punchAmt = 0
	Music.setStage(1)
	-- ninguém leva a queda, o cansaço ou a comemoração para o mapa
	for _, pl in Players:GetPlayers() do local r = userRig(pl.UserId) if r then r.anim:reset() r.anim:trim() end end
	local cam = workspace.CurrentCamera
	if tookCam then
		-- volta sempre ao enquadramento do mundo: a luta pode ter começado no meio de um filme, com a câmera dele
		tookCam = false
		cam.CameraType = Enum.CameraType.Custom
		cam.FieldOfView = WorldCamera.FOV
		local ch = lp.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if hum then cam.CameraSubject = hum end
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then task.spawn(WorldCamera.settle, root) end
	end
	Animator.paused = false
end

-- A carta nova (Lib/CardReveal): captura ou prêmio de Chefe
local function revealCard(species: string, sync: number, shiny: boolean?, title: string?, done: () -> ())
	local album = Data.slot() and Data.slot().album
	CardReveal.show(gui :: ScreenGui, { species = species, sync = sync, shiny = shiny, title = title, calm = settings().reducedFlash, fresh = album ~= nil and (album.captured[species] or 1) <= 1 }, done)
end

local dolly: (any, number, number) -> ()
-- dica com 3º campo só aparece contra quem faz aquilo
local TIPS = {
	{ "Espere o clarão branco. Aí sim, Parry.", "Wait for the white flash. Then Parry." },
	{ "Finta não tem clarão. Não caia nela.", "Feints have no flash. Don't bite.", "fake" },
	{ "Golpe roxo não aceita Parry. Esquive.", "Purple hits can't be parried. Dodge.", "special" },
	{ "Mirar gasta pouco e quebra a Postura.", "Aim is cheap and breaks Posture." },
	{ "Um Tanque na frente segura parte do golpe por você.", "A Tank up front soaks part of each hit for you." },
	{ "Carta com REAGE! bate bem mais forte.", "Cards marked REACTS! hit much harder." },
}
-- A queda do Chefe: ele treme e racha em luz, depois vira uma coluna de pixels que sobe. Só então vem a comemoração.
local FALL_SECS = 2.75
local function bossFall(mine: string)
	local part = view.enemyPart :: BasePart
	local home = view.enemyHome :: Vector3
	local size: number = view.enemySize or 10
	local body = home + Vector3.new(0, size * 0.28, 0)
	local info = state and state.enemy
	local col: Color3 = (info and Cards.Elements[info.element]) or T.accent
	local calm = settings().reducedFlash == true
	local function on(): boolean return active and battleId == mine and part.Parent ~= nil end
	local bb = part:FindFirstChildOfClass("BillboardGui")
	local an = view.enemyAn
	if els.root then els.root.Visible = false end
	dolly({ cf = CFrame.lookAt(body + Vector3.new(-size * 0.45, 0.8, size * 1.75), body), k = 0 }, 1, 0.55)
	task.spawn(function()
		-- cinco rachaduras, cada vez mais fortes (0,36 s entre clarões: abaixo de 3 por segundo)
		for i = 1, 5 do
			if not on() then return end
			if an then an:play("hurt") if not calm then an:flash(0.1) end end
			Sfx.play("hit", 0.04, 0.5 + i * 0.12, 0.7 + i * 0.1)
			shake(0.35 + i * 0.16)
			Fx.burst(body + Vector3.new((math.random() - 0.5) * size * 0.5, (math.random() - 0.5) * size * 0.5, 1), if i % 2 == 0 then T.text else col, 8 + i * 4, 9 + i * 2, { life = 0.6 })
			local t0 = os.clock()
			while os.clock() - t0 < 0.36 do
				if not on() then return end
				view.enemyHome = home + Vector3.new(math.sin(os.clock() * 62) * 0.07 * i, 0, 0)
				RunService.RenderStepped:Wait()
			end
		end
		view.enemyHome = home
		if not on() then return end
		-- vira luz: estica para cima, afina e some
		Sfx.play("break_", 0.02, 1.1, 0.8) Sfx.play("perfect", 0, 1, 0.7)
		flashScreen(col:Lerp(Color3.new(1, 1, 1), 0.5), 0.5) shake(1.8) punch(4)
		Fx.ring(body, col, size * 2.2) Fx.ring(body, T.text, size * 1.5)
		Fx.burst(body, col, 34, size * 2.4, { life = 1.1 })
		if bb then
			if an and not calm then an:flash(0.4) end
			UI.tween(bb, 0.3, { Size = UDim2.fromScale(bb.Size.X.Scale * 0.12, bb.Size.Y.Scale * 1.7) })
			task.delay(0.3, function() if bb.Parent then bb.Enabled = false end end)
		end
		if gui and info then
			local who = Text.pick(info.name)
			local name = UI.label(gui, two(who .. " descansa", who .. " rests"), { Size = UDim2.new(1, 0, 0, 50), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.8, 8), Font = Enum.Font.Arcade, TextSize = 30, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.2, TextTransparency = 1, ZIndex = 40 })
			UI.tween(name, 0.25, { TextTransparency = 0, Position = UDim2.fromScale(0, 0.8) })
			task.delay(1.15, function() if name.Parent then UI.tween(name, 0.25, { TextTransparency = 1, TextStrokeTransparency = 1 }) task.delay(0.3, function() name:Destroy() end) end end)
		end
		for i = 1, 9 do
			if not on() then return end
			Fx.burst(home + Vector3.new((math.random() - 0.5) * size * 0.4, 1 + i * 0.9, 0.6), if i % 3 == 0 then T.text else col, 12, 15, { up = true, life = 1.2 })
			task.wait(0.13)
		end
	end)
end
local function onEnded(r: any)
	if not active or r.battleId ~= battleId then return end
	mode = "result"
	if r.win and view.enemyBoss and view.enemyPart then
		view.sealUntil = os.clock() + FALL_SECS -- o resto espera a cena, como já espera a do Selo
		bossFall(battleId)
	end
	say("", T.text)
	if r.win and r.result ~= "Captured" and state and els.hpE then els.hpE.set(0) els.hpE.text("0 / " .. state.enemy.maxHp) end
	if els.defense then els.defense.Visible = false end
	if els.actions then els.actions.Visible = false end
	if els.sub then els.sub.Visible = false end
	if els.qte then els.qte.Visible = false end
	if els.qteBtn then els.qteBtn.Visible = false end
	local win = r.win
	local mine = battleId
	defense = nil
	if state then
		-- com a carta ainda tremendo, ninguém comemora antes da hora
		local wait = math.max(0, (view.sealUntil or 0) - os.clock())
		local function place(id: number, pose: string)
			standIn(id, if wait > 0 then "idle" else pose)
			local an = view["standAn_" .. id]
			if wait > 0 and an then task.delay(wait, function() if active and battleId == mine then an:setBase(pose) end end) end
		end
		place(lp.UserId, if win and not state.you.downed then "victory" else "down")
		for _, o in state.others do place(o.userId, if win and not o.downed then "victory" else "down") end
	end
	local lag = math.max(0, (view.sealUntil or 0) - os.clock())
	task.delay(0.18, function()
		if not active or battleId ~= mine then return end
		local ea = if lag > 0 and win then nil else view.enemyAn -- foi para dentro da carta
		if ea then
			ea:setBase(if win then "down" else "victory")
			if ea.pose ~= "hurt" then ea:play(if win then "down" else "victory") end -- se ainda sofre o golpe, cai em seguida
		end
	end)
	task.delay(0.18 + lag, function()
		if not active or battleId ~= mine or not win then return end
		for id in shown do local ca = view["cardAn_" .. id] if ca then ca:setBase("victory") end end
	end)
	Music.setLife(1)
	task.delay(lag, function() if battleId == mine then Music.set(if win then "victory" else "world") end end)
	if win and lag > 0 then
	elseif win then
		Sfx.play("good")
		local at = view["spot_" .. lp.UserId]
		if at then for i = 0, 2 do task.delay(0.25 + i * 0.28, function() if active and battleId == mine then Fx.burst(at + Vector3.new(i * 2 - 2, 3.5, 0.5), ({ T.accent, T.parry, T.good })[i + 1], 16, 12, { life = 1 }) end end) end end
	else Sfx.play("bad") end
	-- criatura vencida: cai e se desfaz em pixels da cor dela
	if win and lag == 0 and view.enemyPart then
		task.delay(0.95, function()
			local part = view.enemyPart :: BasePart?
			local bb = part and part:FindFirstChildOfClass("BillboardGui")
			if not active or battleId ~= mine or not part or not bb then return end
			local col = elColor(state and state.enemy.element)
			local at = part.Position + Vector3.new(0, 0.4, 0)
			Fx.burst(at, col, 22, 9, { up = true, life = 1 }) Fx.burst(at, T.text, 8, 7, { up = true, life = 0.8 })
			UI.tween(bb, 0.22, { Size = UDim2.fromScale(bb.Size.X.Scale * 0.2, bb.Size.Y.Scale * 1.2) }).Completed:Once(function() bb.Enabled = false end)
		end)
	end
	-- a câmera vai até quem luta; o painel fica do outro lado, sem tapar ninguém
	task.delay(0.75 + lag, function()
		if not active or battleId ~= mine then return end
		if els.root then els.root.Visible = false end
		local at = view["spot_" .. lp.UserId]
		local low = workspace.CurrentCamera.ViewportSize.Y < 500 -- no celular o painel toma meia tela
		if at then dolly({ cf = if low then CFrame.lookAt(at + Vector3.new(11.4, 2.8, 20), at + Vector3.new(10.4, 0.2, 0)) else CFrame.lookAt(at + Vector3.new(9.5, 2.6, 17.5), at + Vector3.new(8, 0.4, 0)), k = 0 }, 1, 0.7) end
	end)
	local function summary()
		local rw = r.rewards or {}
		local f = UI.panel(gui :: ScreenGui, { Size = UDim2.fromOffset(310, 250), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(1, 20, 0.5, 0), ZIndex = 50 })
		UI.tween(f, 0.3, { Position = UDim2.new(1, -330, 0.5, 0) }, Enum.EasingStyle.Back)
		UI.label(f, if r.result == "Captured" then L("captured") elseif win then L("victory") else L("defeat"), { Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, 8), TextXAlignment = Enum.TextXAlignment.Center, Font = T.fontPixel, TextSize = 24, TextColor3 = if win then T.accent else T.bad, TextStrokeTransparency = 0, TextStrokeColor3 = T.ink, ZIndex = 51 })
		-- os prêmios entram um por um, cada um com seu estalo
		local step = 0
		local function enter(o: any)
			step += 1
			local goal = o.Position
			o.Visible = false
			task.delay(0.22 + step * 0.13, function()
				if not o.Parent then return end
				o.Position = goal + UDim2.fromOffset(24, 0)
				o.Visible = true
				UI.tween(o, 0.18, { Position = goal })
				Sfx.play("click", 0.1, 0.7)
			end)
		end
		if win and rw.eligible == false then
			UI.label(f, two("Você jogou menos da metade das rodadas.\nSem prêmio desta vez.", "You played less than half of the rounds.\nNo reward this time."), { Size = UDim2.new(1, -24, 0, 90), Position = UDim2.fromOffset(12, 70), TextXAlignment = Enum.TextXAlignment.Center, TextSize = 16, TextWrapped = true, ZIndex = 51 })
		elseif win and rw.xp then
			local rank = rw.rank or r.rank or "D"
			local box = UI.frame(f, { Size = UDim2.fromOffset(70, 70), Position = UDim2.fromOffset(16, 54), BackgroundColor3 = Color3.fromRGB(14, 12, 22), ZIndex = 51 })
			UI.px(box, T.edge)
			UI.label(box, rank, { Size = UDim2.fromScale(1, 0.78), TextXAlignment = Enum.TextXAlignment.Center, Font = T.fontPixel, TextSize = if #rank > 1 then 34 else 56, TextColor3 = ({ D = T.dim, C = T.text, B = T.good, A = T.parry, S = T.accent, SS = T.trap })[rank] or T.text, ZIndex = 52 })
			UI.label(box, L("rank"), { Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 0, 1, -18), TextXAlignment = Enum.TextXAlignment.Center, TextSize = 11, TextColor3 = T.dim, ZIndex = 52 })
			enter(box)
			enter(Icons.put(f, "star", 24, UDim2.fromOffset(102, 59), 51))
			enter(Icons.put(f, "coin", 24, UDim2.fromOffset(102, 93), 51))
			enter(UI.label(f, ("%s  +%d"):format(L("xp"), rw.xp), { Size = UDim2.fromOffset(164, 30), Position = UDim2.fromOffset(134, 56), Font = T.fontBold, TextSize = 21, TextColor3 = T.parry, ZIndex = 51 }))
			enter(UI.label(f, ("%s  +%d"):format(L("gold"), rw.gold), { Size = UDim2.fromOffset(164, 30), Position = UDim2.fromOffset(134, 90), Font = T.fontBold, TextSize = 21, TextColor3 = T.accent, ZIndex = 51 }))
			-- barra de nível: enche do que era até o que ficou
			local sl = Data.slot()
			local tr = sl and sl.trainer
			if tr and tr.level < B.Progression.MaxLevel then
				local need = CM.xpForLevel(tr.level)
				local ups = rw.levelUps or 0
				local bar = UI.bar(f, T.parry, { Position = UDim2.fromOffset(16, 134), Size = UDim2.new(1, -32, 0, 16), ZIndex = 51 })
				bar.set(if ups > 0 then 0 else math.clamp((tr.xp - rw.xp) / need, 0, 1), false)
				bar.text((L("lv") .. " %d    %d / %d"):format(tr.level, tr.xp, need))
				task.delay(0.8, function() if f.Parent then bar.set(tr.xp / need) if ups > 0 then Sfx.play("perfect") Sfx.play("good") end end end)
				enter(bar.frame)
			end
			local extra = {}
			if rw.levelUps and rw.levelUps > 0 then table.insert(extra, L("levelUp") .. " " .. rw.level) end
			if rw.seals and rw.seals > 0 then table.insert(extra, ("%s +%d"):format(L("seal"), rw.seals)) end
			if (rw.streak or 0) > 1 then table.insert(extra, two(("Sequência de %d! As criaturas estão mais bravas"):format(rw.streak), ("Streak of %d! Creatures are angrier"):format(rw.streak))) end
			if rw.drop then table.insert(extra, two("Carta: ", "Card: ") .. Text.pick(Cards.Species[rw.drop].name)) end
			if rw.prize then table.insert(extra, two(("1ª vitória do dia: +%d de ouro, +%d Selos"):format(rw.prize.gold, rw.prize.seals), ("First win today: +%d gold, +%d Seals"):format(rw.prize.gold, rw.prize.seals)))
			elseif r.daily then table.insert(extra, two("Memória do Dia: veja o placar na fogueira", "Memory of the Day: see the campfire board")) end
			if rw.oilLeft then table.insert(extra, if rw.oilLeft > 0 then two(("Óleo: mais %d luta(s)"):format(rw.oilLeft), ("Oil: %d fight(s) left"):format(rw.oilLeft)) else two("O óleo acabou", "The oil ran out")) end
			if #extra > 0 then enter(UI.label(f, table.concat(extra, "   "), { Size = UDim2.new(1, -24, 0, 36), Position = UDim2.fromOffset(12, 154), TextXAlignment = Enum.TextXAlignment.Center, TextSize = 14, TextWrapped = true, TextColor3 = T.accent, ZIndex = 51 })) end
		elseif not win then
			local def = r.bossId and Enemies.Bosses[r.bossId]
			local does: { [string]: boolean } = { special = state ~= nil and state.trapUseful == true }
			for _, combo in if def then def.combos else {} do for _, h in combo do if h.fake then does.fake = true end end end
			local bag = {}
			for _, t in TIPS do if not t[3] or does[t[3] ] then table.insert(bag, t) end end
			local tip = bag[math.random(1, #bag)]
			-- quanto faltou, o que a derrota deu e uma dica: perder precisa dar vontade de tentar de novo
			local en = state and state.enemy
			local left = if en then math.max(1, math.floor(en.hp / en.maxHp * 100 + 0.5)) else nil
			enter(UI.label(f, if left and left <= 60 then two(("Faltou só %d%% da vida dele."):format(left), ("Only %d%% of its health was left."):format(left)) else two("A fogueira ainda está acesa.", "The campfire is still burning."), { Size = UDim2.new(1, -24, 0, 24), Position = UDim2.fromOffset(12, 50), TextXAlignment = Enum.TextXAlignment.Center, TextSize = 16, ZIndex = 51 }))
			local y = 88
			if rw.grit then
				local pct = B.Combat.GritHP * rw.grit * 100 + 0.5
				local box = UI.frame(f, { Size = UDim2.new(1, -32, 0, 36), Position = UDim2.fromOffset(16, 78), BackgroundColor3 = Color3.fromRGB(24, 44, 36), ZIndex = 51 })
				UI.px(box, T.good)
				Icons.put(box, "heart", 20, UDim2.fromOffset(8, 8), 52)
				UI.label(box, two(("Garra: +%d%% de vida contra este Chefe"):format(pct), ("Grit: +%d%% health against this Boss"):format(pct)), { Size = UDim2.new(1, -38, 1, 0), Position = UDim2.fromOffset(34, 0), Font = T.fontBold, TextSize = 13, TextColor3 = T.good, ZIndex = 52 })
				enter(box)
				y = 118
			end
			enter(UI.label(f, two(tip[1], tip[2]), { Size = UDim2.new(1, -32, 0, 38), Position = UDim2.fromOffset(16, y), TextXAlignment = Enum.TextXAlignment.Center, TextSize = 14, TextWrapped = true, TextColor3 = T.parry, ZIndex = 51 }))
		end
		if r.retry then
			-- a vontade de tentar de novo é agora: um toque e a luta recomeça, sem andar até lá
			local again
			again = UI.button(f, two("Tentar de novo", "Try again"), function()
				if again:GetAttribute("Used") then return end
				again:SetAttribute("Used", true)
				Net.fire("BossRetry", true)
				task.delay(2.5, function() if active and battleId == mine and f.Parent then closeAll() end end) -- não deu (o grupo saiu, passou o tempo): volta ao mapa
			end, { Size = UDim2.fromOffset(168, 46), Position = UDim2.new(0, 14, 1, -56), ZIndex = 52, BackgroundColor3 = Color3.fromRGB(104, 78, 30) })
			UI.gold(again, true)
			UI.button(f, two("Voltar", "Leave"), function() closeAll() end, { Size = UDim2.fromOffset(108, 46), Position = UDim2.new(1, -122, 1, -56), ZIndex = 52 })
		else
			UI.gold(UI.button(f, L("continue"), function() closeAll() end, { Size = UDim2.fromOffset(180, 46), Position = UDim2.new(0.5, -90, 1, -56), ZIndex = 52, BackgroundColor3 = Color3.fromRGB(104, 78, 30) }), true)
		end
	end
	task.delay(1.3 + lag, function()
		if not active or battleId ~= mine then return end -- outra luta já começou: não abre o resultado velho por cima
		local got = r.rewards or {}
		if got.captured then revealCard(got.captured, got.sync, got.shiny, nil, summary)
		elseif got.drop and got.dropSync then revealCard(got.drop, got.dropSync, false, two("Recompensa do Chefe", "Boss reward"), summary)
		else summary() end
	end)
end

local function onStarted(info: any)
	Music.set(if info.enemy.isBoss then "boss" else "battle")
	if active then closeAll() end
	active = true
	lp:SetAttribute("Arena", true) -- só neste cliente: o Menu espera a tela de resultado fechar
	battleId = info.battleId
	mode = "wait"
	menu = "main"
	state = nil
	buildGui()
	setupScene(info.arena, info.enemy)
	Fx.less = settings().reducedFlash == true
	local HD = require(script.Parent.HD2D)
	for _, pl in Players:GetPlayers() do local rg = HD.rig(pl) if rg then rg.anim:setMirror(false) if pl == lp then rg.anim:warm({ "attack", "parry", "dodge", "cast" }) rg.anim:warm({ "hurt" }, true) end end end
	say("", T.text)
	Sfx.play("cue")
	pcall(function() StarterGui:SetCore("ResetButtonCallback", false) end)
	-- cartas das Vanguardas aparecem ao lado dos Treinadores quando o estado chega
	conns[#conns + 1] = RunService.RenderStepped:Connect(function(dt)
		if not active then return end
		local cam = workspace.CurrentCamera
		if view.baseCF then
			local off = Vector3.zero
			if shakeAmt > 0.01 then off = Vector3.new((math.random() - 0.5) * shakeAmt, (math.random() - 0.5) * shakeAmt, 0) shakeAmt *= math.exp(-9.75 * dt) end
			punchAmt = if punchAmt > 0.02 then punchAmt * math.exp(-9 * dt) else 0
			local goal = if os.clock() < (view.hotUntil or 0) then view.hot elseif defense or mode == "defense" then FOCUS.defense elseif mode == "qte" then FOCUS.qte else FOCUS.idle
			if settings().reducedShake then goal = FOCUS.idle:Lerp(goal, 0.3)
			elseif state and #state.others > 0 then goal = FOCUS.idle:Lerp(goal, 0.35) end -- em grupo a câmera mexe pouco: ninguém some da tela
			view.focus = (view.focus :: Vector3):Lerp(goal, 1 - math.exp(-(if goal == view.hot then 11 else 4.5) * dt))
			view.baseCF = arenaShot(view.focus)
			local shot = view.shot :: { cf: CFrame, k: number }? -- plano de cinema do Boss, que volta sozinho para o plano da luta
			cam.CFrame = (if shot then (view.baseCF :: CFrame):Lerp(shot.cf, shot.k) else view.baseCF :: CFrame) * CFrame.new(off)
			cam.FieldOfView = 52 - punchAmt
		end
		-- o inimigo avança durante o golpe
		if defense and view.enemyPart then
			local ms = (os.clock() - defense.start) * 1000
			local bot = if RunService:IsStudio() then lp:GetAttribute("DevBot") else nil
			if bot then
				for i, h in defense.hits do
					if not defense.botted then defense.botted = {} end
					if not defense.botted[i] and ms >= h.ImpactMs - 70 then
						defense.botted[i] = true
						local pBot = lp:GetAttribute("DevBotP") if pBot and math.random() > pBot then -- robô errou de propósito (perfil novato/médio)
						elseif bot == "parry" then judgeNow(if h.Telegraph == "SpecialTrap" then "Dodge" else "Parry", defense.start + (h.ImpactMs - 70) / 1000)
						elseif bot == "dodge" then judgeNow("Dodge", defense.start + (h.ImpactMs - 70) / 1000) end
					end
				end
			end
			local best = 0
			for i, h in defense.hits do
				-- avança em cada golpe do combo e recua depois dele (antes ficava parado na frente do 2º golpe em diante)
				best = math.max(best, if ms < h.ImpactMs then progressOf(h, ms) else math.clamp(1 - (ms - h.ImpactMs - 80) / 250, 0, 1))
				if ms >= h.CueMs and not defense.announced[i] then defense.announced[i] = true Sfx.play("cue") if view.enemyAn then view.enemyAn:flash(0.12) view.enemyAn:play("windup") end end
				if h.FakeAtMs and ms >= h.FakeAtMs and not defense.announced["f" .. i] then defense.announced["f" .. i] = true Sfx.play("fake") if view.enemyAn then view.enemyAn:play("windup") end end
				-- a finta recua: o aviso de verdade vem depois, com som e clarão
				if h.FakeAtMs and ms >= h.FakeAtMs + h.FakeLenMs and ms < h.CueMs and not defense.announced["r" .. i] then defense.announced["r" .. i] = true if view.enemyAn then view.enemyAn:play("idle") end end
				-- o bote começa antes para o quadro do golpe cair no instante do impacto; quem levou Parry não bate
				if ms >= h.ImpactMs - 140 and not defense.announced["a" .. i] then
					defense.announced["a" .. i] = true
					local r0 = defense.resolved[i]
					if view.enemyAn and r0 ~= "Parry" and r0 ~= "TrapSuccess" then
						view.enemyAn:play("attack")
						Fx.dust(Vector3.new((view.enemyPart :: BasePart).Position.X + (view.enemySize or 5) * 0.3, (view.center :: Vector3).Y + 1.9, (view.enemyHome :: Vector3).Z + 0.6), 1, if view.enemyBoss then 12 else 7)
					end
				end
				if ms >= h.ImpactMs and not defense.announced["i" .. i] then
					defense.announced["i" .. i] = true
					local res = defense.resolved[i]
					if res == nil or res == "TooEarly" or res == "Hit" then flashScreen(T.bad, 0.3) shake(1) Sfx.play("hit") say(L("hitTaken"), T.bad) end
				end
			end
			local home = view.enemyHome :: Vector3
			(view.enemyPart :: BasePart).Position = home + Vector3.new(-14 * best, 0, 0)
			if ms >= defense.duration - 200 then
				if #pattern.hits > 0 then endDefenseSend() end
				mode = "wait"
				if els.defense then els.defense.Visible = false end
			end
		elseif view.enemyPart then
			local ep = view.enemyPart :: BasePart
			ep.Position = ep.Position:Lerp(view.enemyHome :: Vector3, 1 - math.exp(-10 * dt)) -- volta andando, sem salto
		end
		-- quanto falta para escolher: em grupo sempre, sozinho só no fim
		local left = if view.turnEnds and state and (mode == "player" or mode == "qte") and not state.you.mainDone then math.max(0, math.ceil(view.turnEnds - os.clock())) else nil
		if left and left > (if #state.others > 0 then 20 else 10) then left = nil end
		if left ~= view.turnLeft and els.turn then
			view.turnLeft = left
			els.turn.Text = L("turn") .. " " .. state.turn .. (if left then "  ·  " .. left .. " s" else "")
			els.turn.TextColor3 = if left and left <= 5 then T.bad else view.turnColor
			if left and left <= 3 and left > 0 then Sfx.play("cue", 0, 1.5) end
		end
		if qte then
			local ms = (os.clock() - qte.start) * 1000
			if RunService:IsStudio() and lp:GetAttribute("DevBotQTE") and not qte.sent and ms >= qte.target then qteSend(qte.target) end
			els.qteMark.Position = UDim2.new(math.clamp(ms / qte.duration, 0, 1), -3, -0.2, 0)
			if ms > qte.duration then qteSend(qte.duration + 1) end
		end
	end)
	-- entradas
	conns[#conns + 1] = Input.onPressed("Parry", function(t) if mode == "defense" then judgeNow("Parry", t) elseif mode == "qte" and qte then qteSend((t - qte.start) * 1000) end end)
	conns[#conns + 1] = Input.onPressed("Dodge", function(t) if mode == "defense" then judgeNow("Dodge", t) end end)
	conns[#conns + 1] = Input.onPressed("Trap", function(t) if mode == "defense" then judgeNow("TrapTrigger", t) end end)
	conns[#conns + 1] = Input.onPressed("Confirm", function(t) if mode == "qte" and qte then qteSend((t - qte.start) * 1000) end end)
	conns[#conns + 1] = Input.onPressed("Attack", function() if mode == "player" and state and not state.you.mainDone then fire("Basic") end end)
	conns[#conns + 1] = Input.onPressed("Aim", function() if mode == "player" and state and not state.you.mainDone then fire("Aim") end end)
	conns[#conns + 1] = Input.onPressed("Cancel", function() if mode == "player" and menu ~= "main" then menu = "main" C.refresh() end end)
	conns[#conns + 1] = Input.onPressed("Tactic", function() if mode == "player" then menu = if menu == "tactic" then "main" else "tactic" C.refresh() end end)
end

function C.isActive(): boolean return active end
-- leva a câmera do plano da luta (0) ao plano de cinema (1), ou de volta
dolly = function(shot: any, to: number, secs: number)
	view.shot = shot
	local from, t0 = shot.k, os.clock()
	task.spawn(function()
		while view.shot == shot do
			local a = math.clamp((os.clock() - t0) / secs, 0, 1)
			shot.k = from + (to - from) * (a * a * (3 - 2 * a))
			if a >= 1 then break end
			RunService.RenderStepped:Wait()
		end
		if view.shot == shot and to == 0 then view.shot = nil end
	end)
end
function C.thump(n: number) if active then shake(n) punch(n * 2) end end
-- apresentação do Boss: some o HUD, a câmera começa no rosto dele e volta devagar
function C.cinema(on: boolean)
	if not active then return end
	if gui then gui.Enabled = not on end
	if on and view.enemyPart then
		local p = (enemySparkPos() or Vector3.zero) + Vector3.new(0, -0.5, 0)
		-- longe o bastante para o Chefe inteiro caber entre as faixas pretas
		local size = view.enemySize or 6
		local far, near = math.max(17, size * 2.35), math.max(14, size * 1.95)
		p -= Vector3.new(0, size * 0.1, 0)
		local shot = { cf = CFrame.lookAt(p + Vector3.new(-6, -1.5, far), p), k = 1 }
		view.shot = shot
		local t0 = os.clock()
		-- a câmera chega perto bem devagar enquanto a legenda passa
		task.spawn(function()
			while view.shot == shot and shot.k >= 1 and os.clock() - t0 < 9 do
				local a = (os.clock() - t0) / 9
				shot.cf = CFrame.lookAt(p + Vector3.new(-6 + 4 * a, -1.5 + a, far + (near - far) * a), p)
				RunService.RenderStepped:Wait()
			end
		end)
		if view.enemyAn then view.enemyAn:play("appear") end
		Sfx.play("break_", 0.05, 0.7) shake(1.5)
	elseif view.shot then
		dolly(view.shot, 0, 0.8)
	end
end
function C.start()
	Input.init()
	Net.on("CombatStarted", onStarted)
	Net.on("CombatStateUpdated", onState)
	Net.on("CombatEnemyPatternSeed", onSeed)
	Net.on("CombatQTESeed", onQTE)
	Net.on("CombatJuiceFeedback", onFx)
	Net.on("CombatEnded", onEnded)
	Net.on("CombatDefenseResult", function() end)
end
return C
