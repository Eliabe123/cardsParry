--!strict
-- Abas Banca (compras com ouro), Grupo e Opções.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local SocialService = game:GetService("SocialService")
local UI = require(script.Parent.UI)
local K = require(script.Parent.MenuKit)
local Net = require(RS.Shared.NetClient)
local B = require(RS.Shared.Configs.BalanceConfig)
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
	if s.gold < B.Economy.Prices.seal then return L("Bolsa vazia? Vai lutar. Eu espero.", "Empty purse? Go fight. I'll wait.") end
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
	item(L("Carta de Selo", "Seal Card"), L("Captura uma criatura enfraquecida.", "Captures a weakened creature."), B.Economy.Prices.seal, { item = "seal" }, false, "seal", nil, true)
	local lv = Gear.weaponLevel(tr, tr.weapon)
	local cost = Gear.UpgradeCosts[lv + 1]
	if cost then
		local pct = math.floor(Gear.UpgradeStep * 100 * (lv + 1) + 0.5)
		item(L("Melhorar: ", "Upgrade: ") .. nm(Gear.Weapons[tr.weapon].name) .. " +" .. (lv + 1), L(("+%d%% no seu dano e na Postura dos tiros."):format(pct), ("+%d%% to your damage and shot Posture."):format(pct)), cost, { item = "upgrade" }, false, tr.weapon)
	else
		K.row(l, Trainer.weaponName(tr, tr.weapon), L("No máximo. A Dona Brasa não acha mais onde bater.", "Maxed out. Dona Brasa can't find a spot left to hammer."), nil, nil, { icon = tr.weapon })
	end
	K.section(l, L("ÓLEO: SÓ UM POR VEZ", "OIL: ONE AT A TIME"))
	for _, el in K.Elements do item(L("Óleo de ", "Oil: ") .. nm(Gear.Oils[el]), L(("Sua Mira aplica %s por 3 lutas."):format(Text.get(el)), ("Your Aim applies %s for 3 fights."):format(Text.get(el))), B.Economy.Prices.oil, { item = "oil", element = el }, false, "oil", Cards.Elements[el]) end
	K.section(l, L("PARA USAR", "TO WEAR"))
	for _, id in { "sling", "bow" } do item(nm(Gear.Weapons[id].name), nm(Gear.Weapons[id].desc), B.Economy.Prices[id], { item = id }, s.flags["own_" .. id] == true, id) end
	-- relíquia só entra na banca quando a pessoa já sabe o que é
	if c.open("relics") then
		for _, id in Gear.RelicOrder do item(nm(Gear.Relics[id].name), nm(Gear.Relics[id].desc), B.Economy.Prices.relic, { item = id }, s.flags["relic_" .. id] == true, id) end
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
function M.party(c: K.Ctx)
	local l = K.list(c.body, "", 0, 0, K.W, K.H)
	local party: { any } = c.info.party or {}
	local boss = false
	for _, m in party do if m.leader and same(m, lp) then boss = true end end
	-- convite esperando resposta: aqui também dá para responder, inclusive com o controle
	local inv = c.info.invite
	if inv then
		K.row(l, inv .. L(" chamou você!", " invited you!"), L("Quem aceita luta junto.", "Say yes and fight together."), L("Aceitar", "Accept"), function() c.info.answer(true) end, { main = true, icon = "party" })
		K.row(l, L("Agora não?", "Not now?"), nil, L("Recusar", "Decline"), function() c.info.answer(false) end, { icon = "back" })
	end
	if #party > 1 then
		K.section(l, L(("SEU GRUPO %d/%d"):format(#party, B.Coop.MaxPlayers), ("YOUR PARTY %d/%d"):format(#party, B.Coop.MaxPlayers)))
		for _, m in party do
			local me, id = same(m, lp), m.userId
			local sub = (if m.leader then L("Líder", "Leader") else L("No grupo", "In the party")) .. (if m.level then ("  ·  %s %d"):format(Text.get("lv"), m.level) else "") .. (if m.inBattle then L("  ·  em luta", "  ·  fighting") else "")
			local sure = id ~= nil and c.mem.kick == id
			K.row(l, m.name .. (if me then L("  (você)", "  (you)") else ""), sub, if me then L("Sair", "Leave") elseif boss and id then (if sure then L("Tirar mesmo?", "Remove?") else L("Tirar", "Remove")) else nil, function()
				if me then return Net.fire("PartyLeave", true) end
				if not sure then
					c.mem.kick = id
					task.delay(3, function() if c.mem.kick == id then c.mem.kick = nil c.draw() end end)
					return c.draw()
				end
				c.mem.kick = nil
				c.ask("kick", "PartyRemove", { userId = id })
			end, { icon = if m.leader then "star" else "party", on = me, off = not me and c.waiting("kick") })
		end
	end
	K.row(l, L("Chamar um amigo", "Invite a friend"), L("Abre a sua lista de amigos do Roblox.", "Opens your Roblox friends list."), L("Chamar", "Invite"), function()
		task.spawn(function() if not M.inviteFriend() then UI.toast(L("Este aparelho não deixa convidar agora.", "This device can't send invites right now."), T.bad) end end)
	end, { icon = "plus", main = #party <= 1 and not inv })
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
			K.row(l, p.DisplayName, if #bits > 0 then table.concat(bits, "  ·  ") else nil, if c.waiting(id) then L("Enviando...", "Sending...") else L("Chamar", "Invite"), function() c.ask(id, "PartyInvite", { userId = p.UserId }) end, { icon = "trainer", off = taken or c.waiting(id) or #party >= B.Coop.MaxPlayers })
		end
	end
	if others == 0 and #party <= 1 then K.note(l, L("Só você por aqui agora. No mapa, chegue perto de alguém para chamar.", "Just you here for now. On the map, walk up to someone to invite them.")) end
end

-- ===== Opções =====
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
		language = { L("Idioma", "Language"), L("Menus, nomes e história.", "Menus, names and story.") },
	}
	for _, k in Settings.Order do
		local v = st[k]
		local n = names[k] or { k, "" }
		if k == "musicVolume" or k == "sfxVolume" then K.choice(l, n[1], n[2], { "0", "25", "50", "75", "100" }, near(Settings.Volumes, v or 0.8), function(i) set(k, Settings.Volumes[i]) end, 48)
		elseif k == "shake" then K.choice(l, n[1], n[2], { L("Nada", "Off"), L("Pouco", "Low"), "Normal" }, near(Settings.Shakes, v or 1), function(i) set(k, Settings.Shakes[i]) end, 70)
		elseif k == "textScale" then K.choice(l, n[1], n[2], { "Normal", L("Grande", "Large"), L("Maior", "Largest") }, near(Settings.TextScales, v or 1), function(i) set(k, Settings.TextScales[i]) end, 70)
		elseif k == "language" then K.choice(l, n[1], n[2], { "Português", "English" }, if v == "en" then 2 else 1, function(i) set(k, if i == 2 then "en" else "pt") end, 92)
		else K.choice(l, n[1], n[2], { L("Não", "No"), L("Sim", "Yes") }, if v == true then 2 else 1, function(i) set(k, i == 2) end, 70) end
	end
	-- código de presente
	if c.on("Codes") then
		K.section(l, L("CÓDIGO DE PRESENTE", "GIFT CODE"))
		local r = UI.frame(l, { Size = UDim2.fromOffset(K.W - 8, 54), BackgroundColor3 = T.panel2, LayoutOrder = K.next() })
		UI.px(r, T.line)
		local box = K.field(r, 6, 5, K.W - 8 - 126, L("Toque e digite o código", "Tap and type the code"), c.mem.code or "", 24, function(text) c.mem.code = text end)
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
