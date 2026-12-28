--!nocheck
-- Obra G4 (Mundo): fotografa os dez passos em cima do mapa de verdade (G3_vista). Só grava as páginas; quem tira a foto é G4_mundo_foto.sh.
-- uso: lune run G4_mundo_foto <pasta de saída> [passo]
local out, only = require("@lune/process").args[1], require("@lune/process").args[2]
local A = require("./D_apoio")
for _, x in { "Lib/PixelFlame" } do table.insert(A.Real, x) end
local d
A.K.onNew(function(o) local under = o.IsDescendantOf rawset(o, "IsDescendantOf", function(q, a) if type(a) == "table" and rawget(a, "GetService") then return d == nil or under(q, d.ws) or under(q, d.pg) end return under(q, a) end) end)
local V = require("./G3_vista")
local X, W = A.X, A.W
local V3, CF = require("@lune/roblox").Vector3, require("@lune/roblox").CFrame
local function run(s) W.run(function() return false end, s) end
local maps = {}
local shots = { -- alvo, lado de onde olha (x, y, z), o que acontece antes
	fuga = { { "1_correndo", V3.new(-24, 3, -60), V3.new(6, 16, 27), {}, 2.4 }, { "2_acende", V3.new(-26, 4, -86), V3.new(4, 11, 24), { { "touch", { i = 1, n = 1 } }, { "touch", { i = 2, n = 2 } } }, 0.3 }, { "3_filme", V3.new(-33, 7, -215), V3.new(3, 6.5, 28), { { "touch", { i = 5, n = 5 } } }, 0, 4, V3.new(-26, 3, -166) } },
	socorro = { { "1_muro", V3.new(-46, 4, -136), V3.new(4, 11, 20), {}, 3 }, { "2_perto", V3.new(-48, 5, -136), V3.new(-3, 5, 13), {}, 6 } },
	mapa = { { "1_papel", V3.new(122, 3, 28), V3.new(3, 7, 13), {}, 2 }, { "2_voa", V3.new(138, 5, 43), V3.new(3, 12, 22), { { "hop", { i = 2, from = V3.new(143, 0, 40), to = V3.new(133, 0, 47), secs = 1.6 } } }, 0.75, 1 } },
	arvore = { { "1_galho", V3.new(172, 9, 9), V3.new(4, 8, 27), {}, 3 } },
	pedras = { { "1_roda", V3.new(306, 2, 101), V3.new(-4, 19, 24), { { "show", { seq = { 1, 3, 2, 4 }, lead = 0.4, gap = 0.2 } } }, 1.15 }, { "2_raizes", V3.new(320, 4, 108), V3.new(-19, 9, 12), {}, 1 } },
	ninho = { { "1_eixo", V3.new(-100, 7, -218), V3.new(5, 8, 24), {}, 2 } },
	corrida = { { "1_argolas", V3.new(-126, 5, -223), V3.new(4, 20, 34), { { "race", { secs = 14, lead = 1, of = 3 } } }, 1.6 }, { "2_estoura", V3.new(-120, 6, -214), V3.new(-14, 9, 20), { { "race", { secs = 14, lead = 1, of = 3 } }, { "good", { i = 1, k = 1, of = 3 } } }, 0.2 } },
	vento = { { "1_rajada", V3.new(-166, 6, -238), V3.new(4, 11, 26), { { "ask", {} } }, 1.5 }, { "2_chapeu", V3.new(-181, 4, -238), V3.new(4, 9, 18), { { "hat", { i = 1, pos = V3.new(-181, 0, -238) } } }, 3 } },
	bau = { { "1_preso", V3.new(-200, 6, -244), V3.new(5, 9, 22), {}, 2 }, { "2_abre", V3.new(-200, 6, -244), V3.new(5, 9, 22), { { "done", { note = 4 } } }, 1.75, 1 } },
	melodia = { { "1_vento", V3.new(-233, 6, -251), V3.new(3, 17, 30), { { "show", { seq = { 1, 3, 2, 4, 1 }, lead = 0.4, gap = 0.3 } } }, 1.15 }, { "2_pico", V3.new(-262, 16, -258), V3.new(34, 14, 40), { { "done", { note = 1 } } }, 4.6, 1 } },
}
local base = V.map
for id, list in shots do
	if only and only ~= id then continue end
	for _, s in list do
		math.randomseed(3)
		d = A.new({ players = { { level = 12, deck = { "brasinha", "bolha", "zunido" }, past = "cacador" } }, w = 900, h = 500, touch = false })
		local me = d.me
		for _, k in { "Creatures", "Road", "Happenings", "Wanted" } do X.flags.set(k, false) end
		local St, J = d.req(d.RS.Shared.Configs.Steps), d.req(d.RS.Shared.Configs.Journey)
		local D, slot = St.ById[id], me.slot
		slot.tutorialDone, slot.steps, slot.contracts, slot.stats.bossWins, slot.lume = true, {}, {}, {}, D.chapter - 1
		for b = 1, D.chapter - 1 do slot.stats.bossWins["boss" .. b] = 1 end
		for c = 1, D.chapter do for _, x in J.Chapters[c].steps do if x.step == id then break end if x.step then slot.steps[x.step] = St.ById[x.step].total elseif x.contract then slot.contracts[x.contract] = { state = "done", clues = {}, choices = {} } end end end
		slot.steps[id] = s[6] == 4 and 4 or 0
		d.G.Data.push(me)
		local at, eye = s[2], s[2] + s[3]
		d.cam.CFrame = CF.lookAt(eye, at)
		local stand = s[7] or V3.new(at.X + s[3].X * 0.3, 3, at.Z + s[3].Z * 0.42)
		d.go(me, V3.new(stand.X, 3, stand.Z))
		me.hear("Step", { id = id, what = "start", fresh = false, n = slot.steps[id] })
		local function foe(species, p, extra)
			local q = W.Instance.new("Part") q.Name = "Creature" q.Transparency = 1 q.Size = V3.one q.Position = V3.new(p.X, 3, p.Z) q.CFrame = CF.new(q.Position)
			for k, v in { Species = species, Owner = me.UserId, Only = true, Step = id, StepExtra = extra } do q:SetAttribute(k, v) end
			q.Parent = d.ws d.CS:AddTag(q, "Creature") return q
		end
		local q = D.foe and foe(D.foe.species, D.foe.at)
		if id == "arvore" then foe("folhico", V3.new(166.5, 0, 16), 2) foe("folhico", V3.new(177.5, 0, 16), 3) end
		run(2)
		for _, m in s[4] do
			if m[1] == "done" then slot.steps[id] = D.total d.G.Data.push(me) if q then q:Destroy() end end
			m[2].id, m[2].what = id, m[1] me.hear("Step", m[2])
			if #s[4] > 1 then run(0.5) end
		end
		if s[6] == 4 then W.run(function() return d.lp:GetAttribute("Cinema") == true end, 20) run(1.05) print(d.lp:GetAttribute("Cinema")) else run(s[5]) end
		d.cam.CFrame = CF.lookAt(eye, at)
		run(0.07)
		local key = id == "fuga" and s[1] or id
		maps[key] = maps[key] or V.map(at.X, at.Z, 48)
		local function sync(o) for _, c in o:GetChildren() do if c.ClassName == "Part" and c.CFrame and c.Name ~= "HumanoidRootPart" then local p = c.CFrame.Position if p.Magnitude > 0.1 and (c.Name == "Coal" or c.Name == "Core") then c.Position = p end end sync(c) end end
		sync(d.ws:FindFirstChild("StepWorld")) -- na bancada quem mexe no CFrame não mexe na Position
		A.Tela.layout(d)
		V.save(d, out .. "/G4_" .. id .. "_" .. s[1] .. ".html", maps[key], { eye = eye, at = at })
		for _, e in A.errors(d) do print("ERRO", id, s[1], e:sub(1, 400)) end table.clear(A.K.errors)
		print("feita", id, s[1])
	end
end
