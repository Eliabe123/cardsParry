--!nocheck
-- Obra G2: os 24 achados no mapa de verdade. Para cada um: chão na altura do Config, nada em cima, dá para chegar andando,
-- longe de gente, fogueira, Chefe, marco e trilha. Repete com outros sorteios de árvore e pedra: o lugar não pode depender da sorte.
-- uso: lune run G2_achados_mapa [quantos sorteios]
local A = require("./G2_apoio")
local fails, checks = 0, 0
local function check(name, ok, info) checks += 1 if not ok then fails += 1 print("FALHOU  " .. name .. "  |  " .. tostring(info)) end end
local rounds = tonumber(require("@lune/process").args[1]) or 3
for round = 0, rounds - 1 do
	local o = A.new(round * 7)
	local s = o.s
	local W = s.req("ReplicatedStorage/Shared/Configs/World")
	local J = s.req("ReplicatedStorage/Shared/Configs/Journey")
	local Road = s.req("ReplicatedStorage/Shared/Configs/Road")
	local F = s.req("ReplicatedStorage/Shared/Configs/Finds")
	local function flat(a, b) return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2) end
	-- quem não pode ter um achado em cima
	local crowd = {}
	local function far(n, p, r) table.insert(crowd, { n, p, r }) end
	for id, n in W.Npcs do far(id .. " no trabalho", n.pos, 12) far(id .. " na fogueira", n.seat, 12) far(id .. " em casa", n.home, 12) end
	for id, n in J.Folk do far("morador " .. id, n.pos, 12) end
	for id, n in W.Fires do far("fogueira " .. id, n.pos, 12) end
	for id, n in W.Bosses do far("Chefe " .. id, n.pos, 34) end
	for id, n in W.Marks do far("marco " .. id, n.pos, 12) end
	for i, p in Road.Spots do far("encontro " .. i, p, 8) end
	far("Lume", J.Pos, 12)
	if round == 0 then
		local close, region = 0, {}
		check("sao 24", #F.List == 24, #F.List)
		for i, f in F.List do
			region[f.region] = (region[f.region] or 0) + 1
			if flat(f.pos, W.Village.center) < 60 then close += 1 end
			for j = i + 1, #F.List do local d = flat(f.pos, F.List[j].pos) check(f.id .. " e " .. F.List[j].id .. " a 22 passos", d >= 22, d) end
			for _, c in crowd do local d = flat(f.pos, c[2]) check(f.id .. " longe de " .. c[1], d >= c[3], d) end
			check(f.id .. " fora da trilha", W.pathGap(f.pos.X, f.pos.Z) > 1.2, W.pathGap(f.pos.X, f.pos.Z))
			check(f.id .. " fora da agua", W.shore(f.pos.X, f.pos.Z) > 22.5, W.shore(f.pos.X, f.pos.Z))
			for _, q in o.parts do if q.p:GetAttribute("ClueIndex") then check(f.id .. " longe da pista", flat(f.pos, q.p.Position) > 7, flat(f.pos, q.p.Position)) end end
		end
		check("cinco perto da vila", close >= 5, close)
		for _, g in F.Regions do check("tres na regiao " .. g.id, (region[g.id] or 0) >= 3, region[g.id]) end
		check("o sapo mora na beira da Lagoa", W.shore(F.ById.sapo.pos.X, F.ById.sapo.pos.Z) < 32, W.shore(F.ById.sapo.pos.X, F.ById.sapo.pos.Z))
	end
	-- nada ocupa o ponto: nem tronco, nem folha, nem bandeirinha, da canela até a cabeça
	local function empty(name, x, z, r, y)
		for _, q in o.parts do
			if q.y1 > y + 0.45 and q.y0 < y + 4.2 and q.x1 - q.x0 < 300 then
				local dx, dz = math.max(q.x0 - x, 0, x - q.x1), math.max(q.z0 - z, 0, z - q.z1)
				if dx * dx + dz * dz < r * r then check(name .. " livre", false, q.name .. " em " .. tostring(q.p.CFrame.Position)) return end
			end
		end
		check(name .. " livre", true)
	end
	for _, f in F.List do
		local tag = "sorteio " .. round .. " " .. f.id
		local h = o.stand(f.pos.X, f.pos.Z, f.pos.Y)
		check(tag .. " no chao", h ~= nil and math.abs(h - f.pos.Y) < 0.12, h)
		empty(tag, f.pos.X, f.pos.Z, if f.kind == "scope" then 1.7 else 2.4, f.pos.Y)
		local got = o.reach(f.pos.X, f.pos.Z, 5)
		check(tag .. " da para chegar andando", got ~= nil and math.abs(got - f.pos.Y) < 1, got)
		if f.guard then
			local g = f.pos + f.guard.at
			empty(tag .. " criatura", g.X, g.Z, 1.8, f.pos.Y)
			check(tag .. " criatura ao lado", f.guard.at.Magnitude > 3 and f.guard.at.Magnitude < 7, f.guard.at.Magnitude)
			-- o jogo a põe onde o chão está livre: o mesmo chão baixo que o servidor exige
			check(tag .. " chao baixo", f.pos.Y < 1.3, f.pos.Y)
		end
	end
	if #A.M.log > 0 then fails += 1 for i = 1, math.min(3, #A.M.log) do print("erro em tarefa: " .. tostring(A.M.log[i])) end break end
end
print(("G2_achados_mapa: %d conferidos, %d falhas"):format(checks, fails))
if fails > 0 then require("@lune/process").exit(1) end
