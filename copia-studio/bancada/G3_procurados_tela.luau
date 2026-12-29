--!nocheck
-- Obra G3: a tela das oito lutas do mural, com a tela e o servidor de verdade. Cada cartaz do começo ao fim em 666x374 e 1334x750: o PROCURADO entra e
-- sai sozinho, a plaquinha não encosta em nada, cada regra se vê, o Selo responde, "foi embora" não parece derrota, e nada sobra depois.
-- uso: lune run G3_procurados_tela [pasta de saída ou -] [cartaz]   (fotos: G3_procurados_foto.sh)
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
local Wanted
local function comeca(id, setup)
	local G = d.G
	Wanted = Wanted or G.W.req(G.W.node("ReplicatedStorage", "ReplicatedStorage", nil).Shared.Configs.Wanted)
	local w = Wanted.Posters[id]
	table.clear(heard)
	b = G.C.begin(d.all, { kind = "mob", species = w and w.species or "pluma", level = w and w.level or 6, twist = w and id or nil })
	assert(b, "não começou " .. id)
	d.sky = if id == "escuro" then { 26, 30, 62 } else nil
	for _, p in d.all do b.byUser[p.UserId].hp, b.byUser[p.UserId].maxHp = 9000, 9000 end
	b.enemy.hp, b.enemy.maxHp = 6000, 6000
	b.enemy.posture, b.enemy.maxPosture = 3000, 3000
	if b.tw and b.tw.pair then for _, t in b.tw.pair do t.hp, t.maxHp, t.posture, t.maxPosture = 6000, 6000, 3000, 3000 end end
	if setup then setup() end
	return b
end
local function ouviu(what, field) for _, ev in heard do if type(ev) == "table" and ev.type == "twist" and (field and ev[field] == what or not field and ev.what == what) then return ev end end return nil end
local function pronto() local r = wait(player, 40) wait(nil, 0.35) return r end
-- gasta o turno com um ataque e espera o próximo
local function turno(guard)
	pronto()
	d.guard = guard
	local t = b.turn
	d.press("Attack")
	wait(function() return b.done or b.turn > t and player() end, 60)
end
-- o que existe no mundo e na tela fora de uma luta: nada disto pode sobrar
local function sobras()
	local t = {}
	for _, x in d.ws:GetDescendants() do if x.Name:find("^Twist") then table.insert(t, x.Name) end end
	for _, x in d.pg:GetDescendants() do if x.Name == "Procurado" or x.Name == "FoiEmbora" or x.Name == "Twist" or x.Name == "Why" then table.insert(t, x.Name) end end
	return t
