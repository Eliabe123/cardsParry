--!nocheck
-- Obra B2: telas do mapa (WorldHud, Interact, WorldController) de verdade contra os servicos de verdade, no tamanho de celular (667 x 375).
-- uso: lune run B2_telas
local X = require("./telas")
local W = X.W
local V3 = require("@lune/roblox").Vector3
math.randomseed(5)
local fails, checks = 0, 0
local function check(name, ok, info) checks += 1 if not ok then fails += 1 end print((ok and "ok      " or "FALHOU  ") .. name .. (info ~= nil and ("  |  " .. tostring(info)) or "")) end
local function run(s) W.run(function() return false end, s) end
local function texts(d, gui) local t = {} local g = d.pg:FindFirstChild(gui) if g then for _, l in g:GetDescendants() do if l.ClassName == "TextLabel" and l.Text ~= "" then
	local vis, q = l.Visible, l.Parent
	while q and q ~= g do if q.Visible == false then vis = false break end q = q.Parent end
	if vis then table.insert(t, l.Text) end
end end end return t end
local function has(l, pat, plain) for _, x in l do if x:find(pat, 1, plain) then return x end end return nil end
local function still(d) for _, c in d.mods.WorldSpawns.creatures() do c.aggro = false end end

-- ===== seta, radar, aviso de area =====
for _, lang in { "pt", "en" } do
	local d = X.new({ noIntro = true, touch = true, players = { { level = 1, deck = { "brasinha" }, past = "cacador" }, { level = 1, deck = { "brasinha" }, past = "cacador" } } })
	local me, other = d.all[1], d.all[2]
	me.account.settings.language = lang
	run(2)
	still(d)
	local H = d.mod.WorldHud
	local s = me.slot
	-- morador andando
	local spot for _, p in d.CS:GetTagged("NpcSpot") do if p:GetAttribute("NpcId") == "mara" then spot = p end end
	local home = spot.Position
	spot.Position = V3.new(6, 0.5, 28)
	local _, sub, pos = H.goal(s, V3.new(0, 0, 0))
	check(lang .. ": a seta segue a Mara onde ela esta", sub:find("Mara") and (pos - spot.Position).Magnitude < 0.01, sub)
	s.contracts.lagoa = { state = "ready", clues = { ["1"] = true, ["2"] = true, ["3"] = true } }
	_, sub, pos = H.goal(s, V3.new(0, 0, 0))
	check(lang .. ": Decida com tambem", (pos - spot.Position).Magnitude < 0.01, sub)
	s.contracts.lagoa = nil
	spot.Position = home
	-- aviso da area
	local name, z = H.place(V3.new(-60, 0, 90), 1)
	check(lang .. ": aviso da area", z == (if lang == "pt" then "Criaturas nível 1 a 3" else "Creatures level 1 to 3"), name .. " / " .. z)
	_, z = H.place(V3.new(-60, 0, 90), 8)
	check(lang .. ": com o nivel de verdade", z == (if lang == "pt" then "Criaturas nível 7" else "Creatures level 7"), z)
	d.RS:SetAttribute("Night", true)
	_, z = H.place(V3.new(-60, 0, 90), 1)
	check(lang .. ": diz que e noite", z:find(if lang == "pt" then "noite" else "night") ~= nil, z)
	d.RS:SetAttribute("Night", false)
	-- radar
	d.go(me, V3.new(170, 3, 20)) run(0.5)
	for _, c in d.mods.WorldSpawns.creatures() do if c.elite then d.mods.WorldSpawns.remove(c.id) end end
	run(0.5)
	local elite = d.mods.WorldSpawns.spawnNow("raiz", V3.new(170, 0, 45), 3, "Reflective")
	run(1)
	check(lang .. ": sem a carta, sem Faro", has(texts(d, "WorldHud"), if lang == "pt" then "^Elite Refletora" else "^Reflective Elite") == nil)
	me:SetAttribute("Field_radar", true)
	run(1)
	local line = has(texts(d, "WorldHud"), if lang == "pt" then "^Elite Refletora" else "^Reflective Elite")
	check(lang .. ": com a carta, aponta a Elite", line ~= nil, line)
	me:SetAttribute("Field_radar", nil)
	s.album.tracked = "cascalho"
	local rn, rp = H.sniff(s, V3.new(170, 0, 20))
	check(lang .. ": acha a mais perto", rn ~= nil and rp ~= nil, rn)
	-- plaquinha da Elite
	d.go(me, elite.part.Position + V3.new(3, 1, 0)) run(1)
	local t = {} for _, l in d.pg:FindFirstChild("Interact"):GetDescendants() do if l.ClassName == "TextLabel" and l.Text ~= "" then table.insert(t, l.Text) end end -- a camera da bancada nao olha para la
	check(lang .. ": plaquinha com nome e dica da Elite", has(t, if lang == "pt" then "Elite Refletora" else "Reflective Elite") and has(t, d.req(d.RS.Shared.Configs.Enemies).Elites.Reflective.tip[lang], true), table.concat(t, " / "))
	local plate for _, b in d.pg:FindFirstChild("Interact"):GetChildren() do if b.ClassName == "TextButton" then plate = b end end
	local sc = d.pg:FindFirstChild("Interact"):FindFirstChildOfClass("UIScale")
	check(lang .. ": toque com 44 px ou mais no celular", plate and plate.Size.Y.Offset * sc.Scale >= 44, plate and math.floor(plate.Size.Y.Offset * sc.Scale))
	-- cacada dos outros
	d.go(me, V3.new(-48, 3, 56))
	local mine = d.mods.WorldSpawns.spawnNow("maresia", V3.new(-48, 0, 52), 3, "Thirsty") mine.ownerId = me.UserId
	local hers = d.mods.WorldSpawns.spawnNow("maresia", V3.new(-48, 0, 52), 3, "Thirsty") hers.ownerId = other.UserId
	run(1.5)
	check(lang .. ": a cacada dos outros fica sem botao e a minha com", not hers.prompt.Enabled and mine.prompt.Enabled)
	local shownViews = 0
	for _, v in d.ws:FindFirstChild("CreatureViews"):GetChildren() do if (v.Position - hers.part.Position).Magnitude < 1 and v:FindFirstChildOfClass("BillboardGui").Enabled then shownViews += 1 end end
	check(lang .. ": e o desenho dela some", shownViews == 1, shownViews)
	me:SetAttribute("PartyId", "g1") other:SetAttribute("PartyId", "g1")
	run(1)
	check(lang .. ": entrou no meu grupo: aparece", hers.prompt.Enabled)
	if #X.K.errors > 0 then check(lang .. ": sem erros", false, X.K.errors[1].err) end
