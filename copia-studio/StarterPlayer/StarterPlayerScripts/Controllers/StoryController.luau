--!strict
-- Conversa com quem está no mapa, narrador, pistas, dado de vinte lados, cenas de contrato e de amizade, e os desenhos dos moradores.
-- A janela serve a qualquer um: morador fixo ou encontro da estrada (StoryView com app, answer e pos).
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Input = require(Lib.Input)
local Sfx = require(Lib.Sfx)
local Animator = require(Lib.SpriteAnimator)
local Gen = require(Lib.SpriteGen)
local Die = require(Lib.Die)
local Icons = require(Lib.Icons)
local CardReveal = require(Lib.CardReveal)
local HD = require(script.Parent.HD2D)
local WorldCamera = require(script.Parent.WorldCamera)
local Consequences = require(script.Parent.Consequences)
local Cutscene = require(script.Parent.CutsceneController)
local Vote = require(script.Parent.StoryVote)
local Net = require(RS.Shared.NetClient)
local Story = require(RS.Shared.Configs.Story)
local Text = require(RS.Shared.Configs.Text)
local Flags = require(RS.Shared.Configs.Flags)
local Rules = require(RS.Shared.Logic.StoryRules)
local FriendRules = require(RS.Shared.Logic.FriendRules)
local Places = require(RS.Shared.Configs.World)
local Data = require(script.Parent.DataController)
local T = UI.T
local lp = Players.LocalPlayer
local C = {}
local gui: ScreenGui
local over: ScreenGui -- o que aparece por cima de tudo: a votação e o dado
local dlg: Frame
local dText: TextLabel
local dOpts: ScrollingFrame
local dName: TextLabel
local dFace: Frame
local dHearts: Frame
local nar: TextLabel
local dTitle: TextLabel
local band: Frame
local nTitle: TextLabel
local tap: TextButton
local curNpc = ""
local curSpot: BasePart? = nil -- onde está quem fala agora
local faceNpc = ""
local speaker = "" -- quem está falando numa cena
-- os moradores no mapa: a peça do servidor manda na posição
local npcs: { [string]: { spot: BasePart, view: Part, an: any, look: number, near: boolean, mark: TextLabel, tag: TextLabel } } = {}
local function L(pt: string, en: string): string return if Text.lang == "en" then en else pt end

