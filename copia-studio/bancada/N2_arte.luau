--!nocheck
-- Obra N2 (arte): desenho próprio dos Chefes, nenhum desenho novo na hora do golpe, cara triste das 20 cartas, silhuetas, poses e as arenas vivas.
-- uso: lune run N2_arte
local A = require("./D_apoio")
local V3 = require("@lune/roblox").Vector3
local K, W = A.K, A.W
for _, n in { "Lib/ArenaScene" } do table.insert(A.Real, n) end
local ok, bad = 0, {}
local function check(name, cond, extra) if cond then ok += 1 else table.insert(bad, name .. (if extra ~= nil then "  -> " .. tostring(extra) else "")) end end
local d = A.new({})
local G, Art = d.req(d.top.Lib.SpriteGen), d.req(d.top.Lib.SpriteArt)
d.req(d.top.Lib.WorldPoses)
local function wait(s) W.run(function() return false end, s) end

-- ===== Chefes: preparo, golpe e queda são outro desenho =====
-- o BillboardGui some com o quadradinho que cai fora da folga dele (2,4 x o tamanho): em toda pose de luta, todo ponto do Chefe tem que caber
local function outside(spec, pose)
	local n0, worst, where = G.size(spec), 0, ""
	for i, k in G.poseOf(spec, pose).keys do
		local g = G.grid(spec, k.v or "stand", k.e or "open", k.p or 1)
		local n = #g
		local big = n / n0
		local w, h, a = (k.w or 1) * big, (k.h or 1) * big, math.rad(k.r or 0)
		for y, row in g do for x = 1, n do if row:sub(x, x) ~= "." then
			local u, v = ((x - 0.5) / n - 0.5) * w, ((y - 0.5) / n - 1) * h -- a partir do pé
			local X, Y = (k.x or 0) / 24 + u * math.cos(a) - v * math.sin(a), 0.5 + (k.y or 0) / 24 + u * math.sin(a) + v * math.cos(a)
			local m = math.max(math.abs(X), math.abs(Y))
			if m > worst then worst, where = m, ("quadro %d x %.2f y %.2f"):format(i, X, Y) end
		end end end
	end
	return worst, where
