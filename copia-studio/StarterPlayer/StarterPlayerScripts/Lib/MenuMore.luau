--!strict
-- Abas Banca (compras com ouro), Grupo e Opções.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local SocialService = game:GetService("SocialService")
local UI = require(script.Parent.UI)
local K = require(script.Parent.MenuKit)
local Icons = require(script.Parent.Icons)
local Flame = require(script.Parent.PixelFlame)
require(script.Parent.WorldPoses) -- a pose de sentar
local Net = require(RS.Shared.NetClient)
local B = require(RS.Shared.Configs.BalanceConfig)
local Works = require(RS.Shared.Logic.WorkRules)
local Cards = require(RS.Shared.Configs.Cards)
local Gear = require(RS.Shared.Configs.Gear)
local Text = require(RS.Shared.Configs.Text)
local Settings = require(RS.Shared.Logic.SettingsRules)
local Trainer = require(script.Parent.MenuTrainer)
local Story = require(RS.Shared.Configs.Story)
local WorldRules = require(RS.Shared.Logic.WorldRules)
local T, L, nm = UI.T, K.L, K.nm
local M = {}
local lp = Players.LocalPlayer

-- ===== Banca da Dona Brasa: só ouro =====
-- Passe em Robux só aparece com a chave Shop ligada E o que o servidor mandar (ShopInfo): ele já tira o que esta pessoa não pode ver.
local TIER = { mob = { "CRIATURA COMUM", "REGULAR CREATURE" }, elite = { "ELITE", "ELITE" }, boss = { "CHEFE", "BOSS" } } :: { [string]: { string } }
local PRIZE = { card = { "CARTA", "CARD" }, relic = { "RELÍQUIA", "RELIC" }, none = { "NENHUM PRÊMIO RARO", "NO RARE PRIZE" } } :: { [string]: { string } }
-- 0.033 -> "3,3%". Até 4 casas: a regra do Roblox para sorte paga não aceita chance muito arredondada
function M.percent(x: number): string
	local s = ("%.4f"):format(x * 100):gsub("%.?0+$", "")
	return (if Text.lang == "en" then s else (s:gsub("%.", ","))) .. "%"
end
local function passes(c: K.Ctx, l: Instance)
	if not c.on("Shop") then return end
	-- a lista vale por meio minuto; sem resposta, a banca de ouro segue igual
	if not c.info.passesAt or os.clock() - c.info.passesAt > 30 then
		c.info.passesAt = os.clock()
		Net.fire("ShopOpen", true)
	end
	local d = c.info.passes
	if type(d) ~= "table" or type(d.items) ~= "table" or #d.items == 0 then return end
	K.section(l, L("PASSES (ROBUX, PEÇA A UM ADULTO)", "PASSES (ROBUX, ASK A GROWN-UP)"))
	for _, e in d.items do
		K.row(l, nm(e.name), nm(e.desc), if e.owned then nil else L("Ver", "View"), function() Net.fire("ShopBuy", { key = e.key }) end, { icon = if e.owned then "check" else "gift", on = e.owned == true, bw = 84 })
	end
	-- sorte paga: a chance de verdade, em número, antes da compra
	if type(d.rates) ~= "table" then return end
	K.section(l, L("CHANCE DO PRÊMIO RARO, POR ESTILO", "RARE PRIZE CHANCE, BY STYLE"))
	local relics = {}
	for _, id in Gear.RelicOrder do table.insert(relics, nm(Gear.Relics[id].name)) end
	K.note(l, L(("Um sorteio por vitória, no máximo um prêmio. Carta: a da criatura vencida. Relíquia: uma que você ainda não tem, todas com a mesma chance (%s). Se já tiver todas, ou a coleção estiver cheia, vêm %d de ouro. Números arredondados: a soma pode não dar 100%% certinho."),
		("One draw per win, one prize at most. Card: the creature you beat. Relic: one you don't own yet, all equally likely (%s). If you own them all, or your collection is full, you get %d gold. Numbers are rounded and may not add up to exactly 100%%.")):format(table.concat(relics, ", "), B.Drops.RepeatGold))
	for _, r in d.rates do
		local function line(list: { number }): string
			local t = {}
			for i, x in list do table.insert(t, (B.Style.Ranks[i] or "?") .. " " .. M.percent(x)) end
			return table.concat(t, "  ")
		end
		local tier, prize = TIER[r.tier], PRIZE[r.kind]
		if tier and prize then K.fact(l, "seal", L(tier[1] .. ": " .. prize[1], tier[2] .. ": " .. prize[2]), line(r.base) .. L("\nCom o dobro: ", "\nDoubled: ") .. line(r.double)) end
	end
