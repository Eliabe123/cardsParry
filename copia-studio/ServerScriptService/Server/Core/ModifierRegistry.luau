--!strict
-- Evento avisa, modificador calcula. Talentos, relíquias, armas e passivas registram funções por gancho.
-- Uso: register("Gatilho", "aimFirstShot", function(ctx, v) return v * 1.3 end)
--      apply("aimFirstShot", participant.sources, ctx, v)
local M = {}
export type Fn = (ctx: any, value: number) -> number
local hooks: { [string]: { [string]: Fn } } = {}
function M.register(source: string, hook: string, fn: Fn)
	hooks[hook] = hooks[hook] or {}
	hooks[hook][source] = fn
end
function M.apply(hook: string, sources: { [string]: boolean }, ctx: any, value: number): number
	local h = hooks[hook]
	if not h then return value end
	-- ordem estável: pelo nome da fonte
	local names = {}
	for s in h do if sources[s] then table.insert(names, s) end end
	table.sort(names)
	for _, s in names do value = h[s](ctx, value) end
	return value
end
function M.count(): number local n = 0 for _, h in hooks do for _ in h do n += 1 end end return n end
function M.clear() table.clear(hooks) end
return M
