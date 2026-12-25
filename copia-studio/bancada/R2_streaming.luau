--!nocheck
-- Revisao R2: o lugar usa StreamingEnabled. Pedaco do mapa longe do jogador NAO existe no aparelho dele e chega depois.
-- Aqui a bancada imita isso: a peca sai do mapa com a distancia (Parent = nil, sinal de "removida") e volta a mesma peca,
-- com o sinal de "chegou" e com o que o servidor manda (as mudancas feitas so nesta tela podem se perder).
-- Todo codigo de cliente que procura peca do mapa tem de aguentar: chegar tarde, sumir e voltar.
local X = require("./telas")
local K, W = X.K, X.W
local rb = require("@lune/roblox")
local V3, CF = rb.Vector3, rb.CFrame
local ok, bad = 0, {}
local function is(c, m, info) if c then ok += 1 else table.insert(bad, m) print("  FALHOU: " .. m .. (info ~= nil and ("  |  " .. tostring(info)) or "")) end return c end
local function run(s) W.run(function() return false end, s) end

local here = {} -- tags da vez, para HasTag
K.onNew(function(o)
	-- WaitForChild de verdade: espera ate o limite
	rawset(o, "WaitForChild", function(_, n, limit)
		local t = W.clock
		local c = o:FindFirstChild(n)
		while not c and W.clock - t < (limit or 1e9) do K.task.wait(0.1) c = o:FindFirstChild(n) end
		return c
	end)
	-- "esta no jogo?": o de mentira nao tem a raiz
	local under = o.IsDescendantOf
	rawset(o, "IsDescendantOf", function(_, a)
		if type(a) == "table" and rawget(a, "GetService") then local at = o while at.Parent do at = at.Parent end return at.ClassName == "Workspace" or at.ClassName == "PlayerGui" end
		return under(o, a)
	end)
	rawset(o, "HasTag", function(_, t) return here[t] ~= nil and here[t][o] == true end)
end)

local function open(o)
	o.noIntro = true
	table.clear(here)
	local d = X.new(o)
	d.me = d.all[1]
	local add = d.CS.AddTag
	d.CS.AddTag = function(self, i, t) here[t] = here[t] or {} here[t][i] = true return add(self, i, t) end
	d.CS.HasTag = function(_, i, t) return here[t] ~= nil and here[t][i] == true end
	for _, p in d.all do
		if not p.GetAttributeChangedSignal then function p:GetAttributeChangedSignal(a) p.sigs[a] = p.sigs[a] or K.signal() return p.sigs[a] end end
		p.DisplayName = p.DisplayName or p.Name or "p"
	end
	d.world = d.ws:FindFirstChild("World")
	rawset(d.world, "DescendantAdded", K.signal()) rawset(d.world, "DescendantRemoving", K.signal())
	rawset(d.ws, "BulkMoveTo", function(_, ps, cfs) for i, p in ps do p.CFrame = cfs[i] p.Position = cfs[i].Position end end)
	-- so acha o chao que ja chegou
	rawset(d.ws, "Raycast", function(_, from)
		local best
		for _, p in d.world:GetDescendants() do
			if p.Name == "Floor" and math.abs(p.Position.X - from.X) < p.Size.X / 2 and math.abs(p.Position.Z - from.Z) < p.Size.Z / 2 then
				local y = p.Position.Y + p.Size.Y / 2
				if not best or y > best then best = y end
			end
		end
		return best and { Position = V3.new(from.X, best, from.Z) } or nil
	end)
	for _, p in d.world:GetDescendants() do if p.ClassName == "Part" and not p.CFrame then p.CFrame = CF.new(p.Position) p.LocalTransparencyModifier = 0 end end
	d.part = function(o2) -- { name, pos, size, tag, parent }
		local p = K.inst("Part") p.Name = o2.name or "Part" p.Position = o2.pos p.CFrame = CF.new(o2.pos) p.Size = o2.size or V3.one p.LocalTransparencyModifier = 0 p.CastShadow = true
		p.Parent = o2.parent or d.world
		if o2.tag then d.CS:AddTag(p, o2.tag) end
		d.world.DescendantAdded:Fire(p)
		return p
	end
	-- sai do aparelho / volta
	d.out = function(p)
		if not p.Parent then return end
		d.world.DescendantRemoving:Fire(p)
		p.__home = p.Parent
		for t, set in here do if set[p] then d.CS:GetInstanceRemovedSignal(t):Fire(p) end end
		p.Parent = nil
	end
	d.back = function(p, reset)
		if p.Parent then return end
		if reset then reset(p) end
		p.Parent = p.__home
		d.world.DescendantAdded:Fire(p)
		for t, set in here do if set[p] then d.CS:GetInstanceAddedSignal(t):Fire(p) end end
	end
	d.start = function(n) K.spawn(d.req(d.top.Controllers[n]).start) end
	return d
