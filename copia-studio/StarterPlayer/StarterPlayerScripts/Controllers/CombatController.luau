--!strict
-- Interface e câmera da luta (#06, #07, #08). Em celular: 4 botões grandes (Atacar, Cartas, Mirar, Tática).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Input = require(Lib.Input)
local Sfx = require(Lib.Sfx)
local Music = require(script.Parent.Music)
local Animator = require(Lib.SpriteAnimator)
local Scene = require(Lib.ArenaScene)
local Fx = require(Lib.PixelFx)
local Big = require(Lib.Supreme) -- os momentos grandes: Supremo, golpe final, por um fio e o aviso do inimigo
local Flags = require(RS.Shared.Configs.Flags)
local SpriteBox = require(Lib.SpriteBox)
local Lanes = require(Lib.Lanes)
local Icons = require(Lib.Icons)
local El = require(RS.Shared.Logic.Elements)
local CardReveal = require(Lib.CardReveal)
local Result = require(Lib.ResultPanel)
local Flame = require(Lib.PixelFlame)
local Twist = require(Lib.TwistView) -- as oito lutas do mural e as três dos passos: cartaz, plaquinha e o que a regra delas desenha
local StepRules = require(RS.Shared.Logic.StepRules)
local Enemies = require(RS.Shared.Configs.Enemies)
local Net = require(RS.Shared.NetClient)
local J = require(RS.Shared.Logic.DefenseJudge)
local Pattern = require(RS.Shared.Logic.Pattern)
local DailyRules = require(RS.Shared.Logic.DailyRules)
local Domains = require(RS.Shared.Configs.Domains)
local QuickTalk = require(RS.Shared.Configs.QuickTalk)
local Keepsakes = require(RS.Shared.Configs.Keepsakes)
local Cards = require(RS.Shared.Configs.Cards)
local B = require(RS.Shared.Configs.BalanceConfig)
local CM = require(RS.Shared.Logic.CombatMath)
local Text = require(RS.Shared.Configs.Text)
local W = require(RS.Shared.Configs.Well)
local Data = require(script.Parent.DataController)
local WorldCamera = require(script.Parent.WorldCamera)
local Keeps = require(script.Parent.KeepsakeController)
local T = UI.T
local lp = Players.LocalPlayer
local StarterGui = game:GetService("StarterGui")
local UIS = game:GetService("UserInputService")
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
local bound: { InputBinding } = {}
local eyeId = lp.UserId -- por quem a luta é vista: você, ou a pessoa que você assiste
local watching = false -- só assistindo: nada aqui manda pedido de luta
local lostInRow = 0 -- derrotas seguidas nesta visita: o painel do fim oferece ajuda
local firstHint: string? = nil -- o que esta luta tem de diferente (Elite, regra do dia), dito no 1º turno

-- som de cada Domínio abrindo: nome, tom e volume
local DOMAIN_SOUND: { [string]: { any } } = { Fire = { "break_", 0.75, 0.9 }, Water = { "hit", 0.5, 1.3 }, Lightning = { "rumble", 1.35, 1.2 }, Wind = { "open", 0.55, 1.4 }, Earth = { "break_", 0.5, 1.1 } }
local function elColor(el: string?): Color3 return (el and Cards.Elements[el]) or T.dim end
local function L(k: string): string return Text.get(k) end
local function two(pt: string, en: string): string return if Text.lang == "en" then en else pt end
local function settings(): any return Data.settings() end
-- os momentos grandes estão ligados? (desligados: a luta de antes)
local function grand(): boolean return Flags.isOn("Supreme") end
local function fire(action: string, extra: { [string]: any }?)
	if watching then return end
	local d: { [string]: any } = { battleId = battleId, action = action }
	if extra then for k, v in extra do d[k] = v end end
	Net.fire("CombatAction", d)
end

-- ===== Cena =====
local shown: { [number]: string } = {} -- carta que cada pessoa tem em campo
local looks: { [number]: string } = {} -- a mesma, com o brilho: "*" brilhante, "+" Sync 100
local function lookOf(species: string, shiny: boolean?, gold: boolean?): string return species .. (if shiny then "*" else "") .. (if gold then "+" else "") end
local tells: { [number]: any } = {} -- o aviso desenhado de cada golpe que está vindo
local ALERT = Color3.fromRGB(255, 140, 130) -- vermelho claro das mensagens: o vermelho das barras sumia na lava e no céu rosa
local function clearTells() for _, t in tells do t.destroy() end table.clear(tells) end
local function clearView()
	table.clear(shown)
	table.clear(looks)
	clearTells()
	defense = nil -- saiu no meio de um combo: a luta seguinte não herda os golpes dele
	for _, v in view do
		if typeof(v) == "table" and v.destroy then v:destroy() elseif typeof(v) == "Instance" then v:Destroy() end
	end
	view = {}
end
-- o texto inteiro fica dentro da tela e fora do quadro de Turno (o nome da técnica saía cortado pela borda esquerda)
local function keepOnScreen(cam: Camera, pos: Vector3, text: string, big: boolean?, rise: number): Vector3
	local size = cam.ViewportSize
	local at = cam:WorldToViewportPoint(pos)
	if at.Z <= 1 or size.Y < 10 then return pos end
	local k = size.Y / 400
	local half = math.clamp(utf8.len(text) or #text, 1, 18) * (if big then 11 else 7.5) * k + 6
	local x = math.clamp(at.X, half, math.max(half, size.X - half))
	local studs = 2 * at.Z * math.tan(math.rad(cam.FieldOfView / 2)) / size.Y
	-- embaixo dos painéis o texto também sumia: o teto é o pé do que estiver em cima dele (inimigo, Turno, faixa da mensagem do Chefe)
	local lid = 40 * k -- cabe o número grande, o salto dele e o tranco da câmera no Parry
	local sc = gui and els.topW and gui:FindFirstChildOfClass("UIScale")
	if sc then
		local s, room = sc.Scale, (if big then 19 else 14) * k
		if math.abs(x - size.X / 2 - els.midX * s) < half + els.topW * s / 2 then lid = math.max(lid, (6 + (els.topH or 70) + (els.tw or 0) + (els.tagH or 0)) * s + room) end
		if els.tl.Visible and x - half < 120 * s then lid = math.max(lid, (els.tlY + 54) * s + room) end
		local band = els.band
		if view.enemyBoss and band.Visible and x - half < band.Size.X.Offset * s then lid = math.max(lid, (band.Position.Y.Offset + band.Size.Y.Offset) * s + room) end
	end
	-- conta também o quanto ele ainda vai subir e mais 1 stud do próprio letreiro
	local y = math.max(at.Y, lid + (rise + 1) / studs)
	return pos + cam.CFrame.RightVector * (x - at.X) * studs - cam.CFrame.UpVector * (y - at.Y) * studs
end
local recent: { Lanes.Text } = {}
local floating: { [Part]: { l: TextLabel, rim: Instance } } = {} -- os que estão na tela agora
local function popup(worldPos: Vector3, text: string, color: Color3, big: boolean?, grow: number?)
	if view.film then return end -- na cena do Chefe não há interface: um número solto ali não conta nada
	local p = Instance.new("Part")
	p.Name = "Popup"
	local cam = workspace.CurrentCamera
	-- na frente dos sprites, na mesma linha do olhar: assim o número aparece em cima de quem levou, e não ao lado
	-- 4 studs: o anel e as faíscas do golpe chegam 3, e tapavam o número
	local function front(q: Vector3): Vector3 return if cam then q + (cam.CFrame.Position - q).Unit * 4 else q end
	local number = text:match("^[%+%-]?%d+%%?$") ~= nil
	-- o tamanho do texto em studs, naquela distância: tela de 400 de altura
	local unit = if cam then 2 * math.max(1, (cam.CFrame.Position - worldPos).Magnitude - 4) * math.tan(math.rad(cam.FieldOfView / 2)) / 400 else 0.05
	local g = grow or 1
	local half, tall = math.clamp(utf8.len(text) or #text, 1, 18) * (if big then 11 else 7.5) * unit * g, (if big then 30 else 22) * unit * g
	local lane, at = Lanes.pick(recent, os.clock(), function(shift) return if cam then keepOnScreen(cam, front(worldPos + shift), text, big, Lanes.RISE) else worldPos + shift end, half, tall)
	worldPos = front(worldPos + lane)
	p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Transparency = 1 p.Size = Vector3.one p.Position = at
	p.Parent = workspace
	-- o tamanho acompanha a tela: no computador o número antigo ficava minúsculo
	local k = math.clamp((if cam then cam.ViewportSize.Y else 400) / 400, 0.9, 2.2)
	local bb = Instance.new("BillboardGui")
	-- sem AlwaysOnTop: neste jogo ele não é desenhado, e os números de dano nunca apareciam
	bb.Size = UDim2.fromOffset(260 * k * g, 70 * k * g) bb.LightInfluence = 0 bb.StudsOffset = Vector3.new(0, 1, 0) bb.Adornee = p bb.Parent = p
	local l = UI.label(bb, text, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = color, Font = T.fontBold, TextSize = (if big then 34 else 25) * k * (if number then 1.15 else 0.8) * g, TextScaled = false })
	local rim = UI.new("UIStroke", l, { Color = T.ink, Thickness = 3 }) -- contorno grosso: o número se lê até em cima de um corpo claro
	-- salta, segura para dar tempo de ler e some subindo
	local sc = Instance.new("UIScale") sc.Scale = 0.5 sc.Parent = l
	TweenService:Create(sc, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	-- sobe devagar; se a câmera chega perto no meio do caminho, continua inteiro dentro da tela
	local t0 = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		if not p.Parent then conn:Disconnect() return end
		local up = Lanes.up(os.clock() - t0)
		local here = worldPos + Vector3.new(0, up, 0)
		p.Position = if cam then keepOnScreen(cam, here, text, big, Lanes.RISE - up) else here
	end)
	TweenService:Create(l, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.7), { TextTransparency = 1 }):Play()
	TweenService:Create(rim, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.7), { Transparency = 1 }):Play()
	floating[p] = { l = l, rim = rim }
	task.delay(1.1, function() floating[p] = nil p:Destroy() end)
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
	view["aura_" .. userId] = nil
	shown[userId] = nil :: any
	looks[userId] = nil :: any
end
local SHINE = Color3.fromRGB(206, 150, 255)
local function cardView(userId: number, species: string, pos: Vector3, shiny: boolean?, gold: boolean?)
	dropCard(userId)
	shown[userId] = species
	looks[userId] = lookOf(species, shiny, gold)
	local part = Instance.new("Part")
	part.Anchored = true part.CanCollide = false part.Transparency = 1 part.Size = Vector3.one part.Position = pos
	part.Parent = workspace
	local bb, an = Animator.billboard(part, { kind = "creature", species = species, shiny = shiny == true }, 4.4, 0)
	bb.MaxDistance = math.huge -- a arena fica longe do mapa
	bb.Parent = part
	-- brilhante ou Sync 100: uma luz fraca e faíscas que sobem devagar, sem piscar
	if shiny or gold then
		local col = if gold then T.accent else SHINE
		local li = Instance.new("PointLight") li.Color = col li.Range = 9 li.Brightness = 1.6 li.Parent = part
		view["aura_" .. userId] = { at = os.clock() + 0.4, color = col, part = part }
	end
	view["card_" .. userId] = part
	view["home_" .. userId] = pos
	view["cardAn_" .. userId] = an
	an:play("appear")
	an:warm({ "idle", "attack" }, true)
end
-- a carta fica à frente do Treinador, com o pé no mesmo chão; na fila de trás, um pouco mais longe, para cair no vão entre os da frente
local function cardSpot(root: BasePart): Vector3
	local back = view.center and root.Position.Z - view.center.Z < -3
	return root.Position + Vector3.new(if back then 6.75 else 5.5, -0.8, 0)
end
-- a carta de cada pessoa do grupo fica na frente dela; some quando a última cai ou quando a pessoa sai
local function syncCards(s: any)
	local want: { [number]: any } = {}
	for _, c in s.you.deck do if c.front and not c.fallen then want[eyeId] = c end end
	for _, o in s.others do if o.card then want[o.userId] = { species = o.card, shiny = o.shiny, gold = o.gold } end end
	for id in table.clone(shown) do if not want[id] then dropCard(id) end end
	for id, c in want do
		if looks[id] ~= lookOf(c.species, c.shiny, c.gold) then
			local r = userRig(id)
			if r and r.root then cardView(id, c.species, cardSpot(r.root), c.shiny, c.gold) end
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
	person(eyeId, s.you.hp, s.you.maxHp, s.you.downed)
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
	view["dash_" .. userId] = (view["dash_" .. userId] or 0) + 1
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
	 if not many and not view.enemyBoss then
  local aspect=v.X/math.max(v.Y,1)
  local angle=math.rad(if aspect>1.48 then 21 else 15)
  local pitch=math.rad(44)
  local arm=Vector3.new(-math.sin(angle)*math.cos(pitch),math.sin(pitch),math.cos(angle)*math.cos(pitch))
  local aim=c+Vector3.new(-.96+f.X*.52,3.05+f.Y*.3,.4)
  local reach=math.max(36.8,54/math.max(aspect,.65))
  return CFrame.lookAt(aim+arm*(reach-.19*f.Z),aim)
 end
 local sway = math.sin(os.clock() * 0.5) * 0.35 * (settings().shake or 1)
	-- com a fila de trás ocupada, a câmera sobe para as cabeças de trás aparecerem
	return CFrame.lookAt(c + Vector3.new(f.X * 0.9 + sway, 5 + d * (if n > 2 then 0.3 else 0.094) + f.Y, d - f.Z), c + Vector3.new(f.X, 5 + f.Y * 0.4, 0))
end
-- Luta contra Chefe: ele inteiro, com o aviso em volta, entre o painel de vida e os botões. Antes a câmera chegava perto e os olhos dele
-- iam para trás do painel. A distância e a altura saem do espaço que sobra nesta tela, com as etiquetas que o painel tiver.
local TAN = 0.4877 -- metade da altura vista, por stud de distância (campo de 52 graus)
local function bossShot(): Vector3
	local v = workspace.CurrentCamera.ViewportSize
	local sc = gui and gui:FindFirstChildOfClass("UIScale")
	local k = (if sc then sc.Scale else 1) / math.max(1, v.Y)
	local top, low = (10 + (els.topH or 70)) * k, 1 - 114 * k
	local size, d = view.enemySize or 12, view.dist or 24
	local n = if state then #state.others + 1 else 1
	local up = if n > 2 then 0.3 else 0.15
	-- quando ele ergue os braços ou a galhada, a câmera abre até o ponto mais alto do desenho; no turno da pessoa ela volta a chegar perto
	-- 0.93: o pico do pulo dura um quadro só, e a carta e o Treinador não podem ficar pequenos por ele
	local tall = if (defense or mode == "defense") and view.enemyBox then math.max(1, view.enemyBox.up * 0.93) else 1
	local far = math.clamp(size * (tall + (if tall > 1.04 then 0.04 else 0.08)) / (math.max(0.2, low - top) * 2 * TAN), d - (if n > 1 then 0.8 else 2.2), d + 16)
	local mid = 1.4 + size * tall * 0.5 -- centro do desenho e do aviso, contado do chão da arena
	local lift = 0
	for _ = 1, 3 do -- a altura muda a inclinação, que muda a altura: três voltas bastam
		local rise = d * up + lift * 0.6
		local see = math.sqrt(far * far + rise * rise)
		lift = (mid - (1 - top - low) * TAN * see * see / far - 5) / 0.4
	end
	-- armado, o braço de trás saía pela direita da tela do PC
	return Vector3.new(if tall > 1.04 and n == 1 then 1 else 0, math.clamp(lift, -3, 9), d - far)
end
-- a câmera olha para um golpe por um instante e volta sozinha
local function lookFor(name: string, secs: number) view.hot = (FOCUS :: any)[name] view.hotUntil = os.clock() + secs end
-- a carta corre até o inimigo, bate e volta de um salto
local function cardDash(userId: number)
	local part, home = view["card_" .. userId] :: Part?, view["home_" .. userId] :: Vector3?
	local e = view.enemyPart :: BasePart?
	if not part or not part.Parent or not home or not e then return end
	local key = "dash_" .. userId
	local turn = (view[key] or 0) + 1
	view[key] = turn
	local TS = game:GetService("TweenService")
	local near = Vector3.new(e.Position.X - (view.enemySize or 5) * 0.42 - 2, home.Y, e.Position.Z + (home.Z - e.Position.Z) * 0.3 + 0.8)
	Fx.dust(home - Vector3.new(0.8, 2.2, 0), -1, 5)
	local go = TS:Create(part, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = near })
	go:Play()
	task.delay(0.3, function()
		if not part.Parent or view[key] ~= turn then return end
		local t0 = os.clock()
		while part.Parent and view[key] == turn do
			local a = math.clamp((os.clock() - t0) / 0.26, 0, 1)
			part.Position = near:Lerp(home, a) + Vector3.new(0, math.sin(a * math.pi) * 2.2, 0)
			if a >= 1 then break end
			RunService.RenderStepped:Wait()
		end
	end)
end