end
-- o que ela diz de trás do balcão: onde está, o que acabou de vender, ou o que acha da sua bolsa
local function says(c: K.Ctx): string
	local s = c.slot
	if not c.near.stall then
		local clock = RS:GetAttribute("Clock")
		local place = WorldRules.routine(if type(clock) == "number" then clock else 12)
		if place == "fire" then return L("De noite eu atendo na fogueira. Tem sopa.", "At night I serve by the campfire. There's soup.") end
		return L("Daqui eu não jogo nada. Vem até a banca.", "I don't throw things. Come to the stall.")
	end
	if c.mem.sold == "upgraded" then return L("Pronto. Se quebrar, foi você.", "Done. If it breaks, that was you.") end
	if c.mem.sold then return L("Vendido. Devolução, só em sopa.", "Sold. Refunds in soup only.") end
	if s.gold < Works.price(s, "seal", B.Economy.Prices.seal) then return L("Bolsa vazia? Vai lutar. Eu espero.", "Empty purse? Go fight. I'll wait.") end
	if s.seals == 0 then return L("Sem Selo você só apanha dela. Leva um.", "With no Seal you just get hit. Take one.") end
	return L("Olha com o olho. A mão, só com ouro.", "Look with your eyes. Hands cost gold.")
end
-- a dona no lugar dela: o toldo em cima, ela atrás do balcão e a fala no papel pregado na madeira
local STALL_W, STALL_X = 158, 166
local WOOD, DARK = Color3.fromRGB(122, 76, 52), Color3.fromRGB(78, 46, 40)
local function keeper(c: K.Ctx)
	local n = Story.Npcs.brasa
	local side = UI.frame(c.body, { Name = "Keeper", Size = UDim2.fromOffset(STALL_W, K.H), BackgroundColor3 = Color3.fromRGB(44, 26, 38) })
	for i = 0, 6 do
		local red = i % 2 == 0
		local cloth = UI.frame(side, { Size = UDim2.fromOffset(22, if red then 24 else 20), Position = UDim2.fromOffset(2 + i * 22, 2), BackgroundColor3 = if red then Color3.fromRGB(196, 70, 58) else Color3.fromRGB(240, 222, 190), ZIndex = 4 })
		UI.frame(cloth, { Size = UDim2.new(1, 0, 0, 4), Position = UDim2.new(0, 0, 1, -4), BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.7, ZIndex = 4 })
	end
	local far = not c.near.stall
	local foot = if far then 54 else 6
	local text = says(c)
	local size = K.fs(13)
	local tall = K.height(text, STALL_W - 28, 13) + 14
	local desk = K.H - foot - tall - K.fs(13) - 14 -- a altura do balcão
	-- do avental para baixo fica atrás do balcão; a cabeça encosta embaixo do toldo
	local art = math.min(176, math.floor((desk - 20) / 0.72))
	local an = K.sprite(side, { kind = "trainer", appearance = n.app }, art, UDim2.new(0.5, 0, 0, desk - math.floor(art * 0.74)), true)
	an:play(if far then "look" else "talk")
	UI.frame(side, { Size = UDim2.new(1, -4, 0, 8), Position = UDim2.fromOffset(2, desk), BackgroundColor3 = WOOD, ZIndex = 5 })
	UI.frame(side, { Size = UDim2.new(1, -4, 1, -desk - 10), Position = UDim2.fromOffset(2, desk + 8), BackgroundColor3 = DARK, ZIndex = 5 })
	UI.label(side, n.name, { Size = UDim2.new(1, -8, 0, K.fs(13)), Position = UDim2.fromOffset(4, desk + 12), Font = T.fontPixel, TextSize = math.min(size, 14), TextColor3 = T.accent, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false, ZIndex = 6, Own = true })
	local paper = UI.frame(side, { Size = UDim2.fromOffset(STALL_W - 12, tall), Position = UDim2.fromOffset(6, desk + 16 + K.fs(13)), BackgroundColor3 = Color3.fromRGB(240, 226, 198), ZIndex = 6 })
	UI.px(paper, Color3.fromRGB(196, 170, 130), 2, 6)
	K.text(paper, text, 8, 7, STALL_W - 28, 13, { TextColor3 = Color3.fromRGB(52, 32, 34), Font = T.fontBold, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 7 })
	if far then
		local go = UI.button(side, L("Ver o caminho", "Show the way"), function() c.way("stall") end, { Name = "Go", Size = UDim2.new(1, -12, 0, 48), Position = UDim2.new(0, 6, 1, -54), TextSize = 15, ZIndex = 7 })
		go:SetAttribute("PadFirst", true)
		UI.main(go)
	end