end
-- ===== chao molhado e "Menos efeitos" =====
do
	local CS
	X.K.onNew(function(o) rawset(o, "HasTag", function(_, t) for _, i in CS and CS:GetTagged(t) or {} do if i == o then return true end end return false end) end)
	local d = X.new({ noIntro = true, players = { { level = 3, deck = { "brasinha" }, past = "cacador" } } })
	CS = d.CS
	function CS.HasTag(_, i, t) for _, x in CS:GetTagged(t) do if x == i then return true end end return false end
	local me = d.all[1]
	run(2) still(d)
	rawset(d.ws, "Raycast", function(_, from) return { Position = V3.new(from.X, 0.5, from.Z) } end)
	rawset(d.ws, "BulkMoveTo", function(_, ps, cfs) for i, p in ps do p.CFrame = cfs[i] p.Position = cfs[i].Position end end)
	-- luzes e desfoque
	local world = d.ws:FindFirstChild("World")
	local Lighting = d.req and nil
	local function part(tag) local p = X.K.inst("Part") p.Parent = world if tag then CS:AddTag(p, tag) end local l = X.K.inst("PointLight") l.Enabled = true l.Shadows = true l.Parent = p return p, l end
	local lamps = {} for i = 1, 6 do local _, l = part(nil) lamps[i] = l end
	local fire = CS:GetTagged("Fogueira")[1] local fl = X.K.inst("PointLight") fl.Shadows = true fl.Parent = fire
	local L = d.top.Controllers
	for _, n in { "WeatherController", "LightMood", "Flora", "WetGround", "AmbientLife" } do X.K.spawn(d.req(L[n]).start) end
	run(2)
	local function pushSettings(k, v) me.account.settings[k] = v d.G.Data.push(me) run(0.6) end
	d.go(me, V3.new(170, 3, 60)) d.RS:SetAttribute("Weather", "Rain") run(1)
	local emit = d.ws:FindFirstChild("WeatherEmitter")
	local rain = emit:GetChildren()[1]
	local air = d.ws:FindFirstChild("AmbientAir"):GetChildren()[1]
	local function flora() local n = 0 for _, p in d.ws:FindFirstChild("Flora"):GetChildren() do if p.CFrame.Position.Y > -100 then n += 1 end end return n end
	local f0, r0, a0 = flora(), rain.Rate, air.Rate
	pushSettings("lowFx", true) run(1)
	check("menos efeitos: chuva pela metade", rain.Rate == r0 / 2 and r0 > 0, r0 .. " -> " .. rain.Rate)
	check("menos efeitos: folhas no ar pela metade", air.Rate == a0 / 2 and a0 > 0, a0 .. " -> " .. air.Rate)
	check("menos efeitos: plantas pela metade", flora() < f0 * 0.65 and flora() > 0, f0 .. " -> " .. flora())
	local on = 0 for _, l in lamps do if l.Enabled then on += 1 end end
	check("menos efeitos: metade das luzes, fogueira acesa sem sombra", on == 3 and fl.Enabled and not fl.Shadows, on .. " de 6")
	pushSettings("lowFx", false) run(1)
	on = 0 for _, l in lamps do if l.Enabled and l.Shadows then on += 1 end end
	check("desligou a opcao: tudo volta na hora", rain.Rate == r0 and air.Rate == a0 and on == 6 and fl.Shadows and flora() == f0, on .. " luzes, " .. flora() .. " plantas")
	-- pocas
	local wet = d.ws:FindFirstChild("WetGround")
	local function count(name) local n = 0 for _, p in wet:GetChildren() do if p.Name == name and p.Transparency < 0.9 then n += 1 end end return n end
	d.RS:SetAttribute("Weather", "Clear") run(80)
	local dry = count("Puddle")
	d.RS:SetAttribute("Weather", "Rain") run(9)
	local few = count("Puddle")
	run(35)
	local full = count("Puddle")
	d.RS:SetAttribute("Weather", "Clear") run(20)
	local less = count("Puddle")
	run(45)
	check("pocas nascem aos poucos com a chuva e secam depois", dry == 0 and few > 0 and few < full and full == 8 * 3 and less < full and count("Puddle") == 0, ("%d, %d, %d, %d, %d"):format(dry, few, full, less, count("Puddle")))
	-- pegadas
	d.cam.CFrame = require("@lune/roblox").CFrame.new(-60, 20, 80)
	for _, c in d.mods.WorldSpawns.creatures() do c.part:SetAttribute("Engaged", true) end run(25) -- so as pegadas da pessoa
	local r = d.root(me) r.AssemblyLinearVelocity = V3.new(8, 0, 0)
	for i = 0, 12 do d.go(me, V3.new(-48 - i * 2, 3, 80)) run(0.4) end
	local many = count("Footprint")
	check("pegadas na lama da Lagoa", many >= 8, many)
	run(24)
	check("e somem em 20 segundos", count("Footprint") == 0, count("Footprint"))
	for i = 0, 8 do d.go(me, V3.new(72 + i * 2, 3, 21)) run(0.4) end
	check("na trilha seca nao fica pegada", count("Footprint") == 0, count("Footprint"))
	check("sem erros nas telas do mapa", #X.K.errors == 0, X.K.errors[1] and X.K.errors[1].err)
end
-- ===== fogueira viva, titulo e gesto =====
do
	local d = X.new({ noIntro = true, real = { "Controllers/HD2D" }, players = { { level = 3, deck = { "brasinha" }, past = "cacador" }, { level = 3, deck = { "bolha" }, past = "cacador" }, { level = 3, deck = { "bolha" }, past = "cacador" } } })
	local me, bia, leo = d.all[1], d.all[2], d.all[3]
	for _, p in d.all do if not p.GetAttributeChangedSignal then function p:GetAttributeChangedSignal(a) p.sigs[a] = p.sigs[a] or X.K.signal() return p.sigs[a] end end p.DisplayName = p.DisplayName or p.Name or "p" d.root(p).AssemblyLinearVelocity = V3.zero rawset(p.Character, "DescendantAdded", X.K.signal()) end
	rawset(d.ws, "Raycast", function(_, from) return { Position = V3.new(from.X, 0.5, from.Z) } end)
	local fire = d.WorldCfg.Fires.village.pos
	d.cam.CFrame = require("@lune/roblox").CFrame.new(0, 30, 60)
	local board = d.Animator.billboard d.Animator.billboard = function(...) local bb, a = board(...) a._show = a._show or function() end return bb, a end -- trocar a roupa redesenha
	local HD, Camp = d.req(d.top.Controllers.HD2D), d.req(d.top.Controllers.CampCircle)
	X.K.spawn(HD.start) X.K.spawn(Camp.start)
	run(1)
	if #X.K.errors > 0 then print(X.K.errors[1].err) end
	local function seats() local l = {} for _, p in d.ws:FindFirstChild("CampCircle"):GetChildren() do table.insert(l, p) end return l end
	check("ninguem descansando, roda vazia", #seats() == 0)
	d.go(bia, fire + V3.new(0, 3, -9)) d.go(leo, fire + V3.new(0, 3, -9))
	bia:SetAttribute("Front", "bolha*") bia:SetAttribute("Title", "colecionador") bia:SetAttribute("Resting", "village")
	run(2)
	local l = seats()
	local d1 = l[1] and (V3.new(l[1].Position.X, 0, l[1].Position.Z) - fire).Magnitude
	check("quem descansa senta na roda com a carta ao lado", #l == 2 and d1 > 5 and d1 < 9, #l .. " pecas, a " .. tostring(d1) .. " do fogo")
	check("o boneco de pe some enquanto isso", HD.rig(bia).bb.Enabled == false and HD.rig(d.lp).bb.Enabled ~= false)
	local shiny = false
	for _, e in d.log do if e.kind == "anim" and e[1] == "bolha" and e[2] == "appear" then shiny = true end end
	check("a carta da frente aparece", shiny)
	local function label(name) for _, p in l do for _, x in p:GetDescendants() do if x.Name == name and x.Visible then return x.Text end end end return nil end
	check("titulo embaixo do nome", label("PlayerTitle") == "Colecionador" and label("PlayerName") ~= nil, label("PlayerTitle"))
	leo:SetAttribute("Resting", "village")
	run(2)
	local pos = {} for _, p in seats() do table.insert(pos, p.Position) end
	local close = math.huge for i = 1, #pos do for j = i + 1, #pos do close = math.min(close, (pos[i] - pos[j]).Magnitude) end end
	check("dois na roda, ninguem em cima de ninguem", #pos == 3 and close > 2.5, #pos .. " pecas, " .. math.floor(close * 10) / 10)
	bia:SetAttribute("Emote", "aceno:1") run(0.3)
	local waved = false for _, e in d.log do if e.kind == "anim" and e[2] == "wave" then waved = true end end
	check("o gesto toca em quem esta sentado", waved and HD.rig(bia).seat.pose == "wave")
	bia:SetAttribute("Emote", "nada:2") bia:SetAttribute("Emote", "colecionador:3") run(0.2)
	check("gesto que nao existe nao faz nada", #X.K.errors == 0, X.K.errors[1] and X.K.errors[1].err)
	bia:SetAttribute("Front", nil) run(0.5)
	check("sem carta na frente, sem bicho", #seats() == 2, #seats())
	bia:SetAttribute("InBattle", "b1") run(0.5)
	check("entrou em luta: levanta na hora", #seats() == 1 and HD.rig(bia).bb.Enabled == true and HD.rig(bia).seat == nil)
	leo.Parent = nil run(0.5)
	leo:SetAttribute("Resting", nil) run(0.5)
	check("saiu do jogo ou fechou o menu: lugar livre", #seats() == 0, #seats())
	check("sem erros na fogueira", #X.K.errors == 0, X.K.errors[1] and X.K.errors[1].err)
end
-- ===== gente na estrada =====
for _, lang in { "pt", "en" } do
	local d = X.new({ noIntro = true, players = { { level = 3, deck = { "brasinha" }, past = "cacador" } } })
	local me = d.all[1]
	me.account.settings.language = lang d.G.Data.push(me)
	local Road = d.req(d.RS.Shared.Configs.Road)
	X.K.spawn(d.req(d.top.Controllers.RoadFolk).start)
	run(1)
	still(d)
	local function stranger(id, owner)
		local p = X.K.inst("Part") p.Name = "Road_" .. id p.Position = V3.new(26, 1, 79) p.CFrame = require("@lune/roblox").CFrame.new(26, 1, 79)
		p:SetAttribute("RoadId", id) p:SetAttribute("Owner", owner)
		local m = Road.Meets[id]
		local pp = X.K.inst("ProximityPrompt") pp.Enabled = true pp.MaxActivationDistance = 10 
		pp:SetAttribute("Pt", "Falar") pp:SetAttribute("En", "Talk") pp:SetAttribute("SubPt", m.name.pt .. "  ·  " .. m.trade.pt) pp:SetAttribute("SubEn", m.name.en .. "  ·  " .. m.trade.en)
		pp.Parent = p p.Parent = d.ws d.CS:AddTag(p, "RoadNpc")
		return p, pp
	end
	local mine, pp = stranger("bento", me.UserId)
	local other, op = stranger("lia", 999)
	d.go(me, V3.new(24, 3, 79)) run(1)
	local views = d.ws:FindFirstChild("RoadView"):GetChildren()
	check(lang .. ": a pessoa da estrada aparece so para o dono", #views == 1 and op.Enabled == false and pp.Enabled == true, #views)
	local anim = {} for _, e in d.log do if e.kind == "anim" then anim[tostring(e[1]) .. "/" .. tostring(e[2])] = true end end
	local function plate(text) for _, b in d.pg:FindFirstChild("Interact"):GetDescendants() do if b.ClassName == "TextLabel" and b.Text == text then return true end end return false end
	local m = Road.Meets.bento
	check(lang .. ": botao com nome e oficio", plate(if lang == "en" then "Talk" else "Falar") and plate(m.name[lang] .. "  ·  " .. m.trade[lang]))
	mine:SetAttribute("Happy", 1) run(0.3)
	mine:SetAttribute("Leaving", true) run(3)
	mine:Destroy() run(2) still(d)
	check(lang .. ": responde, acena e some andando", #d.ws:FindFirstChild("RoadView"):GetChildren() == 0)
	check(lang .. ": sem erros na estrada", #X.K.errors == 0, X.K.errors[1] and X.K.errors[1].err)
end
-- ===== renascer no meio da conversa devolve a camera =====
for _, gap in { 0, 1 } do
	local d = X.new({ noIntro = true, players = { { level = 3, deck = { "brasinha" }, past = "cacador" } } })
	local Cam = d.req(d.top.Controllers.WorldCamera)
	local cam = d.ws.CurrentCamera
	local me = d.all[1]
	run(2)
	local mara for _, p in d.CS:GetTagged("NpcSpot") do if p:GetAttribute("NpcId") == "mara" then mara = p end end
	d.go(me, mara.Position + V3.new(4, 2, 0)) run(0.5)
	Cam.talk(d.root(me), mara, 0.5) run(0.6)
	local scene = cam.CameraType.Name
	local old = me.Character me.Character = nil old:Destroy() run(gap)
	me.Character = X.body(V3.new(-4, 3, 12)) me.CharacterAdded:Fire(me.Character) run(2)
	check("renasceu com a conversa aberta (" .. gap .. " s sem corpo): a camera volta", scene == "Scriptable" and cam.CameraType.Name == "Custom" and not Cam.filming(), tostring(scene) .. " -> " .. tostring(cam.CameraType.Name))
	-- a tela de titulo tambem segura a camera e o corpo nasce por baixo dela: ali ninguem mexe
	local other = { Name = "Scriptable" } cam.CameraType = other
	me.CharacterAdded:Fire(me.Character) run(1)
	check("camera de outra tela nao e tomada", cam.CameraType == other)
end
print(("B2_telas: %d conferidos, %d falhas"):format(checks, fails))
