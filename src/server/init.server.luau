--!strict
--[[
	Bootstrap do Servidor (Issue #01 implementará o carregamento dinâmico de Core/ e Plugins/).
	Ordem garantida:
	  1. Inicializa Core/ (EventBus, NetworkRouter, DataService, CombatService...)
	  2. Inicializa Plugins/ (FocusTree, Capture, RiskPactsAndEchoes, GachaAltar...)
	  3. Executa fase :Start() em todos após contratos registrados.
]]

print(
	"[Project EchoDeck][Server] Bootstrap inicial carregado. Aguardando implementação da Issue #01."
)
