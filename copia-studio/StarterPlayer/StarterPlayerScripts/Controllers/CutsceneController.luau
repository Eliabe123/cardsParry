--!strict
-- #33 Cutscenes feitas no próprio jogo: poucas e puláveis (toque, clique, Espaço ou botão do controle). Cada uma só aparece na 1ª vez.
-- C.scene é a cena curta no mundo, com um morador (amizade e o 1 ou o 20 do dado); quem a chama é o StoryController.
local RS = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Net = require(RS.Shared.NetClient)
local Story = require(RS.Shared.Configs.Story)
local Enemies = require(RS.Shared.Configs.Enemies)
local Text = require(RS.Shared.Configs.Text)
local DataC = require(script.Parent.DataController)
local T = UI.T
local Combat = require(script.Parent.CombatController)
local WorldCamera = require(script.Parent.WorldCamera)
local Animator = require(Lib.SpriteAnimator)
local Icons = require(Lib.Icons)
local Sfx = require(Lib.Sfx)
local TurnScene = require(Lib.TurnScene)
local lp = game:GetService("Players").LocalPlayer
local C = {}
local gui: ScreenGui
local playing = false
local dailyId = "" -- a luta que o servidor disse ser a Memória do Dia

local SKIP: { [Enum.KeyCode]: boolean } = { [Enum.KeyCode.Space] = true, [Enum.KeyCode.Return] = true, [Enum.KeyCode.ButtonA] = true, [Enum.KeyCode.ButtonB] = true }

-- o nome do Chefe batendo na tela: sempre, até para quem já viu a apresentação
local function nameCard(id: string, level: number)
	local def = Enemies.Bosses[id] :: any
	local box = UI.frame(gui, { Size = UDim2.new(1, 0, 0, 92), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = T.bg, BackgroundTransparency = 1, ZIndex = 5 })
	UI.new("UIGradient", box, { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0), NumberSequenceKeypoint.new(0.75, 0), NumberSequenceKeypoint.new(1, 1) }) })
	local name = UI.label(box, Text.pick(def.name), { Size = UDim2.new(1, 0, 0, 54), Position = UDim2.fromOffset(0, 8), Font = Enum.Font.Arcade, TextSize = 38, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.2, ZIndex = 6 })
	local pop = UI.new("UIScale", name, { Scale = 2.4 }) :: UIScale
	local sub = UI.label(box, (if Text.lang == "en" then "BOSS  ·  " else "CHEFE  ·  ") .. Text.get("lv") .. " " .. level, { Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 62), Font = T.fontBold, TextSize = 15, TextColor3 = T.bad, TextXAlignment = Enum.TextXAlignment.Center, TextTransparency = 1, ZIndex = 6 })
	name.TextTransparency = 1
	UI.tween(box, 0.12, { BackgroundTransparency = 0.25 })
	UI.tween(name, 0.12, { TextTransparency = 0 })
	UI.tween(pop, 0.16, { Scale = 1 })
	task.wait(0.16)
	Sfx.play("break_", 0.02, 0.8)
	Sfx.play("hit", 0.02, 1, 0.6)
	Combat.thump(1.4)
	UI.tween(sub, 0.2, { TextTransparency = 0 })
	task.wait(1.25)
	UI.tween(box, 0.22, { BackgroundTransparency = 1 })
	UI.tween(name, 0.22, { TextTransparency = 1, TextStrokeTransparency = 1 })
	UI.tween(sub, 0.22, { TextTransparency = 1 })
	task.wait(0.24)
	box:Destroy()
end

-- o Chefe mudou de fase no meio da luta: corte para o rosto dele, faixas, a fala batendo na tela, e a luta volta sozinha.
-- dura menos que BalanceConfig.Combat.StageScene, que é o tempo que o servidor segura o próximo golpe
local function stage(name: string, line: string)
	if playing then return end
	playing = true
	local top = UI.frame(gui, { Size = UDim2.new(1, 0, 0, 0), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0 })
	local bot = UI.frame(gui, { Size = UDim2.new(1, 0, 0, 0), Position = UDim2.fromScale(0, 1), AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ClipsDescendants = true })
	UI.label(bot, name, { Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 10), Font = T.fontBold, TextSize = 14, TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Center })
	local l = UI.label(bot, line, { Size = UDim2.new(1, -40, 0, 38), Position = UDim2.fromOffset(20, 30), Font = Enum.Font.Arcade, TextSize = 28, TextColor3 = Color3.fromRGB(255, 176, 140), TextXAlignment = Enum.TextXAlignment.Center })
	local pop = UI.new("UIScale", l, { Scale = 1.5 }) :: UIScale
	Combat.cinema(true, true)
	UI.tween(top, 0.15, { Size = UDim2.new(1, 0, 0, 46) })
	UI.tween(bot, 0.15, { Size = UDim2.new(1, 0, 0, 84) })
	UI.tween(pop, 0.18, { Scale = 1 })
	task.wait(1.45)
	Combat.cinema(false, true)
	UI.tween(top, 0.25, { Size = UDim2.new(1, 0, 0, 0) })
	UI.tween(bot, 0.25, { Size = UDim2.new(1, 0, 0, 0) })
	task.wait(0.28)
	top:Destroy() bot:Destroy()
	playing = false
