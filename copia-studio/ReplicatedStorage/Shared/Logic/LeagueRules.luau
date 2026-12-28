--!strict
-- As contas da Liga: quem está aberto, que luta é, o nível do time, o prêmio da 1ª vez e quem vale a pena procurar agora. Sem efeitos.
-- slot.league = { beaten = { [id] = vitórias }, badges = { [brasão] = true }, champion = vitórias }. Usado pelo LeagueService, pelas telas e pelo painel de objetivo.
local L = require(script.Parent.Parent.Configs.League)
local J = require(script.Parent.JourneyRules)
local R = {}

local function league(slot: any): any
	local s = if type(slot) == "table" then slot.league else nil
	return if type(s) == "table" then s else {}
end
function R.wins(slot: any, key: string): number
	local b = league(slot).beaten
	local n = if type(b) == "table" then b[key] else nil
	return if type(n) == "number" and n == n and n > 0 then n else 0
end
function R.badge(slot: any, id: string): boolean
	local b = league(slot).badges
	return type(b) == "table" and b[id] == true
end
function R.badges(slot: any): number
	local n = 0
	for _, id in L.BadgeOrder do if R.badge(slot, id) then n += 1 end end
	return n
end
function R.champion(slot: any): boolean return R.wins(slot, "alzira") > 0 end
function R.goldCount(slot: any): number
	local n = 0
	for _, id in L.Order do if R.wins(slot, "ouro_" .. id) > 0 then n += 1 end end
	if R.wins(slot, "ouro_alzira") > 0 then n += 1 end
	return n
end
-- o ato do Caio que vale agora: o 1º ainda não vencido; todos vencidos = o último (revanche)
function R.caio(slot: any): (number, boolean)
	for i in L.Caio.acts do if R.wins(slot, "caio" .. i) == 0 then return i, false end end
	return #L.Caio.acts, true
end

export type State = { open: boolean, done: boolean, fid: string, why: { pt: string, en: string }?, golden: boolean }
-- o que a pessoa vê diante deste treinador. nil = ele nem aparece para ela
function R.state(slot: any, npc: string): State?
	if type(slot) ~= "table" or not L.person(npc) then return nil end
	local lit = J.lit(slot)
	local function out(open: boolean, done: boolean, fid: string, why: any): State
		if not slot.tutorialDone then open, why = false, L.Text.lockedTutorial end
		return { open = open, done = done, fid = fid, why = why, golden = done and R.champion(slot) }
	end
	if npc == "caio" then
		if not slot.firstCaptureDone then return nil end
		local act, all = R.caio(slot)
		local open = lit >= L.Caio.acts[act].flames
		-- entre um ato e o outro ele aceita a revanche do anterior
		if not open and act > 1 then return out(true, true, "caio" .. (act - 1), nil) end
		local s = out(open, all, "caio" .. act, if open then nil else L.Text.lockedCaio)
		s.golden = false
		return s
	end
	if npc == "alzira" then
		local open = lit >= 3 and R.badges(slot) >= #L.BadgeOrder
		return out(open, R.champion(slot), npc, if open then nil else L.Text.lockedBadges)
	end
	local r = L.Rivals[npc]
	local need = L.Badges[r.badge].flames
	local open = lit >= need
	return out(open, R.wins(slot, npc) > 0, npc, if open then nil else { pt = L.Text.lockedFlame.pt:format(need), en = L.Text.lockedFlame.en:format(need) })
end

local function rule(mania: string?, golden: boolean): any
	local base = if mania and mania ~= "" then L.Manias[mania] else nil
	if not golden then return base end
	local out: any = if base then table.clone(base) else { id = "liga_ouro", name = L.Golden.badge, desc = L.Golden.extra }
	out.extraHits = (out.extraHits or 0) + 1
	return out
end
export type Fight = { fid: string, level: number, team: { { species: string } }, hps: number, rule: any?, manias: { any }?, golden: boolean }
-- a luta deste treinador para quem tem este nível
function R.fight(slot: any, npc: string, golden: boolean?): Fight?
	local s = R.state(slot, npc)
	if not s or not s.open or (golden and not s.golden) then return nil end
	local who: any = L.person(npc)
	local act = if npc == "caio" then L.Caio.acts[tonumber(string.sub(s.fid, 5)) :: number] else nil
	local data: any = act or who
	local lo, hi = data.min, data.max
	if npc ~= "caio" and npc ~= "alzira" then lo, hi = L.Badges[who.badge].min, L.Badges[who.badge].max end
	local level = math.clamp(math.floor(slot.trainer.level), lo, hi)
	if golden then level = math.min(L.Golden.cap, level + L.Golden.levels) end
	local team = {}
	for _, sp in data.team do table.insert(team, { species = sp }) end
	if golden then table.insert(team, { species = who.gold }) end
	local manias: { any }? = nil
	if npc == "alzira" then
		local list = {}
		for i = 1, #team do list[i] = rule(who.manias[i] or who.manias[1], golden == true) or false end
		manias = list
	end
	return { fid = s.fid, level = level, team = team, hps = data.hps or 1, rule = if manias then manias[1] or nil else rule(who.mania, golden == true), manias = manias, golden = golden == true }
end

-- prêmio que só sai na 1ª vitória desta luta; nil = paga como luta comum
function R.prize(slot: any, fid: string, golden: boolean?): any?
	if R.wins(slot, (if golden then "ouro_" else "") .. fid) > 0 then return nil end
	if golden then return L.Golden.prize end
	if fid == "alzira" then return L.Champion.prize end
	local act = tonumber(string.match(fid, "^caio(%d)$"))
	if act then
		local a = L.Caio.acts[act]
		return { gold = a.gold, seals = a.seals, xp = a.xp, materials = 0 }
	end
	local r = L.Rivals[fid]
	return if r then L.Badges[r.badge].prize else nil
end

-- o próximo treinador que vale a pena: para a seta do painel de objetivo. nil = nada agora
function R.next(slot: any): (Vector3?, { pt: string, en: string }?)
	if type(slot) ~= "table" or not slot.tutorialDone or type(slot.trainer) ~= "table" then return nil, nil end
	local level = slot.trainer.level
	local c = R.state(slot, "caio")
	if c and c.open and not c.done then
		local act = R.caio(slot)
		if level >= L.Caio.acts[act].min - 1 then return L.Caio.pos, { pt = "Caio Fósforo quer briga", en = "Matchstick Kai wants a fight" } end
	end
	for _, id in L.Order do
		local r = L.Rivals[id]
		local s = R.state(slot, id) :: State
		if s.open and not s.done and level >= L.Badges[r.badge].min - 1 then
			return r.pos, { pt = "Liga: " .. r.name.pt, en = "League: " .. r.name.en }
		end
	end
	local a = R.state(slot, "alzira") :: State
	if a.open and not a.done then return L.Champion.pos, { pt = "A Campeã espera", en = "The Champion is waiting" } end
	if R.champion(slot) then
		for _, id in L.Order do if R.wins(slot, "ouro_" .. id) == 0 then return L.Rivals[id].pos, { pt = "Volta de Ouro: " .. L.Rivals[id].name.pt, en = "Golden Lap: " .. L.Rivals[id].name.en } end end
		if R.wins(slot, "ouro_alzira") == 0 then return L.Champion.pos, { pt = "Volta de Ouro: Alzira", en = "Golden Lap: Alzira" } end
	end
	return nil, nil
end
return R
