--!strict
-- A tela das oito lutas do mural (Configs/Wanted): o cartaz que bate na tela, a plaquinha com o estado da regra, por que o Selo não vale
-- e o painel de quando ela vai embora. As três lutas dos passos (Configs/Steps.Fights) usam tudo, menos o cartaz. O desenho de cada luta fica em Lib/TwistActs; quem chama tudo é Controllers/CombatController.
-- Um erro aqui avisa uma vez no registro e a luta segue sem o enfeite.
local RS = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local Lib = script.Parent
local UI = require(Lib.UI)
local Sfx = require(Lib.Sfx)
local Icons = require(Lib.Icons)
local Pixel = require(Lib.Pixel)
local Animator = require(Lib.SpriteAnimator)
local Acts = require(Lib.TwistActs)
local Wanted = require(RS.Shared.Configs.Wanted)
local Steps = require(RS.Shared.Configs.Steps)
local League = require(RS.Shared.Configs.League)
local Trials = require(RS.Shared.Configs.Trials)
local Renown = require(RS.Shared.Configs.Renown)
local Text = require(RS.Shared.Configs.Text)
local T = UI.T
local M = {}
M.H = 26 -- altura da plaquinha; a mensagem do turno desce isto mais a folga
local GAP = 5
local rgb = Color3.fromRGB
local INK, PAPER = rgb(58, 34, 26), rgb(236, 212, 162)
local MID = Enum.TextXAlignment.Center
local function two(pt: string, en: string): string return if Text.lang == "en" then en else pt end

local h: any = nil -- o que a luta empresta, mais o que é desta luta (Lib/TwistActs explica)
local said: { [string]: boolean } = {}
local function guard(what: string, fn: (...any) -> any, ...: any): any
	local ok, out = pcall(fn, ...)
	if ok then return out end
	if not said[what] then said[what] = true warn("[TwistView] " .. what .. ": " .. tostring(out)) end
	return nil
end
local function act(hook: string, ...: any): any
	local fn = h and h.act[hook]
	return if fn then guard(h.id .. "." .. hook, fn, h, ...) else nil
end

-- duelo da Liga ou Prova do Bento (Core/Twists R.duelo): time em fila, sem cartaz e sem Selo
local function duelOf(id: any): any return League.Fights[id] or Trials.Fights[id] end

-- ===== plaquinha =====
local function drawIcon(slot: Frame, name: string, size: number)
	if slot:GetAttribute("Icon") == name then return end
	slot:SetAttribute("Icon", name)
	slot:ClearAllChildren()
	if Acts.Icons[name] then
		local f = UI.frame(slot, { Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, ZIndex = 5 })
		Pixel.render(Acts.Icons[name], Acts.Pal, f)
	else Icons.put(slot, name, size, UDim2.new(), 5) end
end
M.drawIcon = drawIcon
local function wide(text: string, size: number, font: any): number return TextService:GetTextSize(text, size, font, Vector2.new(1000, 100)).X end
local function lay()
	local p, top = h.plate, h.els.top
	local w = math.min(p.w or 200, h.els.topW or 330)
	p.f.Size = UDim2.fromOffset(w, M.H)
	p.f.Position = UDim2.fromOffset(top.Position.X.Offset + (h.els.topW or 330) / 2, 6 + (h.els.topH or 70) + GAP - 1)