end
local function limpo(name)
	wait(nil, 1.5)
	local t = sobras()
	check(tag .. " " .. name .. ": nada sobrou", #t == 0 and not peek().active, table.concat(t, ",") .. " " .. tostring(peek().active))
	local TV = d.req(d.top.Lib.TwistView)
	check(tag .. " " .. name .. ": a tela esqueceu a luta", TV.on() == false)
end
local function said(txt) for _, l in d.pg:GetDescendants() do if (l.ClassName == "TextLabel" or l.ClassName == "TextButton") and type(l.Text) == "string" and l.Text:find(txt, 1, true) and shown(l) then return true end end return false end
local function noMundo(txt) for _, l in d.ws:GetDescendants() do if l.ClassName == "TextLabel" and type(l.Text) == "string" and l.Text:find(txt, 1, true) then return true end end return false end
local function cartaz() local g = d.pg:FindFirstChild("Combat") return g and g:FindFirstChild("Procurado") end
local function placa() local p = els().root and els().root:FindFirstChild("Twist") local s = "" if p then for _, l in p:GetDescendants() do if l.ClassName == "TextLabel" and shown(l) then s ..= l.Text .. " " end end end return s end

-- a abertura, igual para as oito
local function abertura(id)
	local w = Wanted.Posters[id]
	wait(function() return cartaz() ~= nil end, 6)
	local t0 = W.clock
	check(tag .. " " .. id .. ": o cartaz entrou", cartaz() ~= nil)
	wait(nil, 0.75)
	audit(id .. " cartaz") foto(id .. "_cartaz")
	check(tag .. " " .. id .. ": nome e regra no cartaz", said(w.name.pt) and said(w.rule.pt))
	local p = rect(cartaz())
	for _, k in { "b_attack", "b_cards", "b_aim", "b_tactic", "b_flask", "b_seal", "b_overdrive", "talkBtn" } do check(tag .. " " .. id .. ": o cartaz não tapa " .. k, not hits(p, rect(els()[k]))) end
	wait(function() return cartaz() == nil end, 6)
	local secs = W.clock - t0
	check(tag .. " " .. id .. ": some sozinho em 2 a 2,7 s", secs >= 2 and secs <= 2.75, secs)
	wait(nil, 0.4)
	check(tag .. " " .. id .. ": a plaquinha ficou no lugar", #placa() > 4, placa())
	pronto() wait(nil, 0.6)
	audit(id .. " turno") foto(id .. "_turno")
end
local function defesa(id, name, at)
	d.press("Attack") heard.seed = nil
	wait(function() return heard.seed ~= nil end, 15)
	wait(function() return peek().defense ~= nil or peek().mode == "defense" end, 5)
	local x = heard.seed.hits[1]
	wait(nil, math.max(0.02, x.CueMs / 1000 + (at or 0.25)))
	audit(id .. " " .. name) foto(id .. "_" .. name)
end

local CENA = {}
function CENA.brasao()
	local size = peek().view.enemySize
	b.enemy.hp = 6000 * b.tw.num.second + 3
	d.guard = "Parry"
	d.press("Attack")
	wait(function() return ouviu(2, "n") ~= nil end, 20)
	check(tag .. " brasao: letreiro da segunda", wait(function() return said("SEGUNDA FORMA!!") end, 3) ~= false and said("SEGUNDA FORMA!!"))
	wait(nil, 0.55) foto("brasao_segunda")
	pronto()
	check(tag .. " brasao: cresceu", math.abs(peek().view.enemySize / size - 1.15) < 0.02, peek().view.enemySize)
	audit("brasao 2") foto("brasao_2")
	b.enemy.hp = 6000 * b.tw.num.third + 3
	d.press("Attack")
	wait(function() return ouviu(3, "n") ~= nil end, 20)
	wait(function() return said("TERCEIRA FORMA!!!") end, 3)
	check(tag .. " brasao: letreiro da terceira", said("TERCEIRA FORMA!!!"))
	wait(nil, 0.5) foto("brasao_terceira")
	wait(nil, 0.9) foto("brasao_tropeco")
	pronto()
	check(tag .. " brasao: tropeçou (quebrado)", peek().state.enemy.broken == true)
	audit("brasao 3")
	b.enemy.hp = 1
	d.press("Attack")
	wait(function() return said("FORMA FINAL!!!!") end, 20)
	check(tag .. " brasao: letreiro da final", said("FORMA FINAL!!!!"))
	wait(nil, 0.6) foto("brasao_final")
	wait(nil, 0.95) foto("brasao_miudo") wait(nil, 0.5) foto("brasao_tombo")
	check(tag .. " brasao: ficou miúdo", peek().view.enemySize < 0.4 * size, peek().view.enemySize)
end
function CENA.gemeas()
	local v = peek().view
	local a = v.enemyPart
	d.guard = "Parry"
	local first = ouviu("swap")
	d.press("Attack")
	wait(function() return ouviu("swap") ~= first end, 40)
	wait(nil, 0.25) foto("gemeas_pulo")
	pronto() wait(nil, 0.4)
	check(tag .. " gemeas: a outra veio para a frente", peek().view.enemyPart ~= a)
	audit("gemeas 2") foto("gemeas_2")
	-- derruba a da frente
	b.enemy.hp = 1
	d.press("Attack")
	wait(function() for _, ev in heard do if type(ev) == "table" and ev.type == "nextFoe" then return true end end return false end, 30)
	check(tag .. " gemeas: avisa que falta uma", said("Falta uma! Corra!"))
	wait(nil, 0.25) foto("gemeas_falta_uma")
	pronto() wait(nil, 0.5)
	check(tag .. " gemeas: a caída diz quando levanta", placa():find("levanta em") ~= nil and noMundo("levanta em"), placa())
	audit("gemeas caida") foto("gemeas_caida")
	wait(nil, 0.1)
	turno("Parry")
	if not ouviu("rise") then d.press("Attack") wait(function() return ouviu("rise") ~= nil end, 40) end
	wait(nil, 0.3) foto("gemeas_levanta")
	check(tag .. " gemeas: levantou", ouviu("rise") ~= nil)
	pronto() audit("gemeas de pé")
	for _, t in b.tw.pair do t.hp = 1 end b.enemy.hp = 1
end
function CENA.dorminhoco()
	check(tag .. " dorminhoco: deitado", peek().view.enemyAn.base == "snooze", peek().view.enemyAn.base)
	for i = 1, 6 do if b.tw.asleep then turno("Parry") end end
	wait(nil, 0.15)
	check(tag .. " dorminhoco: acordou", ouviu("wake") ~= nil, b.turn .. " " .. tostring(b.tw.asleep) .. " " .. b.tw.left)
	wait(nil, 0.4) audit("dorminhoco acordado") foto("dorminhoco_acordado")
	defesa("dorminhoco", "golpe")
	for i = 1, 6 do if not ouviu("sleep") then turno("Parry") end end
	check(tag .. " dorminhoco: dormiu de novo", ouviu("sleep") ~= nil and peek().view.enemyAn.base == "snooze", peek().view.enemyAn.base)
	foto("dorminhoco_de_novo")
end
function CENA.atrasado()
	local seen = {}
	for i = 1, 8 do
		if b.done then break end
		pronto() wait(nil, 0.5)
		table.insert(seen, placa())
		local left = peek().state.twist.left if left <= 2 then audit("atrasado " .. left) foto("atrasado_" .. left) end
		d.guard = "Parry" d.press("Attack")
		local t = b.turn
		wait(function() return b.done or b.turn > t or ouviu("leave") end, 60)
		if ouviu("leave") then break end
	end
	check(tag .. " atrasado: a plaquinha contou", #seen >= 5 and seen[1] ~= seen[#seen], table.concat(seen, " / "))
	check(tag .. " atrasado: deu tchau", wait(function() return said("Tchau! Tô atrasado!") end, 3) ~= false and said("Tchau! Tô atrasado!"))
	wait(nil, 0.75) foto("atrasado_correndo")
	wait(function() return said("FOI EMBORA!") end, 8) wait(nil, 0.7)
	check(tag .. " atrasado: painel próprio, sem cara de derrota", said("FOI EMBORA!") and said("Nada foi perdido") and said("tentar de novo") and not said("Derrota"))
	audit("atrasado painel") foto("atrasado_painel")
	local bts = {}
	for _, x in d.buttons() do if Tela.rect[x] and shown(x) then table.insert(bts, d.textOf(x)) end end
	check(tag .. " atrasado: só um botão", #bts == 1 and bts[1]:find("Continuar") ~= nil, table.concat(bts, " | "))
	A.tap(d, "^Continuar")
	return true
end
function CENA.escuro()
	local floor
	for _, x in d.ws:GetDescendants() do if x.Name ~= "TwistPiece" and x.ClassName == "Part" and x.Parent.Name == "ArenaScene" and x.Size.X > 6 and x.Color then floor = x break end end
	check(tag .. " escuro: o cenário escureceu", floor and floor.Color.R + floor.Color.G + floor.Color.B < 0.6, floor and tostring(floor.Color))
	check(tag .. " escuro: diz o dano", placa():find("×0,8") ~= nil, placa())
	d.guard = nil
	defesa("escuro", "golpe") wait(nil, 0.35) foto("escuro_ja")
	pronto() d.guard = "Parry" d.press("Attack")
	wait(function() return ouviu("lit") ~= nil end, 30)
	wait(nil, 0.1) foto("escuro_clarao") wait(nil, 0.5)
	check(tag .. " escuro: o Parry acendeu", floor.Color.R + floor.Color.G + floor.Color.B > 0.6, tostring(floor.Color))
	pronto()
	check(tag .. " escuro: aceso, a plaquinha diz o dano", placa():find("×1,3") ~= nil, placa())
	audit("escuro aceso") foto("escuro_aceso")
	d.guard = nil
	for i = 1, 5 do if not ouviu("dark") then turno(nil) end end
	check(tag .. " escuro: apagou de novo", ouviu("dark") ~= nil)
	wait(nil, 1.4) check(tag .. " escuro: e a arena também", floor.Color.R + floor.Color.G + floor.Color.B < 0.6)
end
function CENA.chumbo()
	defesa("chumbo", "sobe", 0.5)
	check(tag .. " chumbo: subiu", (peek().view.lift or 0) > 0.8, peek().view.lift)
	pronto() d.guard = "Parry" d.press("Attack")
	wait(function() return heard.seed ~= nil and ouviu("crack") ~= nil end, 30)
	wait(function() return peek().defense == nil end, 3) wait(nil, 0.3)
	check(tag .. " chumbo: RACHOU com o número", placa():find("RACHOU") ~= nil and placa():find("-%d+") ~= nil, placa())
	audit("chumbo rachou") foto("chumbo_rachou")
	wait(nil, 3)
	check(tag .. " chumbo: volta a dizer a regra", placa():find("Um golpe") ~= nil, placa())
end
function CENA.espelho()
	local was = placa()
	d.guard = "Parry"
	d.press("Attack")
	wait(function() return ouviu("Fire", "element") or ouviu("Water", "element") or ouviu("Lightning", "element") or ouviu("Wind", "element") or ouviu("Earth", "element") end, 30)
	wait(nil, 0.47) foto("espelho_lampejo")
	pronto()
	check(tag .. " espelho: a plaquinha mudou e diz a fraqueza", placa() ~= was and placa():find("contra") ~= nil, was .. " / " .. placa())
	audit("espelho 2") foto("espelho_2")
end
function CENA.voce()
	local an = peek().view.enemyAn
	check(tag .. " voce: é o Treinador", an.spec.kind == "trainer")
	check(tag .. " voce: com a sua cara", an.spec.appearance ~= nil)
	d.press("Attack")
	wait(function() return ouviu("copy") ~= nil end, 30)
	wait(nil, 0.3)
	check(tag .. " voce: mostra o que vai repetir", noMundo("Ataque!"))
	audit("voce copia") foto("voce_copia")
	d.guard = "Parry" heard.seed = nil
	wait(function() return peek().defense ~= nil end, 8) wait(nil, 0.9) foto("voce_golpe")
	pronto()
	me.slot.flasks = 3 d.G.Data.push(me) b.byUser[me.UserId].hp = 5000
end

local IDS = { "brasao", "gemeas", "dorminhoco", "atrasado", "escuro", "chumbo", "espelho", "voce" }
for _, tela in { { 666, 374 }, { 1334, 750 } } do
	for _, id in IDS do
		if only and only ~= id then continue end
		if out and tela[1] .. "x" .. tela[2] ~= (process.env.TELA or "666x374") then continue end
		novo(tela[1], tela[2])
		local good, err = pcall(function()
			comeca(id)
			abertura(id)
			if id ~= "atrasado" then
				-- o Selo apagado responde com a piada
				check(tag .. " " .. id .. ": Selo apagado", said("Sem Selo"))
				local why = els().b_seal:FindFirstChild("Why")
				d.click(why) wait(nil, 0.3)
				check(tag .. " " .. id .. ": o Selo diz por quê", said("Selo não cola em cartaz.") or said("O Bento quer a culpada") or said("Prender em carta?"))
				if id == "brasao" then audit("selo") foto("selo") end
				wait(nil, 1.4)
			end
			local left = CENA[id]()
			if not left then
				-- vence de verdade
				if id ~= "brasao" then
					pronto() b.enemy.hp = 1 b.enemy.posture = 1
					if b.tw.pair then for _, t in b.tw.pair do t.hp = math.min(t.hp, 1) end end
					for _ = 1, 4 do if not heard.over then d.guard = "Parry" pronto() b.enemy.hp = 1 d.press("Attack") local t = b.turn wait(function() return heard.over or b.turn > t end, 40) end end
				end
				wait(function() return heard.over ~= nil end, 40)
				check(tag .. " " .. id .. ": venceu", heard.over and heard.over.win == true)
				wait(nil, 9)
				audit(id .. " resultado") foto(id .. "_resultado")
				for _ = 1, 4 do local x = d.findBtn("^Continuar") if x and peek().active then d.click(x) wait(nil, 1.6) end end
			end
			limpo(id)
		end)
		if not good then bad += 1 print("PAROU  " .. tag .. " " .. id .. "  " .. tostring(err)) end
		erros(tag .. " " .. id)
	end
end

if not only then
	-- ===== em grupo: os painéis dos outros e a plaquinha juntos =====
	for _, id in { "gemeas", "escuro", "voce", "espelho" } do
		novo(666, 374, 4)
		comeca(id) wait(nil, 4.5) pronto() wait(nil, 0.4)
		audit("grupo " .. id) foto("grupo_" .. id)
		for _, p in d.all do d.G.C.leave(p) end
		limpo("grupo " .. id) erros("grupo " .. id)
	end
	-- ===== sair no meio, perder, fugir, e outra luta logo em seguida =====
	for _, id in IDS do
		novo(666, 374)
		comeca(id) wait(nil, 0.9 + #id % 3 * 0.9) -- no meio do cartaz, da chegada...
		d.G.C.leave(me)
		limpo("sair no cartaz, " .. id)
		comeca(id) pronto() heard.seed = nil d.press("Attack")
		wait(function() return heard.seed ~= nil end, 15) wait(nil, 0.9) -- ... e no meio do golpe
		d.G.C.leave(me)
		limpo("sair no golpe, " .. id)
		-- perder
		comeca(id, function() b.enemy.hit = 99999 end) pronto() d.guard = nil
		for _ = 1, 8 do if not heard.over then b.byUser[me.UserId].hp = 1 b.byUser[me.UserId].shield = 0 d.press("Attack") local t = b.turn wait(function() return heard.over or b.turn > t and player() end, 40) end end
		check("perder, " .. id, heard.over and (heard.over.result == "Defeat" or heard.over.result == "Escaped"), heard.over and heard.over.result)
		wait(nil, 8)
		check("perder, " .. id .. ": a tela tem saída", d.findBtn("^Continuar") ~= nil or d.findBtn("^De novo") ~= nil or d.findBtn("^Voltar") ~= nil)
		-- direto para uma luta comum: nada do cartaz aparece nela
		d.G.C.leave(me) d.mod.CombatController.peek()
		local x = d.findBtn("^Continuar") or d.findBtn("^Voltar") if x then d.click(x) end
		limpo("depois de perder, " .. id)
		comeca("comum") pronto() wait(nil, 1)
		check("luta comum depois de " .. id .. ": sem cartaz, sem plaquinha, com Selo", #sobras() == 0 and not said("Sem Selo") and els().tw == nil, table.concat(sobras(), ","))
		audit("comum depois de " .. id)
		d.G.C.leave(me)
		limpo("comum depois de " .. id) erros("sequência " .. id)
	end
	-- ===== tocar no cartaz fecha na hora; "Menos clarão" e "Menos efeitos" =====
	for _, id in { "escuro", "brasao", "espelho", "chumbo" } do
		novo(666, 374, 1, { reducedFlash = true, lowFx = true })
		comeca(id) wait(function() return cartaz() ~= nil end, 6) wait(nil, 0.4)
		d.click(cartaz()) wait(nil, 0.5)
		check("tocou: o cartaz sai, " .. id, cartaz() == nil and #placa() > 4)
		turno("Parry") turno("Parry")
		d.G.C.leave(me) limpo("menos efeitos, " .. id) erros("menos efeitos " .. id)
	end
	-- ===== em inglês =====
	for _, id in IDS do
		novo(666, 374, 1, { language = "en" })
		comeca(id) wait(function() return cartaz() ~= nil end, 6) wait(nil, 0.75) audit("en " .. id .. " cartaz")
		wait(nil, 3) pronto() wait(nil, 0.4) audit("en " .. id)
		check("en " .. id .. ": Selo", said("No Seal"))
		d.G.C.leave(me) limpo("en " .. id) erros("en " .. id)
	end
	-- ===== um desenho quebrado de propósito não prende a luta =====
	for _, id in IDS do
		novo(666, 374)
		local Acts = d.req(d.top.Lib.TwistActs)
		for _, k in { "start", "refresh", "event", "step", "plate", "defer", "over", "stop", "spec" } do Acts.List[id][k] = function() error("quebrado de propósito") end end
		comeca(id) turno("Parry") turno("Parry")
		check("desenho quebrado, " .. id .. ": a luta anda", b.turn >= 3 and player(), b.turn)
		b.enemy.hp = 1 if b.tw.pair then for _, t in b.tw.pair do t.hp = 1 end end
		for _ = 1, 4 do if not heard.over then pronto() b.enemy.hp = 1 d.press("Attack") local t = b.turn wait(function() return heard.over or b.turn > t end, 40) end end
		wait(nil, 9)
		check("desenho quebrado, " .. id .. ": acaba e tem saída", heard.over ~= nil and d.findBtn("^Continuar") ~= nil)
		-- às vezes a carta de prêmio pede o próprio Continuar antes do painel
		for _ = 1, 3 do local x = d.findBtn("^Continuar") if x and peek().active then d.click(x) wait(nil, 1.6) end end
		limpo("quebrado " .. id)
		check("desenho quebrado, " .. id .. ": só avisos no registro", #K.errors == 0, K.errors[1] and (tostring(K.errors[1].err) .. tostring(K.errors[1].tb)))
		table.clear(K.errors) table.clear(d.warns)
	end
end
print(("G3_procurados_tela: %d ok, %d falhas"):format(ok, bad))
process.exit(if bad > 0 then 1 else 0)
