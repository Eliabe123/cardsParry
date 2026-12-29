--!strict
-- Os momentos grandes da luta, na tela de quem joga: o Supremo, o golpe final, o "por um fio" e a etiqueta do que o inimigo vai fazer.
-- Só desenha e toca: quem decide tudo é o servidor. Quem chama é o CombatController, que passa em env o que é da luta (câmera, tremor, pausa).
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local UI = require(script.Parent.UI)
local Sfx = require(script.Parent.Sfx)
local Fx = require(script.Parent.PixelFx)
local Icons = require(script.Parent.Icons)
local Animator = require(script.Parent.SpriteAnimator)
local Cards = require(RS.Shared.Configs.Cards)
local Text = require(RS.Shared.Configs.Text)
local Intents = require(RS.Shared.Configs.Intents)
local T = UI.T
local WHITE = Color3.new(1, 1, 1)
local V = Vector3.new
local S = {}
local seen: { [string]: boolean } = {} -- quem já fez o Supremo nesta visita: da 2ª vez a cena é curta
local told: { [string]: number } = {} -- quantas vezes cada aviso já apareceu: a explicação só nas duas primeiras
S.finishes = 0 -- golpes finais vistos nesta visita: depois do 20º, a versão curta
S.LONG, S.SHORT, S.FINISH, S.QUICK = 2.2, 1.2, 1.4, 0.7

export type Env = {
	gui: ScreenGui, view: { [string]: any }, els: { [string]: any },
	alive: () -> boolean, result: () -> boolean,
	dolly: (any, number, number) -> (), shake: (number) -> (), punch: (number) -> (), hitstop: (number) -> (), flash: (Color3, number) -> (),
	cardPos: (number) -> Vector3, voice: (string) -> number, settings: () -> any,
}

local function two(pt: string, en: string): string return if Text.lang == "en" then en else pt end
local function calm(env: Env): boolean local s = env.settings() return s.lowFx == true or s.reducedFlash == true end

-- faixas de cinema em cima e embaixo. Devolve quem as tira
local function bars(gui: Instance): () -> ()
	local list = {}
	for i, top in { true, false } do
		local f = UI.frame(gui, { Name = "Cine", AnchorPoint = Vector2.new(0, if top then 0 else 1), Position = UDim2.fromScale(0, if top then -0.12 else 1.12),
			Size = UDim2.fromScale(1, 0.11), BackgroundColor3 = Color3.new(), ZIndex = 41 })
		UI.tween(f, 0.14, { Position = UDim2.fromScale(0, if top then 0 else 1) })
		list[i] = f
	end
	return function()
		for i, f in list do
			if not f.Parent then continue end
			UI.tween(f, 0.18, { Position = UDim2.fromScale(0, if i == 1 then -0.12 else 1.12) })
			task.delay(0.2, function() f:Destroy() end)
		end
	end
end

-- uma peça descartável do cenário: ancorada, sem colisão, sem sombra, e some sozinha
local function piece(props: { [string]: any }, life: number, class: string?): BasePart
	local p = Instance.new(class or "Part") :: BasePart
	p.Name = "Supremo" p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false p.Material = Enum.Material.Neon
	for k, v in props do (p :: any)[k] = v end
	p.Parent = workspace
	task.delay(life, function() p:Destroy() end)
	return p
end

-- ===== O Supremo: cada elemento cai em cima do inimigo do seu jeito. secs = quanto falta para o golpe =====
local function body(view: any): (Vector3, number)
	local size: number = view.enemySize or 6
	return (view.enemyHome or V()) + V(0, size * 0.22, 0), size
