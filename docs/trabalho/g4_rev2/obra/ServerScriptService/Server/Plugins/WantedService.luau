--!strict
-- Os Procurados no mapa (Configs/Wanted): cada pessoa vê os seus, só enquanto a chama do cartaz está acesa e ele não foi capturado.
-- Aqui: pôr e tirar do mapa, começar a luta com a regra do cartaz (twist), pagar uma vez só e a revanche pelo mural.
-- As contas estão em Logic/WantedRules; as regras da luta, em Core/Twists; as telas, em Controllers/WantedController e WantedFolk.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS.Shared
local W = require(Shared.Configs.Wanted)
local M = require(Shared.Configs.WantedBoard)
local R = require(Shared.Logic.WantedRules)
local Enemies = require(Shared.Configs.Enemies)
local Events = require(Shared.Configs.Events)
local Flags = require(Shared.Configs.Flags)
local Core = script.Parent.Parent.Core
local Router = require(Core.NetworkRouter)
local Data = require(Core.DataService)
local Bus = require(Core.EventBus)
local Registry = require(Core.Registry)
local S = {}
local TICK = 0.5

-- back = quando volta a aparecer; keep = até quando não sai do mapa (a revanche na hora ainda precisa dele); armed = já esteve longe
type Live = { w: W.Poster, c: any, back: number, keep: number, armed: boolean, level: number }
local live: { [Player]: { [string]: Live } } = {}
local rest: { [Player]: { [string]: number } } = {} -- quem fugiu ou venceu: hora de voltar, mesmo que a pessoa vá para longe

local function rootOf(pl: Player): BasePart?
	local ch = pl.Character
	return ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
end
local function flat(a: Vector3, b: Vector3): number return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude end
-- sem a vida do mundo ligada a hora não anda: aí o escuro aparece de dia mesmo, como os baús da noite
local function night(): boolean return RS:GetAttribute("Night") == true or not Flags.isOn("WorldLife") end
local function on(): boolean return Flags.isOn("Wanted") and Flags.isOn("Combat") end

-- ===== prêmio =====
-- só na 1ª captura. Marca antes de pagar: pedido repetido nunca paga duas vezes
function S.award(pl: Player, id: string): boolean
	local w, slot = W.Posters[id], Data.slot(pl)
	if not w or not slot or not Flags.isOn("Wanted") or R.state(slot, id) ~= "open" then return false end
	if type(slot.wanted) ~= "table" then slot.wanted = {} end
	slot.wanted[id] = true
	Data.gold(pl, w.prize.gold, "procurado")
	slot.seals += w.prize.seals
	local xp = 0
	if Registry.CombatService then local _, _, got = Registry.CombatService.giveXP(pl, w.prize.xp) xp = got end
	Data.giveCosmetic(pl, w.title)
	Data.touch(pl)
	Data.save(pl, false)
	Data.push(pl)
	Router.send("Wanted", pl, { s = "got", id = id, gold = w.prize.gold, seals = w.prize.seals, xp = xp, title = w.title, n = R.count(slot) })
	return true
end
-- quem jogou e ficou até o fim ganha o seu, se já tinha a chama e ainda não tinha capturado. A luta diz quem jogou (battle.eligible)
local function awardAll(battle: any, id: string)
	for _, p in battle.participants do if not p.gone and p.player.Parent and battle.eligible[p.userId] then S.award(p.player, id) end end
end

-- ===== no mapa =====
local function away(l: Live, yes: boolean)
	l.c.away = if yes then true else nil
	l.c.part:SetAttribute("Away", if yes then true else nil)
	l.c.prompt.Enabled = not yes
end
local function drop(pl: Player, id: string)
	local mine = live[pl]
	local l = mine and mine[id]
	if not l then return end
	mine[id] = nil
	Registry.WorldSpawns.remove(l.c.id)
end
-- some à vista da pessoa: a tela encolhe o desenho antes
local function leave(pl: Player, id: string)
	local l = live[pl][id]
	live[pl][id] = nil
	l.c.leaving = true
	l.c.prompt.Enabled = false
	l.c.part:SetAttribute("Leaving", true)
	task.delay(1.2, function() Registry.WorldSpawns.remove(l.c.id) end)
end
local function over(pl: Player, l: Live, result: string, battle: any)
	local id, now = l.w.id, os.clock()
	local won = result == "Victory" or result == "Captured"
	if won then awardAll(battle, id) end
	if not pl.Parent then return end
	rest[pl] = rest[pl] or {}
	rest[pl][id] = now + M.Back
	local mine = live[pl]
	if not mine or mine[id] ~= l then task.defer(function() Registry.WorldSpawns.remove(l.c.id) end) return end
	if won then mine[id] = nil return end -- venceu: o WorldSpawns já tira a peça
	l.back, l.keep, l.armed = now + M.Back, if result == "Defeat" then now + M.Retry else 0, false
	Router.send("Wanted", pl, { s = "rest", id = id, secs = M.Back, how = result })
	task.defer(function() if live[pl] and live[pl][id] == l and l.c.part.Parent and not l.c.engaged then away(l, true) end end)
end
local function label(l: Live, level: number)
	l.level = level
	local pp, lv = l.c.prompt, Enemies.wildLevel(l.w.level, l.w.top, level)
	pp:SetAttribute("SubPt", ("%s  Nv %d"):format(l.w.name.pt, lv)) pp:SetAttribute("SubEn", ("%s  Lv %d"):format(l.w.name.en, lv))
