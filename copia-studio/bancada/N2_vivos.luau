--!nocheck
-- Obra N2: os três moradores no gesto do lugar onde estão (trabalho, fogueira, casa) e a carta triste na derrota, nas telas de verdade.
-- uso: lune run N2_vivos
local X = require("./telas")
local W, V3 = X.W, require("@lune/roblox").Vector3
local ok, bad = 0, 0
local function check(name, cond, info) if cond then ok += 1 else bad += 1 print("FALHOU  " .. name .. "  |  " .. tostring(info)) end end
local function run(s) W.run(function() return false end, s) end

do
	local d = X.new({ noIntro = true, players = { { level = 3, deck = { "brasinha" }, past = "cacador" } } })
	local me = d.all[1]
	d.go(me, V3.new(0, 3, -60)) run(2)
	local Places = d.req(d.RS.Shared.Configs.World)
	local An, SC = d.req(d.top.Lib.SpriteAnimator), d.req(d.top.Controllers.StoryController)
	local spots, view = {}, {}
	for _, p in d.CS:GetTagged("NpcSpot") do spots[p:GetAttribute("NpcId")] = p end
	for _, a in An.all() do local id = a.part and a.part.Name:match("^Npc_(%a+)$") if id then view[id] = a end end
	local WORK = { mara = "fish", tito = "write", brasa = "forge" }
	local function send(where, doing) for id, p in spots do local at = Places.Npcs[id][where] p.Position = V3.new(at.X, p.Position.Y, at.Z) p:SetAttribute("Doing", doing) end end
	local fake = X.K.inst("Part") fake.Parent = d.ws d.CS:AddTag(fake, "MaraRod") -- aqui o mapa não é montado; quem confere a vara de verdade no cais é a R2_mapa
	for id in WORK do check(id .. " está no mapa", spots[id] and view[id]) end
	send("pos", nil) run(60)
	for id, w in WORK do check(id .. " trabalha de dia", view[id].base == w, view[id].base) end
	local rods = d.CS:GetTagged("MaraRod")
	check("a vara da Mara existe no cais", #rods > 0, #rods)
	for _, r in rods do check("a vara fincada some enquanto ela pesca", r.LocalTransparencyModifier == 1) end
	-- chegou perto: olha, mas não larga o serviço
	d.go(me, spots.brasa.Position + V3.new(5, 2, 2)) run(3)
	check("Brasa segue na bigorna com você perto", view.brasa.base == "forge", view.brasa.base)
	-- o martelo dela soa, mais baixo de longe, e cala em luta
	local Sfx, hits, loud = d.req(d.top.Lib.Sfx), 0, 0
	local was = Sfx.play
	Sfx.play = function(name, j, v, p) if name == "anvil" then hits += 1 loud = math.max(loud, v or 1) end return was(name, j, v, p) end
	-- aqui o animador é de mentira: o teste vira os quadros
	d.req(d.top.Lib.WorldPoses)
	local keys = d.req(d.top.Lib.SpriteGen).poses.forge.keys
	local function listen(rounds, fight) hits, loud = 0, 0 for _ = 1, rounds do for i = 1, #keys do d.lp:SetAttribute("InBattle", fight) d.lp:SetAttribute("Arena", fight) view.brasa.pose, view.brasa.frame = "forge", i run(0.1) end end return hits, loud end
	local function settle() for id in WORK do view[id].pose = view[id].base end run(0.2) end
	local n1, v1 = listen(2)
	d.go(me, spots.brasa.Position + V3.new(28, 2, 2)) run(1)
	local n2, v2 = listen(2)
	check("o martelo da Brasa soa a cada batida, e mais baixo de longe", n1 == 6 and n2 == 6 and v2 < v1 * 0.5, ("%d x %.2f, %d x %.2f"):format(n1, v1, n2, v2))
	d.go(me, V3.new(0, 3, -60)) run(1) check("longe da forja, silêncio", listen(1) == 0, hits)
	d.go(me, spots.brasa.Position + V3.new(5, 2, 2)) check("em luta, silêncio", listen(1, "x") == 0, hits)
	d.lp:SetAttribute("InBattle", nil) d.lp:SetAttribute("Arena", nil)
	-- a chuva muda o que cada um faz
	d.go(me, V3.new(0, 3, -60))
	for w, want in { Rain = { mara = "listen", tito = "hide", brasa = "rest" }, Storm = { mara = "listen", tito = "fear", brasa = "forge" } } do
		d.RS:SetAttribute("Weather", w) run(2) settle()
		for id, p in want do check(id .. " em " .. w, view[id].base == p and view[id].pose == p, view[id].base .. " " .. view[id].pose) end
		for _, r in rods do check("na chuva a vara da Mara fica fincada", r.LocalTransparencyModifier == 0) end
	end
	d.RS:SetAttribute("Weather", "Storm") run(2) settle()
	d.lp:SetAttribute("Bolt", 1) check("trovão: Tito e Brasa levam um susto", view.tito.pose == "look" and view.brasa.pose == "look" and view.mara.pose == "listen", view.tito.pose)
	d.RS:SetAttribute("Weather", "Clear") run(4)
	view.tito:play("sad") run(1) check("depois da cena triste, Tito volta a escrever", view.tito.base == "write" and view.tito.pose ~= "sad", view.tito.pose)
	send("seat", "fire") run(120)
	for id in WORK do check(id .. " senta na fogueira com a caneca", view[id].base == "rest", view[id].base) end
	for _, r in rods do check("a vara volta para o cais", r.LocalTransparencyModifier == 0) end
	send("home", "home") run(120)
	for id in WORK do check(id .. " cochila na porta de casa", view[id].base == "doze", view[id].base) end
	d.go(me, spots.mara.Position + V3.new(3, 2, 2)) run(2)
	check("Mara acorda quando você chega", view.mara.base == "idle", view.mara.base)
	-- no meio do caminho fica em pé
	spots.tito.Position = V3.new(5, spots.tito.Position.Y, 5) run(60)
	check("parado no caminho, Tito fica em pé", view.tito.base == "idle", view.tito.base)
	for id, n in d.req(d.RS.Shared.Configs.Story) do local seen = {} local function go(x) if type(x) ~= "table" or seen[x] then return end seen[x] = true for k, v in x do if type(v) == "table" then go(v) elseif k == "pose" then check("cena " .. id .. ": ninguém cai deitado no meio da fala", v ~= "down", v) end end end go(n) end
	check("sem erros", #X.K.errors == 0, X.K.errors[1] and X.K.errors[1].err)
end
print(("N2_vivos: %d ok, %d falhas"):format(ok, bad))
if bad > 0 then error("falhou") end