end

-- daily: devolve se era a luta do dia. Essa não gasta a apresentação: ela fica para o Chefe de verdade.
function C.play(id: string, level: number?, daily: (() -> boolean)?)
	local lines = Story.Cutscenes[id]
	local s = DataC.slot()
	-- uma cena de morador cortada pela luta ainda está saindo da tela
	local t = os.clock()
	while playing and os.clock() - t < 1 do task.wait(0.05) end
	if not lines or playing then return end
	if s and s.flags["cut_" .. id] then
		if level then playing = true task.wait(0.6) nameCard(id, level) playing = false end
		return
	end
	playing = true
	if not daily then Net.fire("CutsceneSeen", { id = id }) end
	local boss = Enemies.Bosses[id] ~= nil
	-- em grupo o turno não espera ninguém: só a última frase
	if boss and lp:GetAttribute("PartyId") ~= nil then lines = { lines[#lines] } end
	if boss then task.defer(Combat.cinema, true) end
	-- a virada da história tem quadros próprios
	local shot: any = nil
	if id == "turn" and s then
		lp:SetAttribute("Cinema", true)
		-- a Vanguarda chega primeiro; cada espécie uma vez
		local deck: { string }, order = {}, { s.vanguard }
		for _, u in s.deck do table.insert(order, u) end
		for _, u in order do local c = s.cards[u] if c and not table.find(deck, c.species) then table.insert(deck, c.species) end end
		local rig = require(script.Parent.HD2D).rig(lp)
		shot = TurnScene.new(gui, rig and rig.anim.spec.appearance, deck, DataC.settings().reducedFlash == true, Text.lang)
	end
	local top = UI.frame(gui, { Size = UDim2.new(1, 0, 0, 0), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0 })
	local bot = UI.frame(gui, { Size = UDim2.new(1, 0, 0, 0), Position = UDim2.fromScale(0, 1), AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0 })
	local label = UI.label(gui, "", { Size = UDim2.new(1, -120, 0, 60), Position = UDim2.new(0, 60, 1, -92), TextSize = 20, TextXAlignment = Enum.TextXAlignment.Center, TextTransparency = 1, Font = Enum.Font.Merriweather, TextColor3 = Color3.fromRGB(236, 228, 255) })
	local skip = UI.label(gui, (if Text.lang == "en" then "Tap to skip" else "Toque para pular"), { Size = UDim2.fromOffset(200, 18), Position = UDim2.new(1, -208, 0, 6), TextSize = 11, TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Right })
	UI.tween(top, 0.5, { Size = UDim2.new(1, 0, 0, 46) })
	UI.tween(bot, 0.5, { Size = UDim2.new(1, 0, 0, 100) })
	local skipped = false
	local conn = UserInputService.InputBegan:Connect(function(i, gp)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch or SKIP[i.KeyCode] then skipped = true end
	end)
	for i, l in lines do
		if skipped then break end
		if shot then shot.step(i) end
		label.Text = Text.pick(l)
		UI.tween(label, 0.5, { TextTransparency = 0 })
		local t0 = os.clock()
		while os.clock() - t0 < (if shot then 4 else 3.2) and not skipped do task.wait(0.05) end
		UI.tween(label, 0.4, { TextTransparency = 1 })
		task.wait(0.4)
	end
	conn:Disconnect()
	if level then nameCard(id, level) end
	if boss then Combat.cinema(false) end
	if shot then shot.close() lp:SetAttribute("Cinema", nil) end
	UI.tween(top, 0.4, { Size = UDim2.new(1, 0, 0, 0) })
	UI.tween(bot, 0.4, { Size = UDim2.new(1, 0, 0, 0) })
	task.wait(0.45)
	top:Destroy() bot:Destroy() label:Destroy() skip:Destroy()
	playing = false
	if daily and not daily() then Net.fire("CutsceneSeen", { id = id }) end
end

-- ===== cena curta com um morador =====
-- npc = quem fala (sem isso, é o narrador); cam = "both" | "npc" | "me" | "spot"; pose = o gesto do morador nessa fala
-- at = o lugar desta fala, no lugar do da cena; on = o que acontece no mundo quando a fala começa
type Spot = { pos: Vector3, dist: number, yaw: number?, star: number? } -- yaw e star: WorldCamera.show
export type Line = { text: string, npc: boolean, cam: string, pose: string?, at: Spot?, on: (() -> ())? }
export type Scene = {
	title: string, name: string, app: any, pitch: number, hearts: number?, lines: { Line },
	who: BasePart?, spot: Spot?, act: (pose: string?, talking: boolean) -> (),
}
local BAND = 112 -- faixa de baixo, onde fica a fala
local LEAVE = 26 -- andou mais do que isto: a pessoa quis ir embora
local function away(from: Vector3): boolean
	local r = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return r == nil or (r.Position - from).Magnitude > LEAVE or lp:GetAttribute("InBattle") ~= nil or lp:GetAttribute("Arena") ~= nil
end
local function runScene(s: Scene, box: Frame, from: Vector3)
	local root = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then return end
	local sc = gui:FindFirstChildOfClass("UIScale")
	local wide = workspace.CurrentCamera.ViewportSize.X / (if sc then sc.Scale else 1)
	local top = UI.frame(box, { Size = UDim2.new(1, 0, 0, 52), Position = UDim2.fromOffset(0, -52), BackgroundColor3 = Color3.new(0, 0, 0) })
	-- a faixa inteira é o botão de seguir
	local bot = UI.new("TextButton", box, { Text = "", AutoButtonColor = false, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, BAND), Position = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Color3.new(0, 0, 0) }) :: TextButton
	bot:SetAttribute("PadFirst", true)
	local w = math.min(wide - 24, 620)
	local area = UI.frame(bot, { Size = UDim2.new(0, w, 1, 0), Position = UDim2.new(0.5, -w / 2, 0, 0), BackgroundTransparency = 1 })
	local face = UI.frame(area, { Size = UDim2.fromOffset(92, 92), Position = UDim2.fromOffset(4, 10), BackgroundColor3 = T.bg, Visible = false })
	UI.px(face, T.line)
	local an = Animator.new(UI.frame(face, { Size = UDim2.fromOffset(86, 86), Position = UDim2.fromOffset(3, 3), BackgroundTransparency = 1 }), { kind = "trainer", appearance = s.app }):track()
	face.Destroying:Once(function() an:destroy() end)
	local name = UI.label(area, s.name, { Size = UDim2.new(1, -150, 0, 18), Position = UDim2.fromOffset(110, 8), Font = T.fontPixel, TextSize = 14, TextColor3 = T.accent, TextWrapped = false })
	local text = UI.label(area, "", { Size = UDim2.new(1, -150, 0, 72), Position = UDim2.fromOffset(110, 28), TextSize = 17, TextYAlignment = Enum.TextYAlignment.Top })
	local more = UI.label(area, "▼", { Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, -32, 1, -36), TextSize = 16, TextColor3 = T.accent, TextXAlignment = Enum.TextXAlignment.Center, Visible = false })
	-- título e corações no meio da faixa de cima; Pular no canto
	UI.label(top, s.title, { Size = UDim2.new(1, -220, 0, 22), Position = UDim2.new(0, 110, 0, if s.hearts then 5 else 15), Font = Enum.Font.Merriweather, TextSize = 17, TextColor3 = Color3.fromRGB(236, 228, 255), TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false })
	if s.hearts then for i = 1, 3 do Icons.put(top, if i <= s.hearts then "heart" else "heartoff", 18, UDim2.new(0.5, (i - 2) * 24 - 9, 0, 29), 2) end end
	local stop, tapped = false, false
	UI.button(top, if Text.lang == "en" then "Skip" else "Pular", function() stop = true end, { Size = UDim2.fromOffset(96, 44), Position = UDim2.new(1, -102, 0, 4), TextSize = 14 })
	bot.Activated:Connect(function() tapped = true end)
	local keys = UserInputService.InputBegan:Connect(function(i, gp)
		if i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.Return then tapped = true
		elseif i.KeyCode == Enum.KeyCode.Backspace or i.KeyCode == Enum.KeyCode.ButtonB then stop = true end
	end)
	box.Destroying:Once(function() keys:Disconnect() end)
	UI.tween(top, 0.3, { Position = UDim2.fromOffset(0, 0) })
	UI.tween(bot, 0.3, { Position = UDim2.new(0, 0, 1, -BAND) })
	Sfx.play("open")
	local free = 1 - BAND * (if sc then sc.Scale else 1) / workspace.CurrentCamera.ViewportSize.Y
	local shot = ""
	local function over(): boolean return stop or away(from) end
	for _, l in s.lines do
		if over() then break end
		-- a câmera vai para quem importa nesta fala; longe demais, fica em quem está falando
		local cam, spot = l.cam, l.at or s.spot
		if cam == "spot" and (not spot or (spot.pos - root.Position).Magnitude > 130) then cam = "both" end
		if cam == "both" and s.who and (s.who.Position - root.Position).Magnitude > 20 then cam = "npc" end
		if not s.who and cam ~= "spot" then cam = "me" end
		local key = if cam == "spot" then "spot" .. tostring((spot :: any).pos) else cam
		if key ~= shot then
			shot = key
			if cam == "spot" and spot then WorldCamera.show(spot.pos, spot.dist, spot.yaw, spot.star)
			elseif cam == "npc" and s.who then WorldCamera.show(s.who.Position + Vector3.new(0, 1.6, 0), 12)
			elseif cam == "me" then WorldCamera.show(root.Position - Vector3.new(0, 0.9, 0), 12)
			elseif s.who then WorldCamera.talk(root, s.who, free) end
		end
		s.act(l.pose, l.npc)
		if l.on then task.spawn(l.on) end
		face.Visible = l.npc
		name.Visible = l.npc
		text.Font = if l.npc then T.font else Enum.Font.Merriweather
		text.TextXAlignment = if l.npc then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
		text.TextColor3 = if l.npc then T.text else Color3.fromRGB(230, 220, 255)
		text.Position = if l.npc then UDim2.fromOffset(110, 28) else UDim2.fromOffset(30, 26)
		text.Size = if l.npc then UDim2.new(1, -150, 0, 72) else UDim2.new(1, -60, 0, 72)
		if l.npc then an:play(l.pose or "talk") end
		more.Visible = false
		-- letra por letra; o primeiro toque mostra tudo, o segundo segue
		text.Text = l.text
		tapped = false
		local n = utf8.len(l.text) or #l.text
		local i = 0
		while i < n and not tapped and not over() do
			i = math.min(n, i + 2)
			text.MaxVisibleGraphemes = i
			if l.npc and i % 4 == 0 then Sfx.play("talk", 0.12, 1, s.pitch) end
			task.wait(0.035)
		end
		text.MaxVisibleGraphemes = -1
		more.Visible = true
		tapped = false
		-- quem não toca também segue, com tempo de sobra para ler
		local till = os.clock() + 1.8 + n * 0.06
		while os.clock() < till and not tapped and not over() do task.wait(0.05) end
		if tapped then Sfx.play("page") end
	end
	s.act(nil, false)
	UI.tween(top, 0.25, { Position = UDim2.fromOffset(0, -52) })
	UI.tween(bot, 0.25, { Position = UDim2.new(0, 0, 1, 0) })
	Sfx.play("close")
	task.wait(0.26)
