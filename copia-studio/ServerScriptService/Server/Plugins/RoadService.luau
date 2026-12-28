--!strict
-- Encontros na estrada (docs/jogo/4-mundo.md): de vez em quando, uma pessoa de passagem espera por você na trilha com UMA pergunta.
-- Cada jogador tem o seu, sozinho ou em grupo, e ninguém se repete até a lista acabar. Quem é, o que diz e o que dá está em Configs/Road.
-- A pergunta vai pela janela de conversa (StoryView, com a aparência de quem fala) e a resposta volta por RoadAnswer.
-- O servidor confere tudo: é a pessoa certa, está perto, a opção existe e só vale uma vez.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Shared = RS.Shared
local Road = require(Shared.Configs.Road)
local W = require(Shared.Configs.World)
local Flags = require(Shared.Configs.Flags)
local Events = require(Shared.Configs.Events)
local Rules = require(Shared.Logic.WorldRules)
local StepRules = require(Shared.Logic.StepRules)
local Core = script.Parent.Parent.Core
local Ground = require(script.Parent.Parent.Map.Ground)
local Router = require(Core.NetworkRouter)
local Data = require(Core.DataService)
local Bus = require(Core.EventBus)
local Registry = require(Core.Registry)

local S = {}
type Live = { id: string, part: Part, pos: Vector3, till: number, answered: boolean }
local rng = Random.new()
local live: { [Player]: Live } = {}
local nextAt: { [Player]: number } = {} -- quando a próxima pessoa pode aparecer
local root: Folder
local TICK = 2
local CALM_ASK, CALM_REPLY = 25, 5 -- segundos em que nenhuma criatura persegue quem está conversando
local GOODBYE = 3 -- a tela mostra a despedida antes de a peça sumir

local function L(t: any, pl: Player): string
	local acc = Data.account(pl)
	return t[acc and acc.settings.language or "pt"] or t.pt
end
local function rootOf(pl: Player): BasePart?
	local ch = pl.Character
	return ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
end
local function flat(a: Vector3, b: Vector3): number return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude end
-- "+25 de ouro", "+1 Carta de Selo", "+2 materiais de Fogo"
local function prize(g: Road.Give, pl: Player): string
	if g.gold then return L({ pt = ("+%d de ouro"):format(g.gold), en = ("+%d gold"):format(g.gold) }, pl) end
	if g.seals then return L({ pt = ("+%d Carta de Selo"):format(g.seals), en = ("+%d Seal Card"):format(g.seals) }, pl) end
	local n, el = g.n or 1, Road.Elements[g.mat :: string]
	return L({ pt = ("+%d materiais de %s"):format(n, el.pt), en = ("+%d %s materials"):format(n, el.en) }, pl)
end
local function pay(pl: Player, slot: any, g: Road.Give)
	if g.gold then Data.gold(pl, g.gold, "estrada") end
	if g.seals then slot.seals += g.seals end
	if g.mat then Data.addMaterial(pl, g.mat, g.n or 1) end
	Data.touch(pl)
end

-- a pessoa segue viagem. now: some sem despedida (dono saiu, trocou de aventura, mecânica desligada)
local function leave(pl: Player, wait: number, now: boolean?)
	nextAt[pl] = os.clock() + wait
	local m = live[pl]
	if not m then return end
	live[pl] = nil
	local prompt = m.part:FindFirstChildOfClass("ProximityPrompt")
	if prompt then prompt.Enabled = false end
	if now then m.part:Destroy() return end
	m.part:SetAttribute("Leaving", true)
	task.delay(GOODBYE, function() m.part:Destroy() end)
end