end
local function pulse(loud: boolean, tone: number)
	local p = h.plate
	if not p.open then return end
	if p.tuck then p.late = tone return end -- mudou no meio do golpe: pula quando voltar
	p.pop.Scale = 1.16
	UI.tween(p.pop, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
	if loud then Sfx.play("reveal", 0.02, 0.4, tone) end
end
-- look = { icon, text, num, color, key, tone, hot, badge = ícone no lugar do número, after = palavra depois dele }. key muda = pulinho e som
local function drawPlate(quiet: boolean?)
	local p = h.plate
	local look = act("plate", h.tw)
	if type(look) ~= "table" then p.open = false p.f.Visible = false return end
	if look.custom then p.w = look.custom(p) or p.w
	else
		drawIcon(p.icon, look.icon, 18)
		p.text.Text = look.text
		p.num.Text = look.num or ""
		p.num.TextColor3 = look.color:Lerp(Color3.new(1, 1, 1), 0.35)
		p.after.Text = look.after or ""
		if look.badge then drawIcon(p.badge, look.badge, 18) end
		p.badge.Visible = look.badge ~= nil
		local k = UI.textK(p.f)
		local a = wide(look.text, 12 * k, T.fontBold) + 3
		local b = if look.badge then 20 elseif look.num then wide(look.num, 15, T.fontBold) + 4 else 0
		local c = if look.after then wide(look.after, 12 * k, T.fontBold) + 3 else 0
		local x = 30
		p.text.Size, p.text.Position = UDim2.new(0, a, 1, 0), UDim2.fromOffset(x, 0) x += a + 4
		p.num.Size, p.num.Position = UDim2.new(0, b, 1, 0), UDim2.fromOffset(x, 0)
		p.badge.Position = UDim2.new(0, x, 0.5, -9) x += b
		p.after.Size, p.after.Position = UDim2.new(0, c, 1, 0), UDim2.fromOffset(x + 4, 0) if c > 0 then x += c + 4 end
		p.w = x + 8
	end
	UI.tint(p.f, look.color)
	p.f.BackgroundColor3 = look.color:Lerp(T.ink, if look.hot then 0.62 else 0.84)
	p.hot = look.hot == true
	lay()
	if p.key ~= look.key then
		local first = p.key == nil
		p.key = look.key
		if not first and not quiet then pulse(true, look.tone or 1) end
	end
end
local function buildPlate()
	local f = UI.panel(h.els.root, { Name = "Twist", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(200, M.H), BackgroundTransparency = 0.08, Visible = false, ZIndex = 4 })
	local function word(props: any): TextLabel
		return UI.label(f, "", { Font = props.Font or T.fontBold, TextSize = props.TextSize or 12, TextWrapped = false, ZIndex = 5, Own = props.Own })
	end
	h.plate = { f = f, pop = UI.new("UIScale", f), icon = UI.frame(f, { Size = UDim2.fromOffset(18, 18), Position = UDim2.new(0, 7, 0.5, -9), BackgroundTransparency = 1, ZIndex = 5 }),
		badge = UI.frame(f, { Size = UDim2.fromOffset(18, 18), BackgroundTransparency = 1, ZIndex = 5, Visible = false }), text = word({}), num = word({ TextSize = 15, Own = true }), after = word({}) }
	-- o painel do inimigo muda de lugar e de tamanho (etiquetas, grupo, tela): a plaquinha vai junto
	for _, k in { "Position", "Size" } do h.els.top:GetPropertyChangedSignal(k):Connect(function() if h and h.plate and h.plate.f == f and f.Parent then guard("lay", lay) end end) end
end
-- o cartaz saiu: agora a regra fica escrita embaixo da vida dela
local function showPlate()
	if h.plate.open then return end
	h.plate.open = true
	drawPlate(true)
	h.plate.f.Visible = h.plate.open and not h.plate.tuck
	if h.plate.f.Visible then h.plate.pop.Scale = 0.3 UI.tween(h.plate.pop, 0.3, { Scale = 1 }, Enum.EasingStyle.Back) Sfx.play("click", 0.05, 0.8) end
end

-- ===== o cartaz =====
local function closePoster()
	local f = h and h.poster
	if not f then return end
	h.poster = nil
	f.Active = false
	Sfx.play("page", 0.05, 1.6, 0.9)
	UI.tween(f.pop, 0.2, { Scale = 0.12 })
	UI.tween(f, 0.2, { Position = UDim2.new(0.5, h.els.midX or 0, 0, 6 + (h.els.topH or 70) + 18), Rotation = 6 }).Completed:Once(function() f:Destroy() end)
	h.after(0.16, showPlate)
end
-- no golpe dela a plaquinha sai da frente: o aviso manda na tela, e a regra não muda nada ali
local function tuck(p: any, on: boolean)
	if p.tuck == on then return end
	p.tuck = on
	p.f.Visible = p.open == true and not on
	if on or not p.open then return end
	local late = p.late
	p.late = nil
	p.pop.Scale = 0.5
	if late then pulse(true, late) else UI.tween(p.pop, 0.2, { Scale = 1 }, Enum.EasingStyle.Back) end
end
local function openPoster(): boolean
	local w = h.poster_of
	local W, H = 326, 142
	local v = UI.view(h.gui)
	-- entre o painel de vida e os botões: não tapa nada que se aperte
	local y = math.max(82 + H / 2, v.Y * 0.42)
	local f = UI.new("TextButton", h.gui, { Name = "Procurado", Text = "", AutoButtonColor = false, Selectable = false, Size = UDim2.fromOffset(W, H), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, y), Rotation = -2, BackgroundColor3 = PAPER, BorderSizePixel = 0, ZIndex = 27 })
	h.poster = f
	UI.px(f, rgb(150, 104, 62), 3, 28)
	UI.frame(f, { Size = UDim2.fromScale(1, 0.12), Position = UDim2.fromScale(0, 0.88), BackgroundColor3 = rgb(206, 172, 118), ZIndex = 27 })
	for _, x in { 12, W - 20 } do UI.frame(f, { Size = UDim2.fromOffset(8, 8), Position = UDim2.fromOffset(x, 9), BackgroundColor3 = rgb(96, 88, 104), ZIndex = 30 }) end -- pregos
	UI.label(f, two("PROCURADO", "WANTED"), { Size = UDim2.new(1, -60, 0, 26), Position = UDim2.fromOffset(30, 8), Font = T.fontPixel, TextSize = 24, TextColor3 = rgb(156, 38, 34), TextXAlignment = MID, TextWrapped = false, ZIndex = 30, Own = true })
	UI.frame(f, { Size = UDim2.new(1, -40, 0, 2), Position = UDim2.fromOffset(20, 37), BackgroundColor3 = INK, BackgroundTransparency = 0.5, ZIndex = 29 })
	local pic = UI.frame(f, { Size = UDim2.fromOffset(84, 84), Position = UDim2.fromOffset(16, 46), BackgroundColor3 = rgb(96, 70, 58), ZIndex = 29, ClipsDescendants = true })
	UI.px(pic, INK, 2, 32)
	local hold = UI.frame(pic, { Size = UDim2.fromOffset(74, 74), Position = UDim2.fromOffset(5, 6), BackgroundTransparency = 1, ZIndex = 30 })
	local face = Animator.new(hold, h.spec(), true):track()
	if Acts.dress then guard("retrato", Acts.dress, h, face) end
	UI.label(f, Text.pick(w.name), { Size = UDim2.new(1, -122, 0, 22), Position = UDim2.fromOffset(110, 44), Font = T.fontBold, TextSize = 17, TextColor3 = INK, TextWrapped = false, ZIndex = 30 })
	UI.label(f, Text.pick(w.rule), { Size = UDim2.new(1, -124, 0, 64), Position = UDim2.fromOffset(110, 68), TextSize = 16, TextColor3 = INK, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 30 })
	f.Activated:Connect(function() if h and h.poster == f then guard("cartaz", closePoster) end end)
	-- bate na tela
	local pop = UI.new("UIScale", f, { Name = "pop", Scale = 1.7 })
	UI.tween(pop, 0.13, { Scale = 1 })
	h.after(0.12, function()
		Sfx.play("hit", 0.02, 0.9, 0.7) Sfx.play("page", 0.02, 3, 0.7)
		h.shake(0.9)
		if h.poster == f and not h.calm then pop.Scale = 1.05 UI.tween(pop, 0.16, { Scale = 1 }, Enum.EasingStyle.Back) end
		if face.play then face:play("look") end
	end)
	h.after(2.35, function() if h.poster == f then closePoster() end end)
	return true
