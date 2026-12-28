--!nocheck
-- Monta o jogo no simulador, cria jogadores e joga lutas com robôs.
local W = require("./mundo")
local L = {}

function L.new(root)
	local w = W.load(root)
	local function at(p) local n = nil for s in p:gmatch("[^/]+") do n = if n then n[s] else w.node(s, s, nil) end return n end
	local G = { W = w, V = W }
	G.B = w.req(at("ReplicatedStorage/Shared/Configs/BalanceConfig"))
	G.Cards = w.req(at("ReplicatedStorage/Shared/Configs/Cards"))
	G.Enemies = w.req(at("ReplicatedStorage/Shared/Configs/Enemies"))
	G.Gear = w.req(at("ReplicatedStorage/Shared/Configs/Gear"))
	G.Schema = w.req(at("ReplicatedStorage/Shared/Logic/PlayerSchema"))
	G.Sync = w.req(at("ReplicatedStorage/Shared/Logic/SyncRate"))
	G.CM = w.req(at("ReplicatedStorage/Shared/Logic/CombatMath"))
	G.DV = w.req(at("ReplicatedStorage/Shared/Logic/DeckValidator"))
	G.Talents = w.req(at("ReplicatedStorage/Shared/Configs/Talents"))
	G.Focus = w.req(at("ReplicatedStorage/Shared/Logic/Focus"))
	G.El = w.req(at("ReplicatedStorage/Shared/Logic/Elements"))
	local core = "ServerScriptService/Server/Core/"
	-- rede: cada jogador tem um "ouvido"
	local handlers = {}
	w.over[core .. "NetworkRouter"] = {
		declare = function() end, register = function(n, d) handlers[n] = d.handler end,
		send = function(n, pl, d) if pl.hear then pl.hear(n, d) end end,
	}
	local uid = 0
	local rng = { NextInteger = function(_, a, b) return math.random(a, b) end, NextNumber = function() return math.random() end }
	local D = {}
	function D.newCard(species, o)
		o = o or {}
		uid += 1
		return { uuid = "c" .. uid, species = species, sync = o.sync or G.Sync.roll(rng), affinity = 0, fusion = 0, shiny = false, focus = nil, focusPoints = 0, focusNodes = {}, origin = o.origin or "sim", obtainedAt = 0 }
	end
	function D.slot(pl) return pl.slot end
	function D.account(pl) return pl.account end
	function D.touch() end
	function D.save() end
	function D.push() end
	function D.hasRoom(pl) local n = 0 for _ in pl.slot.cards do n += 1 end return n < G.B.Inventory.MaxCards end
	function D.addCard(pl, card)
		pl.slot.cards[card.uuid] = card
		if #pl.slot.deck < 1 then table.insert(pl.slot.deck, card.uuid) end
		pl.slot.vanguard = pl.slot.vanguard or card.uuid
		return true
	end
	-- o save de verdade tem estas portas; aqui só a conta
	function D.gold(pl, n) if pl.slot.gold + n < 0 then return false end pl.slot.gold += math.floor(n) return true end
	function D.addMaterial(pl, el, n) if pl.slot.pouch then pl.slot.pouch[el] = (pl.slot.pouch[el] or 0) + n end end
	function D.giveGear(pl, kind, id) local f = (if kind == "relic" then "relic_" else "own_") .. id if pl.slot.flags[f] then return false end pl.slot.flags[f] = true return true end
	function D.giveCosmetic(pl, id) if pl.account.cosmetics[id] then return false end pl.account.cosmetics[id] = true return true end
	w.over[core .. "DataService"] = D
	w.over["ReplicatedStorage/Shared/Configs/Flags"] = { isOn = function() return true end }
	G.Data = D
	local T = w.req(at("ServerScriptService/Server/Plugins/TrainerService"))
	T.start() -- registra talentos, relíquias, passivas e refeições de verdade
	G.Trainer = T
	-- as Lembranças (G3), quando a cópia medida já as tem
	pcall(function()
		G.Keep = w.req(at("ReplicatedStorage/Shared/Configs/Keepsakes"))
		G.KeepRules = w.req(at("ReplicatedStorage/Shared/Logic/KeepsakeRules"))
		local KS = w.req(at("ServerScriptService/Server/Plugins/KeepsakeService"))
		KS.init()
		w.req(at("ServerScriptService/Server/Core/Registry")).KeepsakeService = KS
		G.Keeps = KS
	end)
	local C = w.req(at("ServerScriptService/Server/Plugins/CombatService"))
	C.init() C.start()
	G.C = C
	G.handlers = handlers

	local ids = 0
	-- o = { level, deck = {especies}, van = especie, sync, talents, relics, weapon, oil, meal, focus = "atk"|"hp" }
	function G.player(o)
		ids += 1
		local acc = G.Schema.newAccount(0)
		local slot = G.Schema.newSlot("s", "robo", 0)
		acc.slots.s = slot
		acc.settings.assisted = o.assisted == true
		local pl = { UserId = ids, Name = "robo" .. ids, DisplayName = "robo" .. ids, Parent = true, slot = slot, account = acc, attrs = {} }
		function pl:SetAttribute(k, v) self.attrs[k] = v end
		function pl:GetAttribute(k) return self.attrs[k] end
		slot.trainer.level = o.level or 1
		slot.trainer.talents = o.talents or {}
		slot.trainer.relics = o.relics or {}
		slot.trainer.weapon = o.weapon or "crossbow"
		slot.firstCaptureDone = true
		slot.stats.wins = o.wins or 99 -- as primeiras vitórias da vida têm folga na defesa (Defense.First): só conta para quem mede o começo
		if o.oil then slot.campfire.oils = { [o.oil] = 1e9 } end
		if o.meal then slot.campfire.meal = { id = o.meal, untilTime = os.time() + 1e9 } end
		slot.deck = {}
		slot.vanguard = nil
		for _, s in o.deck or { G.Cards.Starter } do
			local c = D.newCard(s, { sync = o.sync or 75 })
			if o.focus then c.focus = G.bestFocus(c.sync, o.focus) end
			slot.cards[c.uuid] = c
			table.insert(slot.deck, c.uuid)
			if s == (o.van or (o.deck and o.deck[1]) or G.Cards.Starter) then slot.vanguard = c.uuid end
		end
		return pl
	end
	-- gasta os pontos de Focus do jeito que cabe: raiz, depois o maior galho que o Sync abre
	function G.bestFocus(sync, side)
		local pick = if side == "atk" then "b" else "a"
		local f = {}
		for _, br in { "root", "B", "A", "apex" } do
			f[br] = pick
			if not G.Focus.validate(f, sync) then f[br] = nil end
		end
		return if next(f) then f else nil
	end

	-- ===== luta =====
	-- hab = { parry, dodge, qte, think } ; plano(snapshot, memoria) devolve a ação
	function G.fight(players, spec, hab, plan, limit)
		W.reset()
		local ended, out = false, {}
		local minFrac, dealt = 1, 0
		local kinds = {}
		for pi, pl in players do
			local mem = { turn = 0, pl = pl }
			local hb = if hab[1] then hab[pi] else hab
			local pf = if type(plan) == "table" then plan[pi] else plan
			local waiting, seen = false, 0
			local last
			pl.hear = function(n, d)
				if n == "CombatStateUpdated" then
					seen += 1
					if d.enemy.broken then out.broke = true end
					last = d
					if d.turn ~= mem.turn then mem.turn = d.turn mem.aims = 0 mem.tried = {} end
					if d.you.maxHp > 0 then minFrac = math.min(minFrac, d.you.hp / d.you.maxHp) end
					if d.phase == "player" and not d.you.mainDone and not d.you.qte and not d.you.downed and not waiting then
						waiting = true
						local t = hb.think * (0.7 + math.random() * 0.6) * (if mem.acts == d.turn then 0.45 else 1)
						mem.acts = d.turn
						W.delay(t, function()
							waiting = false
							if ended or not last or last.phase ~= "player" or last.you.mainDone or last.you.qte or last.you.downed then return end
							local a = pf(last, mem) or { action = "Basic" }
							a.battleId = last.id
							kinds[a.action] = (kinds[a.action] or 0) + 1
							local before = seen
							handlers.CombatAction(pl, a)
							if seen == before and not ended then handlers.CombatAction(pl, { action = "Basic", battleId = last.id }) end
						end)
					end
				elseif n == "CombatQTESeed" then
					-- o ponteiro passa pelo alvo; quem erra aperta fora da faixa
					local ok = math.random() < hb.qte
					local off = if ok then (math.random() * 2 - 1) * d.windowMs * 0.9 else d.windowMs + 60
					local ms = math.clamp(d.targetMs + off, 50, d.durationMs)
					if not ok and math.abs(ms - d.targetMs) <= d.windowMs then ms = d.targetMs - d.windowMs - 60 end
					W.delay(ms / 1000 + 0.03, function() if not ended then handlers.CombatQTEReport(pl, { nonce = d.nonce, atMs = ms }) end end)
				elseif n == "CombatEnemyPatternSeed" then
					local presses = {}
					local lastImpact = 0
					for _, h in d.hits do
						lastImpact = h.ImpactMs
						local act = if h.Telegraph == "SpecialTrap" then (if d.canTrap then "TrapTrigger" else "Dodge") else (if hb.style == "dodge" then "Dodge" else "Parry")
						-- golpe com atraso ou finta engana mais
						local hard = (if h.Kind == "Delayed" then hb.trick else 1) * (if h.FakeAtMs then hb.trick else 1)
						-- janela maior ou menor que a comum (Domínio do Vento, modo assistido): a mesma mão erra menos ou mais
						local std = G.B.Defense.Presets.Standard
						local w0, w1 = if act == "Parry" then std.ParryWindowMs else std.DodgeWindowMs, if act == "Parry" then d.windows.ParryWindowMs else d.windows.DodgeWindowMs
						local p = L.comJanela(if act == "Parry" then hb.parry else hb.dodge, w0 + 30, w1 + 30) * hard
						if math.random() < p then
							-- Esquiva vale em 220 ms, mas só os últimos 150 ms são a Perfeita: quem esquiva não acerta sempre o miolo
							table.insert(presses, { AtMs = h.ImpactMs - (if act == "Dodge" then math.random(10, 215) else 70), Action = act })
						elseif act ~= "TrapTrigger" and math.random() < 0.5 then
							table.insert(presses, { AtMs = h.ImpactMs - 330, Action = act }) -- apertou cedo
						end
					end
					W.delay((lastImpact + 40) / 1000, function() if not ended then handlers.CombatDefenseReport(pl, { nonce = d.nonce, turn = d.turn, battleId = d.battleId, presses = presses }) end end)
				elseif n == "CombatEnded" then
					ended = true
					out.win = d.win
					out.result = d.result
					out.rewards = d.rewards
				end
			end
		end
		local t0 = W.clock
		local b = C.begin(players, spec)
		if not b then error("a luta não começou") end
		local r = W.run(function() return ended end, limit or 1800)
		if r ~= "ok" then
			for _, pl in players do C.leave(pl) end
			out.win = false out.result = r
		end
		for _, p in b.participants do dealt += p.damageDealt end
		out.secs, out.turns, out.minFrac, out.enemyLeft, out.kinds, out.b = W.clock - t0, b.turn, minFrac, b.enemy.hp / b.enemy.maxHp, kinds, b
		return out
	end
	return G