end
-- só volta quando a cena acabou (ou foi pulada, ou a pessoa foi embora). Quem chama devolve a câmera.
function C.scene(s: Scene)
	while playing do task.wait(0.1) end
	local root = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or away(root.Position) then return end
	playing = true
	local box = UI.frame(gui, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	local ok, err = pcall(runScene, s, box, root.Position)
	box:Destroy()
	playing = false
	if not ok then warn("[Cutscene] " .. tostring(err)) end
end

function C.start()
	gui = UI.gui("Cutscene", 60)
	UI.scaleToFit(gui, 820, 400)
	Combat.onStage = function(name: string, line: string) task.spawn(stage, name, line) end
	Net.on("CombatStarted", function(d)
		if not d.enemy.isBoss or d.well then return end -- o eco de um Chefe no Poço chega sem filme
		local level = d.enemy.level or 1
		for bid, def in Enemies.Bosses do
			if def.species ~= d.enemy.species then continue end
			if d.daily or d.trial then
				-- luta do dia (e a Prova de Patente): só o nome na tela, e a apresentação continua guardada
				if not playing then task.spawn(function() playing = true task.wait(0.6) nameCard(bid, level) playing = false end) end
			else
				-- o aviso de começo pode não dizer que é a luta do dia; o estado da luta, que chega durante a cena, diz
				task.spawn(C.play, bid, level, function(): boolean return dailyId == d.battleId end)
			end
			break
		end
	end)
	Net.on("CombatStateUpdated", function(st) if st.daily then dailyId = st.id end end)
	Net.on("CombatEnded", function(d)
		if d.daily or d.well or d.trial then return end -- o eco do Poço (e a lembrança da Prova) não é a queda do Chefe
		if d.boss and d.win and d.species == Enemies.Bosses.boss1.species then
			-- só depois da tela de resultado, já de volta ao mundo
			task.spawn(function()
				task.wait(1.5)
				while lp:GetAttribute("Arena") ~= nil or lp:GetAttribute("InBattle") ~= nil or lp:GetAttribute("Dialog") ~= nil do task.wait(0.3) end
				task.wait(0.8)
				C.play("turn")
			end)
		end
	end)
end
return C
