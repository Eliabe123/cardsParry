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
return S
