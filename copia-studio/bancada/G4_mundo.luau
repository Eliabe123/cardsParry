--!nocheck
-- Obra G4 (Mundo): os dez passos no mapa, com o StepWorld e o StepArt de verdade. Cada passo montado, reagindo a cada mensagem do contrato e
-- desmontado (no máximo 40 peças, zero sobrando), nas quatro entradas: do começo, voltando no meio, trocando de aventura, chave desligada/longe.
-- No fim, fuga e mapa andando com o StepService de verdade atrás. uso: lune run G4_mundo [passo]
local only = require("@lune/process").args[1]
local A = require("./D_apoio")
table.insert(A.Real, "Lib/PixelFlame")
local d
local X, K, W = A.X, A.K, A.W
K.onNew(function(o) -- "está dentro do jogo?": na bancada o jogo é uma mesa à parte
	local under = o.IsDescendantOf
	rawset(o, "IsDescendantOf", function(q, a) if type(a) == "table" and rawget(a, "GetService") then return d ~= nil and under(q, d.ws) or under(q, d and d.pg) end return under(q, a) end)
end)
local roblox = require("@lune/roblox")
local V3, CF = roblox.Vector3, roblox.CFrame
local ok, bad = 0, 0
local function check(name, cond, info) if cond then ok += 1 else bad += 1 print("FALHOU  " .. name .. (if info ~= nil then "  |  " .. tostring(info) else "")) end end
local function run(s) W.run(function() return false end, s) end
local function until_(fn, secs) local t = 0 while t < secs do if fn() then return true end run(0.1) t += 0.1 end return fn() end

local me, St, SW, R, Art, J, Marks, sfx, said, most
local function erros(where) for _, e in A.errors(d) do bad += 1 print("ERRO  " .. where .. "  " .. e:sub(1, 700)) end table.clear(K.errors) table.clear(d.warns) end
local function each(o, fn) for _, c in o:GetChildren() do fn(c) each(c, fn) end end
local function parts(o) local n = 0 each(o, function(c) if c.ClassName == "Part" then n += 1 end end) return n end
local function root() return d.ws:FindFirstChild("StepWorld") end
local function scene() return parts(root().Scene) end
local function keep() return parts(root().Keep) end
local function count() local n = scene() + keep() if n > most then most = n end return n end
local function peek() return SW.peek() end
local function view() return peek().view end
local function played(name, from) local n = 0 for i = from or 1, #sfx do if sfx[i].n == name then n += 1 end end return n end
local function tones(from) local l = {} for i = from or 1, #sfx do if sfx[i].n == "note" then table.insert(l, math.floor(12 * math.log(sfx[i].p * 919 / 440, 2) + 69.5)) end end return l end
-- toda fala que passou num balão, na ordem
local function heard(t) return t ~= nil and said[t.pt] ~= nil end
local function go(pos) d.go(me, V3.new(pos.X, 3, pos.Z)) end
local function hear(id, what, m) m = m or {} m.id, m.what = id, what me.hear("Step", m) end
local function setup(at, n)
	local s = me.slot
	s.tutorialDone, s.trainer.past = true, "cacador"
	s.steps, s.contracts, s.stats.bossWins = {}, {}, {}
	local ch = St.ById[at].chapter
	s.lume = ch - 1
	for b = 1, ch - 1 do s.stats.bossWins["boss" .. b] = 1 end
	for c = 1, ch do for _, x in J.Chapters[c].steps do
		if x.step == at then break end
		if x.step then s.steps[x.step] = St.ById[x.step].total elseif x.contract then s.contracts[x.contract] = { state = "done", clues = {}, choices = {} } end
	end end
	s.steps[at] = n or 0
	d.G.Data.push(me)
end
-- as criaturas do passo, como o servidor as põe
local foes = {}
local function foe(id)
	local function one(species, at, extra)
		local p = d.W.Instance.new("Part")
		p.Name = "Creature" p.Position = V3.new(at.X, 3, at.Z) p.CFrame = CF.new(p.Position)
		p:SetAttribute("Species", species) p:SetAttribute("Owner", me.UserId) p:SetAttribute("Only", true) p:SetAttribute("Step", id)
		if extra then p:SetAttribute("StepExtra", extra) end
		p.Parent = d.ws d.CS:AddTag(p, "Creature")
		table.insert(foes, p)
	end
	local f = St.ById[id].foe
	if not f then return end
	one(f.species, f.at)
	for i, c in f.crowd or {} do one(c.species or f.species, typeof(c) == "Vector3" and c or c.at or f.at, i + 1) end
