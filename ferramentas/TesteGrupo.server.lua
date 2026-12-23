--!strict
--[[
	Plugin local: abre um teste com 1 a 8 jogadores quando a IA pede. Ninguém precisa clicar.
	Instalar: copiar para %LOCALAPPDATA%\Roblox\Plugins e reabrir o Studio.
	Pedir: na pasta ServerStorage.cardsParry, atributo CenarioTeste = "nome" e depois PedirTesteGrupo = 2.
	Resposta: atributo ResultadoTesteGrupo. PedirTesteGrupo volta a 0 quando acaba.
	Dentro do teste, quem conduz é TesteGrupoServidor.
]]
local ServerStorage = game:GetService("ServerStorage")
local StudioTestService = game:GetService("StudioTestService") :: any

if not StudioTestService.EditModeActive then
	return -- só no modo de edição: dentro do jogo rodando, o plugin não faz nada
end

local rodando = false

local function pedido(pasta: Instance)
	local jogadores = pasta:GetAttribute("PedirTesteGrupo")
	if rodando or type(jogadores) ~= "number" or jogadores < 1 or jogadores > 8 or jogadores % 1 ~= 0 then
		return
	end
	rodando = true
	pasta:SetAttribute("ResultadoTesteGrupo", "RODANDO")
	local certo, resposta = pcall(function()
		return StudioTestService:ExecuteMultiplayerTestAsync(jogadores, {
			dono = "cardsParry",
			jogadores = jogadores,
			cenario = pasta:GetAttribute("CenarioTeste"),
		})
	end)
	pasta:SetAttribute("ResultadoTesteGrupo", if certo then tostring(resposta) else "FALHOU  " .. tostring(resposta))
	pasta:SetAttribute("PedirTesteGrupo", 0)
	rodando = false
end

local function ligar(pasta: Instance)
	if pasta.Name == "cardsParry" then
		pasta:GetAttributeChangedSignal("PedirTesteGrupo"):Connect(function()
			pedido(pasta)
		end)
	end
end

for _, pasta in ServerStorage:GetChildren() do
	ligar(pasta)
end
ServerStorage.ChildAdded:Connect(ligar)
