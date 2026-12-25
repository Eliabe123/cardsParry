--!strict
-- Amizade: cada nível de cada morador pede uma pequena missão, descrita em dados (Story.Npcs[...].quests).
-- O servidor conta e entrega; as telas usam as mesmas contas para mostrar quanto falta.
local Configs = script.Parent.Parent.Configs
local Story = require(Configs.Story)
local Cards = require(Configs.Cards)
local Gear = require(Configs.Gear)
local R = {}
R.QuestPoints = 2 -- pontos que cada missão cumprida vale

-- o que fica guardado: points (o quanto ele gosta de você), claimed (nível), quest (missão em andamento)
function R.state(slot: any, npc: string): any
	local f = slot.friendship[npc]
	if type(f) ~= "table" then
		f = { points = if type(f) == "number" then f else 0, claimed = 0, lastTalk = 0 }
		slot.friendship[npc] = f
	end
	-- save de antes pode vir sem algum destes campos
	f.points = f.points or 0
	f.claimed = f.claimed or 0
	f.lastTalk = f.lastTalk or 0
	return f
end
-- só para olhar: não cria nada no save
function R.level(slot: any, npc: string): number
	local f = slot.friendship[npc]
	return if type(f) == "table" then f.claimed or 0 else 0
end
-- a missão do próximo nível, ou nil se a amizade já está completa
function R.next(slot: any, npc: string): (any, number)
	local n = Story.Npcs[npc]
	local lv = R.level(slot, npc) + 1
	return n and (n :: any).quests[lv], lv
end
-- por que ainda não dá para pedir: "contract" (o contrato dele vem antes), "level" (Treinador novo demais) ou nil
function R.blocked(slot: any, npc: string): string?
	local q = R.next(slot, npc)
	if not q then return nil end
	if q.after then
		local st = slot.contracts[q.after]
		if not st or st.state ~= "done" then return "contract" end
	end
	-- pedido já aceito não trava: quem aceitou antes de a regra do nível mudar termina normalmente
	local f = slot.friendship[npc]
	if q.level and slot.trainer.level < q.level and not (type(f) == "table" and f.quest) then return "level" end
	return nil
end
local function bestWeapon(slot: any): number
	local best = 0
	for id in Gear.Weapons do best = math.max(best, Gear.weaponLevel(slot.trainer, id)) end
	return best
end
-- quanto já fez e quanto precisa, na missão aceita. now = os.time()
function R.progress(slot: any, npc: string, now: number): (number, number)
	local q = R.next(slot, npc)
	local f = slot.friendship[npc]
	local on = type(f) == "table" and f.quest or nil
	if not q or not on then return 0, 1 end
	local need = q.need
	local total = need.n or 1
	local have = on.n or 0
	if need.kind == "bring" then
		have = 0
		for _, u in slot.deck do
			local c = slot.cards[u]
			local sp = c and Cards.Species[c.species]
			if sp and (sp.element == need.element or sp.id == need.species) then have = 1 end
		end
	elseif need.kind == "cook" then
		local m = slot.campfire.meal
		have = if m and m.untilTime > now and (not need.id or m.id == need.id) then 1 else 0
	elseif need.kind == "parry" then have = (slot.stats.parries or 0) - (on.base or 0)
	elseif need.kind == "weapon" then have = bestWeapon(slot) end
	return math.clamp(have, 0, total), total
end
-- missão aceita e cumprida: falta só contar para ele
function R.ready(slot: any, npc: string, now: number): boolean
	local f = slot.friendship[npc]
	if type(f) ~= "table" or not f.quest or R.blocked(slot, npc) then return false end
	local have, total = R.progress(slot, npc, now)
	return have >= total
end
function R.start(slot: any, npc: string): boolean
	local q, lv = R.next(slot, npc)
	local f = R.state(slot, npc)
	if not q or f.quest or R.blocked(slot, npc) then return false end
	f.quest = { lv = lv, n = 0, base = slot.stats.parries or 0 }
	return true
end
-- Algo aconteceu com a pessoa. what = { kind = "win", element, elite } | { kind = "capture", species } | { kind = "visit" }
-- Devolve se a conta deste morador andou.
function R.count(slot: any, npc: string, what: any): boolean
	local q = R.next(slot, npc)
	local f = slot.friendship[npc]
	if not q or type(f) ~= "table" or not f.quest then return false end
	local need = q.need
	local hit = false
	if what.kind == "win" then hit = (need.kind == "win" and (not need.element or need.element == what.element)) or (need.kind == "elite" and what.elite ~= nil)
	elseif what.kind == "capture" then hit = need.kind == "capture" and need.species == what.species
	elseif what.kind == "visit" then hit = need.kind == "visit" end
	if not hit or (f.quest.n or 0) >= (need.n or 1) then return false end
	f.quest.n = (f.quest.n or 0) + 1
	return true
end
-- entrega: sobe um nível e devolve qual foi
function R.claim(slot: any, npc: string): number
	local f = R.state(slot, npc)
	f.claimed += 1
	f.points += R.QuestPoints
	f.quest = nil
	return f.claimed
end
-- as conversas soltas que ele já topa ter com você: umas só aparecem com mais amizade
function R.chats(slot: any, npc: string): { any }
	local f = slot.friendship[npc]
	local pts = if type(f) == "table" then f.points or 0 else 0
	local out = {}
	for _, c in (Story.Npcs :: any)[npc].chat do if pts >= (c.at or 0) then table.insert(out, c) end end
	return out
end
return R
