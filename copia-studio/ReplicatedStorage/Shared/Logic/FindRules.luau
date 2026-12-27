--!strict
-- As contas dos Achados (Configs/Finds), sem nada do Roblox: servem ao servidor, à tela e à bancada.
-- slot.finds[id] = true guarda o que a pessoa já achou. Save antigo ou estragado conta como "nada achado", nunca como erro.
local F = require(script.Parent.Parent.Configs.Finds)
local R = {}
-- como está o mundo e a pessoa na hora do pedido
export type Now = {
	dist: number?, battle: boolean?, night: boolean?, rain: boolean?, element: string?, -- element = da carta na frente do deck
	still: boolean?, -- tempo e hora parados (chave WorldLife desligada): os baús de noite e de chuva não esperam o que nunca vem
	awake: boolean?, -- a criatura do baú acordou e ainda não foi vencida
}
local function mine(slot: any): { [string]: any } return if type(slot) == "table" and type(slot.finds) == "table" then slot.finds else {} end
function R.has(slot: any, id: string): boolean return mine(slot)[id] == true end

-- falta algo do lado de fora para este achado? (noite, chuva, elemento). nil = dá para pegar agora
function R.locked(f: F.Find, now: Now): string?
	local l = f.lock
	if l == "night" then return if now.night or now.still then nil else "night" end
	if l == "rain" then return if now.rain or now.still then nil else "rain" end
	if l == "Water" or l == "Fire" then return if now.element == l then nil else l end
	return nil
end
-- por que não pode pegar. nil = pode. "again" = luneta já olhada: abre de novo, sem prêmio
function R.why(slot: any, id: any, now: Now): string?
	local f = if type(id) == "string" then F.ById[id] else nil
	if not f then return "none" end
	if type(slot) ~= "table" then return "save" end
	if now.battle then return "battle" end
	if now.dist == nil or now.dist ~= now.dist or now.dist > (if f.lock == "guard" then F.Nap.reach else F.Reach) then return "far" end
	if R.has(slot, id) then return if f.kind == "scope" then "again" else "done" end
	if now.awake then return "wake" end
	return R.locked(f, now)
end

-- quantos já achou e quantos existem
function R.count(slot: any): (number, number)
	local n = 0
	for _, f in F.List do if R.has(slot, f.id) then n += 1 end end
	return n, #F.List
end
function R.names(slot: any): number
	local n = 0
	for _, f in F.Names do if R.has(slot, f.id) then n += 1 end end
	return n
end
-- por região, na ordem do Config: quantos faltam de quantos
function R.regions(slot: any): { { id: string, name: F.T, left: number, total: number } }
	local out = {}
	for _, g in F.Regions do
		local left, total = 0, 0
		for _, f in F.List do if f.region == g.id then total += 1 if not R.has(slot, f.id) then left += 1 end end end
		table.insert(out, { id = g.id, name = g.name, left = left, total = total })
	end
	return out
end
-- o marco que acabou de ser alcançado com este número de nomes, ou nil
function R.mark(names: number): any? for _, m in F.Marks do if m.at == names then return m end end return nil end
-- os doze nomes lembrados e a cena do Lume ainda não vista
function R.ready(slot: any): boolean return R.names(slot) >= #F.Names and not R.has(slot, F.Last) end

local function flat(a: any, b: any): number local x, z = a.X - b.X, a.Z - b.Z return math.sqrt(x * x + z * z) end
R.flat = flat
-- o que falta e está mais perto, até "reach" passos. now = só conta o que dá para pegar agora (o faro do Pavio)
function R.nearest(slot: any, pos: any, reach: number, now: Now?): (F.Find?, number)
	local best, bd = nil :: F.Find?, reach
	for _, f in F.List do
		local d = flat(f.pos, pos)
		if d < bd and not R.has(slot, f.id) and not (now and R.locked(f, now)) then best, bd = f, d end
	end
	return best, bd
end
-- tudo o que falta em volta de um ponto (os fachos da luneta), do mais perto para o mais longe
function R.around(slot: any, pos: any, reach: number): { F.Find }
	local out = {}
	for _, f in F.List do if not R.has(slot, f.id) and flat(f.pos, pos) <= reach then table.insert(out, f) end end
	table.sort(out, function(a, b) return flat(a.pos, pos) < flat(b.pos, pos) end)
	return out
end
-- a criatura espia: andou de "from" até "at". Percebe só quem está perto, e só depois da folga da rede
function R.caught(from: any, at: any, chest: any, since: number): boolean
	return since >= F.Nap.slack and flat(at, chest) < F.Nap.near and flat(from, at) > F.Nap.moved
end
-- a relíquia que o baú dá: a primeira que a pessoa não tem. nil = já tem todas
function R.relic(slot: any): string?
	local flags = type(slot) == "table" and type(slot.flags) == "table" and slot.flags or {}
	for _, id in F.RelicPick do if flags["relic_" .. id] ~= true then return id end end
	return nil
end
-- nome apagado da pedra: sobram a primeira e a última letra. shown = quantas letras já voltaram
function R.fade(name: string, shown: number?): string
	local out, i = {}, 0
	local n = utf8.len(name) or #name
	for _, code in utf8.codes(name) do
		i += 1
		table.insert(out, if i == 1 or i == n or i <= (shown or 0) then utf8.char(code) else "_")
	end
	return table.concat(out)
end
return R