end

-- quem acerta p numa janela w0 acerta quanto numa janela w1? O erro da mão é uma curva normal do mesmo tamanho nas duas
local function phi(z) return 1 / (1 + math.exp(-1.5976 * z - 0.07056 * z ^ 3)) end
function L.comJanela(p, w0, w1)
	if w0 == w1 or p <= 0 or p >= 1 then return p end
	local lo, hi = 0, 6
	for _ = 1, 40 do local m = (lo + hi) / 2 if 2 * phi(m) - 1 < p then lo = m else hi = m end end
	return 2 * phi(lo * w1 / w0) - 1
end

-- ===== perfis =====
L.Perfis = {
	novato = { parry = 0.25, dodge = 0.45, qte = 0.45, think = 5.5, trick = 0.6 },
	iniciante = { parry = 0.50, dodge = 0.70, qte = 0.65, think = 4.5, trick = 0.7, style = "dodge" }, -- quem começa usa a Esquiva, que é mais fácil
	medio = { parry = 0.80, dodge = 0.90, qte = 0.85, think = 3.5, trick = 0.85 },
	experiente = { parry = 0.95, dodge = 0.98, qte = 0.97, think = 2.4, trick = 0.96 },
}
L.Ordem = { "novato", "iniciante", "medio", "experiente" }

