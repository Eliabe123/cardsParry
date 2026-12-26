--!strict
-- O diretor dos acontecimentos, sem nada do Roblox: quando algo acontece, o quê, com quem e em que lugar vale a pena.
-- Um estado por pessoa. O servidor (Plugins/HappeningService) só soma o tempo e pergunta; o teste confere por aqui.
local H = require(script.Parent.Parent.Configs.Happenings)
local R = {}
-- free = segundos de mapa livre desde o último · due = quanto tem de chegar · last = o tipo do último · since = quantos desde a última pessoa da estrada
export type State = { free: number, due: number, last: string?, since: number, count: number }
type Range = { number }

local function between(range: Range, r: number): number return range[1] + (range[2] - range[1]) * math.clamp(r, 0, 1) end
-- since começa em 1: a primeira pessoa da estrada vem logo depois do primeiro acontecimento
function R.new(r: number): State return { free = 0, due = between(H.First, r), last = nil, since = 1, count = 0 } end
function R.tick(st: State, dt: number, free: boolean) if free then st.free += dt end end
function R.ready(st: State): boolean return st.free >= st.due end
-- acabou um (kind = "road" quando foi alguém da estrada): o intervalo recomeça daqui
function R.ended(st: State, kind: string, r: number)
	st.free, st.due = 0, between(H.Gap, r)
	if kind == "road" then st.since = 0 return end
	st.last = kind
	st.since += 1
	st.count += 1
end
-- é a vez de alguém da estrada?
function R.roadTurn(st: State): boolean return st.since >= H.RoadEvery end
-- a estrada pode pôr alguém no mapa agora? Na vez dela, ou quando nenhum acontecimento coube no lugar por um bom tempo
function R.roadMay(st: State): boolean return R.ready(st) and (R.roadTurn(st) or st.free >= st.due + H.RoadGrace) end

-- qual acontece: nunca o mesmo duas vezes seguidas. can = o que cabe agora
function R.pick(st: State, r: number, can: (string) -> boolean): string?
	local pool = {}
	for _, k in if st.count == 0 then H.Opening else H.Order do if k ~= st.last and can(k) then table.insert(pool, k) end end
	if #pool == 0 then return nil end
	return pool[math.clamp(math.floor(r * #pool) + 1, 1, #pool)]
end

-- quem está cercado: antes de todos, quem a pessoa nunca viu; depois quem ela ainda não salvou; por fim qualquer um
-- who(id) diz se já foi salvo, se já conversou na estrada e se já mora na vila
function R.victim(order: { string }, who: (string) -> { saved: boolean, met: boolean, home: boolean }, last: string?, r: number): string?
	local best, pool = math.huge, {} :: { string }
	for _, id in order do
		local w = who(id)
		local rank = (if w.saved then 4 else 0) + (if w.home then 2 else 0) + (if w.met then 1 else 0)
		if id == last and #order > 1 then rank += 8 end
		if rank < best then best, pool = rank, { id } elseif rank == best then table.insert(pool, id) end
	end
	return pool[math.clamp(math.floor(r * #pool) + 1, 1, math.max(1, #pool))]
end

-- duas espécies de elementos diferentes. home = as da região, more = as do resto do vale, se ali só há um elemento
function R.pair(home: { string }, more: { string }, element: (string) -> string, r1: number, r2: number): (string?, string?)
	if #home == 0 then return nil, nil end
	local a = home[math.clamp(math.floor(r1 * #home) + 1, 1, #home)]
	for _, list in { home, more } do
		local other = {}
		for _, id in list do if element(id) ~= element(a) then table.insert(other, id) end end
		if #other > 0 then return a, other[math.clamp(math.floor(r2 * #other) + 1, 1, #other)] end
	end
	return nil, nil
end
-- a dourada: uma das menores da região
function R.golden(home: { string }, size: (string) -> number, r: number): string?
	local least, list = math.huge, {}
	for _, id in home do least = math.min(least, size(id)) end
	for _, id in home do if size(id) <= least + H.Golden.Small then table.insert(list, id) end end
	return list[math.min(#list, math.floor(r * #list) + 1)]
end

-- nota de um lugar: perto do meio da faixa e, mais do que isso, para o lado aonde a pessoa vai. dot = de -1 (atrás) a 1 (na frente)
function R.score(dist: number, near: number, far: number, dot: number): number
	local mid = (near + far) / 2
	return dot * 2 - math.abs(dist - mid) / math.max(1, far - near)
end
-- quantos graus a dourada desvia da linha de fuga neste instante
function R.zig(t: number): number return math.sin(t / H.Golden.ZigEvery * math.pi * 2) * H.Golden.Zig end
function R.pace(walk: number): number return math.clamp(walk * H.Golden.Pace, H.Golden.Slow, H.Golden.Fast) end
-- cansaço da dourada: a parte do passo que sobra depois de t segundos de corrida
function R.tired(t: number): number return 1 - (1 - H.Golden.Tired) * math.clamp(t / H.Golden.TireIn, 0, 1) end
return R
