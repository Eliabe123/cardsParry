--!nocheck
-- Lembranças + cerco na mesma hora, na tela de verdade: o agradecimento é lido inteiro e só depois a janela de escolha abre.
-- uso: lune run G2_juntos_tela
local A = require("./D_apoio")
local F = require("./fonte")
local X, K, W, Tela = A.X, A.K, A.W, A.Tela
local V3 = require("@lune/roblox").Vector3
local process = require("@lune/process")
local out = process.args[1]
local ok, bad = 0, 0
local function check(name, cond, info) if cond then ok += 1 else bad += 1 print("FALHOU  " .. name .. (if info ~= nil then "  |  " .. tostring(info) else "")) end end
local function run(s) W.run(function() return false end, s) end
local function wait_(fn, secs) local t = 0 while t < secs do if fn() then return t end run(0.1) t += 0.1 end return if fn() then t else nil end
local ROAD = V3.new(112, 3, 16)
local hap -- o serviço, no mesmo servidor de mentira das telas
local function device(o)
	o = o or {}
	o.w, o.h = o.w or 666, o.h or 374
	o.players = o.players or { { level = 6, deck = { "brasinha", "bolha", "zunido" }, past = "cacador" }, { level = 6, deck = { "brasinha" }, past = "cacador" } }
	o.server = function(_, _, srv)
		hap = srv("Plugins/HappeningService")
		srv("Core/Registry").HappeningService = hap
		hap.init()
		K.spawn(hap.start)
	end
	local d = A.new(o)
	for _, p in d.all do p.Character:FindFirstChildOfClass("Humanoid").WalkSpeed = 16 end
	d.me.slot.road = { seen = {}, last = 0 }
	d.mods.HappeningService = hap
	run(2)
	d.clean = function() for _, c in d.mods.WorldSpawns.creatures() do if not c.boss and not c.only then d.mods.WorldSpawns.remove(c.id) end end end
	X.flags.set("Creatures", false)
	d.clean()
	return d
end
local function find(o, cls, l) l = l or {} for _, c in o:GetChildren() do if c.ClassName == cls then table.insert(l, c) end find(c, cls, l) end return l end
local function named(o, n) for _, c in o:GetChildren() do if c.Name == n then return c end local r = named(c, n) if r then return r end end return nil end
local function views(d) local n = 0 local f = d.ws:FindFirstChild("HappeningViews") if f then n = #f:GetChildren() end return n end
local function balloon(d, text) for _, b in find(d.ws, "TextLabel") do if type(b.Text) == "string" and b.Text == text then return true end end return false end
local function anyBalloon(d, list) for _, t in list do if type(t) == "table" and balloon(d, t.pt) then return true end end return false end
local function plate(d) return named(d.pg, "HappeningPlate") end
local function plateTexts(d) local l = {} for _, t in find(plate(d), "TextLabel") do table.insert(l, t.Text) end return l end
local function up(d) local p = plate(d) return p ~= nil and p.Visible == true end
local function said(d, txt) Tela.layout(d) for _, l in find(d.pg, "TextLabel") do if type(l.Text) == "string" and l.Text:find(txt, 1, true) and Tela.shown(l, true) then return true end end return false end
-- a câmera do jogo, mais ou menos: de cima e de trás, olhando para o meio do caminho entre a pessoa e o acontecimento
local function save(d, name)
	if not out then return end
	local p = d.root(d.all[1]).CFrame.Position
	d.cam.CFrame = require("@lune/roblox").CFrame.lookAt(p + V3.new(0, 15, 24), p + V3.new(0, 2, 0))
	A.save(d, out .. "/" .. name .. ".html", Tela.world(d, "#7f9f6c,#5f8a58 60%"))
end
local function errs(where) if #K.errors > 0 then local e = K.errors[1] local s = "" if type(e) == "table" then for k, v in e do s ..= tostring(k) .. "=" .. tostring(v) .. " " end else s = tostring(e) end check(where .. ": sem erro", false, s:sub(1, 700)) table.clear(K.errors) else check(where .. ": sem erro", true) end end

local d = device()
local me, bia = d.all[1], d.all[2]
local H = d.req(d.RS.Shared.Configs.Happenings)
local P = d.req(d.RS.Shared.Configs.Pavio)
local Hap = d.req(d.top.Controllers.HappeningsController)
local Text = d.req(d.RS.Shared.Configs.Text)
local function at() return d.root(me).CFrame.Position end
local function flat(a, b) return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2) end
local function away() d.go(me, V3.new(at().X, 3, at().Z)) end
d.go(me, ROAD) d.go(bia, ROAD + V3.new(4, 0, 0)) run(2)
errs("antes")
local Folk = H.Siege.Folk
local Interact = d.req(d.top.Controllers.Interact)
local function keepOpen() return d.pg:FindFirstChild("Keepsakes") ~= nil end

-- vence o cerco e volta. Devolve: segundos de agradecimento na tela, quando a janela abriu, e se as duas coisas se cruzaram
local function cena(wins, esperar)
	me.slot.keep = { have = {}, offer = {}, wins = wins, picks = 1 } d.G.Data.push(me)
	d.go(me, ROAD) run(1) hap.force(me, "siege")
	local m = hap.live(me) local folk, foe = Folk[m.who], m.foes[1]
	d.go(me, foe.part.Position + V3.new(4, 3, 0)) run(1) d.trigger(foe.prompt) run(2)
	local b = d.G.C.battleOf(me)
	wait_(function()
		if b.done then return true end
		b.enemy.hp = math.min(b.enemy.hp, 1) b.enemy.shield = 0
		local q = b.byUser[me.UserId]
		if b.phase == "player" and not q.mainDone then d.G.C.act(me, { action = "Basic", battleId = b.id }) end
		return false
	end, 120)
	run(esperar)
	local t, thanks, opened, both, chosen = 0, 0, nil, false, false
	while t < 30 do
		if me:GetAttribute("Dialog") == nil then for _, x in { "Escolher", "Continuar", "Voltar ao mapa", "Fechar", "Pular" } do local k = d.findBtn(x) if k then d.click(k) end end end
		local said_, open_ = balloon(d, folk.thanks.pt) or balloon(d, folk.again.pt), keepOpen()
		if said_ then thanks += 0.1 end
		if open_ and not opened then opened = t end
		if said_ and open_ then both = true end
		if open_ and t - opened > 3 and not chosen then local c = d.choice() if c then d.click(c) chosen = true end end
		run(0.1) t += 0.1
	end
	return thanks, opened, both, chosen
end
local a, o, x = cena(0, 1)
check("sem escolha a fazer: agradecimento lido, nenhuma janela", a > 2 and o == nil, a .. " " .. tostring(o))
local c
a, o, x, c = cena(2, 1)
check("com escolha a fazer: o agradecimento vem primeiro", a > 2, a)
check("e a janela abre depois, sem cruzar", o ~= nil and not x, tostring(o))
check("e dá para escolher", c == true and #me.slot.keep.have == 1, #me.slot.keep.have)
a, o, x = cena(0, 18)
check("18 s lendo o resultado: a pessoa salva ainda espera para agradecer", a > 2, a)
-- a cena do agradecimento interrompida não prende a escolha para sempre
me:SetAttribute("HapEnd", nil) d.lp:SetAttribute("HapEnd", os.clock() + 3)
me.slot.keep = { have = {}, offer = { "spark", "cat", "rush" }, wins = 0, picks = 1 } d.G.Data.push(me)
errs("fim")
print(("G2_juntos_tela: %d conferidos, %d falhas"):format(ok + bad, bad))
require("@lune/process").exit(if bad > 0 then 1 else 0)