end
local function element(env: Env, el: string, color: Color3, secs: number)
	local at, size = body(env.view)
	local few = calm(env)
	local floor = (env.view.center and env.view.center.Y + 1.4) or (at.Y - size * 0.45)
	local r = Random.new()
	if el == "Fire" then
		-- seis meteoros
		for i = 1, if few then 3 else 6 do
			task.delay((i - 1) * secs * 0.09, function()
				if not env.alive() then return end
				local land = at + V(r:NextNumber(-1, 1) * size * 0.3, r:NextNumber(-0.3, 0.3) * size, 0.6)
				local fall = math.max(0.15, secs * 0.42)
				local m = piece({ Shape = Enum.PartType.Ball, Size = V(1.6, 1.6, 1.6), Color = if i % 2 == 0 then color else Color3.fromRGB(255, 220, 120), Position = land + V(-7, size + 9, 0) }, fall + 0.02)
				UI.tween(m, fall, { Position = land }, Enum.EasingStyle.Linear)
				task.delay(fall, function() if env.alive() then Fx.burst(land, color, 10, 9, { life = 0.6 }) Sfx.play("hit", 0.15, 0.7, 0.8) end end)
			end)
		end
	elseif el == "Water" then
		-- três paredes de água varrendo
		for i = 1, 3 do
			task.delay((i - 1) * secs * 0.22, function()
				if not env.alive() then return end
				local go = math.max(0.25, secs * 0.6)
				local w = piece({ Size = V(0.8, size * 0.9 + 2.5, 7), Color = color, Transparency = 0.45, Position = V(at.X - 13, floor + size * 0.45 + 1, at.Z) }, go + 0.12)
				UI.tween(w, go, { Position = V(at.X + size * 0.5 + 2, floor + size * 0.45 + 1, at.Z), Transparency = 0.8 }, Enum.EasingStyle.Sine)
				Sfx.play("open", 0.1, 0.8, 0.7 + i * 0.12)
			end)
		end
	elseif el == "Lightning" then
		for i = 1, 3 do
			task.delay((i - 1) * secs * 0.3, function()
				if not env.alive() then return end
				Fx.strike(at + V((i - 2) * size * 0.22, 0, 0), if i == 2 then WHITE:Lerp(color, 0.4) else color, if few then 2 else 4)
				Sfx.play("rumble", 0.1, 0.8, 1.4 + i * 0.1) env.shake(0.8)
			end)
		end
	elseif el == "Wind" then
		for i = 1, if few then 4 else 8 do
			task.delay((i - 1) * secs * 0.1, function()
				if not env.alive() then return end
				local a = i / 8 * math.pi * 2
				Fx.slash(at + V(math.cos(a) * size * 0.45, math.sin(a) * size * 0.35, 0.8), if i % 2 == 0 then color else WHITE, 6 + size * 0.7, i % 2 == 0)
				Sfx.play("dodge", 0.2, 0.6, 0.8 + i * 0.07)
			end)
		end
	else
		-- sete cunhas brotando do chão
		for i = 1, if few then 4 else 7 do
			task.delay((i - 1) * secs * 0.08, function()
				if not env.alive() then return end
				local x = (i - 4) * size * 0.2
				local tall = size * r:NextNumber(0.35, 0.7) + 1.2
				local at0 = V(at.X + x, floor - tall, at.Z + (if i % 2 == 0 then 1.1 else -0.7))
				local w = piece({ Size = V(1.1, tall, 1.4), Color = color:Lerp(T.ink, if i % 2 == 0 then 0.15 else 0.35), Material = Enum.Material.Slate,
					CFrame = CFrame.new(at0) * CFrame.Angles(0, if x < 0 then math.pi / 2 else -math.pi / 2, 0) }, secs + 0.5, "WedgePart")
				UI.tween(w, 0.16, { Position = at0 + V(0, tall * 1.45, 0) }, Enum.EasingStyle.Back)
				Fx.dust(V(at.X + x, floor + 0.3, at.Z + 1), if x < 0 then -1 else 1, 6)
				Sfx.play("hit", 0.2, 0.7, 0.55)
			end)
		end
	end
end

-- o caminho da câmera de um plano ao outro (o plano é o mesmo: só o olhar anda)
local function glide(env: Env, shot: any, to: CFrame, secs: number)
	local from, t0 = shot.cf, os.clock()
	task.spawn(function()
		while env.view.shot == shot do
			local a = math.clamp((os.clock() - t0) / secs, 0, 1)
			shot.cf = from:Lerp(to, a * a * (3 - 2 * a))
			if a >= 1 then break end
			RunService.RenderStepped:Wait()
		end
	end)
end

