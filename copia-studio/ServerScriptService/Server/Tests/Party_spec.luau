--!strict
local RS = game:GetService("ReplicatedStorage")
local M = require(RS.Shared.Logic.PartyModel)
local function eq(a: any, b: any, msg: string) if a ~= b then error(msg .. " (veio " .. tostring(a) .. ", esperado " .. tostring(b) .. ")") end end
local S = {}
function S.convite_e_entrada()
	local A, B, C = { n = "A" }, { n = "B" }, { n = "C" }
	local m = M.new()
	eq(M.invite(m, A, A, 0), false, "convite para si mesmo")
	eq(M.invite(m, A, B, 0), true, "convite ok")
	eq((M.accept(m, B, 10)), true, "B entra")
	eq(M.size(m, A), 2, "tamanho 2")
	eq(M.invite(m, B, C, 11), false, "não líder não convida")
	eq((M.accept(m, C, 12)), false, "sem convite não entra")
end
function S.limite_de_quatro_e_lider()
	local A, B, C, D, E = { n = "A" }, { n = "B" }, { n = "C" }, { n = "D" }, { n = "E" }
	local m = M.new()
	for _, x in { B, C, D } do M.invite(m, A, x, 0) eq((M.accept(m, x, 1)), true, "entra") end
	eq(M.size(m, A), 4, "grupo de 4")
	eq(M.invite(m, A, E, 2), false, "cheio recusa")
	eq(M.invite(m, A, B, 2), false, "quem já está em grupo")
	M.leave(m, A)
	eq(M.size(m, B), 3, "sobram 3")
	eq(M.members(m, B)[1], B, "líder passa para B")
	eq(M.invite(m, B, E, 3), true, "novo líder convida")
end
function S.convite_expira_em_60s()
	local A, B = { n = "A" }, { n = "B" }
	local m = M.new()
	M.invite(m, A, B, 0)
	eq((M.accept(m, B, 61)), false, "expirado")
	M.invite(m, A, B, 100)
	eq((M.accept(m, B, 150)), true, "no prazo")
end
function S.grupo_some_com_uma_pessoa()
	local A, B = { n = "A" }, { n = "B" }
	local m = M.new()
	M.invite(m, A, B, 0) M.accept(m, B, 1)
	M.leave(m, B)
	eq(M.size(m, A), 1, "A fica sozinho")
	eq(#M.members(m, A), 1, "membros")
	eq(M.invite(m, B, A, 5), true, "pode formar outro depois")
end
function S.cada_recusa_diz_o_motivo()
	local A, B, C, D, E, F = { n = "A" }, { n = "B" }, { n = "C" }, { n = "D" }, { n = "E" }, { n = "F" }
	local m = M.new()
	local function why(from: any, to: any, now: number): any return select(2, M.invite(m, from, to, now)) end
	eq(why(A, A, 0), "self", "si mesmo") eq(why(A, B, 0), nil, "convite sai") eq(why(C, B, 1), "busy", "já tem um convite na tela") eq(why(A, B, 1), "busy", "o mesmo, de novo")
	eq(M.accept(m, B, 2), true, "entra") eq(why(C, B, 3), "hasParty", "já tem grupo") eq(why(B, C, 3), "notLeader", "só o líder")
	eq(select(3, M.accept(m, C, 3)), "expired", "aceitar sem convite")
	for _, x in { C, D } do M.invite(m, A, x, 4) M.accept(m, x, 5) end
	eq(why(A, E, 6), "full", "cheio")
	-- o grupo encheu entre o convite e a resposta
	M.leave(m, D) eq(why(A, E, 7), nil, "abriu vaga") eq(why(A, F, 7), nil, "dois convites para uma vaga")
	eq(M.accept(m, E, 8), true, "o primeiro entra") eq(select(3, M.accept(m, F, 9)), "full", "o segundo ouve que encheu")
end
function S.recusar_da_sossego_so_daquela_pessoa()
	local A, B, C = { n = "A" }, { n = "B" }, { n = "C" }
	local m = M.new()
	M.invite(m, A, B, 0)
	eq(M.decline(m, B, 10), A, "diz quem convidou") eq(M.decline(m, B, 11), nil, "recusar de novo não avisa ninguém")
	eq(select(2, M.invite(m, A, B, 30)), "busy", "não dá para insistir") eq(M.invite(m, C, B, 31), true, "outra pessoa pode")
	M.decline(m, B, 32) eq(M.invite(m, A, B, 71), true, "depois de 1 minuto pode")
end
function S.lider_tira_e_convite_vence()
	local A, B, C = { n = "A" }, { n = "B" }, { n = "C" }
	local m = M.new()
	for _, x in { B, C } do M.invite(m, A, x, 0) M.accept(m, x, 1) end
	eq(select(2, M.kick(m, B, C)), "notLeader", "só o líder tira") eq((M.kick(m, A, A)), false, "não a si mesmo") eq((M.kick(m, A, { n = "X" })), false, "quem não é do grupo")
	eq((M.kick(m, A, C)), true, "tirou") eq(M.size(m, A), 2, "sobram 2") eq(M.size(m, C), 1, "sozinho") eq((M.kick(m, A, B)), true, "tirou o último") eq(M.size(m, A), 1, "o grupo acabou")
	M.invite(m, A, B, 10)
	local inv = m.invites[B]
	M.decline(m, B) M.invite(m, C, B, 20)
	eq(M.expire(m, B, inv), false, "o relógio do convite velho não derruba o novo") eq(M.expire(m, B, m.invites[B]), true, "o novo vence") eq(M.expire(m, B, inv), false, "só uma vez")
end
function S.convite_de_quem_virou_membro_nao_vale()
	local A, B, C = { n = "A" }, { n = "B" }, { n = "C" }
	local m = M.new()
	M.invite(m, A, B, 0) M.invite(m, C, A, 0)
	M.accept(m, A, 1) -- A entrou no grupo de C
	eq((M.accept(m, B, 2)), false, "A não é mais líder") eq(M.size(m, C), 2, "o grupo de C não ganhou um estranho")
end
return S
