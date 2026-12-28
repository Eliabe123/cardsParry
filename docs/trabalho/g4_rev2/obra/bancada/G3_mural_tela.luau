--!nocheck
-- Obra G3b: o mural de Procurados na tela de verdade, com o serviço de verdade atrás: janela, papéis no quadro, plaquinha, cada um no mapa e o carimbo.
-- uso: lune run G3_mural_tela [pasta]   (com a pasta, grava as cenas em página; quem fotografa é G3_foto_mural.sh)
local A = require("./D_apoio")
local X, K, W, Tela = A.X, A.K, A.W, A.Tela
local rb = require("@lune/roblox")
local V3 = rb.Vector3
local process = require("@lune/process")
local out = process.args[1]
math.randomseed(3)
local ok, bad = 0, 0
local function check(name, cond, info) if cond then ok += 1 else bad += 1 print("FALHOU  " .. name .. (if info ~= nil then "  |  " .. tostring(info) else "")) end end
local function run(s) W.run(function() return false end, s) end
local function wait_(fn, secs) local t = 0 while t < secs do if fn() then return t end run(0.1) t += 0.1 end return if fn() then t else nil end
local svc
local BIG = { { level = 12, deck = { "brasinha", "bolha", "zunido" }, past = "cacador" }, { level = 12, deck = { "brasinha" }, past = "cacador" } }
local function device(o)
	o = o or {}
	o.w, o.h, o.players = o.w or 666, o.h or 374, BIG
	o.server = function(_, _, srv)
		svc = srv("Plugins/WantedService")
		srv("Core/Registry").WantedService = svc
		svc.init()
		K.spawn(svc.start)
	end
	local d = A.new(o)
	d.me.slot.lume = o.lit or 0
	for b = 1, 3 do d.me.slot.stats.bossWins["boss" .. b] = 1 end
	d.me.slot.road = { seen = {}, last = 0 }
	d.me.slot.keep = { have = { "spark", "cat", "rush", "echo", "hush" }, offer = {}, wins = 0, picks = 5 }
	for _, p in d.all do d.root(p).AssemblyLinearVelocity = V3.new() end
	d.RS:SetAttribute("Clock", 12) d.RS:SetAttribute("Night", false)
	X.flags.set("Creatures", false) X.flags.set("Happenings", false)
	return d
end
local function find(o, cls, l) l = l or {} for _, c in o:GetChildren() do if c.ClassName == cls then table.insert(l, c) end find(c, cls, l) end return l end
local function named(o, n) for _, c in o:GetChildren() do if c.Name == n then return c end local r = named(c, n) if r then return r end end return nil end
local function count(o, n) local k = 0 for _, c in o:GetChildren() do if c.Name == n then k += 1 end k += count(c, n) end return k end
local function said(d, txt) Tela.layout(d) for _, l in find(d.pg, "TextLabel") do if type(l.Text) == "string" and l.Text:find(txt, 1, true) and Tela.shown(l) then return true end end for _, l in find(d.pg, "TextButton") do if l.Text:find(txt, 1, true) and Tela.shown(l) then return true end end return false end
local function balloon(d, list) for _, b in find(d.ws, "TextLabel") do for _, t in list do if b.Text == t.pt or b.Text == t.en then return true end end end return false end
local function plate(d) return named(d.pg, "WantedPlate") end
-- desenhado pelo WorldController, perto dali? (o Chefe no covil também é CreatureView)
local function twice(d, pos) for _, x in find(d.ws, "Part") do if x.Name == "CreatureView" and x.Position and (x.Position - pos).Magnitude < 12 then return true end end return false end
local function up(d) local p = plate(d) return p ~= nil and p.Visible == true end
local function plateText(d) local l = {} for _, t in find(plate(d), "TextLabel") do table.insert(l, t.Text) end return table.concat(l, "|") end
local function errs(where) if #K.errors > 0 then local e = K.errors[1] local s = "" if type(e) == "table" then for k, v in e do s ..= tostring(k) .. "=" .. tostring(v) .. " " end else s = tostring(e) end check(where .. ": sem erro", false, s) table.clear(K.errors) else check(where .. ": sem erro", true) end end
local function save(d, name, back) if out then A.save(d, out .. "/" .. name .. ".html", back) end end
local function audit(d, where) for _, e in Tela.audit(d, { WantedBoard = true, WantedGot = true, Hud = true, Toasts = true }) do if tostring(e):find("Wanted") or where:find("plaquinha") then check("vistoria " .. where, false, e) end end end
-- o servidor manda tudo o que mudou no save
local function push(d) d.G.Data.push(d.me) run(0.6) end