-- Cena do Supremo. ev = o aviso do servidor ({userId, species, shiny, element, title, name}).
-- Devolve quanto a cena dura e em quanto tempo o golpe bate (o número só aparece aí)
function S.play(env: Env, ev: any): (number, number)
	local species: string = ev.species
	local sp = Cards.Species[species]
	local short = seen[species] == true
	seen[species] = true
	local total, impact = if short then S.SHORT else S.LONG, if short then 0.62 else 1.15
	local view, gui = env.view, env.gui
	local el: string = ev.element or sp.element
	local color: Color3 = Cards.Elements[el] or T.accent
	view.cine = (view.cine or 0) + 1
	local mine = view.cine
	if env.els.root then env.els.root.Visible = false end
	local off = bars(gui)
	-- a faixa: o retrato de quem faz e o nome do golpe em letra grande
	local band = UI.frame(gui, { Name = "Supremo", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(-1, 0.89), Size = UDim2.new(1, 0, 0, 92), BackgroundColor3 = color:Lerp(T.ink, 0.74), BackgroundTransparency = 0.1, ZIndex = 42 })
	for _, y in { 0, 1 } do UI.frame(band, { Size = UDim2.new(1, 0, 0, 3), Position = UDim2.new(0, 0, y, if y == 1 then -3 else 0), BackgroundColor3 = color, ZIndex = 43 }) end
	local hold = UI.frame(band, { Size = UDim2.fromOffset(96, 96), Position = UDim2.new(0, 34, 0.5, -54), BackgroundTransparency = 1, ZIndex = 44 })
	local face = Animator.new(hold, { kind = "creature", species = species, shiny = ev.shiny == true }):track()
	face:play("attack")
	UI.label(band, two("SUPREMO!", "ULTIMATE!"), { Size = UDim2.new(1, -170, 0, 18), Position = UDim2.fromOffset(150, 8), Font = Enum.Font.Arcade, TextSize = 16, TextColor3 = color:Lerp(WHITE, 0.35), ZIndex = 44 })
	local title = UI.label(band, if ev.title then Text.pick(ev.title) else Text.pick(sp.name), { Name = "Nome", Size = UDim2.new(1, -170, 0, 42), Position = UDim2.fromOffset(150, 26), Font = Enum.Font.Arcade,
		TextSize = 40, TextScaled = true, TextWrapped = false, TextColor3 = T.text, TextStrokeTransparency = 0, TextStrokeColor3 = T.ink, ZIndex = 44 })
	UI.new("UITextSizeConstraint", title, { MaxTextSize = 40, MinTextSize = 16 })
	-- embaixo: quem fez; com o Ápice, o nome do Ápice
	UI.label(band, if ev.name then Text.pick(sp.name) .. "  ·  " .. Text.pick(ev.name) else Text.pick(sp.name), { Size = UDim2.new(1, -170, 0, 18), Position = UDim2.fromOffset(150, 70), Font = T.fontBold, TextSize = 14, TextColor3 = T.text, ZIndex = 44 })
	UI.tween(band, 0.22, { Position = UDim2.fromScale(0, 0.89) }, Enum.EasingStyle.Back) -- em cima da tarja de baixo: o inimigo fica inteiro à vista
	Sfx.play("supreme")
	Sfx.play("cry", 0.02, 1.7, env.voice(species) * 0.85)
	env.hitstop(if short then 200 else 350)
	-- a câmera vai à carta e depois ao inimigo
	local card = env.cardPos(ev.userId)
	local shot = { cf = CFrame.lookAt(card + V(3.4, 1.4, 11), card + V(1.6, -0.2, 0)), k = 0 }
	env.dolly(shot, 1, 0.16)
	local at, size = body(view)
	task.delay(if short then 0.22 else 0.45, function()
		if view.cine ~= mine or not env.alive() then return end
		if view.shot == shot then glide(env, shot, CFrame.lookAt(at + V(-size * 0.45 - 2, size * 0.15 + 1.2, math.max(16, size * 2.1 + 4)), at), 0.22) end
		element(env, el, color, impact - (if short then 0.22 else 0.45))
	end)
	task.delay(impact, function()
		if view.cine ~= mine or not env.alive() then return end
		env.flash(color:Lerp(WHITE, 0.5), 0.5)
		env.shake(2.2) env.punch(6)
		Fx.ring(at, color, size * 2.4) Fx.ring(at, WHITE, size * 1.5) Fx.burst(at, color, 34, size * 2.2, { life = 0.9 })
		Sfx.play("break_", 0.02, 1.2, 0.85)
		if view.enemyAn then view.enemyAn:play("hurt") end
	end)
	task.delay(total - 0.22, function()
		if band.Parent then UI.tween(band, 0.2, { Position = UDim2.fromScale(1.05, 0.89) }) end
		off()
	end)
	task.delay(total, function()
		face:untrack() face:destroy()
		band:Destroy()
		if view.cine ~= mine or not env.alive() then return end -- outra cena (o golpe final) tomou o lugar
		if env.els.root and not env.result() then env.els.root.Visible = true end
		if view.shot == shot and not env.result() then env.dolly(shot, 0, 0.3) end
	end)
	return total, impact
