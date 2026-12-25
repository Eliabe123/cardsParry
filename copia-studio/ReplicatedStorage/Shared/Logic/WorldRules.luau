--!strict
-- Regras do mapa vivo, sem nada do Roblox: quem nasce, quantas vagas, onde cada morador está, qual encontro aparece e o que o radar mostra.
-- O servidor sorteia por aqui, a tela escreve por aqui e o teste confere por aqui.
local R = {}

export type Weights = { [string]: number }
export type Zone = { id: string, level: { number }, top: number, cap: number, species: Weights, night: Weights?, storm: Weights? }

-- ===== Hora e clima =====
-- a tempestade manda mais que a noite: ela é mais rara
function R.moment(night: boolean, storm: boolean): string
	return if storm then "storm" elseif night then "night" else "day"
end
function R.table(zone: Zone, moment: string): Weights
	return if moment == "storm" then zone.storm or zone.species elseif moment == "night" then zone.night or zone.species else zone.species
end
-- espécies que podem nascer agora, com o peso de cada uma. "tracked" = espécies que alguém ali perto está seguindo.
function R.pool(zone: Zone, moment: string, condition: (string) -> string?, tracked: { [string]: boolean }?, trackedWeight: number?): ({ { id: string, w: number } }, number)
	local out, total = {}, 0
	local ids = {}
	for id in R.table(zone, moment) do table.insert(ids, id) end
	table.sort(ids)
	for _, id in ids do
		if condition(id) == "night_or_storm" and moment == "day" then continue end
		local w = R.table(zone, moment)[id]
		if tracked and tracked[id] then w *= trackedWeight or 1 end
		if w <= 0 then continue end
		table.insert(out, { id = id, w = w })
		total += w
	end
	return out, total
end
-- r vai de 0 a 1
function R.pick(pool: { { id: string, w: number } }, total: number, r: number): string?
	if #pool == 0 or total <= 0 then return nil end
	local left = r * total
	for _, e in pool do left -= e.w if left <= 0 then return e.id end end
	return pool[#pool].id
end
-- espécie que só existe nesta hora (Geodo): tem de haver uma no mapa enquanto a hora durar
function R.promised(zone: Zone, moment: string, condition: (string) -> string?): string?
	if moment == "day" then return nil end
	local best: string? = nil
	for id, w in R.table(zone, moment) do if w > 0 and condition(id) == "night_or_storm" and (not best or id < best) then best = id end end
	return best
end

-- ===== Vagas =====
-- heads = pessoas na área, contando quem está lutando com criatura dela. Área cheia de gente ganha vaga; vazia, volta ao normal.
function R.cap(base: number, heads: number, from: number, step: number, max: number): number
	return base + math.clamp(math.floor((heads - from) * step), 0, max)
end
-- free = soltas no mapa; waiting = vencidas há menos de 25 s. A criatura em luta não ocupa vaga.
-- Com muita gente, sempre sobra uma para quem está procurando.
function R.wants(free: number, waiting: number, cap: number, crowded: boolean): boolean
	return free + waiting < cap or (crowded and free < 1)
end

-- ===== Nível da área =====
-- a área acompanha quem chega (Enemies.wildLevel): o aviso diz os níveis que a pessoa vai encontrar de verdade
function R.zoneLevel(zone: Zone, wild: (number, number?, number) -> number, playerLevel: number): (number, number)
	return wild(zone.level[1], zone.top, playerLevel), wild(zone.level[2], zone.top, playerLevel)
end

-- ===== Rotina dos moradores =====
-- três horários: trabalho de dia, fogueira no começo da noite, porta de casa até o sol nascer
function R.routine(clock: number): string
	if clock >= 6 and clock < 18.5 then return "work" end
	if clock >= 18.5 and clock < 23 then return "fire" end
	return "home"
end
-- o que as criaturas do mapa fazem: dormem de madrugada, bebem água cedo
function R.habit(clock: number): string
	if clock >= 5 and clock < 8.5 then return "drink" end
	if clock >= 21 or clock < 5 then return "sleep" end
	return "roam"
end

-- ===== Encontros na estrada =====
-- quem ainda não apareceu nesta volta da lista
function R.nextRoad(order: { string }, seen: { [string]: boolean }, r: number): string?
	local left = {}
	for _, id in order do if not seen[id] then table.insert(left, id) end end
	if #order == 0 then return nil end
	if #left == 0 then left = order end -- a lista encolheu depois que o save foi gravado
	return left[math.clamp(math.floor(r * #left) + 1, 1, #left)]
end
-- conversou: marca. Lista completa recomeça, menos quem acabou de falar (assim ninguém vem duas vezes seguidas)
function R.sawRoad(order: { string }, seen: { [string]: boolean }, id: string)
	seen[id] = true
	for _, o in order do if not seen[o] then return end end
	table.clear(seen)
	if #order > 1 then seen[id] = true end
end

-- ===== Radar (carta com "faro" no deck) =====
export type Ping = { kind: string, dist: number, id: any }
local KIND_RANK = { clue = 1, tracked = 2, elite = 3 }
-- o mais perto ganha; quase empatado (menos de 8 passos), vale pista, depois a espécie seguida, depois Elite
function R.radar(list: { Ping }, range: number): Ping?
	local best: Ping? = nil
	for _, p in list do
		if p.dist > range then continue end
		if not best then best = p continue end
		local d = p.dist - best.dist
		if d < -8 or (math.abs(d) <= 8 and (KIND_RANK[p.kind] or 9) < (KIND_RANK[best.kind] or 9)) or (d < 0 and KIND_RANK[p.kind] == KIND_RANK[best.kind]) then best = p end
	end
	return best
end
return R