local function talk(pl: Player, m: Live, text: any, note: string?, choices: { Road.Choice })
	local meet = Road.Meets[m.id]
	local opts = {}
	for _, c in choices do table.insert(opts, { id = c.id, label = L(c.label, pl) .. "\n" .. prize(c.give, pl) }) end
	table.insert(opts, { id = "close", label = if #choices > 0 then L({ pt = "Agora não", en = "Not now" }, pl) else L({ pt = "Até mais!", en = "See you!" }, pl) })
	Router.send("StoryView", pl, {
		npc = m.id, name = L(meet.name, pl), title = L(meet.trade, pl), note = note, text = L(text, pl), options = opts,
		friend = nil, app = meet.app, answer = "RoadAnswer", pos = m.pos,
	})
end
local function calm(pl: Player, secs: number)
	local Spawns = Registry.WorldSpawns
	if Spawns and Spawns.calm then Spawns.calm(pl, secs) end
end
-- pode conversar agora? (mesma conta para abrir e para responder)
local function near(pl: Player, m: Live): boolean
	local r = rootOf(pl)
	return r ~= nil and not pl:GetAttribute("InBattle") and flat(r.Position, m.pos) <= Road.Talk
end

local function appear(pl: Player, id: string, pos: Vector3)
	local meet = Road.Meets[id]
	pos = Ground.near(pos)
	local p = Instance.new("Part")
	p.Name = "Road_" .. id
	p.Size = Vector3.new(2, 5, 2)
	p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Transparency = 1
	p.Position = pos + Vector3.new(0, 0.5, 0)
	p:SetAttribute("RoadId", id)
	p:SetAttribute("Owner", pl.UserId) -- só a tela do dono desenha e deixa conversar
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = "Falar"
	pp.ObjectText = meet.name.pt
	pp.MaxActivationDistance = 10
	pp.RequiresLineOfSight = false
	pp.Style = Enum.ProximityPromptStyle.Custom -- quem desenha é Controllers/Interact
	pp:SetAttribute("Pt", "Falar") pp:SetAttribute("En", "Talk")
	pp:SetAttribute("SubPt", meet.name.pt .. "  ·  " .. meet.trade.pt) pp:SetAttribute("SubEn", meet.name.en .. "  ·  " .. meet.trade.en)
	pp.Parent = p
	local m: Live = { id = id, part = p, pos = p.Position, till = os.clock() + Road.StaySeconds, answered = false }
	live[pl] = m
	pp.Triggered:Connect(function(who)
		if who ~= pl or live[pl] ~= m or m.answered or not near(pl, m) then return end
		m.till = os.clock() + Road.StaySeconds -- começou a conversa: ela não vai embora no meio
		calm(pl, CALM_ASK)
		talk(pl, m, meet.ask, nil, meet.choices)
	end)
	CollectionService:AddTag(p, "RoadNpc")
	p.Parent = root
end

local function answer(pl: Player, d: any)
	local m = live[pl]
	if not m or m.id ~= d.npc or m.answered or not near(pl, m) then return end
	local slot = Data.slot(pl)
	if not slot then return end
	for _, c in Road.Meets[m.id].choices do
		if c.id ~= d.opt then continue end
		m.answered = true
		local prompt = m.part:FindFirstChildOfClass("ProximityPrompt")
		if prompt then prompt.Enabled = false end
		Rules.sawRoad(StepRules.folk(slot, Road.Order), slot.road.seen, m.id)
		slot.road.last = os.time()
		pay(pl, slot, c.give)
		calm(pl, CALM_REPLY)
		talk(pl, m, c.reply, prize(c.give, pl), {})
		m.part:SetAttribute("Happy", (m.part:GetAttribute("Happy") or 0) + 1)
		-- dá tempo de ler a resposta antes de ela ir embora
		task.delay(6, function() if live[pl] == m then leave(pl, Road.EverySeconds) end end)
		return
	end
end

-- um lugar no caminho: perto da trilha onde a pessoa anda, fora da vista e, se ela está andando, para o lado aonde ela vai
local ROOM = 30 -- passos: ninguém para bem no lugar do passo da Jornada (largada da corrida, pedras, luta marcada)
local function spotFor(pl: Player, r: BasePart): Vector3?
	if W.pathGap(r.Position.X, r.Position.Z) > 14 then return nil end
	local v = r.AssemblyLinearVelocity
	local dir = Vector3.new(v.X, 0, v.Z)
	local best, bs = nil, math.huge
	local Steps = Registry.StepService
	local here = if Steps and Steps.place then Steps.place(pl) else nil
	for _, s in Road.Spots do
		if here and flat(s, here) < ROOM then continue end
		local d = flat(s, r.Position)
		if d < Road.Near or d > Road.Far then continue end
		local to = Vector3.new(s.X - r.Position.X, 0, s.Z - r.Position.Z).Unit
		local score = d - (if dir.Magnitude > 2 then dir.Unit:Dot(to) * 60 else 0)
		if score < bs then best, bs = s, score end
	end
	return best
end

local function watch(pl: Player)
	local slot, r = Data.slot(pl), rootOf(pl)
	local now = os.clock()
	local m = live[pl]
	if m then
		if m.answered then return end -- a despedida já está marcada
		if slot and StepRules.held(slot, m.id) then leave(pl, Road.MissedSeconds, true) return end -- a vez dela é no lugar do passo (a chave ligou, o cenário mudou o save)
		if r and flat(r.Position, m.pos) > Road.Forget or (now > m.till and not (r and near(pl, m))) then leave(pl, Road.MissedSeconds) end
		return
	end
	if not slot or (slot.trainer.past or "") == "" or not r then return end -- quem ainda está na aula não é interrompido
	slot.road = slot.road or { seen = {}, last = 0 }
	if not nextAt[pl] then
		-- sair e voltar não apressa ninguém
		nextAt[pl] = now + math.max(Road.FirstSeconds, math.min(Road.EverySeconds, slot.road.last + Road.EverySeconds - os.time()))
	end
	if now < nextAt[pl] or pl:GetAttribute("InBattle") or pl:GetAttribute("Resting") then return end
	-- os Acontecimentos dividem o mesmo intervalo: um de cada vez no mapa
	local Hap = Registry.HappeningService
	if Hap and Hap.roadMay and not Hap.roadMay(pl) then return end
	local pos = spotFor(pl, r)
	if not pos then return end
	local id = Rules.nextRoad(StepRules.folk(slot, Road.Order), slot.road.seen, rng:NextNumber()) -- Dona Cida no muro e Nilo na árvore não estão na estrada
	if id then appear(pl, id, pos) end
end

-- quem espera por esta pessoa agora (testes e telas de apoio)
function S.live(pl: Player): Live? return live[pl] end
-- há alguém pronto para aparecer para ela agora? (os Acontecimentos dão a vez)
function S.wants(pl: Player): boolean
	local r = rootOf(pl)
	return Flags.isOn("Road") and r ~= nil and nextAt[pl] ~= nil and os.clock() >= nextAt[pl] and spotFor(pl, r) ~= nil
end

function S.init()
	Router.declare("StoryView")
	Router.register("RoadAnswer", {
		limit = { MaxRequests = 3, WindowSeconds = 1 }, flag = "Road",
		validate = function(_, d) return type(d) == "table" and type(d.npc) == "string" and type(d.opt) == "string" and Road.Meets[d.npc] ~= nil end,
		handler = answer,
	})
end
function S.start()
	local f = workspace:FindFirstChild("RoadFolk")
	if f then f:Destroy() end
	root = Instance.new("Folder") root.Name = "RoadFolk" root.Parent = workspace
	Players.PlayerRemoving:Connect(function(pl) leave(pl, 0, true) nextAt[pl] = nil end)
	-- cada aventura tem a sua lista
	Bus.on(Events.SlotChanged, function(pl) leave(pl, 0, true) nextAt[pl] = nil end)
	Flags.onChange("Road", function(on) if not on then for _, pl in Players:GetPlayers() do leave(pl, Road.FirstSeconds, true) end end end)
	task.spawn(function()
		repeat task.wait(0.5) until workspace:FindFirstChild("World") and workspace.World:GetAttribute("Built")
		while true do
			task.wait(TICK)
			if not Flags.isOn("Road") then continue end
			for _, pl in Players:GetPlayers() do
				local ok, err = pcall(watch, pl)
				if not ok then warn("[RoadService] " .. tostring(err)) end
			end
		end
	end)
end
return S
