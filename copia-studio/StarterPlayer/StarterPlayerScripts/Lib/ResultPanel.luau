--!strict
-- Painel do fim da luta: Estilo, XP, ouro, materiais, prêmio raro, e o que a derrota pôs em risco. Só desenha: tudo já foi decidido pelo servidor.
local RS = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local UI = require(script.Parent.UI)
local Icons = require(script.Parent.Icons)
local Sfx = require(script.Parent.Sfx)
local Flame = require(script.Parent.PixelFlame)
local B = require(RS.Shared.Configs.BalanceConfig)
local Cards = require(RS.Shared.Configs.Cards)
local Enemies = require(RS.Shared.Configs.Enemies)
local Gear = require(RS.Shared.Configs.Gear)
local Keepsakes = require(RS.Shared.Configs.Keepsakes)
local Text = require(RS.Shared.Configs.Text)
local CM = require(RS.Shared.Logic.CombatMath)
local DefeatTip = require(RS.Shared.Logic.DefeatTip)
local Animator = require(script.Parent.SpriteAnimator)
local Extra = require(script.Parent.ExtraResult) -- Provas do Bento: estrelas no lugar do prêmio
local T = UI.T
local P = {}
local W, PAD = 330, 14
P.main = nil :: (() -> ())? -- o que o botão principal do painel aberto faz: a tecla Enter faz o mesmo (CombatController)
P.Rank = { D = T.dim, C = T.text, B = T.good, A = T.parry, S = T.accent, SS = T.trap } :: { [string]: Color3 }
local function two(pt: string, en: string): string return if Text.lang == "en" then en else pt end
local MID = Enum.TextXAlignment.Center