local seatEnemy: (enemyInfo: any) -> ()
local function setupScene(info: any, enemyInfo: any)
	clearView()
	local cam = workspace.CurrentCamera
	tookCam = true
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = if not view.enemyBoss and (not state or #state.others==0) then 34 else 52
	local c = info.center :: Vector3
	view.center = c
	view.focus = FOCUS.idle
	view.baseCF = arenaShot(FOCUS.idle)
	cam.CFrame = view.baseCF
	local well = info.well and info.well.n
	if well and Scene.well(c) then Scene.wellAt(well) -- mesmo poço, um andar abaixo: a arena continua de pé
	else Scene.build(c, enemyInfo.element or "Wind", enemyInfo.isBoss == true, battleId, if enemyInfo.isBoss then enemyInfo.species else nil, settings().reducedFlash == true, settings().lowFx == true, well) end
	view.enemyAt = info.enemyPos
	seatEnemy(enemyInfo)
end
seatEnemy = function(enemyInfo: any)
	local c, at = view.center :: Vector3, view.enemyAt :: Vector3
	view.aura_enemy = nil
	if view.enemyPart then (view.enemyPart :: BasePart):Destroy() end
	local part = Instance.new("Part")
	part.Anchored = true part.CanCollide = false part.Transparency = 1 part.Size = Vector3.one
	local size = if enemyInfo.isBoss then enemyInfo.scale * 5.6 else enemyInfo.scale * 2.5
	-- a altura depende do tamanho: assim o pé de qualquer criatura encosta no piso da arena
	local home = Vector3.new(at.X, c.Y + 1.4 + size * 0.22, at.Z)
	part.Position = home
	part.Parent = workspace
	view.enemyHome = home
	view.enemyPart = part
	view.enemyBoss = enemyInfo.isBoss
	-- big: corpo que ocupa meia tela clareia menos no "já!" (Lib/SpriteGen)
	local bb, an = Animator.billboard(part, { kind = "creature", species = enemyInfo.species, big = enemyInfo.isBoss == true }, size, size * 0.28, true)
	bb.MaxDistance = math.huge
	bb.Parent = part
	an:play("appear")
	an:warm({ "idle", "windup", "attack", "hurt" }, true)
	view.enemyAn = an
	view.enemySize = size
	-- o desenho do preparo e do golpe sai da caixa parada: a câmera e o bote (reachOf) usam a medida de verdade, um desenho por quadro
	local box = { up = 1, hit = 0.42, hurt = 0.42 }
	view.enemyBox = box
	task.spawn(function()
		local spec = { kind = "creature", species = enemyInfo.species }
		local low = 4.6 / size -- a altura da carta: braço que passa por cima não tapa ninguém
		local function rest() task.wait() end
		box.up = math.max(1, SpriteBox.measure(spec, "windup", nil, rest).top)
		box.hit = SpriteBox.measure(spec, "attack", low, rest).front
		box.hurt = SpriteBox.measure(spec, "hurt", low, rest).front
	end)
	-- Elite: luz e faíscas da cor dela (Configs/Enemies)
	local el = enemyInfo.elite and Enemies.Elites[enemyInfo.elite]
	if el then
		local hl = Instance.new("PointLight") hl.Color = el.color hl.Range = 26 hl.Brightness = 3 hl.Parent = part
		view.aura_enemy = { at = os.clock() + 0.6, color = el.color, part = part, size = 9, lift = size * 0.1 }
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

local balloons: { [number]: Frame } = {} -- fala de cada pessoa na tela
local askCard: Frame? = nil -- pedido de quem quer entrar
-- a tecla (ou o botão do controle) de cada ação, no canto do próprio botão. Sem action, só existe no teclado (opções 1 a 6)
local function retag(l: any)
	local how = Input.mode()
	local action = l:GetAttribute("Action")
	local pad = if how == "pad" and action then Input.padOf(action) else nil
	l.Visible = how == "keys" or pad ~= nil
	if not action or not l.Visible then return end
	local text = if pad then Input.padName(pad) else Input.keyName(action)
	local cap = l:FindFirstChild("Cap") :: Frame?
	if not cap then l.Text = text return end
	-- o símbolo certo de cada marca de controle já vem com o motor; sem ele, o nome
	local img, word = cap:FindFirstChild("Glyph") :: ImageLabel, cap:FindFirstChild("Word") :: TextLabel
	img.Image = if pad then Input.padImage(pad) or "" else ""
	local drawn, long = img.Image ~= "", #text > 5
	word.Text = if drawn then "" else text
	word.TextSize = if long then 12 else 16
	cap.Size = if drawn then UDim2.fromOffset(34, 34) else UDim2.fromOffset(math.max(26, 10 + (utf8.len(text) or #text) * (if long then 7 else 9.6)), 26)
	cap.BackgroundTransparency = if drawn then 1 else 0
end
local function keyTag(b: Instance, text: string, action: string?)
	local l = UI.label(b, text, { Name = "Key", Size = UDim2.fromOffset(64, 14), Position = UDim2.new(1, -69, 0, 4), TextSize = 11, Font = T.fontBold, TextXAlignment = Enum.TextXAlignment.Right, TextTransparency = 0.2, TextStrokeTransparency = 0.6, TextStrokeColor3 = T.ink, TextWrapped = false, ZIndex = 5 })
	l:SetAttribute("Action", action)
	retag(l)
	if els.keys then table.insert(els.keys, l) end
end
-- na defesa a tecla é uma peça clara, para se ler do sofá: tomou o lugar da linha que ficava no meio da tela, atrás do inimigo
local function bigKey(b: Instance, action: string)
	local l = UI.frame(b, { Name = "Key", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 5 })
	local cap = UI.frame(l, { Name = "Cap", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 6), BackgroundColor3 = Color3.fromRGB(255, 244, 214), ZIndex = 5 })
	UI.corner(cap, 5)
	UI.label(cap, "", { Name = "Word", Size = UDim2.fromScale(1, 1), Font = T.fontBold, TextColor3 = T.ink, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false, ZIndex = 6, Own = true })
	UI.new("ImageLabel", cap, { Name = "Glyph", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = "", ZIndex = 6 })
	l:SetAttribute("Action", action)
	retag(l)
	if els.keys then table.insert(els.keys, l) end
end
local function buildGui()
	destroyGui()
	local g = UI.gui("Combat", 10)
	gui = g
	UI.scaleToFit(g, 820, 400)
	askCard = nil
	table.clear(balloons)
	local root = UI.frame(g, { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1 })
	els.root = root
	els.keys = {}
	root.Visible = false -- aparece junto com o primeiro estado: antes dele os números são de mentira
	-- topo: inimigo
	local function duelPanel(box:Frame)
  box.BackgroundColor3=Color3.fromRGB(14,18,23)
  local gradient=Instance.new("UIGradient")
  gradient.Color=ColorSequence.new(Color3.fromRGB(255,242,225),Color3.fromRGB(165,183,220))
  gradient.Rotation=90 gradient.Parent=box
  local stroke=Instance.new("UIStroke")
  stroke.Color=Color3.fromRGB(182,153,101) stroke.Transparency=.37 stroke.Thickness=1 stroke.Parent=box
  for _,x in {0,1} do
   UI.frame(box,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(x,.5),Rotation=45,Size=UDim2.fromOffset(5,5),BackgroundColor3=T.accent,ZIndex=6})
  end
 end
 local top = UI.frame(root, { Size = UDim2.fromOffset(330, 70), Position = UDim2.new(0.5, -165, 0, 6), BackgroundTransparency = 0.12 })
	duelPanel(top)
 els.top = top
	els.enemyName = UI.label(top, "", { Size = UDim2.new(1, -12, 0, 20), Position = UDim2.fromOffset(30, 4), Font = Enum.Font.Fondamento, TextSize = 17, TextWrapped = false })
	els.enemyEl = UI.frame(top, { Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(8, 5), BackgroundTransparency = 1 })
	els.enemyTag = UI.label(top, "", { Size = UDim2.new(1, -12, 0, 16), Position = UDim2.fromOffset(4, 6), TextXAlignment = Enum.TextXAlignment.Right, TextSize = 12, TextColor3 = T.dim })
	els.hpE = UI.bar(top, Color3.fromRGB(172,54,52), { Position = UDim2.fromOffset(8, 28), Size = UDim2.new(1, -16, 0, 14) })
	els.postE = UI.bar(top, Color3.fromRGB(190,144,82), { Position = UDim2.fromOffset(8, 47), Size = UDim2.new(1, -16, 0, 9) })
	-- estado e escudo do inimigo: a faixa só aparece quando há algo para mostrar, e aí o painel cresce
	els.chipsE = UI.frame(top, { Size = UDim2.new(1, -16, 0, 18), Position = UDim2.fromOffset(8, 63), BackgroundTransparency = 1 })
	UI.new("UIListLayout", els.chipsE, { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, Wraps = true })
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
		local x = math.max(wide / 2 - 165, math.min(bw + 6, wide - 336))
		-- em grupo, a lista dos amigos fica à direita: o painel do inimigo cede espaço
		local w = 330
		if (els.groupN or 0) > 0 then
			x = math.min(x, math.max(bw + 6, wide - 172 - 330))
			w = math.clamp(wide - 172 - x, 220, 330)
		end
		els.tlY = math.max(6, bh + 2) -- o professor usa este canto mesmo com o painel escondido
		els.topW = w
		els.midX = math.floor(x + w / 2 - wide / 2 + 0.5) -- a mensagem do turno fica no meio do painel do inimigo, não no da tela
		top.Position = UDim2.fromOffset(x, 6)
		top.Size = UDim2.fromOffset(w, els.topH or 70)
		els.keepsCol = wide >= 640 -- cabe uma coluna entre o painel da pessoa e os botões
		if els.keeps then els.layKeeps() end
	end
	els.layKeeps = function()
		local col, list = els.keepsCol, els.keepList
		local n = #list
		els.keeps.Size = if col then UDim2.fromOffset(22, 106) else UDim2.fromOffset(n * 19, 18)
		els.keeps.Position = if col then UDim2.new(0, 253, 1, -110) else UDim2.new(0, 243 - n * 19, 1, -45)
		els.cardName.Size = UDim2.new(1, if col then -38 else -42 - n * 19, 0, 16)
		for i, e in list do e.plate.Position = if col then UDim2.new(0.5, 0, 1, -(n - i) * 21 - 10) else UDim2.new(0, i * 19 - 9, 0.5, 0) end
	end
	els.dock = dock
	dock()
	task.defer(dock)
	local dockConn = workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function() task.defer(dock) end)
	g.Destroying:Once(function() dockConn:Disconnect() end)
	els.turn = UI.label(tl, "", { Size = UDim2.new(1, -8, 0, 18), Position = UDim2.fromOffset(6, 2), TextSize = 13 })
	els.rank = UI.label(tl, "D", { Size = UDim2.fromOffset(40, 32), Position = UDim2.fromOffset(6, 18), Font = T.fontBold, TextSize = 36, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 5 })
	els.rankLabel = UI.label(tl, L("rank"), { Size = UDim2.fromOffset(60, 14), Position = UDim2.fromOffset(48, 22), TextSize = 11, TextColor3 = T.dim })
	els.rankBar = UI.bar(tl, T.accent, { Position = UDim2.fromOffset(48, 38), Size = UDim2.fromOffset(56, 8) })
	-- topo direito: grupo
	els.party = UI.frame(root, { Size = UDim2.fromOffset(160, 96), Position = UDim2.new(1, -166, 0, 6), BackgroundTransparency = 1 })
	UI.new("UIListLayout", els.party, { Padding = UDim.new(0, 3) })
	-- base esquerda: o jogador
	local bl = UI.frame(root, { Size = UDim2.fromOffset(244, 104), Position = UDim2.new(0, 6, 1, -110), BackgroundTransparency = 0.12 })
	duelPanel(bl)
 els.you = bl
	-- o que protege ou fortalece o jogador agora, logo acima do painel dele
	els.chipsY = UI.frame(bl, { Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, -25), BackgroundTransparency = 1 })
	UI.new("UIListLayout", els.chipsY, { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder })
	-- um símbolo na frente de cada linha: vida, AP, Overdrive e o elemento da carta
	Icons.put(bl, "heart", 16, UDim2.fromOffset(8, 8), 2)
	els.apTag = UI.label(bl, "AP", { Size = UDim2.fromOffset(20, 14), Position = UDim2.fromOffset(8, 30), TextSize = 11, Font = T.fontBold, TextColor3 = T.accent })
	els.odIcon = Icons.put(bl, "overdrive", 16, UDim2.fromOffset(8, 48), 2)
	els.cardEl = UI.frame(bl, { Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(7, 74), BackgroundTransparency = 1 })
	els.hpY = UI.bar(bl, Color3.fromRGB(42,144,124), { Position = UDim2.fromOffset(30, 8), Size = UDim2.new(1, -38, 0, 16) })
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
	els.cardName = UI.label(bl, "", { Size = UDim2.new(1, -38, 0, 16), Position = UDim2.fromOffset(30, 66), TextSize = 12, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
	els.hpC = UI.bar(bl, Color3.fromRGB(120, 190, 255), { Position = UDim2.fromOffset(30, 83), Size = UDim2.new(1, -38, 0, 10) })
	-- Lembranças: em pé, ao lado do painel; em tela estreita, onde os botões encostam nele, deitadas na linha do nome da carta. A que age salta
	els.keeps = UI.frame(root, { Size = UDim2.fromOffset(22, 106), Position = UDim2.new(0, 253, 1, -110), BackgroundTransparency = 1 })
	els.keepList = {}
	els.layKeeps()
	-- mensagem central
	els.banner = UI.label(root, "", { Size = UDim2.new(1, 0, 0, 44), Position = UDim2.new(0, 0, 0.17, 0), TextXAlignment = Enum.TextXAlignment.Center, Font = Enum.Font.Fondamento, TextSize = 24, TextScaled = true, TextStrokeTransparency = 0.55, TextStrokeColor3 = T.ink, ZIndex = 5 })
	els.fit = UI.new("UITextSizeConstraint", els.banner, { MaxTextSize = 24, MinTextSize = 12 })
	-- faixa escura atrás da mensagem: no céu claro o texto sumia
	local band = UI.frame(root, { Size = UDim2.new(0, 420, 0, 40), Position = UDim2.new(0.5, -210, 0.17, 2), BackgroundColor3 = T.ink, BackgroundTransparency = 0.15, ZIndex = 4, Visible = false })
	UI.new("UIGradient", band, { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0), NumberSequenceKeypoint.new(0.75, 0), NumberSequenceKeypoint.new(1, 1) }) })
	els.band = band
	local function bandOn() band.Visible = els.banner.Visible and els.banner.Text ~= "" end
	els.banner:GetPropertyChangedSignal("Text"):Connect(bandOn)
	els.banner:GetPropertyChangedSignal("Visible"):Connect(bandOn)
	els.hint = UI.label(root, "", { Size = UDim2.new(1, 0, 0, 20), Position = UDim2.new(0, 0, 0.17, 42), TextXAlignment = Enum.TextXAlignment.Center, TextSize = 14, TextColor3 = T.text, TextStrokeTransparency = 0.2, TextStrokeColor3 = T.ink, ZIndex = 5 })
	-- faixa da base direita: ações, submenu, defesa e QTE ocupam o MESMO lugar (a largura útil de projeto é 620). Nada disso cobre quem está lutando,
	-- nem num celular de 667 x 375 (antes os botões tapavam o inimigo).
	local STRIP = { size = UDim2.fromOffset(354, 104), pos = UDim2.new(1, -360, 1, -110) }
	els.strip = STRIP.pos
	els.actions = UI.frame(root, { Size = STRIP.size, Position = STRIP.pos, BackgroundTransparency = 1 })
	local small = { { "flask", "Flask" }, { "seal", "Seal" }, { "overdrive", "Overdrive" } }
	for i, s in small do
		local b = UI.button(els.actions, L(s[1]), function() fire(s[2]) end, { Size = UDim2.fromOffset(116, 48), Position = UDim2.fromOffset((i - 1) * 119, 0), TextSize = 13 })
		UI.cap(b, s[1], "left", 24)
		keyTag(b, Input.keyName(s[2]), s[2])
		els["b_" .. s[1] ] = b
	end
	local function ab(name: string, i: number, color: Color3, cb: () -> ())
		els["b_" .. name] = UI.button(els.actions, L(name), cb, { Size = UDim2.fromOffset(86, 52), Position = UDim2.fromOffset((i - 1) * 89.3, 52), BackgroundColor3 = color, TextSize = 14 })
		UI.cap(els["b_" .. name], name, "top", 24)
		local action = name:sub(1, 1):upper() .. name:sub(2)
		keyTag(els["b_" .. name], Input.keyName(action), action)
	end
	ab("attack", 1, Color3.fromRGB(110, 50, 60), function() fire("Basic") end)
	els.b_attack:SetAttribute("PadFirst", true)
	ab("cards", 2, Color3.fromRGB(60, 70, 120), function() menu = "cards" C.refresh() end)
	ab("aim", 3, Color3.fromRGB(60, 100, 90), function() fire("Aim") end)
	ab("tactic", 4, Color3.fromRGB(90, 70, 120), function() menu = "tactic" C.refresh() end)
	-- defesa: dois alvos grandes para o polegar
	els.defense = UI.frame(root, { Size = STRIP.size, Position = STRIP.pos, BackgroundTransparency = 1, Visible = false })
	els.parryBtn = UI.button(els.defense, L("parry"), nil, { Size = UDim2.fromOffset(175, 104), Position = UDim2.fromOffset(0, 0), BackgroundColor3 = Color3.fromRGB(25, 68, 78), Font = T.fontBold, TextSize = 20 })
	UI.cap(els.parryBtn, "parry", "top", 52)
	els.dodgeBtn = UI.button(els.defense, L("dodge"), nil, { Size = UDim2.fromOffset(175, 104), Position = UDim2.fromOffset(179, 0), BackgroundColor3 = Color3.fromRGB(93, 64, 34), Font = T.fontBold, TextSize = 20 })
	UI.cap(els.dodgeBtn, "dodge", "top", 52)
	els.trapBtn = UI.button(els.defense, L("trap"), nil, { Size = UDim2.fromOffset(150, 46), Position = UDim2.fromOffset(-250, -52), BackgroundColor3 = Color3.fromRGB(90, 50, 130), TextSize = 14, Visible = false })
	UI.cap(els.trapBtn, "trap", "left", 26)
	bigKey(els.parryBtn, "Parry") bigKey(els.dodgeBtn, "Dodge") bigKey(els.trapBtn, "Trap")
	-- opção "trocar os lados": a Esquiva fica à esquerda
	if settings().swapSides then els.parryBtn.Position, els.dodgeBtn.Position = els.dodgeBtn.Position, els.parryBtn.Position end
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
	els.qteBtn = UI.button(root, "", nil, { Size = UDim2.fromOffset(354, 54), Position = UDim2.new(1, -360, 1, -60), BackgroundColor3 = Color3.fromRGB(30, 110, 70), Font = T.fontBold, TextSize = 20, Visible = false, ZIndex = 8 })
	els.qteBtn.Selectable = false
	bound[#bound + 1] = Input.bindButton("Confirm", els.qteBtn)
	-- submenu: troca de lugar com os botões; com mais de 6 opções, rola
	els.sub = UI.new("ScrollingFrame", root, { Size = STRIP.size, Position = STRIP.pos, BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 5, ScrollBarImageColor3 = T.accent, ClipsDescendants = true })
	els.subGrid = UI.new("UIGridLayout", els.sub, { CellSize = UDim2.fromOffset(112, 49), CellPadding = UDim2.fromOffset(4, 5), SortOrder = Enum.SortOrder.LayoutOrder })
	-- Voltar fica sempre no mesmo lugar, fora da lista: com o baralho cheio ele ia parar lá embaixo, escondido
	els.back = UI.button(root, L("back"), function() menu = "main" C.refresh() end, { Size = UDim2.fromOffset(if Input.mode() == "keys" then 160 else 112, 44), Position = UDim2.new(1, -360, 1, -159), TextSize = 13, BackgroundColor3 = T.panel2, Visible = false, ZIndex = 6 })
	UI.cap(els.back, "back", "left", 20)
	keyTag(els.back, Input.keyName("Cancel"), "Cancel")
	-- avisos rápidos: seis frases prontas para o grupo, no mesmo lugar dos botões
	els.talkBtn = UI.button(root, "", function() C.toggleTalk() end, { Size = UDim2.fromOffset(52, 48), Position = UDim2.new(1, -58, 1, -164), BackgroundColor3 = Color3.fromRGB(52, 74, 110), Visible = false })
	UI.cap(els.talkBtn, "party", "mid", 28)
	keyTag(els.talkBtn, Input.keyName("Talk"), "Talk")
	-- quem assiste: de quem é a luta e a saída, no lugar dos botões
	if watching then
		els.watch = UI.panel(root, { Size = UDim2.fromOffset(300, 60), Position = UDim2.new(1, -306, 1, -66), BackgroundTransparency = 0.12 })
		els.watchName = UI.label(els.watch, two("Assistindo", "Watching"), { Size = UDim2.new(1, -134, 1, 0), Position = UDim2.fromOffset(12, 0), TextSize = 14, Font = T.fontBold })
		local out = UI.button(els.watch, two("Sair", "Leave"), function() C.stopWatching() end, { Size = UDim2.fromOffset(110, 48), Position = UDim2.new(1, -116, 0, 6) })
		out:SetAttribute("PadFirst", true)
	end
	-- flash de tela
	els.flash = UI.frame(g, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, ZIndex = 40 })
end

local flashes = { 0, 0, 0 } -- quando foram os três últimos clarões: nunca mais de 3 por segundo
local function flashScreen(color: Color3, alpha: number)
	if not els.flash or os.clock() - flashes[1] < 1 then return end
	flashes = { flashes[2], flashes[3], os.clock() }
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
	amount *= settings().shake or 1
	shakeAmt = math.max(shakeAmt, amount)
end
local function punch(deg: number)
	deg *= settings().shake or 1
	punchAmt = math.max(punchAmt, deg)
end
-- centro do desenho do inimigo (de onde saem as faíscas e o aviso de golpe)
local function enemyCenter(): Vector3?
	local part = view.enemyPart :: BasePart?
	if not part then return nil end
	return part.Position + Vector3.new(0, (view.enemySize or 2.5) * 0.28 + (view.lift or 0), 0) -- mesmo StudsOffset do sprite; lift = pulo de Procurado
end
-- onde o golpe do inimigo encosta: na frente dele, na altura do peito da carta
local function contactPos(): Vector3
	local e = view.enemyPart :: BasePart?
	local c = view["card_" .. eyeId] :: BasePart?
	if not e then return view.center or Vector3.zero end
	local size = view.enemySize or 6
	local home = if c then view["home_" .. eyeId] or c.Position else nil
	if home then return Vector3.new(home.X + 2.4, home.Y + 0.6, e.Position.Z + 0.5) end
	return Vector3.new(e.Position.X - size * 0.42, e.Position.Y, e.Position.Z + 0.5)
end
-- quanto o inimigo anda no bote para a ponta do desenho encostar na carta sem tapar ela. front = a ponta, em tamanhos dele
local function reachOf(front: number): number
	local edge = -math.huge
	for id in shown do local h = view["home_" .. id] if h then edge = math.max(edge, h.X + 1.9) end end
	local most = if view.enemyBoss then 11.5 else 14
	if edge == -math.huge then -- nenhuma carta de pé: quem não pode sumir é a pessoa
		local r = userRig(eyeId)
		if not r or not r.root then return most end
		edge = r.root.Position.X + 2.2
	end
	return math.clamp((view.enemyHome :: Vector3).X - (view.enemySize or 5) * front - edge, 2, most)
end
local hsToken = 0
local function hitstop(ms: number)
	hitstopUntil = os.clock() + ms / 1000
	Animator.paused = true
	hsToken += 1
	local my = hsToken
	task.delay(ms / 1000, function() if hsToken == my then Animator.paused = false end end)
end
-- O limite de um texto que se ajusta sozinho (TextScaled) é em pontos da tela, e não cresce com a interface: no PC a mensagem ficava menor que a dica.
local function fitSize(o: Instance, n: number): number
	local sc = gui and gui:FindFirstChildOfClass("UIScale")
	return math.floor(n * (if sc then sc.Scale else 1) * UI.textK(o) + 0.5)
