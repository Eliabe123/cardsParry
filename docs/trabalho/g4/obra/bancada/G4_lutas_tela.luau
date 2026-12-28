--!nocheck
-- Obra G4: as três lutas dos passos (cha, fila, pressa) com a tela e o servidor de verdade, do começo ao fim em 666x374 e 1334x750: quem ajuda está em
-- cena, cada regra se vê, o Selo diz a verdade, nada encosta na vida, nos botões nem no aviso do golpe, e nada sobra depois. Mais o baú e a derrota.
-- uso: lune run G4_lutas_tela [pasta de saída ou -] [cha|fila|pressa|resto]   (com pasta, grava as fotos em html; TELA=1334x750 troca a tela)
local process = require("@lune/process")
local A = require("./D_apoio")
for _, x in { "Lib/PixelFx", "Lib/ArenaScene" } do table.insert(A.Real, x) end
local W, K, Tela = A.W, A.K, A.Tela
local mundo = require("./G3_mundo3d")
local out, only = process.args[1], process.args[2]
if out == "-" then out = nil end
local ok, bad = 0, 0
local function check(name, cond, info) if cond then ok += 1 else bad += 1 print("FALHOU  " .. name .. "  |  " .. tostring(info)) end end
local function wait(fn, secs) return W.run(fn or function() return false end, secs) end
local d, me, b, spots, tag
local heard = {}
local function peek() return d.mod.CombatController.peek() end
local function els() return peek().els end
local function player() local p = peek() return p.mode == "player" and p.state and not p.state.you.mainDone and b.phase == "player" end
local function erros(name) for _, e in A.errors(d) do bad += 1 print("ERRO  " .. name .. "  " .. e) end table.clear(K.errors) table.clear(d.warns) end
local n = 0
local function foto(name)
	if not out or tag ~= (process.env.TELA or "666x374") then return end
	n += 1
	Tela.layout(d)
	A.save(d, ("%s/%02d_%s_%s.html"):format(out, n, name, tag), mundo(Tela, d))
end
local function hits(a, c) return a and c and a.x < c.x + c.w - 0.5 and c.x < a.x + a.w - 0.5 and a.y < c.y + c.h - 0.5 and c.y < a.y + a.h - 0.5 end
local function shown(o) while o and o.ClassName ~= "ScreenGui" do if o.Visible == false then return false end o = o.Parent end return o ~= nil end
local function rect(o) return o and shown(o) and Tela.rect[o] or nil end
-- medidas da tela inteira, e a plaquinha contra tudo o que fica perto dela
local function audit(name)
	Tela.layout(d)
	if peek().defense then check(tag .. " " .. name .. ": no golpe a plaquinha sai da frente", rect(els().root:FindFirstChild("Twist")) == nil) end
	for _, e in Tela.audit(d) do bad += 1 print("TELA  " .. tag .. " " .. name .. "  " .. e) end
	local e = els()
	local p = e.root and e.root:FindFirstChild("Twist")
	local r = rect(p)
	if not r then return end
	local v = d.cam.ViewportSize
	check(tag .. " " .. name .. ": plaquinha inteira na tela", r.x >= 0 and r.x + r.w <= v.X and r.y >= 0, r.x .. " " .. r.w)
	for _, k in { "top", "hpE", "weakE", "chipsE", "keeps", "party", "turn", "msg", "talkBtn", "b_attack", "b_cards", "b_seal", "b_flask", "b_aim", "b_tactic", "b_overdrive", "back", "actions", "you" } do
		local o = e[k]
		if type(o) == "table" and o.frame then o = o.frame end
		if o and type(o) ~= "number" and type(o) ~= "string" and type(o) ~= "table" and pcall(function() return o.ClassName end) then
			local q = rect(o)
			if q and o.ClassName ~= "Frame" and o.ClassName ~= "TextLabel" and o.ClassName ~= "TextButton" then q = nil end
			check(("%s %s: plaquinha não encosta em %s"):format(tag, name, k), not hits(r, q), q and ("%d,%d %dx%d contra %d,%d %dx%d"):format(r.x, r.y, r.w, r.h, q.x, q.y, q.w, q.h))
		end
	end