end
function M.shop(c: K.Ctx)
	local s = c.slot
	local tr = s.trainer
	keeper(c)
	local l = K.list(c.body, "", STALL_X, 0, K.W - STALL_X, K.H)
	local open = c.near.stall
	local function item(head: string, sub: string, price: number, data: any, owned: boolean?, icon: string?, tone: Color3?, main: boolean?)
		K.row(l, head, sub, if owned then L("Já é seu", "Owned") else tostring(price), function() if not owned then c.ask("buy", "Buy", data) end end, { off = owned or not open or s.gold < price or c.waiting("buy"), coin = not owned, icon = icon, tone = tone, bw = 92, main = main })
	end
	item(L("Carta de Selo", "Seal Card"), L("Captura uma criatura enfraquecida.", "Captures a weakened creature."), Works.price(s, "seal", B.Economy.Prices.seal), { item = "seal" }, false, "seal", nil, true)
	local lv = Gear.weaponLevel(tr, tr.weapon)
	local cost = Gear.UpgradeCosts[lv + 1]
	if cost then
		local pct = math.floor(Gear.UpgradeStep * 100 * (lv + 1) + 0.5)
		item(L("Melhorar: ", "Upgrade: ") .. nm(Gear.Weapons[tr.weapon].name) .. " +" .. (lv + 1), L(("+%d%% no seu dano e na Postura dos tiros."):format(pct), ("+%d%% to your damage and shot Posture."):format(pct)), Works.price(s, "upgrade", cost), { item = "upgrade" }, false, tr.weapon)
	else
		K.row(l, Trainer.weaponName(tr, tr.weapon), L("No máximo. A Dona Brasa não acha mais onde bater.", "Maxed out. Dona Brasa can't find a spot left to hammer."), nil, nil, { icon = tr.weapon })
	end
	K.section(l, L("ÓLEO: SÓ UM POR VEZ", "OIL: ONE AT A TIME"))
	for _, el in K.Elements do item(L("Óleo de ", "Oil: ") .. nm(Gear.Oils[el]), L(("Sua Mira aplica %s por %d lutas."):format(Text.get(el), Works.oilFights(s, 3)), ("Your Aim applies %s for %d fights."):format(Text.get(el), Works.oilFights(s, 3))), B.Economy.Prices.oil, { item = "oil", element = el }, false, "oil", Cards.Elements[el]) end
	K.section(l, L("PARA USAR", "TO WEAR"))
	for _, id in { "sling", "bow" } do item(nm(Gear.Weapons[id].name), nm(Gear.Weapons[id].desc), B.Economy.Prices[id], { item = id }, s.flags["own_" .. id] == true, id) end
	-- relíquia só entra na banca quando a pessoa já sabe o que é
	if c.open("relics") then
		for _, id in Gear.RelicOrder do item(nm(Gear.Relics[id].name), nm(Gear.Relics[id].desc), Works.price(s, "relic", B.Economy.Prices.relic), { item = id }, s.flags["relic_" .. id] == true, id) end
	end
	passes(c, l)