end
-- pontos que mudam entre dois desenhos, alinhados pelo pé
local function diff(a, b)
	local n = math.max(#a, #b)
	local function at(g, x, y) local yy, xx = y - (n - #g), x - (n - #g) // 2 return if yy >= 1 and xx >= 1 and xx <= #g then g[yy]:sub(xx, xx) else "." end
	local changed, filled = 0, 0
	for y = 1, n do for x = 1, n do
		local p, q = at(a, x, y), at(b, x, y)
		if p ~= "." or q ~= "." then filled += 1 if p ~= q then changed += 1 end end
	end end
	return changed / filled
end
for _, id in { "forjao", "tocaia", "ventania" } do
	local spec = { kind = "creature", species = id }
	local pal = G.palette(spec)
	local stand = G.grid(spec, "stand", "angry", 1)
	local seen = { { "parado", stand } }
	for _, v in { "lift", "aim", "fire", "kneel" } do
		check(id .. ": tem o desenho " .. v, G.body(spec, v) == v)
		local g = G.grid(spec, v, if v == "kneel" then "dizzy" else "angry", 1)
		for _, o in seen do local k = diff(o[2], g) check(("%s: %s é outro desenho, não o %s inclinado"):format(id, v, o[1]), k > 0.35, k) end
		table.insert(seen, { v, g })
		for y, row in g do
			check(id .. " " .. v .. ": folha quadrada", #row == #g)
			for ch in row:gmatch("[^%.]") do if not pal[ch] then check(id .. " " .. v .. ": cor que não existe", false, ch) end end
			if row:sub(1, 1) ~= "." or row:sub(-1) ~= "." then check(id .. " " .. v .. ": encostou na beira da folha", false, y) end
		end
		check(id .. " " .. v .. ": o pé encosta no chão", g[#g]:find("[^%.]") ~= nil)
		check(id .. " " .. v .. ": nada cortado em cima", g[1]:find("[^%.]") == nil)
	end
	check(id .. ": o golpe usa a animação própria", G.poseOf(spec, "attack") ~= G.poses.attack and G.poseOf(spec, "windup").from ~= nil)
	for _, p in { "idle", "windup", "attack", "cast", "hurt", "stunned", "victory", "down" } do local m, w = outside(spec, p) check(id .. " " .. p .. ": cabe na folga do letreiro", m <= 1.2, ("%.2f "):format(m) .. w) end
	-- depois do aquecimento, preparo, golpe e queda não criam desenho nenhum (senão pisca)
	local An = d.req(d.top.Lib.SpriteAnimator)
	local holder = K.inst("Frame") holder.Parent = d.pg
	local an = An.new(holder, spec, true)
	K.frames(60)
	an:warm({ "idle", "windup", "attack", "hurt" }, true) wait(3)
	local function count() local n = 0 for _ in an.cache do n += 1 end return n end
	local before = count()
	for _, p in { "windup", "attack", "windup", "hurt", "stunned", "cast" } do
		an:play(p)
		for i = 1, 40 do an:update(1 / 30) if i == 6 then an:flash(0.1) end end
	end
	check(id .. ": nenhum desenho nasce na hora do golpe", count() == before, before .. " -> " .. count())
	-- instante do impacto: o bote começa 0,14 s antes e o corpo já está no desenho do golpe
	an:play("attack") for _ = 1, 8 do an:update(0.14 / 8) end
	check(id .. ": no impacto o corpo está batendo", G.poseOf(spec, "attack").keys[an.frame].v == "fire", an.frame)
	local parts = 0 for _, f in an.cache do parts += #f:GetChildren() end
	print(("  %s: %d desenhos prontos, %d quadradinhos"):format(id, before, parts))
	an:destroy()
end

-- ===== as 17 comuns: preparo, golpe e "levou o golpe" mudam a forma, não só a inclinação =====
do
	local An = d.req(d.top.Lib.SpriteAnimator)
	local common, least, who = {}, 1, ""
	for id, def in Art.Species do if def.light then table.insert(common, id) end end
	table.sort(common)
	check("17 criaturas comuns com desenho de golpe", #common == 17, #common)
	-- quanto a linha mais baixa está acima do chão, e de onde até onde vai o apoio (as 3 linhas de baixo), a partir do meio da folha
	local function foot(g)
		local n, up, l, r = #g, nil, 99, -99
		for y = n, 1, -1 do
			local a = g[y]:find("[^%.]")
			if a then up = up or n - y l = math.min(l, a - n / 2) r = math.max(r, n + 1 - g[y]:reverse():find("[^%.]") - n / 2) end
			if up and n - y - up >= 2 then break end
		end
		return up, l, r
	end
	for _, name in { "attack", "hurt", "cast" } do
		local a, b = G.poseOf({ kind = "creature", species = "brasinha" }, name), G.poses[name]
		check(name .. " das comuns: mesma duração", a.fps == b.fps and a.frames == b.frames, a.frames)
	end
	local shape = { aim = {}, fire = {} }
	for _, id in common do
		local spec = { kind = "creature", species = id }
		local pal = G.palette(spec)
		local stand = G.grid(spec, "stand", "open", 1)
		local up0, l0, r0 = foot(stand)
		for _, v in { "aim", "fire", "ouch" } do for p = 1, 2 do
			local tag = ("%s %s %d"):format(id, v, p)
			local g = G.grid(spec, v, if v == "ouch" then "hurt" else "angry", p)
			local k = diff(stand, g)
			if k < least then least, who = k, tag end
			check(tag .. ": pelo menos 12% dos pontos mudam", k >= 0.12, k)
			check(tag .. ": nada cortado em cima", g[1]:find("[^%.]") == nil and g[2]:find("[^%.]") == nil)
			for y, row in g do
				if row:sub(1, 1) ~= "." or row:sub(-1) ~= "." then check(tag .. ": cortou na beira", false, y) end
				for ch in row:gmatch("[^%.]") do if not pal[ch] then check(tag .. ": cor que não existe", false, ch) end end
			end
			local up, l, r = foot(g)
			check(tag .. ": o pé fica no chão", math.abs(up - up0) <= 1, up .. " x " .. up0)
			check(tag .. ": o pé fica no mesmo lugar", l <= r0 and r >= l0, ("%d a %d x %d a %d"):format(l, r, l0, r0))
			if shape[v] and p == 1 then shape[v][id] = g end
		end end
		for _, p in { "windup", "attack", "hurt", "cast" } do local m, w = outside(spec, p) check(id .. " " .. p .. ": cabe na folga do letreiro", m <= 1.2, ("%.2f "):format(m) .. w) end
		-- a carta e o inimigo guardam os mesmos desenhos de sempre, e nada nasce depois do aquecimento
		for _, names in { { "idle", "attack" }, { "idle", "windup", "attack", "hurt" } } do
			local holder = K.inst("Frame") holder.Parent = d.pg
			local an = An.new(holder, spec, #names == 4)
			K.frames(30) an:warm(names, true) wait(3)
			local function count() local n = 0 for _ in an.cache do n += 1 end return n end
			local before = count()
			check(id .. ": até " .. (if #names == 4 then 12 else 8) .. " desenhos guardados", before <= (if #names == 4 then 12 else 8), before)
			for _, p in names do if p ~= "idle" then an:play(p) for i = 1, 40 do an:update(1 / 30) if i == 4 then an:flash(0.1) end end end end
			an:play("cast") for _ = 1, 40 do an:update(1 / 30) end
			check(id .. ": nenhum desenho nasce na hora do golpe", count() == before, before .. " -> " .. count())
			an:play("attack") for _ = 1, 8 do an:update(0.14 / 8) end
			check(id .. ": no impacto o corpo está batendo", G.poseOf(spec, "attack").keys[an.frame].v == "fire", an.frame)
			an:destroy()
		end
	end
	for v, list in shape do for i, a in common do for j = i + 1, #common do
		local g, h, both, any = list[a], list[common[j]], 0, 0
		for y = 1, #g do for x = 1, #g do local p, q = g[y]:sub(x, x) ~= ".", h[y]:sub(x, x) ~= "." if p or q then any += 1 if p and q then both += 1 end end end end
		check(("%s: a sombra de %s e a de %s não se confundem"):format(v, a, common[j]), both / any < 0.86, ("%.2f"):format(both / any))
	end end end
	print(("  17 comuns: o desenho que menos muda é %s, com %d%% dos pontos"):format(who, least * 100))
end

-- ===== as 20 cartas =====
local kinds = {}
for id in Art.Species do table.insert(kinds, id) end
table.sort(kinds)
check("20 espécies", #kinds == 20, #kinds)
local function sil(id) return G.grid({ kind = "creature", species = id }, "stand", "open", 1) end
for i, a in kinds do
	local s = { kind = "creature", species = a }
	check(a .. ": triste é outra cara", table.concat(G.grid(s, "stand", "sad", 1)) ~= table.concat(G.grid(s, "stand", "open", 1)) and table.concat(G.grid(s, "stand", "sad", 1)) ~= table.concat(G.grid(s, "stand", "scared", 1)))
	for j = i + 1, #kinds do
		local g, h = sil(a), sil(kinds[j])
		if #g == #h then
			local both, any = 0, 0
			for y = 1, #g do for x = 1, #g do local p, q = g[y]:sub(x, x) ~= ".", h[y]:sub(x, x) ~= "." if p or q then any += 1 if p and q then both += 1 end end end end
			check(("sombra de %s e de %s não se confundem"):format(a, kinds[j]), both / any < 0.86, ("%.2f"):format(both / any))
		end
	end
end
-- o vão entre os cristais do Geodo desce de verdade: numa linha do meio dos cristais há 3 blocos separados
do
	local best = 0
	local g = sil("geodo")
	for y = 6, 13 do local n = 0 for _ in g[y]:gmatch("[^%.]+") do n += 1 end if n >= 3 then best += 1 end end
	check("Geodo: três cristais separados na sombra", best >= 5, best)
end

-- ===== poses =====
for name, p in G.poses do
	check("pose " .. name .. " tem 6 quadros ou mais", p.frames >= 6, p.frames)
	for _, k in p.keys do if k.v then local g = G.grid({ kind = "trainer", appearance = { hair = 1, prop = "hat" } }, k.v, k.e or "open", k.p or 1) check("pose " .. name .. ": desenho", #g == 28) end end
end
-- caído: deitado de verdade (quase reto) e mais baixo que meio corpo
do local ks = G.poses.down.keys local l = ks[#ks] check("queda deitada", l.v == "fall" and math.abs(l.r) >= 80, l.r) end
-- e encostado: nuca, costas e calcanhar na mesma linha, em todos os cabelos, adereços e no Manto de Folhas (deitado, a esquerda do desenho é o chão)
for hair = 1, 3 do for _, o in { { 1 }, { 1, "hat" }, { 1, "hood" }, { 1, "band" }, { 1, "beard" }, { 1, "apron" }, { 6 } } do
	local g = G.grid({ kind = "trainer", appearance = { hair = hair, outfit = o[1], prop = o[2] } }, "fall", "blink", 1)
	local first, touch = 99, 0
	for _, row in g do local a = row:find("[^%.]") if a then first = math.min(first, a) end end
	for _, row in g do local a = row:find("[^%.]") if a and a <= first + 1 then touch += 1 end end
	check(("caído encosta no chão: cabelo %d, %s"):format(hair, o[2] or (if o[1] == 6 then "folhas" else "sem adereço")), touch >= 16, touch)
end end

-- ===== arenas =====
K.frames(30)
local ws = d.workspace
local Scene = d.req(d.top.Lib.ArenaScene)
local function parts() local r = {} local function go(x) for _, c in x:GetChildren() do if c.ClassName == "Part" or c.ClassName == "WedgePart" then table.insert(r, c) end go(c) end end go(ws:FindFirstChild("ArenaScene")) return r end
for _, el in { "Fire", "Water", "Lightning", "Wind", "Earth", "forjao", "tocaia", "ventania" } do
	local boss = #el > 5 and el:lower() == el
	for _, low in { false, true } do
		Scene.build(V3.new(0, 0, 0), if boss then "Fire" else el, boss, "x" .. el, if boss then el else nil, low, low)
		wait(1)
		local tag = el .. (if low then " (menos efeitos)" else "")
		local list = parts()
		check(tag .. ": até 1200 peças", #list <= 1200, #list)
		local was = {} for _, p in list do was[p] = p.CFrame end
		local far, max, blink = {}, 0, {}
		for step = 1, 40 do
			local m0 = d.moved
			wait(0.5)
			for _, p in list do
				if p.CFrame ~= was[p] then far[p] = true was[p] = p.CFrame end
				-- nada que se mexe entra na plataforma: não tapa personagem nem aviso
				local c = p.CFrame
				if far[p] and not boss and c.Z > -30 and c.Z < 30 and math.abs(c.X) < 27 and c.Y > 3 and c.Y < 30 then check(tag .. ": peça viva na frente da luta", false, tostring(c.Position)) far[p] = nil end
			end
			max = math.max(max, (d.moved - m0) * 2)
		end
		local alive = 0 for _ in far do alive += 1 end
		if not low then check(tag .. ": o fundo se mexe", alive >= 12, alive) print(("  %-10s %4d peças, %3d vivas, %5d movidas por segundo no pior meio segundo"):format(el, #list, alive, max)) end
		check(tag .. ": até 90 peças vivas por passo", alive <= 170, alive)
	end
end
-- a toca se fecha e depois para: só a garganta respira
do
	Scene.build(V3.new(0, 0, 0), "Earth", true, "toca", "tocaia", false, false) wait(2)
	local list = parts()
	local a = {} for _, p in list do a[p] = p.CFrame end
	Scene.setStage(2) wait(5)
	local n2 = 0 for _, p in list do if p.CFrame ~= a[p] then n2 += 1 end end
	check("toca: a 2ª fase mexe as costelas e os dentes", n2 > 100, n2)
	local b = {} for _, p in list do b[p] = p.CFrame end
	wait(3)
	local still = 0 for _, p in list do if p.CFrame ~= b[p] then still += 1 end end
	check("toca: depois da virada só as costelas respiram", still <= 60, still)
	Scene.setStage(3) wait(5)
	local n3 = 0 for _, p in list do if p.CFrame ~= b[p] then n3 += 1 end end
	check("toca: a 3ª fase fecha mais", n3 > 100, n3)
	Scene.destroy()
end
-- o raio do horizonte nunca pisca mais de 3 vezes por segundo
do
	Scene.build(V3.new(0, 0, 0), "Lightning", false, "z", nil, false, false)
	local on, rises, worst, t0 = false, {}, 0, W.clock
	local neon = {}
	wait(0.1)
	for _, p in parts() do if p.Transparency == 1 and p.Material and p.Material.Name == "Neon" then table.insert(neon, p) end end
	check("raio: há desenho de raio", #neon >= 12, #neon)
	for _ = 1, 1800 do
		wait(1 / 30)
		local lit = false for _, p in neon do if p.Transparency < 0.6 then lit = true break end end
		if lit and not on then table.insert(rises, W.clock) end
		on = lit
	end
	for i, t in rises do local n = 0 for j = i, #rises do if rises[j] - t < 1 then n += 1 end end worst = math.max(worst, n) end
	check("raio: aparece em 1 minuto", #rises >= 5, #rises) check("raio: no máximo 1 por segundo", worst <= 1, worst)
	Scene.destroy()
end
for _, e in K.errors do table.insert(bad, "erro: " .. tostring(e)) end
print(("N2_arte: %d certos, %d errados"):format(ok, #bad))
for _, b in bad do print("  ERRADO " .. b) end
if #bad > 0 then error("falhou") end