-- ===== planos (jeitos de jogar) =====
local function dmgTech(s, max)
	local best
	for _, t in s.you.techs do if t.power > 0 and t.kind ~= "heal" and t.kind ~= "buff" and t.ap <= s.you.ap and (not max or t.ap <= max) and (not best or t.power > best.power) then best = t end end
	return best
end
local function tech(t) return { action = "Tech", idx = t.idx } end
local function base(s) -- o que todo mundo que entende o jogo faz
	if s.you.hp / s.you.maxHp < 0.5 and s.you.flask > 0 and not s.you.flaskUsed then return { action = "Flask" } end
	if s.enemy.shield > 0 and s.you.ap >= 1 and s.you.aimShots < 3 then return { action = "Aim" } end -- o botão Mirar fica aceso contra escudo
	if s.you.overdrive >= s.you.overdriveMax and #s.you.techs > 0 then return { action = "Overdrive" } end
	return nil
end
L.Planos = {
	-- só aperta Atacar
	apertador = function() return { action = "Basic" } end,
	-- Atacar, com Frasco e Overdrive
	basico = function(s) return base(s) or { action = "Basic" } end,
	-- sempre a técnica mais forte que o AP deixa
	tecnica = function(s) local b = base(s) if b then return b end local t = dmgTech(s) return if t then tech(t) else { action = "Basic" } end,
	-- Mira para quebrar a Postura e guarda a técnica para o Break
	quebra = function(s, m)
		local b = base(s) if b then return b end
		if s.enemy.broken then local t = dmgTech(s) if t then return tech(t) end return { action = "Basic" } end
		if s.you.aimShots < 3 and s.you.ap >= 2 then return { action = "Aim" } end
		return { action = "Basic" }
	end,
	-- Mira com óleo e técnica do elemento que vence o óleo
	reacao = function(s)
		local b = base(s) if b then return b end
		local t = dmgTech(s, math.max(0, s.you.ap - 1))
		if not s.enemy.status and s.you.aimShots < 1 and s.you.ap >= 3 and t then return { action = "Aim" } end
		if s.enemy.status then local t2 = dmgTech(s) if t2 then return tech(t2) end end
		return { action = "Basic" }
	end,
	-- mistura: tira a Postura quando falta pouco, técnica quando dá, junta AP quando não
	esperto = function(s)
		local b = base(s) if b then return b end
		local t = dmgTech(s)
		if s.enemy.broken then return if t then tech(t) else { action = "Basic" } end
		if s.enemy.posture <= 26 and s.you.aimShots < 3 and s.you.ap >= 1 then return { action = "Aim" } end
		if s.you.ap >= 6 and s.you.aimShots < 2 then return { action = "Aim" } end
		if t and (t.ap <= 2 or s.you.ap >= 4) then return tech(t) end
		return { action = "Basic" }
	end,
	-- Suporte na frente: cura quando precisa, Bênção sempre acesa, Mira com o que sobra
	apoio = function(s, m)
		local b = base(s) if b then return b end
		local heal, buff
		for _, t in s.you.techs do if t.kind == "heal" then heal = t elseif t.kind == "buff" then buff = t end end
		if heal and s.you.ap >= heal.ap and s.you.hp / s.you.maxHp < 0.6 then return tech(heal) end
		if buff and s.you.ap >= buff.ap and (s.you.boon or 0) <= 1 then return tech(buff) end
		if not buff then local t = dmgTech(s) if t then return tech(t) end end
		if s.you.ap >= 3 and s.you.aimShots < 2 then return { action = "Aim" } end
		return { action = "Basic" }
	end,
	-- Tanque: mantém o escudo de pé; com AP sobrando, Investida
	tanque = function(s)
		local b = base(s) if b then return b end
		local wall, other
		for _, t in s.you.techs do if t.kind == "shield" then wall = t elseif t.power > 0 then other = t end end
		if wall and (s.you.shield or 0) <= 0 and s.you.ap >= wall.ap and not s.enemy.broken then return tech(wall) end
		if other and s.you.ap >= other.ap + (if wall and not s.enemy.broken then 2 else 0) then return tech(other) end
		return { action = "Basic" }
	end,
	-- a pessoa que lê a carta: usa o plano certo para quem está na frente
	completo = function(s, m)
		local kinds = {}
		for _, t in s.you.techs do kinds[t.kind] = true end
		if kinds.buff then return L.Planos.apoio(s, m) end
		if kinds.shield then return L.Planos.tanque(s, m) end
		-- Mira 1 vez para marcar, técnica logo depois
		local b = base(s) if b then return b end
		if not s.enemy.status and s.you.aimShots < 1 and s.you.ap >= 3 then return { action = "Aim" } end
		return L.Planos.esperto(s, m)
	end,
}
-- abre o Domínio da carta da frente quando não há nenhum de pé; no resto, joga como o completo
function L.Planos.dominio(s, m)
	local b = base(s) if b then return b end
	local y = s.you
	local front = nil
	for _, c in y.deck do if c.front and not c.fallen then front = c end end
	if y.domain and front and y.ap >= L.CustoDominio and not s.domain and not s.enemy.broken and s.enemy.hp / s.enemy.maxHp > 0.15 then return { action = "Domain" } end
	return L.Planos.completo(s, m)
end
L.CustoDominio = 3
-- cada pessoa joga de um jeito: o plano é sorteado no começo da luta e vale até o fim
local JEITOS = { "tecnica", "tecnica", "esperto", "esperto", "completo", "completo", "quebra", "basico" }
function L.Planos.misto(s, m)
	m.jeito = m.jeito or JEITOS[math.random(1, #JEITOS)]
	return L.Planos[m.jeito](s, m)
end
return L