end

-- ===== Grupo =====
-- a janela de convite do Roblox; devolve falso se não deu para abrir
function M.inviteFriend(): boolean
	local ok, can = pcall(function() return SocialService:CanSendGameInviteAsync(lp) end)
	if not ok or not can then return false end
	return (pcall(function() SocialService:PromptGameInvite(lp) end))
end
-- formato antigo do PartyState não trazia userId: aí vale o nome
local function same(m: any, p: Player): boolean return m.userId == p.UserId or (m.userId == nil and m.name == p.DisplayName) end
function M.inParty(party: { any }, p: Player): boolean
	for _, m in party do if same(m, p) then return true end end
	return false
end
-- a roda: a fogueira no meio e quatro lugares. Quem está no grupo senta; o lugar vazio é o convite
local LOG, BARK = Color3.fromRGB(112, 68, 52), Color3.fromRGB(70, 42, 40)
local SEAT = 106
local SEATS = { 110, 274, 2, 382 } -- primeiro os dois lugares do lado do fogo
local function circle(c: K.Ctx, party: { any }, boss: boolean): number
	local n = math.max(1, #party)
	local top, name, sub = K.fs(12) + 10, K.fs(13) + 4, K.fs(12) + 3
	local floor = top + 72
	local h = floor + 6 + name + sub + 52
	local side = UI.frame(c.body, { Name = "Circle", Size = UDim2.fromOffset(K.W, h), BackgroundColor3 = Color3.fromRGB(44, 26, 38) })
	UI.px(side, T.main)
	-- noite: pinheiros e estrelas paradas atrás
	for _, q in { { 58, 58 }, { 104, 44 }, { 196, 66 }, { 304, 50 }, { 384, 64 }, { 442, 46 } } do
		for i = 0, 2 do UI.frame(side, { Size = UDim2.fromOffset(12 + i * 10, math.ceil(q[2] / 3)), Position = UDim2.fromOffset(q[1] - 6 - i * 5, floor - 6 - q[2] + math.floor(i * q[2] / 3)), BackgroundColor3 = Color3.fromRGB(62, 36, 48) }) end
	end
	for _, q in { { 150, 24 }, { 236, 12 }, { 268, 30 }, { 346, 14 }, { 420, 26 }, { 474, 10 }, { 20, 34 } } do UI.frame(side, { Size = UDim2.fromOffset(2, 2), Position = UDim2.fromOffset(q[1], q[2]), BackgroundColor3 = Color3.fromRGB(240, 206, 170) }) end
	UI.frame(side, { Size = UDim2.new(1, -4, 1, -floor + 4), Position = UDim2.fromOffset(2, floor - 6), BackgroundColor3 = Color3.fromRGB(58, 36, 40) })
	UI.frame(side, { Size = UDim2.new(1, -4, 0, 10), Position = UDim2.fromOffset(2, floor - 6), BackgroundColor3 = Color3.fromRGB(84, 52, 46) })
	K.text(side, if #party > 1 then L(("SEU GRUPO %d/%d"):format(#party, B.Coop.MaxPlayers), ("YOUR PARTY %d/%d"):format(#party, B.Coop.MaxPlayers)) else L("TEM LUGAR NA RODA", "THERE'S ROOM BY THE FIRE"), 10, 6, K.W - 20, 12, { Font = T.fontBold, TextColor3 = T.accent, ZIndex = 3 }, 1)
	Flame.ui(side, UDim2.fromOffset(46, 64), UDim2.fromOffset(222, floor - 62), Flame.WARM, 4)
	for i, q in { { 214, 8, BARK }, { 218, 2, LOG } } :: { { any } } do UI.frame(side, { Size = UDim2.fromOffset(64 - i * 8, 7), Position = UDim2.fromOffset(q[1], floor - 8 + q[2]), BackgroundColor3 = q[3], ZIndex = 8 }) end
	local mid = Enum.TextXAlignment.Center
	for i, x in SEATS do
		local m = party[i]
		local mx, y = x + SEAT / 2, floor + 6
		UI.frame(side, { Size = UDim2.fromOffset(46, 10), Position = UDim2.fromOffset(mx - 23, floor - 10), BackgroundColor3 = LOG, ZIndex = 2 })
		UI.frame(side, { Size = UDim2.fromOffset(46, 3), Position = UDim2.fromOffset(mx - 23, floor - 3), BackgroundColor3 = BARK, ZIndex = 2 })
		if i <= n then
			-- sozinho não há lista de membros: o lugar é seu do mesmo jeito
			local me = m == nil or same(m, lp)
			local id = m and m.userId
			local who: Player? = nil
			if m then for _, p in Players:GetPlayers() do if same(m, p) then who = p end end end
			local app = if me then c.slot.trainer.appearance elseif who and c.info.lookOf then c.info.lookOf(who) else nil
			local an = K.sprite(side, { kind = "trainer", appearance = app or { body = 1, hair = 1, outfit = 1, skin = 1, hairColor = 1 } }, 76, UDim2.fromOffset(mx, floor - 72), true)
			an:setBase("sit")
			an:play("idle")
			if i % 2 == 0 and an.setMirror then an:setMirror(true) end -- todos de frente para o fogo
			if m and m.leader then Icons.put(side, "star", 16, UDim2.fromOffset(mx - 40, floor - 62), 6) end
			if m and m.inBattle then Icons.put(side, "attack", 18, UDim2.fromOffset(mx + 22, floor - 62), 6) end
			K.text(side, if m then m.name else c.slot.name, x + 3, y, SEAT - 6, 13, { Font = T.fontBold, TextColor3 = if me then T.accent else T.text, TextXAlignment = mid, TextScaled = true, TextTruncate = Enum.TextTruncate.None, ZIndex = 3 }, 1)
			local lv = if m then m.level else c.slot.trainer.level
			local bits = {}
			if me then table.insert(bits, L("você", "you")) end
			if m and m.inBattle then table.insert(bits, L("em luta", "fighting"))
			elseif lv then table.insert(bits, ("%s %d"):format(Text.get("lv"), lv))
			elseif m and not me then table.insert(bits, if m.leader then L("Líder", "Leader") else L("No grupo", "In the party")) end
			K.text(side, table.concat(bits, "  ·  "), x + 3, y + name, SEAT - 6, 12, { TextColor3 = T.dim, TextXAlignment = mid, ZIndex = 3 }, 1)
			local sure = id ~= nil and c.mem.kick == id
			local word = if #party <= 1 then nil elseif me then L("Sair", "Leave") elseif boss and id then (if sure then L("Tirar mesmo?", "Remove?") else L("Tirar", "Remove")) else nil
			if word then
				local b = UI.button(side, word, function()
					if me then return Net.fire("PartyLeave", true) end
					if not sure then
						c.mem.kick = id
						task.delay(3, function() if c.mem.kick == id then c.mem.kick = nil c.draw() end end)
						return c.draw()
					end
					c.mem.kick = nil
					c.ask("kick", "PartyRemove", { userId = id })
				end, { Name = "Seat" .. i, Size = UDim2.fromOffset(SEAT - 8, 44), Position = UDim2.new(0, x + 4, 1, -48), TextSize = 13, ZIndex = 3 })
				if not me and c.waiting("kick") then UI.off(b, true) end
			end
		else
			local first = i == n + 1
			Icons.put(side, "plus", if first then 30 else 20, UDim2.fromOffset(mx - (if first then 15 else 10), floor - (if first then 44 else 34)), 3)
			K.text(side, L("lugar vazio", "empty seat"), x + 3, y, SEAT - 6, 12, { TextColor3 = T.dim, TextXAlignment = mid, ZIndex = 3 }, 1)
			if first then
				-- a lista de amigos do Roblox; quem já está neste servidor aparece embaixo, na lista
				local main = #party <= 1 and not c.info.invite
				local b = UI.button(side, L("Chamar\num amigo", "Invite\na friend"), function()
					task.spawn(function() if not M.inviteFriend() then UI.toast(L("Este aparelho não deixa convidar agora.", "This device can't send invites right now."), T.bad) end end)
				end, { Name = "Seat" .. i, Size = UDim2.fromOffset(SEAT - 4, 48), Position = UDim2.new(0, x + 2, 1, -52), TextSize = 13, TextWrapped = true, ZIndex = 3 })
				if main then UI.main(b) b:SetAttribute("PadFirst", true) end
			end
		end
	end
	return h
end
function M.party(c: K.Ctx)
	local party: { any } = c.info.party or {}
	local boss = false
	for _, m in party do if m.leader and same(m, lp) then boss = true end end
	local top = circle(c, party, boss) + 5
	local l = K.list(c.body, "", 0, top, K.W, K.H - top)
	-- convite esperando resposta: aqui também dá para responder, inclusive com o controle
	local inv = c.info.invite
	if inv then
		K.row(l, inv .. L(" chamou você!", " invited you!"), if K.big() > 1 then nil else L("Quem aceita luta junto.", "Say yes and fight together."), L("Aceitar", "Accept"), function() c.info.answer(true) end, { main = true, icon = "party", bw = 100, also = { L("Recusar", "Decline"), function() c.info.answer(false) end } })
	end
	local others = 0
	for _, p in Players:GetPlayers() do
		if p ~= lp and not M.inParty(party, p) then
			others += 1
			if others == 1 then K.section(l, L("AQUI NO SERVIDOR", "ON THIS SERVER")) end
			local id = "invite" .. p.UserId
			local taken, lv = p:GetAttribute("PartyId") ~= nil, p:GetAttribute("Level")
			local bits = {}
			if type(lv) == "number" then table.insert(bits, ("%s %d"):format(Text.get("lv"), lv)) end
			if taken then table.insert(bits, L("já tem grupo", "already in a party")) end
			K.row(l, p.DisplayName, if #bits > 0 then table.concat(bits, "  ·  ") else nil, if c.waiting(id) then L("Enviando...", "Sending...") else L("Chamar", "Invite"), function() c.ask(id, "PartyInvite", { userId = p.UserId }) end, { look = if c.info.lookOf then c.info.lookOf(p) else nil, icon = if c.info.lookOf then nil else "trainer", off = taken or c.waiting(id) or #party >= B.Coop.MaxPlayers })
		end
	end
	if others == 0 and #party <= 1 then K.note(l, L("Só você por aqui agora. No mapa, chegue perto de alguém para chamar.", "Just you here for now. On the map, walk up to someone to invite them.")) end
end

-- ===== Opções =====
-- cada linha se acha pelo desenho, sem ler a língua: é aqui que se troca o idioma
local OPT: { [string]: string } = { musicVolume = "music", sfxVolume = "sound", shake = "shake", reducedFlash = "flash", assisted = "wait", textScale = "letter", swapSides = "swap", lowFx = "phone", quietGuide = "talk", language = "globe" }
function M.options(c: K.Ctx)
	local l = K.list(c.body, "", 0, 0, K.W, K.H)
	local st = c.settings
	local function set(k: string, v: any) Net.fire("SetSetting", { key = k, value = v }) end
	local function near(list: { number }, v: number): number
		local best, d = 1, math.huge
		for i, x in list do if math.abs(x - v) < d then best, d = i, math.abs(x - v) end end
		return best
	end
	local names: { [string]: { string } } = {
		musicVolume = { L("Música", "Music"), L("Volume da trilha.", "Soundtrack volume.") },
		sfxVolume = { L("Efeitos", "Effects"), L("Golpes, botões e avisos.", "Hits, buttons and cues.") },
		shake = { L("Tremor", "Shake"), L("Quanto a câmera balança nos golpes.", "How much the camera shakes on hits.") },
		reducedFlash = { L("Menos clarão", "Less flash"), L("Clarões fracos e sem faíscas.", "Dim flashes and no sparks.") },
		assisted = { L("Tempo assistido", "Assisted timing"), L("Mais tempo para o Parry e duas tentativas por golpe.", "More time to Parry and two tries per hit.") },
		textScale = { L("Tamanho da letra", "Text size"), L("Vale para todas as telas.", "For every screen.") },
		swapSides = { L("Trocar os lados", "Swap sides"), L("Botões da luta na outra mão.", "Fight buttons on the other hand.") },
		lowFx = { L("Menos efeitos", "Fewer effects"), L("Para celular que esquenta ou trava.", "For phones that heat up or stutter.") },
		quietGuide = { L("Pavio calado", "Quiet Wick"), L("Ele continua ao seu lado, mas sem falar.", "He stays by your side, but won't talk.") },
		language = { L("Idioma", "Language"), L("Menus, nomes e história.", "Menus, names and story.") },
	}
	for _, k in Settings.Order do
		local v = st[k]
		local n, icon = names[k] or { k, "" }, OPT[k] or "options"
		if k == "musicVolume" or k == "sfxVolume" then K.choice(l, n[1], n[2], { "0", "25", "50", "75", "100" }, near(Settings.Volumes, v or 0.8), function(i) set(k, Settings.Volumes[i]) end, 48, icon)
		elseif k == "shake" then K.choice(l, n[1], n[2], { L("Nada", "Off"), L("Pouco", "Low"), "Normal" }, near(Settings.Shakes, v or 1), function(i) set(k, Settings.Shakes[i]) end, 70, icon)
		elseif k == "textScale" then K.choice(l, n[1], n[2], { "Normal", L("Grande", "Large"), L("Maior", "Largest") }, near(Settings.TextScales, v or 1), function(i) set(k, Settings.TextScales[i]) end, 70, icon)
		elseif k == "language" then K.choice(l, n[1], n[2], { "Português", "English" }, if v == "en" then 2 else 1, function(i) set(k, if i == 2 then "en" else "pt") end, 92, icon)
		else K.choice(l, n[1], n[2], { L("Não", "No"), L("Sim", "Yes") }, if v == true then 2 else 1, function(i) set(k, i == 2) end, 70, icon) end
	end
	-- código de presente
	if c.on("Codes") then
		K.section(l, L("CÓDIGO DE PRESENTE", "GIFT CODE"))
		local r = UI.frame(l, { Size = UDim2.fromOffset(K.W - 8, 54), BackgroundColor3 = T.panel2, LayoutOrder = K.next() })
		UI.px(r, T.line)
		Icons.put(r, "gift", 30, UDim2.new(0, 11, 0.5, -15), 2)
		local box = K.field(r, 48, 5, K.W - 8 - 168, L("Toque e digite o código", "Tap and type the code"), c.mem.code or "", 24, function(text) c.mem.code = text end)
		local b = UI.button(r, if c.waiting("code") then "..." else L("Usar", "Redeem"), function()
			local code = (box.Text:gsub("%s", ""))
			if code == "" then return K.focus(box) end
			c.mem.codeSays = nil
			c.ask("code", "RedeemCode", { code = code })
		end, { Size = UDim2.fromOffset(106, 44), Position = UDim2.new(1, -112, 0, 5), TextSize = 13 })
		if c.waiting("code") then UI.off(b, true) end
		if c.mem.codeSays then K.note(l, c.mem.codeSays, if c.mem.codeOk then T.good else Color3.fromRGB(255, 150, 140)) end
	end
	K.section(l, L("SUAS AVENTURAS", "YOUR ADVENTURES"))
	K.row(l, L("Trocar de aventura", "Switch adventure"), L("Volta para a tela de título. O jogo já está salvo.", "Back to the title screen. Your game is saved."), L("Ir", "Go"), function() c.info.title() end, { icon = "back", bw = 72 })
end
return M