end
-- Lugar da mensagem do turno. Contra Chefe ela fica em cima dos heróis: no meio da tela tapava o rosto dele e o aviso do golpe.
-- A faixa escura cresce com a linha pequena.
local function placeMsg()
	local g = gui
	local sc = g and g:FindFirstChildOfClass("UIScale")
	if not sc then return end
	local wide = workspace.CurrentCamera.ViewportSize.X / sc.Scale
	local boss = view.enemyBoss == true
	els.fit.MaxTextSize = fitSize(els.banner, if boss then 27 else 30)
	local w = if boss then math.min(math.floor(wide * 0.5) - 16, 330) else 420
	local size = math.floor(14 * UI.textK(els.banner) + 0.5)
	local text = els.hint.Text
	local tall = if text == "" then 0 else TextService:GetTextSize(text, size, els.hint.Font, Vector2.new(if boss then w else wide, 1000)).Y + 4
	if boss then
		local y = (els.tlY or 6) + 56
		els.banner.Size, els.banner.Position = UDim2.fromOffset(w, 32), UDim2.fromOffset(8, y)
		els.band.Size, els.band.Position = UDim2.fromOffset(w + 16, 32 + tall), UDim2.fromOffset(0, y)
		els.hint.Size, els.hint.Position = UDim2.fromOffset(w, tall), UDim2.fromOffset(8, y + 28)
	else
		local mid, low = els.midX or 0, els.low or 0
		els.banner.Size, els.banner.Position = UDim2.new(1, 0, 0, 44), UDim2.new(0, mid, 0.17, low)
		els.band.Size, els.band.Position = UDim2.fromOffset(w, 40 + tall), UDim2.new(0.5, mid - w / 2, 0.17, 2 + low)
		els.hint.Size, els.hint.Position = UDim2.new(1, 0, 0, tall), UDim2.new(0, mid, 0.17, 40 + low)
	end
end
-- "Seu turno" diz o que tem de dizer e sai da frente das criaturas: os botões continuam à vista. Quem fica parado vê de novo
local sayN = 0
local function sayShow(on: boolean, secs: number)
	local k = if on then 0 else 1
	UI.tween(els.banner, secs, { TextTransparency = k, TextStrokeTransparency = math.max(k, 0.1) })
	UI.tween(els.hint, secs, { TextTransparency = k, TextStrokeTransparency = math.max(k, 0.2) })
	UI.tween(els.band, secs, { BackgroundTransparency = math.max(k, 0.15) })
end
local function sayRest(my: number, secs: number)
	task.delay(secs, function()
		if sayN ~= my or not els.banner or not els.banner.Parent then return end
		sayShow(false, 0.35)
		task.delay(14, function()
			if sayN ~= my or not els.banner or not els.banner.Parent then return end
			sayShow(true, 0.2)
			sayRest(my, 2.6)
		end)
	end)
end
local say: (string, Color3?, string?) -> ()
say = function(text: string, color: Color3?, hint: string?)
	if not els.banner then return end
	els.banner.Text = text
	els.banner.TextColor3 = if color == T.bad then ALERT else color or T.text
	-- com um cartaz aberto por cima, a frase (a regra dos andares do Poço) espera ele sair
	local under = hint ~= nil and Twist.poster()
	els.hint.Text = if under then "" else hint or ""
	placeMsg()
	local key = text .. "|" .. (if under then "..." else hint or "")
	if key == els.said then return end -- a tela repete a mesma mensagem muitas vezes no mesmo turno
	els.said = key
	sayN += 1
	sayShow(true, 0)
	if under then
		local my = sayN
		task.spawn(function()
			while sayN == my and Twist.poster() do task.wait(0.1) end
			if sayN == my and els.banner and els.banner.Parent then say(text, color, hint) end
		end)
	elseif text == L("yourTurn") then sayRest(sayN, if hint then 5 else 2.6) end
end
-- aviso grande que o "Seu turno" não apaga (Break, inimigo atordoado): pula na tela, segura e some sozinho.
-- Antes o QUEBRADO! ia no banner e era trocado no mesmo quadro pelo estado novo (0 quadros na tela).
local calloutLbl: TextLabel? = nil
local function callout(text: string, color: Color3, secs: number)
	if not gui or not els.root then return end
	if calloutLbl then calloutLbl:Destroy() end
	if color == T.bad then color = ALERT end
	-- acima da faixa do Overdrive (30) e abaixo do flash (40): Overdrive que quebra mostra os dois
	-- ocupa o lugar do "Seu turno" enquanto dura, para não tapar nomes nem rostos
	if els.banner then els.banner.Visible = false els.hint.Visible = false end
	local down = if els.banner then els.banner.Position.Y.Offset + 4 else 0 -- com a faixa de estados aberta, desce junto
	local mid = els.midX or 0 -- no meio do painel do inimigo, como o "Seu turno"
	local left = view.enemyBoss == true and els.banner ~= nil -- contra Chefe, no mesmo lugar da mensagem: em cima dos heróis
	local l = UI.label(gui :: ScreenGui, text, { Size = if left then UDim2.fromOffset(els.banner.Size.X.Offset, 52) else UDim2.new(1, -2 * math.abs(mid), 0, 52), Position = if left then els.banner.Position else UDim2.new(0, mid + math.abs(mid), 0.17, down - 4), TextXAlignment = Enum.TextXAlignment.Center, Font = T.fontBold, TextSize = 46, TextColor3 = color, TextStrokeTransparency = 0, ZIndex = 32 })
	calloutLbl = l
	-- frase comprida encolhe até caber em uma linha
	l.TextScaled = true
	UI.new("UITextSizeConstraint", l, { MaxTextSize = fitSize(l, 46), MinTextSize = 18 })
	-- faixa escura que some nas pontas: sem ela a fala do Chefe se perdia na lava
	local bg = UI.frame(gui :: ScreenGui, { Size = if left then l.Size + UDim2.fromOffset(16, 4) else UDim2.new(0.8, 0, 0, 56), Position = if left then l.Position - UDim2.fromOffset(8, 2) else UDim2.new(0.1, mid, 0.17, down - 6), BackgroundColor3 = T.ink, BackgroundTransparency = 0.25, ZIndex = 31 })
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

local function userName(userId: number): string
	for _, p in Players:GetPlayers() do if p.UserId == userId then return p.DisplayName end end
	return "?"
end
-- o que está acontecendo agora, para o professor da primeira luta (Controllers/Coach)
function C.peek(): any return { active = active, mode = mode, menu = menu, els = els, view = view, state = state, defense = defense, watching = watching, eyeId = eyeId, battleId = battleId } end

-- botões da base entram de baixo para cima, em 0,15 s (todos moram no mesmo lugar)
-- nome comprido cortado: num botão pequeno ele quebrava em três linhas
local function shortName(name: string): string
	local at = if (utf8.len(name) or 0) > 10 then utf8.offset(name, 10) else nil
	return if at then (name:sub(1, at - 1):gsub("%s+$", "")) .. "…" else name
end
-- os painéis da luta saem juntos, descendo e sumindo, em vez de um corte
local function hideHud()
	local r = els.root
	if not r or not r.Visible then return end
	UI.leave(r, 16, 0.2)
	r.Visible = false
end
local function slideIn(f: GuiObject)
	local home = els.strip :: UDim2
	f.Position = home + UDim2.fromOffset(0, 16)
	UI.tween(f, 0.15, { Position = home })
end
-- ===== Render =====
-- o elemento em desenho; só refaz quando muda
local function elIcon(slot: Frame, el: string?)
	if slot:GetAttribute("El") == el then return end
	slot:SetAttribute("El", el)
	slot:ClearAllChildren()
	if el then Icons.put(slot, el, slot.Size.X.Offset, UDim2.new(), 2) end