-- dica com 3º campo só aparece contra quem faz aquilo; o 4º diz se ela só vale sem (false) ou com (true) "Menos clarão", que apaga o branco do corpo
local TIPS: { { any } } = {
	{ "Espere o clarão branco. Aí sim, Parry.", "Wait for the white flash. Then Parry.", nil, false },
	{ "Espere a forma engrossar. Aí sim, Parry.", "Wait for the shape to thicken. Then Parry.", nil, true },
	{ "Finta não tem clarão. Não caia nela.", "Feints have no flash. Don't bite.", "fake", false },
	{ "Finta não acende forma nenhuma. Não caia nela.", "Feints draw no shape. Don't bite.", "fake", true },
	{ "Losango roxo não aceita Parry. Esquive.", "A purple diamond can't be parried. Dodge.", "special" },
	{ "Mirar gasta pouco e quebra a Postura.", "Aim is cheap and breaks Posture." },
	{ "Óleo certo na besta acerta o ponto fraco.", "The right oil on your weapon hits the weak spot." },
	{ "Um Tanque na frente segura parte do golpe por você.", "A Tank up front soaks part of each hit for you." },
	{ "Carta com REAGE! bate bem mais forte.", "Cards marked REACTS! hit much harder." },
}
-- a dica que fala do que a pessoa fez nesta luta (Logic/DefeatTip): a mesma nunca sai duas vezes seguidas
local WHY: { [string]: (w: any) -> (string, string) } = {
	flask = function(w)
		if w.n == 1 then return "Você caiu com um Frasco cheio. Da próxima, beba!", "You fell with a full Flask. Drink it next time!" end
		return ("Você caiu com %d Frascos cheios. Da próxima, beba!"):format(w.n), ("You fell with %d full Flasks. Drink up next time!"):format(w.n)
	end,
	special = function() return "Losango roxo não aceita Parry. Esquive.", "A purple diamond can't be parried. Dodge." end,
	fake = function(w)
		if Animator.calm then return ("Finta pegou você %d vezes. Sem forma em volta dele, não aperte."):format(w.n), ("Feints got you %d times. No shape around it, no press."):format(w.n) end
		return ("Finta pegou você %d vezes. Sem clarão branco, não aperte."):format(w.n), ("Feints got you %d times. No white flash, no press."):format(w.n)
	end,
	parry = function(w) return ("Entraram %d de %d Parries. A Esquiva dá mais tempo: misture."):format(w.n, w.m), ("%d of %d Parries landed. Dodge gives you more time: mix them."):format(w.n, w.m) end,
	weak = function(w)
		local a, b, c, s = Text.get(w.a), Text.get(w.b), if w.c then Text.get(w.c) else nil, w.s and Cards.Species[w.s]
		return ("%s apanha de %s."):format(a, b) .. (if s then (" Troque por %s."):format(s.name.pt) elseif c then (" Você tem carta de %s: leve."):format(c) else ""),
			("%s is weak to %s."):format(a, b) .. (if s then (" Swap to %s."):format(s.name.en) elseif c then (" You own a %s card: bring it."):format(c) else "")
	end,
	-- o poder da Elite, com o nome na frente: "Sedenta: cura a cada golpe que você deixa passar."
	elite = function(w)
		local e = Enemies.Elites[w.a]
		return e.pt .. ": " .. e.tip.pt:sub(1, 1):lower() .. e.tip.pt:sub(2), e.en .. ": " .. e.tip.en:sub(1, 1):lower() .. e.tip.en:sub(2)
	end,
	streak = function(w)
		return ("Sequência de %d: ela batia %d%% mais forte. Descansar na fogueira zera isso."):format(w.n, w.m), ("Streak of %d: it was hitting %d%% harder. Resting at a campfire resets that."):format(w.n, w.m)
	end,
	held = function(w)
		if Animator.calm then return ("O quadrado laranja pegou você %d vezes. Ele segura o golpe: espere engrossar."):format(w.n), ("The orange square got you %d times. It holds the hit: wait until it thickens."):format(w.n) end
		return ("O quadrado laranja pegou você %d vezes. Ele segura o golpe: espere o clarão."):format(w.n), ("The orange square got you %d times. It holds the hit: wait for the flash."):format(w.n)
	end,
	dodge = function(w) return ("Entraram %d de %d Esquivas. Espere a forma fechar em cima dele."):format(w.n, w.m), ("%d of %d Dodges landed. Wait for the shape to close in."):format(w.n, w.m) end,
	-- o que dá para fazer agora, fora da luta
	talent = function() return "Tem um Talento esperando você no Menu, em Treinador.", "A Talent is waiting for you in the Menu, under Trainer." end,
	arm = function(w) return ("Seu ouro já paga a melhoria da arma na Dona Brasa (%d)."):format(w.n), ("You can afford a weapon upgrade at Dona Brasa's (%d)."):format(w.n) end,
	level = function(w) return ("Ele é nível %d, você é %d. Ganhe um nível no caminho e volte."):format(w.n, w.m), ("It's level %d, you're %d. Gain a level and come back."):format(w.n, w.m) end,
	save = function(w) return ("Faltam %d de ouro para a Dona Brasa melhorar sua arma."):format(w.n), ("%d more gold and Dona Brasa can upgrade your weapon."):format(w.n) end,
	ap = function(w) return ("Sobraram %d AP. Técnica bate bem mais que o ataque."):format(w.n), ("%d AP left over. Techniques hit much harder."):format(w.n) end,
}
-- 1º o erro desta luta que não foi dito da última vez; depois o que dá para fazer agora, revezando; se só sobrou o repetido, é ele mesmo:
-- a verdade de novo vale mais que uma dica sorteada
local lastWhy, count = "", 0
local shown: { [string]: number } = {}
local lastTip: { any }? = nil
local function tipFor(r: any, state: any): (string, string?)
	local pick: any = nil
	for _, w in r.why or {} do
		if not WHY[w.k] or w.k == lastWhy then continue end
		if not DefeatTip.Action[w.k] then pick = w break end
		if not pick or (shown[w.k] or 0) < (shown[pick.k] or 0) then pick = w end
	end
	pick = pick or (r.why or {})[1]
	if pick and WHY[pick.k] then
		count += 1
		lastWhy, shown[pick.k] = pick.k, count
		return two(WHY[pick.k](pick)), pick.k
	end
	lastWhy = ""
	local def = r.bossId and Enemies.Bosses[r.bossId]
	local does: { [string]: boolean } = { special = state ~= nil and state.trapUseful == true }
	for _, combo in if def then def.combos else {} do for _, h in combo do if h.fake then does.fake = true end end end
	local bag = {}
	for _, t in TIPS do if (not t[3] or does[t[3] ]) and (t[4] == nil or t[4] == Animator.calm) and t ~= lastTip then table.insert(bag, t) end end
	local t = bag[math.random(1, #bag)]
	lastTip = t
	return two(t[1], t[2])
end

-- o que cada vitória conta, do mais importante para o menos: aparecem no máximo três linhas
local function news(r: any, rw: any): { { any } }
	local out: { { any } } = {}
	-- o nível tem quadro próprio (P.show); aqui fica só o Talento que veio com ele
	local ups, each = rw.levelUps or 0, B.Progression.LevelsPerTalent
	if ups > 0 and math.floor(rw.level / each) > math.floor((rw.level - ups) / each) then table.insert(out, { two("Tem Talento novo para escolher.", "A new Talent awaits."), T.parry }) end
	local rare = rw.rare
	if rare and rare.kind == "relic" and rare.id then local g = Gear.Relics[rare.id] table.insert(out, { two("Relíquia rara: ", "Rare relic: ") .. Text.pick(g.name) .. "\n" .. Text.pick(g.desc), T.accent })
	elseif rare and rare.gold then table.insert(out, { two(("Prêmio repetido: virou %d de ouro."):format(rare.gold), ("Repeat prize: turned into %d gold."):format(rare.gold)), T.accent })
	elseif rare and rare.kind == "card" then table.insert(out, { two("Prêmio raro: ", "Rare prize: ") .. Text.pick(Cards.Species[rare.id].name) .. ", Sync " .. rare.sync, T.accent }) end
	if rw.drop then table.insert(out, { two("Carta: ", "Card: ") .. Text.pick(Cards.Species[rw.drop].name), T.accent }) end
	if rw.hunted then table.insert(out, { Text.pick(Keepsakes.Items.hunter.name) .. two(": prêmio em dobro!", ": double reward!"), Keepsakes.Items.hunter.color }) end
	if rw.learned then table.insert(out, { two(("Você aprendeu %s! Prenda em uma carta, na fogueira."), ("You learned %s! Set it on a card, at the campfire.")):format(Text.pick(Gear.Relics[rw.learned].name)), T.trap }) end
	if rw.pouchSafe then table.insert(out, { two("Revanche! A bolsa voltou inteira.", "Payback! Your pouch is safe."), T.good }) end
	if rw.prize then table.insert(out, { two(("1ª vitória do dia: +%d de ouro, +%d Selos"):format(rw.prize.gold, rw.prize.seals), ("First win today: +%d gold, +%d Seals"):format(rw.prize.gold, rw.prize.seals)), T.accent })
	elseif r.daily then table.insert(out, { two("Memória do Dia: veja o placar na fogueira", "Daily Memory: see the campfire board"), T.text }) end
	if (rw.streak or 0) > 1 then table.insert(out, { if rw.streak == 2 then two("Sequência de 2: criaturas mais bravas, prêmio maior", "Streak of 2: angrier creatures, bigger prize") else two("Sequência de " .. rw.streak, "Streak of " .. rw.streak), T.text }) end -- a explicação só na primeira vez
	if rw.oilLeft then table.insert(out, { if rw.oilLeft > 0 then two(("Óleo: mais %d %s"):format(rw.oilLeft, if rw.oilLeft == 1 then "luta" else "lutas"), ("Oil: %d %s left"):format(rw.oilLeft, if rw.oilLeft == 1 then "fight" else "fights")) else two("O óleo acabou", "The oil ran out"), T.dim }) end
	return out
end

-- luta de passo da Jornada: a derrota chama de volta. n = quantas vezes a criatura já cansou (mensagem Step "lost"): chega antes ou depois do painel
local call: TextLabel? = nil
local weary = { n = 0, at = -99 }
local function calls(): string
	if weary.n > 0 and os.clock() - weary.at < 20 then return two("Ela está mais cansada agora", "It's more tired now") end
	return two("Ela continua lá, e você já sabe como ela bate.", "It's still there, and now you know how it hits.")
end
function P.tired(n: any)
	weary = { n = tonumber(n) or 0, at = os.clock() }
	if call and call.Parent then call.Text = calls() end
end
export type Opts = { state: any, slot: any, step: boolean?, retry: ((TextButton) -> ())?, assist: (() -> ())?, close: () -> () } -- assist = liga o tempo assistido
function P.show(gui: Instance, r: any, o: Opts): Frame
	local rw = r.rewards or {}
	local win = r.win == true
	local f = UI.panel(gui, { Size = UDim2.fromOffset(W, 250), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(1, 20, 0.5, 0), ZIndex = 50 })
	local y = 50
	-- cada coisa entra na sua vez, com um estalo
	local step = 0
	local function enter(item: any)
		step += 1
		local goal = item.Position
		item.Visible = false
		task.delay(0.22 + step * 0.13, function()
			if not item.Parent then return end
			item.Position = goal + UDim2.fromOffset(24, 0)
			item.Visible = true
			UI.tween(item, 0.18, { Position = goal })
			Sfx.play("click", 0.1, 0.7)
		end)
	end
	-- parágrafo no meio, da altura que o texto pede
	local function say(text: string, color: Color3, size: number, bold: boolean?)
		local font = if bold then T.fontBold else T.font
		local h = 0
		for _, l in string.split(text, "\n") do h += math.max(size + 3, TextService:GetTextSize(l, size, font, Vector2.new(W - 2 * PAD, 1000)).Y) end
		enter(UI.label(f, text, { Size = UDim2.new(1, -2 * PAD, 0, h + 2), Position = UDim2.fromOffset(PAD, y), TextXAlignment = MID, TextSize = size, Font = font, TextColor3 = color, ZIndex = 51 }))
		y += h + 7
	end
	-- quadro de destaque: ícone, texto e cor
	local function box(icon: string, text: string, color: Color3, h: number): Frame
		local b = UI.frame(f, { Size = UDim2.new(1, -2 * PAD, 0, h), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(W / 2, y + h / 2), BackgroundColor3 = color:Lerp(T.ink, 0.78), ZIndex = 51 })
		UI.px(b, color)
		Icons.put(b, icon, 22, UDim2.new(0, 9, 0.5, -11), 52)
		UI.label(b, text, { Size = UDim2.new(1, -46, 1, 0), Position = UDim2.fromOffset(38, 0), Font = T.fontBold, TextSize = 13, TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.25), ZIndex = 52 })
		enter(b)
		y += h + 6
		return b
	end
	-- a bolsa que ficou: o desenho e a quantidade de cada elemento, para ninguém ler "5 de ouro"
	local function bagBox(bag: { [string]: number }, text: string)
		local tall = TextService:GetTextSize(text, 13, T.fontBold, Vector2.new(W - 2 * PAD - 18, 1000)).Y
		local b = UI.frame(f, { Size = UDim2.new(1, -2 * PAD, 0, tall + 40), Position = UDim2.fromOffset(PAD, y), BackgroundColor3 = T.break_:Lerp(T.ink, 0.78), ZIndex = 51 })
		UI.px(b, T.break_)
		local list = {}
		for _, el in { "Fire", "Water", "Lightning", "Wind", "Earth" } do if (bag[el] or 0) > 0 then table.insert(list, el) end end
		local wide = 52
		local x = (W - 2 * PAD - #list * wide) / 2
		for i, el in list do
			Icons.put(b, el, 22, UDim2.fromOffset(x + (i - 1) * wide + 2, 6), 52)
			UI.label(b, tostring(bag[el]), { Size = UDim2.fromOffset(wide - 28, 22), Position = UDim2.fromOffset(x + (i - 1) * wide + 28, 6), Font = T.fontBold, TextSize = 15, TextWrapped = false, ZIndex = 52 })
		end
		UI.label(b, text, { Size = UDim2.new(1, -18, 0, tall + 4), Position = UDim2.fromOffset(9, 31), Font = T.fontBold, TextSize = 13, TextXAlignment = MID, TextColor3 = T.break_:Lerp(Color3.new(1, 1, 1), 0.25), ZIndex = 52 })
		enter(b)
		y += tall + 46
	end

	local title = if r.trial and win then two("Prova vencida!", "Trial passed!") elseif r.trial then two("A prova continua", "The trial stands") elseif r.lesson and win then two("Aula concluída!", "Lesson complete!") elseif r.result == "Captured" then Text.get("captured") elseif win then Text.get("victory") else Text.get("defeat")
	UI.label(f, title, { Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, 8), TextXAlignment = MID, Font = T.fontPixel, TextSize = 24, TextColor3 = if win then T.accent else T.bad, TextStrokeTransparency = 0, TextStrokeColor3 = T.ink, ZIndex = 51 })
	if rw.extra and rw.extra.kind == "trial" then
		y = Extra.trial(f, y, rw.extra, W, o.close)
	elseif win and rw.trial then
		say(two("O vale viu. Agora é o nome novo.", "The valley saw it. Now comes the new name."), T.text, 16)
	elseif win and rw.lesson then
		say(two("Aula não dá prêmio, mas a mão fica mais rápida.", "Lessons give no prize, but your hands get faster."), T.text, 16)
	elseif win and rw.eligible == false then
		say(two("Você jogou menos da metade dos turnos.\nSem prêmio desta vez.", "You played less than half of the turns.\nNo reward this time."), T.text, 16)
	elseif win and rw.xp then
		local rank: string = rw.rank or r.rank or "D"
		local medal = UI.frame(f, { Size = UDim2.fromOffset(68, 68), Position = UDim2.fromOffset(PAD, y), BackgroundColor3 = Color3.fromRGB(14, 12, 22), ZIndex = 51 })
		UI.px(medal, if rank == "S" or rank == "SS" then P.Rank[rank] else T.edge)
		-- S e SS: a medalha pega fogo
		if rank == "S" or rank == "SS" then Flame.ui(medal, UDim2.fromOffset(56, 50), UDim2.fromOffset(6, 4), if rank == "SS" then Flame.VIOLET else Flame.WARM, 51) end
		UI.label(medal, rank, { Size = UDim2.fromScale(1, 0.78), TextXAlignment = MID, Font = T.fontPixel, TextSize = if #rank > 1 then 34 else 54, TextColor3 = if rank == "S" or rank == "SS" then Color3.new(1, 1, 1) else P.Rank[rank] or T.text, TextStrokeTransparency = if rank == "S" or rank == "SS" then 0 else 1, TextStrokeColor3 = T.ink, ZIndex = 56 })
		UI.label(medal, Text.get("rank"), { Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 0, 1, -17), TextXAlignment = MID, TextSize = 11, TextColor3 = T.dim, ZIndex = 56 })
		enter(medal)
		local x = PAD + 68 + 14
		enter(Icons.put(f, "star", 24, UDim2.fromOffset(x, y + 5), 51))
		enter(UI.label(f, ("%s  +%d"):format(Text.get("xp"), rw.xp), { Size = UDim2.fromOffset(180, 30), Position = UDim2.fromOffset(x + 32, y + 2), Font = T.fontBold, TextSize = 21, TextColor3 = T.parry, ZIndex = 51 }))
		enter(Icons.put(f, "coin", 24, UDim2.fromOffset(x, y + 39), 51))
		enter(UI.label(f, ("%s  +%d"):format(Text.get("gold"), rw.gold), { Size = UDim2.fromOffset(180, 30), Position = UDim2.fromOffset(x + 32, y + 36), Font = T.fontBold, TextSize = 21, TextColor3 = T.accent, ZIndex = 51 }))
		y += 78
		-- subir de nível é a maior notícia da luta: quadro próprio, letra grande, salto e som no mesmo instante
		local ups = rw.levelUps or 0
		if ups > 0 then
			local b = box("star", "", T.accent, 40)
			UI.label(b, two(("NÍVEL %d!"):format(rw.level), ("LEVEL %d!"):format(rw.level)), { Name = "Nivel", Size = UDim2.fromScale(1, 1), TextXAlignment = MID, Font = T.fontPixel, TextSize = 20, TextColor3 = T.accent, TextWrapped = false, ZIndex = 53 })
			local pop = UI.new("UIScale", b, { Scale = 1.3 })
			task.delay(0.22 + step * 0.13, function() if b.Parent then UI.tween(pop, 0.25, { Scale = 1 }, Enum.EasingStyle.Back) Sfx.play("perfect") Sfx.play("good") end end)
		end
		-- barra de nível: enche do que era até o que ficou
		local tr = o.slot and o.slot.trainer
		if tr and tr.level < B.Progression.MaxLevel then
			local need = CM.xpForLevel(tr.level)
			-- o nível à esquerda e quanto falta à direita, fora da barra: dentro dela a letra clara sumia no azul
			local row = UI.frame(f, { Size = UDim2.new(1, -2 * PAD, 0, 16), Position = UDim2.fromOffset(PAD, y), BackgroundTransparency = 1, ZIndex = 51 })
			UI.label(row, Text.get("lv") .. " " .. tr.level, { Size = UDim2.fromScale(0.5, 1), Font = T.fontBold, TextSize = 14, TextWrapped = false, ZIndex = 52 })
			UI.label(row, ("%d / %d"):format(tr.xp, need), { Size = UDim2.fromScale(0.5, 1), Position = UDim2.fromScale(0.5, 0), Font = T.fontBold, TextSize = 14, TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 52 })
			enter(row)
			y += 18
			local bar = UI.bar(f, T.parry, { Position = UDim2.fromOffset(PAD, y), Size = UDim2.new(1, -2 * PAD, 0, 12), ZIndex = 51 })
			bar.set(if ups > 0 then 0 else math.clamp((tr.xp - rw.xp) / need, 0, 1), false)
			task.delay(0.8, function() if f.Parent then bar.set(tr.xp / need) end end)
			enter(bar.frame)
			y += 20
		end
		-- o que foi para a bolsa: desenho e quantidade
		local loot: { { any } } = {}
		if rw.materials then table.insert(loot, { rw.materials.element, "+" .. rw.materials.n, Cards.Elements[rw.materials.element] }) end
		if (rw.seals or 0) > 0 then table.insert(loot, { "seal", "+" .. rw.seals, T.bad }) end
		if rw.rare and rw.rare.kind == "relic" and rw.rare.id then table.insert(loot, { rw.rare.id, two("rara!", "rare!"), T.accent, true }) end
		if rw.rare and rw.rare.gold then table.insert(loot, { "coin", "+" .. rw.rare.gold, T.accent, true }) end
		if #loot > 0 then
			local wide = 78
			local left = (W - #loot * wide - (#loot - 1) * 6) / 2
			for i, l in loot do
				local c = UI.frame(f, { Size = UDim2.fromOffset(wide, 34), Position = UDim2.fromOffset(left + (i - 1) * (wide + 6), y), BackgroundColor3 = (l[3] :: Color3):Lerp(T.ink, 0.78), ZIndex = 51 })
				UI.px(c, if l[4] then T.accent else (l[3] :: Color3):Lerp(T.ink, 0.35))
				Icons.put(c, l[1], 22, UDim2.fromOffset(8, 6), 52)
				UI.label(c, l[2], { Size = UDim2.new(1, -38, 1, 0), Position = UDim2.fromOffset(35, 0), Font = T.fontBold, TextSize = 15, TextWrapped = false, ZIndex = 52 })
				enter(c)
			end
			y += 41
		end
		-- Lembranças: quanto falta para escolher outra, ou o que aconteceu com as que a pessoa levava
		local kp = rw.keep
		for i, n in news(r, rw) do
			if i > 3 - (if ups > 0 then 1 else 0) - (if kp then 1 else 0) then break end -- o quadro do nível e o das Lembranças já são dois dos três
			say(n[1], n[2], 14, i == 1)
		end
		if kp and kp.ready then box("k_echo", two("O vale lembrou de algo!", "The vale remembered something!"), T.accent, 36)
		elseif kp and kp.full then box("k_stub", two("Mãos cheias de lembranças. Leve ao Chefe!", "Hands full of keepsakes. On to the Boss!"), T.accent, 36)
		elseif kp and kp.burned then box("Fire", (if kp.burned == 1 then two("Sua lembrança virou luz", "Your keepsake became light") else two(("Suas %d lembranças viraram luz"):format(kp.burned), ("Your %d keepsakes became light"):format(kp.burned))) .. two((": +%d de ouro"):format(kp.gold or 0), (": +%d gold"):format(kp.gold or 0)), T.accent, 36)
		elseif kp and kp.need then
			local row = UI.frame(f, { Size = UDim2.new(1, -2 * PAD, 0, 24), Position = UDim2.fromOffset(PAD, y), BackgroundTransparency = 1, ZIndex = 51 })
			local miss = kp.need - kp.wins
			UI.label(row, if miss == 1 then two("Mais 1 vitória: uma lembrança", "1 more win: a keepsake") else two(("Mais %d vitórias: uma lembrança"):format(miss), ("%d more wins: a keepsake"):format(miss)), { Size = UDim2.new(1, -kp.need * 24 - 6, 1, 0), Font = T.fontBold, TextSize = 13, TextWrapped = false, ZIndex = 52 })
			for i = 1, kp.need do
				local on = i <= kp.wins
				local pip = UI.frame(row, { Size = UDim2.fromOffset(18, 18), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -(kp.need - i) * 26 - 13, 0.5, 0), BackgroundColor3 = if on then T.accent else T.bg, ZIndex = 52 })
				UI.px(pip, if on then T.accent:Lerp(Color3.new(1, 1, 1), 0.4) else T.edge)
				-- o que esta luta acabou de encher salta
				if i == kp.wins then
					local pop = UI.new("UIScale", pip, { Scale = 0.2 })
					task.delay(0.5 + step * 0.13, function() if pip.Parent then UI.tween(pop, 0.3, { Scale = 1 }, Enum.EasingStyle.Back) Sfx.play("reveal", 0.02, 0.6, 0.9 + i * 0.12) end end)
				end
			end
			enter(row)
			y += 30
		end
	elseif not win then
		-- quanto faltou, o que a derrota deu, o que está em risco e uma dica: perder precisa dar vontade de tentar de novo
		local en = o.state and o.state.enemy
		local left = if en then math.max(1, math.floor(en.hp / en.maxHp * 100 + 0.5)) else nil
		-- "só" é para quem chegou perto: com metade da vida de pé, soava como deboche
		local tw = o.state and o.state.twist
		say(if tw and tw.id == "fila" and (tw.left or 1) > 1 then two(("Ainda faltavam %d na fila."):format(tw.left), ("There were still %d in line."):format(tw.left))
			elseif left and left <= 25 then two(("Faltou só %d%% da vida dele."):format(left), ("Only %d%% of its health was left."):format(left))
			elseif left and left <= 60 then two(("Você tirou %d%% da vida dele."):format(100 - left), ("You took %d%% of its health."):format(100 - left)) else two("A fogueira ainda está acesa.", "The campfire is still burning."), T.text, 16)
		if o.step and o.retry then call = box("attack", calls(), T.accent, 38):FindFirstChildOfClass("TextLabel") end
		weary.n = 0
		local tip, why = tipFor(r, o.state)
		if (rw.streakLost or 0) > 1 and why ~= "streak" then say(two(("Sua Sequência de %d acabou aqui."):format(rw.streakLost), ("Your Streak of %d ends here."):format(rw.streakLost)), T.bad, 14) end
		if rw.keep and rw.keep.ready then box("k_echo", two("O vale lembrou de algo: escolha antes de voltar", "The vale remembered something: pick before you go back"), T.accent, 36) end
		if rw.keep and rw.keep.lost then local k = Keepsakes.Items[rw.keep.lost] box(k.icon, two("Uma lembrança se apagou: ", "A keepsake faded: ") .. Text.pick(k.name), T.dim, 34) end
		if rw.grit then
			local hp, hit = B.Combat.GritHP * rw.grit * 100 + 0.5, B.Combat.GritATK * rw.grit * 100 + 0.5
			box("heart", two(("Garra: +%d%% de vida e +%d%% de dano nele"):format(hp, hit), ("Grit: +%d%% health and +%d%% damage here"):format(hp, hit)), T.good, 34)
		end
		if rw.pouchRisk then
			bagBox(rw.pouch or (o.slot and o.slot.pouch) or {}, if r.retry then two("Ficou lá. Vença a revanche e volta tudo.", "Left behind. Win the rematch to get it all back.")
				else two("Ficou lá. Vença esta criatura para trazer de volta. Outra luta perde metade.", "Left behind. Beat this creature to get it back. Any other fight loses half."))
		end
		if o.assist then
			-- duas derrotas seguidas: o Pavio oferece mais tempo, no lugar da dica. Quem aceita já sente na próxima tentativa
			local b = UI.frame(f, { Name = "Assist", Size = UDim2.new(1, -2 * PAD, 0, 50), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(W / 2, y + 25), BackgroundColor3 = T.accent:Lerp(T.ink, 0.82), ZIndex = 51 })
			UI.px(b, T.accent:Lerp(T.ink, 0.35))
			Icons.put(b, "wait", 22, UDim2.new(0, 9, 0.5, -11), 52)
			local l = UI.label(b, two("Pavio: Quer que eu segure o tempo um pouquinho?", "Wick: Want me to hold back time a little?"), { Size = UDim2.new(1, -128, 1, 0), Position = UDim2.fromOffset(38, 0), Font = T.fontBold, TextSize = 13, ZIndex = 52 })
			local yes: TextButton
			yes = UI.button(b, two("Quero", "Yes"), function()
				if not yes.Visible then return end
				yes.Visible = false;
				(o.assist :: () -> ())()
				l.Size = UDim2.new(1, -46, 1, 0)
				l.Text = two("Segurei. Mais tempo em cada Parry e Esquiva. Dá para mudar nas Opções.", "Holding. More time on every Parry and Dodge. Change it in Options.")
				Sfx.play("good")
			end, { Name = "AssistYes", Size = UDim2.fromOffset(80, 44), Position = UDim2.new(1, -83, 0, 3), TextSize = 14, ZIndex = 53 })
			enter(b)
			y += 56
		else say(tip, T.parry, 14) end
		-- sem revanche na hora e com o Frasco gasto, a 2ª tentativa saía pior que a 1ª e nada dizia o porquê
		local camp = o.slot and o.slot.campfire
		if not r.retry and not r.lesson and camp and camp.flask == 0 then
			-- descansar com a bolsa em risco custa metade dela: não dá para chamar isso de "de graça"
			say(if rw.pouchRisk then two("Frasco vazio. A fogueira enche, mas quem descansa perde metade da bolsa.", "Flask empty. The campfire refills it, but resting costs half the pouch.") else two("Frasco vazio: descanse na fogueira, é de graça.", "Flask empty: rest at a campfire, it's free."), T.accent, 14, true)
		end
	end
	y += 4
	if o.retry then
		-- a vontade de tentar de novo é agora: um toque e a luta recomeça, sem andar até lá
		local again
		P.main = function()
			if again:GetAttribute("Used") then return end
			again:SetAttribute("Used", true)
			o.retry(again)
		end
		again = UI.button(f, two("Tentar de novo", "Try again"), P.main, { Size = UDim2.fromOffset(182, 46), Position = UDim2.fromOffset(PAD, y), ZIndex = 52, BackgroundColor3 = Color3.fromRGB(104, 78, 30) })
		again:SetAttribute("PadFirst", true)
		UI.gold(again, true)
		UI.button(f, two("Voltar", "Leave"), o.close, { Size = UDim2.fromOffset(112, 46), Position = UDim2.new(1, -112 - PAD, 0, y), ZIndex = 52 })
	else
		P.main = o.close
		UI.gold(UI.button(f, if win and rw.keep and rw.keep.ready then two("Escolher", "Choose") else Text.get("continue"), o.close, { Size = UDim2.fromOffset(180, 46), Position = UDim2.new(0.5, -90, 0, y), ZIndex = 52, BackgroundColor3 = Color3.fromRGB(104, 78, 30) }), true)
	end
	y += 46 + 14
	f.Size = UDim2.fromOffset(W, y)
	-- celular com muita novidade: o painel encolhe um pouco em vez de encostar em cima e embaixo
	local up = gui:FindFirstChildOfClass("UIScale")
	local room = workspace.CurrentCamera.ViewportSize.Y / (if up then up.Scale else 1) - 14
	if y > room then UI.new("UIScale", f, { Scale = math.max(0.86, room / y) }) end
	UI.tween(f, 0.3, { Position = UDim2.new(1, -W - 16, 0.5, 0) }, Enum.EasingStyle.Back)
	return f
end
return P
