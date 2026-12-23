--!strict
-- O roteador guarda uma janela por jogador e rota e fornece o horário do servidor.
export type Window = { startedAt: number, count: number }
type Limit = { MaxRequests: number, WindowSeconds: number }

local RequestGuard = {}

function RequestGuard.check(window: Window?, now: number, limit: Limit): (boolean, Window?)
	if now ~= now or now < 0 or now == math.huge then
		return false, window
	end

	if not window or now - window.startedAt >= limit.WindowSeconds then
		return true, { startedAt = now, count = 1 }
	end
	if now < window.startedAt or window.count >= limit.MaxRequests then
		return false, window
	end
	return true, { startedAt = window.startedAt, count = window.count + 1 }
end

return table.freeze(RequestGuard)