end

-- ===== o que a luta chama =====
local chest: any = nil -- o baú atrás da Elite do passo "bau": enfeite sem regra, fora de h
local function dropChest()
	if not chest then return end
	for _, i in chest.live do i:Destroy() end
	chest = nil
end
-- c.enemy = quem se enfrenta; c.step = o passo da Jornada desta pessoa; c.calling() = há um aviso grande na tela; c.seat(quem) = troca a criatura em campo
-- c = { gui, els, view, popup, callout, say, flash, shake, punch, hitstop, look, center, worldPos, rig, defense, mode, settings, appearance, voice, eye = de quem são os olhos, me }
-- a Prova de Patente usa a regra de um passo ou cartaz com os números dela (Configs/Renown), sem o papel de Procurado
local function trialNum(tw: any): any?
	if type(tw) ~= "table" or tw.trial ~= true then return nil end
	for _, t in Renown.Trials do if t.twist == tw.id then return t.num end end
	return nil
end
function M.start(tw: any, c: any)
	M.stop()
	local id = type(tw) == "table" and tw.id
	local sat: any = if c.step == "bau" then Steps.ById.bau.foe else nil
	if not tw and sat and c.enemy.species == sat.species and c.enemy.elite == sat.elite then
		local live = {}
		chest = { live = live }
		chest.open = guard("bau", Acts.chest, { view = c.view, floor = c.view.center.Y + 1.4, own = function(i: Instance) table.insert(live, i) return i end })
		return
	end
	local duel = id and duelOf(id)
	local trial = trialNum(tw)
	local step: any = trial or (if id and not Wanted.Posters[id] then Steps.Fights[id] or duel else nil)
	local w: any = if step then { species = c.enemy.species } else id and Wanted.Posters[id]
	if not w or not Acts.List[id] then return end
	local mine = {}
	for k, v in c do mine[k] = v end
	h = mine
	h.id, h.tw, h.act, h.poster_of, h.num, h.two, h.data = id, tw, Acts.List[id], w, step or (Wanted.Num :: any)[id], two, {}
	h.step, h.duel = step ~= nil and not duel and trial == nil, duel ~= nil
	h.trial = trial ~= nil
	h.live, h.runs = {}, {}
	h.calm, h.less = c.settings().reducedFlash == true, c.settings().lowFx == true
	h.floor = c.view.center.Y + 1.4
	local me = h
	function h.on(): boolean return h == me end
	function h.own(i: Instance): any table.insert(me.live, i) return i end -- some junto com a luta
	function h.after(secs: number, fn: () -> ()) task.delay(secs, function() if h == me then guard(id .. ".depois", fn) end end) end
	function h.run(secs: number, fn: (number) -> (), done: (() -> ())?) table.insert(me.runs, { t0 = os.clock(), secs = secs, fn = fn, done = done }) end
	function h.redraw() if h == me then guard("placa", drawPlate) end end
	function h.spec(): any return act("spec") or { kind = "creature", species = w.species } end
	h.els.tw = M.H + GAP
	guard("placa", buildPlate)
	guard("desenho", Acts.adopt, h)
	act("start", tw)
	-- o Selo apagado responde ao toque: um botão invisível por cima dele
	local seal = h.els.b_seal
	if seal then
		local why = UI.new("TextButton", seal, { Name = "Why", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 21, Selectable = false, AutoButtonColor = false })
		why.Activated:Connect(function() if h == me then M.deny() end end)
		h.why = why
	end
	local late = h.data.late or h.late or 0 -- quem tem chegada própria bate o cartaz depois dela
	if step then h.after(0.7, showPlate) return end
	h.after(0.42 + late, function() -- depois da cortina
		if guard("cartaz", openPoster) then return end
		if h.poster then h.poster:Destroy() h.poster = nil end -- cartaz pela metade não fica na tela
		showPlate()
	end)
	h.after(3.2 + late, showPlate) -- se o cartaz não veio, a regra aparece mesmo assim