end
local function novo(w, h, people, o)
	math.randomseed(5)
	local ps = {}
	for i = 1, people or 1 do ps[i] = { level = 9, deck = { "gotinha", "bolha", "brasinha" }, past = "cacador", tutorialDone = true } end
	d = A.new({ players = ps, w = w, h = h, touch = w < 900 })
	tag = w .. "x" .. h
	if not rawget(d.ws, "BulkMoveTo") then rawset(d.ws, "BulkMoveTo", function(_, parts, cfs) for i, p in parts do p.CFrame = cfs[i] end end) end
	me = d.me
	for _, p in d.all do
		p.slot.tutorialDone = true p.slot.firstCaptureDone = true p.slot.seals = 9 p.slot.flasks = 3 p.slot.keep.picks = 1
		if o then for k, v in o do p.account.settings[k] = v end end
		d.G.Data.push(p)
	end
	table.clear(heard)
	d.Net.on("CombatJuiceFeedback", function(ev) table.insert(heard, ev) end)
	d.Net.on("CombatEnded", function(r) heard.over = r end)
	d.Net.on("CombatEnemyPatternSeed", function(s)
		heard.seed = s
		if d.guard then for _, x in s.hits do W.delay((x.ImpactMs - 60) / 1000, function() d.press(d.guard) end) end end
	end)
	wait(nil, 2)
	-- o Treinador de verdade no lugar do boneco de mentira
	local Real, HD = d.req(d.top.Lib.SpriteAnimator), d.req(d.top.Controllers.HD2D)
	HD.appearanceOf = function(p) return p.slot.trainer.appearance end
	for _, p in d.all do
		local r = HD.rig(p)
		local bb, an = Real.billboard(r.root, { kind = "trainer", appearance = p.slot.trainer.appearance }, 6.2, 0.1)
		r.root.Parent = d.ws bb.Parent = r.root r.anim = an
	end
	spots, b = K.arena(d.G), nil
	local walk = d.spotOf
	d.spotOf = function(id) return b and spots(b)(id) or walk(id) end
end
local shared, Steps
local FOE = { cha = { "fagulha", 4 }, fila = { "cascalho", 5 }, pressa = { "zunido", 8 } }
local function comeca(id, o)
	o = o or {}
	local G = d.G
	shared = G.W.node("ReplicatedStorage", "ReplicatedStorage", nil).Shared
	Steps = G.W.req(shared.Configs.Steps)
	table.clear(heard)
	local foe = FOE[id] or { o.species or "pluma", 6 }
	b = G.C.begin(o.who or d.all, { kind = "mob", species = foe[1], level = foe[2], elite = o.elite, twist = FOE[id] and id or nil, retry = true })
	assert(b, "não começou " .. id)
	for _, p in b.participants do p.hp, p.maxHp = 9000, 9000 end
	for _, e in if b.tw and b.tw.line then b.tw.line else { b.enemy } do e.hp, e.maxHp, e.posture, e.maxPosture = 6000, 6000, 3000, 3000 end
	return b
end
local function ouviu(what, field, value) for _, ev in heard do if type(ev) == "table" and ev.type == "twist" and ev.what == what and (not field or ev[field] == value) then return ev end end return nil end
local function pronto() local r = wait(player, 40) wait(nil, 0.35) return r end
local function turno(guard)
	pronto()
	d.guard = guard
	local t = b.turn
	d.press("Attack")
	wait(function() return b.done or b.turn > t and player() end, 60)
end
local function sobras()
	local t = {}
	for _, root in { d.ws, d.pg } do for _, x in root:GetDescendants() do if x.Name:find("^Twist") or x.Name == "Procurado" or x.Name == "Why" then table.insert(t, x.Name) end end end
	return t
