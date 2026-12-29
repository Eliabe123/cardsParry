--!strict
-- Patentes e Recados no servidor: paga as marcas, abre os nomes, começa as Provas, adianta e paga os Recados a cada luta.
-- Fala com a tela pelo remoto "Renown" (Controllers/RenownController). As contas estão em Logic/RenownRules e Logic/NoteRules.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Core = script.Parent.Parent.Core
local Router = require(Core.NetworkRouter)
local Data = require(Core.DataService)
local Bus = require(Core.EventBus)
local Fires = require(Core.Fires)
local Registry = require(Core.Registry)
local C = require(RS.Shared.Configs.Renown)
local Flags = require(RS.Shared.Configs.Flags)
local B = require(RS.Shared.Configs.BalanceConfig)
local Cards = require(RS.Shared.Configs.Cards)
local Gear = require(RS.Shared.Configs.Gear)
local Cosmetics = require(RS.Shared.Configs.Cosmetics)
local Daily = require(RS.Shared.Logic.DailyRules)
local R = require(RS.Shared.Logic.RenownRules)
local N = require(RS.Shared.Logic.NoteRules)
local S = {}
-- relógio dos recados (a bancada troca)
S.now = function(): number return os.time() end
local lost: { [Player]: { rank: number, at: number } } = {} -- caiu numa Prova: "de novo" vale de onde estiver, por um tempo

local function tell(pl: Player, msg: any) if pl.Parent then Router.send("Renown", pl, msg) end end
local function saved(pl: Player) Data.save(pl, false) Data.push(pl) end

-- o prêmio de um nome. Quem chama já anotou o nome no save: nunca paga duas vezes
local function reward(pl: Player, slot: any, rank: number): any
	local r = C.Ranks[rank]
	local got: any = { s = "up", rank = rank }
	local gold = r.gold or 0
	if r.seals then slot.seals += r.seals got.seals = r.seals end
	if r.relic then
		local found: string? = nil
		for _, id in Gear.RelicOrder do if not slot.flags["relic_" .. id] then found = id break end end
		if found and Data.giveGear(pl, "relic", found, "patente") then got.relic = found else gold += C.RelicGold end
	end
	local look = r.title or r.frame
	if look and Cosmetics.Items[look] then Data.giveCosmetic(pl, look) got.look = look end
	if r.title and not slot.look.title then slot.look.title = r.title end -- o primeiro título já aparece em cima da cabeça
	if r.card then
		local front = slot.vanguard and slot.cards[slot.vanguard]
		local species = if front then front.species else Cards.Starter
		if Data.addCard(pl, Data.newCard(species, { origin = "patente", shiny = true }), "patente", true) then got.card = species end
	end
	if gold > 0 then Data.gold(pl, gold, "patente") got.gold = gold end
	return got
end
local function raise(pl: Player, slot: any, rank: number): boolean
	local st = slot.renown
	if rank ~= st.rank + 1 or not C.Ranks[rank] then return false end
	st.rank, st.tries = rank, 0
	local got = reward(pl, slot, rank)
	Data.touch(pl)
	tell(pl, got)
	saved(pl)
	return true
end

-- põe a pessoa em dia. Roda a cada mudança do save: tudo é marcado antes de pago
function S.pay(pl: Player, slot: any)
	if not Flags.isOn("Renown") or slot.tutorialDone ~= true or type(slot.renown) ~= "table" then return end
	local st, changed = slot.renown, false
	local total = R.total(slot)
	if total > st.best then st.best, changed = total, true end
	local reached = R.reached(total)
	if reached > st.step then
		local n = reached - st.step
		st.step = reached -- a marca antes do prêmio
		slot.seals += n * C.Mark.seals
		Data.gold(pl, n * C.Mark.gold, "patente")
		tell(pl, { s = "mark", n = n, gold = n * C.Mark.gold, seals = n * C.Mark.seals })
		changed = true
	end
	-- Um Rosto chega sozinho; dali em diante o nome se ganha na Prova
	if st.rank < 2 and total >= C.Ranks[2].need then raise(pl, slot, 2) end
	local ready = R.ready(slot)
	if ready and ready > st.told then
		st.told, changed = ready, true
		tell(pl, { s = "ready", rank = ready })
	end
	if Flags.isOn("Notes") and N.roll(slot, S.now()) then changed = true end
	if changed then Data.touch(pl) end
end

local function mats(slot: any, element: string, n: number)
	slot.materials[element] = math.min(B.Inventory.MaxMaterials, (slot.materials[element] or 0) + n)
