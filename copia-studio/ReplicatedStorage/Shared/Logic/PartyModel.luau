--!strict
-- Regras do grupo (#46), puras: jogador é qualquer valor. Máximo 4. Só o líder convida. Convite vale 60 s.
local M = {}
M.MAX = 4
M.INVITE_SECONDS = 60
export type Model = { parties: { [number]: { leader: any, members: { any } } }, of: { [any]: number }, invites: { [any]: { from: any, at: number } }, nextId: number }
function M.new(): Model return { parties = {}, of = {}, invites = {}, nextId = 1 } end
function M.size(m: Model, p: any): number local id = m.of[p] local g = id and m.parties[id] return g and #g.members or 1 end
function M.invite(m: Model, from: any, to: any, now: number): boolean
	if from == to or m.of[to] then return false end
	local id = m.of[from]
	local g = id and m.parties[id]
	if g and (g.leader ~= from or #g.members >= M.MAX) then return false end
	-- um convite por vez para cada pessoa: não dá para encher a tela dela
	local old = m.invites[to]
	if old and now - old.at <= M.INVITE_SECONDS then return false end
	m.invites[to] = { from = from, at = now }
	return true
end
function M.accept(m: Model, who: any, now: number): (boolean, number?)
	local inv = m.invites[who]
	m.invites[who] = nil
	if not inv or now - inv.at > M.INVITE_SECONDS or m.of[who] then return false, nil end
	local id = m.of[inv.from]
	-- quem convidou entrou em outro grupo e não é líder: o convite não vale mais
	if id and m.parties[id].leader ~= inv.from then return false, nil end
	if not id then
		id = m.nextId m.nextId += 1
		m.parties[id] = { leader = inv.from, members = { inv.from } }
		m.of[inv.from] = id
	end
	local g = m.parties[id]
	if #g.members >= M.MAX then return false, nil end
	table.insert(g.members, who)
	m.of[who] = id
	return true, id
end
-- Recusar libera um novo convite; sair do jogo apaga os convites que a pessoa fez
function M.decline(m: Model, who: any) m.invites[who] = nil end
function M.forget(m: Model, p: any)
	m.invites[p] = nil
	for to, inv in m.invites do if inv.from == p then m.invites[to] = nil end end
end
function M.leave(m: Model, p: any)
	local id = m.of[p]
	if not id then return end
	m.of[p] = nil
	local g = m.parties[id]
	if not g then return end
	local i = table.find(g.members, p)
	if i then table.remove(g.members, i) end
	if #g.members <= 1 then
		for _, x in g.members do m.of[x] = nil end
		m.parties[id] = nil
	elseif g.leader == p then
		g.leader = g.members[1]
	end
end
function M.members(m: Model, p: any): { any }
	local id = m.of[p]
	local g = id and m.parties[id]
	return g and table.clone(g.members) or { p }
end
return M
