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
local Net = require(RS.Shared.NetClient)
local J = require(RS.Shared.Logic.DefenseJudge)
local Cards = require(RS.Shared.Configs.Cards)
local Text = require(RS.Shared.Configs.Text)
local Data = require(script.Parent.DataController)
local T = UI.T
local lp = Players.LocalPlayer
local C = {}

local active = false
local state: any = nil
local battleId = ""
local gui: ScreenGui? = nil
local els: { [string]: any } = {}
local view: { [string]: any } = {}
local mode = "wait" -- wait | player | defense | qte | result
local menu = "main"
local savedCam: { type: Enum.CameraType, subject: Instance?, fov: number }? = nil
local conns: { RBXScriptConnection } = {}
local hitstopUntil = 0
local pattern: any = nil
local defense: any = nil
local qte: any = nil
local shakeAmt = 0
local overdriveShown = false
local bound: { InputBinding } = {}

local function elColor(el: string?): Color3 return (el and Cards.Elements[el]) or T.dim end
local function L(k: string): string return Text.get(k) end
local function settings(): any return Data.settings() end
local function fire(action: string, extra: { [string]: any }?)
	local d: { [string]: any } = { battleId = battleId, action = action }
	if extra then for k, v in extra do d[k] = v end end
	Net.fire("CombatAction", d)
end

-- ===== Cena =====
local function clearView()
	for _, v in view do
		if typeof(v) == "table" and v.destroy then v:destroy() elseif typeof(v) == "Instance" then v:Destroy() end
	end
	view = {}
end
local function popup(worldPos: Vector3, text: string, color: Color3, big: boolean?)
	local p = Instance.new("Part")
	p.Anchored = true p.CanCollide = false p.Transparency = 1 p.Size = Vector3.one p.Position = worldPos
	p.Parent = workspace
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(160, 50) bb.AlwaysOnTop = true bb.StudsOffset = Vector3.new(0, 1, 0) bb.Adornee = p bb.Parent = p
	local l = UI.label(bb, text, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = color, Font = T.fontBold, TextSize = if big then 34 else 26, TextStrokeTransparency = 0.2, TextScaled = false })
	TweenService:Create(p, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = worldPos + Vector3.new(0, 5, 0) }):Play()
	TweenService:Create(l, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(0.95, function() p:Destroy() end)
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
local function cardView(userId: number, species: string, pos: Vector3)
	local old = view["cardAn_" .. userId]
	if old then old:destroy() end
	local oldPart = view["card_" .. userId]
	if oldPart then oldPart:Destroy() end
	local part = Instance.new("Part")
	part.Anchored = true part.CanCollide = false part.Transparency = 1 part.Size = Vector3.one part.Position = pos
	part.Parent = workspace
	local bb, an = Animator.billboard(part, { kind = "creature", species = species }, 4.4, 0)
	bb.Parent = part
	view["card_" .. userId] = part
	view["cardAn_" .. userId] = an
end

-- A carta do jogador reage ao Parry: avança contra o inimigo e volta, com um brilho (Régua: "reação da carta")
local function cardPush(userId: number)
	local part = view["card_" .. userId] :: Part?
	if not part or not part.Parent then return end
	local home = part.Position
	local TS = game:GetService("TweenService")
	local fwd = TS:Create(part, TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = home + Vector3.new(2.2, 0.5, 0) })
	local back = TS:Create(part, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = home })
	fwd:Play()
	local an = view["cardAn_" .. userId]
	if an then an:flash(0.12) end
	fwd.Completed:Once(function() if part.Parent then back:Play() end end)
end