end

-- o número do Supremo chega em cinco pancadas que somam o total (o último é o grande)
function S.sum(env: Env, amount: number, at: Vector3, popup: (Vector3, string, Color3, boolean?, number?) -> ())
	local each = math.floor(amount / 5)
	for i = 1, 5 do
		local n = if i == 5 then amount - each * 4 else each
		if n <= 0 then continue end
		task.delay((i - 1) * 0.1, function()
			if not env.alive() then return end
			popup(at + V((i - 3) * 1.7, (i % 2) * 1.2, 0), tostring(n), if i == 5 then T.accent else T.text, i == 5, if i == 5 then 1.5 else 1)
			Sfx.play("hit", 0.02, 0.7 + i * 0.1, 0.8 + i * 0.1)
			env.shake(0.3 + i * 0.1)
		end)
	end
end

-- golpe pesado em cima dele (mais de um quinto da vida): o corpo recua um passo e meio e volta
function S.recoil(env: Env)
	local view = env.view
	local part, home = view.enemyPart, view.enemyHome
	if not part or not home or view.recoiling then return end
	view.recoiling = true
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < 0.3 and view.enemyPart == part and env.alive() and view.recoiling do
			view.enemyHome = home + V(1.5 * math.sin(math.pi * (os.clock() - t0) / 0.3), 0, 0)
			RunService.RenderStepped:Wait()
		end
		if view.enemyPart == part and view.recoiling then view.enemyHome = home end
		view.recoiling = nil
	end)
end

-- quanto vai durar o próximo golpe final: o resultado precisa saber antes de ele começar
function S.finishTime(): number return if S.finishes >= 20 then S.QUICK else S.FINISH end