end
local function put(pl: Player, w: W.Poster, level: number)
	local c = Registry.WorldSpawns.spawnNow(w.species, w.pos, w.level)
	c.ownerId, c.only, c.twist, c.top = pl.UserId, true, w.id, w.top -- o nível acompanha quem entrar na luta (levelFor)
	local p: Part, pp: ProximityPrompt = c.part, c.prompt
	p:SetAttribute("Owner", pl.UserId) p:SetAttribute("Only", true) p:SetAttribute("Wanted", w.id) p:SetAttribute("Top", w.top)
	pp.MaxActivationDistance = M.Prompt
	pp:SetAttribute("Pt", M.Fight.pt) pp:SetAttribute("En", M.Fight.en) pp:SetAttribute("Tint", Color3.fromRGB(255, 208, 92))
	local l: Live = { w = w, c = c, back = 0, keep = 0, armed = false, level = 0 }
	label(l, level)
	c.extraOnEnd = function(result: string, battle: any) over(pl, l, result, battle) end
	live[pl][w.id] = l
end
local function tend(pl: Player)
	local slot, r, now = Data.slot(pl), rootOf(pl), os.clock()
	local mine = live[pl]
	if not mine then mine = {} live[pl] = mine end
	if not slot or not on() or slot.tutorialDone ~= true then for id, l in table.clone(mine) do if not l.c.engaged then drop(pl, id) end end return end
	local Spawns = Registry.WorldSpawns
	if not r or not Spawns or not Spawns.ready() or pl:GetAttribute("InBattle") then return end -- em luta o corpo está na arena
	local dark = night()
	for _, id in W.Order do
		local w, l = W.Posters[id], mine[id]
		local d = flat(r.Position, w.pos)
		if not l then
			if d < M.Spawn and R.out(slot, id, dark) and now >= (rest[pl] and rest[pl][id] or 0) then put(pl, w, slot.trainer.level) end
			continue
		end
		if l.c.engaged then continue end
		if not l.c.part.Parent then mine[id] = nil continue end
		if R.state(slot, id) ~= "open" then drop(pl, id) continue end
		-- quem acabou de perder ainda pode tentar de novo: a peça fica, mesmo longe ou de dia, só que escondida
		local out = R.out(slot, id, dark)
		if now < l.keep and (not out or d > M.Leave) then if not l.c.away then away(l, true) end continue end
		if not out then leave(pl, id) continue end
		if d > M.Leave then drop(pl, id) continue end
		if l.c.away then if now < l.back then continue end away(l, false) end
		if l.level ~= slot.trainer.level then label(l, slot.trainer.level) end
		if d > M.Arm then l.armed = true
		elseif d < M.Touch and l.armed and not Spawns.isSafe(pl) then
			l.armed = false
			Spawns.startEncounter(Spawns.team(pl), l.c.id, false) -- encostou: vale como apertar o botão
		end
	end
end
local function forget(pl: Player)
	for id, l in table.clone(live[pl] or {}) do if l.c.engaged then live[pl][id] = nil else drop(pl, id) end end
	live[pl], rest[pl] = nil, nil
end

-- ===== "De novo", pelo mural =====
-- a luta com a regra dele, prêmio de luta comum. Quem do grupo ainda não tinha capturado ganha o seu
function S.again(pl: Player, id: any): (boolean, string?)
	local w = if type(id) == "string" then W.Posters[id] else nil
	local slot, r = Data.slot(pl), rootOf(pl)
	if not w or not slot or not on() or R.state(slot, w.id) ~= "done" then return false, "fail" end
	if pl:GetAttribute("InBattle") then return false, "battle" end
	if not r or flat(r.Position, M.Pos) > M.Far then return false, "far" end
	local Spawns, Combat = Registry.WorldSpawns, Registry.CombatService
	if not Spawns or not Combat then return false, "fail" end
	local crew, low = Spawns.team(pl), math.huge
	for _, o in crew do local s = Data.slot(o) if s then low = math.min(low, s.trainer.level) end end
	local b = Combat.begin(crew, {
		kind = "mob", species = w.species, level = Enemies.wildLevel(w.level, w.top, low), twist = w.id,
		onEnd = function(result: string, battle: any) if result == "Victory" or result == "Captured" then awardAll(battle, w.id) end end,
	})
	return b ~= nil, if b then nil else "fail"
end

-- para os testes e os cenários: os que estão no mapa desta pessoa
function S.live(pl: Player): { [string]: Live } return live[pl] or {} end
S.tend = tend

function S.init()
	Router.declare("Wanted")
	Router.register("WantedAgain", {
		limit = { MaxRequests = 2, WindowSeconds = 2 }, flag = "Wanted",
		validate = function(_, d) return type(d) == "table" and type(d.id) == "string" and W.Posters[d.id] ~= nil end,
		handler = function(pl: Player, d: any)
			local ok, why = S.again(pl, d.id)
			if not ok then Router.send("Wanted", pl, { s = "no", why = why }) end
		end,
	})
end
function S.start()
	Players.PlayerRemoving:Connect(forget)
	Bus.on(Events.SlotChanged, forget) -- cada aventura tem os seus
	task.spawn(function()
		repeat task.wait(0.5) until workspace:FindFirstChild("World") and workspace.World:GetAttribute("Built")
		while true do
			task.wait(TICK)
			for _, pl in Players:GetPlayers() do
				local ok, err = pcall(tend, pl)
				if not ok then warn("[WantedService] " .. tostring(err)) end
			end
		end
	end)
end
return S
