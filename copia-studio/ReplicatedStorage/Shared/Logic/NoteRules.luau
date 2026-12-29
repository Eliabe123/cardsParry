--!strict
-- As contas dos Recados do Mural (Configs/Renown), sem nada do Roblox: o que chega por dia, o que a pessoa consegue fazer e quanto cada
-- luta adianta. Servem a Plugins/RenownService (que guarda em slot.renown e paga) e às telas. Relógio atrasado não repete recado.
local Configs = script.Parent.Parent.Configs
local C = require(Configs.Renown)
local Cards = require(Configs.Cards)
local Unlocks = require(script.Parent.Unlocks)
local JR = require(script.Parent.JourneyRules)
local N = {}

N.ById = {} :: { [string]: C.Note }
for _, list in { C.Daily, C.Weekly, C.Jobs } do for _, d in list do N.ById[d.id] = d end end

local function tab(x: any): { [any]: any } return if type(x) == "table" then x else {} end
local function num(x: any): number return if type(x) == "number" and x == x and x > 0 and x < 1e12 then x else 0 end
local function data(slot: any): any return tab(tab(slot).renown) end
function N.day(now: number): number return math.floor(num(now) / 86400) end
function N.week(day: number): number return math.floor((day + 3) / 7) end -- vira na segunda

local function owned(slot: any): ({ [string]: boolean }, { [string]: boolean }, number)
	local els, classes, n = {}, {}, 0
	for _, c in tab(slot.cards) do
		local s = Cards.Species[tab(c).species]
		if s then
			if not els[s.element] then els[s.element] = true n += 1 end
			classes[s.class] = true
		end
	end
	return els, classes, n
end
-- a pessoa consegue fazer este agora? (ninguém recebe o que não dá para cumprir)
function N.can(def: C.Note, slot: any): boolean
	local lv = num(tab(slot.trainer).level)
	if def.min and def.kind ~= "well" and def.kind ~= "style" and lv < def.min then return false end
	local els, classes, n = owned(slot)
	local k = def.kind
	if k == "winFront" then return els[def.el :: string] == true end
	if k == "winClass" then return classes[def.class :: string] == true end
	if k == "elite" then return Unlocks.has(slot, "elites") end
	if k == "memory" then return Unlocks.has(slot, "daily") end
	if k == "reactions" then return n >= 2 end
	if k == "three" then return n >= 3 end
	if k == "style" then return lv >= (def.min or 0) end
	if k == "well" then return JR.lit(slot) >= 1 and ((def.min or 0) <= 3 or num(tab(slot.well).best) >= 4) end
	if k == "bossdry" then return num(tab(tab(slot.stats).bossWins).boss1) > 0 end
	if k == "duel" then return type(slot.league) == "table" end
	return true
end

-- sorteio sem relógio de servidor nem Random: o mesmo número dá a mesma ordem em qualquer lugar
local function shuffled(list: { C.Note }, seed: number): { C.Note }
	local out = table.clone(list)
	local h = (math.floor(seed) % 99991) + 1
	for i = #out, 2, -1 do
		h = (h * 48271) % 2147483647
		local j = h % i + 1
		out[i], out[j] = out[j], out[i]
	end
	return out
end
local function pick(list: { C.Note }, slot: any, seed: number, taken: { [string]: boolean }): C.Note?
	for _, d in shuffled(list, seed) do if not taken[d.id] and N.can(d, slot) then return d end end
	return nil
end
local function tier(t: number): { C.Note }
	local out = {}
	for _, d in C.Jobs do if d.tier == t then table.insert(out, d) end end
	return out
end
N.Tiers = { tier(1), tier(2), tier(3) }

local function fill(st: any, slot: any, i: number)
	local taken = {}
	for _, j in st.jobs do taken[tab(j).id or ""] = true end
	local old = st.jobs[i]
	st.jobDraw = num(st.jobDraw) + 1
	local d = pick(N.Tiers[i], slot, st.jobDraw * 31 + i * 7919, taken)
	if d then st.jobs[i] = { id = d.id, n = 0 } else st.jobs[i] = old end
end

