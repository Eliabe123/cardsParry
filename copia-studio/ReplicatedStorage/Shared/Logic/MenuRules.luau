--!strict
-- Contas do Menu, sem tela nem serviço do Roblox: o que aparece, o que é novo, quanto falta. A tela só desenha o que sai daqui.
local Configs = script.Parent.Parent.Configs
local B = require(Configs.BalanceConfig)
local World = require(Configs.World)
local Cards = require(Configs.Cards)
local Unlocks = require(script.Parent.Unlocks)
local M = {}
export type On = (string) -> boolean -- a chave (Configs/Flags) está ligada?

-- ===== O que o Menu mostra =====
-- need = descoberta que abre a aba; flag = chave que a desliga
M.Tabs = {
	{ id = "camp", pt = "Fogueira", en = "Campfire", flag = "Fogueira" }, { id = "cards", pt = "Cartas", en = "Cards" },
	{ id = "trainer", pt = "Treinador", en = "Trainer", need = "trainer", flag = "Trainer" }, { id = "shop", pt = "Banca", en = "Stall", flag = "Trainer" },
	{ id = "album", pt = "Álbum", en = "Album", need = "album", flag = "Album" }, { id = "party", pt = "Grupo", en = "Party", flag = "Party" },
	{ id = "options", pt = "Opções", en = "Options" },
} :: { { id: string, pt: string, en: string, need: string?, flag: string? } }
-- onde cada descoberta mora: aba, página dentro dela e chave. Descoberta fora desta lista não é do Menu (é da luta): ganha só o aviso
M.Home = {
	trainer = { tab = "trainer", page = "talents", flag = "Trainer" }, album = { tab = "album", page = "species", flag = "Album" },
	meals = { tab = "camp", page = "cook", flag = "Fogueira" }, elites = { tab = "album", page = "elites", flag = "Elites" },
	fusion = { tab = "cards", page = "card", flag = "Fusion" }, focus = { tab = "cards", page = "focus", flag = "FocusTree" },
	relics = { tab = "trainer", page = "gear", flag = "Trainer" }, daily = { tab = "camp", page = "daily", flag = "DailyMemory" },
	learn = { tab = "trainer", page = "gear", flag = "Trainer" }, domain = { tab = "cards", page = "card", flag = "Combat" },
} :: { [string]: { tab: string, page: string, flag: string } }

function M.open(slot: any, key: string, on: On): boolean
	local h = M.Home[key]
	return Unlocks.has(slot, key) and (h == nil or on(h.flag))
end
function M.tabs(slot: any, on: On): { string }
	local out = {}
	for _, t in M.Tabs do
		if (not t.flag or on(t.flag)) and (not t.need or Unlocks.has(slot, t.need)) then table.insert(out, t.id) end
	end
	return out
end
-- aba pedida que não está à vista cai na primeira
function M.settle(tabs: { string }, want: string): string return if table.find(tabs, want) then want else tabs[1] end
-- descobertas ainda não olhadas, por ordem. seen = as que esta sessão já olhou (o servidor pode demorar a confirmar)
function M.news(slot: any, on: On, seen: { [string]: boolean }?): { string }
	local out = {}
	local tabs = M.tabs(slot, on)
	for _, k in Unlocks.Order do
		local h = M.Home[k]
		if h and Unlocks.isNew(slot, k) and M.open(slot, k, on) and not (seen and seen[k]) and table.find(tabs, h.tab) then table.insert(out, k) end
	end
	return out
end
-- o que acabou de abrir entre dois retratos da mesma aventura (para o aviso na tela)
function M.opened(before: { [string]: boolean }?, slot: any, on: On): ({ string }, { [string]: boolean })
	local now, fresh = {}, {}
	for _, k in Unlocks.Order do
		now[k] = M.open(slot, k, on)
		if before and now[k] and not before[k] then table.insert(fresh, k) end
	end
	return fresh, now
end