end
local function unfoe() for _, p in foes do p:Destroy() end foes = {} end
local function device(o)
	o = o or {}
	math.randomseed(7)
	d = A.new({ players = { { level = 12, deck = { "brasinha", "bolha", "zunido" }, past = "cacador" } }, w = 1280, h = 720, touch = false, plugins = o.plugins })
	d.W = d.W or W
	X.flags.set("Creatures", false)
	for _, k in { "Road", "Happenings", "Wanted" } do X.flags.set(k, false) end
	me = d.me
	me.Character:FindFirstChildOfClass("Humanoid").WalkSpeed = 16
	St, R = d.req(d.RS.Shared.Configs.Steps), d.req(d.RS.Shared.Logic.StepRules)
	J, Art = d.req(d.RS.Shared.Configs.Journey), d.req(d.top.Lib.StepArt)
	SW, Marks = d.mod.StepWorld, d.req(d.top.Controllers.Landmarks)
	sfx, said, most = {}, {}, 0
	local S = d.req(d.top.Lib.Sfx)
	local old = S.play
	S.play = function(n, j, v, p) table.insert(sfx, { n = n, v = v or 1, p = p or 1, t = W.clock }) return old(n, j, v, p) end
	local B = d.req(d.top.Lib.Balloon)
	local say = B.say
	B.say = function(part, text, q) said[text] = (said[text] or 0) + 1 table.insert(said, { text = text, part = part, t = W.clock }) return say(part, text, q) end
	foes = {}
	d.G.Data.push(me)
	run(0.6)
end
local FAR = V3.new(0, 3, 320)
local function near(id) local p = St.ById[id].places[1] return V3.new(p.X + 9, 3, p.Z + 14) end
-- tira a pessoa de perto e confere que nada da cena ficou
local function gone(id, why)
	run(1.2)
	check(id .. ": " .. why .. ": nada da cena sobra", scene() == 0 and view() == nil, scene())
	check(id .. ": " .. why .. ": nenhum movimento esquecido", (function() for _, a in peek().anims do if a.own ~= nil then return false end end return true end)())
	local P = d.mod.PavioController
	check(id .. ": " .. why .. ": o Pavio volta a ser dele", P.lead == nil)
	local n = 0 for _ in d.mod.WorldController.raise do n += 1 end
	check(id .. ": " .. why .. ": ninguém fica no alto", n == 0)
end

-- ===== as mensagens de cada passo. Devolve quando a festa do fim já foi pedida =====
local PLAY = {}
local function done(id, m)
	unfoe()
	me.slot.steps[id] = St.ById[id].total
	d.G.Data.push(me)
	m = m or {} m.xp, m.level, m.note = 10, 9, St.ById[id].note
	hear(id, "done", m)