-- ===== Golpe final: o mundo para, a câmera chega no rosto e ele é arremessado =====
-- o = { element, perfect (o último foi Parry ou contra-ataque), stay (mural: o corpo é de outra cena) }. Devolve quanto dura
function S.finish(env: Env, o: any): number
	S.finishes += 1
	local short = S.finishes > 20
	local total, freeze = if short then S.QUICK else S.FINISH, if short then 0.2 else 0.45
	local view, gui = env.view, env.gui
	view.cine = (view.cine or 0) + 1
	local mine = view.cine
	view.recoiling = nil
	local band = gui:FindFirstChild("Supremo") :: Frame? -- o Supremo que derrubou sai da frente
	if band then UI.tween(band, 0.15, { Position = UDim2.fromScale(1.05, 0.89) }) end
	local part = view.enemyPart :: BasePart?
	local home: Vector3 = view.enemyHome or V()
	local size: number = view.enemySize or 6
	local color: Color3 = (o.element and Cards.Elements[o.element]) or T.accent
	if env.els.root then env.els.root.Visible = false end
	local off = bars(gui)
	local words = UI.label(gui, if o.perfect then two("FINAL PERFEITO!", "PERFECT FINISH!") else two("GOLPE FINAL!", "FINAL BLOW!"), { Name = "Final", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.8),
		Size = UDim2.new(0.9, 0, 0, 46), Font = Enum.Font.Arcade, TextSize = 36, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = if o.perfect then T.parry else T.accent, TextStrokeTransparency = 0, TextStrokeColor3 = T.ink, ZIndex = 43 })
	local pop = UI.new("UIScale", words, { Scale = 2.2 })
	UI.tween(pop, 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
	env.hitstop(freeze * 1000)
	env.shake(1.5) env.punch(5)
	Sfx.play("finish")
	local face = home + V(0, size * 0.22, 0)
	local shot = { cf = CFrame.lookAt(face + V(-size * 0.4 - 2, size * 0.1 + 0.8, math.max(14, size * 1.9 + 5)), face), k = 0 }
	env.dolly(shot, 1, 0.15)
	Fx.ring(face, WHITE, size * 1.6)
	task.delay(freeze, function()
		if view.cine ~= mine or not env.alive() or o.stay or not part or not part.Parent then return end
		local bb = part:FindFirstChildOfClass("BillboardGui")
		local holder = bb and bb:FindFirstChildOfClass("Frame")
		local secs = if short then 0.22 else 0.45
		local t0 = os.clock()
		Sfx.play("open", 0.02, 1.4, 0.6)
		task.spawn(function()
			while os.clock() - t0 < secs do
				if view.cine ~= mine or view.enemyPart ~= part or not env.alive() then return end
				local a = (os.clock() - t0) / secs
				view.enemyHome = home + V(8 * a, 4 * math.sin(math.pi * a * 0.75), 0)
				part.Position = view.enemyHome
				if holder then holder.Rotation = 620 * a end
				RunService.RenderStepped:Wait()
			end
			if view.enemyPart ~= part then return end
			local last = part.Position
			if bb then bb.Enabled = false end
			view.enemyHome = home
			-- vira cubinhos da cor do elemento
			local r = Random.new()
			for i = 1, if calm(env) then 12 else 30 do
				local from = last + V(r:NextNumber(-1, 1), r:NextNumber(-1, 1.5), r:NextNumber(-0.5, 1))
				local cube = piece({ Size = V(0.55, 0.55, 0.55), Color = if i % 3 == 0 then color:Lerp(WHITE, 0.5) else color, Position = from }, 0.7)
				UI.tween(cube, 0.65, { Position = from + V(r:NextNumber(-1, 1), r:NextNumber(-0.4, 1), r:NextNumber(-0.4, 0.6)) * r:NextNumber(3, 7), Size = V(0.08, 0.08, 0.08), Orientation = V(r:NextNumber(0, 360), r:NextNumber(0, 360), 0) })
			end
			Fx.ring(last, color, 12)
			Sfx.play("break_", 0.05, 0.9, 1.3)
		end)
	end)
	task.delay(total - 0.2, function()
		if words.Parent then UI.tween(words, 0.18, { TextTransparency = 1, TextStrokeTransparency = 1 }) end
		off()
	end)
	task.delay(total, function()
		words:Destroy()
		if view.cine ~= mine or not env.alive() then return end
		if env.els.root and not env.result() then env.els.root.Visible = true end
		if view.shot == shot and not env.result() then env.dolly(shot, 0, 0.25) end
		if env.result() then Sfx.play("good") end
	end)
	return total
end

-- ===== Por um Fio: a borda escurece em vermelho (sem piscar) e o coração bate até a pessoa sair do perigo =====
function S.danger(gui: Instance, on: boolean)
	local old = gui:FindFirstChild("Aperto")
	if not on then if old then old:Destroy() end return end
	if old then return end
	local f = UI.frame(gui, { Name = "Aperto", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 0 })
	for _, e in { { UDim2.new(1, 0, 0, 74), UDim2.fromScale(0, 0), 90 }, { UDim2.new(1, 0, 0, 74), UDim2.new(0, 0, 1, -74), 270 }, { UDim2.new(0, 96, 1, 0), UDim2.fromScale(0, 0), 0 }, { UDim2.new(0, 96, 1, 0), UDim2.new(1, -96, 0, 0), 180 } } do
		local edge = UI.frame(f, { Size = e[1], Position = e[2], BackgroundColor3 = Color3.fromRGB(150, 12, 24), BackgroundTransparency = 1, ZIndex = 0 })
		UI.new("UIGradient", edge, { Rotation = e[3], Transparency = NumberSequence.new(0, 1) })
		UI.tween(edge, 0.4, { BackgroundTransparency = 0.15 })
	end
	task.spawn(function()
		while f.Parent do Sfx.play("heart") task.wait(0.8) end
	end)
end

-- ===== A etiqueta do que o inimigo vai fazer, embaixo do painel dele. Devolve a altura que ela ocupa (0 = escondida) =====
-- it = enemy.intent do estado ({id, hits, need, have, cut}); at = {x, y, w} em pixels de projeto
function S.tag(root: GuiObject, els: { [string]: any }, it: any, x: number, y: number, w: number, turn: number): number
	local f = els.tag :: Frame?
	if not it or it.cut or not Intents.List[it.id] then
		if f then f.Visible = false end
		els.tagKey = nil
		return 0
	end
	local d = Intents.List[it.id]
	local fresh = els.tagOf ~= it.id .. turn
	if fresh then
		els.tagOf = it.id .. turn
		if it.id ~= "attack" then told[it.id] = (told[it.id] or 0) + 1 end
	end
	local teach = it.id ~= "attack" and (told[it.id] or 0) <= 2
	local bar = it.need ~= nil
	local h = 28 + (if teach then 16 else 0) + (if bar then 15 else 0)
	local wide = math.min(300, w)
	local pos = UDim2.fromOffset(x + math.floor((w - wide) / 2), y)
	local key = ("%s:%s:%s:%s:%d:%d"):format(it.id, tostring(it.hits), tostring(it.have), tostring(it.need), wide, turn)
	if not f or not f.Parent then
		f = UI.panel(root, { Name = "Aviso", BackgroundTransparency = 0.08, ZIndex = 3 })
		els.tag = f
		UI.new("UIScale", f)
	end
	local tag = f :: Frame
	tag.Position, tag.Size, tag.Visible = pos, UDim2.fromOffset(wide, h), true
	if els.tagKey ~= key then
		els.tagKey = key
		for _, c in tag:GetChildren() do if c:GetAttribute("Aviso") then c:Destroy() end end
		local function mine(o: Instance) o:SetAttribute("Aviso", true) end
		UI.tint(tag, d.color)
		mine(Icons.put(tag, d.icon, 20, UDim2.fromOffset(6, 4), 5))
		local head = Text.pick(d.name) .. "  ·  " .. (if it.id == "attack" then Text.pick(d.text):format(it.hits or 1) else Text.pick(d.text))
		local line = UI.label(tag, head, { Name = "Linha", Size = UDim2.new(1, -38, 0, 20), Position = UDim2.fromOffset(32, 4), Font = T.fontBold, TextSize = 13, TextWrapped = false, TextScaled = true, TextColor3 = d.color:Lerp(WHITE, 0.45), ZIndex = 5 })
		UI.new("UITextSizeConstraint", line, { MaxTextSize = 13, MinTextSize = 11 })
		mine(line)
		local under = 26
		if teach then
			local tip = UI.label(tag, Text.pick(d.tip), { Name = "Dica", Size = UDim2.new(1, -16, 0, 15), Position = UDim2.fromOffset(8, under), TextSize = 11, TextWrapped = false, TextScaled = true, TextColor3 = T.text, ZIndex = 5 })
			UI.new("UITextSizeConstraint", tip, { MaxTextSize = 12, MinTextSize = 11 })
			mine(tip)
			under += 16
		end
		if bar then
			local b = UI.bar(tag, T.break_, { Name = "Barra", Position = UDim2.fromOffset(8, under), Size = UDim2.new(1, -16, 0, 12), ZIndex = 4 })
			b.set((it.have or 0) / it.need, false)
			b.text(two("Interromper ", "Interrupt ") .. (it.have or 0) .. "/" .. it.need)
			mine(b.frame)
		end
	end
	if fresh then
		local sc = tag:FindFirstChildOfClass("UIScale") :: UIScale
		sc.Scale = 0.6
		UI.tween(sc, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
		Sfx.play(if it.id == "attack" then "page" elseif bar then "warn" else "note", 0.04)
	end
	return h + 3
end

return S