end
-- paga um recado cumprido. Os materiais vão direto para o guardado (a bolsa se perde; recado não)
local function payNote(pl: Player, slot: any, done: N.Done, element: string)
	local st = slot.renown
	local pay: any = if done.kind == "daily" then C.Pay.daily elseif done.kind == "weekly" then C.Pay.weekly else C.Pay.jobs[done.def.tier or 1]
	local renown = pay.renown
	if done.kind == "job" then
		local day = N.day(S.now())
		if st.jobDay ~= day then st.jobDay, st.jobN = day, 0 end
		st.jobN += 1
		if st.jobN > C.JobCap then renown = 0 end -- serviço nunca acaba; o Renome dele, por hoje, sim
	end
	st.extra += renown
	st.done += 1
	slot.seals += pay.seals
	if pay.mats > 0 then mats(slot, element, pay.mats) end
	Data.gold(pl, pay.gold, "recado")
	local keep = false
	if done.kind == "weekly" and Registry.KeepsakeService then keep = Registry.KeepsakeService.gift(pl) == true end
	tell(pl, { s = "done", kind = done.kind, id = done.def.id, gold = pay.gold, seals = pay.seals, mats = pay.mats, element = element, renown = renown, keep = keep or nil })
end
-- o resumo de uma luta (CombatService). Aula e Prova chegam sem resumo
function S.fought(pl: Player, fight: any)
	local slot = Data.slot(pl)
	if not slot or type(fight) ~= "table" or not Flags.isOn("Renown") or not Flags.isOn("Notes") or slot.tutorialDone ~= true then return end
	if type(slot.renown) ~= "table" or slot.renown.rank < C.NotesRank then return end
	N.roll(slot, S.now())
	fight.night, fight.storm = RS:GetAttribute("Night") == true, RS:GetAttribute("Weather") == "Storm"
	local done, moved = N.fight(slot, fight)
	for _, d in done do payNote(pl, slot, d, fight.foe or fight.element or "Fire") end
	if moved then Data.touch(pl) end
	if #done > 0 then S.pay(pl, slot) saved(pl) end
end

-- ===== Provas =====
local function near(pl: Player, rank: number): boolean
	if Fires.near(pl) then return true end
	local l = lost[pl]
	return l ~= nil and l.rank == rank and os.clock() - l.at < C.TrialRetry
end
function S.trial(pl: Player): any?
	local slot = Data.slot(pl)
	local Combat = Registry.CombatService
	if not slot or not Combat or not Flags.isOn("Renown") or slot.tutorialDone ~= true then return nil end
	if pl:GetAttribute("InBattle") then tell(pl, { s = "no", why = "noBusy" }) return nil end
	local rank = R.ready(slot)
	local t = if rank then C.Trials[rank] else nil
	if not rank or not t then tell(pl, { s = "no", why = "noReady" }) return nil end
	if not near(pl, rank) then tell(pl, { s = "no", why = "noFar" }) return nil end
	local b = Combat.begin({ pl }, {
		kind = if t.bossId then "boss" else "mob", bossId = t.bossId, species = t.species, level = slot.trainer.level,
		twist = t.twist, twistNum = t.num, rule = if t.rule then Daily.byId(t.rule) else nil, hpMul = t.hpMul, trial = true,
		onEnd = function(result: string)
			local now = Data.slot(pl)
			if not now or now ~= slot then return end
			if result == "Victory" then
				lost[pl] = nil
				raise(pl, now, rank)
			elseif result == "Defeat" then
				lost[pl] = { rank = rank, at = os.clock() }
				now.renown.tries += 1
				Data.touch(pl)
				tell(pl, { s = "lost", rank = rank })
			end
		end,
	})
	if not b then tell(pl, { s = "no", why = "noBusy" }) end
	return b
end

function S.init()
	Router.declare("Renown")
	Router.register("RankTrial", { limit = { MaxRequests = 2, WindowSeconds = 2 }, flag = "Renown", validate = function(_, d) return d == true end, handler = function(pl) S.trial(pl) end })
	Router.register("RenownSeen", { limit = { MaxRequests = 3, WindowSeconds = 5 }, flag = "Renown", validate = function(_, d) return d == true end, handler = function(pl)
		local slot = Data.slot(pl)
		if slot and slot.renown and not slot.renown.seen then slot.renown.seen = true Data.touch(pl) end
	end })
	Router.register("NoteSwap", { limit = { MaxRequests = 4, WindowSeconds = 2 }, flag = "Notes", validate = function(_, d) return type(d) == "number" and (d == 1 or d == 2 or d == 3) end, handler = function(pl, i)
		local slot = Data.slot(pl)
		if not slot or pl:GetAttribute("InBattle") or slot.renown.rank < C.NotesRank then return end
		if N.swap(slot, i) then Data.touch(pl) end
	end })
end
function S.start()
	Data.onChange(function(pl: Player, slot: any) S.pay(pl, slot) end)
	Bus.on("CombatEnded", function(pl: Player, _: any, _result: any, _rank: any, fight: any) S.fought(pl, fight) end)
	Players.PlayerRemoving:Connect(function(pl) lost[pl] = nil end)
	-- quem fica horas no jogo também vê o dia virar
	task.spawn(function()
		while true do
			task.wait(30)
			for _, pl in Players:GetPlayers() do
				local slot = Data.slot(pl)
				if slot then S.pay(pl, slot) end
			end
		end
	end)
end
return S