-- ===== Tempo =====
-- "5 h 12 min", "12 min", "menos de 1 min"
function M.clock(secs: number, lang: string): string
	local m = math.floor(secs / 60)
	if m < 1 then return if lang == "en" then "under 1 min" else "menos de 1 min" end
	if m < 60 then return m .. " min" end
	return if m % 60 == 0 then ("%d h"):format(m // 60) else ("%d h %d min"):format(m // 60, m % 60)
end
function M.mealLeft(slot: any, now: number): number
	local meal = slot.campfire.meal
	return if type(meal) == "table" and meal.untilTime then math.max(0, meal.untilTime - now) else 0
end
-- Banquete: "on" (valendo, com segundos que faltam), "used" (já foi hoje, com segundos até o próximo dia) ou "ready"
function M.feast(slot: any, now: number): (string, number)
	local c = slot.campfire
	if (c.feastUntil or 0) > now then return "on", c.feastUntil - now end
	if c.feastDay == now // 86400 then return "used", 86400 - now % 86400 end
	return "ready", 0
end

-- ===== Álbum =====
function M.registered(slot: any): number local n = 0 for _ in slot.album.captured do n += 1 end return n end
export type Goal = { n: number, have: number, done: boolean, paid: boolean, seals: number?, cosmetic: string? }
function M.goals(slot: any): { Goal }
	local have, out = M.registered(slot), {}
	for _, g in B.Album.Goals :: { any } do
		table.insert(out, { n = g.n, have = math.min(have, g.n), done = have >= g.n, paid = slot.album.goals ~= nil and slot.album.goals[tostring(g.n)] == true, seals = g.seals, cosmetic = g.title or g.cosmetic or g.frame })
	end
	return out
end
-- áreas onde a espécie anda. when: "any", "night" ou "storm" (as tabelas a mais de cada área)
function M.places(id: string): { { name: { pt: string, en: string }, when: string } }
	local out = {}
	for _, z in World.Zones :: { any } do
		local when: string? = nil
		for field, t in z do
			if type(t) == "table" and field ~= "level" and type((t :: any)[id]) == "number" then
				local w = if field == "species" then "any" elseif field:lower():find("night") then "night" elseif field:lower():find("storm") then "storm" else "any"
				if when == nil or w == "any" then when = w end
			end
		end
		if when then table.insert(out, { name = z.name, when = when }) end
	end
	return out
end
function M.condition(id: string): string? return Cards.Species[id].condition end

-- ===== Relíquia aprendida =====
function M.learn(slot: any, relic: string): (number, boolean)
	local n = slot.trainer.relicUse and slot.trainer.relicUse[relic] or 0
	return math.min(n, B.Relics.LearnWins), n >= B.Relics.LearnWins
end
-- quantas cartas do deck já carregam uma passiva
function M.carrying(slot: any): number
	local n = 0
	for _, u in slot.deck do local c = slot.cards[u] if c and c.relic then n += 1 end end
	return n
end

-- ===== Bolsa =====
function M.total(t: { [string]: number }?): number local n = 0 for _, x in t or {} do n += x end return n end

-- ===== Aventuras (tela de título) =====
M.Slots = { "slot1", "slot2", "slot3" }
-- aventura que está valendo: o servidor diz; sem isso, a última usada
function M.current(account: any): string? return account and (account.slotId or account.lastSlot) end
-- as três vagas na ordem da tela. Aventura antiga com outro nome de vaga ocupa a primeira livre
function M.adventures(account: any): { { id: string, info: any? } }
	local out, extra = {}, {}
	local slots = account and account.slots or {}
	for id, s in slots do if not table.find(M.Slots, id) then table.insert(extra, { id = id, info = s }) end end
	table.sort(extra, function(a, b) return a.id < b.id end)
	for _, id in M.Slots do
		if slots[id] then table.insert(out, { id = id, info = slots[id] })
		elseif #extra > 0 then table.insert(out, table.remove(extra, 1) :: any)
		else table.insert(out, { id = id, info = nil }) end
	end
	return out
end
-- nome digitado: sem espaço nas pontas, no máximo 16 letras (acento conta como uma)
function M.name(text: string): string
	local s = (text:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""))
	local n = utf8.len(s)
	if not n then return s:sub(1, 16) end
	if n > 16 then s = s:sub(1, (utf8.offset(s, 17) or 17) - 1) end
	return (s:gsub(" $", ""))
end
return M