local function setupScene(info: any, enemyInfo: any)
	clearView()
	local cam = workspace.CurrentCamera
	if not savedCam then savedCam = { type = cam.CameraType, subject = cam.CameraSubject, fov = cam.FieldOfView } end
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 52
	local c = info.center :: Vector3
	view.baseCF = CFrame.lookAt(c + Vector3.new(0, 9.5, 31), c + Vector3.new(0, 5, 0))
	cam.CFrame = view.baseCF
	view.center = c
	-- inimigo
	local part = Instance.new("Part")
	part.Anchored = true part.CanCollide = false part.Transparency = 1 part.Size = Vector3.one
	part.Position = info.enemyPos
	part.Parent = workspace
	view.enemyHome = info.enemyPos
	view.enemyPart = part
	local size = if enemyInfo.isBoss then enemyInfo.scale * 5.6 else enemyInfo.scale * 2.5
	local bb, an = Animator.billboard(part, { kind = "creature", species = enemyInfo.species }, size, size * 0.28)
	bb.Parent = part
	an:setMirror(true)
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
	els.enemyName = UI.label(top, "", { Size = UDim2.new(1, -12, 0, 20), Position = UDim2.fromOffset(8, 3), Font = T.fontBold, TextSize = 17 })
	els.enemyTag = UI.label(top, "", { Size = UDim2.new(1, -12, 0, 16), Position = UDim2.fromOffset(8, 3), TextXAlignment = Enum.TextXAlignment.Right, TextSize = 12, TextColor3 = T.dim })
	els.hpE = UI.bar(top, T.bad, { Position = UDim2.fromOffset(8, 28), Size = UDim2.new(1, -16, 0, 14) })
	els.postE = UI.bar(top, T.break_, { Position = UDim2.fromOffset(8, 46), Size = UDim2.new(1, -16, 0, 12) })
	els.shield = UI.label(top, "", { Size = UDim2.fromOffset(100, 12), Position = UDim2.new(0, 8, 1, -2), TextSize = 11, TextColor3 = Color3.fromRGB(160, 200, 255) })
	-- topo esquerdo: turno e estilo
	local tl = UI.panel(root, { Size = UDim2.fromOffset(112, 54), Position = UDim2.fromOffset(6, 6), BackgroundTransparency = 0.12 })
	els.turn = UI.label(tl, "", { Size = UDim2.new(1, -8, 0, 18), Position = UDim2.fromOffset(6, 2), TextSize = 13 })
	els.rank = UI.label(tl, "D", { Size = UDim2.fromOffset(40, 32), Position = UDim2.fromOffset(6, 18), Font = T.fontBold, TextSize = 28, TextXAlignment = Enum.TextXAlignment.Center })
	els.rankLabel = UI.label(tl, L("rank"), { Size = UDim2.fromOffset(60, 14), Position = UDim2.fromOffset(48, 22), TextSize = 11, TextColor3 = T.dim })
	els.rankBar = UI.bar(tl, T.accent, { Position = UDim2.fromOffset(48, 38), Size = UDim2.fromOffset(56, 8) })
	-- topo direito: grupo
	els.party = UI.frame(root, { Size = UDim2.fromOffset(160, 96), Position = UDim2.new(1, -166, 0, 6), BackgroundTransparency = 1 })
	UI.new("UIListLayout", els.party, { Padding = UDim.new(0, 3) })
	-- base esquerda: o jogador
	local bl = UI.panel(root, { Size = UDim2.fromOffset(250, 104), Position = UDim2.new(0, 6, 1, -110), BackgroundTransparency = 0.1 })
	els.you = bl
	els.hpY = UI.bar(bl, T.good, { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 16) })
	els.pips = UI.frame(bl, { Size = UDim2.new(1, -16, 0, 14), Position = UDim2.fromOffset(8, 30), BackgroundTransparency = 1 })
	UI.new("UIListLayout", els.pips, { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 3) })
	els.pipList = {}
	for i = 1, 9 do
		local pip = UI.frame(els.pips, { Size = UDim2.fromOffset(22, 14), BackgroundColor3 = Color3.fromRGB(40, 36, 60) })
		UI.corner(pip, 4)
		els.pipList[i] = pip
	end
	els.od = UI.bar(bl, T.accent, { Position = UDim2.fromOffset(8, 50), Size = UDim2.new(1, -16, 0, 11) })
	els.cardName = UI.label(bl, "", { Size = UDim2.new(1, -16, 0, 16), Position = UDim2.fromOffset(8, 64), TextSize = 12 })
	els.hpC = UI.bar(bl, Color3.fromRGB(120, 190, 255), { Position = UDim2.fromOffset(8, 82), Size = UDim2.new(1, -16, 0, 10) })
	-- mensagem central
	els.banner = UI.label(root, "", { Size = UDim2.new(1, 0, 0, 44), Position = UDim2.new(0, 0, 0.17, 0), TextXAlignment = Enum.TextXAlignment.Center, Font = T.fontBold, TextSize = 30, TextStrokeTransparency = 0.3, ZIndex = 5 })
	els.hint = UI.label(root, "", { Size = UDim2.new(1, 0, 0, 20), Position = UDim2.new(0, 0, 0.17, 42), TextXAlignment = Enum.TextXAlignment.Center, TextSize = 14, TextColor3 = T.dim, ZIndex = 5 })
	-- ações (base direita)
	els.actions = UI.frame(root, { Size = UDim2.fromOffset(290, 164), Position = UDim2.new(1, -296, 1, -170), BackgroundTransparency = 1 })
	local function ab(name: string, key: string, x: number, y: number, w: number, h: number, color: Color3, cb: () -> ())
		local b = UI.button(els.actions, L(name), cb, { Size = UDim2.fromOffset(w, h), Position = UDim2.fromOffset(x, y), BackgroundColor3 = color, TextSize = 17 })
		els["b_" .. name] = b
		return b
	end
	ab("attack", "Q", 0, 0, 140, 52, Color3.fromRGB(110, 50, 60), function() fire("Basic") end)
	ab("cards", "", 148, 0, 140, 52, Color3.fromRGB(60, 70, 120), function() menu = "cards" C.refresh() end)
	ab("aim", "R", 0, 58, 140, 52, Color3.fromRGB(60, 100, 90), function() fire("Aim") end)
	ab("tactic", "T", 148, 58, 140, 52, Color3.fromRGB(90, 70, 120), function() menu = "tactic" C.refresh() end)
	local small = { { "flask", "Flask", 0 }, { "seal", "Seal", 98 }, { "overdrive", "Overdrive", 196 } }
	for _, s in small do
		local b = UI.button(els.actions, L(s[1]), function() fire(s[2] :: string) end, { Size = UDim2.fromOffset(92, 46), Position = UDim2.fromOffset(s[3] :: number, 116), TextSize = 13 })
		els["b_" .. s[1]] = b
	end
	-- defesa
	els.defense = UI.frame(root, { Size = UDim2.fromOffset(380, 100), Position = UDim2.new(0.5, -190, 1, -108), BackgroundTransparency = 1, Visible = false })
	els.parryBtn = UI.button(els.defense, L("parry"), nil, { Size = UDim2.fromOffset(180, 80), Position = UDim2.fromOffset(0, 10), BackgroundColor3 = Color3.fromRGB(26, 90, 120), TextSize = 28 })
	els.dodgeBtn = UI.button(els.defense, L("dodge"), nil, { Size = UDim2.fromOffset(180, 80), Position = UDim2.fromOffset(200, 10), BackgroundColor3 = Color3.fromRGB(110, 90, 30), TextSize = 28 })
	els.trapBtn = UI.button(els.defense, L("trap"), nil, { Size = UDim2.fromOffset(100, 44), Position = UDim2.fromOffset(140, -50), BackgroundColor3 = Color3.fromRGB(90, 50, 130), TextSize = 14, Visible = false })
	bound[#bound + 1] = Input.bindButton("Parry", els.parryBtn)
	bound[#bound + 1] = Input.bindButton("Dodge", els.dodgeBtn)
	bound[#bound + 1] = Input.bindButton("Trap", els.trapBtn)
	-- QTE
	els.qte = UI.panel(root, { Size = UDim2.fromOffset(420, 70), Position = UDim2.new(0.5, -210, 0.5, -10), Visible = false, ZIndex = 8 })
	els.qteTrack = UI.frame(els.qte, { Size = UDim2.new(1, -24, 0, 22), Position = UDim2.fromOffset(12, 28), BackgroundColor3 = Color3.fromRGB(14, 12, 22), ZIndex = 9 })
	UI.corner(els.qteTrack, 6)
	els.qteZone = UI.frame(els.qteTrack, { Size = UDim2.fromScale(0.1, 1), BackgroundColor3 = T.good, BackgroundTransparency = 0.25, ZIndex = 10 })
	els.qteMark = UI.frame(els.qteTrack, { Size = UDim2.new(0, 6, 1.4, 0), Position = UDim2.new(0, 0, -0.2, 0), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 11 })
	els.qteLabel = UI.label(els.qte, L("nowQTE"), { Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 4), TextXAlignment = Enum.TextXAlignment.Center, Font = T.fontBold, TextSize = 16, ZIndex = 9 })
	els.qteBtn = UI.button(root, L("nowQTE"), nil, { Size = UDim2.fromOffset(180, 64), Position = UDim2.new(0.5, -90, 1, -100), BackgroundColor3 = Color3.fromRGB(30, 110, 70), TextSize = 26, Visible = false, ZIndex = 8 })
	bound[#bound + 1] = Input.bindButton("Confirm", els.qteBtn)
	-- submenu
	els.sub = UI.panel(root, { Size = UDim2.fromOffset(250, 10), AutomaticSize = Enum.AutomaticSize.Y, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(1, -552, 1, -8), Visible = false, ZIndex = 6 })
	UI.new("UIListLayout", els.sub, { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder })
	UI.new("UIPadding", els.sub, { PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5), PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5) })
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
	local l = UI.label(gui :: ScreenGui, text, { Size = UDim2.new(1, 0, 0, 52), Position = UDim2.new(0, 0, 0.17, 66), TextXAlignment = Enum.TextXAlignment.Center, Font = T.fontBold, TextSize = 46, TextColor3 = color, TextStrokeTransparency = 0, ZIndex = 32 })
	calloutLbl = l
	local sc = Instance.new("UIScale") sc.Scale = 1.5 sc.Parent = l
	TweenService:Create(sc, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(secs, function()
		if calloutLbl ~= l then return end
		if not l.Parent then calloutLbl = nil return end
		local tw = TweenService:Create(l, TweenInfo.new(0.3), { TextTransparency = 1, TextStrokeTransparency = 1 })
		tw:Play()
		tw.Completed:Wait()
		if calloutLbl == l then calloutLbl = nil end
		l:Destroy()
	end)
end

-- ===== Render =====
function C.refresh()
	if not active or not state or not gui then return end
	local s = state
	local e, y = s.enemy, s.you
	els.enemyName.Text = Text.pick(e.name)
	els.enemyTag.Text = (if e.isBoss then L("boss") else (if e.elite then L("elite") .. " " .. L(e.elite) else "")) .. "  Nv " .. e.level
	els.hpE.set(e.hp / e.maxHp) els.hpE.text(("%d / %d"):format(e.hp, e.maxHp))
	-- quebrado: barra cheia dourada com texto escuro (antes ficava vazia e preta, parecia "sem postura")
	els.postE.set(if e.broken then 1 else e.posture / e.maxPosture) els.postE.text(if e.broken then L("broken") else (L("posture") .. " " .. e.posture))
	els.postE.fill.BackgroundColor3 = if e.broken then T.accent else T.break_
	local postLab = els.postE.frame:FindFirstChildOfClass("TextLabel")
	if postLab then postLab.TextColor3 = if e.broken then T.bg else T.text end
	els.shield.Text = if e.shield and e.shield > 0 then ("Escudo %d"):format(e.shield) else ""
	els.turn.Text = L("turn") .. " " .. s.turn
	els.rank.Text = s.style.rank
	els.rank.TextColor3 = ({ T.dim, T.text, T.good, T.parry, T.accent, T.trap })[s.style.idx] or T.text
	els.rankBar.set((s.style.pts % 40) / 40)
	Music.setLife(y.hp / y.maxHp) els.hpY.set(y.hp / y.maxHp) els.hpY.text(("%d / %d"):format(y.hp, y.maxHp))
	for i, pip in els.pipList do pip.BackgroundColor3 = if i <= y.ap then T.accent else Color3.fromRGB(40, 36, 60) end
	els.od.set(y.overdrive / y.overdriveMax) els.od.text("Overdrive")
	local front
	for _, c in y.deck do if c.front then front = c end end
	if front then
		els.cardName.Text = Text.pick(Cards.Species[front.species].name) .. (if y.trap then "  [armadilha]" else "")
		els.hpC.set(front.hp / front.maxHp)
	else els.cardName.Text = "-" els.hpC.set(0) end
	-- grupo
	for _, c in els.party:GetChildren() do if c:IsA("Frame") then c:Destroy() end end
	for _, o in s.others do
		local f = UI.panel(els.party, { Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 0.2 })
		UI.label(f, o.name .. (if o.downed then "  (" .. L("down") .. ")" elseif o.acted then "  ok" else ""), { Size = UDim2.new(1, -6, 0, 13), Position = UDim2.fromOffset(4, 1), TextSize = 11 })
		local hb = UI.bar(f, if o.downed then T.dim else T.good, { Position = UDim2.fromOffset(4, 16), Size = UDim2.new(1, -8, 0, 7) })
		hb.set(o.hp / o.maxHp)
	end
	-- botões conforme o modo
	local canAct = mode == "player" and not y.mainDone and not y.downed and not y.qte
	els.actions.Visible = (mode == "player" or mode == "wait") and menu ~= "none"
	local function dis(b: TextButton, off: boolean) b.Active = not off b.AutoButtonColor = not off b.TextTransparency = if off then 0.6 else 0 b.BackgroundTransparency = if off then 0.5 else 0 end
	dis(els.b_attack, not canAct) dis(els.b_cards, not canAct) dis(els.b_tactic, not canAct)
	dis(els.b_aim, not canAct or y.ap < 1 or y.aimShots >= y.aimMax)
	dis(els.b_flask, not canAct or y.flaskUsed or y.flask <= 0 or y.hp >= y.maxHp)
	els.b_flask.Text = L("flask") .. " " .. y.flask
	dis(els.b_seal, not canAct or e.isBoss or y.seals <= 0)
	els.b_seal.Text = if e.isBoss then "-" else (L("seal") .. " " .. math.floor(s.captureChance * 100 + 0.5) .. "% (" .. y.seals .. ")")
	dis(els.b_overdrive, not canAct or y.overdrive < y.overdriveMax)
	els.b_overdrive.BackgroundColor3 = if y.overdrive >= y.overdriveMax then T.accent else T.panel2
	-- submenu
	for _, c in els.sub:GetChildren() do if c:IsA("TextButton") then c:Destroy() end end
	els.sub.Visible = false
	if canAct and menu == "cards" then
		els.sub.Visible = true
		for _, t in y.techs do
			local label = ("%s   %d AP   %s"):format(Text.pick(t.name), t.ap, if t.power > 0 then "⚔" .. t.power else "")
			local b = UI.button(els.sub, label, function() menu = "main" fire("Tech", { idx = t.idx }) end, { Size = UDim2.new(1, 0, 0, 44), TextSize = 14 })
			b.BackgroundColor3 = if t.ap <= y.ap then Color3.fromRGB(46, 60, 100) else T.panel2
			b.Active = t.ap <= y.ap
			b.TextTransparency = if t.ap <= y.ap then 0 else 0.6
		end
		UI.button(els.sub, L("back"), function() menu = "main" C.refresh() end, { Size = UDim2.new(1, 0, 0, 44), TextSize = 13 })
	elseif canAct and menu == "tactic" then
		els.sub.Visible = true
		for i, c in y.deck do
			if not c.front and not c.fallen then
				UI.button(els.sub, L("swap") .. " " .. Text.pick(Cards.Species[c.species].name), function() menu = "main" fire("Swap", { idx = i }) end, { Size = UDim2.new(1, 0, 0, 44), TextSize = 13 })
			end
			if Cards.Species[c.species].trap and not c.fallen then
				UI.button(els.sub, L("armTrap") .. ": " .. Text.pick(Cards.Species[c.species].name), function() menu = "main" fire("Trap", { idx = i }) end, { Size = UDim2.new(1, 0, 0, 44), TextSize = 13 })
			end
		end
		for _, o in s.others do
			if o.downed then UI.button(els.sub, L("revive") .. " " .. o.name, function() menu = "main" fire("Revive", { target = o.userId }) end, { Size = UDim2.new(1, 0, 0, 44), TextSize = 13 }) end
		end
		UI.button(els.sub, L("wait"), function() menu = "main" fire("Wait") end, { Size = UDim2.new(1, 0, 0, 44), TextSize = 13 })
		UI.button(els.sub, L("back"), function() menu = "main" C.refresh() end, { Size = UDim2.new(1, 0, 0, 44), TextSize = 13 })
	end
	if els.sub.Visible then els.sub.Size = UDim2.fromOffset(250, 10) end -- a altura vem do AutomaticSize
	-- celular estreito: enquanto o submenu está aberto, o painel do jogador sai da frente (volta ao fechar)
	els.you.Visible = not (els.sub.Visible and workspace.CurrentCamera.ViewportSize.X < 760)
	els.trapBtn.Visible = y.trap and mode == "defense"
	if mode == "player" then
		if y.mainDone then say(L("waiting"), T.dim) elseif y.downed then say(L("down"), T.bad) else say(L("yourTurn"), T.text) end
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
	menu = "none"
	defense = { nonce = seed.nonce, turn = seed.turn, presses = {}, hits = seed.hits, start = os.clock(), windows = seed.windows, resolved = {}, duration = seed.durationMs, announced = {} }
	pattern = seed
	C.refresh()
	els.defense.Visible = true
	els.sub.Visible = false
	els.actions.Visible = false
	els.trapBtn.Visible = seed.canTrap
	say(L("defend"), T.bad, ("%s: %s   %s: %s"):format(L("parry"), Input.keyLabel("Parry"), L("dodge"), Input.keyLabel("Dodge")))
	if odStrip then local s = secsToFirstCue() if s then task.delay(math.max(0, s - 0.1), odOut) end end
end

local function judgeNow(action: string, t: number)
	local d = defense
	if not d then return end
	local ms = (t - d.start) * 1000
	table.insert(d.presses, { AtMs = ms, Action = action })
	-- resultado imediato contra o golpe aberto
	for i, h in d.hits do
		if not d.resolved[i] and ms <= h.ImpactMs + d.windows.LateGraceMs then
			local r = J.judgePress({ ImpactMs = h.ImpactMs, Telegraph = h.Telegraph }, { AtMs = ms, Action = action :: any }, d.windows :: any, true)
			if r == "TooEarly" then
				d.windows.tries = (d.windows.tries or 0) + 1
				if (d.windows.tries or 0) >= d.windows.TriesPerHit then d.resolved[i] = "TooEarly" d.windows.tries = 0 Sfx.play("fake") end
				return
			end
			d.resolved[i] = r
			if r == "Parry" then Sfx.play("parry") flashScreen(T.parry, 0.45) sparks(T.parry) hitstop(70) shake(0.7) cardPush(lp.UserId) if view.enemyAn then view.enemyAn:flash(0.15) view.enemyAn:play("hurt") end say("PARRY! +1 AP", T.parry)
			elseif r == "PerfectDodge" then Sfx.play("dodge") Sfx.play("perfect") flashScreen(T.dodge, 0.25) say(L("perfect"), T.dodge)
			elseif r == "Dodge" then Sfx.play("dodge") say("Esquiva", T.dodge)
			elseif r == "TrapSuccess" then Sfx.play("break_") flashScreen(T.trap, 0.5) hitstop(90) say("ARMADILHA!", T.trap)
			else Sfx.play("fake") end
			return
		end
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
	if ok then Sfx.play("perfect") flashScreen(T.good, 0.3) say("PERFEITO!", T.good) else Sfx.play("fake") say("...", T.dim) end
	els.qte.Visible = false
	els.qteBtn.Visible = false
	task.delay(0.15, function() qte = nil end)
	mode = "wait"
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
local function onFx(ev: any)
	if not active then return end
	local ty = ev.type
	local enemyPos = (view.enemyHome or Vector3.zero) + Vector3.new(0, 5, 0)
	if ty == "damage" then
		if ev.target == "enemy" then
			if ev.blocked then popup(enemyPos, L("blocked"), T.dim) Sfx.play("fake")
			elseif ev.amount > 0 then
				local col = if ev.advantage then T.accent else T.text
				popup(enemyPos + Vector3.new(math.random(-2, 2), 0, 0), tostring(ev.amount), col, ev.qte or ev.kind == "counter")
				Sfx.play("hit", 0.08)
				if view.enemyAn then view.enemyAn:flash(0.18) view.enemyAn:play("hurt") end
				hitstop(if ev.kind == "counter" then 90 elseif ev.kind == "tech" then 60 else 45)
				shake(if ev.kind == "counter" then 1.2 else 0.5)
			end
		else
			popup(worldPosOfUser(ev.target), "-" .. ev.amount, T.bad)
			local r = userRig(ev.target)
			if r then r.anim:play("hurt") r.anim:flash(0.2) end
			Sfx.play("hit", 0.05)
			if ev.target == lp.UserId then flashScreen(T.bad, 0.35) shake(1.1) hitstop(60) end
		end
	elseif ty == "heal" then popup(worldPosOfUser(ev.target), "+" .. ev.amount, T.good) Sfx.play("good")
	elseif ty == "break" then
		callout(L("broken"), T.accent, 1.8) Sfx.play("break_") flashScreen(Color3.new(1, 1, 1), 0.7) sparks(Color3.fromRGB(255, 230, 120), 24, enemySparkPos()) hitstop(140) shake(2)
		if view.enemyAn then view.enemyAn:flash(0.4) end
	elseif ty == "breakEnd" then say("", T.text)
	elseif ty == "enemyStunned" then if not calloutLbl then callout(L("stunned"), T.accent, 1.4) end Sfx.play("good")
	elseif ty == "attack" then
		local r = userRig(ev.userId)
		if r then r.anim:play("attack") end
		local ca = view["cardAn_" .. ev.userId]
		if ca then ca:play("attack") end
		if ev.kind == "tech" and ev.name then popup(worldPosOfUser(ev.userId) + Vector3.new(0, 3, 0), Text.pick(ev.name), T.parry) end
		Sfx.play("dodge", 0.1)
	elseif ty == "aim" then local r = userRig(ev.userId) if r then r.anim:play("attack") end
	elseif ty == "reaction" then say(L("reaction"), T.accent) popup(enemyPos + Vector3.new(0, 3, 0), L("reaction"), T.accent, true) Sfx.play("perfect") flashScreen(T.accent, 0.35)
	elseif ty == "counter" then say(if ev.group then L("groupCounter") else L("counter"), T.parry) Sfx.play("break_") flashScreen(T.parry, 0.5)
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
	elseif ty == "seal" then Sfx.play("seal") popup(enemyPos, math.floor(ev.chance * 100 + 0.5) .. "%", T.accent, true)
	elseif ty == "swap" then
		local info = state
		local r = userRig(ev.userId)
		if r and view.arenaSpots then
			local idx = 1
			cardView(ev.userId, ev.species, r.root.Position + Vector3.new(5, -0.4, 0))
		end
		
	elseif ty == "cardFell" then Sfx.play("bad") popup(worldPosOfUser(ev.target), "💤", T.dim)
	elseif ty == "down" then Sfx.play("bad") say(L("down"), T.bad) local r = userRig(ev.target) if r then r.anim:play("hurt") end
	elseif ty == "revive" then Sfx.play("good") popup(worldPosOfUser(ev.target), L("revive") .. "!", T.good)
	elseif ty == "lastBreath" then say(L("lastBreath"), T.accent)
	elseif ty == "shield" then if ev.broken then say(L("shieldBroken"), T.accent) Sfx.play("break_") end
	elseif ty == "trapArmed" then popup(worldPosOfUser(ev.userId), "!", T.trap)
	elseif ty == "buff" then popup(worldPosOfUser(ev.userId), "+ATK", T.accent) Sfx.play("good")
	end
end

local function onState(s: any)
	if not active or s.id ~= battleId then return end
	state = s
	if RunService:IsStudio() then
		lp:SetAttribute("DbgState", game:GetService("HttpService"):JSONEncode({ turn = s.turn, phase = s.phase, eHp = s.enemy.hp, eMax = s.enemy.maxHp, post = s.enemy.posture, broken = s.enemy.broken, ap = s.you.ap, hp = s.you.hp, od = s.you.overdrive, rank = s.style.rank, shield = s.enemy.shield, mainDone = s.you.mainDone, downed = s.you.downed, flask = s.you.flask }))
	end
	if s.phase == "player" and mode ~= "qte" then
		mode = "player"
		if els.defense then els.defense.Visible = false end
		if menu == "none" then menu = "main" end
	elseif s.phase == "enemy" then
		-- a defesa começa pelo Seed; o estado só atualiza as barras
	elseif s.phase == "resolve" then end
	C.refresh()
end

-- ===== Fim =====
local function closeAll()
	for _, c in conns do c:Disconnect() end
	table.clear(conns)
	active = false
	mode = "wait"
	destroyGui()
	clearView()
	local cam = workspace.CurrentCamera
	if savedCam then
		cam.CameraType = savedCam.type
		cam.FieldOfView = savedCam.fov
		local ch = lp.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if hum then cam.CameraSubject = hum end
		savedCam = nil
	end
	Animator.paused = false
end

local function revealCard(info: any, done: () -> ())
	local sp = Cards.Species[info.captured]
	local f = UI.frame(gui :: ScreenGui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(8, 6, 14), BackgroundTransparency = 0.15, ZIndex = 60 })
	local holder = UI.frame(f, { Size = UDim2.fromOffset(150, 150), Position = UDim2.new(0.5, -75, 0.5, -130), BackgroundTransparency = 1, ZIndex = 61 })
	local an = Animator.new(holder, { kind = "creature", species = info.captured, shiny = info.shiny }):track()
	holder.Size = UDim2.fromOffset(20, 20) holder.Position = UDim2.new(0.5, -10, 0.5, -60)
	UI.tween(holder, 0.5, { Size = UDim2.fromOffset(150, 150), Position = UDim2.new(0.5, -75, 0.5, -130) }, Enum.EasingStyle.Back)
	local name = UI.label(f, Text.pick(sp.name), { Size = UDim2.new(1, 0, 0, 34), Position = UDim2.new(0, 0, 0.5, 28), TextXAlignment = Enum.TextXAlignment.Center, Font = T.fontBold, TextSize = 28, TextColor3 = elColor(sp.element), ZIndex = 61 })
	local syncL = UI.label(f, L("sync") .. " 0%", { Size = UDim2.new(1, 0, 0, 44), Position = UDim2.new(0, 0, 0.5, 62), TextXAlignment = Enum.TextXAlignment.Center, Font = T.fontBold, TextSize = 36, ZIndex = 61 })
	local tierL = UI.label(f, "", { Size = UDim2.new(1, 0, 0, 22), Position = UDim2.new(0, 0, 0.5, 106), TextXAlignment = Enum.TextXAlignment.Center, TextSize = 16, TextColor3 = T.dim, ZIndex = 61 })
	Sfx.play("reveal")
	task.spawn(function()
		local target = info.sync
		for v = 0, target, math.max(1, math.floor(target / 40)) do syncL.Text = L("sync") .. " " .. v .. "%" Sfx.play("click", 0.2, 0.3) task.wait(0.03) end
		syncL.Text = L("sync") .. " " .. target .. "%"
		local col = if target >= 100 then Color3.fromRGB(255, 215, 90) elseif target >= 95 then T.trap elseif target >= 85 then T.parry elseif target >= 70 then T.good else T.text
		syncL.TextColor3 = col
		tierL.Text = (if info.shiny then L("shiny") .. "  " else "") .. ({ [1] = "Raiz", [2] = "Ramo A", [3] = "Ramo B", [4] = "Ápice", [5] = "Ápice Dourado" })[(target >= 100 and 5) or (target >= 95 and 4) or (target >= 85 and 3) or (target >= 70 and 2) or 1]
		if target >= 85 then Sfx.play("good") flashScreen(col, 0.4) end
		local b = UI.button(f, L("continue"), function() f:Destroy() done() end, { Size = UDim2.fromOffset(160, 44), Position = UDim2.new(0.5, -80, 1, -70), ZIndex = 62 })
	end)
end

local function onEnded(r: any)
	if not active or r.battleId ~= battleId then return end
	mode = "result"
	if els.defense then els.defense.Visible = false end
	if els.actions then els.actions.Visible = false end
	if els.sub then els.sub.Visible = false end
	if els.qte then els.qte.Visible = false end
	if els.qteBtn then els.qteBtn.Visible = false end
	local win = r.win
	Music.setLife(1)
	Music.set(if win then "victory" else "world")
	if win then Sfx.play("good") else Sfx.play("bad") end
	local function summary()
		local f = UI.panel(gui :: ScreenGui, { Size = UDim2.fromOffset(340, 220), Position = UDim2.new(0.5, -170, 0.5, -110), ZIndex = 50 })
		UI.label(f, if r.result == "Captured" then L("captured") elseif win then L("victory") else L("defeat"), { Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, 8), TextXAlignment = Enum.TextXAlignment.Center, Font = T.fontBold, TextSize = 30, TextColor3 = if win then T.accent else T.bad, ZIndex = 51 })
		local rw = r.rewards or {}
		local lines = {}
		if win and rw.xp then
			table.insert(lines, ("%s +%d    %s +%d"):format(L("xp"), rw.xp, L("gold"), rw.gold))
			table.insert(lines, ("%s %s"):format(L("rank"), rw.rank or r.rank))
			if rw.seals and rw.seals > 0 then table.insert(lines, ("%s +%d"):format(L("seal"), rw.seals)) end
			if rw.drop then table.insert(lines, "Carta: " .. Text.pick(Cards.Species[rw.drop].name)) end
			if rw.levelUps and rw.levelUps > 0 then table.insert(lines, L("levelUp") .. " " .. rw.level) end
		elseif win then table.insert(lines, "—") end
		UI.label(f, table.concat(lines, "\n"), { Size = UDim2.new(1, -20, 0, 110), Position = UDim2.fromOffset(10, 56), TextXAlignment = Enum.TextXAlignment.Center, TextSize = 18, ZIndex = 51 })
		UI.button(f, L("continue"), function() closeAll() end, { Size = UDim2.fromOffset(160, 44), Position = UDim2.new(0.5, -80, 1, -54), ZIndex = 52 })
	end
	task.delay(0.8, function()
		if not active then return end
		if r.rewards and r.rewards.captured then revealCard({ captured = r.rewards.captured, sync = r.rewards.sync, shiny = r.rewards.shiny }, summary) else summary() end
	end)
