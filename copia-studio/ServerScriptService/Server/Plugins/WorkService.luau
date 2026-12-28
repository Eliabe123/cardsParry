--!strict
-- Obras do Lume no servidor: construir um degrau (preço, distância, fora de luta, nunca duas vezes), a cesta do cais, o toque do sino,
-- os prêmios dos marcos e o que cada prédio faz na luta. Contas em Logic/WorkRules; números em Configs/Works.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS.Shared
local B = require(Shared.Configs.BalanceConfig)
local W = require(Shared.Configs.Works)
local R = require(Shared.Logic.WorkRules)
local Flags = require(Shared.Configs.Flags)
local Core = script.Parent.Parent.Core
local Router = require(Core.NetworkRouter)
local Mods = require(Core.ModifierRegistry)
local Data = require(Core.DataService)
local Bus = require(Core.EventBus)
local Registry = require(Core.Registry)
local S = {}
local N = W.Num
local rng = Random.new()

-- distância de lado até o lugar (o mapa é quase plano)
local function near(pl: Player, at: Vector3, reach: number): boolean
	local c = pl.Character
	local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	return r ~= nil and Vector2.new(r.Position.X - at.X, r.Position.Z - at.Z).Magnitude <= reach
end
local function free(pl: Player): any
	local slot = Data.slot(pl)
	if not R.on() or not slot or pl:GetAttribute("InBattle") ~= nil then return nil end
	if type(slot.works) ~= "table" then slot.works = {} end
	if type(slot.worksDay) ~= "table" then slot.worksDay = {} end
	return slot
end
local function keep(pl: Player)
	Data.touch(pl)
	Data.save(pl, false)
	Data.push(pl)
end

-- marcos da vila (8, 16 e 24 degraus): cada um uma vez por aventura. Devolve o mais alto que acabou de chegar
local function marks(pl: Player, slot: any): any
	local got = nil
	local total = R.total(slot)
	for _, m in W.Marks do
		local key = "m" .. m.n
		if total >= m.n and not slot.worksDay[key] then
			slot.worksDay[key] = R.today(os.time())
			if m.title then Data.giveCosmetic(pl, m.title) end
			got = m
		end
	end
	return got
end

-- stage = o degrau que a tela mostrou: pedido repetido encontra o prédio já nesse degrau e não paga nada
function S.build(pl: Player, id: any, stage: any): (boolean, string)
	local slot = free(pl)
	if not slot then return false, "busy" end
	local b = if type(id) == "string" then W.Buildings[id] else nil
	if not b or type(stage) ~= "number" then return false, "bad" end
	if not near(pl, W.Board.pos, W.Board.reach) and not near(pl, b.pos, W.Reach) then return false, "far" end
	if R.level(slot, id) ~= stage - 1 then return false, "done" end
	local ok, why = R.can(slot, id)
	if not ok then return false, why or "bad" end
	local cost = R.cost(slot, id) :: any
	if not Data.gold(pl, -cost.gold, "obra") then return false, "gold" end
	R.spend(slot, id, cost.mats)
	slot.works[id] = stage
	if id == "cais" and stage == 2 then slot.campfire.flask = math.min(R.flask(slot), slot.campfire.flask + N.flask) end -- o gole novo já vem cheio
	local m = marks(pl, slot)
	keep(pl)
	Router.send("WorkDone", pl, { s = "built", id = id, stage = stage, total = R.total(slot), mark = if m then m.n else nil })
	return true, "ok"
end