end
function M.on(): boolean return h ~= nil end
function M.poster(): boolean return h ~= nil and h.poster ~= nil end -- o cartaz está aberto, no meio da tela
-- a regra em uma frase, para a dica do 1º turno
function M.rule(tw: any): string?
	local w = trialNum(tw) or (type(tw) == "table" and tw.id and (Wanted.Posters[tw.id] or Steps.Fights[tw.id] or duelOf(tw.id)))
	return if w then Text.pick(w.rule) else nil
end
function M.refresh(s: any, menuOpen: boolean?)
	if not h or type(s.twist) ~= "table" or s.twist.id ~= h.id then return end
	h.tw, h.state = s.twist, s
	if h.why then h.why.Visible = s.sealOk ~= true end -- valendo, o toque é do próprio botão
	if h.poster and (menuOpen or s.phase == "enemy") then guard("cartaz", closePoster) end
	act("refresh", s.twist, s)
	if h.plate then guard("placa", if h.plate.open then drawPlate else lay) end
end
-- devolve true quando o desenho daqui já conta o que aconteceu, e a luta não precisa do dela
function M.event(ev: any): boolean
	if not h then return false end
	if ev.type == "sealNo" then if ev.userId == h.me then M.deny() end return true end
	if ev.type == "twist" and ev.id ~= h.id then return true end
	return act("event", ev) == true or ev.type == "twist"
