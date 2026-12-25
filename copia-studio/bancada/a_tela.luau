--!nocheck
-- A tela da luta de verdade (CombatController, Coach) contra o servidor de verdade: aula, avisos rápidos, pedido para entrar, assistir, quem caiu.
local process = require("@lune/process")
local K = require("./cliente")
local W, L = K.W, K.L
local G = L.new((process.env.SIM or ".."))
local spotOf = K.arena(G)
local ok, bad = 0, {}
local function check(name, cond, extra) if cond then ok += 1 else table.insert(bad, name .. (if extra ~= nil then "  -> " .. tostring(extra) else "")) end end
local function wait(fn, secs) return W.run(fn or function() return false end, secs) end
local function count(d, kind, a) local n = 0 for _, e in d.log do if e.kind == kind and (a == nil or e[1] == a) then n += 1 end end return n end
local function textIn(d, gui, pattern) local g = d.pg:FindFirstChild(gui) if not g then return nil end for _, x in g:GetDescendants() do if (x.ClassName == "TextLabel" or x.ClassName == "TextButton") and tostring(x.Text):find(pattern) then return x end end return nil end
local function start(ps, spec, opts)
	W.reset()
	K.stopFrames() K.frames(60)
	local ds = {}
	for i, p in ps do ds[i] = K.device(G, p, ps, opts) end
	local b = G.C.begin(ps, spec)
	for _, d in ds do d.spotOf = spotOf(b) end
	return b, ds
end
local function over(ps) for _, p in ps do if G.C.battleOf(p) then G.C.leave(p) end end wait(nil, 1) end
-- defende sozinho, na hora certa
local function auto(d, how) d.Net.on("CombatEnemyPatternSeed", function(s) if s.nonce == "" then return end for _, h in s.hits do W.delay((h.ImpactMs - 70) / 1000, function() d.press(how()) end) end end) end