local d = device()
local me, bia = d.all[1], d.all[2]
local Con = d.req(d.top.Controllers.WantedController)
local Folk = d.req(d.top.Controllers.WantedFolk)
local WB, WC, P = d.req(d.RS.Shared.Configs.WantedBoard), d.req(d.RS.Shared.Configs.Wanted), d.req(d.RS.Shared.Configs.Pavio)
local Cos = d.req(d.RS.Shared.Configs.Cosmetics)
local face -- a tábua, igual à que o Map/WantedBoard monta (o mapa inteiro é conferido em G3_mural)
do
	local w = d.ws:FindFirstChild("World")
	local B = d.G.W.req(d.G.W.node("ServerScriptService", "ServerScriptService", nil).Server.Map.WantedBoard)
	B.build(w)
	face = named(w, "WantedFace")
	for _, x in w:FindFirstChild("WantedBoard"):GetDescendants() do if x.ClassName == "Part" then x.Position = x.CFrame.Position end end -- no motor os dois andam juntos
end
check("o quadro existe e tem botao", face ~= nil and face:FindFirstChildOfClass("ProximityPrompt") ~= nil)
local FRONT = WB.Pos + V3.new(0, 3, 6)
d.go(me, FRONT) d.go(bia, V3.new(0, 3, 40)) run(2) push(d)
errs("entrou")

