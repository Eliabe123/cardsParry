--!strict
local RequestGuard = require("../src/shared/Logic/RequestGuard")
local limit = require("../src/shared/Configs/BalanceConfig").NetworkTest
local apoio = require("./apoio")

return function()
	local windows: { [string]: RequestGuard.Window } = {}
	local function request(player: string, now: number): boolean
		local allowed, nextWindow = RequestGuard.check(windows[player], now, limit)
		windows[player] = nextWindow
		return allowed
	end

	apoio.igual(request("A", 10), true, "primeiro pedido")
	apoio.igual(request("A", 10), true, "segundo no mesmo instante")
	apoio.igual(request("A", 10), false, "terceiro recusado")
	apoio.igual(request("B", 10.5), true, "B tem sua própria janela")
	apoio.igual(request("A", 10.999), false, "ainda falta um milissegundo")
	apoio.igual(request("A", 11), true, "recusas não adiam a nova janela")
	apoio.igual(request("B", 11), true, "segundo pedido de B")
	apoio.igual(request("B", 11), false, "renovar A não renova B")

	for _, invalid in { 0 / 0, math.huge, -math.huge, -1 } do
		apoio.igual(request("C", invalid), false, "horário inválido " .. tostring(invalid))
	end
	apoio.igual(request("C", 20), true, "horário inválido não bloqueia o jogador")
	apoio.igual(request("C", 19), false, "relógio anterior ao início da janela")
	apoio.igual(request("C", 20), true, "erro não consome o segundo pedido")
end