-- ===== aula: professor, Esquiva, segundo inimigo, Parry, captura =====
do
	local p = G.player({ level = 1 })
	p.slot.firstCaptureDone = false p.slot.seals = 2
	local b, ds = start({ p }, { kind = "mob", species = "pluma", level = 1, firstStrike = true, tutorial = true })
	local d = ds[1]
	d.req(d.top.Controllers.Coach).start()
	-- o professor liga com o aviso de começo, que chega depois
	local said = {}
	local function listen() local l = textIn(d, "Coach", "%a") if l and l.Text ~= said[#said] then table.insert(said, l.Text) end W.delay(0.1, listen) end
	listen()
	auto(d, function() return if b.wave == 1 then "Dodge" else "Parry" end)
	local done = false
	d.Net.on("CombatEnded", function(r) done = true d.over = r end)
	local t0 = W.clock
	local function think()
		if done then return end
		local s = d.Combat.peek()
		if s.mode == "qte" then d.press("Confirm")
		elseif s.mode == "player" and s.state and not s.state.you.mainDone then
			local box = said[#said] or ""
			-- a pessoa faz o que o balão manda
			if box:find("Selo") then d.press("Seal") elseif box:find("numa técnica") then d.press("Cards") elseif box:find("Escolha uma") then d.press("Slot1") else d.press("Attack") end
		end
		W.delay(1.2, think)
	end
	W.delay(2, think)
	wait(function() return done end, 300)
	local all = table.concat(said, " | ")
	check("aula: termina", done, all)
	check("aula: ensina a Esquiva primeiro", (all:find("ESQUIVA") or 1e9) < (all:find("PARRY") or 0), all)
	check("aula: ensina técnica e captura", all:find("técnica") ~= nil and all:find("Selo") ~= nil, all)
	check("aula: capturou a Pluma", d.over and d.over.result == "Captured" and d.over.rewards.captured == "pluma", d.over and d.over.result)
	print(("  aula: %d s, %d turnos"):format(W.clock - t0, b.turn))
	for _, s in said do print("    " .. s) end
	wait(nil, 6)
	over({ p })
end
-- ===== grupo: avisos rápidos, submenu que não pisca, quem caiu =====
do
	local p1, p2 = G.player({ level = 8, deck = { "brasinha", "pluma", "gotinha" } }), G.player({ level = 8 })
	local b, ds = start({ p1, p2 }, { kind = "boss", bossId = "boss1", level = 5 })
	local d1, d2 = ds[1], ds[2]
	G.handlers.QuickMessage = function(pl, x) G.C.tell(b, { type = "say", userId = pl.UserId, i = x.i }) end -- o BattleSocial de verdade roda no vigia
	wait(function() return d1.Combat.peek().mode == "player" and d2.Combat.peek().mode == "player" end, 20)
	check("grupo: botão de avisos aparece", d1.Combat.peek().els.talkBtn.Visible == true)
	d1.press("Talk") wait(nil, 0.3)
	local line = d1.find("Espera!")
	check("grupo: seis frases abertas", line ~= nil and #d1.Combat.peek().els.picks == 6, #d1.Combat.peek().els.picks)
	d1.press("Slot3") wait(nil, 0.4)
	check("grupo: a frase chega nos dois", textIn(d2, "Combat", "Espera!") ~= nil and textIn(d1, "Combat", "Espera!") ~= nil)
	check("grupo: o quadro de frases fecha sozinho", d1.Combat.peek().els.sub.Visible == false)
	-- submenu aberto enquanto o amigo age
	d1.press("Tactic") wait(nil, 0.3)
	local keep = d1.find("Pluma")
	check("Tática aberta", keep ~= nil and d1.Combat.peek().els.sub.Visible == true)
	d2.press("Aim") wait(nil, 0.5)
	check("o botão continua o mesmo depois da ação do amigo", d1.find("Pluma") == keep and keep.Parent ~= nil)
	d1.press("Cancel")
	-- p2 cai e vê o golpe sem poder responder
	b.byUser[p2.UserId].hp = 1
	auto(d1, function() return "Dodge" end)
	d1.press("Attack") d2.press("Attack")
	wait(function() return b.byUser[p2.UserId].downed end, 20)
	wait(function() return d2.Combat.peek().mode == "qte" end, 10)
	check("quem caiu recebe o Último Fôlego", d2.Combat.peek().mode == "qte" and b.byUser[p2.UserId].downed == true, d2.Combat.peek().mode)
	wait(nil, 3)
	local tells = count(d2, "tell")
	d1.press("Attack")
	wait(function() return count(d2, "tell") > tells end, 12)
	check("quem caiu vê o aviso do golpe, sem botões", count(d2, "tell") > tells and d2.Combat.peek().els.defense.Visible == false)
	wait(nil, 6)
	check("nenhum aviso esquecido na tela", (d1.tells or 0) == 0 or d1.Combat.peek().mode == "defense", d1.tells)
	over({ p1, p2 })
end
-- ===== Domínio na tela =====
do
	local p = G.player({ level = 8, deck = { "brasinha", "gotinha" } })
	local b, ds = start({ p }, { kind = "boss", bossId = "boss1", level = 5 }, { real = { "Lib/ArenaScene", "Lib/PixelFx" } }) -- cenário e efeitos de verdade
	local d = ds[1]
	wait(function() return d.Combat.peek().mode == "player" end, 20)
	local function dom() local f = d.workspace:FindFirstChild("ArenaScene") return f and f:FindFirstChild("Dominio") end
	d.press("Tactic") wait(nil, 0.3)
	local btn = d.find("Domínio 2 AP")
	check("Tática mostra o Domínio com preço e efeito", btn ~= nil and btn.Text:find("+20%% de dano") ~= nil, btn and btn.Text)
	if btn then d.tap(btn) wait(nil, 0.6) end
	check("abriu no servidor", b.domain ~= nil and b.domain.element == "Fire")
	check("a faixa diz o nome e o efeito", textIn(d, "Combat", "Forja Acesa") ~= nil and textIn(d, "Combat", "20%% mais forte") ~= nil)
	local f = dom()
	local parts = 0 if f then for _, x in f:GetChildren() do if x:IsA("BasePart") then parts += 1 end end end
	check("a arena ganhou peças da casa da carta", parts > 20 and parts < 420, parts)
	print("  peças do Domínio: " .. parts)
	wait(function() return d.Combat.peek().mode == "player" and b.turn == 2 end, 40)
	check("a etiqueta conta os turnos", textIn(d, "Combat", "Forja Acesa  ·  3") ~= nil)
	d.press("Tactic") wait(nil, 0.3)
	check("com ele de pé, o botão sai", d.find("Domínio") == nil and d.find("Esperar") ~= nil)
	d.press("Cancel")
	b.domain.turns = 1
	d.press("Attack")
	wait(function() return b.domain == nil end, 40) wait(nil, 3)
	check("fechou: as peças saem", dom() == nil)
	-- as cinco casas, uma por cima da outra, também no covil do Chefe
	local Scene = d.req(d.top.Lib.ArenaScene)
	local line = {}
	for _, el in { "Fire", "Water", "Lightning", "Wind", "Earth" } do
		Scene.domain(el) wait(nil, 1.4)
		local n, f2 = 0, dom()
		for _, x in f2 and f2:GetChildren() or {} do if x:IsA("BasePart") then n += 1 end end
		table.insert(line, el .. " " .. n)
		check("Domínio desenhado: " .. el, n > 20 and n < 420, n)
	end
	Scene.setStage(3) wait(nil, 1) Scene.domain(nil) wait(nil, 3)
	check("trocas seguidas não deixam sobra", dom() == nil)
	print("  peças: " .. table.concat(line, ", "))
	over({ p })
end
-- ===== cartão de quem quer entrar =====
do
	local p = G.player({ level = 5 })
	local b, ds = start({ p }, { kind = "boss", bossId = "boss1", level = 5 })
	local d = ds[1]
	wait(function() return d.Combat.peek().mode == "player" end, 20)
	p.hear("JoinAsk", { battleId = b.id, userId = 77, name = "Ana", level = 4, secs = 12 }) wait(nil, 0.5)
	local yes = d.find("Entra!")
	check("cartão de quem quer entrar", yes ~= nil and textIn(d, "Combat", "Ana quer entrar") ~= nil)
	if yes then d.tap(yes) wait(nil, 0.6) end
	local sent = nil
	for _, e in d.log do if e.kind == "fire" and e[1] == "JoinAnswer" then sent = e[2] end end
	check("resposta vai ao servidor", sent ~= nil and sent.userId == 77 and sent.ok == true)
	check("o cartão sai", d.find("Entra!") == nil)
	p.hear("JoinAsk", { battleId = b.id, userId = 78, name = "Bia", level = 4, secs = 2 }) wait(nil, 3)
	check("sem resposta, o cartão some no tempo", d.find("Entra!") == nil)
	-- assistir
	local w = G.player({ level = 1 })
	local dw = K.device(G, w, { p, w })
	dw.spotOf = spotOf(b)
	check("assistir abre", G.C.watch(w, b) == true) wait(nil, 0.5)
	local pk = dw.Combat.peek()
	check("quem assiste vê a luta pelos olhos da pessoa", pk.active and pk.watching and pk.eyeId == p.UserId, tostring(pk.eyeId))
	check("quem assiste só tem o botão Sair", dw.find("^Sair$") ~= nil and pk.els.actions.Visible == false and pk.els.talkBtn.Visible == false)
	dw.press("Attack") wait(nil, 0.3)
	check("quem assiste não manda ação", count(dw, "fire", "CombatAction") == 0)
	d.press("Attack")
	wait(function() return dw.Combat.peek().mode == "defense" end, 10)
	check("quem assiste vê o golpe vindo", dw.Combat.peek().mode == "defense" and dw.Combat.peek().els.defense.Visible == false)
	wait(nil, 8)
	check("quem assiste não manda defesa", count(dw, "fire", "CombatDefenseReport") == 0)
	dw.tap(dw.find("^Sair$")) wait(nil, 1)
	check("sair de assistir limpa a tela", dw.Combat.peek().active == false and count(dw, "fire", "SpectateStop") == 1)
	over({ p })
end
-- ===== derrota: quem caiu fica deitado e a carta chora ao lado (obra N2) =====
do
	local p = G.player({ level = 1 })
	local _, ds = start({ p }, { kind = "mob", species = "cascalho", level = 10 })
	local d = ds[1]
	local An = d.Animator
	local lost
	d.Net.on("CombatEnded", function(r) lost = r end)
	local function think() if lost then return end if d.Combat.peek().mode == "player" then d.press("Attack") end W.delay(1, think) end
	W.delay(2, think)
	wait(function() return lost ~= nil end, 200)
	wait(nil, 1.2)
	local sad, lying = false, false
	for _, a in An.all() do if a.base == "sad" then sad = true end if a.base == "down" then lying = true end end
	check("derrota: a luta foi perdida", lost and lost.result == "Defeat", lost and lost.result)
	check("derrota: a carta fica triste", sad)
	check("derrota: quem caiu fica deitado", lying)
	over({ p })
end
for _, e in K.errors do table.insert(bad, "ERRO " .. e.err .. "\n" .. tostring(e.tb)) end
for _, m in bad do print("FALHOU  " .. m) end
print(("tela da luta: %d ok, %d falhas"):format(ok, #bad))
if #bad > 0 then process.exit(1) end