-- ===== os papéis no quadro =====
check("com o Lume apagado, um papel so", #Con.pinned() == 1, #Con.pinned())
me.slot.lume = 1 push(d) run(1)
check("acendeu: chegam mais tres", #Con.pinned() == 4, #Con.pinned())
check("e a tela avisa quantos, uma vez", wait_(function() return said(d, "Chegaram 3 cartazes novos") end, 8) ~= nil)
check("o Pavio comenta", wait_(function() return balloon(d, P.When.wanted_new.lines) end, 8) ~= nil)
run(8) check("so uma vez", not said(d, "cartazes novos"))
local paper = Con.pinned()[1].part
local a0, moved = paper.CFrame, false
for _ = 1, 20 do run(0.1) if (paper.CFrame.Position - a0.Position).Magnitude > 0.005 then moved = true end end
check("o vento mexe no papel", moved)
for _, q in Con.pinned() do check("papel sem colisao e preso", q.part.Anchored and not q.part.CanCollide and not q.part.CanQuery and not q.part.CanTouch) end
d.go(me, V3.new(100, 3, 150)) run(1.5) check("de longe os papeis somem", #Con.pinned() == 0)
d.go(me, FRONT) run(1.5) check("e voltam", #Con.pinned() == 4)
errs("quadro")

-- ===== a janela =====
local pp = face:FindFirstChildOfClass("ProximityPrompt")
check("o botao Ler esta na tela", said(d, "Ler"))
check("abre pelo botao", d.trigger(pp) == true) run(1)
check("janela aberta, dona da tela", Con.window() ~= nil and me:GetAttribute("Dialog") == true)
check("oito papeis", (function() local n = 0 for _, b in find(d.pg, "TextButton") do if b.Name:find("^Poster_") then n += 1 end end return n == 8 end)())
check("comeca num que da para procurar", said(d, WC.Posters.brasao.crime.pt) and said(d, "Procurar"))
check("diz o premio e o titulo", said(d, "+80 ouro · +2 Selos · +") and said(d, " XP") and said(d, "Quase Terrível"))
audit(d, "janela") save(d, "janela_aberta")
local function poster(id) return named(d.pg, "Poster_" .. id) end
for _, id in { "gemeas", "dorminhoco", "atrasado" } do d.click(poster(id)) run(0.6) check("papel de " .. id, said(d, WC.Posters[id].rule.pt) and said(d, WC.Posters[id].where.pt)) audit(d, "janela " .. id) save(d, "janela_" .. id) end
d.click(poster("escuro")) run(0.6)
check("o que falta: virado, com a proxima chama", said(d, WB.Next.pt) and not said(d, "Procurar") and not said(d, WC.Posters.escuro.crime.pt))
save(d, "janela_falta")
d.click(poster("voce")) run(0.6) check("o de mais longe diz qual chama", said(d, "chama número 3"))
audit(d, "virado")
d.click(named(d.pg, "Close")) run(0.6)
check("fecha e devolve a tela", Con.window() == nil and me:GetAttribute("Dialog") == nil and d.pg:FindFirstChild("WantedBoard") == nil)
Con.open() run(0.5) d.go(me, V3.new(60, 3, 60)) run(1) check("saiu de perto: fecha", Con.window() == nil and me:GetAttribute("Dialog") == nil)
d.go(me, FRONT) run(0.5) Con.open() run(0.5) me:SetAttribute("InBattle", "x") run(0.3) check("luta por cima: fecha", Con.window() == nil and me:GetAttribute("Dialog") == nil) me:SetAttribute("InBattle", nil) run(1)
for _, q in { "Dialog", "MenuOpen", "Cinema" } do me:SetAttribute(q, true) Con.open() run(0.2) check("nao abre por cima de " .. q, Con.window() == nil) me:SetAttribute(q, nil) end
run(1) errs("janela")

-- ===== procurar =====
Con.open() run(0.5) d.click(poster("dorminhoco")) run(0.4) d.click(d.findBtn("^Procurar")) run(1)
check("Procurar: fecha e liga a plaquinha", Con.window() == nil and up(d) and plateText(d):find("Pedraio Soneca") ~= nil, up(d) and plateText(d))
check("diz os passos", plateText(d):find("%d+ passos") ~= nil, plateText(d))
audit(d, "plaquinha") save(d, "plaquinha")
Con.open() run(0.5) check("a janela lembra quem", said(d, "Parar de procurar")) d.click(poster("gemeas")) run(0.3) d.click(d.findBtn("^Procurar")) run(1)
check("uma por vez", Con.tracking() == "gemeas" and count(d.pg, "WantedPlate") == 1)
me.hear("Happening", { s = "on", id = "x", kind = "brawl", pos = V3.new(30, 0, 0), secs = 4, a = "raiz", b = "gotinha" })
run(1.2) check("acontecimento toma o lugar", not up(d) and named(d.pg, "HappeningPlate").Visible == true)
me.hear("Happening", { s = "off" }) run(1.2) check("e ela volta depois", up(d))
Con.track("escuro") run(0.6) check("sem a chama, nada para procurar", not up(d) and Con.tracking() == nil)
me.slot.lume = 3 push(d) run(1)
Con.track("escuro") run(0.8) check("no escuro de dia, diz quando anoitece", plateText(d):find("só de noite: faltam 3 min") ~= nil, plateText(d))
audit(d, "plaquinha do escuro") save(d, "plaquinha_escuro")
d.RS:SetAttribute("Night", true) d.RS:SetAttribute("Clock", 22) run(0.6) check("anoiteceu: passos", plateText(d):find("passos") ~= nil, plateText(d))
Con.track(nil) run(0.6) check("parou: some", not up(d))
errs("plaquinha")

-- ===== cada um no mapa =====
local vista = out and require("./G3_vista")
local function shoot(name, o, map) if out then vista.save(d, out .. "/" .. name .. ".html", map, o) end end
local function views() local n = 0 for _ in Folk.views() do n += 1 end return n end
run(8)
for _, id in WC.Order do
	local w = WC.Posters[id]
	d.go(me, w.pos + V3.new(0, 3, 17)) run(4.5)
	local v for _, x in Folk.views() do if x.id == id then v = x end end
	check(id .. ": esta no mapa, desenhado uma vez", v ~= nil and not twice(d, w.pos), views())
	if not v then continue end
	check(id .. ": papel e nome em cima", named(d.ws.WantedViews, "WantedTag") ~= nil and (id == "escuro" or v.me.label.Visible == true))
	if id == "escuro" then check("escuro: so os olhos", v.other.Enabled == true and v.me.bb.Enabled == false and count(v.other, "Eye") == 2) end
	if id == "voce" then check("voce: de costas", v.other.Enabled == true and v.me.bb.Enabled == false) end
	if id == "dorminhoco" then check("dorminhoco: ronca", v.me.an.pose == "sleep" and v.zzz.Text:find("z") ~= nil) end
	if id == "brasao" then check("brasao: em cima da pedra", v.me.part.Position.Y > v.src.Position.Y + 2 and count(d.ws, "WantedRock") == 3 and v.me.an.pose == "victory") end
	if id == "chumbo" then check("chumbo: buraco de pluma", count(d.ws, "WantedHole") == 12 and v.me.part.Position.Y < v.src.Position.Y) end
	if id == "espelho" then check("espelho: duas pocas", count(d.ws, "WantedPuddle") == 4) end
	if id == "gemeas" then check("gemeas: a da outra beira", v.twin ~= nil and (v.twin.part.Position - WC.Twin).Magnitude < 4) end
	if id == "atrasado" then local lo, hi = 1e9, -1e9 for _ = 1, 40 do run(0.1) lo = math.min(lo, v.me.part.Position.X) hi = math.max(hi, v.me.part.Position.X) end check("atrasado: anda de um lado para o outro", hi - lo > 5 and hi - lo < 8, hi - lo) end
	local map = if out then vista.map(w.pos.X, w.pos.Z, 45) else nil
	shoot("mapa_" .. id .. "_longe", { eye = w.pos + V3.new(0, 11, 24), at = w.pos + V3.new(0, 3, 0), night = w.night }, map)
	d.go(me, w.pos + V3.new(0, 3, 6)) d.cam.CFrame = rb.CFrame.lookAt(w.pos + V3.new(0, 18, 27), w.pos + V3.new(0, 3, 3))
	check(id .. ": fala quando a pessoa chega", wait_(function() return balloon(d, WB.Say[id]) end, 3) ~= nil)
	run(0.4)
	if id == "escuro" then check("escuro: de perto acende", v.other.Enabled == false and v.me.bb.Enabled == true) end
	if id == "voce" then check("voce: de perto vira", v.other.Enabled == false and v.me.bb.Enabled == true) end
	check(id .. ": o botao Lutar com o nome", said(d, "Lutar") and said(d, w.name.pt))
	run(0.4)
	shoot("mapa_" .. id .. "_perto", { eye = w.pos + V3.new(1, 9, 17), at = w.pos + V3.new(0, 3, 0), night = w.night }, map)
	if id == "gemeas" then d.go(me, WC.Twin + V3.new(0, 3, 5)) check("a outra diz que nao e ela", wait_(function() return balloon(d, WB.Say.twin) end, 3) ~= nil) end
	d.go(me, V3.new(330, 3, 330)) run(2)
	check(id .. ": longe, nada fica", views() == 0 and #d.ws.WantedViews:GetChildren() == 0, #d.ws.WantedViews:GetChildren())
	errs(id)
end
-- o da outra pessoa
bia.slot.lume = 0 d.go(bia, WC.Posters.brasao.pos + V3.new(5, 3, 0)) d.go(me, WC.Posters.brasao.pos + V3.new(0, 3, 8)) me.slot.wanted.brasao = true push(d) run(1.5)
local hers = svc.live(bia).brasao
check("o da outra pessoa: sem desenho e sem botao", hers ~= nil and not (function() for _, x in Folk.views() do if x.id == "brasao" then return true end end return false end)() and hers.c.prompt.Enabled == false and not twice(d, WC.Posters.brasao.pos), views())
me.slot.wanted.brasao = nil d.go(bia, V3.new(0, 3, 300)) d.go(me, V3.new(330, 3, 330)) run(2)
errs("da outra")

-- ===== luta, volta e carimbo =====
local I = d.req(d.top.Controllers.Interact)
local function fight(how)
	local b = d.G.C.battleOf(me)
	if not b then return nil end
	wait_(function()
		if b.done then return true end
		local q = b.byUser[me.UserId]
		if how == "win" then b.enemy.hp = math.min(b.enemy.hp, 1) b.enemy.shield = 0 else b.enemy.hp = b.enemy.maxHp q.hp = q.maxHp end
		if b.phase == "player" and not q.mainDone then d.G.C.act(me, { action = "Basic", battleId = b.id }) end
		return b.done
	end, 200)
	return b
end
local function back()
	return wait_(function()
		if Con.moment() then return true end
		for _, x in { "Escolher", "Continuar", "Voltar ao mapa", "Fechar", "Pular" } do local k = d.findBtn(x) if k then d.click(k) end end
		return me:GetAttribute("InBattle") == nil and not I.blocked() and me:GetAttribute("Cinema") == nil
	end, 60)
end
Con.track("brasao")
me.slot.keep = { have = {}, offer = { "spark", "cat", "rush" }, wins = 0, picks = 1 } -- e há uma Lembrança para escolher na volta
d.go(me, WC.Posters.brasao.pos + V3.new(0, 3, 9)) run(2)
me.slot.keep.offer = {} push(d)
local l = svc.live(me).brasao
check("o botao comeca a luta", l ~= nil and d.trigger(l.c.prompt) == true) run(2)
local b = d.G.C.battleOf(me)
check("com a regra do cartaz", b ~= nil and b.spec.twist == "brasao")
check("na luta: sem plaquinha no mapa", b ~= nil and Con.window() == nil)
local gold0 = me.slot.gold
me.slot.keep.offer = { "spark", "cat", "rush" }
fight("win") back()
local t0 = wait_(function() return Con.moment() ~= nil end, 20)
check("de volta ao mapa, o carimbo", t0 ~= nil)
check("pago e guardado", me.slot.wanted.brasao == true and me.slot.gold >= gold0 + 80 and me.account.cosmetics.w_brasao == true)
check("a Lembranca espera", d.pg:FindFirstChild("Keepsakes") == nil and me:GetAttribute("Dialog") == true)
run(0.75) check("o carimbo bateu", named(d.pg.WantedGot, "Stamp") ~= nil and said(d, "CAPTURADO"))
run(0.9) check("premio e titulo na tela", said(d, "+80 ouro · +2 Selos · +") and said(d, " XP") and said(d, "Quase Terrível"))
audit(d, "carimbo") save(d, "carimbo")
local rest = wait_(function() return Con.moment() == nil end, 4)
check("menos de 3 segundos", rest ~= nil and rest + 1.65 < 3, rest)
check("a tela volta limpa", d.pg:FindFirstChild("WantedGot") == nil and me:GetAttribute("Dialog") == nil)
check("depois dele, a Lembranca", wait_(function() return d.pg:FindFirstChild("Keepsakes") ~= nil end, 6) ~= nil)
me.slot.keep = { have = { "spark", "cat", "rush", "echo", "hush" }, offer = {}, wins = 0, picks = 5 }
push(d) run(1.5) do local k = d.choice() if k then d.click(k) end end run(3)
check("a plaquinha do capturado some", not up(d) and Con.tracking() == nil)
errs("carimbo")
-- no mural: carimbado, e "De novo"
d.go(me, FRONT) run(2)
check("o papel do mural ganhou o carimbo", count(d.ws.WantedPapers, "Stamp") == 1)
Con.open() run(0.5) d.click(poster("brasao")) run(0.5)
check("na janela tambem, e conta", said(d, "1 de 8") and said(d, "De novo") and said(d, "revanche"))
audit(d, "capturado") save(d, "janela_capturado")
d.click(d.findBtn("^De novo")) run(2)
b = d.G.C.battleOf(me)
check("De novo comeca a luta e fecha a janela", b ~= nil and b.spec.twist == "brasao" and Con.window() == nil)
fight("win") back() run(3)
check("sem carimbo na revanche", Con.moment() == nil and count(d.pg, "WantedGot") == 0)
me.hear("Wanted", { s = "no", why = "far" }) run(0.5) check("recusa explica", said(d, "mais perto do mural"))
run(6) errs("de novo")
-- fugiu
Con.track("dorminhoco") d.go(me, WC.Posters.dorminhoco.pos + V3.new(0, 3, 9)) run(2)
l = svc.live(me).dorminhoco d.trigger(l.c.prompt) run(2)
d.G.C.leave(me) run(2) back() run(1.5)
d.go(me, WC.Posters.dorminhoco.pos + V3.new(0, 3, 14)) run(1.5)
check("fugiu: some do mapa e a plaquinha conta", up(d) and plateText(d):find("volta em %d+ s") ~= nil, up(d) and plateText(d))
check("nem desenho nem botao", (function() for _, x in Folk.views() do if x.id == "dorminhoco" and (x.hidden ~= true or x.me.bb.Enabled) then return false end end return true end)() and l.c.prompt.Enabled == false)
Con.track(nil)
-- recados tortos
for _, junk in { 7, "x", {}, { s = "got" }, { s = "got", id = "nada" }, { s = "rest", id = 3 }, { s = "no" }, { s = "rest", id = "brasao" } } do me.hear("Wanted", junk) run(0.2) end
run(4) check("recado torto nao trava a tela", Con.moment() == nil and me:GetAttribute("Dialog") == nil)
errs("torto")
-- com cena por cima o carimbo espera a vez
me:SetAttribute("Telling", true) me.hear("Wanted", { s = "got", id = "chumbo", gold = 200, seals = 3, title = "w_chumbo", n = 3 }) run(3)
check("espera a conversa", Con.moment() == nil) me:SetAttribute("Telling", nil) run(0.8) check("e entao bate", Con.moment() ~= nil)
me:SetAttribute("InBattle", "x") run(0.3) check("luta por cima: limpa", Con.moment() == nil and d.pg:FindFirstChild("WantedGot") == nil and me:GetAttribute("Dialog") == nil) me:SetAttribute("InBattle", nil) run(3)
-- menos efeitos
me.account.settings.lowFx = true me.account.settings.reducedFlash = true push(d) run(1)
d.go(me, FRONT) run(1.5)
a0 = Con.pinned()[2].part.CFrame run(1) check("menos efeitos: papel parado", (Con.pinned()[2].part.CFrame.Position - a0.Position).Magnitude < 1e-4)
Con.open() run(0.3) check("menos efeitos: a janela abre", Con.window() ~= nil and Tela.layout(d) ~= nil and Tela.shown(poster("brasao")) ~= nil) Con.close() run(0.5)
me.hear("Wanted", { s = "got", id = "espelho", gold = 200, seals = 3, title = "w_espelho", n = 8 }) run(1.6)
check("menos efeitos: o carimbo aparece", said(d, "CAPTURADO")) check("todos capturados: um aviso", wait_(function() return said(d, "aposentou") or said(d, "pendurou a pena") end, 6) ~= nil)
-- desligou: tudo sai
X.flags.set("Wanted", false) Con.track("gemeas") run(2)
check("chave desligada: sem papel, sem botao, sem plaquinha, sem criatura", #Con.pinned() == 0 and pp.Enabled == false and not up(d) and views() == 0)
Con.open() run(0.3) check("nem janela", Con.window() == nil)
X.flags.set("Wanted", true)
check("nada esquecido na tela", d.pg:FindFirstChild("WantedBoard") == nil and d.pg:FindFirstChild("WantedGot") == nil and me:GetAttribute("Dialog") == nil)
errs("fim")
-- foto do mural no mapa de verdade
if out then
	me.account.settings.lowFx = false me.slot.lume = 3 me.slot.wanted = { brasao = true, dorminhoco = true } push(d) d.go(me, FRONT) run(3)
	local map = vista.map(WB.Pos.X, WB.Pos.Z, 40)
	shoot("mural_perto", { eye = WB.Pos + V3.new(0, 7, 14), at = WB.Pos + V3.new(0, 4.2, 0) }, map)
	shoot("mural_praca", { eye = WB.Pos + V3.new(14, 15, 34), at = WB.Pos + V3.new(4, 3, 0) }, map)
	shoot("mural_noite", { eye = WB.Pos + V3.new(0, 7, 14), at = WB.Pos + V3.new(0, 4.2, 0), night = true }, map)
end

-- ===== cabe nas outras telas, com letra grande e em inglês =====
for _, c in { { "en", 1.3, 666, 374 }, { "pt", 1, 1334, 750 }, { "en", 1, 844, 390 }, { "pt", 1.3, 666, 374 } } do
	local lang, scale, w, h = c[1], c[2], c[3], c[4]
	local tag = ("%s_%d_%s"):format(lang, w, tostring(scale):gsub("%.", ""))
	d = device({ w = w, h = h, lit = 2 }) me = d.me
	me.account.settings.language, me.account.settings.textScale = lang, scale
	d.go(me, FRONT) run(1) push(d) me.slot.wanted = { gemeas = true } push(d) run(0.5)
	Con = d.req(d.top.Controllers.WantedController)
	Con.open() run(1)
	check(tag .. ": janela abre", Con.window() ~= nil)
	if Con.window() then
		for _, id in WC.Order do d.click(named(d.pg, "Poster_" .. id)) run(0.4) audit(d, tag .. " " .. id) end
		d.click(named(d.pg, "Poster_chumbo")) run(0.5) save(d, "janela_" .. tag .. (if w > 1000 then "_1334x750" else ""))
		Con.close() run(0.5)
	end
	for _, id in { "brasao", "escuro", "voce" } do Con.track(id) run(0.6) audit(d, "plaquinha " .. tag .. " " .. id) end
	me.hear("Wanted", { s = "got", id = "brasao", gold = 220, seals = 4, xp = 800, title = "w_brasao", n = 2 }) run(1.8)
	check(tag .. ": carimbo", Con.moment() ~= nil) audit(d, "carimbo " .. tag) save(d, "carimbo_" .. tag .. (if w > 1000 then "_1334x750" else ""))
	run(3) errs(tag)
end
print(("G3_mural_tela: %d ok, %d falhas"):format(ok, bad))
if bad > 0 then process.exit(1) end