end
function PLAY.fuga()
	local P = St.ById.fuga.places
	check("fuga: cinco tochas, apagadas", #peek().torches == 5 and not Art.lit(peek().torches[1]))
	check("fuga: o Pavio corre na frente", d.mod.PavioController.lead ~= nil)
	local worst = 0
	for i, p in P do
		for _ = 1, 24 do
			local at = d.root(me).CFrame.Position
			local w = V3.new(p.X - at.X, 0, p.Z - at.Z)
			if w.Magnitude > 5 then go(at + w.Unit * math.min(3, w.Magnitude)) end
			run(0.15)
			local pos = d.mod.PavioController.where()
			if pos then worst = math.max(worst, (V3.new(pos.X, 0, pos.Z) - V3.new(at.X, 0, at.Z)).Magnitude) end
			count()
		end
		local mark = #sfx + 1
		me.slot.steps.fuga = i d.G.Data.push(me)
		hear("fuga", "touch", { i = i, n = i, total = 5 })
		run(0.7)
		check("fuga: a tocha " .. i .. " acende", Art.lit(peek().torches[i]) and (i == 5 or not Art.lit(peek().torches[i + 1])))
		check("fuga: e canta a sua nota", table.find(tones(mark), Art.Rise[i]) ~= nil, table.concat(tones(mark), " "))
		if i == 5 then
			check("fuga: a câmera sobe até a clareira", until_(function() return d.lp:GetAttribute("Cinema") == true end, 3))
			local n = #sfx + 1
			run(1.4) count()
			check("fuga: o Forjão de costas está lá", root().Scene:FindFirstChild("Step_fuga") ~= nil and root().Scene.Step_fuga:FindFirstChild("StepFilm") ~= nil)
			check("fuga: a câmera é da cena", d.cam.CameraType == K.Enum.CameraType.Scriptable, tostring(d.cam.CameraType))
			check("fuga: ele martela", until_(function() return played("anvil", n) >= 1 end, 1))
			check("fuga: a cena dura só isto e devolve a câmera", until_(function() return d.lp:GetAttribute("Cinema") == nil end, 2.6) and d.cam.CameraType == K.Enum.CameraType.Custom, tostring(d.cam.CameraType))
			hear("fuga", "done", { xp = 60 })
		else run(2.5) check("fuga: ele fala na tocha " .. i, until_(function() return heard(St.ById.fuga.say.touch[i]) end, 9)) end
	end
	check("fuga: nunca mais de 32 passos à frente", worst < 32, worst)
	check("fuga: a fala do que ela viu", until_(function() return heard(St.ById.fuga.say.touch[5]) end, 9))
end
function PLAY.socorro()
	local v = view()
	check("socorro: a Dona Cida está no muro", #v.actors == 1 and v.actors[1].part.Position.Y > 5, v.actors[1] and v.actors[1].part.Position)
	local a, b = math.huge, -math.huge
	for _ = 1, 60 do run(0.1) local x = v.actors[1].part.Position.X a, b = math.min(a, x), math.max(b, x) end
	check("socorro: anda de lá para cá sem sair de cima", b - a > 1.5 and a > -50.3 and b < -45.5, a .. " " .. b)
	check("socorro: chama de longe", heard(St.ById.socorro.say.start[1]))
	hear("socorro", "lost", { how = "Defeat", tired = 1 })
	check("socorro: consola quem perdeu", until_(function() return heard(St.ById.socorro.say.lost[1]) end, 12))
	me:SetAttribute("InBattle", true) d.lp:SetAttribute("InBattle", true) run(2)
	done("socorro") run(3)
	check("socorro: espera a luta sair da tela", v.actors[1].part.Position.Y > 5)
	me:SetAttribute("InBattle", nil) d.lp:SetAttribute("InBattle", nil) run(1.6)
	check("socorro: salta para o chão", v.actors[1].part.Position.Y < 4, v.actors[1].part.Position)
	check("socorro: agradece", until_(function() for _, l in St.ById.socorro.say.done do if not heard(l) then return false end end return true end, 25))
end
function PLAY.mapa()
	local D = St.ById.mapa
	for i = 1, D.total do
		check("mapa: papel " .. i .. " no lugar", view().spot ~= nil and (view().spot - D.places[i]).Magnitude < 1, view().spot)
		if D.hops[i] then
			local mark = #sfx + 1
			hear("mapa", "hop", { i = i, from = D.places[i], to = D.hops[i], secs = 1.6 })
			run(0.8) count()
			local p = root().Scene.Step_mapa:FindFirstChild("StepPaper")
			check("mapa: o papel sobe no vento", p ~= nil and p:GetChildren()[1].CFrame.Position.Y > 5, p and p:GetChildren()[1].CFrame.Position)
			run(2.2)
			local q = p:GetChildren()[1].CFrame.Position
			check("mapa: e pousa no lugar novo", (V3.new(q.X, 0, q.Z) - V3.new(D.hops[i].X, 0, D.hops[i].Z)).Magnitude < 1 and q.Y < 4, q)
			check("mapa: o vento assobia", #tones(mark) >= 4)
		end
		me.slot.steps.mapa = i d.G.Data.push(me)
		hear("mapa", "touch", { i = i, n = i, total = D.total })
		if i < D.total then
			run(3)
			check("mapa: a fala do rabisco " .. i, until_(function() return heard(D.say.touch[i]) end, 9))
			local n = 0 each(root().Scene, function(c) if c.Name == "StepPaper" then n += 1 end end)
			check("mapa: um papel de cada vez", n == 1, n)
		end
	end
	hear("mapa", "done", { xp = 1 })
	check("mapa: a última fala", until_(function() return heard(D.say.touch[D.total]) end, 12))
end
function PLAY.arvore()
	local v = view()
	run(3)
	check("arvore: o Nilo no galho", #v.actors == 1 and v.actors[1].part.Position.Y > 12)
	check("arvore: dá palpite", #said >= 1)
	hear("arvore", "lost", { how = "Defeat" })
	check("arvore: fala de quem perdeu", until_(function() return heard(St.ById.arvore.say.lost[1]) end, 12))
	done("arvore") run(2.8)
	check("arvore: escorregou até o chão", v.actors[1].part.Position.Y < 4, v.actors[1].part.Position)
	check("arvore: foi de propósito", until_(function() return heard(St.ById.arvore.say.done[1]) end, 12))
end
local function tune(id, rounds)
	local D = St.ById[id]
	for r, seq in rounds do
		local mark = #sfx + 1
		hear(id, "show", { round = r, seq = seq, lead = 0.8, gap = 0.55, why = "new" })
		for k, i in seq do
			run(if k == 1 then 0.9 else 0.55)
			local on = 0 for j = 1, 4 do on += 0 end
			check(id .. ": a pedra " .. i .. " toca na hora dela", tones(mark)[k] == Art.Stones[i].midi, table.concat(tones(mark), " "))
		end
		count()
		hear(id, "play", { round = r, of = #seq })
		hear(id, "bad", { i = seq[1] % 4 + 1, misses = 1 }) run(1.4) count()
		hear(id, "show", { round = r, seq = seq, lead = 0.8, gap = 0.55, why = "again" }) run(0.8 + #seq * 0.55 + 0.4)
		hear(id, "play", { round = r, of = #seq })
		for k, i in seq do
			mark = #sfx + 1
			hear(id, "good", { i = i, k = k, of = #seq }) run(0.5) count()
			check(id .. ": pisou certo, a nota sai", tones(mark)[1] == Art.Stones[i].midi)
		end
		if id == "pedras" and r < #rounds then me.slot.steps[id] = r d.G.Data.push(me) hear(id, "touch", { i = r, n = r, total = D.total }) end
		run(2)
	end
	check(id .. ": a pedra errada suspira", until_(function() return heard(D.say.bad[1]) end, 12))
	hear(id, "off", { why = "far" }) run(0.3)
end
function PLAY.pedras()
	check("pedras: raízes na toca", #peek().roots == 6 and peek().roots[1].open == 0)
	tune("pedras", { { 1, 3, 2 }, { 4, 2, 1, 3 }, { 2, 1, 4, 3 } })
	local r = peek().roots[1]
	done("pedras") run(1.9)
	check("pedras: desenrolam uma por uma", r.open > 0.5 and peek().roots[6].open < 0.5, r.open)
	run(3) count()
	check("pedras: a toca responde", until_(function() return heard(St.ById.pedras.say.done[1]) end, 12))
end
function PLAY.melodia()
	tune("melodia", { table.move(St.Melody, 1, 3, 1, {}), St.Melody })
	local mark = #sfx + 1
	done("melodia") run(6)
	local t = tones(mark)
	local low = {} for _, m in t do if m < 70 and m > 58 then table.insert(low, m) end end
	check("melodia: o pico devolve as cinco notas, mais graves", table.concat(low, " "):find("60 67 64 62 60") ~= nil, table.concat(low, " "))
	check("melodia: gira", Marks.vanes[5] == "free")
	check("melodia: a última fala", until_(function() return heard(St.ById.melodia.say.done[1]) end, 12))
end
function PLAY.ninho()
	check("ninho: o Pavio apresenta", until_(function() return heard(St.ById.ninho.say.start[1]) end, 12))
	hear("ninho", "lost", { how = "Escaped" })
	check("ninho: perdeu", until_(function() return heard(St.ById.ninho.say.lost[1]) end, 12))
	check("ninho: quebrado", Marks.vanes[1] == "still")
	done("ninho") run(1) check("ninho: o Zunido aparece para se mudar", view() ~= nil and #view().actors == 1) run(1.5) count()
	check("ninho: gira para sempre", Marks.vanes[1] == "free")
	check("ninho: fala do fim", until_(function() return heard(St.ById.ninho.say.done[1]) end, 12))
end
function PLAY.corrida()
	hear("corrida", "race", { secs = 14, lead = 1, of = 3, tries = 0 }) run(1.5) count()
	hear("corrida", "good", { i = 1, k = 1, of = 3 }) run(0.3) count()
	hear("corrida", "late", { tries = 1, secs = 16 }) run(1.6)
	check("corrida: o vento espera", until_(function() return heard(St.ById.corrida.say.late[1]) end, 12))
	hear("corrida", "race", { secs = 16, lead = 1, of = 3, tries = 1 }) run(1.2)
	for i = 1, 3 do hear("corrida", "good", { i = i, k = i, of = 3 }) run(0.4) count() end
	local mark = #sfx + 1
	done("corrida") run(2)
	check("corrida: gira e canta", Marks.vanes[2] == "free" and table.find(tones(mark), Art.Stones[St.Melody[2]].midi) ~= nil)
	check("corrida: fala do fim", until_(function() return heard(St.ById.corrida.say.done[1]) end, 12))
end
function PLAY.vento()
	local D = St.ById.vento
	hear("vento", "ask", {}) run(2) count()
	hear("vento", "roll", { i = 1, roll = 3, need = 12, ok = false, bonus = 0, secs = 3.2 }) run(3.4)
	hear("vento", "hat", { i = 1, pos = D.hat })
	run(2.4) count()
	local h = nil each(root().Scene, function(c) if c.Name == "StepHat" then h = c end end)
	check("vento: o chapéu de vento voa até o lugar", h ~= nil and (V3.new(h.Position.X, 0, h.Position.Z) - V3.new(D.hat.X, 0, D.hat.Z)).Magnitude < 2, h and h.Position)
	check("vento: conversa do chapéu", until_(function() return heard(D.say.hat[1]) and heard(D.say.hat[2]) and heard(D.say.hat[3]) end, 25))
	check("vento: a pergunta é da janela; nenhum balão a repete depois da resposta", not heard(D.say.ask[1]))
	done("vento", { how = "hat" }) run(2)
	check("vento: gira", Marks.vanes[3] == "free")
	check("vento: fala de quem pegou", until_(function() return heard(D.say.got[1]) end, 12))
end
function PLAY.bau()
	check("bau: fechado, no lugar", peek().chest ~= nil and not peek().chest.open)
	local up = 0 for _, y in d.mod.WorldController.raise do up = y end
	check("bau: a criatura está em cima da tampa", up > 1.5, up)
	hear("bau", "lost", { how = "Defeat" })
	check("bau: perdeu", until_(function() return heard(St.ById.bau.say.lost[1]) end, 12))
	done("bau") run(1.6) count()
	check("bau: abre", peek().chest and peek().chest.open)
	run(1.2) check("bau: gira", Marks.vanes[4] == "free")
	check("bau: fala do fim", until_(function() return heard(St.ById.bau.say.done[1]) end, 12))
end

device()
for _, id in St.Order do
	if only and only ~= id then continue end
	local D = St.ById[id]
	-- 1. do começo ao fim
	go(FAR) setup(id) run(0.8)
	table.clear(said) most = 0
	go(near(id))
	hear(id, "start", { fresh = true, n = 0, total = D.total })
	foe(id) run(1)
	check(id .. ": a cena monta", view() ~= nil and view().id == id and scene() > 0)
	if view() and view().id == id then
		count()
		-- a chaminha: de longe sim, no lugar não
		local place = R.place(id, 0) or D.places[1]
		if id ~= "fuga" then
			go(V3.new(place.X + 40, 3, place.Z + 30)) run(0.8) check(id .. ": a chaminha marca o lugar de longe", view() ~= nil and view().flame.Enabled == true)
			go(place) run(0.8) check(id .. ": e some quando ela chega", view() ~= nil and view().flame.Enabled == false)
		end
		go(near(id)) run(0.5)
		each(root(), function(c) if c.ClassName == "Part" and (c.CanCollide ~= false or c.CanTouch ~= false or c.CanQuery ~= false or c.Anchored ~= true) then check(id .. ": " .. c.Name .. " não atrapalha ninguém", false) end end)
		PLAY[id]()
		check(id .. ": até 44 peças", most <= 44, most) -- 40 + as 4 das pegadas da roda
		check(id .. ": a cena do fim acaba sozinha", until_(function() return view() == nil or view().id ~= id end, 20))
		go(FAR) gone(id, "acabou")
	end
	erros(id .. " inteiro")
	-- 2. voltando no meio: sem a festa do começo, e o que já foi feito está feito
	local mid = math.max(0, D.total - 1)
	setup(id, mid) table.clear(said) go(near(id)) run(0.3)
	hear(id, "start", { fresh = false, n = mid, total = D.total }) foe(id) run(3)
	check(id .. ": volta no meio", view() ~= nil and view().id == id and view().n == mid)
	if id == "fuga" then
		local lit = 0 for _, k in peek().torches do if Art.lit(k) then lit += 1 end end
		check("fuga: quatro tochas já acesas", lit == 4, lit) check("fuga: sem o susto do começo", not heard(D.say.start[1]))
	end
	check(id .. ": até 40 peças no meio", scene() + keep() <= 40, scene() + keep())
	-- 3. longe e perto de novo
	unfoe() go(FAR) if id ~= "fuga" then gone(id, "foi longe") check(id .. ": longe, nem o que fica pesa", keep() == 0, keep()) go(near(id)) run(1.2) check(id .. ": voltou, monta de novo", view() ~= nil and view().id == id) end
	-- 4. trocou de aventura
	go(near(id)) run(1)
	do
		local acc = me.account
		local old, key = me.slot, nil
		for k, s in acc.slots do if s == old then key = k end end
		local other = d.G.Schema.newSlot("outra", "Outra", 0)
		other.tutorialDone = false
		acc.slots.outra = other me.slot = other d.G.Data.push(me) run(1)
		gone(id, "outra aventura") check(id .. ": outra aventura: nada do que era da primeira", keep() == 0 and next(Marks.vanes) == nil, keep())
		me.slot = old acc.slots.outra = nil if key then acc.slots[key] = old end d.G.Data.push(me) run(1.5)
		check(id .. ": de volta à primeira", view() ~= nil and view().id == id)
	end
	-- 5. chave desligada
	X.flags.set("Steps", false) run(0.6) gone(id, "chave desligada") check(id .. ": chave desligada: o mapa de sempre", keep() == 0 and next(Marks.vanes) == nil, keep())
	X.flags.set("Steps", true) run(1) check(id .. ": chave ligada de novo", view() ~= nil and view().id == id)
	-- 6. o que ficou pronto continua pronto, sem festa
	setup(id, D.total) go(FAR) run(4) local mark = #sfx + 1 go(near(id)) run(2.5)
	if id == "fuga" then check("fuga: as cinco acesas para sempre", (function() for _, k in peek().torches do if not Art.lit(k) then return false end end return #peek().torches == 5 end)()) end
	if D.vane then
		check(id .. ": o catavento já gira", Marks.vanes[D.vane] == "free")
		local h = d.WorldCfg.Marks["vane" .. D.vane].pos
		go(FAR) run(1) mark = #sfx + 1 go(h + V3.new(3, 0, 5)) run(1)
		check(id .. ": e canta para quem passa", table.find(tones(mark), Art.Stones[St.Melody[D.vane]].midi) ~= nil, table.concat(tones(mark), " "))
	end
	if id == "bau" then check("bau: o baú fica aberto", peek().chest and peek().chest.open) end
	if id == "pedras" then check("pedras: sem raiz", #peek().roots == 0) end
	go(FAR) unfoe() erros(id .. " nas outras entradas")
end

-- ===== revisão: um passo emendado no outro, chão que ainda não chegou, conversa na frente =====
if not only or only == "rev" then
	table.clear(said) table.clear(foes)
	local function start(id, n) setup(id, n) hear(id, "start", { fresh = false, n = n or 0, total = St.ById[id].total }) end
	-- a festa do ninho ainda na tela, e ela já está na largada
	go(FAR) run(1.5) start("ninho") go(near("ninho")) run(1)
	done("ninho") run(3.5)
	check("rev: a festa do ninho ainda está na tela", view() ~= nil and view().id == "ninho" and view().closing)
	hear("corrida", "start", { fresh = true, n = 0, total = 1 }) go(St.ById.corrida.places[1]) run(0.3)
	hear("corrida", "race", { secs = 14, lead = 1, of = 3, tries = 0 }) run(0.6)
	check("rev: a corrida começou, as argolas estão lá", view() ~= nil and view().id == "corrida", view() and view().id)
	run(1.5) check("rev: e a cena fica", view() ~= nil and view().id == "corrida" and scene() > 0)
	check("rev: o catavento do ninho girou mesmo assim", Marks.vanes[1] == "free")
	erros("rev ninho e corrida")
	-- acabou o tempo, e ela recomeça antes de o vento juntar as argolas
	local function lit() local n = 0 for _, p in view().folder:GetDescendants() do if p.ClassName == "Part" and p.Transparency == 0 then n += 1 end end return n end
	run(1) local hot = lit()
	hear("corrida", "late", { tries = 1, secs = 16 }) run(0.4)
	hear("corrida", "race", { secs = 16, lead = 1, of = 3, tries = 1 }) run(1.5)
	check("rev: a corrida nova não é apagada pela velha", lit() >= hot * 0.5 and hot > 0, lit() .. " de " .. hot)
	hear("corrida", "off", { why = "far" })
	-- o Pavio está no meio de uma frase dele: a fala do passo espera ele terminar
	until_(function() return d.mod.PavioController.mouth() ~= nil end, 5) run(12) table.clear(said)
	local mouth = d.mod.PavioController.mouth()
	d.req(d.top.Lib.Balloon).say(mouth, "Uma frase comum do Pavio.") run(0.3)
	hear("corrida", "late", { tries = 2, secs = 18 }) run(0.8)
	check("rev: ninguém corta a frase do Pavio no meio", mouth ~= nil and #said == 1, #said)
	check("rev: e depois vem a do passo", until_(function() return heard(St.ById.corrida.say.late[1]) end, 6))
	-- o papel fugiu, ela deu uma volta longe e voltou
	go(FAR) run(1.5) start("mapa", 1) go(near("mapa")) run(1)
	hear("mapa", "hop", { i = 2, from = St.ById.mapa.places[2], to = St.ById.mapa.hops[2], secs = 1.6 }) run(3)
	go(FAR) run(1.5) check("rev: longe, a cena sai", view() == nil)
	go(near("mapa")) run(1)
	local v = view()
	check("rev: o papel está onde pousou, não onde estava antes", v and v.hopped and v.spot and (v.spot - St.ById.mapa.hops[2]).Magnitude < 0.1, v and v.spot)
	hear("mapa", "touch", { i = 2, n = 2, total = 5 }) me.slot.steps.mapa = 2 d.G.Data.push(me) run(2)
	check("rev: e o próximo papel não nasce fugido", view() and not view().hopped and (view().spot - St.ById.mapa.places[3]).Magnitude < 0.1, view() and view().spot)
	-- cada fuga do papel tem a sua fala
	for k, i in { 2, 4, 5 } do
		go(FAR) run(1.5) table.clear(said) start("mapa", i - 1) run(1.2) go(V3.new(St.ById.mapa.places[i].X + 9, 3, St.ById.mapa.places[i].Z + 14)) run(1)
		hear("mapa", "hop", { i = i, from = St.ById.mapa.places[i], to = St.ById.mapa.hops[i], secs = 1.6 })
		check("de novo: a fuga " .. k .. " tem a sua fala", until_(function() return heard(St.ById.mapa.say.hop[k]) end, 12), view() and view().id .. view().n .. " " .. #said .. " " .. tostring(said[1] and said[1].text))
	end
	-- parada no começo e nada começou: um botão recomeça, sem sair e voltar
	local function again_() local v_ = view() local p = v_ and v_.folder:FindFirstChild("StepAgain", true) return p and p:FindFirstChild("Again") end
	local function pressed(id) local n = 0 for _, e in d.log do if e.kind == "fire" and e[1] == "StepAct" and e[2].what == "go" and e[2].id == id then n += 1 end end return n end
	for _, c in {
		{ "corrida", "Correr", "De novo!", { "race", { secs = 14, lead = 1, of = 3, tries = 0 } }, { "late", { tries = 1, secs = 16 } } },
		{ "vento", "Falar com o vento", "Falar com o vento", { "ask", {} }, { "off", { why = "close" } } },
		{ "pedras", "Ouvir", "Ouvir", { "show", { round = 1, seq = { 1, 3, 2 }, lead = 0.8, gap = 0.55, why = "new" } }, { "off", { why = "busy" } } },
	} do
		local id, first, second, begin, stop_ = c[1], c[2], c[3], c[4], c[5]
		go(FAR) run(1.5) start(id) go(near(id)) run(3)
		check("de novo: " .. id .. ": longe do começo, sem botão", view() ~= nil and again_() == nil)
		go(St.ById[id].places[1]) run(0.6)
		check("de novo: " .. id .. ": acabou de chegar, ainda sem botão", again_() == nil)
		run(1.4) check("de novo: " .. id .. ": esperou parada, o botão aparece", again_() ~= nil and again_():GetAttribute("Pt") == first, again_() and again_():GetAttribute("Pt"))
		hear(id, begin[1], begin[2]) run(0.5) check("de novo: " .. id .. ": começou, o botão sai", again_() == nil)
		run(2) check("de novo: " .. id .. ": e não volta no meio", again_() == nil)
		hear(id, stop_[1], stop_[2]) run(2) check("de novo: " .. id .. ": parou, o botão volta", again_() ~= nil and again_():GetAttribute("Pt") == second, again_() and again_():GetAttribute("Pt"))
		local n = pressed(id)
		if again_() then again_().Triggered:Fire(d.lp) run(0.2) end
		check("de novo: " .. id .. ": apertar pede ao servidor", pressed(id) == n + 1, pressed(id) - n)
		d.lp:SetAttribute("Dialog", true) run(0.5) check("de novo: " .. id .. ": conversa aberta, sem botão", again_() == nil) d.lp:SetAttribute("Dialog", nil)
		if id == "pedras" then
			run(0.5) local feet = view().folder:FindFirstChild("StepFeet", true) local p1 for _, c_ in feet:GetChildren() do if c_:IsA("BasePart") then p1 = c_ break end end local a = p1.Transparency run(0.4)
			check("de novo: as pegadas pulsam no meio da roda", p1.Transparency ~= a and p1.Transparency < 0.7, p1.Transparency)
			hear(id, "show", { round = 1, seq = { 1, 3, 2 }, lead = 0.8, gap = 0.55, why = "new" }) run(0.3) check("de novo: valendo, elas somem", p1.Transparency == 1, p1.Transparency)
		end
	end
	erros("de novo")
	-- a luta do passo acabou bem: a festa espera o painel da vitória fechar e a Lembrança da luta ser escolhida. A arena fica longe do lugar do passo
	device()
	local three = table.move(d.req(d.RS.Shared.Configs.Keepsakes).Order, 1, 3, 1, {})
	for _, c in { { "socorro", nil, true }, { "arvore", nil, false }, { "bau", 4, true } } do
		local id, vane, both = c[1], c[2], c[3]
		go(FAR) run(1.5) table.clear(said) start(id) run(1) go(near(id)) run(2) table.clear(said)
		local v0 = view()
		d.lp:SetAttribute("Arena", true) go(V3.new(2400, 3, 2400)) run(3)
		check("festa: " .. id .. ": na arena, a cena continua montada", view() == v0 and v0 ~= nil and v0.alive)
		done(id) run(6)
		check("festa: " .. id .. ": atrás do painel ela não começa", view() == v0 and not v0.closing and not heard(St.ById[id].say.done[1]))
		check("festa: " .. id .. ": quem segura a tela já sabe dela", d.lp:GetAttribute("StepParty") == true)
		if vane then check("festa: o catavento e o baú ainda esperam", Marks.vanes[vane] ~= "free" and peek().chest ~= nil and not peek().chest.open, Marks.vanes[vane]) end
		-- both: a luta também deu uma, e a do passo ficou devendo. Senão, a que está na mesa já é a do passo
		me.slot.flags["step_gift_" .. id] = if both then true else nil
		me.slot.keep.offer = table.clone(three) d.G.Data.push(me)
		-- nesta bancada não há StepView, que segura a janela da Lembrança do passo: o prazo dele vai aqui
		local function hold() d.lp:SetAttribute("HapEnd", d.W.clock + 60) end
		if not both then hold() end
		go(near(id)) d.lp:SetAttribute("Arena", nil) run(2.5)
		if both then
			check("festa: " .. id .. ": com a Lembrança da luta por escolher, espera", view() == v0 and not v0.closing)
			hold() me.slot.flags["step_gift_" .. id] = nil d.G.Data.push(me) d.lp:SetAttribute("Dialog", nil) run(1.4)
		end
		check("festa: " .. id .. ": a do passo não segura a festa", view() ~= nil and view().closing, view() and view().id)
		check("festa: " .. id .. ": e a fala sai", until_(function() return heard(St.ById[id].say.done[1]) end, 12))
		if vane then check("festa: o catavento gira e o baú abre", until_(function() return Marks.vanes[vane] == "free" and peek().chest.open end, 8), Marks.vanes[vane]) end
		check("festa: " .. id .. ": durante ela, a escolha espera", d.lp:GetAttribute("StepParty") == true)
		check("festa: " .. id .. ": acabou, solta", until_(function() return d.lp:GetAttribute("StepParty") == nil end, 14))
		me.slot.keep.offer = {} d.G.Data.push(me) run(1) d.lp:SetAttribute("HapEnd", nil) run(5)
	end
	erros("festa")
	-- o começo do passo chega com a conversa do contrato aberta
	go(FAR) run(1.5) setup("fuga") go(V3.new(-14, 3, -20)) d.lp:SetAttribute("Dialog", true)
	hear("fuga", "start", { fresh = true, n = 0, total = 5 }) run(3)
	check("rev: o susto do Pavio espera a conversa fechar", view() == nil)
	d.lp:SetAttribute("Dialog", nil) run(0.5)
	check("rev: fechou, ele dispara", until_(function() return view() ~= nil and view().id == "fuga" end, 6))
	check("rev: e fala", until_(function() return heard(St.ById.fuga.say.start[1]) end, 6))
	-- o pedaço do mapa ainda não chegou: só o chão grande, a 0,45
	local near_, old = false, rawget(d.ws, "Raycast")
	rawset(d.ws, "Raycast", function(_, from) return { Position = V3.new(from.X, if near_ then 0.66 else 0.45, from.Z) } end)
	go(FAR) run(1.5) start("socorro") run(2.5) go(V3.new(-48, 3, -30)) run(1)
	check("rev: a Dona Cida nunca afunda no muro", view() and view().actors[1].part.Position.Y > 6, view() and view().actors[1].part.Position.Y)
	go(FAR) run(1.5) start("pedras") run(2.5) go(St.ById.pedras.places[1] + V3.new(0, 0, -110)) run(1)
	check("rev: de longe a cena já está montada", view() ~= nil and view().id == "pedras")
	near_ = true go(St.ById.pedras.places[1] + V3.new(0, 0, -30)) run(0.8)
	local y = 0 each(view().folder, function(c) if c.ClassName == "Part" and c.Parent.Name == "StepTile1" then y = math.max(y, c.CFrame.Position.Y) end end)
	check("rev: chegou o chão da toca, as pedras sobem com ele", y > 0.75, y)
	v = view() run(2) check("rev: e só monta de novo uma vez", view() == v)
	rawset(d.ws, "Raycast", old)
	-- as duas que esperam a vez não oferecem luta
	go(FAR) run(1.5) start("arvore") run(2.5) go(near("arvore")) foe("arvore")
	for _, p in foes do local pp = d.W.Instance.new("ProximityPrompt") pp.Enabled = p:GetAttribute("StepExtra") == nil pp.Parent = p end
	run(1.5)
	local on = {} for i, p in foes do on[i] = tostring(p:FindFirstChildOfClass("ProximityPrompt").Enabled) end
	check("rev: só a da frente tem botão de luta", table.concat(on, " ") == "true false false", table.concat(on, " "))
	unfoe() go(FAR) run(1) erros("rev")
end

-- ===== "menos efeitos" e a conta das quatro notas =====
if not only then
	check("quatro pedras, quatro formas, quatro cores, quatro notas", (function()
		local a, b, c = {}, {}, {} for _, s in Art.Stones do a[s.shape], b[tostring(s.color)], c[s.midi] = true, true, true end
		local n = 0 for _, t in { a, b, c } do for _ in t do n += 1 end end return #Art.Stones == 4 and n == 12
	end)())
	-- ===== fuga e mapa com o servidor de verdade: ela só anda =====
	device({ plugins = { "StepService" } })
	setup("fuga") go(V3.new(-14, 3, -20))
	check("de verdade: a cena da fuga abre", until_(function() return view() ~= nil and view().id == "fuga" end, 8))
	for i, p in St.ById.fuga.places do go(p) check("de verdade: a tocha " .. i, until_(function() return peek().torches[i] and Art.lit(peek().torches[i]) end, 4)) run(if i < 5 then 1 else 0.1) end
	check("de verdade: a cena da clareira", until_(function() return d.lp:GetAttribute("Cinema") == true end, 3) and until_(function() return d.lp:GetAttribute("Cinema") == nil end, 5))
	check("de verdade: depois vem a Dona Cida", until_(function() return view() ~= nil and view().id == "socorro" and #view().actors == 1 end, 25))
	setup("mapa") d.mods.StepService.reset(me) go(FAR) run(2)
	for i, p in St.ById.mapa.places do
		go(p) run(0.5)
		if St.ById.mapa.hops[i] then run(2) check("de verdade: o papel " .. i .. " fugiu", view() ~= nil and view().hopped == true) go(St.ById.mapa.hops[i]) end
		check("de verdade: papel " .. i, until_(function() return me.slot.steps.mapa == i end, 6), me.slot.steps.mapa)
		run(2)
	end
	erros("de verdade")
end
print(("G4_mundo: %d certas, %d falhas"):format(ok, bad))
if bad > 0 then require("@lune/process").exit(1) end