end
-- quanto a luta deve segurar este efeito, para a cena curta acabar primeiro
function M.defer(ev: any): number
	if not h or ev.held then return 0 end
	local n = act("defer", ev)
	return if type(n) == "number" and n > 0.02 then n else 0
end
-- um passo por quadro, no fim do laço da luta
function M.step(dt: number)
	if not h then return end
	local me = h
	for i = #me.runs, 1, -1 do
		local r = me.runs[i]
		if r.dead then table.remove(me.runs, i) continue end
		local a = math.clamp((os.clock() - r.t0) / r.secs, 0, 1)
		guard(me.id .. ".anda", r.fn, a)
		if a >= 1 then table.remove(me.runs, i) if r.done then guard(me.id .. ".fim", r.done) end end
		if h ~= me then return end
	end
	act("step", dt)
	local p = me.plate
	if p then guard("placa", tuck, p, me.defense() ~= nil) end
	if p and p.hot and p.f.Visible and not me.less then p.pop.Scale = 1.03 + math.sin(os.clock() * 7) * 0.03 end -- urgente: pulsa perto de uma vez por segundo
end
-- acabou (vitória, derrota ou fuga): o cartaz sai e cada desenho arruma o fim. Devolve quantos segundos a cena do fim ainda dura
function M.over(r: any): number
	local mine = chest
	if mine and mine.open and r.win then task.delay(0.35, function() if chest == mine then guard("bau", mine.open) end end) end
	if not h then return 0 end
	if h.poster then h.poster:Destroy() h.poster = nil end
	local n = act("over", r)
	return if type(n) == "number" then n else 0
end
-- luta de um passo da Jornada (com regra ou com o baú): a derrota chama de volta na hora
function M.isStep(): boolean return chest ~= nil or (h ~= nil and h.step == true) end
function M.stop()
	dropChest()
	local me = h
	h = nil
	if not me then return end
	if me.act.stop then guard(me.id .. ".stop", me.act.stop, me) end
	for _, i in me.live do if typeof(i) == "Instance" then i:Destroy() end end
	if me.poster then me.poster:Destroy() end
	if me.plate then me.plate.f:Destroy() end
	if me.els then me.els.tw = nil end
end

-- ===== o Selo não vale =====
local NO: { { any } } = {
	{ { pt = "Selo não cola em cartaz.", en = "Seals don't stick to posters." }, { pt = "Procurado se vence na mão.", en = "Outlaws go down the hard way." } },
	{ { pt = "O Bento quer a culpada, não a carta dela.", en = "Bento wants the culprit, not its card." }, { pt = "Vence primeiro. Coleciona depois.", en = "Win first. Collect later." } },
	{ { pt = "Prender em carta? Isso é mudança, não prisão.", en = "Into a card? That's moving house, not jail." }, { pt = "Nesta luta o Selo fica no bolso.", en = "Your Seals stay in your pocket here." } },
}
-- na fila da árvore só a última pode ser presa (why = "step")
local NO_STEP: { { any } } = {
	{ { pt = "Só a última entra na carta.", en = "Only the last one fits the card." }, { pt = "As outras não querem furar a fila.", en = "The others won't cut the line." } },
	{ { pt = "Selo? Só na última.", en = "A Seal? Only on the last one." }, { pt = "Com plateia ele trava.", en = "It gets stage fright." } },
}
-- duelo: criatura de gente não se prende
local NO_DUEL: { { any } } = {
	{ { pt = "Essa criatura já tem dono.", en = "That critter's already taken." }, { pt = "Selo aqui seria roubo. Com testemunha.", en = "Sealing it would be theft. With a witness." } },
	{ { pt = "Selo não vale em duelo.", en = "No Seals in duels." }, { pt = "Ganha na mão.", en = "Win it by hand." } },
}
-- na Prova de Patente não há carta para ganhar
local NO_TRIAL: { { any } } = {
	{ { pt = "Prova se vence na mão.", en = "A Trial is won by hand." }, { pt = "Aqui o Selo não conta.", en = "Seals don't count here." } },
}
local lastNo, denied = 0, 0
function M.deny()
	if not h or os.clock() - denied < 0.5 or h.state and h.state.sealOk == true then return end
	denied = os.clock()
	local NO = if h.duel then NO_DUEL elseif h.trial then NO_TRIAL elseif h.step then NO_STEP else NO
	lastNo = lastNo % #NO + 1
	Sfx.play("fake", 0.03)
	h.say(Text.pick(NO[lastNo][1]), T.accent, Text.pick(NO[lastNo][2]))
