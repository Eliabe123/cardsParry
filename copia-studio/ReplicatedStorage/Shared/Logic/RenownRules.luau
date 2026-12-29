--!strict
-- As contas da Patente (Configs/Renown), sem nada do Roblox: quanto de Renome a pessoa tem, em que nome está e o que falta.
-- Servem ao servidor (Plugins/RenownService), ao painel do mundo, ao Meu Caminho e à bancada. Save torto conta como zero, nunca como erro.
local Configs = script.Parent.Parent.Configs
local C = require(Configs.Renown)
local Cards = require(Configs.Cards)
local Steps = require(Configs.Steps)
local Story = require(Configs.Story)
local Enemies = require(Configs.Enemies)
local JR = require(script.Parent.JourneyRules)
local FR = require(script.Parent.FindRules)
local WR = require(script.Parent.WantedRules)
local Wanted = require(Configs.Wanted)
local N = require(script.Parent.NoteRules)
local R = {}
R.Max = #C.Ranks

local function tab(x: any): { [any]: any } return if type(x) == "table" then x else {} end
local function num(x: any): number return if type(x) == "number" and x == x and x > 0 and x < 1e12 then x else 0 end
function R.data(slot: any): any return tab(tab(slot).renown) end

local function positives(t: any): number
	local n = 0
	for _, v in tab(t) do if num(v) > 0 or v == true then n += 1 end end
	return n
end
local function sum(t: any, top: number): number
	local n = 0
	for _, v in tab(t) do n += math.min(top, math.floor(num(v))) end
	return n
end
local COUNT: { [string]: (any) -> number } = {
	boss = function(s) local n = 0 for _, id in Enemies.BossOrder do if num(tab(tab(s.stats).bossWins)[id]) > 0 then n += 1 end end return n end,
	flame = function(s) return math.min(3, math.floor(num(s.lume))) end,
	step = function(s) local n = 0 for _, id in Steps.Order do if num(tab(s.steps)[id]) >= Steps.ById[id].total then n += 1 end end return n end,
	contract = function(s) local n = 0 for _, id in Story.Order do if tab(tab(s.contracts)[id]).state == "done" then n += 1 end end return n end,
	-- a carta que veio junto não é espécie nova: conta zerada no primeiro minuto
	species = function(s) local n = 0 for id, k in tab(tab(s.album).captured) do if num(k) > 0 and Cards.Species[id] and id ~= Cards.Starter then n += 1 end end return n end,
	find = function(s) return (FR.count(s)) end,
	wanted = function(s) return WR.count(s) end,
	friend = function(s) local n = 0 for _, v in tab(s.friendship) do n += math.min(3, math.floor(num(tab(v).claimed))) end return n end,
	well = function(s) return math.floor(num(tab(s.well).best)) end,
	rival = function(s) return positives(tab(s.league).beaten) end,
	champion = function(s) local c = tab(s.league).champion return if c == true or num(c) > 0 then 1 else 0 end,
	trial = function(s) return sum(s.trials, 3) end,
	work = function(s) return sum(s.works, 3) end,
}
function R.count(slot: any, id: string): number
	local fn = COUNT[id]
	if not fn or type(slot) ~= "table" then return 0 end
	local ok, n = pcall(fn, slot)
	return if ok then n else 0
end
local BY: { [string]: C.Source } = {}
for _, s in C.Sources do BY[s.id] = s end

-- o Renome de agora. Nunca desce: renown.best guarda o maior já visto (um save mexido por outra regra não tira nome de ninguém)
function R.total(slot: any): number
	local n = num(R.data(slot).extra)
	for _, s in C.Sources do n += math.min(R.count(slot, s.id), s.cap) * s.per end
	return math.floor(math.max(n, num(R.data(slot).best)))
end
-- o nome ganho (1 a 8)
function R.rank(slot: any): number return math.clamp(math.floor(num(R.data(slot).rank)), 1, R.Max) end
function R.name(rank: number): C.T return C.Ranks[math.clamp(rank, 1, R.Max)].name end

export type Next = { rank: number, need: number, togo: number, frac: number, ready: boolean }
-- o próximo degrau; nil no último. ready = a barra encheu e o nome espera a Prova
function R.next(slot: any): Next?
	local at = R.rank(slot)
	local r = C.Ranks[at + 1]
	if not r then return nil end
	local total, from = R.total(slot), C.Ranks[at].need
	return { rank = at + 1, need = r.need, togo = math.max(0, r.need - total), frac = math.clamp((total - from) / (r.need - from), 0, 1), ready = total >= r.need and C.Trials[at + 1] ~= nil }
end
-- a Prova que já dá para fazer (o número do nome)
function R.ready(slot: any): number?
	local n = R.next(slot)
	return if n and n.ready then n.rank else nil
