--!strict
-- Os 8 passos do funil (docs/tecnico/metricas-e-operacao.md), só as contas: o que cada pessoa já alcançou e o que ainda falta contar.
-- O funil do Roblox dá por feito todo passo que foi pulado. Por isso um passo só é mandado quando todos os anteriores também aconteceram.
local F = {}
F.Steps = { "Entrou", "Primeira defesa certa", "Primeira captura", "Abriu o mundo", "Primeiro contrato terminado", "Primeiro Boss vencido", "Voltou no dia seguinte", "Jogou com amigo" }

-- passos que o próprio save prova (o 8, jogar com amigo, vem da luta em grupo)
function F.reached(account: any, joinedAt: number): { [number]: boolean }
	local on: { [number]: boolean } = { [1] = true }
	for _, s in account.slots do
		if (s.stats.parries or 0) > 0 then on[2] = true end
		if s.firstCaptureDone then on[3] = true end
		if s.tutorialDone then on[4] = true end
		for _, c in s.contracts do if c.state == "done" then on[5] = true end end
		for _, n in s.stats.bossWins do if n > 0 then on[6] = true end end
	end
	if joinedAt // 86400 > (account.analytics.firstJoin or joinedAt) // 86400 then on[7] = true end
	return on
end
-- até onde a fila está completa
function F.prefix(steps: { [string]: boolean }): number
	local n = 0
	while n < #F.Steps and steps[tostring(n + 1)] do n += 1 end
	return n
end
-- marca os passos novos. Devolve os que acabaram de acontecer e os que podem ir para o funil agora, em ordem.
function F.mark(steps: { [string]: boolean }, on: { [number]: boolean }): ({ number }, { number })
	local before = F.prefix(steps)
	local new, send = {}, {}
	for n = 1, #F.Steps do if on[n] and not steps[tostring(n)] then steps[tostring(n)] = true table.insert(new, n) end end
	for n = before + 1, F.prefix(steps) do table.insert(send, n) end
	return new, send
end
return F