end
local function clean(d, what) is(#K.errors == 0, what .. ": sem erro", K.errors[1] and (K.errors[1].err .. "\n" .. K.errors[1].tb)) end

print("== o amigo que estava longe quando eu entrei")
do
	local d = open({ real = { "Controllers/HD2D" }, players = { { level = 3 }, { level = 3 }, { level = 3 } } })
	local bia, leo = d.all[2], d.all[3]
	for _, p in d.all do d.root(p).AssemblyLinearVelocity = V3.zero rawset(p.Character, "DescendantAdded", K.signal()) end
	local HD = d.req(d.top.Controllers.HD2D)
	-- a Bia esta do outro lado do mapa: o corpo existe, as pecas nao
	local parts = bia.Character:GetChildren()
	for _, c in parts do c.Parent = nil end
	K.spawn(HD.start)
	run(1)
	is(HD.rig(leo) ~= nil, "quem esta perto tem desenho")
	run(20)
	for _, c in parts do c.Parent = bia.Character end
	run(3)
	is(HD.rig(bia) ~= nil, "a Bia chega 20 s depois e tem o desenho dela (senao aparece o boneco do Roblox)")
	-- vai embora e volta
	for _, c in parts do c.Parent = nil end run(5) for _, c in parts do c.Parent = bia.Character end run(3)
	is(HD.rig(bia) ~= nil and HD.rig(bia).bb.Parent == parts[1], "foi e voltou: continua com desenho")
	-- renasceu longe, voltou com outro corpo
	local c2 = X.body(V3.new(0, 3, 0)) rawset(c2, "DescendantAdded", K.signal()) c2:FindFirstChild("HumanoidRootPart").AssemblyLinearVelocity = V3.zero
	local p2 = c2:GetChildren() for _, c in p2 do c.Parent = nil end
	bia.Character = c2 bia.CharacterAdded:Fire(c2) run(30)
	for _, c in p2 do c.Parent = c2 end run(3)
	is(HD.rig(bia) and HD.rig(bia).root == p2[1], "renasceu longe e so depois apareceu: desenho no corpo novo")
	clean(d, "bonecos")
end

print("== fogo, folhas, chamine e luzes")
do
	local d = open({ players = { { level = 3 } } })
	local far = V3.new(400, 5, 400)
	d.start("AmbientLife") d.start("LightMood")
	d.cam.CFrame = CF.new(V3.new(0, 10, 40), V3.new(0, 3, 12)) d.go(d.me, V3.new(0, 3, 12)) run(1)
	local br = d.part({ name = "Brasa", pos = V3.new(4, 3, 10), tag = "Brazier" }) run(0.5)
	local function flames(p) local n = 0 for _, c in p:GetChildren() do if c.Name == "PixelFlame" and not c.__dead then n += 1 end end return n end
	is(flames(br) == 1, "braseiro aceso", flames(br))
	d.out(br) run(2) d.back(br) run(0.5)
	is(flames(br) == 1, "braseiro foi e voltou: uma chama", flames(br))
	d.out(br) d.back(br) run(0.5)
	is(flames(br) == 1, "braseiro piscou: uma chama", flames(br))
	local function moving(p) local f = p:FindFirstChild("PixelFlame") if not f then return false end local q = f:GetChildren()[4] local a = {} for i = 1, 12 do a[q.Size.Y.Scale] = true run(0.1) end local n = 0 for _ in a do n += 1 end return n > 1 end
	is(moving(br), "e ela se mexe")
	-- folha na frente do jogador: fica transparente; some do aparelho e volta inteira
	local mid = (d.cam.CFrame.Position + V3.new(0, 3, 12)) / 2
	local leaf = d.part({ name = "Leaf", pos = mid, size = V3.new(6, 3, 6), tag = "Sway" }) run(4)
	is(leaf.LocalTransparencyModifier > 0.5, "folha na frente fica transparente", leaf.LocalTransparencyModifier)
	d.out(leaf) run(4) d.back(leaf)
	d.cam.CFrame = CF.new(far, far + V3.new(0, 0, -1)) run(4)
	is(leaf.LocalTransparencyModifier == 0 and (leaf.CFrame.Position - mid).Magnitude < 1e-3, "folha voltou inteira e no lugar", leaf.LocalTransparencyModifier .. " a " .. (leaf.CFrame.Position - mid).Magnitude)
	d.cam.CFrame = CF.new(V3.new(0, 10, 40), V3.new(0, 3, 12)) run(4)
	is(leaf.LocalTransparencyModifier > 0.5, "folha na frente de novo")
	d.cam.CFrame = CF.new(far, far + V3.new(0, 0, -1)) run(4)
	is(leaf.LocalTransparencyModifier == 0, "andei para longe: a folha nao fica fantasma", leaf.LocalTransparencyModifier)
	-- a casa cuja chamine demora
	local house = K.inst("Model") house.Name = "House" house.Parent = d.world d.CS:AddTag(house, "House") run(100)
	d.part({ name = "Chimney", pos = V3.new(20, 12, 20), parent = house }) run(6)
	local n = 0 for _, c in d.ws:GetChildren() do if c.Name == "ChimneySmoke" then n += 1 end end
	is(n == 1, "a chamine chegou 100 s depois e solta fumaca", n)
	-- "Menos efeitos": luz que volta acesa do servidor
	local lamps, posts = {}, {}
	for i = 1, 4 do local p = d.part({ name = "Lamp", pos = V3.new(i, 3, 0) }) local l = K.inst("PointLight") l.Enabled = true l.Shadows = true l.Parent = p lamps[i] = l posts[i] = p end
	local function set(v) d.me.account.settings.lowFx = v d.G.Data.push(d.me) run(1) end
	set(true) run(9)
	local function lit() local on, sh = 0, 0 for _, l in lamps do if l.Enabled then on += 1 end if l.Shadows then sh += 1 end end return on, sh end
	is(lit() == 2 and select(2, lit()) == 0, "metade das luzes apagada, nenhuma com sombra", table.concat({ lit() }, "/"))
	for _, p in posts do d.out(p) end run(3) for i, p in posts do d.back(p, function() lamps[i].Enabled = true lamps[i].Shadows = true end) end
	run(9)
	is(lit() == 2 and select(2, lit()) == 0, "as luzes foram, voltaram como o servidor manda e continuam apagadas", table.concat({ lit() }, "/"))
	set(false)
	is(lit() == 4 and select(2, lit()) == 4, "desligou a opcao: tudo aceso", table.concat({ lit() }, "/"))
	clean(d, "enfeites")
end

print("== a parede que sumiu da frente")
do
	local d = open({ players = { { level = 3 } } })
	rawset(d.cam, "Focus", CF.new(0, 4, 12))
	d.cam.CFrame = CF.new(V3.new(0, 14, 36), V3.new(0, 4, 12)) d.go(d.me, V3.new(0, 3, 12))
	d.start("Cutaway") run(1)
	local wall = d.part({ name = "Column", pos = V3.new(0, 8, 24), size = V3.new(6, 16, 2) }) run(1.5)
	is(wall.LocalTransparencyModifier > 0.5, "coluna na frente some", wall.LocalTransparencyModifier)
	d.out(wall) run(2)
	d.cam.CFrame = CF.new(V3.new(200, 14, 36), V3.new(200, 4, 12)) d.cam.Focus = CF.new(200, 4, 12) d.go(d.me, V3.new(200, 3, 12))
	d.back(wall) run(3)
	is(wall.LocalTransparencyModifier == 0, "a coluna volta visivel", wall.LocalTransparencyModifier)
	clean(d, "corte")
end

print("== marcas das escolhas, com o mapa chegando depois")
do
	local d = open({ real = { "Controllers/Consequences" }, players = { { level = 6 } } })
	for _, cid in { "lagoa", "vento", "ruina" } do d.me.slot.contracts[cid] = { state = "done", clues = {}, ending = "talk", doneAt = os.time(), lateShown = true } end
	d.G.Data.push(d.me)
	d.start("Consequences") run(2)
	d.cam.CFrame = CF.new(-39, 12, -90) run(1)
	d.part({ name = "Floor", pos = V3.new(-39, 1.5, -118), size = V3.new(60, 1, 60) }) run(6) -- topo em y = 2
	local low = math.huge for _, p in d.ws:FindFirstChild("Mark_ruina"):GetDescendants() do if p.ClassName == "Part" then low = math.min(low, p.CFrame.Position.Y - p.Size.Y / 2) end end
	is(math.abs(low - 2) < 0.3, "a fogueira das ruinas fica no chao que chegou depois", low)
	-- o sino quebrado do Tito chega depois do sino novo
	local bell = d.part({ name = "Bell", pos = V3.new(68, 1, 30), tag = "TitoBell" }) run(0.5)
	is(bell.LocalTransparencyModifier == 1, "sino novo na trave: o quebrado some, mesmo chegando depois")
	-- o balanco: primeiro so o assento, depois as cordas
	d.cam.CFrame = CF.new(5, 6, 140)
	local seat = d.part({ name = "Swing", pos = V3.new(5.2, 1.6, 122), size = V3.new(3, 0.3, 1.2) }) run(7)
	local ropes = {} for i, x in { 4, 6.4 } do ropes[i] = d.part({ name = "Swing", pos = V3.new(x, 7, 122), size = V3.new(0.14, 11, 0.14) }) end
	run(8)
	local function swings(p) local a, b = math.huge, -math.huge for _ = 1, 40 do local z = p.CFrame.Position.Z a = math.min(a, z) b = math.max(b, z) run(0.1) end return b - a > 0.3 end
	is(swings(seat) and swings(ropes[1]) and swings(ropes[2]), "assento e cordas balancam juntos", tostring(swings(seat)) .. " " .. tostring(swings(ropes[1])) .. " " .. tostring(swings(ropes[2])))
	-- vai embora no meio do balanco e volta: nao entorta
	for _, p in { seat, ropes[1], ropes[2] } do d.out(p) end run(3) for _, p in { seat, ropes[1], ropes[2] } do d.back(p) end run(6)
	is(swings(seat) and math.abs(ropes[1].CFrame.Position.X - 4) < 0.01, "foi e voltou: balanca igual")
	d.me.slot.contracts = {} d.G.Data.push(d.me) run(1)
	is(bell.LocalTransparencyModifier == 0 and bell.CastShadow == true, "outra aventura, sem o sino resolvido: o quebrado aparece de novo", bell.LocalTransparencyModifier)
	is(math.abs(seat.CFrame.Position.Z - 122) < 0.01 and math.abs(ropes[1].CFrame.Position.Z - 122) < 0.01, "outra aventura: volta ao lugar")
	clean(d, "marcas")
end

print("== moradores: longe, de noite e de volta")
do
	local d = open({ players = { { level = 3 } } })
	d.start("StoryController")
	local spot for _, p in d.CS:GetTagged("NpcSpot") do if p:GetAttribute("NpcId") == "tito" then spot = p end end
	local Sense = d.req(d.top.Lib.WorldSense)
	run(2)
	local function near(at) local best = math.huge for _, v in d.ws:GetDescendants() do if v.ClassName == "Part" and v.Name == "Npc_tito" then best = math.min(best, (V3.new(v.Position.X, 0, v.Position.Z) - V3.new(at.X, 0, at.Z)).Magnitude) end end return best end
	is(near(spot.Position) < 3, "tito desenhado no lugar", near(spot.Position))
	local wasPos = spot.Position
	d.out(spot) run(1)
	spot.Position = V3.new(30, 1, 40)
	d.back(spot) run(6)
	is(near(spot.Position) < 1.5, "voltou em outro lugar: o desenho esta la", near(spot.Position))
	-- a mesma pessoa, outra peca (o mapa foi montado de novo no aparelho)
	d.out(spot)
	local two = K.inst("Part") two.Name = "Npc" two.CFrame = CF.new(0, 0, 0) two.Position = V3.new(-20, 1, 30) two:SetAttribute("NpcId", "tito") two.Parent = d.world d.CS:AddTag(two, "NpcSpot") run(6)
	is(near(two.Position) < 1.5, "chegou outra peca do mesmo morador: o desenho vai para ela", near(two.Position))
	d.out(two)
	-- a seta do objetivo quando o morador nao esta no aparelho
	local R = d.req(d.RS.Shared.Logic.WorldRules)
	for _, clock in { 10, 20, 2 } do
		d.RS:SetAttribute("Clock", clock)
		local n = d.WorldCfg.Npcs.tito
		local place = R.routine(clock)
		local want = if place == "work" or place == "pos" then n.pos elseif place == "seat" or place == "fire" then n.seat else n.home
		local got = Sense.npc("tito")
		is((V3.new(got.X, 0, got.Z) - V3.new(want.X, 0, want.Z)).Magnitude < 1, ("seta as %d h aponta para onde ele esta (%s)"):format(clock, tostring(place)), got)
	end
	clean(d, "moradores")
end

print("== criatura que vai e volta nao acumula ligacoes")
do
	local d = open({ players = { { level = 3 } } })
	run(1)
	local c = d.mods.WorldSpawns.spawnNow("brasinha", V3.new(8, 0, 32), 1) run(1)
	c.part:SetAttribute("Asleep", true) run(0.5)
	for _ = 1, 10 do d.out(c.part) run(0.3) d.back(c.part) run(0.3) end
	local n = #c.part:GetAttributeChangedSignal("Asleep").list
	is(n <= 3, "ligacoes por criatura depois de 10 idas e voltas", n)
	clean(d, "criaturas")
end

print(("R2_streaming: %d conferidos, %d falhas"):format(ok, #bad))
if #bad > 0 then require("@lune/process").exit(1) end