end
local SHIELD = Color3.fromRGB(160, 200, 255)
-- a letra do Estilo pula quando sobe; em S e SS ela pega fogo e uma borda fina acende em volta da tela (parada, sem piscar)
local function drawRank(st: any)
	local was = els.rankIdx or st.idx
	els.rankIdx = st.idx
	els.rank.Text = st.rank
	els.rank.TextSize = if #st.rank > 1 then 24 else 36 -- "SS" passava por cima da palavra Estilo
	local top = if st.rank == "S" or st.rank == "SS" then st.rank else nil
	els.rank.TextColor3 = if top then Color3.new(1, 1, 1) else Result.Rank[st.rank] or T.text
	els.rank.TextStrokeTransparency = if top then 0.1 else 1
	els.rankBar.set(st.frac or 0)
	Music.setRank(st.idx)
	if st.idx > was then
		local sc = els.rank:FindFirstChildOfClass("UIScale") or UI.new("UIScale", els.rank)
		sc.Scale = 1.7
		UI.tween(sc, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		Sfx.play("reveal", 0, 0.4, 0.75 + st.idx * 0.12)
	end
	if top == els.rankTop then return end
	els.rankTop = top
	for _, k in { "medal", "rim" } do if els[k] then els[k]:Destroy() els[k] = nil end end
	if not top then return end
	els.medal = Flame.ui(els.tl, UDim2.fromOffset(44, 40), UDim2.fromOffset(4, 8), if top == "SS" then Flame.VIOLET else Flame.WARM, 1)
	local rim = UI.frame(gui :: ScreenGui, { Size = UDim2.new(1, 8, 1, 8), Position = UDim2.fromOffset(-4, -4), BackgroundTransparency = 1, ZIndex = 1 })
	local line = UI.stroke(rim, Result.Rank[top], 4)
	line.Transparency = 1
	UI.tween(line, 0.3, { Transparency = 0.35 })
	els.rim = rim
end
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
	if t.echo then Icons.put(b, "k_echo", 14, UDim2.fromOffset(8 + t.ap * 12, 6), 4) end -- o Eco tirou 1 AP daqui
	local m = if t.power > 0 then El.multiplier(t.element, foe) else 1
	if m ~= 1 then
		UI.label(b, if m > 1 then two("▲ FORTE", "▲ STRONG") else two("▼ FRACA", "▼ WEAK"), { Size = UDim2.new(1, -10, 0, 12), Position = UDim2.fromOffset(4, 8), Font = T.fontBold, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = if m > 1 then T.good else T.bad, TextStrokeTransparency = 0.4, ZIndex = 3 })
	end
end
-- Primeira aula: um botão de cada vez. No 1º inimigo só o Atacar; Cartas entra quando há AP para gastar, o Selo quando dá para prender,
-- Frasco e Overdrive quando servem. Mirar, Tática, Estilo e Turno ficam para a primeira luta de verdade. Na aula refeita nada se esconde.
local function lessonButtons(s: any, canAct: boolean, burst: boolean, thirst: boolean)
	if not s.teach then return end
	local on = view.taught
	if not on then on = { attack = true } view.taught = on end
	if s.wave == 2 then on.from = on.from or s.turn end
	if canAct then
		local function open(name: string, now: boolean)
			if not now or on[name] then return end
			on[name] = true
			-- estreia: salta e toca
			local b = els["b_" .. name]
			local sc = b:FindFirstChildOfClass("UIScale") or UI.new("UIScale", b)
			sc.Scale = 0.5
			UI.tween(sc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
			Sfx.play("reveal", 0, 0.7, 1.15)
		end
		open("cards", s.wave == 2 and s.you.ap >= 2 and (view.parried == true or s.turn >= on.from + 2))
		open("seal", s.sealOk == true and s.you.seals > 0)
		open("flask", thirst)
		open("overdrive", burst and s.wave == 2)
	end
	for _, name in { "cards", "aim", "tactic", "flask", "seal", "overdrive" } do
		local b = els["b_" .. name]
		b.Visible = on[name] == true
		if not b.Visible then UI.off(b, true) end
	end
	-- a primeira captura: enquanto dá para prender, o Selo é o botão principal, e nenhum outro fica dourado. Sem a chance em %, que a aula não explica
	if on.seal then
		els.b_seal.Text = L("seal")
		local go = canAct and s.sealOk == true and s.you.seals > 0
		if go then UI.main(els.b_seal) UI.gold(els.b_flask, false) UI.gold(els.b_overdrive, false) else UI.gold(els.b_seal, false) end
	end
	els.tl.Visible = false
	-- o painel da pessoa cresce junto: vida e carta, depois AP, depois Overdrive
	local rows = (if s.wave == 2 then 1 else 0) + (if on.overdrive then 1 else 0)
	if els.rows == rows then return end
	els.rows = rows
	els.pips.Visible = rows > 0
	els.apTag.Visible = rows > 0
	els.od.frame.Visible = rows > 1
	els.odIcon.Visible = rows > 1
	local y = 28 + rows * 20 - (if rows == 2 then 2 else 0)
	els.cardName.Position = UDim2.fromOffset(30, y)
	els.hpC.frame.Position = UDim2.fromOffset(30, y + 17)
	els.cardEl.Position = UDim2.fromOffset(7, y + 8)
	els.you.Size, els.you.Position = UDim2.fromOffset(244, y + 38), UDim2.new(0, 6, 1, -44 - y)
end
local function lifeBar(hp: number, maxHp: number)
	Music.setLife(hp / maxHp) els.hpY.set(hp / maxHp) els.hpY.text(("%d / %d"):format(hp, maxHp))
end
function C.refresh()
	if not active or not state or not gui then return end
	local s = state
	local e, y = s.enemy, s.you
	els.enemyName.Text = Text.pick(e.name)
	els.enemyTag.Text = (if e.isBoss then L("boss") else (if e.elite then L("elite") .. " " .. L(e.elite) else "")) .. "  " .. L("lv") .. " " .. e.level
	local ed = e.elite and Enemies.Elites[e.elite]
	els.enemyTag.TextColor3 = if ed then (ed.color :: Color3):Lerp(Color3.new(1, 1, 1), 0.3) else T.dim
	els.hpE.set(e.hp / e.maxHp) els.hpE.text(("%d / %d"):format(e.hp, e.maxHp))
	-- quebrado: barra cheia dourada com texto escuro (antes ficava vazia e preta, parecia "sem postura")
	els.postE.set(if e.broken then 1 else e.posture / e.maxPosture) els.postE.text(if e.broken then L("broken") elseif e.posture >= e.maxPosture then "" else (L("posture") .. " " .. e.posture), e.broken) -- cheia, a barra já diz
	els.postE.fill.BackgroundColor3 = if e.broken then T.accent else Color3.fromRGB(190,144,82)
	local list: { { any } } = {}
	if e.shield and e.shield > 0 then list[1] = { "parry", L("shieldN"):format(e.shield), SHIELD } end
	local rule = s.rule and DailyRules.byId(s.rule)
	if rule then list[#list + 1] = { "star", Text.pick(rule.name), T.trap } end
	if (s.streak or 0) > 0 then list[#list + 1] = { "attack", ("%s %d  ·  +%d%%"):format(two("Sequência", "Streak"), s.streak, B.Streak.Hit * s.streak * 100 + 0.5), T.bad } end
	if e.status then
		local n = e.statusTurns or 1
		local left = n .. (if n == 1 then two(" turno", " turn") else two(" turnos", " turns"))
		list[#list + 1] = if e.status == "Mark" then { "aim", ("%s +%d%%  ·  %s"):format(L("Mark"), (B.Combat.MarkDamage - 1) * 100 + 0.5, left), T.accent }
			else { e.status, ("%s  ·  %s"):format(L(e.status), left), Cards.Elements[e.status] }
	end
	chips(els.chipsE, list)
	if els.groupN ~= #s.others then els.groupN = #s.others els.dock() end
	-- quantas linhas as etiquetas ocupam: o painel cresce com elas
	local rows, x = if #list > 0 then 1 else 0, 0
	for _, c in list do
		local w = 32 + (utf8.len(c[2]) or #c[2]) * 7
		if x > 0 and x + w > els.topW - 16 then rows += 1 x = 0 end
		x += w
	end
	els.topH = 70 + (if rows > 0 then rows * 20 - 2 else 0)
	els.top.Size = UDim2.fromOffset(els.topW, els.topH)
	-- a mensagem do meio desce junto, senão cai em cima do painel
	-- e em tela baixa (celular) ela começa logo depois do painel, não por cima da Postura
	-- o que o inimigo vai fazer: uma etiqueta embaixo do painel dele
	els.tagH = Big.tag(els.root, els, if mode ~= "result" and mode ~= "defense" and view.cut ~= s.turn then e.intent else nil, els.top.Position.X.Offset, 6 + els.topH + 3, els.topW, s.turn)
	local low = els.topH - 70 + (if rows > 0 then 2 else 0) + math.max(0, math.ceil(82 - workspace.CurrentCamera.ViewportSize.Y / (gui:FindFirstChildOfClass("UIScale") :: UIScale).Scale * 0.17)) + (els.tw or 0) + els.tagH -- els.tw = a plaquinha dos Procurados, embaixo do painel
	els.low = low
	placeMsg()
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
	if s.domain then list[#list + 1] = { s.domain.element, ("%s  ·  %d"):format(Text.pick(Domains[s.domain.element].name), s.domain.turns), Cards.Elements[s.domain.element] } end
	if y.instinct then list[#list + 1] = { "overdrive", ("%s +%d%%"):format(two("Instinto", "Instinct"), (B.Focus.InstinctDamage - 1) * 100 + 0.5), T.parry } end
	if (y.boon or 0) > 0 then list[#list + 1] = { "star", ("%s +%d%%"):format(two("Bênção", "Blessing"), (B.Combat.BoonDamage - 1) * 100 + 0.5), T.accent } end
	if y.hush then list[#list + 1] = { "k_hush", two("Próximo Parry ×2", "Next Parry ×2"), Keepsakes.Items.hush.color } end
	if (y.grit or 0) > 0 then list[#list + 1] = { "heart", ("%s +%d%%"):format(two("Garra", "Grit"), B.Combat.GritHP * y.grit * 100 + 0.5), T.good } end
	chips(els.chipsY, list)
	-- as Lembranças que vieram para esta luta
	local bag = table.concat(y.keeps or {}, ",")
	if els.keepKey ~= bag then
		els.keepKey, els.keepOf, els.keepList = bag, {}, {}
		els.keeps:ClearAllChildren()
		for _, id in y.keeps or {} do
			local k = Keepsakes.Items[id]
			if not k then continue end
			local big = if els.keepsCol then 20 else 18
			local p = UI.frame(els.keeps, { Size = UDim2.fromOffset(big, big), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = k.color:Lerp(T.ink, 0.74), BackgroundTransparency = 0.1 })
			UI.px(p, k.color:Lerp(T.ink, 0.3), 1, 4)
			Icons.put(p, k.icon, big - 4, UDim2.fromOffset(2, 2), 3)
			els.keepOf[id] = { plate = p, pop = UI.new("UIScale", p, { Scale = 1 }), color = k.color }
			table.insert(els.keepList, els.keepOf[id])
		end
		els.layKeeps()
	end
	-- fila comprida de etiquetas: o Voltar sobe para não tapar as últimas
	local wideY = 0
	for _, c in list do wideY += 32 + (utf8.len(c[2]) or #c[2]) * 7 end
	els.back.Position = UDim2.new(1, -360, 1, if wideY > 250 then -183 else -159)
	view.turnColor = view.turnColor or els.turn.TextColor3
	view.turnLeft = -1 -- o laço da tela escreve o turno e o tempo
	if mode ~= "player" and mode ~= "qte" then els.turn.Text = L("turn") .. " " .. math.max(1, s.turn) els.turn.TextColor3 = view.turnColor end
	drawRank(s.style)
	lifeBar(if view.left then math.min(view.left, y.hp) else y.hp, y.maxHp) -- no meio do combo vale o que a pessoa já sentiu
	if view.fell and mode == "player" and not y.downed then -- a conta do servidor não derrubou: levanta
		view.fell = nil
		local r = userRig(lp.UserId)
		if r then r.anim:setBase("idle") r.anim:play("appear") end
	end
	for i, pip in els.pipList do pip.BackgroundColor3 = if i <= y.ap then T.accent else Color3.fromRGB(40, 36, 60) pip.Hi.Visible = i <= y.ap end
	elIcon(els.enemyEl, e.element)
	els.od.set(y.overdrive / y.overdriveMax)
	els.od.text(if not grand() then "Overdrive" elseif y.overdrive >= y.overdriveMax then two("SUPREMO PRONTO!", "ULTIMATE READY!") else two("SUPREMO", "ULTIMATE"), y.overdrive >= y.overdriveMax)
	-- saiu do aperto: a borda vermelha e o coração vão embora
	if view.thread and gui and (y.downed or y.hp / y.maxHp >= B.Thread.Below) then Big.danger(gui, false) end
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
	local canAct = mode == "player" and not y.mainDone and not y.downed and not y.qte and not watching
	local hadActions = els.actions.Visible
	els.actions.Visible = (mode == "player" or mode == "wait") and menu ~= "none" and not y.downed and not watching
	local dis = UI.off
	dis(els.b_attack, not canAct) dis(els.b_cards, not canAct) dis(els.b_tactic, not canAct)
	-- alguém caiu: a Tática, onde fica o Levantar, acende
	local fallen = false
	for _, o in s.others do if o.canRevive then fallen = true end end
	UI.gold(els.b_tactic, canAct and fallen)
	dis(els.b_aim, not canAct or y.ap < 1 or y.aimShots >= y.aimMax)
	dis(els.b_flask, not canAct or y.flaskUsed or y.flask <= 0 or y.hp >= y.maxHp)
	els.b_flask.Text = L("flask") .. " " .. y.flask
	-- vida baixa e Frasco cheio: o botão que salva a luta chama
	local thirst = canAct and not y.flaskUsed and y.flask > 0 and y.hp / y.maxHp < 0.4
	UI.gold(els.b_flask, thirst)
	dis(els.b_seal, not canAct or not s.sealOk or y.seals <= 0)
	els.b_seal.Text = if e.isBoss then L("seal") else (L("seal") .. " " .. math.floor(s.captureChance * 100 + 0.5) .. "% (" .. y.seals .. ")")
	-- cartaz do mural: nunca. Fila da árvore: só na última. Nas outras lutas de passo o botão é o de sempre
	if (s.twist or view.well) and not s.sealOk then els.b_seal.Text = if Twist.isStep() then two("Só a última", "Last one only") else two("Sem Selo", "No Seal") end
	local burst = y.overdrive >= y.overdriveMax and front ~= nil and not front.fallen -- sem carta de pé não há quem solte
	dis(els.b_overdrive, not canAct or not burst)
	els.b_overdrive.BackgroundColor3 = if burst then Color3.fromRGB(196, 118, 30) else T.panel2
	UI.gold(els.b_overdrive, burst and not thirst) -- um dourado de cada vez: a vida vem antes
	if grand() then
		els.b_overdrive.Text = two("Supremo", "Ultimate")
		if burst and canAct and not view.burst then
			view.burst = true
			callout(two("SUPREMO PRONTO!", "ULTIMATE READY!"), T.accent, 1.3) Sfx.play("good") Sfx.play("reveal", 0, 1, 0.8)
		elseif not burst then view.burst = nil end
	end
	-- há o que interromper: a Mira chama (contra a Guarda ela fura)
	local it = e.intent
	UI.gold(els.b_aim, it ~= nil and not it.cut and canAct and not thirst and not burst and y.ap >= 1 and y.aimShots < y.aimMax and (it.id == "guard" or (it.need ~= nil and it.have < it.need)))
	lessonButtons(s, canAct, burst, thirst)
	-- submenu: só é refeito quando algo nele muda (a cada ação de um amigo chega um estado novo, e refazer perdia o toque e a seleção do controle)
	local chat = #s.others > 0 and not watching and (mode == "player" or mode == "wait")
	local talking = chat and view.talking == true
	local open = if talking then "talk" elseif canAct and (menu == "cards" or menu == "tactic") then menu else ""
	local key = open
	if open == "cards" then
		key ..= "|" .. y.ap .. "|" .. (e.status or "") .. e.element
		for _, t in y.techs do key ..= "|" .. t.idx .. t.ap .. t.name.en end
	elseif open == "tactic" then
		key ..= tostring(s.trapUseful) .. math.min(y.ap, B.Domain.AP) .. tostring(y.domain) .. (if s.domain then s.domain.element .. tostring(s.domain.turns > 1) else "")
		for _, c in y.deck do key ..= "|" .. c.species .. tostring(c.front) .. tostring(c.fallen) .. tostring(c.trap) end
		for _, o in s.others do key ..= "|" .. o.userId .. tostring(o.canRevive) end
	end
	local wasOpen = els.sub.Visible
	els.talkBtn.Visible = chat
	UI.gold(els.talkBtn, talking)
	els.trapBtn.Visible = y.trap and mode == "defense" and defense ~= nil and defense.canTrap
	local same = els.subKey == key
	els.subKey = key
	if not same then
		for _, c in els.sub:GetChildren() do if c:IsA("TextButton") then c:Destroy() end end
		els.sub.CanvasPosition = Vector2.zero
		els.picks = {} -- as opções abertas, na ordem das teclas 1 a 6
	end
	els.sub.Visible = open ~= ""
	els.back.Visible = open == "cards" or open == "tactic"
	local order = 0
	local function opt(text: string, cb: () -> (), color: Color3?, icon: string?): TextButton
		order += 1
		local b = UI.button(els.sub, text, cb, { TextSize = if icon then 12 else 14, TextWrapped = true, LineHeight = 1.05, LayoutOrder = order, BackgroundColor3 = color or T.panel2 })
		if icon then UI.cap(b, icon, "left", 22) end
		if order <= 6 then
			keyTag(b, tostring(order))
			if icon then (b:FindFirstChild("Key") :: TextLabel).Position = UDim2.fromOffset(-55, 1) end -- em cima do desenho: à direita encostava no texto
			els.picks[order] = function() if b.Active then Sfx.play("click", 0.05) cb() end end
		end
		return b
	end
	if same then
		-- nada mudou: as opções continuam as mesmas
	elseif open == "cards" then
		-- poucas opções: ocupam a altura toda
		els.subGrid.CellSize = UDim2.fromOffset(112, 104)
		for _, t in y.techs do
			local can = t.ap <= y.ap
			local b = opt("", function() menu = "main" fire("Tech", { idx = t.idx }) end, (Cards.Elements[t.element] :: Color3):Lerp(T.bg, 0.62))
			techFace(b, t, e.element, e.status)
			local tag = b:FindFirstChild("Key") :: TextLabel? -- em cima, à direita, fica FORTE ou FRACA
			if tag then tag.Position = UDim2.new(1, -69, 1, -20) end
			UI.off(b, not can)
		end
	elseif open == "tactic" then
		els.subGrid.CellSize = UDim2.fromOffset(112, 49)
		-- levantar quem caiu vem primeiro: no fim da lista ficava escondido
		for _, o in s.others do
			if o.canRevive then opt(L("revive") .. "\n" .. shortName(o.name), function() menu = "main" fire("Revive", { target = o.userId }) end, Color3.fromRGB(40, 90, 64), "heart") end
		end
		-- Domínio: o botão já diz o preço e o que ele faz. Some enquanto o mesmo está de pé
		local el = front and not front.fallen and Cards.Species[front.species].element
		if y.domain and el and not (s.domain and s.domain.element == el and s.domain.turns > 1) then
			local d = opt(("%s %d AP\n%s"):format(two("Domínio", "Domain"), B.Domain.AP, Text.pick(Domains[el].short)), function() menu = "main" fire("Domain") end, (Cards.Elements[el] :: Color3):Lerp(T.bg, 0.55), el)
			UI.off(d, y.ap < B.Domain.AP)
		end
		opt(L("wait"), function() menu = "main" fire("Wait") end, nil, "wait")
		for i, c in y.deck do
			if not c.front and not c.fallen then
				opt(L("swap") .. "\n" .. Text.pick(Cards.Species[c.species].name), function() menu = "main" fire("Swap", { idx = i }) end, nil, "swap")
			end
			-- só aparece quando este inimigo tem golpe especial, que é o que a armadilha responde
			if s.trapUseful and Cards.Species[c.species].trap and not c.fallen and not c.trap then
				local cost = B.Combat.TrapCost - (if Cards.Species[c.species].class == "Trapper" then 1 else 0)
				UI.off(opt(("%s %d AP\n%s"):format(two("Armar", "Trap"), cost, Text.pick(Cards.Species[c.species].name)), function() menu = "main" fire("Trap", { idx = i }) end, Color3.fromRGB(74, 48, 110), "trap"), y.ap < cost)
			end
		end
		-- mais de 6 opções: a fileira de baixo aparece um pouco, para mostrar que a lista rola
		if order > 6 then els.subGrid.CellSize = UDim2.fromOffset(112, 43) end
	elseif open == "talk" then
		-- avisos rápidos: também para quem já agiu ou caiu; some na hora de defender
		els.subGrid.CellSize = UDim2.fromOffset(112, 49)
		for i, line in QuickTalk do
			opt(two(line.pt, line.en), function()
				view.talking = false
				Net.fire("QuickMessage", { i = i })
				C.refresh()
			end, Color3.fromRGB(46, 62, 92), line.icon)
		end
	end
	if els.sub.Visible then
		els.actions.Visible = false
		if not wasOpen then slideIn(els.sub) end
	elseif els.actions.Visible and not hadActions then slideIn(els.actions) end
	if els.watchName then
		local who = userName(eyeId)
		els.watchName.Text = two("Assistindo\n", "Watching\n") .. who
		if mode == "player" then say(two("Turno de ", "Turn: ") .. who, T.dim) end
	elseif mode == "player" then
		if y.mainDone then say(if #s.others > 0 then L("waiting") else "", T.dim) elseif y.downed then say(L("down"), T.bad, if (y.revives or 0) > 0 then two("Um amigo pode te levantar.", "A friend can revive you.") else two("Você já foi levantado nesta luta. Torça pelo grupo!", "You were already revived this fight. Cheer for the party!")) 
		else
			-- quem nunca bebeu descobre o Frasco na hora do aperto, e não na tela de derrota
			local slot = Data.slot()
			local new = thirst and slot ~= nil and not slot.flags.usedFlask and not s.teach
			say(L("yourTurn"), T.text, if new then two("O Frasco cura e não gasta o turno.", "The Flask heals and won't use your turn.") elseif s.turn == 1 then firstHint else nil)
		end
	end
	Twist.refresh(s, open ~= "")
end

function C.toggleTalk()
	if not active or not state or watching or #state.others == 0 or not els.talkBtn or not els.talkBtn.Visible then return end
	view.talking = not view.talking
	C.refresh()
end
-- balão curto em cima de quem falou: a frase e o desenho dela
local function balloon(userId: number, i: number)
	local line = QuickTalk[i]
	if not line or not gui then return end
	if balloons[userId] then balloons[userId]:Destroy() end
	local text = two(line.pt, line.en)
	local cam = workspace.CurrentCamera
	local r = userRig(userId)
	local at = if r and r.root then r.root.Position + Vector3.new(0, 3.4, 0) else (view["spot_" .. userId] or view.center) + Vector3.new(0, 4, 0)
	local sc = (gui :: ScreenGui):FindFirstChildOfClass("UIScale")
	local k = if sc then sc.Scale else 1
	local w = 46 + #text * 8
	local v = cam:WorldToViewportPoint(at)
	local x = math.clamp(v.X / k, w / 2 + 8, cam.ViewportSize.X / k - w / 2 - 8)
	local f = UI.frame(gui :: ScreenGui, { Size = UDim2.fromOffset(w, 32), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(x, math.max(120, v.Y / k)), BackgroundColor3 = Color3.fromRGB(255, 244, 214), ZIndex = 20 })
	UI.px(f, T.accent)
	Icons.put(f, line.icon, 18, UDim2.fromOffset(8, 7), 21)
	UI.label(f, text, { Size = UDim2.new(1, -34, 1, 0), Position = UDim2.fromOffset(30, 0), Font = T.fontBold, TextSize = 14, TextColor3 = Color3.fromRGB(44, 30, 60), TextWrapped = false, ZIndex = 21 })
	local pop = UI.new("UIScale", f, { Scale = 0.4 })
	UI.tween(pop, 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
	Sfx.play("talk", 0.05, 1.2, 1.3)
	balloons[userId] = f
	task.delay(2.4, function()
		if not f.Parent then return end
		UI.tween(pop, 0.15, { Scale = 0 }).Completed:Wait()
		f:Destroy()
		if balloons[userId] == f then balloons[userId] = nil end
	end)
end
-- alguém no mapa quer entrar: cartão à esquerda, com tempo. Sem resposta, vale como "não"
local function askJoin(d: any)
	if not active or not gui or watching or d.battleId ~= battleId then return end
	if askCard then askCard:Destroy() askCard = nil end
	local f = UI.panel(gui :: ScreenGui, { Size = UDim2.fromOffset(212, 108), Position = UDim2.new(0, -230, 0, 116), ZIndex = 24 })
	askCard = f
	UI.tint(f, T.good)
	UI.label(f, two(("%s quer entrar!"):format(d.name), ("%s wants to join!"):format(d.name)), { Size = UDim2.new(1, -20, 0, 20), Position = UDim2.fromOffset(10, 6), Font = T.fontBold, TextSize = 14, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 25 })
	UI.label(f, two(("Nível %d. O inimigo ganha mais vida."):format(d.level), ("Level %d. The enemy gains more health."):format(d.level)), { Size = UDim2.new(1, -20, 0, 16), Position = UDim2.fromOffset(10, 26), TextSize = 11, TextColor3 = T.dim, TextWrapped = false, ZIndex = 25 })
	local function reply(ok: boolean)
		if askCard ~= f then return end
		askCard = nil
		Net.fire("JoinAnswer", { userId = d.userId, ok = ok })
		UI.tween(f, 0.18, { Position = UDim2.new(0, -230, 0, 116) }).Completed:Once(function() f:Destroy() end)
	end
	UI.button(f, two("Entra!", "Join!"), function() reply(true) end, { Size = UDim2.fromOffset(94, 46), Position = UDim2.fromOffset(10, 46), BackgroundColor3 = Color3.fromRGB(40, 100, 70), ZIndex = 25 })
	UI.button(f, two("Agora não", "Not now"), function() reply(false) end, { Size = UDim2.fromOffset(94, 46), Position = UDim2.fromOffset(108, 46), TextSize = 14, ZIndex = 25 })
	local bar = UI.frame(f, { Size = UDim2.new(1, -20, 0, 4), Position = UDim2.new(0, 10, 1, -10), BackgroundColor3 = T.good, ZIndex = 25 })
	UI.tween(bar, d.secs, { Size = UDim2.new(0, 0, 0, 4) }, Enum.EasingStyle.Linear)
	UI.tween(f, 0.22, { Position = UDim2.new(0, 8, 0, 116) }, Enum.EasingStyle.Back)
	Sfx.play("open")
	task.delay(d.secs, function()
		if askCard ~= f then return end
		askCard = nil
		UI.tween(f, 0.18, { Position = UDim2.new(0, -230, 0, 116) }).Completed:Once(function() f:Destroy() end)
	end)
end
-- resposta de quem pediu para entrar, ou tentou assistir
local JOIN: { [string]: { string } } = {
	asked = { "Pedido enviado para %s.", "Request sent to %s." }, wait = { "%s ainda está decidindo.", "%s is still deciding." },
	no = { "%s preferiu lutar sem ajuda.", "%s would rather fight alone." }, late = { "O 1º turno já passou. Dá para assistir!", "Turn 1 is over. You can still watch!" },
	crowd = { "Já tem gente demais assistindo.", "Too many people are watching." }, ["in"] = { "Você entrou na luta de %s!", "You joined %s's fight!" },
}
local function joinResult(d: any)
	local line = JOIN[d.why]
	if not line then return end
	local text = two(line[1], line[2])
	if text:find("%%s") then text = text:format(d.name or "?") end
	UI.toast(text, if d.ok or d.why == "asked" then T.good else T.text)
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
		local go = Pattern.GO_MS -- segura o golpe no alto e só solta no "já!"
		if ms < h.CueMs + 450 and ms < h.ImpactMs - go then return 0.55 * (ms - h.CueMs) / 450 end
		if ms < h.ImpactMs - go then return 0.55 end
		return 0.55 + 0.45 * math.clamp((ms - (h.ImpactMs - go)) / go, 0, 1)
	end
	return math.clamp((ms - h.CueMs) / span, 0, 1)
end

local HUSH = 1300 -- pausa (ms) que já é silêncio de Chefe: a mais longa das criaturas comuns é 1100
local function endDefenseSend()
	if not defense then return end
	local d = defense
	defense = nil
	if d.view then return end -- só olhando: não há o que responder
	Net.fire("CombatDefenseReport", { battleId = battleId, nonce = d.nonce, turn = d.turn, presses = d.presses })
end

-- faixa do Overdrive: sai sozinha depois de 1 s, ou antes, quando o inimigo começa o preparo do 1º golpe
local odStrip: Frame? = nil
local function odOut()
	local f = odStrip
	if not f then return end
	odStrip = nil
	if not f.Parent then return end
	UI.tween(f, 0.2, { Position = UDim2.new(-0.75, 0, 0, f.Position.Y.Offset) }).Completed:Wait()
	f:Destroy()
end
-- segundos até o 1º aviso de golpe da defesa em curso (nil se não há defesa)
local function secsToFirstCue(): number?
	local h = defense and defense.hits and defense.hits[1]
	if not h then return nil end
	return math.min(h.CueMs, h.FakeAtMs or h.CueMs) / 1000 - (os.clock() - defense.start)
end
-- Cada aviso de golpe tem som e forma próprios (Logic/Pattern.cues): círculo branco = comum, quadrado laranja = ele está segurando,
-- losango roxo = especial. O clarão branco é sempre o "já!", e nunca aparece na finta nem no especial. No mesmo instante a forma engrossa.
local CUE = { cue = { "ring", Color3.fromRGB(236, 240, 255) }, hold = { "hold", Color3.fromRGB(190,144,82) }, special = { "special", T.trap } } :: { [string]: { any } }
-- O golpe segurado e a finta são ditos por escrito nas duas primeiras vezes desta sessão, e aí o "JÁ!" aparece junto do clarão
local told: { [string]: number } = {}
local function explain(kind: string, i: number): boolean
	if defense.view or (told[kind] or 0) >= 2 then return false end
	told[kind] = (told[kind] or 0) + 1
	defense.told = i
	-- com "Menos clarão" o corpo não clareia: quem diz o "já!" é o desenho em volta, que engrossa
	if kind == "hold" then say(two("SEGUROU!", "HOLDING!"), Color3.fromRGB(190,144,82), if Animator.calm then two("Quadrado laranja: espere ele engrossar.", "Orange square: wait until it thickens.") else two("Quadrado laranja: espere o clarão.", "Orange square: wait for the flash."))
	else say(two("FINTA!", "FEINT!"), T.text, if Animator.calm then two("Nada em volta dele? Não aperte.", "Nothing around it? Don't press.") else two("Sem clarão, não aperte.", "No flash, no press.")) end
	return true
end
-- o inimigo avisou: número e nome do golpe da pessoa saem da frente. Eles duram 1,1 s e o primeiro aviso chega em 0,6 s
local function hushPopups()
	for _, q in floating do
		UI.tween(q.l, 0.15, { TextTransparency = 1 })
		UI.tween(q.rim, 0.15, { Transparency = 1 })
	end
	table.clear(floating)
	table.clear(recent)
end
local function warnHit(name: string, i: number)
	local an = view.enemyAn
	if name == "fake" then Sfx.play("fake") if an then an:play("windup") end
	elseif name == "unfake" then
		if an then an:play("idle") end -- a finta recua: o aviso de verdade vem depois
		explain("fake", i)
	elseif name == "go" then
		Sfx.play("go", 0, if defense.hits[i].Kind == "Delayed" then 1 else 0.55) if an then an:flash(0.12) end
		if defense.told == i then say(two("JÁ!", "NOW!"), T.parry) end
	elseif name == "dodge" then Sfx.play("gosp")
	else
		Sfx.play(name)
		if i == 1 then hushPopups() end
		if an then an:play("windup") end
		local look = CUE[name]
		if tells[i] then tells[i].destroy() end
		tells[i] = Fx.tell(look[1], look[2], (view.enemySize or 5) * (if not view.enemyBoss then 1.55 elseif name == "hold" then 1.2 else 1.35)) -- em volta do Chefe, um aviso maior saía da tela, e o canto do quadrado entrava atrás do PARRY
		-- golpe novo, mensagem nova: o "PARRY! +1 AP" do anterior ficava aceso até o fim do combo
		local said = name == "special" or defense.view or defense.told == i
		if not said and not (name == "hold" and explain("hold", i)) then say(L("defend"), T.bad) end
		if name == "special" then
			local at = enemyCenter()
			if at then Fx.burst(at, T.trap, 12, 12, { life = 0.45 }) end
			if not defense.view then say(two("GOLPE ESPECIAL!", "SPECIAL HIT!"), T.trap, if defense.canTrap then two("Solte a Armadilha, ou esquive.", "Spring the Trap, or dodge.") else two("Parry não segura. Esquive!", "Parry can't hold it. Dodge!")) end
		end
	end
end
-- o desenho do aviso anda com o inimigo e se fecha até o impacto; muda de cor quando a janela de resposta abre
local function drawTells(ms: number)
	local at = enemyCenter()
	for i, t in tells do
		local h = defense.hits[i]
		if not at or ms >= h.ImpactMs or defense.resolved[i] then
			t.destroy()
			tells[i] = nil
		else
			local special = h.Telegraph == "SpecialTrap"
			local open = ms >= h.ImpactMs - (if special then defense.windows.DodgeWindowMs else defense.windows.ParryWindowMs)
			t.set(at, progressOf(h, ms), if open and not defense.view then (if special then T.dodge else T.parry) else nil, ms >= h.ImpactMs - Pattern.GO_MS) -- engrossa junto do som do "já!"
		end
	end
end
local function onSeed(seed: any)
	if not active or seed.battleId ~= battleId then return end
	mode = "defense"
	view.talking = false
	clearTells()
	Music.setDefense(true)
	menu = "none"
	qte = nil
	els.qte.Visible = false
	els.qteBtn.Visible = false
	-- view = quem assiste ou está caído: vê o golpe sair, sem botão e sem resposta
	view.lunge, view.creep = nil, 0
	view.left, view.fell = nil, nil -- vida que a tela mostra enquanto a conta do servidor não chega; e se a pessoa já caiu na tela
	view.felt, view.blocked = {}, {} -- golpes deste combo que a pessoa já sentiu: { [golpe] = dano } e { [golpe] = quanto o Escudo segurou }
	defense = { view = seed.nonce == "", canTrap = seed.canTrap == true, nonce = seed.nonce, turn = seed.turn, presses = {}, hits = seed.hits, start = os.clock(), windows = seed.windows, hurt = seed.hurt, graze = seed.graze, hurts = seed.hurts, grazes = seed.grazes, hold = seed.hold, resolved = {}, duration = seed.durationMs, announced = {}, cues = Pattern.cues(seed.hits), cueAt = 1 }
	pattern = seed
	C.refresh()
	els.defense.Visible = not defense.view
	slideIn(els.defense)
	els.sub.Visible = false els.back.Visible = false
	els.actions.Visible = false
	els.trapBtn.Visible = defense.canTrap
	if defense.view then say("", T.text) else say(L("defend"), T.bad) end
	-- golpe pesado a caminho: aviso em cima dele, com som, além do desenho
	for _, h in seed.hits do
		if (h.Power or 1) >= 2 then
			local at = enemyCenter()
			if at then popup(at + Vector3.new(0, 2.5, 0), two("GOLPE PESADO!", "HEAVY HIT!"), T.bad, true, 1.2) end
			Sfx.play("warn")
			break
		end
	end
	if odStrip then local s = secsToFirstCue() if s then task.delay(math.max(0, s - 0.1), odOut) end end
end

local function selfPose(pose: string)
	local r = userRig(lp.UserId)
	if r then r.anim:play(pose) end
end
local function judgeNow(action: string, t: number)
	local d = defense
	if not d or d.view then return end
	if action == "TrapTrigger" and not d.canTrap then return end -- sem armadilha armada a tecla não faz nada
	local ms = (t - d.start) * 1000
	local function keep() table.insert(d.presses, { AtMs = ms, Action = action }) end
	local from = 0
	for i, h in d.hits do
		local close = h.ImpactMs + d.windows.LateGraceMs
		if ms <= close then
			if d.resolved[i] or ms <= from then
				-- toque a mais (ou atrasado, do golpe que passou): não é do próximo
				if action == "Dodge" and (d.late or 0) < #d.hits * 2 then d.late = (d.late or 0) + 1 keep() end
				return
			end
			keep()
			local r = J.judgePress({ ImpactMs = h.ImpactMs, Telegraph = h.Telegraph }, { AtMs = ms, Action = action :: any }, d.windows :: any, true)
			if r == "TooEarly" then
				d.tries = d.tries or {}
				d.tries[i] = (d.tries[i] or 0) + 1
				if d.tries[i] >= d.windows.TriesPerHit then d.resolved[i] = "TooEarly" Sfx.play("fake") end
				return
			end
			d.resolved[i] = r
			view.chain = if r == "Parry" then (view.chain or 0) + 1 else 0 -- aparar em sequência: cada um soa mais agudo e para mais
			local n = if grand() then math.max(1, view.chain) else 1
			if r == "Parry" then view.parried = true Sfx.play("parry", nil, nil, math.min(1.48, 1 + 0.08 * (n - 1))) flashScreen(T.parry, 0.32) sparks(T.parry, math.min(16, 6 + n * 2), contactPos()) Fx.ring(contactPos(), T.parry, 13) Fx.burst(contactPos(), T.parry, 18, 13, { dir = 1 }) hitstop(math.min(100, 55 + n * 15)) shake(0.7) punch(4) cardPush(lp.UserId) selfPose("parry") if view.enemyAn then view.enemyAn:play("hurt") end say(if n > 1 then "PARRY x" .. n .. "! +1 AP" else "PARRY! +1 AP", T.parry) -- sem clarão nele: branco é só o "já!" do próximo golpe
			elseif r == "PerfectDodge" then selfPose("dodge") punch(2)
				local rr = userRig(lp.UserId) if rr and rr.root then Fx.ring(rr.root.Position, T.dodge, 9) end Sfx.play("dodge") Sfx.play("perfect") flashScreen(T.dodge, 0.25) say(L("perfect"), T.dodge)
			elseif r == "Dodge" then selfPose("dodge") Sfx.play("dodge") say(two("Esquiva", "Dodge"), T.dodge)
			elseif r == "TrapSuccess" then Sfx.play("break_") Fx.ring(contactPos(), T.trap, 16) Fx.burst(contactPos(), T.trap, 24, 15) punch(5) flashScreen(T.trap, 0.5) hitstop(90) if view.enemyAn then view.enemyAn:play("hurt") end say(two("ARMADILHA!", "TRAP!"), T.trap)
			else Sfx.play("fake") end
			return
		end
		from = close + 250
	end
end

-- ===== QTE =====
-- o botão só manda apertar quando o risco está no verde. Antes e depois ele continua valendo o toque, só não grita
local function qteHot(hot: boolean)
	if not els.qteBtn then return end
	els.qteBtn.Text = if hot then L("nowQTE") else two("Espere o verde", "Wait for green")
	els.qteBtn.BackgroundColor3 = if hot then Color3.fromRGB(30, 110, 70) else T.panel2
	UI.gold(els.qteBtn, hot)
end
local function onQTE(seed: any)
	if not active or seed.battleId ~= battleId then return end
	mode = "qte"
	-- breath = Último Fôlego: quem caiu acerta um toque por rodada e o amigo com menos AP ganha 1
	qte = { nonce = seed.nonce, start = os.clock(), target = seed.targetMs, window = seed.windowMs, duration = seed.durationMs, sent = false, breath = seed.lastBreath == true, crit = seed.critMs }
	els.qte.Visible = true
	els.qteBtn.Visible = true
	slideIn(els.qte)
	els.sub.Visible = false els.back.Visible = false
	els.actions.Visible = false
	local w = (seed.windowMs * 2) / seed.durationMs
	els.qteZone.Size = UDim2.fromScale(w, 1)
	els.qteZone.Position = UDim2.fromScale(seed.targetMs / seed.durationMs - w / 2, 0)
	-- o centro do verde: faixa dourada com contorno (forma, além da cor)
	local mid = els.qteZone:FindFirstChild("Crit") or UI.frame(els.qteZone, { Name = "Crit", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = T.accent, ZIndex = 2 })
	if not mid:FindFirstChildOfClass("UIStroke") then UI.stroke(mid, T.ink, 2) end
	mid.Visible = seed.critMs ~= nil
	mid.Size = UDim2.new((seed.critMs or 0) / seed.windowMs, 0, 1, 6)
	qteHot(false)
	if qte.breath then say(L("lastBreath"), T.accent, two("Acerte no verde e dê 1 AP a um amigo.", "Hit the green to give a friend 1 AP.")) Sfx.play("reveal", 0, 0.7) else say("", T.text) end
end
local function qteSend(ms: number)
	if not qte or qte.sent then return end
	qte.sent = true
	local q = qte
	Net.fire("CombatQTEReport", { nonce = q.nonce, atMs = ms })
	local ok = math.abs(ms - q.target) <= q.window
	if ok and q.crit and math.abs(ms - q.target) <= q.crit then Sfx.play("crit") flashScreen(T.accent, 0.4) punch(3) sparks(T.accent, 10) say(two("NA MOSCA!", "BULLSEYE!"), T.accent)
	elseif ok then Sfx.play("perfect") flashScreen(T.good, 0.3) say(two("PERFEITO!", "PERFECT!"), T.good) else Sfx.play("fake") say(if q.breath then two("Quase! No próximo turno tem outro.", "So close! Another one next turn.") else "...", T.dim) end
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
-- alguém do lado da pessoa levou um golpe: número, pose de dor, corte e faísca
local function ouch(userId: number, amount: number, note: string?)
	popup(worldPosOfUser(userId), "-" .. amount .. (note or ""), T.bad)
	local r = userRig(userId)
	if r then
		r.anim:play("hurt") r.anim:flash(0.07)
		if r.root then Fx.slash(r.root.Position + Vector3.new(0.5, 0, 0.5), T.bad, 8, true) Fx.burst(r.root.Position, T.bad, 9, 9, { dir = -1 }) end
	end
	Sfx.play("hit", 0.05)
	if userId == lp.UserId then shake(1.1) hitstop(60) Sfx.play("grunt", 0.08) end
end
-- O golpe entrou: a pessoa sente NA HORA, golpe por golpe. Antes o número e a barra só vinham depois do último, todos juntos.
-- O dano (hurt; graze = errou a Esquiva) veio do servidor junto com o combo. A conta de verdade chega no fim, acerta a barra, e onFx não repete o que já doeu
local function feelHit(i: number)
	local d, y = defense, state and state.you
	if not d or not y then return end
	view.chain = 0
	local amount = if d.graze and J.tried(d.presses, d.hits[i].ImpactMs, "Dodge") then (d.grazes and d.grazes[i]) or d.graze else (d.hurts and d.hurts[i]) or d.hurt or 0
	d.guard = d.guard or y.shield or 0
	local held = if d.hurt then math.min(d.guard, amount) else d.guard
	d.guard -= held
	if held > 0 then
		if d.hurt then view.blocked[i] = held popup(worldPosOfUser(lp.UserId) + Vector3.new(0, 1, 0), two("ESCUDO -", "SHIELD -") .. held, SHIELD) end
		if held >= amount then flashScreen(SHIELD, 0.25) Sfx.play("fake", 0, 1.4, 0.7) say(two("O Escudo segurou!", "The Shield held!"), SHIELD) return end
	end
	flashScreen(T.bad, 0.35)
	say(L("hitTaken"), T.bad)
	if not d.hurt then shake(1) Sfx.play("hit") return end
	amount -= held
	view.felt[i] = amount
	view.left = math.max(if d.hold then 1 else 0, (view.left or y.hp) - amount)
	lifeBar(view.left, y.maxHp)
	ouch(lp.UserId, amount)
end
-- A vida acabou no meio do combo: a pessoa cai agora, e não com o corpo em pé esperando o último golpe. A resposta vai já, o servidor refaz a conta
-- e encerra. Em grupo, quem caiu assiste ao resto. ending = era o último golpe, a resposta sai em seguida de qualquer jeito
local function fall(ending: boolean)
	local d = defense :: any
	view.fell = true
	clearTells()
	els.defense.Visible = false
	say(L("down"), T.bad)
	Sfx.play("bad")
	local r = userRig(lp.UserId)
	if r then r.anim:setBase("down") r.anim:play("down") end
	if ending then return end
	local id, msg = battleId, { battleId = battleId, nonce = d.nonce, turn = d.turn, presses = d.presses, fell = true }
	Net.fire("CombatDefenseReport", msg)
	-- garantia: se o servidor não concordou com a queda, a resposta inteira vai na hora de sempre
	task.delay(math.max(0, d.duration / 1000 - 0.2 - (os.clock() - d.start)), function()
		if active and battleId == id and view.answered ~= msg.nonce then Net.fire("CombatDefenseReport", { battleId = id, nonce = msg.nonce, turn = msg.turn, presses = msg.presses }) end
	end)
	if state and #state.others > 0 then d.view = true else defense = nil mode = "wait" end
end
-- um instante depois do golpe: a Esquiva atrasada ainda alivia, e só então se sabe se ele derrubou
local function settle(i: number, ending: boolean)
	local d = defense :: any
	local felt = view.felt[i]
	if not felt or d.announced["s" .. i] or view.fell then return end
	d.announced["s" .. i] = true
	local graze = (d.grazes and d.grazes[i]) or d.graze
	if graze and felt > graze and not view.blocked[i] and J.tried(d.presses, d.hits[i].ImpactMs, "Dodge") then
		view.felt[i] = graze
		view.left = math.min(view.left + felt - graze, state.you.hp)
		lifeBar(view.left, state.you.maxHp)
	end
	if view.left <= 0 then fall(ending) end
end
local enemySparkPos = enemyCenter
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
	local v = view -- se outra luta começar no meio, esta cena termina na conta dela
	local full = v.enemyFull or bb.Size
	v.enemyFull = full
	v.seals = (v.seals or 0) + 1
	v.sealUntil = os.clock() + SEAL_SECS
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
		v.seals -= 1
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
			if alive() and mode ~= "result" and v.seals <= 0 then
				bb.Enabled = true
				UI.tween(bb, 0.2, { Size = full }, Enum.EasingStyle.Back)
				if view.enemyAn then view.enemyAn:play("appear") end
			end
		end
		card.destroy()
	end)
end
-- cada espécie chama num tom: as pesadas falam grosso, as ligeiras fininho
local VOICE = { Tank = 0.62, Duelist = 1.1, Mage = 0.95, Support = 1.22, Trapper = 0.8 } :: { [string]: number }
local function voiceOf(species: string): number
	local sp = Cards.Species[species]
	local n = 0
	for i = 1, #species do n += species:byte(i) end
	return (sp and VOICE[sp.class] or 1) * (0.92 + (n % 7) * 0.03)
end
-- Uma Lembrança agiu: o desenho dela salta no canto, o nome aparece em cima de quem a carrega e, nas que batem, o golpe é visto
local function keepScene(ev: any)
	local k = Keepsakes.Items[ev.id]
	if not k then return end
	local at = worldPosOfUser(ev.userId)
	local mine = if ev.userId == eyeId and els.keepOf then els.keepOf[ev.id] else nil
	if mine and mine.plate.Parent then
		mine.pop.Scale = 1.9
		UI.tween(mine.pop, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
		UI.tint(mine.plate, T.accent) UI.tint(mine.plate, k.color:Lerp(T.ink, 0.3), 1)
	end
	local name = Text.pick(k.name)
	local n = ev.n or 1
	local foe = enemySparkPos()
	if ev.id == "spark" and foe then
		-- um estalo por Parry, um atrás do outro
		local battle = battleId
		for i = 1, math.min(n, 4) do
			task.delay((i - 1) * 0.12, function()
				if not active or battleId ~= battle then return end
				Fx.bolt(at - Vector3.new(-1.5, 3.4 - i * 0.5, 0), foe, "Lightning", k.color, 0.12)
				Fx.burst(foe, k.color, 6, 9)
				Sfx.play("perfect", 0.06, 0.45, 1.5 + i * 0.1)
			end)
		end
		popup(at, name .. (if n > 1 then " ×" .. n else ""), k.color)
	elseif ev.id == "cat" then popup(at, "+" .. n .. " AP", k.color, true) Fx.ring(at - Vector3.new(0, 7.4, 0), k.color, 8) Sfx.play("reveal", 0.04, 0.6, 1.5)
	elseif ev.id == "rush" and foe then
		popup(at, name .. " ×" .. Keepsakes.Num.rush, k.color, true)
		task.delay(0.14, function() if active then Fx.ring(foe, k.color, 15) Fx.burst(foe, k.color, 16, 14) shake(1) punch(3) end end)
		Sfx.play("dodge", 0.02, 1, 0.8)
	elseif ev.id == "pebble" and foe then popup(foe + Vector3.new(0, 2.4, 0), name .. "!", k.color, true) Sfx.play("hit", 0.02, 0.8, 1.6)
	elseif ev.id == "stub" then
		popup(at + Vector3.new(0, 1.4, 0), name .. "!", k.color, true)
		Fx.burst(at - Vector3.new(0, 7, 0), k.color, 20, 11, { up = true, life = 1 }) Fx.ring(at - Vector3.new(0, 7.4, 0), k.color, 12) Sfx.play("good")
	elseif ev.id == "hush" then
		if ev.n then popup(at, name .. " ×2", k.color, true) Fx.ring(at - Vector3.new(0, 4, 0), k.color, 11) Sfx.play("perfect", 0.02, 0.8, 0.7) else popup(at, two("Psiu...", "Shh..."), k.color) end
	elseif ev.id == "broth" then popup(at, name .. "!", k.color) Fx.ring(at - Vector3.new(0, 7.4, 0), k.color, 10) Sfx.play("seal", 0.02, 0.7)
	elseif ev.id == "echo" then popup(at + Vector3.new(0, 1.4, 0), name .. "  -1 AP", k.color) Sfx.play("reveal", 0.02, 0.5, 0.8) task.delay(0.16, function() Sfx.play("reveal", 0.02, 0.25, 0.8) end)
	else popup(at + Vector3.new(0, 1.2, 0), name .. "!", k.color) Sfx.play("reveal", 0.04, 0.5, 1.3) end
end
local onFx: (any) -> ()
local dolly: (any, number, number) -> ()
-- o que Lib/Supreme precisa desta luta
local function bigEnv(): any
	local mine = battleId
	return { gui = gui, view = view, els = els, dolly = dolly, shake = shake, punch = punch, hitstop = hitstop, flash = flashScreen, settings = settings, voice = voiceOf,
		alive = function() return active and battleId == mine end,
		result = function() return mode == "result" end,
		cardPos = function(id: number) local c = view["card_" .. id] return if c then c.Position else worldPosOfUser(id) - Vector3.new(-2, 4, 0) end }
end
local ROAR = { boss1 = 1, boss2 = 0.82, boss3 = 1.3 } :: { [string]: number } -- o tom do rugido de cada Chefe
-- o Chefe muda de fase: o golpe termina de bater, ele ruge, a arena e a música viram, e a fala aparece com a câmera no rosto dele
-- (CutsceneController desenha as faixas). O servidor segura o próximo golpe até a cena acabar: BalanceConfig.Combat.StageScene
local function stageScene(n: number, after: number)
	local mine, boss = battleId, state and state.enemy.bossId
	view.stageAt = n
	task.delay(after, function()
		if not active or battleId ~= mine or n == Scene.stage() then return end
		Scene.setStage(n)
		Music.setStage(n)
		Sfx.play("break_") Sfx.play("roar", 0.02, 1, ROAR[boss] or 1)
		if view.enemyAn then view.enemyAn:flash(0.25) end
		local def = boss and Enemies.Bosses[boss]
		local line = def and def.phases[n] and def.phases[n].line
		if line and C.onStage then C.onStage(Text.pick(def.name), Text.pick(line)) else shake(1.6) end
	end)
end
-- faixa da carta que entra em cena (Overdrive e Domínio): só do lado do jogador (até ~62% da largura), porque a defesa começa logo depois
-- e o inimigo, à direita, precisa ficar à vista. Sai sozinha antes do primeiro aviso de golpe.
-- secs = quanto fica na tela quando não há golpe vindo (o Domínio segura o golpe dele no servidor, e dá para ler o efeito)
local function cardStrip(ev: any, title: string, sub: string?, color: Color3, back: Color3, secs: number?)
	if odStrip then odStrip:Destroy() odStrip = nil end
	-- no alto à esquerda, logo abaixo do painel do inimigo: no meio da tela ela tapava o Treinador e a carta bem na hora em que a carta brilha
	local y = 14 + (els.topH or 70) + (els.tw or 0)
	local f = UI.panel(gui :: ScreenGui, { Size = UDim2.new(0.46, 0, 0, 58), Position = UDim2.new(-0.75, 0, 0, y), Rotation = -3, BackgroundColor3 = back, ZIndex = 30 })
	odStrip = f
	if sub then
		UI.label(f, sub, { Size = UDim2.new(1, -110, 0, 25), Position = UDim2.fromOffset(104, 30), Font = T.fontBold, TextSize = 13, TextColor3 = T.text, ZIndex = 31 })
	end
	local name = UI.label(f, title, { Size = UDim2.new(1, -116, 0, if sub then 28 else 58), Position = UDim2.fromOffset(104, if sub then 3 else 0), Font = T.fontBold, TextSize = 28, TextScaled = true, TextColor3 = color, TextWrapped = false, ZIndex = 31 })
	UI.new("UITextSizeConstraint", name, { MaxTextSize = fitSize(name, if sub then 28 else 34), MinTextSize = 14 })
	local hold = UI.frame(f, { Size = UDim2.fromOffset(54, 54), Position = UDim2.fromOffset(18, 2), BackgroundTransparency = 1, ZIndex = 31 })
	Animator.new(hold, { kind = "creature", species = ev.species, shiny = ev.shiny == true }):track():play("attack")
	Sfx.play("cry", 0.02, 1.6, voiceOf(ev.species) * 0.85)
	UI.tween(f, 0.25, { Position = UDim2.new(-0.02, 0, 0, y) }, Enum.EasingStyle.Back)
	local s = secsToFirstCue()
	local stay = secs or 1
	task.delay(if s then math.clamp(s - 0.1, 0.3, stay) else stay, function() if odStrip == f then odOut() end end)
end
onFx = function(ev: any)
	if not active then return end
	local ty = ev.type
	-- o golpe que derruba uma criatura comum: o resultado e a queda dela esperam o golpe final (o dano chega antes do fim da luta)
	local last = ty == "damage" and ev.target == "enemy" and ev.kill == true and grand() and not view.enemyBoss
	-- o Supremo está em cena: o que ele causa só aparece quando o golpe bate
	local due = (view.hitAt or 0) - os.clock()
	if due > 0 and (ty == "break" or ty == "attack" or ty == "reaction" or ty == "foeDown" or ty == "nextFoe" or ty == "enemyStunned" or ty == "heal" or ty == "shieldSelf" or (ty == "damage" and ev.target == "enemy")) then
		local mine = battleId
		if last then view.finished = view.enemyPart view.sealUntil = os.clock() + due + Big.finishTime() end
		ev.late = true
		task.delay(due + (if ty == "damage" then 0 else 0.05), function() if battleId == mine then onFx(ev) end end)
		return
	end
	local later = Twist.defer(ev) -- a pose do Procurado acaba antes da quebra
	if later > 0 then
		ev.held = true
		local mine = battleId
		task.delay(later, function() if battleId == mine and mode ~= "result" then onFx(ev) end end)
		return
	end
	-- o servidor manda o dano junto com o golpe; aqui o dano espera o golpe chegar (3 quadros a 22 por segundo)
	if not ev.late and ((ty == "damage" and ev.target == "enemy" and (ev.kind == "basic" or ev.kind == "tech" or ev.kind == "aim")) or (ty == "break" and mode ~= "defense")) then
		ev.late = true
		if ty == "damage" then view.lastHit = os.clock() if ev.kind == "tech" then view.lastTech = os.clock() end end
		local mine = battleId
		-- técnica: o dano espera o projétil chegar
		local wait = if ev.kind == "tech" or (ty == "break" and os.clock() - (view.lastTech or 0) < 0.1) then 0.3 else 0.136
		if last then view.finished = view.enemyPart view.sealUntil = os.clock() + wait + Big.finishTime() end
		task.delay(wait, function() if battleId == mine then onFx(ev) end end)
		return
	end
	local enemyPos = (view.enemyHome or Vector3.zero) + Vector3.new(0, 1 + (view.enemySize or 6) * 0.3, 0)
	if ty == "damage" then
		if ev.target == "enemy" then
			if ev.blocked then popup(enemyPos, L("blocked"), T.dim) Sfx.play("fake")
			elseif ev.amount > 0 then
				local big = ev.qte or ev.kind == "counter"
				local over = enemyPos + Vector3.new(0, (view.enemySize or 5) * 0.2, 0)
				-- o número cresce com o pedaço de vida que o golpe levou (1x a 1,8x)
				local grow = if not grand() then 1 elseif last then 1.6 else 1 + math.clamp((ev.frac or 0) * 2.5, 0, 0.8)
				if ev.supreme and grand() then Big.sum(bigEnv(), ev.amount, over, popup) -- cinco números que somam o golpe
				else popup(over, tostring(ev.amount), if ev.advantage or big then T.accent else T.text, big, grow) end -- acima do meio do corpo, fora do anel
				if grand() and (ev.frac or 0) > 0.2 and not ev.kill then Big.recoil(bigEnv()) end
				Sfx.play("hit", 0.08)
				if view.enemyAn then view.enemyAn:flash(0.07) view.enemyAn:play("hurt") end
				local at = enemySparkPos() or enemyPos
				if ev.kind == "tech" then
					local col2 = view.techColor or T.accent
					Fx.burst(at, col2, 20, 13) Fx.ring(at, col2, 11) punch(2.5)
				elseif ev.kind == "counter" then Fx.slash(at, T.parry, 11) Fx.burst(at, T.parry, 22, 14) punch(4)
				elseif ev.kind == "aim" then Fx.burst(at, T.accent, 8, 8)
				elseif ev.kind == "domain" then Fx.burst(at, elColor(ev.element), 22, 14) Fx.ring(at, elColor(ev.element), 13) punch(3)
				elseif ev.kind == "basic" then Fx.slash(at, Color3.fromRGB(255, 236, 190), 9) Fx.burst(at, Color3.fromRGB(255, 214, 140), 8, 9) end
				hitstop(if ev.kind == "counter" then 90 elseif ev.kind == "tech" then 60 else 45)
				shake(if ev.kind == "counter" then 1.2 else 0.5)
			end
			-- o último golpe: o mundo para e a criatura voa. Na luta do mural o corpo é da cena dela: só a parada e o nome
			if last then
				view.finished = view.enemyPart
				view.sealUntil = os.clock() + Big.finish(bigEnv(), { element = ev.element or (state and state.enemy.element), perfect = ev.kind == "counter" or ev.kind == "bolt" or ev.kind == "spark", stay = Twist.on() })
			end
		else
			if ev.target == lp.UserId and ev.hitIndex and view.felt and view.felt[ev.hitIndex] then view.felt[ev.hitIndex] = nil return end -- já doeu na hora do impacto
			if ev.target == lp.UserId then flashScreen(T.bad, 0.35) end
			ouch(ev.target, ev.amount, if ev.reflect then two(" devolvido", " reflected") else nil)
		end
	elseif ty == "heal" then
		popup(worldPosOfUser(ev.target), "+" .. ev.amount, T.good)
		if not ev.passive then Fx.burst(worldPosOfUser(ev.target) - Vector3.new(0, 4, 0), T.good, 14, 9, { up = true, life = 0.9 }) end
		if not ev.passive then Sfx.play("good") end -- a cura pequena de cada rodada é silenciosa
	elseif ty == "shieldSelf" then popup(worldPosOfUser(ev.userId), two("ESCUDO ", "SHIELD ") .. ev.amount, Color3.fromRGB(160, 200, 255)) Fx.ring(worldPosOfUser(ev.userId) - Vector3.new(0, 3.6, 0), Color3.fromRGB(160, 200, 255), 10) Sfx.play("seal")
	elseif ty == "captured" then
		-- a cena do Selo já mostra
	elseif ty == "keep" then keepScene(ev)
	elseif ty == "heart" then
		popup(worldPosOfUser(ev.target) + Vector3.new(0, 1.4, 0), two("Coração Firme!", "Steady Heart!"), T.good, true)
		Fx.burst(worldPosOfUser(ev.target) - Vector3.new(0, 3, 0), T.good, 18, 11, { up = true, life = 1 }) Sfx.play("good")
	elseif ty == "instinct" then
		popup(worldPosOfUser(ev.userId) + Vector3.new(0, 1.4, 0), two("Instinto!", "Instinct!"), T.parry)
		Fx.ring(worldPosOfUser(ev.userId) - Vector3.new(0, 3.6, 0), T.parry, 10) Sfx.play("perfect", 0, 0.6)
	elseif ty == "joined" then
		-- chegou mais alguém: todos mudam de lugar, e as cartas vão atrás
		if ev.userId ~= lp.UserId then UI.toast(two(ev.name .. " entrou na luta!", ev.name .. " joined the fight!"), T.good) end
		Sfx.play("open")
		local mine = battleId
		task.delay(0.35, function()
			if not active or battleId ~= mine or not state then return end
			for id in table.clone(shown) do dropCard(id) end
			syncCards(state)
		end)
	elseif ty == "absorbed" and ev.target == lp.UserId and ev.hitIndex and view.blocked and view.blocked[ev.hitIndex] then view.blocked[ev.hitIndex] = nil
	elseif ty == "absorbed" then popup(worldPosOfUser(ev.target) + Vector3.new(0, 1, 0), two("ESCUDO -", "SHIELD -") .. ev.amount, SHIELD)
	elseif ty == "say" then balloon(ev.userId, ev.i)
	elseif (ty == "twist" or ty == "sealNo" or ty == "foeDown" or ty == "nextFoe") and Twist.event(ev) then
		-- Procurado: Lib/TwistActs já desenhou
	elseif ty == "foeDown" and view.finished == view.enemyPart then
		-- o golpe final já mostrou a queda
	elseif ty == "foeDown" then
		-- aula: o primeiro caiu e se desfaz
		local part, an = view.enemyPart :: BasePart?, view.enemyAn
		Sfx.play("good")
		if an then an:setBase("down") if an.pose ~= "hurt" then an:play("down") end end
		local mine = battleId
		task.delay(0.7, function()
			local bb = part and part.Parent and part:FindFirstChildOfClass("BillboardGui")
			if not active or battleId ~= mine or not part or not bb then return end
			Fx.burst(part.Position + Vector3.new(0, 0.4, 0), elColor(state and state.enemy.element), 22, 9, { up = true, life = 1 })
			UI.tween(bb, 0.22, { Size = UDim2.fromScale(bb.Size.X.Scale * 0.2, bb.Size.Y.Scale * 1.2) }).Completed:Once(function() bb.Enabled = false end)
		end)
	elseif ty == "nextFoe" then
		-- e o segundo chega, maior e com pressa
		seatEnemy(ev.enemy)
		local part = view.enemyPart :: BasePart
		part.Position = (view.enemyHome :: Vector3) + Vector3.new(9, 0, 0) -- entra correndo: o laço da tela traz até o lugar
		Fx.dust(part.Position - Vector3.new(0, 1, 0), -1, 10)
		Sfx.play("open") Sfx.play("cry", 0.02, 1.2, voiceOf(ev.enemy.species) * 0.8) shake(0.6)
		callout(two("Vem outro aí!", "Here comes another!"), T.bad, 1.1)
	elseif ty == "inventoryFull" then
		if ev.userId == lp.UserId then UI.toast(two("Coleção cheia. Funda ou solte cartas na fogueira.", "Collection full. Fuse or release cards at the campfire."), T.bad, 4) end
	elseif ty == "away" then
		if ev.userId == lp.UserId then UI.toast(two("Você ficou parado: estamos atacando por você. Aja para voltar.", "You went idle: we attack for you. Act to come back."), T.bad, 5) end
	elseif ty == "break" then
		lookFor("big", 1.1)
		callout(L("broken"), T.accent, 1.8) Sfx.play("break_") flashScreen(Color3.new(1, 1, 1), 0.7) sparks(Color3.fromRGB(255, 230, 120), 12, enemySparkPos()) hitstop(140) shake(2) punch(6)
		do local at = enemySparkPos() if at then Fx.ring(at, T.accent, 20) Fx.burst(at, T.accent, 30, 18, { life = 0.9 }) end end
		if view.enemyAn then view.enemyAn:flash(0.12) end
	elseif ty == "breakEnd" then say("", T.text)
	elseif ty == "enemyStunned" then
		-- o QUEBRADO! vem um instante depois (espera o golpe chegar): esta frase entra quando ele sai
		local mine, turn = battleId, state and state.turn
		task.delay(0.35, function()
			if not active or battleId ~= mine or mode == "result" then return end
			if not calloutLbl then callout(L("stunned"), T.accent, 1.4) Sfx.play("good") return end
			task.delay(1.75, function() if active and battleId == mine and mode ~= "result" and mode ~= "defense" and not calloutLbl and state and state.turn <= (turn or 0) + 1 then callout(L("stunned"), T.accent, 1.2) end end)
		end)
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
			if sp then Sfx.play("cry", 0.03, 0.8, voiceOf(sp)) end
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
		-- com óleo na arma o tiro sai com a cor do elemento
		local oil = ev.status and Cards.Elements[ev.status]
		if r and r.root and to then Fx.bolt(r.root.Position + Vector3.new(2, 0.4, 0.5), to, if oil then ev.status else "Aim", oil or T.accent, 0.13) end
	elseif ty == "reaction" then popup(enemyPos + Vector3.new(0, if view.enemyBoss then -5 else 3, 0), L("reaction"), T.accent, true) Sfx.play("perfect") flashScreen(T.accent, 0.35)
	elseif ty == "counter" then lookFor("big", 0.8) say(if ev.group then L("groupCounter") else L("counter"), T.parry) Sfx.play("break_") flashScreen(T.parry, 0.5)
	elseif ty == "overdrive" and grand() then
		local total, impact = Big.play(bigEnv(), ev)
		view.hitAt = os.clock() + impact
		view.sealUntil = os.clock() + total -- o resultado espera a cena
		-- na aula, o golpe grande é a deixa do Selo
		if state and state.teach then
			local mine = battleId
			task.delay(total + 0.1, function()
				if active and battleId == mine and mode ~= "result" and state.enemy.hp > 0 then callout(two("PRENDA AGORA!", "SEAL IT NOW!"), T.accent, 1.8) Sfx.play("reveal") end
			end)
		end
	elseif ty == "overdrive" then
		sparks(T.accent, 20, enemySparkPos())
		-- com o Ápice, o Overdrive desta carta tem nome próprio
		if ev.name then cardStrip(ev, Text.pick(ev.name), "OVERDRIVE", T.accent, Color3.fromRGB(30, 20, 60)) else cardStrip(ev, "OVERDRIVE", nil, T.accent, Color3.fromRGB(30, 20, 60)) end
		Sfx.play("break_") hitstop(150)
	elseif ty == "stage" then stageScene(ev.n, (ev.after or 0.35) + math.max(0, due))
	elseif ty == "surgeReady" then
		-- só na aula: o Pavio manda soltar
		callout(two("SUPREMO PRONTO!", "ULTIMATE READY!"), T.accent, 1.4) Sfx.play("good") Sfx.play("reveal", 0, 1, 0.8)
		say(two("Pavio: É agora! Solta TUDO!", "Pavio: Now! Give it EVERYTHING!"), T.accent)
	elseif ty == "interrupted" then
		view.cut = state and state.turn -- a etiqueta deste turno já era
		callout(two("INTERROMPIDO!", "INTERRUPTED!"), T.break_:Lerp(Color3.new(1, 1, 1), 0.3), 1.3) Sfx.play("cut") shake(1) hitstop(110)
		local at = enemySparkPos() or enemyPos
		Fx.ring(at, T.break_, 14) Fx.burst(at, Color3.new(1, 1, 1), 16, 12)
		if view.enemyAn then view.enemyAn:flash(0.1) view.enemyAn:play("hurt") end
		popup(worldPosOfUser(lp.UserId) + Vector3.new(0, 1, 0), "+1 AP", T.accent)
		if els.tag then els.tag.Visible = false end
	elseif ty == "pierced" then popup(enemyPos + Vector3.new(0, (view.enemySize or 5) * 0.34, 0), two("FUROU!", "PIERCED!"), T.parry, true) Sfx.play("perfect") punch(3)
	elseif ty == "riposte" then popup(enemyPos, two("REVIDE!", "RIPOSTE!"), T.bad, true) Sfx.play("warn")
	elseif ty == "stolen" then
		popup(worldPosOfUser(ev.target) + Vector3.new(0, 1.2, 0), "-" .. ev.amount .. " AP", T.bad, true)
		popup(enemyPos, two("Mão leve!", "Sticky fingers!"), T.accent) Sfx.play("fake", 0, 1.2, 1.3)
	elseif ty == "foeHeal" then
		popup(enemyPos, "+" .. ev.amount, T.good, true) Fx.burst((enemySparkPos() or enemyPos) - Vector3.new(0, 2, 0), T.good, 20, 12, { up = true, life = 0.9 }) Sfx.play("good", 0, 0.8, 0.7)
	elseif ty == "thread" then
		if ev.userId == lp.UserId then
			view.thread = true
			callout(two("POR UM FIO!", "HANGING BY A THREAD!"), Color3.fromRGB(255, 110, 100), 1.6) Sfx.play("bad", 0, 0.6, 1.4)
			if gui then Big.danger(gui, true) end
		end
		-- um instante depois do número do golpe, senão os dois se tapam
		local mine = battleId
		task.delay(0.6, function() if active and battleId == mine then popup(worldPosOfUser(ev.userId) + Vector3.new(0, 1.6, 0), two("SUPREMO +50", "ULTIMATE +50"), T.accent) end end)
	elseif ty == "domain" then
		-- a carta lembra de casa: faixa com o nome e o efeito, e a arena muda
		local col = elColor(ev.element)
		cardStrip(ev, Text.pick(Domains[ev.element].name), Text.pick(Domains[ev.element].text), col:Lerp(Color3.new(1, 1, 1), 0.5), col:Lerp(T.ink, 0.78), B.Domain.Scene)
		Scene.domain(ev.element)
		local s = DOMAIN_SOUND[ev.element]
		if s then Sfx.play(s[1], 0.03, s[3], s[2]) end
		Sfx.play("seal", 0, 0.9, 0.8)
		local at = worldPosOfUser(ev.userId) - Vector3.new(0, 4, 0)
		Fx.ring(at, col, 22) Fx.burst(at, col, 18, 12, { up = true, life = 0.9 })
		shake(1.1)
		local r = userRig(ev.userId)
		if r then r.anim:play("cast") end
		local ca = view["cardAn_" .. ev.userId]
		if ca then ca:play("attack") end
	elseif ty == "bolt" then
		-- Céu Carregado: um raio por golpe defendido; caem juntos, num clarão só
		local at = enemySparkPos() or enemyPos
		Fx.strike(at, elColor("Lightning"), math.min(ev.n, 4)) Fx.burst(at, elColor("Lightning"), 6 + ev.n * 3, 11)
		Sfx.play("rumble", 0.05, 1, 1.5) Sfx.play("perfect", 0.05, 0.5, 1.5)
	elseif ty == "seal" then sealScene(ev)
	elseif ty == "swap" then
		local r = userRig(ev.userId)
		if r and r.root then cardView(ev.userId, ev.species, cardSpot(r.root), ev.shiny, ev.gold) r.anim:play("cast") Sfx.play("cry", 0.03, 0.8, voiceOf(ev.species)) end
	elseif ty == "cardFell" then
		local ca = view["cardAn_" .. ev.target]
		if ca then ca:play("down") end
		Sfx.play("bad") popup(worldPosOfUser(ev.target), "Zzz", T.dim)
	elseif ty == "down" then
		if ev.target == lp.UserId and view.fell then view.fell = nil return end -- já caiu na hora do golpe
		Sfx.play("bad")
		if ev.target == lp.UserId then say(L("down"), T.bad) end
		local r = userRig(ev.target)
		if r then r.anim:setBase("down") r.anim:play("down") end
	elseif ty == "revive" then
		local rr = userRig(ev.target)
		if rr then rr.anim:setBase("idle") rr.anim:play("appear") end Sfx.play("good") popup(worldPosOfUser(ev.target), L("revive") .. "!", T.good)
	elseif ty == "lastBreath" then
		popup(worldPosOfUser(ev.userId), "+1 AP", T.accent, ev.userId == lp.UserId)
		Fx.burst(worldPosOfUser(ev.userId) - Vector3.new(0, 4, 0), T.accent, 14, 9, { up = true, life = 0.9 }) Sfx.play("perfect", 0, 0.8)
		if ev.userId == lp.UserId and ev.from ~= lp.UserId then UI.toast(two(userName(ev.from) .. " te deu 1 AP no Último Fôlego!", userName(ev.from) .. " gave you 1 AP with a Last Breath!"), T.accent) end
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
	if s.me then eyeId = s.me end
	Scene.domain(if s.domain then s.domain.element else nil) -- quem chega no meio também vê; no fim dos turnos, fecha
	if els.root and not els.ready then els.ready = true els.root.Visible = true end
	view.turnEnds = if s.phase == "player" then os.clock() + (s.timeLeft or 0) else nil
	if RunService:IsStudio() then
		lp:SetAttribute("DbgState", game:GetService("HttpService"):JSONEncode({ turn = s.turn, phase = s.phase, trapUseful = s.trapUseful, away = s.away, eHp = s.enemy.hp, eMax = s.enemy.maxHp, post = s.enemy.posture, broken = s.enemy.broken, ap = s.you.ap, hp = s.you.hp, od = s.you.overdrive, rank = s.style.rank, shield = s.enemy.shield, mainDone = s.you.mainDone, downed = s.you.downed, flask = s.you.flask }))
	end
	if s.phase == "player" and mode ~= "qte" then
		mode = "player"
		Music.setDefense(false)
		clearTells()
		if els.defense then els.defense.Visible = false end
		if menu == "none" then menu = "main" end
	elseif s.phase == "enemy" then
		-- a defesa começa pelo Seed; o estado só atualiza as barras
	elseif s.phase == "resolve" then end
	syncCards(s)
	restPoses(s)
	-- fase do Chefe: a virada vem no evento "stage". Aqui é só para quem chega (ou volta) no meio já achar a arena certa
	local st = s.enemy.stage or 1
	if st ~= Scene.stage() and s.enemy.hp > 0 and view.stageAt ~= st and (not view.staged or s.phase == "enemy") then
		Scene.setStage(st)
		Music.setStage(st)
	end
	view.staged = true
	C.refresh()
end

-- cortina de faixas em degraus: cobre a tela na hora da troca de cena e abre para os dois lados
local curtainGui: ScreenGui? = nil
local function curtain(close: boolean, done: (() -> ())?)
	local g = curtainGui
	if not g or not g.Parent then
		g = UI.gui("Curtain", 90)
		curtainGui = g
		for i = 0, 8 do
			local f = UI.frame(g, { Name = "Band", Size = UDim2.new(1, 4, 1 / 9, 2), Position = UDim2.fromScale(0, i / 9), BackgroundColor3 = T.ink })
			f:SetAttribute("I", i)
		end
	end
	local list = {}
	for _, f in (g :: ScreenGui):GetChildren() do if f:IsA("Frame") then table.insert(list, f) end end
	for _, f in list do
		local i = f:GetAttribute("I") :: number
		local away = UDim2.fromScale(if i % 2 == 0 then -1.05 else 1.05, i / 9)
		local home = UDim2.fromScale(0, i / 9)
		f.Visible = true
		f.Position = if close then away else home
		local tw = UI.tween(f, if close then 0.16 else 0.26, { Position = if close then home else away })
		if not close then tw.Completed:Once(function() if f.Position == away then f.Visible = false end end) end
	end
	if done then task.delay(if close then 0.17 else 0.27, done) end
end

-- ===== Fim =====
local function closeAll()
	for _, c in conns do c:Disconnect() end
	table.clear(conns)
	active = false
	pcall(function() StarterGui:SetCore("ResetButtonCallback", true) end)
	lp:SetAttribute("Arena", nil)
	-- quem assistia volta a andar (se uma luta de verdade começou, quem prende e solta o corpo é o servidor)
	if view.held and view.held.Parent and lp:GetAttribute("InBattle") == nil then view.held.Anchored = false end
	view.held = nil
	watching = false
	eyeId = lp.UserId
	mode = "wait"
	Twist.stop()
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

-- a pessoa saiu do resultado: a cortina fecha, a cena troca por trás dela e abre no mapa
local function leaveFight()
	local mine = battleId
	if view.leaving then return end
	view.leaving = true
	Sfx.play("dodge", 0.02, 0.8, 0.7)
	curtain(true, function()
		if active and battleId == mine then closeAll() end
		curtain(false)
	end)
end
-- A carta nova (Lib/CardReveal): captura ou prêmio de Chefe
local function revealCard(species: string, sync: number, shiny: boolean?, title: string?, done: () -> ())
	local album = Data.slot() and Data.slot().album
	CardReveal.show(gui :: ScreenGui, { species = species, sync = sync, shiny = shiny, title = title, calm = settings().reducedFlash, fresh = album ~= nil and (album.captured[species] or 1) <= 1 }, done)
end

-- ===== Poço: entre um andar e outro a luta não fecha =====
-- Quem conduz é Controllers/WellController: aqui a arena, a câmera, as pessoas e a vida delas ficam de pé até a próxima luta (ou até C.wellLeave).
C.onWell = nil :: ((any, any) -> ())? -- começou uma luta do Poço: (info.well, els)
C.wellBusy = nil :: (() -> boolean)? -- há algo dele na tela: a luta não fecha sozinha
-- quem o servidor deixou na arena usa o próprio corpo; quem ele devolveu ao mapa ganha um dublê no lugar
local function seatPeople()
	for id, pose in view.wellPose do
		local at, r, stand = view["spot_" .. id], userRig(id), view["stand_" .. id]
		if at and r and r.root and (r.root.Position - at).Magnitude < 6 then
			if stand then stand:Destroy() view["stand_" .. id], view["standAn_" .. id] = nil, nil end
			if r.anim.base ~= pose then r.anim:setBase(pose) end
		elseif stand then view["standAn_" .. id]:setBase(pose)
		else standIn(id, pose) end
	end
end
-- a escolha: as pessoas embaixo, entre o painel de vida e o grupo, e a parede do poço inteira livre para as portas
local function wellShot(): CFrame?
	local x0, x1, y, z = math.huge, -math.huge, 0, 0
	for id in view.wellPose do local at = view["spot_" .. id] if at then x0, x1, y, z = math.min(x0, at.X), math.max(x1, at.X + 5.5), at.Y, math.max(z, at.Z) end end
	if x0 == math.huge then return nil end
	local v = workspace.CurrentCamera.ViewportSize
	local d = if x1 - x0 > 9 then 32 else 27 -- em grupo, um passo atrás para caber todo mundo
	local tall = 2 * TAN * d
	local eye = Vector3.new((x0 + x1) / 2 - 0.07 * tall * v.X / math.max(1, v.Y), y + tall * 0.29, (view.center :: Vector3).Z + d)
	return CFrame.lookAt(eye, eye - Vector3.new(0, 0, 10))
end
local function wellHold(r: any)
	local mine = battleId
	-- no Poço ninguém sai do lugar: vale onde o corpo está agora; se ele ainda não chegou à arena, vale o lugar marcado nela
	local function mark(id: number, i: number)
		local g, c = userRig(id), view.center :: Vector3
		local now = g and g.root and g.root.Position
		local at = if now and (now - c).Magnitude < 34 then now else view["spot_" .. id]
		if (not at or (at - c).Magnitude > 34) and view.spots then at = view.spots[math.clamp(i, 1, #view.spots)] + Vector3.new(0, 0.6, 0) end
		view["spot_" .. id] = at
	end
	mark(eyeId, 1)
	if state then for i, o in state.others do mark(o.userId, i + 1) end end
	local function on(): boolean return active and battleId == mine and view.hold == true end
	view.hold, view.wellPose = true, {}
	if state then
		view.wellPose[eyeId] = if r.win and not state.you.downed then "victory" else "down"
		for _, o in state.others do view.wellPose[o.userId] = if r.win and not o.downed then "victory" else "down" end
	end
	seatPeople()
	if els.chipsY then els.chipsY.Visible = false end -- o lugar das etiquetas é das portas
	for _, k in { "defense", "actions", "sub", "back", "qte", "qteBtn", "talkBtn", "trapBtn" } do if els[k] then els[k].Visible = false end end
	local ea = view.enemyAn
	if ea then ea:setBase(if r.win then "down" else "victory") ea:play(if r.win then "down" else "victory") end
	Music.setLife(1) Music.set("world") -- silêncio: a trilha do mapa descansa antes de começar
	Sfx.play(if r.win then "hit" else "bad", 0.04, 0.8, if r.win then 0.6 else 1)
	-- não há painel: o nível novo aparece em cima da pessoa
	local ups = r.rewards and r.rewards.levelUps
	if type(ups) == "number" and ups > 0 and view["spot_" .. eyeId] then
		task.delay(0.7, function() if on() then popup(view["spot_" .. eyeId] + Vector3.new(0, 3.4, 0), two("Nível ", "Level ") .. tostring(r.rewards.level) .. "!", T.accent) Fx.burst(view["spot_" .. eyeId], T.accent, 18, 8, { up = true, life = 1 }) Sfx.play("reveal", 0.02, 0.9) end end)
	end
	task.delay(0.4, function()
		local part = view.enemyPart :: BasePart?
		local bb = part and part:FindFirstChildOfClass("BillboardGui")
		if not on() or not r.win or not part or not bb then return end
		Fx.burst(part.Position + Vector3.new(0, 0.4, 0), elColor(state and state.enemy.element), 22, 9, { up = true, life = 1 })
		UI.tween(bb, 0.22, { Size = UDim2.fromScale(bb.Size.X.Scale * 0.2, bb.Size.Y.Scale * 1.2) }).Completed:Once(function() bb.Enabled = false end)
	end)
	task.delay(0.55, function()
		if not on() or not r.win or not els.root then return end
		-- quem caiu não precisa mais de barra; a do grupo desce para o lugar dos botões e deixa o alto livre
		for _, f in { els.top, els.tl, els.root:FindFirstChild("WellBand") } do UI.leave(f, -70, 0.2) f.Visible = false end
		els.party.Position = UDim2.new(1, -166, 1, -114)
		local cf = wellShot()
		if cf then dolly({ cf = cf, k = 0 }, 1, 0.7) end
	end)
	task.spawn(function()
		local out = 0 -- segundos que a pessoa está fora do Poço com esta arena ainda aberta
		while on() do
			seatPeople()
			task.wait(0.15)
			out = if lp:GetAttribute("InWell") == nil and not (C.wellBusy and C.wellBusy()) then out + 0.15 else 0
			if out > 4 and on() then leaveFight() return end
		end
	end)
end
-- vida, AP e Overdrive ganhos entre os andares: a conta é do servidor e volta no próximo estado; aqui a barra já anda
-- life = a conta do servidor para cada um { userId, hp (0 a 1), ap, over, flask }: quando vem, vale ela, e quiet não solta o número verde
function C.wellBoost(b: { heal: number?, ap: number?, over: number?, up: ((number) -> boolean)?, life: { any }?, quiet: boolean? })
	if not active or not view.hold or not state then return end
	local y = state.you
	local function lift(id: number, p: any)
		local was = p.hp
		local real
		for _, l in b.life or {} do if tonumber(l.userId) == id then real = l end end
		if real then
			p.hp = math.floor(p.maxHp * (real.hp or 0) + 0.5)
			p.downed = p.hp <= 0
			if p == y then y.ap, y.overdrive, y.flask = real.ap or y.ap, real.over or y.overdrive, real.flask or y.flask end
		elseif p.downed and (b.up and b.up(id)) then p.downed = false p.hp = math.max(p.hp, p.maxHp * W.Lift) end
		if not p.downed and not real then p.hp = math.floor(math.min(p.maxHp, p.hp + p.maxHp * (b.heal or 0))) end
		if view.wellPose[id] == "down" and not p.downed then
			view.wellPose[id] = "idle"
			local an = view["standAn_" .. id] or (userRig(id) or {} :: any).anim
			if an then an:setBase("idle") an:play("appear") end
		end
		local at = view["spot_" .. id]
		if p.hp > was and at and not b.quiet then popup(at + Vector3.new(0, 2.4, 0), "+" .. (p.hp - was), T.good) Fx.burst(at, T.good, 10, 6, { up = true, life = 0.9 }) end
	end
	lift(eyeId, y)
	for _, o in state.others do lift(o.userId, o) end
	y.ap = math.min(9, y.ap + (b.ap or 0))
	y.overdrive = math.min(y.overdriveMax, y.overdrive + y.overdriveMax * (b.over or 0))
	view.left = nil
	C.refresh()
end
function C.wellHolding(): boolean return active and view.hold == true end
function C.wellPose(pose: string) if view.hold then for id, now in view.wellPose do if now ~= "down" then view.wellPose[id] = pose end end seatPeople() end end
function C.wellHud(on: boolean) if view.hold and els.root then if on then els.root.Visible = true else hideHud() end end end
-- o fim da descida: a cortina fecha, a arena some atrás dela, mid() arruma o mapa e ela abre
function C.wellLeave(mid: (() -> ())?)
	local mine = battleId
	Music.set("world")
	curtain(true, function()
		if active and battleId == mine then closeAll() end
		if mid then mid() end
		curtain(false)
	end)
end
-- a próxima luta começa na mesma arena: sai tudo o que era da anterior, menos o cenário e a câmera
local function passOn()
	for _, c in conns do c:Disconnect() end
	table.clear(conns)
	Twist.stop()
	destroyGui()
	clearView()
	Fx.clear()
	punchAmt = 0
	Music.setStage(1)
	for _, pl in Players:GetPlayers() do local r = userRig(pl.UserId) if r then r.anim:reset() end end
	Animator.paused = false
end
-- quem espera no andar pula para dentro, lá do alto, e a água treme
local function hopIn()
	local part, home, mine = view.enemyPart :: BasePart, view.enemyHome :: Vector3, battleId
	view.enemyHome = home + Vector3.new(6, 24, 0)
	part.Position = view.enemyHome
	task.spawn(function()
		task.wait(0.1)
		local t0 = os.clock()
		while active and battleId == mine and part.Parent do
			local a = math.clamp((os.clock() - t0) / 0.4, 0, 1)
			view.enemyHome = home + Vector3.new(6 * (1 - a), 24 * (1 - a * a), 0)
			part.Position = view.enemyHome
			if a >= 1 then break end
			RunService.RenderStepped:Wait()
		end
		if not active or battleId ~= mine or not part.Parent then return end
		local foot = Vector3.new(home.X, (view.center :: Vector3).Y + 1.9, home.Z + 0.6)
		Fx.dust(foot, 1, 9) Fx.dust(foot, -1, 9)
		shake(if view.enemyBoss then 1.4 else 0.7)
		Sfx.play("hit", 0.03, 0.8, if view.enemyBoss then 0.5 else 0.75)
		if view.enemyAn then view.enemyAn:play("appear") end
	end)
end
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
	hideHud()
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
			local name = UI.label(gui, two(who .. " descansa", who .. " rests"), { Size = UDim2.new(1, 0, 0, 50), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.8, 8), Font = T.fontBold, TextSize = 30, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.2, TextTransparency = 1, ZIndex = 40 })
			-- a mesma faixa escura das outras mensagens: em cima das lajotas claras o nome não se lia
			local bg = UI.frame(gui, { Size = UDim2.new(0.9, 0, 0, 56), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.8), BackgroundColor3 = T.ink, BackgroundTransparency = 1, ZIndex = 39 })
			UI.new("UIGradient", bg, { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0), NumberSequenceKeypoint.new(0.8, 0), NumberSequenceKeypoint.new(1, 1) }) })
			UI.tween(bg, 0.25, { BackgroundTransparency = 0.2 })
			UI.tween(name, 0.25, { TextTransparency = 0, Position = UDim2.fromScale(0, 0.8) })
			task.delay(1.15, function() if name.Parent then UI.tween(name, 0.25, { TextTransparency = 1, TextStrokeTransparency = 1 }) UI.tween(bg, 0.25, { BackgroundTransparency = 1 }) task.delay(0.3, function() name:Destroy() bg:Destroy() end) end end)
		end
		for i = 1, 9 do
			if not on() then return end
			Fx.burst(home + Vector3.new((math.random() - 0.5) * size * 0.4, 1 + i * 0.9, 0.6), if i % 3 == 0 then T.text else col, 12, 15, { up = true, life = 1.2 })
			task.wait(0.13)
		end
	end)
end
-- Procurado que foi embora: ninguém venceu nem perdeu. Ela some correndo, a pessoa fica de pé e o painel não tem cara de derrota
local function onEscaped(r: any)
	local mine, foe = battleId, state and state.enemy.species or "zunido"
	local function still(): boolean return active and battleId == mine end
	mode, qte, defense = "result", nil, nil
	clearTells()
	say("", T.text)
	for _, k in { "defense", "actions", "sub", "back", "qte", "qteBtn", "talkBtn" } do if els[k] then els[k].Visible = false end end
	if state then
		standIn(eyeId, "idle")
		for _, o in state.others do standIn(o.userId, "idle") end
	end
	Music.setLife(1) Music.set("world")
	local secs = math.max(1.2, Twist.over(r))
	task.delay(secs, function()
		if not still() then return end
		hideHud()
		if watching then callout(two("Foi embora!", "It got away!"), T.accent, 1.6) return end
		local at = view["spot_" .. eyeId]
		if at then dolly({ cf = CFrame.lookAt(at + Vector3.new(11.4, 2.8, 20), at + Vector3.new(10.4, 0.2, 0)), k = 0 }, 1, 0.7) end
	end)
	task.delay(secs + (if watching then 2.4 else 0.5), function()
		if not still() then return end
		if watching then leaveFight() elseif gui then Twist.escaped(gui, foe, leaveFight) view.enter, view.enterAt = leaveFight, os.clock() + 0.6 end
	end)
end
local function onEnded(r: any)
	if not active or r.battleId ~= battleId then return end
	if r.result == "Escaped" then onEscaped(r) return end
	-- pulou a aula, ou quem lutava saiu do jogo
	if r.result == "Abandoned" then
		Music.set("world")
		if watching then leaveFight() else closeAll() end
		return
	end
	mode = "result"
	qte = nil
	clearTells()
	Twist.over(r)
	if r.win and view.enemyBoss and view.enemyPart and not r.well then
		-- meio segundo parado antes da queda (e, se foi o Supremo, a cena dele acaba antes)
		local stop = if grand() then math.max(0, (view.sealUntil or 0) - os.clock()) else 0
		local before = if grand() then stop + 0.5 else 0
		view.sealUntil = os.clock() + before + FALL_SECS -- o resto espera a cena, como já espera a do Selo
		if before > 0 then
			local mine = battleId
			hideHud()
			task.delay(stop, function() if active and battleId == mine then hitstop(500) shake(1.4) Sfx.play("finish") end end)
			task.delay(before, function() if active and battleId == mine then bossFall(mine) end end)
		else bossFall(battleId) end
	end
	say("", T.text)
	if r.win and r.result ~= "Captured" and state and els.hpE then els.hpE.set(0) els.hpE.text("0 / " .. state.enemy.maxHp) end
	if els.defense then els.defense.Visible = false end
	if els.actions then els.actions.Visible = false end
	if els.sub then els.sub.Visible = false els.back.Visible = false end
	if els.qte then els.qte.Visible = false end
	if els.qteBtn then els.qteBtn.Visible = false end
	local win = r.win
	local mine = battleId
	if not watching and not r.lesson and not r.well then lostInRow = if win then 0 elseif r.result == "Defeat" then lostInRow + 1 else lostInRow end
	defense = nil
	if r.well and not watching then wellHold(r) return end
	if state then
		-- com a carta ainda tremendo, ninguém comemora antes da hora
		local wait = math.max(0, (view.sealUntil or 0) - os.clock())
		local function place(id: number, pose: string)
			standIn(id, if wait > 0 then "idle" else pose)
			local an = view["standAn_" .. id]
			if wait > 0 and an then task.delay(wait, function() if active and battleId == mine then an:setBase(pose) end end) end
		end
		place(eyeId, if win and not state.you.downed then "victory" else "down")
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
		if not active or battleId ~= mine then return end
		for id in shown do local ca = view["cardAn_" .. id] if ca then ca:setBase(if win then "victory" else "sad") end end -- na derrota, a carta chora ao lado de quem caiu
	end)
	Music.setLife(1)
	if gui then Big.danger(gui, false) end
	if win and view.thread and not watching then
		task.delay(lag + 0.35, function() if active and battleId == mine then callout(two("VIRADA!", "COMEBACK!"), T.accent, 2) Sfx.play("good") Sfx.play("reveal", 0, 1, 1.2) end end)
	end
	task.delay(lag, function() if battleId == mine then Music.set(if win then "victory" elseif r.result == "Defeat" then "defeat" else "world") end end)
	if win and lag > 0 then
	elseif win then
		Sfx.play("good")
		local at = view["spot_" .. eyeId]
		if at then for i = 0, 2 do task.delay(0.25 + i * 0.28, function() if active and battleId == mine then Fx.burst(at + Vector3.new(i * 2 - 2, 3.5, 0.5), ({ T.accent, T.parry, T.good })[i + 1], 16, 12, { life = 1 }) end end) end end
	else Sfx.play("bad") end
	-- quem assistia não tem painel nem prêmio: vê o desfecho e volta ao mapa
	if watching then
		task.delay(0.6 + lag, function()
			if not active or battleId ~= mine then return end
			callout(if win then two("Vitória!", "Victory!") else two("Desta vez não deu.", "Not this time."), if win then T.accent else T.bad, 1.6)
		end)
		task.delay(3 + lag, function() if active and battleId == mine and watching then leaveFight() end end)
		return
	end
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
	-- na derrota cabem os dois: quem caiu e quem venceu, de pé, até a beira do painel
	local function lostShot(at: Vector3): CFrame?
		local foe = view.enemyHome :: Vector3?
		if win or not foe or not gui then return nil end
		local v = workspace.CurrentCamera.ViewportSize
		local sc = gui:FindFirstChildOfClass("UIScale")
		local free = math.clamp(1 - 362 * (if sc then sc.Scale else 1) / math.max(1, v.X), 0.4, 0.75) -- a parte da tela que o painel deixa livre
		local size = view.enemySize or 5
		local left, right = at.X - 3.4, foe.X + size * 0.5
		local wide = (right - left) / free
		local k = 2 * math.tan(math.rad(workspace.CurrentCamera.FieldOfView / 2))
		local d = math.max(wide / (k * v.X / math.max(1, v.Y)), (size * 1.25 + 4) / k, 17.5)
		if d > 48 then return nil end -- tela quadrada: os dois juntos ficariam miúdos; vale a câmera de perto, em quem caiu
		d = math.min(d, 42)
		local x = left + d * k * v.X / math.max(1, v.Y) / 2
		return CFrame.lookAt(Vector3.new(x + 1.5, at.Y + 3.2, at.Z + d), Vector3.new(x, at.Y + math.max(0.4, size * 0.32), at.Z))
	end
	task.delay(0.75 + lag, function()
		if not active or battleId ~= mine then return end
		hideHud()
		local at = view["spot_" .. eyeId]
		local low = workspace.CurrentCamera.ViewportSize.Y < 500 -- no celular o painel toma meia tela
		local both = if at then lostShot(at) else nil
		if at then dolly({ cf = if both then both elseif low then CFrame.lookAt(at + Vector3.new(11.4, 2.8, 20), at + Vector3.new(10.4, 0.2, 0)) else CFrame.lookAt(at + Vector3.new(9.5, 2.6, 17.5), at + Vector3.new(8, 0.4, 0)), k = 0 }, 1, 0.7) end
	end)
	local function summary()
		if not active or battleId ~= mine or not gui then return end
		Result.show(gui, r, {
			state = state, slot = Data.slot(), close = leaveFight, step = Twist.isStep(),
			-- a cada duas derrotas seguidas, enquanto a pessoa não tiver ligado: metade das vezes fica para a dica
			assist = if r.result == "Defeat" and not r.lesson and not r.daily and lostInRow > 0 and lostInRow % 2 == 0 and Data.settings().assisted ~= true then function() Net.fire("SetSetting", { key = "assisted", value = true }) end else nil,
			retry = if r.retry then function(btn: TextButton)
				local function go()
					if not active or battleId ~= mine then return end
					Net.fire("BossRetry", true)
					task.delay(2.5, function() if active and battleId == mine and btn.Parent then leaveFight() end end) -- não deu (o grupo saiu, passou o tempo): volta ao mapa
				end
				-- o Chefe derrubou e há uma Lembrança na mesa: ela é escolhida primeiro, e já entra nesta tentativa
				if not Keeps.before(go) then go() end
			end else nil,
		})
		view.enter, view.enterAt = Result.main, os.clock() + 0.6
	end
	task.delay(1.3 + lag, function()
		if not active or battleId ~= mine then return end -- outra luta já começou: não abre o resultado velho por cima
		local got = r.rewards or {}
		local rare = got.rare
		-- uma carta de cada vez: a do Chefe, depois o prêmio raro, e só então o painel
		local function rarity()
			if rare and rare.kind == "card" and rare.id then revealCard(rare.id, rare.sync, rare.shiny, two("Prêmio raro!", "Rare prize!"), summary) else summary() end
		end
		if got.captured then revealCard(got.captured, got.sync, got.shiny, nil, summary)
		elseif got.drop and got.dropSync then revealCard(got.drop, got.dropSync, got.dropShiny, two("Recompensa do Chefe", "Boss reward"), rarity)
		else rarity() end
	end)
end

local function onStarted(info: any)
	-- de um andar do Poço para o outro não há cortina: a arena é a mesma
	local well = if info.watch then nil else info.well
	local from: CFrame? = if well and active and view.hold and info.arena and Scene.well(info.arena.center) then workspace.CurrentCamera.CFrame else nil
	if from then passOn() else
		if active then closeAll() end
		curtain(false)
	end
	if info.enemy.isBoss then Music.set("boss", info.enemy.species) else Music.set("battle", info.enemy.element) end
	active = true
	watching = info.watch == true
	eyeId = info.me or lp.UserId
	-- o que esta luta tem de diferente é dito logo no 1º turno
	local el = info.enemy.elite and Enemies.Elites[info.enemy.elite]
	local rule = info.rule and DailyRules.byId(info.rule)
	firstHint = if rule then Text.pick(rule.desc) elseif el then Text.pick(el.tip) else Twist.rule(info.twist)
	lp:SetAttribute("Arena", true) -- só neste cliente: o Menu espera a tela de resultado fechar
	battleId = info.battleId
	mode = "wait"
	menu = "main"
	state = nil
	buildGui()
	info.arena.well = info.well
	setupScene(info.arena, info.enemy)
	if from then dolly({ cf = from, k = 1 }, 0, 0.5) end
	view.well, view.spots = well ~= nil, info.arena.spots
	if well then
		if not info.twist then hopIn() end -- Guardião com regra de Procurado tem chegada própria
		if C.onWell then C.onWell(well, els) end
	end
	Twist.start(info.twist, {
		late = if well then 1.35 else nil, -- o cartaz espera o nome do andar
		gui = gui, els = els, view = view, popup = popup, callout = callout, say = say, flash = flashScreen, shake = shake, punch = punch, hitstop = hitstop, look = lookFor,
		center = enemyCenter, worldPos = worldPosOfUser, rig = userRig, voice = voiceOf, settings = settings, me = lp.UserId,
		defense = function() return defense end, mode = function() return mode end, eye = function() return eyeId end,
		calling = function() return calloutLbl ~= nil end, seat = seatEnemy, enemy = info.enemy, step = if watching then nil else StepRules.current(Data.slot()),
		appearance = function(id: number)
			local HD = require(script.Parent.HD2D)
			for _, p in Players:GetPlayers() do if p.UserId == id then return HD.appearanceOf(p) end end
			return HD.appearanceOf(lp)
		end,
	})
	Fx.less = settings().reducedFlash == true or settings().lowFx == true
	Animator.calm = settings().reducedFlash == true -- "Menos clarão" vale também para o corpo: o "já!" fica no som, na forma que fecha e na troca de cor
	if watching then
		-- o corpo fica parado no mapa enquanto a câmera está na arena
		local ch = lp.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and not root.Anchored then root.Anchored = true view.held = root end
	end
	local HD = require(script.Parent.HD2D)
	for _, pl in Players:GetPlayers() do local rg = HD.rig(pl) if rg then rg.anim:setMirror(false) if pl == lp then rg.anim:warm({ "attack", "parry", "dodge", "cast" }) rg.anim:warm({ "hurt" }, true) end end end
	say("", T.text)
	Sfx.play("open")
	if info.enemy.isBoss then Sfx.play("roar", 0.02, 0.8, ROAR[info.enemy.bossId or ""] or 1) end
	pcall(function() StarterGui:SetCore("ResetButtonCallback", false) end)
	conns[#conns + 1] = Input.onMode(function() for _, l in els.keys or {} do retag(l) end end)
	-- cartas das Vanguardas aparecem ao lado dos Treinadores quando o estado chega
	conns[#conns + 1] = RunService.RenderStepped:Connect(function(dt)
		if not active then return end
		local cam = workspace.CurrentCamera
		if view.baseCF then
			-- quem renasce no meio da luta recebe a câmera do Roblox de volta: as duas brigariam a cada quadro e os bonecos virariam mosaico
			if cam.CameraType ~= Enum.CameraType.Scriptable then cam.CameraType = Enum.CameraType.Scriptable end
			local off = Vector3.zero
			if shakeAmt > 0.01 then off = Vector3.new((math.random() - 0.5) * shakeAmt, (math.random() - 0.5) * shakeAmt, 0) shakeAmt *= math.exp(-9.75 * dt) end
			punchAmt = if punchAmt > 0.02 then punchAmt * math.exp(-9 * dt) else 0
			local hot = os.clock() < (view.hotUntil or 0)
			local goal = if hot then view.hot elseif defense or mode == "defense" then FOCUS.defense elseif mode == "qte" then FOCUS.qte else FOCUS.idle
			local still = (settings().shake or 1) < 1
			if view.enemyBoss then
				-- contra Chefe o enquadramento é sempre o que mostra ele inteiro, também em grupo; o golpe só puxa um pouco para ele
				goal = bossShot() + (goal * Vector3.new(1, 0, if hot then 0.45 else 0)) * (if still then 0.3 else 1)
			elseif still then goal = FOCUS.idle:Lerp(goal, 0.3)
			elseif state and #state.others > 0 then goal = FOCUS.idle:Lerp(goal, 0.35) end -- em grupo a câmera mexe pouco: ninguém some da tela
			view.focus = (view.focus :: Vector3):Lerp(goal, 1 - math.exp(-(if hot then 11 else 4.5) * dt))
			view.baseCF = arenaShot(view.focus)
			local shot = view.shot :: { cf: CFrame, k: number }? -- plano de cinema do Boss, que volta sozinho para o plano da luta
			cam.CFrame = (if shot then (view.baseCF :: CFrame):Lerp(shot.cf, shot.k) else view.baseCF :: CFrame) * CFrame.new(off)
			cam.FieldOfView = if not view.enemyBoss and (not state or #state.others==0) and not shot and not view.wellPose then 34 - punchAmt*.26 else 52 - punchAmt
		end
		-- brilho das cartas raras e das Elites: duas ou três faíscas por segundo
		for k, au in view do
			if type(k) == "string" and k:sub(1, 5) == "aura_" and os.clock() > au.at then
				au.at = os.clock() + (if Fx.less then 1.4 else 0.6)
				if au.part.Parent then Fx.burst(au.part.Position + Vector3.new((math.random() - 0.5) * 2, (au.lift or 0) - 1, 0.3), au.color, 3, au.size or 6, { up = true, life = 0.9 }) end
			end
		end
		-- o inimigo avança durante o golpe
		if defense and view.enemyPart then
			local ms = (os.clock() - defense.start) * 1000
			local bot = if RunService:IsStudio() and not defense.view then lp:GetAttribute("DevBot") else nil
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
			while defense.cues[defense.cueAt] and ms >= defense.cues[defense.cueAt].at do
				local c = defense.cues[defense.cueAt]
				defense.cueAt += 1
				if not defense.resolved[c.hit] then warnHit(c.name, c.hit) end
			end
			local best = 0
			local special = false -- o golpe da vez é especial: só aí a Armadilha pulsa
			for i, h in defense.hits do
				if h.Telegraph == "SpecialTrap" and ms >= h.CueMs and ms < h.ImpactMs + 30 and not defense.resolved[i] then special = true end
				-- avança em cada golpe do combo e recua depois dele (antes ficava parado na frente do 2º golpe em diante)
				best = math.max(best, if ms < h.ImpactMs then progressOf(h, ms) else math.clamp(1 - (ms - h.ImpactMs - 80) / 250, 0, 1))
				-- o bote começa antes para o quadro do golpe cair no instante do impacto; quem levou Parry não bate
				if ms >= h.ImpactMs - 140 and not defense.announced["a" .. i] then
					defense.announced["a" .. i] = true
					local r0 = defense.resolved[i]
					if view.enemyAn and r0 ~= "Parry" and r0 ~= "TrapSuccess" then
						view.enemyAn:play("attack")
						Fx.dust(Vector3.new((view.enemyPart :: BasePart).Position.X + (view.enemySize or 5) * 0.3, (view.center :: Vector3).Y + 1.9, (view.enemyHome :: Vector3).Z + 0.6), 1, if view.enemyBoss then 12 else 7)
					end
				end
				-- sem resposta ainda: espera a folga do toque atrasado, para não doer um golpe que a pessoa defendeu
				if ms >= h.ImpactMs + (if defense.view or defense.resolved[i] then 0 else defense.windows.LateGraceMs) and not defense.announced["i" .. i] then
					defense.announced["i" .. i] = true
					local res = defense.resolved[i]
					if not defense.view and (res == nil or res == "TooEarly" or res == "Hit") then feelHit(i) end
				end
			end
			-- silêncio comprido no meio do combo: a mensagem velha sai, e o Chefe dá um passo devagar. Sem pose de preparo, sem som e sem dizer
			-- quanto falta: só conta que ele não terminou
			local still = false
			for i = 2, #defense.hits do
				local gone, h = defense.hits[i - 1].ImpactMs, defense.hits[i]
				local nxt = h.FakeAtMs or h.CueMs
				if nxt - gone >= HUSH and ms >= gone + 450 and ms < nxt then
					still = true
					if defense.hush ~= i then
						defense.hush = i
						if not defense.view then say(two("Não acabou...", "Not over yet..."), T.text) end
					end
				end
			end
			view.creep = if still and view.enemyBoss then math.min(2, (view.creep or 0) + dt * 1.6) elseif (view.lunge or 0) * best >= (view.creep or 0) then 0 else view.creep
			-- aparado, ele trava com o corpo encostado no Parry; no golpe, quem encosta é a garra
			local parried = false
			for i, h in defense.hits do if ms >= h.ImpactMs - 260 and ms < h.ImpactMs + 330 then local r = defense.resolved[i] parried = r == "Parry" or r == "TrapSuccess" end end
			local box = view.enemyBox
			local far = reachOf(if parried then box.hurt else box.hit)
			view.lunge = if view.lunge then view.lunge + (far - view.lunge) * (1 - math.exp(-28 * dt)) else far
			local home = view.enemyHome :: Vector3
			(view.enemyPart :: BasePart).Position = home - Vector3.new(math.max(view.lunge * best, view.creep), 0, 0)
			drawTells(ms)
			if els.trapBtn and els.trapBtn.Visible then
				if els.trapLit ~= special then els.trapLit = special UI.gold(els.trapBtn, special) end
				local sc = els.trapBtn:FindFirstChildOfClass("UIScale") or UI.new("UIScale", els.trapBtn)
				sc.Scale = if special then 1.06 + math.sin(os.clock() * 14) * 0.06 else 1
			end
			if ms < defense.duration - 200 then
				for i, h in defense.hits do
					if ms >= h.ImpactMs + J.TriedLateMs + 15 then settle(i, false) if not defense then break end end
				end
			else
				for i in defense.hits do settle(i, true) end
				if #pattern.hits > 0 then endDefenseSend() end
				clearTells()
				mode = "wait"
				if els.defense then els.defense.Visible = false end
			end
		elseif view.enemyPart then
			local ep = view.enemyPart :: BasePart
			ep.Position = ep.Position:Lerp(view.enemyHome :: Vector3, 1 - math.exp(-10 * dt)) -- volta andando, sem salto
		end
		-- quanto falta para escolher: em grupo sempre, sozinho só no fim
		local left = if view.turnEnds and state and not watching and not state.you.downed and (mode == "player" or mode == "qte") and not state.you.mainDone then math.max(0, math.ceil(view.turnEnds - os.clock())) else nil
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
			local hot = math.abs(ms - qte.target) <= qte.window
			if hot ~= (qte.hot == true) then qte.hot = hot qteHot(hot) end
			if not qte.late and ms > qte.target + qte.window then qte.late = true els.qteBtn.Text = two("Passou!", "Too late!") end -- não vem outro verde
			if ms > qte.duration then qteSend(qte.duration + 1) end
		end
		Twist.step(dt)
	end)
	-- entradas
	if watching then
		conns[#conns + 1] = Input.onPressed("Cancel", function() C.stopWatching() end)
		return
	end
	conns[#conns + 1] = Input.onPressed("Parry", function(t) if mode == "defense" then judgeNow("Parry", t) elseif mode == "qte" and qte then qteSend((t - qte.start) * 1000) end end)
	conns[#conns + 1] = Input.onPressed("Dodge", function(t) if mode == "defense" then judgeNow("Dodge", t) end end)
	conns[#conns + 1] = Input.onPressed("Trap", function(t) if mode == "defense" then judgeNow("TrapTrigger", t) end end)
	conns[#conns + 1] = Input.onPressed("Confirm", function(t)
		if mode == "qte" and qte then qteSend((t - qte.start) * 1000) return end
		-- painel do fim aberto: Enter aperta o botão principal, mas não no mesmo instante em que ele aparece
		local go = view.enter
		if go and t > view.enterAt and not UIS:GetFocusedTextBox() then view.enter = nil go() end
	end)
	conns[#conns + 1] = Input.onPressed("Attack", function() if mode == "player" and state and not state.you.mainDone then fire("Basic") end end)
	local function lit(name: string): boolean local b = els["b_" .. name] return b ~= nil and b.Visible and b.Active end -- a tecla vale o mesmo que o botão
	conns[#conns + 1] = Input.onPressed("Aim", function() if mode == "player" and lit("aim") then fire("Aim") end end)
	conns[#conns + 1] = Input.onPressed("Cancel", function() if view.talking then C.toggleTalk() elseif mode == "player" and menu ~= "main" then menu = "main" C.refresh() end end)
	conns[#conns + 1] = Input.onPressed("Tactic", function() if mode == "player" and lit("tactic") then menu = if menu == "tactic" then "main" else "tactic" C.refresh() end end)
	conns[#conns + 1] = Input.onPressed("Talk", function() C.toggleTalk() end)
	conns[#conns + 1] = Input.onPressed("Cards", function() if mode == "player" and lit("cards") then menu = if menu == "cards" then "main" else "cards" C.refresh() end end)
	-- as teclas dos botões pequenos só valem com o botão aceso
	for _, k in { { "Flask", "flask" }, { "Seal", "seal" }, { "Overdrive", "overdrive" } } do
		conns[#conns + 1] = Input.onPressed(k[1], function() if mode ~= "player" or menu ~= "main" then return elseif lit(k[2]) then fire(k[1]) elseif k[2] == "seal" and Twist.on() then Twist.deny() end end)
	end
	-- 1 a 6: a opção aberta naquela posição
	for i = 1, 6 do
		conns[#conns + 1] = Input.onPressed("Slot" .. i, function() local pick = els.picks and els.picks[i] if (mode == "player" or mode == "wait") and pick and els.sub.Visible then pick() end end)
	end
end
-- quem assiste volta para o mapa
function C.stopWatching()
	if not watching then return end
	Net.fire("SpectateStop", true)
	leaveFight()
	Music.set("world")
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
-- quem desenha a cena de mudança de fase (CutsceneController liga aqui, porque ele é que depende da luta)
C.onStage = nil :: ((string, string) -> ())?
-- apresentação do Boss: some o HUD, a câmera começa no rosto dele e volta devagar. quick = mudança de fase, no meio da luta
function C.cinema(on: boolean, quick: boolean?)
	if not active then return end
	if gui then gui.Enabled = not on end
	view.film = on
	if on then for _, p in workspace:GetChildren() do if p.Name == "Popup" then p:Destroy() end end end -- os do turno anterior boiavam na cena
	if on and view.enemyPart then
		local p = (enemySparkPos() or Vector3.zero) + Vector3.new(0, -0.5, 0)
		-- longe o bastante para o Chefe inteiro caber entre as faixas pretas
		local size = view.enemySize or 6
		local far, near = math.max(17, size * 2.35), math.max(14, size * 1.95)
		local from, to = Vector3.new(-6, -1.5, far), Vector3.new(-2, -0.5, near)
		if quick then -- virada de fase: de perto e de baixo, para ele crescer na tela
			p += Vector3.new(0, size * 0.1, 0)
			from, to = Vector3.new(-size * 0.5, -size * 0.2, size * 1.75), Vector3.new(-size * 0.2, -size * 0.12, size * 1.3)
		else p -= Vector3.new(0, size * 0.1, 0) end
		local shot = { cf = CFrame.lookAt(p + from, p), k = 1 }
		view.shot = shot
		local t0, total = os.clock(), if quick then 2.2 else 9
		-- a câmera chega perto bem devagar enquanto a legenda passa
		task.spawn(function()
			while view.shot == shot and shot.k >= 1 and os.clock() - t0 < total do
				local a = (os.clock() - t0) / total
				shot.cf = CFrame.lookAt(p + from:Lerp(to, a), p)
				RunService.RenderStepped:Wait()
			end
		end)
		if quick then
			if view.enemyAn then view.enemyAn:play("cast") end
		else
			if view.enemyAn then view.enemyAn:play("appear") end
			Sfx.play("break_", 0.05, 0.7)
		end
		shake(1.5)
	elseif view.shot and mode ~= "result" then -- a luta acabou no meio da apresentação: a câmera já é do resultado
		dolly(view.shot, 0, if quick then 0.45 else 0.8)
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
	Net.on("CombatDefenseResult", function(r: any) view.left, view.answered = nil, r.nonce end) -- a conta do servidor chegou: vale a dele
	Net.on("JoinAsk", askJoin)
	Net.on("JoinResult", joinResult)
	Net.on("Step", function(m: any) if type(m) == "table" and m.what == "lost" then Result.tired(m.tired) end end)
end
return C
