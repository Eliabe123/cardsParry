--!strict
--[[
	Script de ServerScriptService. Conduz o teste em grupo aberto pelo plugin TesteGrupo.
	Fora do teste (e no jogo publicado) não faz nada.
	Cenário: ModuleScript em ServerStorage.cardsParry.CenariosDeGrupo que devolve
	function(jogadores: { Player }): (boolean, string). Use as funções de verdade do servidor.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

if not RunService:IsStudio() then
	return
end
local StudioTestService = game:GetService("StudioTestService") :: any
local args = StudioTestService:GetTestArgs()
if type(args) ~= "table" or args.dono ~= "cardsParry" then
	return
end

local ESPERA_ENTRAR, LIMITE = 90, 600 -- segundos
local acabou = false

local function terminar(texto: string)
	if not acabou then
		acabou = true
		StudioTestService:EndTest(texto)
	end
end

-- Um cenário travado não pode prender o Studio para sempre.
task.delay(LIMITE, terminar, "FALHOU  passou de 10 minutos")

local inicio = os.clock()
while #Players:GetPlayers() < args.jogadores and os.clock() - inicio < ESPERA_ENTRAR do
	task.wait(0.5)
end
local jogadores = Players:GetPlayers()
if #jogadores < args.jogadores then
	terminar(`FALHOU  só {#jogadores} de {args.jogadores} jogadores entraram`)
	return
end

local pasta = ServerStorage:FindFirstChild("cardsParry")
local cenarios = pasta and pasta:FindFirstChild("CenariosDeGrupo")
local modulo = cenarios and cenarios:FindFirstChild(tostring(args.cenario))
if not modulo then
	terminar(`FALHOU  cenário {tostring(args.cenario)} não existe`)
	return
end

local certo, passou, detalhe = pcall(function()
	return (require(modulo) :: any)(jogadores)
end)
if not certo then
	terminar("FALHOU  " .. tostring(passou))
elseif passou then
	terminar(`PASSOU  {tostring(args.cenario)} com {#jogadores} jogadores: {tostring(detalhe)}`)
else
	terminar(`FALHOU  {tostring(args.cenario)}: {tostring(detalhe)}`)
end