-- põe o mural em dia: recados novos do dia, o da semana e os três serviços. true = mudou o save
function N.roll(slot: any, now: number): boolean
	local st = data(slot)
	if type(st.notes) ~= "table" or type(st.jobs) ~= "table" or num(st.rank) < C.NotesRank then return false end
	local changed = false
	local day = N.day(now)
	if day > num(st.day) then
		-- dias sem entrar somam até o limite guardado; nada do que já está ali sai
		local days = if num(st.day) == 0 then 1 else math.min(2, day - st.day)
		local taken: { [string]: boolean } = {}
		for _, e in st.notes do taken[tab(e).id or ""] = true end
		for i = 1, math.min(C.DailyNew * days, C.DailyMax - #st.notes) do
			local d = pick(C.Daily, slot, day * 131 + i * 17 + math.floor((i - 1) / C.DailyNew), taken)
			if not d then break end
			taken[d.id] = true
			table.insert(st.notes, { id = d.id, n = 0 })
		end
		st.day = day
		changed = true
	end
	if num(st.rank) >= C.WeeklyRank then
		local w = N.week(day)
		local big = st.big
		if w > num(st.week) and (type(big) ~= "table" or big.done == true or not N.ById[big.id]) then
			local d = pick(C.Weekly, slot, w * 977, {})
			if d then st.big, st.week, changed = { id = d.id, n = 0 }, w, true end
		end
	end
	for i = 1, 3 do
		if (i < 3 or num(tab(slot.trainer).level) >= C.HardFrom) and not N.ById[tab(st.jobs[i]).id] then
			-- a lista não pode ter buraco (o save vira texto): sem o médio, o difícil espera
			if i <= #st.jobs + 1 then fill(st, slot, i) changed = changed or st.jobs[i] ~= nil end
		end
	end
	return changed
end
-- trocar um serviço: de graça, sempre
function N.swap(slot: any, i: number): boolean
	local st = data(slot)
	if type(st.jobs) ~= "table" or not st.jobs[i] then return false end
	local before = st.jobs[i].id
	fill(st, slot, i)
	return st.jobs[i].id ~= before
end

-- os recados do dia abertos (os cumpridos saem da lista)
function N.open(slot: any): { any }
	local out = {}
	for _, e in tab(data(slot).notes) do if N.ById[tab(e).id] then table.insert(out, e) end end
	return out
end
function N.need(e: any): number local d = N.ById[tab(e).id] return if d then d.n else 0 end

-- quanto uma luta adianta um recado. f = o resumo da luta (CombatService, 5º argumento de CombatEnded)
local function step(d: C.Note, f: any): number
	local k, win = d.kind, f.win == true
	local function one(ok: any): number return if win and ok then 1 else 0 end
	if k == "parries" then return num(f.parries)
	elseif k == "perfects" then return num(f.perfects)
	elseif k == "reactions" then return num(f.reactions)
	elseif k == "breaks" then return num(f.breaks)
	elseif k == "overdrive" then return num(f.overdrives)
	elseif k == "capture" then return if f.captured then 1 else 0
	elseif k == "winFront" then return one(f.element == d.el)
	elseif k == "winFoe" then return one(f.foe == d.el)
	elseif k == "winClass" then return one(f.class == d.class)
	elseif k == "elite" then return one(f.elite)
	elseif k == "night" then return one(f.night)
	elseif k == "storm" then return one(f.storm)
	elseif k == "style" then return one(num(f.style) >= (d.min or 4))
	elseif k == "noflask" then return one(not f.flask)
	elseif k == "memory" then return one(f.daily)
	elseif k == "three" then return one(f.element ~= nil)
	elseif k == "nofall" then return one(num(f.fallen) == 0)
	elseif k == "fast" then return one(num(f.turns) <= 4)
	elseif k == "duel" then return one(f.duel)
	elseif k == "hitless" then return one(num(f.hits) == 0)
	elseif k == "oneparry" then return if num(f.parries) >= 8 then 1 else 0
	elseif k == "common" then return one(f.common)
	elseif k == "bossdry" then return one(f.boss and not f.flask)
	elseif k == "well" then return if num(f.floor) >= (d.min or 1) then 1 else 0
	end
	return 0
end
local function count(els: any): number
	local n = 0
	for _ in string.gmatch(if type(els) == "string" then els else "", "[^,]+") do n += 1 end
	return n
end
N.elements = count
local function advance(e: any, f: any): boolean
	local d = N.ById[tab(e).id]
	if not d then return false end
	local add = step(d, f)
	if add <= 0 then return false end
	if d.kind == "three" then
		local els = if type(e.els) == "string" then e.els else ""
		if not string.find("," .. els .. ",", "," .. f.element .. ",", 1, true) then e.els = if els == "" then f.element else els .. "," .. f.element end
		-- 20 lutas e 3 elementos: sem os três, a conta para uma antes do fim
		e.n = math.min(num(e.n) + add, if count(e.els) >= 3 then d.n else d.n - 1)
	else
		e.n = math.min(num(e.n) + add, d.n)
	end
	return true
end

export type Done = { kind: string, i: number?, def: C.Note }
-- aplica uma luta a tudo o que está aberto. Devolve o que ficou cumprido; já tira do save (nunca paga duas vezes)
function N.fight(slot: any, f: any): ({ Done }, boolean)
	local st = data(slot)
	local done: { Done } = {}
	local moved = false
	if type(f) ~= "table" or type(st.notes) ~= "table" or type(st.jobs) ~= "table" then return done, false end
	for i = #st.notes, 1, -1 do
		local e = st.notes[i]
		if advance(e, f) then
			moved = true
			if e.n >= N.need(e) then table.insert(done, { kind = "daily", def = N.ById[e.id] }) table.remove(st.notes, i) end
		end
	end
	if type(st.big) == "table" and st.big.done ~= true and advance(st.big, f) then
		moved = true
		if st.big.n >= N.need(st.big) then st.big.done = true table.insert(done, { kind = "weekly", def = N.ById[st.big.id] }) end
	end
	for i = 1, #st.jobs do
		if advance(st.jobs[i], f) then
			moved = true
			if st.jobs[i].n >= N.need(st.jobs[i]) then
				table.insert(done, { kind = "job", i = i, def = N.ById[st.jobs[i].id] })
				fill(st, slot, i)
			end
		end
	end
	return done, moved
end
return N