end
local function limpo(name)
	wait(nil, 1.5)
	local t = sobras()
	check(tag .. " " .. name .. ": nada sobrou", #t == 0 and not peek().active, table.concat(t, ",") .. " " .. tostring(peek().active))
	local TV = d.req(d.top.Lib.TwistView)
	check(tag .. " " .. name .. ": a tela esqueceu a luta", TV.on() == false and TV.isStep() == false)
end
local function said(txt) for _, l in d.pg:GetDescendants() do if (l.ClassName == "TextLabel" or l.ClassName == "TextButton") and type(l.Text) == "string" and l.Text:find(txt, 1, true) and shown(l) then return true end end return false end
local function ouvido(txt, secs) return wait(function() return said(txt) end, secs or 4) ~= false and said(txt) end
-- números e gritos moram no mundo
local function noAr(txt, secs)
	local function tem() for _, l in d.ws:GetDescendants() do if l.ClassName == "TextLabel" and l.Text == txt then return true end end return false end
	wait(tem, secs or 1) return tem()
end
local function placa() local p = els().root and els().root:FindFirstChild("Twist") local s = "" if p then for _, l in p:GetDescendants() do if l.ClassName == "TextLabel" and shown(l) then s ..= l.Text .. " " end end end return s end
local function peca(nome) for _, x in d.ws:GetDescendants() do if x.Name == nome then return x end end return nil end
local function balao() return els().root and els().root:FindFirstChild("TwistBubble") end
-- o balão do Nilo não encosta na vida, na plaquinha, no grupo nem nos botões
local function auditBalao(name)
	Tela.layout(d)
	local q = rect(balao())
	check(tag .. " " .. name .. ": o balão está na tela", q ~= nil and q.x >= 0 and q.x + q.w <= d.cam.ViewportSize.X and q.y >= 0, q and q.x)
	local e = els()
	for _, k in { "top", "party", "b_attack", "b_cards", "b_seal", "b_flask", "b_aim", "b_tactic", "b_overdrive", "back" } do
		local o = e[k]
		if type(o) == "table" and o.frame then o = o.frame end
		if o and pcall(function() return o.ClassName end) then local r = rect(o) check(tag .. " " .. name .. ": o balão não encosta em " .. k, not hits(q, r), r and q and ("%d,%d %dx%d"):format(q.x, q.y, q.w, q.h)) end
	end
	check(tag .. " " .. name .. ": nem na plaquinha", not hits(q, rect(e.root:FindFirstChild("Twist"))))
end
-- no golpe, até o meio do aviso
local function defesa(id, name, at)
	pronto() d.press("Attack") heard.seed = nil
	wait(function() return heard.seed ~= nil end, 15)
	wait(function() return peek().defense ~= nil end, 5)
	wait(nil, math.max(0.02, heard.seed.hits[1].CueMs / 1000 + (at or 0.25)))
	audit(id .. " " .. name) foto(id .. "_" .. name)
end
local function abertura(id)
	wait(nil, 1.3) foto(id .. "_chegada")
	check(tag .. " " .. id .. ": sem cartaz", not said("PROCURADO") and d.pg:FindFirstChild("Combat"):FindFirstChild("Procurado") == nil)
	pronto() wait(nil, 0.6)
	check(tag .. " " .. id .. ": a frase da regra", said(Steps.Fights[id].rule.pt), els().hint and els().hint.Text)
	check(tag .. " " .. id .. ": a plaquinha está no lugar", #placa() > 4, placa())
	audit(id .. " turno") foto(id .. "_turno")
end
local function selo(id, livre)
	local why = els().b_seal:FindFirstChild("Why")
	if livre then check(tag .. " " .. id .. ": o Selo é o de sempre", not said("Sem Selo") and not said("Só a última") and why and why.Visible == false and peek().state.sealOk == true, els().b_seal.Text)
	else
		check(tag .. " " .. id .. ": Selo só na última", said("Só a última") and why.Visible == true)
		d.click(why) wait(nil, 0.3)
		check(tag .. " " .. id .. ": e diz por quê", said("Só a última entra na carta.") or said("Selo? Só na última."))
		audit(id .. " selo") foto(id .. "_selo") wait(nil, 1.4)
	end
end
local function vence(id, base)
	local t0 = W.clock
	for _ = 1, 5 do if not heard.over then pronto() b.enemy.hp = 1 d.guard = "Parry" d.press("Attack") local t = b.turn wait(function() return heard.over or b.turn > t end, 40) end end
	check(tag .. " " .. id .. ": venceu", heard.over and heard.over.win == true)
	wait(nil, 0.75) foto(id .. "_queda")
	check(tag .. " " .. id .. ": quem ajuda comemora", base == nil or base(), "")
	wait(nil, 0.85) foto(id .. "_festa")
	wait(nil, 7)
	audit(id .. " resultado") foto(id .. "_resultado")
	check(tag .. " " .. id .. ": o painel da vitória abriu", d.findBtn("^Continuar") ~= nil)
	for _ = 1, 4 do local x = d.findBtn("^Continuar") if x and peek().active then d.click(x) wait(nil, 1.6) end end
end
local function perde()
	d.guard = nil
	for _ = 1, 8 do if not heard.over then pronto() for _, p in b.participants do p.hp, p.shield = 1, 0 end b.enemy.hit = 99999 d.press("Attack") local t = b.turn wait(function() return heard.over or b.turn > t and player() end, 40) end end
	return heard.over and heard.over.result
end
local function feito(name) return function(e) bad += 1 print("PAROU  " .. name .. "  " .. tostring(e)) end end

local CENA = {}
function CENA.cha()
	local v = peek().view
	selo("cha", true)
	check(tag .. " cha: Dona Cida está em cena, de chaleira na mão", peca("TwistKettle") ~= nil)
	check(tag .. " cha: a placa conta as rodadas", placa():find("Chá da Dona Cida em 1") ~= nil, placa())
	defesa("cha", "golpe")
	wait(function() return ouviu("tea") ~= nil end, 30)
	check(tag .. " cha: o letreiro", ouvido("Dona Cida joga chá!", 1))
	wait(nil, 0.1) foto("cha_impulso") wait(nil, 0.4) foto("cha_voo")
	check(tag .. " cha: a xícara está no ar", (function() for _, x in d.pg:GetDescendants() do if x.Name == "TwistFly" then return true end end return false end)())
	check(tag .. " cha: ainda seca", peca("TwistDrops").Enabled == false)
	wait(nil, 0.55) foto("cha_molhou")
	check(tag .. " cha: molhou, com o sinal de golpe fraco", peca("TwistDrops").Enabled == true and peca("TwistTag").Enabled == true)
	pronto() wait(nil, 0.5) audit("cha fraco") foto("cha_fraco")
	check(tag .. " cha: a placa diz golpe fraco", placa():find("Golpe fraco") ~= nil and placa():find("2") ~= nil, placa())
	defesa("cha", "golpe_fraco")
	check(tag .. " cha: no golpe o sinal sai de cima do aviso", peca("TwistTag").Enabled == false and peca("TwistDrops").Enabled == true)
	pronto()
	check(tag .. " cha: passou o golpe, secou", peca("TwistDrops").Enabled == false)
	d.guard = "Parry" d.press("Attack")
	wait(function() return ouviu("sugar") ~= nil end, 30)
	check(tag .. " cha: TOMA! Com açúcar!", noAr("TOMA! Com açúcar!"))
	check(tag .. " cha: o número do açúcar", noAr("30")) foto("cha_acucar")
	for _ = 1, 6 do if b.turn < 7 then turno("Parry") end end
	pronto()
	check(tag .. " cha: depois do último, a placa fala do açúcar", placa():find("O chá acabou") ~= nil, placa())
	audit("cha sem chá") foto("cha_sem_cha")
	vence("cha", function() return peca("TwistDrops").Enabled == false end)
	return v
end
function CENA.fila()
	selo("fila", false)
	check(tag .. " fila: três caras na placa, faltam 3", #els().root.Twist:GetDescendants() > 20 and placa():find("Faltam 3") ~= nil, placa())
	-- o ataque é de propósito demorado: o Nilo fala sem ninguém correr
	check(tag .. " fila: o Nilo dá a dica", wait(function() return balao() ~= nil end, 8) ~= false and balao() ~= nil)
	wait(nil, 1.6) auditBalao("fila dica 1") foto("fila_dica_1")
	defesa("fila", "golpe")
	check(tag .. " fila: no golpe o balão sai", balao() == nil)
	for at = 2, 3 do
		pronto()
		local old = peek().view.enemyPart
		heard.nextFoe = nil
		b.enemy.hp = 1 d.guard = "Parry" d.press("Attack")
		wait(function() return ouviu("foe", "at", at) ~= nil end, 30)
		local t0 = W.clock
		check(tag .. " fila: o letreiro de quantas faltam, " .. at, ouvido(if at == 2 then "Faltam 2!" else "Última!", 1))
		wait(nil, 0.25) foto("fila_cai_" .. at)
		wait(function() return peek().view.enemyPart ~= old end, 3)
		local secs = W.clock - t0
		check(tag .. " fila: a próxima entra em 0,6 s", secs > 0.45 and secs < 0.8, secs)
		wait(nil, 0.2) foto("fila_pulo_" .. at)
		local v = peek().view
		check(tag .. " fila: vem pelo ar", v.enemyPart.Position.X < v.enemyHome.X - 0.5, v.enemyPart.Position.X - v.enemyHome.X)
		wait(nil, 0.3) foto("fila_cai_no_chao_" .. at)
		if at == 3 then wait(nil, 0.1) foto("fila_escorrega") end
		pronto()
		check(tag .. " fila: chegou ao lugar", math.abs(v.enemyPart.Position.X - v.enemyHome.X) < 0.1 and v.enemyAn.spec.species == b.enemy.species, v.enemyAn.spec.species)
		check(tag .. " fila: a caída riscada", (function() local k = 0 for _, x in els().root.Twist:GetDescendants() do if x.Name == "Risco" then k += 1 end end return k end)() == (at - 1) * 2)
		check(tag .. " fila: dica " .. at, wait(function() return balao() ~= nil end, 8) ~= false and balao() ~= nil)
		wait(nil, 1.4) auditBalao("fila dica " .. at) audit("fila " .. at) foto("fila_dica_" .. at)
		wait(function() return balao() == nil end, 9)
		check(tag .. " fila: o balão sai sozinho e a mensagem volta", balao() == nil and els().banner.Visible == true)
	end
	wait(nil, 0.3)
	selo("fila", true)
	vence("fila")
end
function CENA.pressa()
	selo("pressa", true)
	check(tag .. " pressa: riscos de vento", peca("TwistWind") ~= nil and peca("TwistWind").Enabled == true)
	local bb = peek().view.enemyPart:FindFirstChildOfClass("BillboardGui")
	local lo, hi = 99, -99
	wait(function() local x = bb.StudsOffset.X lo, hi = math.min(lo, x), math.max(hi, x) return false end, 1)
	check(tag .. " pressa: treme no lugar", hi - lo > 0.05 and hi - lo < 2, hi - lo)
	pronto() d.press("Attack") heard.seed = nil
	wait(function() return ouviu("rush") ~= nil end, 20)
	wait(nil, 0.12) foto("pressa_vrum")
	wait(function() return heard.seed ~= nil and peek().defense ~= nil end, 10)
	wait(nil, heard.seed.hits[1].CueMs / 1000 + 0.05)
	check(tag .. " pressa: no aviso ele está firme", math.abs(bb.StudsOffset.X) < 0.02, bb.StudsOffset.X)
	audit("pressa golpe") foto("pressa_golpe")
	turno("Parry") pronto() audit("pressa 2")
	vence("pressa")
end

local IDS = { "cha", "fila", "pressa" }
for _, tela in { { 666, 374 }, { 1334, 750 } } do
	for _, id in IDS do
		if only and only ~= id then continue end
		if out and tela[1] .. "x" .. tela[2] ~= (process.env.TELA or "666x374") then continue end
		novo(tela[1], tela[2])
		xpcall(function() comeca(id) abertura(id) CENA[id]() limpo(id) end, feito(tag .. " " .. id))
		erros(tag .. " " .. id)
	end
end

if not only or only == "resto" then
	-- ===== em dupla e em grupo de quatro, com a lista do grupo na tela =====
	for _, id in IDS do
		for _, people in { 2, 4 } do
			novo(666, 374, people)
			xpcall(function()
				comeca(id) wait(nil, 2) pronto() wait(nil, 0.5)
				audit("grupo de " .. people .. " " .. id) foto("grupo" .. people .. "_" .. id)
				if id == "fila" then wait(function() return balao() ~= nil end, 8) wait(nil, 1) auditBalao("grupo de " .. people) foto("grupo" .. people .. "_fila_dica") end
				for _, p in d.all do d.G.C.leave(p) end
				limpo("grupo " .. id)
			end, feito("grupo " .. id)) erros("grupo " .. id)
		end
	end
	-- ===== chegar no meio: assistindo, com a regra já andando; e entrando na 1ª rodada =====
	for _, id in IDS do
		novo(666, 374, 2)
		xpcall(function()
			local other = d.all[2]
			comeca(id, { who = { other } })
			if id == "cha" then wait(function() return b.phase == "player" end, 20) b.tw.weak = true
			elseif id == "fila" then
				wait(function() return b.phase == "player" end, 20)
				b.enemy.hp = 1
				d.G.handlers.CombatAction(other, { action = "Basic", battleId = b.id })
				wait(function() return b.tw.at == 2 and b.phase == "player" end, 20)
			end
			d.G.C.watch(me, b)
			wait(function() return peek().watching end, 5) wait(nil, 2.5)
			audit("assistindo " .. id) foto("assistindo_" .. id)
			if id == "cha" then check("assistindo cha: já chega molhada", peca("TwistDrops").Enabled == true and placa():find("Golpe fraco") ~= nil, placa()) end
			if id == "fila" then check("assistindo fila: a 1ª já está riscada, e a 2ª em campo", placa():find("Faltam 2") ~= nil and peek().view.enemyAn.spec.species == "raiz", placa()) end
			if id == "pressa" then check("assistindo pressa: a placa", placa():find("Com pressa") ~= nil, placa()) end
			d.G.C.unwatch(me) d.G.C.leave(other)
			wait(nil, 1) for _ = 1, 2 do local x = d.findBtn("^Continuar") or d.findBtn("^Voltar") or d.findBtn("^Sair") if x and peek().active then d.click(x) wait(nil, 1.5) end end
			limpo("assistir " .. id)
			-- entrar na luta do outro
			comeca(id, { who = { other } })
			local C = b.arenaInfo.center
			local V3 = require("@lune/roblox").Vector3
			for k, p in { V3.new(-8.5, 3.8, 0), V3.new(-19.2, 3.8, 0) } do b.arenaInfo.spots[k] = C + p end
			wait(nil, 1.5)
			check("entrar " .. id .. ": deixa entrar", d.G.C.join(me, b))
			pronto() wait(nil, 0.8)
			check("entrar " .. id .. ": a regra está na tela", #placa() > 4, placa())
			audit("entrou " .. id) foto("entrou_" .. id)
			for _, p in d.all do d.G.C.leave(p) end
			limpo("entrar " .. id)
		end, feito("chegar no meio " .. id)) erros("chegar no meio " .. id)
	end
	-- ===== sair no meio, perder, tentar de novo, e luta comum em seguida =====
	for i, id in IDS do
		novo(666, 374)
		xpcall(function()
			comeca(id) wait(nil, 0.5 + i * 0.4) d.G.C.leave(me) limpo("sair na chegada, " .. id)
			comeca(id) pronto() heard.seed = nil d.press("Attack")
			wait(function() return heard.seed ~= nil end, 15) wait(nil, 0.9) d.G.C.leave(me) limpo("sair no golpe, " .. id)
			if id == "fila" then -- no meio da troca
				comeca(id) pronto() b.enemy.hp = 1 d.press("Attack") wait(function() return ouviu("foe", "at", 2) ~= nil end, 20) wait(nil, 0.7) d.G.C.leave(me) limpo("sair na troca")
			elseif id == "cha" then -- com a xícara no ar
				comeca(id) turno("Parry") d.G.C.leave(me) limpo("sair molhada")
				comeca(id) pronto() d.press("Attack") wait(function() return ouviu("tea") ~= nil end, 40) wait(nil, 0.6) d.G.C.leave(me) limpo("sair com a xícara no ar")
			end
			comeca(id) check("perder, " .. id, perde() == "Defeat", heard.over and heard.over.result)
			if i == 1 then me.hear("Step", { id = "socorro", what = "lost", how = "Defeat", tired = 1 }) end -- antes do painel
			wait(nil, 8)
			local re = d.findBtn("^Tentar de novo") or d.findBtn("^De novo")
			check("perder, " .. id .. ": chama de volta na hora", re ~= nil)
			check("perder, " .. id .. ": sem a palavra treino", not said("treino") and not said("Treino") and not said("Treine") and not said("treine"))
			if i == 1 then check("cansada antes do painel", said("Ela está mais cansada agora"))
			else
				check("perder, " .. id .. ": convite", said("Ela continua lá"))
				me.hear("Step", { id = "arvore", what = "lost", how = "Defeat", tired = 2 }) wait(nil, 0.2)
				check("cansada com o painel aberto, " .. id, said("Ela está mais cansada agora"))
			end
			audit("derrota " .. id) foto("derrota_" .. id)
			d.G.C.leave(me)
			local x = d.findBtn("^Voltar") or d.findBtn("^Continuar") if x then d.click(x) end
			limpo("depois de perder, " .. id)
			comeca("comum") pronto() wait(nil, 1)
			check("luta comum depois de " .. id .. ": limpa, com Selo", #sobras() == 0 and not said("Sem Selo") and not said("Só a última") and els().tw == nil, table.concat(sobras(), ","))
			d.G.C.leave(me) limpo("comum depois de " .. id)
		end, feito("sequência " .. id)) erros("sequência " .. id)
	end
	-- ===== menos clarão e menos efeitos; inglês =====
	for _, o in { { reducedFlash = true, lowFx = true }, { language = "en" } } do
		for _, id in IDS do
			local en = o.language == "en"
			novo(666, 374, 1, o)
			xpcall(function()
				comeca(id) pronto() wait(nil, 0.6) audit((if en then "en " else "menos efeitos ") .. id)
				if en then
					check("en " .. id .. ": a regra", said(Steps.Fights[id].rule.en), els().hint.Text)
					if id == "fila" then check("en fila: Selo", said("Last one only")) wait(function() return balao() ~= nil end, 8) wait(nil, 1.6) auditBalao("en fila") end
					foto("en_" .. id)
				end
				turno("Parry") wait(nil, 0.4) audit((if en then "en 2 " else "menos efeitos 2 ") .. id)
				if id == "fila" then b.enemy.hp = 1 turno("Parry") check("fila anda, " .. tag, b.tw.at == 2) audit("fila 2") end
				d.G.C.leave(me) limpo((if en then "en " else "menos efeitos ") .. id)
			end, feito("opções " .. id)) erros("opções " .. id)
		end
	end
	-- ===== presa na carta: a cena do Selo é a de sempre, sem a queda por cima =====
	for _, id in { "cha", "pressa" } do
		novo(666, 374)
		xpcall(function()
			comeca(id) pronto()
			b.enemy.hp, b.enemy.broken, b.enemy.breakSkips = 1, true, 9
			for _ = 1, 8 do if not b.done then pronto() me.slot.seals = 9 d.press("Seal") local t = b.turn wait(function() return b.done or b.turn > t and player() end, 30) end end
			wait(function() return heard.over ~= nil end, 10)
			check("presa, " .. id, heard.over and heard.over.result == "Captured", heard.over and heard.over.result)
			wait(nil, 1) foto("presa_" .. id) wait(nil, 9)
			check("presa, " .. id .. ": tem saída", d.findBtn("^Continuar") ~= nil)
			for _ = 1, 5 do local x = d.findBtn("^Continuar") if x and peek().active then d.click(x) wait(nil, 1.6) end end
			d.G.C.leave(me) limpo("presa " .. id)
		end, feito("presa " .. id)) erros("presa " .. id)
	end
	-- ===== a Elite do baú: só o banco dela, que abre quando ela cai =====
	novo(666, 374)
	xpcall(function()
		local SR = d.req(d.G.W.node("ReplicatedStorage", "ReplicatedStorage", nil).Shared.Logic.StepRules)
		local was = SR.current
		SR.current = function() return "bau" end
		comeca("bau", { species = "pedraio", elite = "Swift" }) pronto() wait(nil, 0.6)
		check("baú: está atrás dela, sem plaquinha", peca("TwistPiece") ~= nil and els().root:FindFirstChild("Twist") == nil)
		audit("bau") foto("bau")
		for _ = 1, 4 do if not heard.over then pronto() b.enemy.hp = 1 d.press("Attack") local t = b.turn wait(function() return heard.over or b.turn > t end, 40) end end
		wait(nil, 0.7) foto("bau_abre") wait(nil, 8)
		for _ = 1, 4 do local x = d.findBtn("^Continuar") if x and peek().active then d.click(x) wait(nil, 1.6) end end
		limpo("baú")
		comeca("comum") pronto() check("outra luta no mesmo passo: sem baú", peca("TwistPiece") == nil) d.G.C.leave(me) limpo("depois do baú")
		SR.current = was
	end, feito("baú")) erros("baú")
	-- ===== um desenho quebrado de propósito não prende a luta =====
	for _, id in IDS do
		novo(666, 374)
		xpcall(function()
			local Acts = d.req(d.top.Lib.TwistActs)
			for _, k in { "start", "refresh", "event", "step", "plate", "over" } do Acts.List[id][k] = function() error("quebrado de propósito") end end
			comeca(id) turno("Parry") turno("Parry")
			check("desenho quebrado, " .. id .. ": a luta anda", b.turn >= 3 and player(), b.turn)
			for _ = 1, 6 do if not heard.over then pronto() b.enemy.hp = 1 d.press("Attack") local t = b.turn wait(function() return heard.over or b.turn > t and player() end, 40) end end
			wait(nil, 9)
			check("desenho quebrado, " .. id .. ": acaba e tem saída", heard.over ~= nil and d.findBtn("^Continuar") ~= nil)
			if d.findBtn("^Continuar") then d.click(d.findBtn("^Continuar")) end
			limpo("quebrado " .. id)
			check("desenho quebrado, " .. id .. ": só avisos no registro", #K.errors == 0, K.errors[1] and (tostring(K.errors[1].err) .. tostring(K.errors[1].tb)))
		end, feito("quebrado " .. id))
		table.clear(K.errors) table.clear(d.warns)
	end
end
-- ===== o que a revisão achou: a última pancada na hora do chá, a derrota no começo da fila e a letra grande =====
if not only or only == "revisao" then
	novo(666, 374)
	xpcall(function()
		-- a xícara está no ar e a pessoa já derruba a Fagulha: ela cai seca, sem sinal de golpe fraco no ar vazio
		comeca("cha") pronto() d.guard = "Parry" d.press("Attack")
		wait(function() return ouviu("tea") ~= nil and player() end, 40)
		b.enemy.hp = 1 d.guard = nil d.press("Attack")
		check("chá e a última pancada: acabou com a xícara no ar", wait(function() return heard.over ~= nil end, 1.2) ~= false and heard.over ~= nil)
		local molhada = false
		for _ = 1, 40 do wait(nil, 0.1) local a, c = peca("TwistDrops"), peca("TwistTag") if a and a.Enabled or c and c.Enabled then molhada = true end end
		check("chá e a última pancada: ninguém fica com GOLPE FRACO", not molhada)
		foto("cha_ultima")
		wait(nil, 5) for _ = 1, 4 do local x = d.findBtn("^Continuar") if x and peek().active then d.click(x) wait(nil, 1.6) end end
		limpo("chá e a última pancada")
		-- perdeu para a primeira das três, quase no fim da vida dela: não faltou "só" isso
		comeca("fila") pronto() b.enemy.hp = 600 check("fila perdida", perde() == "Defeat") wait(nil, 8)
		check("fila perdida: não diz que faltou só um pouco", not said("Faltou só"))
		check("fila perdida: conta as que faltam", said("Ainda faltavam 3"))
		audit("fila perdida") foto("fila_perdida") d.G.C.leave(me) local x = d.findBtn("^Voltar") if x then d.click(x) end limpo("fila perdida")
	end, feito("revisão")) erros("revisão")
	for _, lang in { "pt", "en" } do for _, id in IDS do
		novo(666, 374, 1, { textScale = 1.3, language = lang })
		tag = "666x374 1.3 " .. lang
		xpcall(function()
			comeca(id) pronto() wait(nil, 0.6) audit(id)
			if id == "fila" then wait(function() return balao() ~= nil end, 8) wait(nil, 1.6) auditBalao("fila dica") end
			turno("Parry") pronto() wait(nil, 0.4) audit(id .. " 2")
			if id == "fila" then b.enemy.hp = 1 turno("Parry") pronto() b.enemy.hp = 1 turno("Parry") pronto() audit("fila 3") wait(function() return balao() ~= nil end, 8) wait(nil, 1.6) auditBalao("fila dica 3") end
			perde() wait(nil, 8) audit(id .. " derrota")
			d.G.C.leave(me)
		end, feito(tag .. id)) erros(tag .. id)
	end end
end
print(("G4_lutas_tela: %d ok, %d falhas"):format(ok, bad))
process.exit(if bad > 0 then 1 else 0)