end

-- ===== foi embora =====
local BYE = {
	{ pt = "Deixou um bilhete: \"volto já\". O relógio riu.", en = "It left a note: \"back soon\". The clock laughed." },
	{ pt = "Perdeu a luta, mas não perdeu a hora.", en = "It skipped the fight, not the appointment." },
	{ pt = "Ninguém ganhou. O relógio ganhou.", en = "Nobody won. The clock won." },
}
local lastBye = 0
function M.escaped(gui: Instance, species: string, close: () -> ()): Frame
	lastBye = lastBye % #BYE + 1
	local W = 330
	local f = UI.panel(gui, { Name = "FoiEmbora", Size = UDim2.fromOffset(W, 236), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(1, 20, 0.5, 0), ZIndex = 50 })
	UI.tint(f, T.parry)
	UI.label(f, two("FOI EMBORA!", "GOT AWAY!"), { Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 10), TextXAlignment = MID, Font = T.fontPixel, TextSize = 24, TextColor3 = T.parry, TextWrapped = false, ZIndex = 51 })
	-- ela correndo, no retrato; o relógio do lado
	local pic = UI.frame(f, { Size = UDim2.fromOffset(72, 72), Position = UDim2.fromOffset(16, 52), BackgroundColor3 = rgb(38, 52, 74), ClipsDescendants = true, ZIndex = 51 })
	UI.px(pic, T.edge, 2, 56)
	local run = Animator.new(UI.frame(pic, { Size = UDim2.fromOffset(62, 62), Position = UDim2.fromOffset(5, 5), BackgroundTransparency = 1, ZIndex = 52 }), { kind = "creature", species = species }):track()
	if run.play then run:play("walk") end
	UI.label(f, Text.pick(BYE[lastBye]), { Size = UDim2.new(1, -118, 0, 72), Position = UDim2.fromOffset(102, 52), TextSize = 15, ZIndex = 51 })
	local row = UI.frame(f, { Size = UDim2.new(1, -32, 0, 42), Position = UDim2.fromOffset(16, 132), BackgroundColor3 = T.good:Lerp(T.ink, 0.8), ZIndex = 51 })
	UI.px(row, T.good:Lerp(T.ink, 0.25))
	Icons.put(row, "clock", 24, UDim2.new(0, 9, 0.5, -12), 52)
	UI.label(row, two("Nada foi perdido: nem ouro, nem Frasco.\nDá para tentar de novo.", "Nothing lost: not gold, not your Flask.\nYou can try again."), { Size = UDim2.new(1, -46, 1, 0), Position = UDim2.fromOffset(40, 0), Font = T.fontBold, TextSize = 12, ZIndex = 52 })
	local b = UI.button(f, Text.get("continue"), close, { Size = UDim2.fromOffset(180, 46), Position = UDim2.new(0.5, -90, 0, 180), ZIndex = 52, BackgroundColor3 = rgb(104, 78, 30) })
	b:SetAttribute("PadFirst", true)
	UI.gold(b, true)
	Sfx.play("open", 0.02, 0.9, 0.9)
	UI.tween(f, 0.3, { Position = UDim2.new(1, -W - 16, 0.5, 0) }, Enum.EasingStyle.Back)
	return f
end
return M