end
-- quanto Renome ainda rende a próxima coisa desta fonte (0 = já pagou tudo o que tinha)
function R.worth(slot: any, id: string): number
	local s = BY[id]
	return if s and R.count(slot, id) < s.cap then s.per else 0
end

-- as marcas curtas entre os nomes, em ordem
R.Marks = {} :: { number }
for i = 1, R.Max - 1 do
	local from, to = C.Ranks[i].need, C.Ranks[i + 1].need
	for _, k in C.MarkAt do table.insert(R.Marks, math.floor(from + (to - from) * k)) end
end
function R.reached(total: number): number
	local n = 0
	for _, at in R.Marks do if total >= at then n += 1 end end
	return n
end
-- onde as marcas do próximo degrau caem na barra (0 a 1)
function R.ticks(rank: number): { number }
	local out = {}
	local a, b = C.Ranks[rank], C.Ranks[rank + 1]
	if a and b then for _, k in C.MarkAt do table.insert(out, (math.floor(a.need + (b.need - a.need) * k) - a.need) / (b.need - a.need)) end end
	return out
end

-- onde buscar Renome agora: até max sugestões, a mais à mão primeiro. arg = o que a tela usa para achar o lugar
export type Look = { id: string, text: C.T, worth: number, arg: string? }
function R.look(slot: any, max: number?): { Look }
	local out: { Look } = {}
	if type(slot) ~= "table" or type(slot.trainer) ~= "table" or type(slot.stats) ~= "table" then return out end
	local top = max or 3
	local function add(id: string, arg: string?, key: string?)
		local worth = if id == "note" then C.Pay.daily.renown else R.worth(slot, id)
		if #out >= top or worth <= 0 then return end
		table.insert(out, { id = id, text = C.Look[key or id], worth = worth, arg = arg })
	end
	if JR.carrying(slot) then add("flame") end
	local part = JR.now(slot)
	if part and part.kind == "step" then add("step", part.id) end
	for _, cid in Story.Order do
		local st = tab(slot.contracts)[cid]
		local state = tab(st).state
		if state == "active" or state == "hunt" or state == "ready" or state == "rolling" or ((state == nil or state == "none") and num(slot.trainer.level) >= Story.Contracts[cid].level) then add("contract", cid) break end
	end
	for _, id in Enemies.BossOrder do
		if num(tab(slot.stats.bossWins)[id]) < 1 then
			if slot.trainer.level >= Enemies.Bosses[id].needLevel then add("boss", id) end
			break
		end
	end
	if R.rank(slot) >= C.NotesRank and #N.open(slot) > 0 then add("note") end
	for _, npc in { "mara", "tito", "brasa" } do if num(tab(tab(slot.friendship)[npc]).claimed) < 3 then add("friend", npc) break end end
	add("species")
	if JR.lit(slot) >= 1 then add("wanted") end
	add("find")
	if JR.lit(slot) >= 1 then add("well") end
	if slot.league ~= nil then add("rival") end
	return out
end

-- "na fila para você" (fogueira): até 3 coisas que só dependem da pessoa. Nunca fala de achado que ela ainda não viu
function R.pending(slot: any, now: number): { { text: C.T, dest: string } }
	local out: { { text: C.T, dest: string } } = {}
	if type(slot) ~= "table" or slot.tutorialDone ~= true then return out end
	local function add(dest: string, f: C.T, ...: any)
		if #out < 3 then table.insert(out, { dest = dest, text = { pt = f.pt:format(...), en = f.en:format(...) } }) end
	end
	local function two(f: C.T, rank: number) local nm = R.name(rank) add("path", { pt = f.pt:format(nm.pt), en = f.en:format(nm.en) }) end
	local nx = R.next(slot)
	if nx and nx.ready then two(C.Text.qTrial, nx.rank)
	elseif nx then
		local nm = R.name(nx.rank)
		add("path", { pt = C.Text.qTogo.pt:format(nx.togo, nm.pt), en = C.Text.qTogo.en:format(nx.togo, nm.en) })
	end
	local rank = R.rank(slot)
	if rank >= C.NotesRank then
		local big = tab(R.data(slot).big)
		local def = N.ById[big.id]
		if def and big.done ~= true then add("notes", C.Text.qWeek, math.floor(num(big.n)), def.n) end
		local open = #N.open(slot)
		if open > 0 then add("notes", C.Text.qDay, open) end
	end
	-- só quem já abriu o mural (tem a chama) ouve falar do cartaz da noite
	for _, id in Wanted.Order do
		if Wanted.Posters[id].night == true and WR.state(slot, id) == "open" then add("wanted", C.Text.qWanted) break end
	end
	if rank >= C.NotesRank and math.floor(num(now) / 86400) <= num(R.data(slot).day) and #N.open(slot) == 0 then add("notes", C.Text.qTomorrow) end
	return out
end
return R