-- Narrador: uma frase de cada vez, com o tempo de leitura dela; as outras esperam na fila.
-- No meio da conversa ele também espera: a faixa taparia o rosto de quem fala.
local lines: { { text: string, title: string? } } = {}
local telling = false
local rolling = false -- o dado está na tela
local scene = false -- uma cena de morador ou uma carta de presente está na tela
local hush = 0
-- "Dialog" desliga os avisos do mapa e liga o foco do controle enquanto qualquer uma destas telas estiver aberta
local function mark() lp:SetAttribute("Dialog", if dlg.Visible or scene or Vote.open() then true else nil) end
-- o que ficou velho sai da fila e da tela
local function quiet() table.clear(lines) hush += 1 end
local function narrate(text: string, title: string?)
	if #lines >= 4 then table.remove(lines, 1) end
	table.insert(lines, { text = text, title = title })
	if telling then return end
	telling = true
	lp:SetAttribute("Telling", true)
	task.spawn(function()
		while #lines > 0 do
			while dlg.Visible or rolling or scene or lp:GetAttribute("Cinema") ~= nil or lp:GetAttribute("Arena") ~= nil do task.wait(0.15) end
			local l = table.remove(lines, 1) :: any
			if not l then break end
			local mine = hush
			local top = if l.title then 18 else 0
			nTitle.Text = l.title or ""
			nar.Text = l.text
			nar.Position = UDim2.new(0.5, -280, 0, 60 + top)
			band.Size = UDim2.fromOffset(640, 56 + top)
			nar.Visible, nTitle.Visible, band.Visible = true, l.title ~= nil, true
			nar.TextTransparency, nTitle.TextTransparency, band.BackgroundTransparency = 1, 1, 1
			UI.tween(band, 0.25, { BackgroundTransparency = 0.3 })
			UI.tween(nTitle, 0.25, { TextTransparency = 0 })
			UI.tween(nar, 0.35, { TextTransparency = 0 })
			local t = os.clock() + math.max(2.6, 1.4 + (utf8.len(l.text) or #l.text) * 0.05)
			while os.clock() < t and mine == hush and not dlg.Visible and lp:GetAttribute("Arena") == nil do task.wait(0.1) end
			UI.tween(nar, 0.25, { TextTransparency = 1 })
			UI.tween(nTitle, 0.25, { TextTransparency = 1 })
			UI.tween(band, 0.25, { BackgroundTransparency = 1 })
			task.wait(0.27)
			nar.Visible, nTitle.Visible, band.Visible = false, false, false
		end
		telling = false
		lp:SetAttribute("Telling", nil)
	end)
end

-- na conversa a câmera enquadra os dois acima do painel
local function rootOf(): BasePart? return lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart? end
local function frameTalk(height: number)
	local root = rootOf()
	local spot = curSpot
	local sc = gui:FindFirstChildOfClass("UIScale")
	if not root or not spot or (workspace.CurrentCamera.CameraType ~= Enum.CameraType.Custom and not WorldCamera.filming()) then return end
	local free = 1 - (height + 8) * (if sc then sc.Scale else 1) / workspace.CurrentCamera.ViewportSize.Y
	WorldCamera.talk(root, spot, math.clamp(free, 0.35, 0.8))
	local rig = HD.rig(lp)
	if rig then task.delay(0.45, function() rig.anim:setMirror((spot.Position - root.Position):Dot(workspace.CurrentCamera.CFrame.RightVector) < 0) end) end
end
-- hold: o painel some mas a câmera fica nos dois (o dado está rolando)
local holding = 0
local staging = false -- uma cena vai usar a câmera, ou já está usando
local asked = 0 -- conta as respostas do servidor: a janela que ficou sem resposta fecha
local function closeDialog(hold: boolean?)
	asked += 1
	if dlg.Visible then
		holding += 1
		local my = holding
		if hold then task.delay(7, function() if my == holding and not staging and not dlg.Visible then WorldCamera.back() end end) else WorldCamera.back() end
		UI.leave(dlg, dlg.Size.Y.Offset + 16, nil, "close")
	end
	dlg.Visible = false curNpc = "" curSpot = nil
	mark()
end
-- fala letra por letra, com uma voz para cada um; tocar no texto mostra tudo de uma vez
local VOICE: { [string]: number } = { mara = 1.25, tito = 1.7, brasa = 0.8 }
-- gente nova também tem voz própria: sempre a mesma para o mesmo nome
local function voice(npc: string): number
	local n = 0
	for _, b in { string.byte(npc, 1, 24) } do n = (n * 31 + b) % 97 end
	return VOICE[npc] or 0.85 + n / 97 * 0.7
end
local typing = 0
local function typeOut(text: string, npc: string)
	typing += 1
	local my = typing
	dText.Text = text
	dText.MaxVisibleGraphemes = 0
	task.spawn(function()
		local n = utf8.len(text) or #text
		local i = 0
		while i < n do
			if my ~= typing or not dlg.Visible then return end
			if dText.MaxVisibleGraphemes == -1 then return end
			i = math.min(n, i + 2)
			dText.MaxVisibleGraphemes = i
			if i % 4 == 0 then Sfx.play("talk", 0.12, 1, voice(npc)) end
			task.wait(0.035)
		end
		dText.MaxVisibleGraphemes = -1
	end)
end
-- quem fala sem ser morador fixo não tem peça no mapa: esta, invisível, marca o lugar para a câmera e para a distância
local stand: Part? = nil
local function standAt(pos: Vector3): BasePart
	local p = stand
	if not p then
		p = Instance.new("Part") :: Part
		stand = p
		p.Name = "TalkSpot" p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Transparency = 1 p.Size = Vector3.one
		p.Parent = workspace
	end
	p.Position = pos
	return p
end
local TEXT_W = 416 -- largura da fala no painel
-- a caixa cresce com a fala: nenhuma linha fica escondida
local function textHeight(s: string): number
	-- quem pediu letra maior ganha uma caixa maior (UI.textK só existe quando a opção existe)
	local k = if (UI :: any).textK then (UI :: any).textK(dText) else 1
	return math.clamp(TextService:GetTextSize(s, math.floor(15 * k + 0.5), T.font, Vector2.new(TEXT_W, 1000)).Y + 4, 44, 124)
end
-- uma opção: a escolha, o preço dela e, no dado, de onde vem o bônus
local function optionRow(o: any, i: number, pick: () -> ()): number
	local b = UI.button(dOpts, "", pick, { Name = "Opt_" .. o.id, LayoutOrder = i })
	local h = Vote.face(b, o)
	b.Size = UDim2.new(1, -8, 0, h)
	return h
end
-- v: ver StoryView no contrato das obras. Sem "friend" não há corações; "answer" é o Remote que recebe a escolha ("close" só fecha).
local function showView(v: any)
	if scene or Vote.open() then return end
	local n = (Story.Npcs :: any)[v.npc]
	local fresh = not dlg.Visible or curNpc ~= v.npc
	asked += 1
	curNpc = v.npc
	curSpot = if v.pos then standAt(v.pos) elseif npcs[v.npc] then npcs[v.npc].spot else nil
	dlg.Visible = true
	mark()
	dName.Text = v.name
	dHearts:ClearAllChildren()
	if v.friend then
		local all = math.max(#Story.FriendLevels, v.friend)
		for i = 1, all do Icons.put(dHearts, if i <= v.friend then "heart" else "heartoff", 18, UDim2.new(0.5, (i - 1 - all / 2) * 22 + 2, 0, 0), 2) end
	end
	-- nome do contrato em cima da fala; o painel tem a altura da fala e das opções
	local top = if v.title then 26 else 0
	dTitle.Visible = v.title ~= nil
	dTitle.Text = (v.title or "") .. (if v.note then "   ·   " .. v.note else "")
	local tall = textHeight(v.text)
	dText.Position = UDim2.fromOffset(150, 10 + top)
	dText.Size = UDim2.new(1, -164, 0, tall)
	tap.Position, tap.Size = dText.Position, dText.Size
	local head = 12 + top + tall
	dOpts.Position = UDim2.fromOffset(148, head)
	dOpts.Size = UDim2.new(1, -154, 1, -head - 4)
	typeOut(v.text, v.npc)
	-- rosto de quem fala ao lado da fala
	if faceNpc ~= v.npc then
		faceNpc = v.npc
		if C.face then C.face:destroy() end
		dFace:ClearAllChildren()
		UI.px(dFace, T.line)
		local holder = UI.frame(dFace, { Size = UDim2.fromOffset(124, 124), Position = UDim2.new(0.5, -62, 0, 6), BackgroundTransparency = 1 })
		C.face = Animator.new(holder, { kind = "trainer", appearance = v.app or (n and n.app) or { body = 1, hair = 1, outfit = 1, skin = 1, hairColor = 1 } }):track()
	end
	-- o rosto acompanha o que se diz: a fala pode trazer a pose dela (triste, com medo, contente)
	if C.face then C.face:play(if v.pose and Gen.poses[v.pose] then v.pose else "talk") end
	for _, c in dOpts:GetChildren() do if c:IsA("GuiButton") then c:Destroy() end end
	dOpts.CanvasPosition = Vector2.zero
	local list = 0
	for i, o in v.options do
		list += 5 + optionRow(o, i, function()
			if o.id == "close" then return closeDialog() end
			if not v.answer and (o.id:sub(1, 4) == "end_" or o.id == "accept") then closeDialog(o.id == "end_talk")
			else
				-- espera a resposta com os botões apagados; se ela não vier, a conversa acabou
				for _, c in dOpts:GetChildren() do if c:IsA("TextButton") then UI.off(c, true) end end
				asked += 1
				local my = asked
				task.delay(1.6, function() if my == asked and dlg.Visible then closeDialog(true) end end)
			end
			Net.fire(v.answer or "StoryChoose", { npc = v.npc, opt = o.id })
		end)
	end
	local sc = gui:FindFirstChildOfClass("UIScale")
	local room = workspace.CurrentCamera.ViewportSize.Y / (if sc then sc.Scale else 1)
	local h = math.clamp(head + list + 8, 190, math.max(264, room * 0.66)) -- tela alta mostra todas as opções; a baixa rola
	if not fresh then h = math.max(h, dlg.Size.Y.Offset) end -- o painel não encolhe no meio da conversa: os botões ficam no lugar
	dlg.Size = UDim2.fromOffset(580, h)
	if fresh then
		frameTalk(h)
		UI.enter(dlg, UDim2.fromOffset(0, h + 16), "open", nil, UDim2.new(0.5, 0, 1, -8))
	end
end

-- ===== cenas =====
-- Uma fila só para tudo o que toma a tela: cena do dado, fim de contrato, cena de amizade, consequência tardia e carta de presente.
-- Cada uma espera a luta, o menu, a conversa e o dado; no fim a câmera sempre volta para a pessoa.
local queue: { () -> () } = {}
local function taken(): boolean
	return dlg.Visible or rolling or Vote.open() or lp:GetAttribute("Arena") ~= nil or lp:GetAttribute("InBattle") ~= nil or lp:GetAttribute("Cinema") ~= nil or lp:GetAttribute("MenuOpen") ~= nil
end
local function stage(run: () -> ())
	table.insert(queue, run)
	if staging then return end
	staging = true
	task.spawn(function()
		while #queue > 0 do
			while taken() do task.wait(0.15) end
			holding += 1
			local job = table.remove(queue, 1) :: () -> ()
			local ok, err = pcall(job)
			if not ok then
				warn("[Story] " .. tostring(err))
				scene = false speaker = ""
				mark()
			end
			if #queue == 0 and not dlg.Visible then WorldCamera.back() end
		end
		staging = false
	end)
end
local function untilTold(secs: number)
	local t = os.clock()
	while telling and os.clock() - t < secs do task.wait(0.1) end
end
-- o contrato acabou: a câmera vai até a marca que ele deixou no mapa enquanto o narrador conta o que mudou
local function epilogue(d: any)
	quiet()
	Sfx.play("good")
	local spot = Consequences.spots[d.id]
	local root = rootOf()
	if spot and root and (root.Position - spot[1]).Magnitude < 130 then WorldCamera.show(spot[1], spot[2]) else WorldCamera.back() end
	narrate(d.text, d.title)
	if d.gain and d.gain ~= "" then UI.toast(d.gain, T.accent, 4) end
	untilTold(10)
end
-- tempo depois, longe dali: o mundo mostra o que a decisão mudou
local function late(d: any)
	local root = rootOf()
	Sfx.play("reveal")
	if root and (root.Position - d.pos).Magnitude < 130 then WorldCamera.show(d.pos + Vector3.new(0, 2.5, 0), 18) end
	narrate(d.text, d.title)
	untilTold(10)
end
-- cena curta com um morador: a da amizade ou a do 1 e do 20. Os textos estão em Configs/Story; o servidor só diz qual é.
local function playScene(d: any)
	local n = (Story.Npcs :: any)[d.npc]
	local ct = if d.contract then (Story.Contracts :: any)[d.contract] else nil
	local src = if ct then ct[d.nat] elseif n then n.quests[d.level] else nil
	if not n or not src then return end
	local lines: { any } = {}
	for _, l in src.scene do
		local said = l.by and d.ending and l.by[d.ending] or l
		table.insert(lines, { text = Text.pick(said), npc = l.who == "npc", cam = l.cam or "both", pose = l.pose })
	end
	if d.gift then table.insert(lines, { text = d.gift, npc = true, cam = "both" }) end
	local e = npcs[d.npc]
	local at = if ct then Consequences.spots[d.contract] else nil
	if not ct then quiet() end
	scene = true
	mark()
	Cutscene.scene({
		title = Text.pick(src.title), name = n.name, app = n.app, pitch = voice(d.npc), hearts = if ct then nil else d.level, lines = lines,
		who = if e then e.spot else nil, spot = if src.spot then src.spot elseif at then { pos = at[1], dist = at[2] } else nil,
		act = function(pose: string?, talking: boolean)
			speaker = if talking then d.npc else ""
			if e then e.an:play(pose or "idle") end
		end,
	})
	speaker = ""
	scene = false
	mark()
end
-- carta de presente: abre depois da cena e do narrador
local function openGift(g: any)
	untilTold(12)
	while taken() do task.wait(0.2) end
	local s = Data.slot()
	local open = true
	scene = true
	mark()
	local f = CardReveal.show(gui, { species = g.species, sync = g.sync, shiny = g.shiny, title = g.from, calm = s ~= nil and Data.settings ~= nil and Data.settings().reducedFlash, fresh = s ~= nil and (s.album.captured[g.species] or 1) <= 1 }, function() open = false end)
	while open and f.Parent and lp:GetAttribute("InBattle") == nil do task.wait(0.1) end
	f:Destroy()
	scene = false
	mark()
	-- a tela escura da carta sai aos poucos
	local veil = UI.frame(gui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(8, 6, 14), BackgroundTransparency = 0.18, ZIndex = 60 })
	Sfx.play("close")
	UI.tween(veil, 0.22, { BackgroundTransparency = 1 })
	task.wait(0.24)
	veil:Destroy()
end
-- o dado rola à vista de todos: a conversa de um contrato, ou o empate de uma votação (d.tie)
local rolls = 0
local function rollDie(d: any)
	quiet()
	Vote.hide()
	rolls += 1
	local my = rolls
	rolling = true
	task.delay(5.5, function() if my == rolls then rolling = false end end) -- aconteça o que acontecer, a fila anda
	local note = if d.tie then d.tie.say elseif d.who then L(d.who .. " fala pelo grupo", d.who .. " speaks for the party") else nil
	local tag = if note then UI.label(over, note, { Size = UDim2.new(1, -40, 0, 38), Position = UDim2.new(0, 20, 0.5, 108), TextSize = 14, TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Top, TextStrokeTransparency = 0.4, ZIndex = 61 }) else nil
	Die.roll(over, d.roll, d.need, d.ok, {
		need = if d.tie then L("Empate! O dado decide", "A tie! The die decides") else L("Precisa de %d ou mais", "Needs %d or more"):format(d.need),
		good = if d.tie then ("%d!  %s"):format(d.roll, d.tie.won) else L("%d! Deu certo!", "%d! It worked!"):format(d.roll),
		bad = L("%d. Não foi desta vez.", "%d. Not this time."):format(d.roll),
	})
	if tag then tag:Destroy() end
	if my == rolls then rolling = false end
	-- errou: a câmera volta, a não ser que a cena do 1 já venha vindo
	if not d.ok then task.delay(0.6, function() if not staging and not dlg.Visible and not rolling then holding += 1 WorldCamera.back() end end) end
end

local function attachNpc(spot: BasePart)
	local id = spot:GetAttribute("NpcId") :: string
	local n = Story.Npcs[id]
	if not n then return end
	if npcs[id] then npcs[id].spot = spot return end -- a peça dele saiu do aparelho e voltou: o desenho segue a que existe
	local view = Instance.new("Part") view.Name = "Npc_" .. id view.Anchored = true view.CanCollide = false view.CanQuery = false view.CanTouch = false view.Transparency = 1 view.Size = Vector3.one
	-- a peça do servidor fica meio stud acima do chão; o desenho tem 6,2 de altura e nasce no centro
	view.Position = spot.Position + Vector3.new(0, 2.5, 0) view.Parent = workspace
	local bb, an = Animator.billboard(view, { kind = "trainer", appearance = n.app }, 6.2, 0.1)
	bb.Parent = view
	local tag = UI.label(an.holder, n.name, { Size = UDim2.new(2.4, 0, 0.14, 0), Position = UDim2.new(-0.7, 0, -0.17, 0), TextXAlignment = Enum.TextXAlignment.Center, TextScaled = true, Font = T.fontBold, TextStrokeTransparency = 0.3 })
	UI.new("UITextSizeConstraint", tag, { MaxTextSize = 16 }) -- quem está perto da câmera não vira letreiro
	local mark = UI.label(an.holder, "!", { Size = UDim2.fromScale(0.4, 0.3), Position = UDim2.fromScale(0.3, -0.47), TextXAlignment = Enum.TextXAlignment.Center, TextScaled = true, Font = Enum.Font.Arcade, TextColor3 = T.accent, TextStrokeTransparency = 0, TextStrokeColor3 = T.bg, Visible = false })
	npcs[id] = { spot = spot, view = view, an = an, look = os.clock() + math.random(4, 9), near = false, mark = mark, tag = tag }
	C.marks()
end
-- "!" quem tem contrato para você; "?" quem espera a sua decisão ou a notícia de um pedido cumprido
function C.marks()
	local s = Data.slot()
	for id, e in npcs do
		local txt = ""
		local cid = if s then Rules.pick(s, id) else nil
		if s and cid and Flags.isOn("Contracts") then
			local st = s.contracts[cid]
			local state = if st then st.state else "none"
			if state == "none" and s.trainer.level >= (Story.Contracts :: any)[cid].level then txt = "!" elseif state == "ready" then txt = "?" end
		end
		if s and txt == "" and Flags.isOn("Friendship") and FriendRules.ready(s, id, os.time()) then txt = "?" end
		e.mark.Text = txt
		e.mark.Visible = txt ~= ""
	end
end
-- NPC vivo: anda quando a peça anda, olha para quem chega perto, conversa quando o diálogo está aberto. Parado, faz o que é dele:
-- de dia trabalha (Mara pesca, Tito escreve, Dona Brasa martela), à noite senta na fogueira com a caneca, de madrugada cochila na porta
local WORK = { mara = "fish", tito = "write", brasa = "forge" } :: { [string]: string }
-- para onde cada um fica virado quando trabalha: a água, a trilha e a bigorna
local FACING = { mara = Places.Pond.center, tito = Vector3.new(0, 0, 46), brasa = Vector3.new(20, 0, -9) } :: { [string]: Vector3 }
-- na chuva ninguém trabalha igual: Mara larga a vara e escuta a lagoa, Tito guarda o caderno embaixo da camisa, Dona Brasa toma sopa ao lado da forja.
-- Na tempestade Tito tem medo, e ela volta a martelar, mais certa que o trovão
local WET = { mara = { Rain = "listen", Storm = "listen" }, tito = { Rain = "hide", Storm = "fear" }, brasa = { Rain = "rest" } } :: { [string]: { [string]: string } }
local SEATED = { rest = true, doze = true, listen = true, hide = true } :: { [string]: boolean }
-- o martelo soa no quadro em que desce, mais baixo quanto mais longe você está; mudo em luta e em filme
local HEAR = 40
local function hammer(e: any, at: Vector3, root: BasePart?)
	local k = if e.an.pose == "forge" then Gen.poses.forge.keys[e.an.frame] else nil
	local v = if k then k.v else nil
	if v == "strike" and e.arm == "forge" and root and not (lp:GetAttribute("InBattle") or lp:GetAttribute("Arena") or lp:GetAttribute("Cinema")) then
		local near = 1 - (root.Position - at).Magnitude / HEAR
		if near > 0 then Sfx.play("anvil", 0.08, near * (if lp:GetAttribute("Dialog") then 0.4 else 1)) end
	end
	e.arm = v
end
local function duty(id: string, e: any, at: Vector3): (string, Vector3?)
	local doing, home = e.spot:GetAttribute("Doing"), (Places.Npcs :: any)[id]
	if not home then return "idle", nil end
	local function there(p: Vector3): boolean return Vector2.new(at.X - p.X, at.Z - p.Z).Magnitude < 1.2 end -- parou no caminho: fica em pé
	if doing == "fire" then return if there(home.seat) then "rest" else "idle", Places.Fires.village.pos end
	if doing == "home" then return if there(home.home) and not e.near then "doze" else "idle", nil end
	local wet = WET[id] and WET[id][tostring(RS:GetAttribute("Weather"))]
	return if there(home.pos) then wet or WORK[id] or "idle" else "idle", FACING[id]
end
local function animateNpcs(dt: number)
	local cam = workspace.CurrentCamera
	local root = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	for id, e in npcs do
		if not e.spot.Parent then continue end
		e.tag.Visible = lp:GetAttribute("Cinema") == nil
		local goal = e.spot.Position + Vector3.new(0, 2.5, 0)
		local cur = e.view.Position
		local nxt = cur:Lerp(goal, 1 - math.exp(-9 * dt))
		local vel = Vector3.new(goal.X - cur.X, 0, goal.Z - cur.Z)
		if vel.Magnitude < 0.02 and math.abs(goal.Y - cur.Y) < 0.02 then nxt = goal end
		if nxt ~= cur then e.view.Position = nxt end
		if e.mark.Visible then e.mark.Position = UDim2.fromScale(0.3, -0.47 + math.sin(os.clock() * 4) * 0.03) end
		local right = cam.CFrame.RightVector
		local function face(p: Vector3)
			local d = (p - nxt):Dot(right)
			if math.abs(d) > 1 then e.an:setMirror(d < 0) end
		end
		local base = "idle"
		if vel.Magnitude > 0.15 then
			e.an:setBase("idle")
			local d = vel.Unit:Dot(right)
			if math.abs(d) > 0.2 then e.an:setMirror(d < 0) end
			e.an.rate = math.clamp((goal - cur).Magnitude * 9 / 7, 0.6, 1.6)
			e.an:play("walk")
		else
			local talking = curNpc == id or speaker == id
			local at: Vector3? = nil
			if not talking and not staging then base, at = duty(id, e, nxt) end -- em conversa e em cena, de pé e olhando
			e.an:setBase(base)
			if e.an.pose == "walk" then e.an:play("idle") end
			local to = root and root.Position - nxt
			local near = to ~= nil and to.Magnitude < 14
			if near and not e.near and e.an.pose == base and not SEATED[base] then e.an:play("look") end -- percebeu você chegando
			e.near = near
			if e.an.pose == base and base ~= "idle" then if at then face(at) end
			elseif near and root then face(root.Position) end
			if talking then if e.an.pose == "idle" then e.an:play("talk") end
			elseif e.an.pose == "talk" or (e.an.pose == "sad" and not staging) then e.an:play("idle") -- acabou a conversa: volta ao que fazia
			elseif os.clock() > e.look then e.look = os.clock() + math.random(6, 14) if e.an.pose == "idle" then e.an:play("look") end end
		end
		if id == "brasa" then hammer(e, nxt, root) end
		if id == "mara" and (e.rod ~= base or os.clock() > (e.rodAt or 0)) then -- a vara dela está fincada no cais ou na mão, nunca nas duas
			e.rod, e.rodAt = base, os.clock() + 2 -- confere de novo: a peça do cais pode ter saído do aparelho e voltado
			for _, p in CollectionService:GetTagged("MaraRod") do (p :: BasePart).LocalTransparencyModifier = if base == "fish" then 1 else 0 end
		end
	end
end

function C.start()
	gui = UI.gui("Story", 30)
	UI.scaleToFit(gui, 820, 400)
	over = UI.gui("StoryTop", 66)
	UI.scaleToFit(over, 820, 400)
	Vote.setup(over, mark)
	dlg = UI.panel(gui, { Size = UDim2.fromOffset(580, 226), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Visible = false })
	dFace = UI.frame(dlg, { Size = UDim2.fromOffset(132, 136), Position = UDim2.fromOffset(8, 8), BackgroundColor3 = T.bg })
	UI.px(dFace, T.line)
	dName = UI.label(dlg, "", { Size = UDim2.fromOffset(132, 20), Position = UDim2.fromOffset(8, 148), Font = T.fontPixel, TextColor3 = T.accent, TextSize = 13, TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Center })
	dHearts = UI.frame(dlg, { Size = UDim2.fromOffset(132, 18), Position = UDim2.fromOffset(8, 169), BackgroundTransparency = 1 })
	dTitle = UI.label(dlg, "", { Size = UDim2.new(1, -160, 0, 20), Position = UDim2.fromOffset(150, 9), TextSize = 14, Font = T.fontBold, TextColor3 = T.accent, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
	dText = UI.label(dlg, "", { Size = UDim2.new(1, -164, 0, 44), Position = UDim2.fromOffset(150, 10), TextSize = 15, TextYAlignment = Enum.TextYAlignment.Top })
	dOpts = UI.new("ScrollingFrame", dlg, { Size = UDim2.new(1, -156, 1, -80), Position = UDim2.fromOffset(150, 74), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5, ScrollBarImageColor3 = T.accent, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y })
	UI.new("UIListLayout", dOpts, { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder })
	UI.new("UIPadding", dOpts, { PaddingLeft = UDim.new(0, 2), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2) }) -- senão a rolagem corta a borda dos botões
	band = UI.frame(gui, { Size = UDim2.fromOffset(640, 56), Position = UDim2.new(0.5, -320, 0, 56), BackgroundColor3 = T.bg, Visible = false })
	UI.new("UIGradient", band, { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0), NumberSequenceKeypoint.new(0.8, 0), NumberSequenceKeypoint.new(1, 1) }) })
	nar = UI.label(gui, "", { Size = UDim2.fromOffset(560, 48), Position = UDim2.new(0.5, -280, 0, 60), Visible = false, Font = Enum.Font.Merriweather, TextSize = 16, TextColor3 = Color3.fromRGB(230, 220, 255), TextStrokeTransparency = 0.4, TextXAlignment = Enum.TextXAlignment.Center })
	nTitle = UI.label(gui, "", { Size = UDim2.fromOffset(560, 18), Position = UDim2.new(0.5, -280, 0, 62), Visible = false, Font = T.fontBold, TextSize = 13, TextColor3 = T.accent, TextStrokeTransparency = 0.5, TextXAlignment = Enum.TextXAlignment.Center })
	-- tocar na fala mostra tudo de uma vez
	tap = UI.new("TextButton", dlg, { Text = "", BackgroundTransparency = 1, Size = dText.Size, Position = dText.Position, ZIndex = 4, Selectable = false })
	tap.Activated:Connect(function() dText.MaxVisibleGraphemes = -1 end)
	Net.on("StoryView", showView)
	Input.onPressed("Cancel", function() if dlg.Visible then closeDialog() end end)
	Net.on("Narrator", function(d) narrate(d.text, d.title) end)
	Net.on("ClueFound", function(d)
		Sfx.play("reveal")
		narrate(d.text, ("%s %d/%d"):format(L("Pista", "Clue"), d.n, d.total) .. (if d.by then "  ·  " .. L("achada por ", "found by ") .. d.by else ""))
	end)
	Net.on("D20Roll", rollDie)
	Net.on("StoryVoteState", function(d)
		if d.total > 0 and dlg.Visible then closeDialog() end
		Vote.show(d)
	end)
	Net.on("StoryScene", function(d)
		if d.kind == "friend" and dlg.Visible then closeDialog(true) end
		stage(function() playScene(d) end)
	end)
	Net.on("StoryDone", function(d) stage(function() epilogue(d) end) end)
	Net.on("StoryLate", function(d) stage(function() late(d) end) end)
	Net.on("CardGift", function(d) stage(function() openGift(d) end) end)
	CollectionService:GetInstanceAddedSignal("NpcSpot"):Connect(function(i) if i:IsA("BasePart") then task.defer(attachNpc, i) end end)
	for _, i in CollectionService:GetTagged("NpcSpot") do if i:IsA("BasePart") then attachNpc(i) end end
	RunService.RenderStepped:Connect(animateNpcs)
	-- trovão (WeatherController): quem está em pé leva um susto
	lp:GetAttributeChangedSignal("Bolt"):Connect(function() for _, e in npcs do if e.an.pose == e.an.base and not SEATED[e.an.pose] then e.an:play("look") end end end)
	Data.onChange(C.marks)

	-- fecha o diálogo ao se afastar ou entrar em luta
	task.spawn(function()
		while true do
			task.wait(0.5)
			if dlg.Visible then
				local r, at = rootOf(), curSpot
				if lp:GetAttribute("InBattle") or not r or at and Vector2.new(r.Position.X - at.Position.X, r.Position.Z - at.Position.Z).Magnitude > 16 then closeDialog() end
			end
		end
	end)
end
return C