-- o elemento que mais falta para a próxima obra barata; sem falta, um sorteado
local function wanted(slot: any): string
	local best: string?, low = nil, 9
	for _, id in W.Order do
		local lv, c = R.level(slot, id), R.cost(slot, id)
		if c and lv < low and R.stock(slot, id) < c.mats then
			best, low = W.Buildings[id].elements[1], lv
			for _, el in W.Buildings[id].elements do if (slot.materials[el] or 0) > (slot.materials[best :: string] or 0) then best = el end end
		end
	end
	if best then return best end
	local all = { "Fire", "Water", "Lightning", "Wind", "Earth" }
	return all[rng:NextInteger(1, #all)]
end

-- Cesta da Mara (Cais I): material de presente 1 vez por dia; no III, ouro e Selos também
function S.basket(pl: Player): (boolean, string)
	local slot = free(pl)
	if not slot then return false, "busy" end
	if not near(pl, W.Buildings.cais.pos, W.Reach) then return false, "far" end
	if not R.daily(slot, "cais", os.time()) then return false, "used" end
	slot.worksDay.cais = R.today(os.time())
	local el = wanted(slot)
	local have = slot.materials[el] or 0
	local n = math.clamp(B.Inventory.MaxMaterials - have, 0, N.basket)
	if n > 0 then slot.materials[el] = have + n end
	local gold, seals = 0, 0
	if R.has(slot, "cais", 3) then
		gold, seals = N.basketGold, N.basketSeals
		Data.gold(pl, gold, "cesta")
		slot.seals += seals
	end
	keep(pl)
	Router.send("WorkDone", pl, { s = "basket", element = el, n = n, gold = gold, seals = seals })
	return true, "ok"
end

-- Sino da Vila (II): um Banquete a mais por dia; no III, mais longo e com Selos
function S.ring(pl: Player): (boolean, string)
	local slot = free(pl)
	if not slot then return false, "busy" end
	if not near(pl, W.Buildings.sino.pos, W.Reach) then return false, "far" end
	if not R.daily(slot, "sino", os.time()) then return false, "used" end
	local now = os.time()
	slot.worksDay.sino = R.today(now)
	local top = R.has(slot, "sino", 3)
	local mins = 0
	if Flags.isOn("Feast") then
		mins = if top then N.feastMins3 else N.feastMins
		slot.campfire.feastUntil = math.max(slot.campfire.feastUntil or 0, now) + mins * 60
	end
	local seals = if top then N.bellSeals else 0
	slot.seals += seals
	keep(pl)
	Router.send("WorkDone", pl, { s = "bell", mins = mins, seals = seals })
	return true, "ok"
end

-- ===== na luta =====
type Fight = { id: any, card: string?, elite: boolean, fair: boolean }
local fights: { [Player]: Fight } = {}

local function started(pl: Player, battleId: any, species: string)
	fights[pl] = nil
	local cs = Registry.CombatService
	local b = cs and cs.battleOf(pl)
	local p = b and b.byUser and b.byUser[pl.UserId]
	local slot = Data.slot(pl)
	if not R.on() or not p or not slot or b.id ~= battleId then return end
	local spec = b.spec or {}
	-- aula e Poço (que carrega a luta de um andar para o outro) ficam como são
	if spec.tutorial or spec.lesson or spec.well or spec.carry then return end
	-- a Memória do Dia tem placar: nada da vila entra nela
	local fair = not spec.daily
	local v = p.deck and p.deck[p.vi]
	fights[pl] = { id = battleId, card = v and v.uuid, elite = b.enemy.elite ~= nil and b.enemy.elite ~= false, fair = fair }
	if not fair then return end
	if R.has(slot, "arena", 2) then p.overdrive = math.max(p.overdrive or 0, N.overdrive) end
	if p.sources.meal_bread and R.bread(slot) then p.ap = math.min(B.Combat.MaxAP, p.ap + 1) end
	if R.has(slot, "salao", 1) and slot.album.seen[species] then
		slot.album.weakness[species] = true
		p.weakKnown = true
	end
	if R.has(slot, "salao", 2) then p.sources.work_study = true end
	if R.has(slot, "salao", 3) and not p.assisted then p.early = (p.early or 0) + N.early end
end

local function ended(pl: Player, battleId: any, result: string)
	local f = fights[pl]
	if not f or f.id ~= battleId then return end
	fights[pl] = nil
	local slot = Data.slot(pl)
	if not slot or not f.fair or not R.on() or (result ~= "Victory" and result ~= "Captured") then return end
	local xp, gold, seals = 0, 0, 0
	if R.has(slot, "arena", 1) and Registry.CombatService then local _, _, got = Registry.CombatService.giveXP(pl, N.xp) xp = got end
	if R.has(slot, "iris", 1) then gold = N.tip Data.gold(pl, gold, "gorjeta") end
	if R.has(slot, "arena", 3) and f.elite then seals = N.eliteSeals slot.seals += seals end
	if f.card and R.has(slot, "ninho", 2) then
		local c = slot.cards[f.card]
		if c and c.affinity < B.SyncRate.MaxAffinityBonus then c.affinity += N.bond end
	end
	if xp + gold + seals == 0 then return end
	Data.touch(pl)
	Data.push(pl)
	Router.send("WorkDone", pl, { s = "bonus", xp = xp, gold = gold, seals = seals })
end

function S.init()
	for _, n in { "WorkBuild", "WorkUse", "WorkDone" } do Router.declare(n) end
end

function S.start()
	Mods.register("work_study", "postureDealt", function(_, v) return v * N.posture end)
	local function reg(name: string, handler: (Player, any) -> ())
		Router.register(name, { limit = { MaxRequests = 4, WindowSeconds = 1 }, flag = "Works", validate = function(_, d) return type(d) == "table" end, handler = handler })
	end
	local function no(pl: Player, ok: boolean, why: string)
		if not ok and why ~= "busy" and why ~= "bad" then Router.send("WorkDone", pl, { s = "no", why = why }) end
	end
	reg("WorkBuild", function(pl, d) no(pl, S.build(pl, d.id, d.stage)) end)
	reg("WorkUse", function(pl, d)
		if d.what == "cais" then no(pl, S.basket(pl)) elseif d.what == "sino" then no(pl, S.ring(pl)) end
	end)
	Bus.on("CombatStarted", started)
	Bus.on("CombatEnded", ended)
	Players.PlayerRemoving:Connect(function(pl) fights[pl] = nil end)
end
return S
