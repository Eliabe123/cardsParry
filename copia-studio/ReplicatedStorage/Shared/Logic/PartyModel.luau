--!strict
-- Regras do grupo (#46), puras: jogador é qualquer valor. Máximo 4. Só o líder convida e tira. Convite vale 60 s.
-- Cada pedido recusado devolve o motivo, com o mesmo nome do aviso que a tela mostra (PartyNotice).
local M = {}
M.MAX = 4
M.INVITE_SECONDS = 60
M.REFUSE_SECONDS = 60 -- quem recusou não recebe outro convite da MESMA pessoa por este tempo
M.MISSED_SECONDS = 20 -- não respondeu a tempo: por este tempo a vez é de outra pessoa convidar
export type Invite = { from: any, at: number }
export type Model = { parties: { [number]: { leader: any, members: { any } } }, of: { [any]: number }, invites: { [any]: Invite }, refused: { [any]: { [any]: number } }, nextId: number }
function M.new(): Model return { parties = {}, of = {}, invites = {}, refused = {}, nextId = 1 } end
function M.size(m: Model, p: any): number local id = m.of[p] local g = id and m.parties[id] return g and #g.members or 1 end
function M.leader(m: Model, p: any): any local id = m.of[p] local g = id and m.parties[id] return if g then g.leader else p end

-- motivos: "self", "hasParty" (a pessoa já tem grupo), "notLeader", "full", "busy" (já tem um convite na tela, ou acabou de recusar o seu)
function M.invite(m: Model, from: any, to: any, now: number): (boolean, string?)
	if from == to then return false, "self" end
	local id = m.of[from]
	local g = id and m.parties[id]
	if g and g.leader ~= from then return false, "notLeader" end
	if m.of[to] then return false, "hasParty" end
	if g and #g.members >= M.MAX then return false, "full" end
	-- um convite por vez para cada pessoa: não dá para encher a tela dela
	local old = m.invites[to]
	if old and now - old.at <= M.INVITE_SECONDS then return false, "busy" end
	local no = m.refused[to]
	if no and no[from] and now - no[from] < M.REFUSE_SECONDS then return false, "busy" end
	m.invites[to] = { from = from, at = now }
	return true, nil
end
-- devolve se entrou, o número do grupo e, se não entrou, "expired" ou "full"
function M.accept(m: Model, who: any, now: number): (boolean, number?, string?)
	local inv = m.invites[who]
	m.invites[who] = nil
	if not inv or now - inv.at > M.INVITE_SECONDS or m.of[who] then return false, nil, "expired" end
	local id = m.of[inv.from]
	-- quem convidou entrou em outro grupo e não é líder: o convite não vale mais
	if id and m.parties[id].leader ~= inv.from then return false, nil, "expired" end
	if not id then
		id = m.nextId m.nextId += 1
		m.parties[id] = { leader = inv.from, members = { inv.from } }
		m.of[inv.from] = id
	end
	local g = m.parties[id]
	if #g.members >= M.MAX then return false, nil, "full" end
	table.insert(g.members, who)
	m.of[who] = id
	return true, id, nil
end
local function refuse(m: Model, who: any, from: any, now: number)
	m.refused[who] = m.refused[who] or {}
	m.refused[who][from] = now
end
-- Recusar libera um novo convite de outra pessoa. Devolve quem tinha convidado.
function M.decline(m: Model, who: any, now: number?): any
	local inv = m.invites[who]
	m.invites[who] = nil
	if inv and now then refuse(m, who, inv.from, now) end
	return inv and inv.from
end
-- O convite passou da hora sem resposta? Só tira se ainda for o mesmo. Quem insiste espera um pouco, para não ocupar a vez dos outros.
function M.expire(m: Model, who: any, inv: Invite): boolean
	if m.invites[who] ~= inv then return false end
	m.invites[who] = nil
	refuse(m, who, inv.from, inv.at + M.INVITE_SECONDS + M.MISSED_SECONDS - M.REFUSE_SECONDS)
	return true
end
-- Sair do jogo apaga os convites que a pessoa fez e recebeu
function M.forget(m: Model, p: any)
	m.invites[p] = nil
	m.refused[p] = nil
	for to, inv in m.invites do if inv.from == p then m.invites[to] = nil end end
	for _, no in m.refused do no[p] = nil end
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
-- Só o líder tira, e não a si mesmo
function M.kick(m: Model, leader: any, who: any): (boolean, string?)
	local id = m.of[leader]
	if leader == who or not id or m.of[who] ~= id then return false, nil end
	if m.parties[id].leader ~= leader then return false, "notLeader" end
	M.leave(m, who)
	return true, nil
end
function M.members(m: Model, p: any): { any }
	local id = m.of[p]
	local g = id and m.parties[id]
	return g and table.clone(g.members) or { p }
end
return M