end

local function onStarted(info: any)
	Music.set(if info.kind == "boss" or info.boss then "boss" else "battle")
	if active then closeAll() end
	active = true
	battleId = info.battleId
	mode = "wait"
	menu = "main"
	state = nil
	buildGui()
	setupScene(info.arena, info.enemy)
	local HD = require(script.Parent.HD2D)
	for _, pl in Players:GetPlayers() do local rg = HD.rig(pl) if rg then rg.anim:setMirror(false) end end
	say("", T.text)
	Sfx.play("cue")
	-- cartas das Vanguardas aparecem ao lado dos Treinadores quando o estado chega
	conns[#conns + 1] = RunService.RenderStepped:Connect(function(dt)
		if not active then return end
		local cam = workspace.CurrentCamera
		if view.baseCF then
			local off = Vector3.zero
			if shakeAmt > 0.01 then off = Vector3.new((math.random() - 0.5) * shakeAmt, (math.random() - 0.5) * shakeAmt, 0) shakeAmt *= 0.85 end
			cam.CFrame = (view.baseCF :: CFrame) * CFrame.new(off)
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
						local pBot = lp:GetAttribute("DevBotP") if bot == "parry" and pBot and math.random() > pBot then -- robô errou de propósito (perfil novato/médio)
						elseif bot == "parry" then judgeNow(if h.Telegraph == "SpecialTrap" then "Dodge" else "Parry", defense.start + (h.ImpactMs - 70) / 1000)
						elseif bot == "dodge" then judgeNow("Dodge", defense.start + (h.ImpactMs - 70) / 1000) end
					end
				end
			end
			local best = 0
			for i, h in defense.hits do
				best = math.max(best, progressOf(h, ms))
				local nextIdx = i
				if ms >= h.CueMs and not defense.announced[i] and not h.FakeAtMs then defense.announced[i] = true Sfx.play("cue") if view.enemyAn then view.enemyAn:flash(0.12) end end
				if h.FakeAtMs and ms >= h.FakeAtMs and not defense.announced["f" .. i] then defense.announced["f" .. i] = true Sfx.play("fake") if view.enemyAn then view.enemyAn:flash(0.1) end end
				if ms >= h.ImpactMs and not defense.announced["i" .. i] then
					defense.announced["i" .. i] = true
					if view.enemyAn then view.enemyAn:play("attack") end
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
			(view.enemyPart :: BasePart).Position = (view.enemyHome :: Vector3)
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
	conns[#conns + 1] = Input.onPressed("Tactic", function() if mode == "player" then menu = if menu == "tactic" then "main" else "tactic" C.refresh() end end)
end

function C.isActive(): boolean return active end
function C.start()
	Input.init()
	Net.on("CombatStarted", onStarted)
	Net.on("CombatStateUpdated", function(s) -- cartas de Vanguarda
		if active and s.id == battleId then
			for _, c in s.you.deck do
				if c.front and view["cardSp_" .. lp.UserId] ~= c.species then
					view["cardSp_" .. lp.UserId] = c.species
					local r = userRig(lp.UserId)
					if r and r.root then cardView(lp.UserId, c.species, r.root.Position + Vector3.new(5.5, -0.6, 0)) end
				end
			end
		end
		onState(s)
	end)
	Net.on("CombatEnemyPatternSeed", onSeed)
	Net.on("CombatQTESeed", onQTE)
	Net.on("CombatJuiceFeedback", onFx)
	Net.on("CombatEnded", onEnded)
	Net.on("CombatDefenseResult", function() end)
end
return C
