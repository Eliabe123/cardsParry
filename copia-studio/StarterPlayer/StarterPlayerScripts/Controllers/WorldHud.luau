--!strict
-- Painel do mundo: nível, XP e bolsa; o objetivo da vez com seta e distância; o Faro (carta que aponta pista, Elite ou espécie seguida);
-- o nome do lugar ao entrar nele;
-- e as marcas no mundo ("!" em quem tem contrato, brilho nas pistas).
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local GuiService = game:GetService("GuiService")
local RS = game:GetService("ReplicatedStorage")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Sfx = require(Lib.Sfx)
local Fx = require(Lib.PixelFx)
local Icons = require(Lib.Icons)
local Sense = require(Lib.WorldSense)
local Text = require(RS.Shared.Configs.Text)
local Flags = require(RS.Shared.Configs.Flags)
local Story = require(RS.Shared.Configs.Story)
local W = require(RS.Shared.Configs.World)
local Enemies = require(RS.Shared.Configs.Enemies)
local Cards = require(RS.Shared.Configs.Cards)
local CM = require(RS.Shared.Logic.CombatMath)
local Rules = require(RS.Shared.Logic.WorldRules)
local Friend = require(RS.Shared.Logic.FriendRules)
local Unlocks = require(RS.Shared.Logic.Unlocks)
local Daily = require(RS.Shared.Logic.DailyRules)
local Journey = require(RS.Shared.Configs.Journey)
local Well = require(RS.Shared.Configs.Well)
local Fire = require(Lib.PixelFlame)
local JR = require(RS.Shared.Logic.JourneyRules)
local Steps = require(RS.Shared.Configs.Steps)
local SR = require(RS.Shared.Logic.StepRules)
local Wanted = require(RS.Shared.Configs.Wanted)
local WR = require(RS.Shared.Logic.WantedRules)
local Finds = require(RS.Shared.Configs.Finds)
local FR = require(RS.Shared.Logic.FindRules)
local Plates = require(RS.Shared.Configs.Happenings)
local Road = require(RS.Shared.Configs.Road)
local Net = require(RS.Shared.NetClient)
local Ren = require(RS.Shared.Configs.Renown)
local RR = require(RS.Shared.Logic.RenownRules)
local Notes = require(RS.Shared.Logic.NoteRules)
local PathScreen = require(Lib.PathScreen)
local B = require(RS.Shared.Configs.BalanceConfig)
local Data = require(script.Parent.DataController)
local Interact = require(script.Parent.Interact)
local Music = require(script.Parent.Music)
local T = UI.T
local lp = Players.LocalPlayer
local H = {}
local function L(pt: string, en: string): string return if Text.lang == "en" then en else pt end
local BOSSES = { "boss1", "boss2", "boss3" }

local function rootPos(): Vector3?
	local r = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return if r then r.Position else nil
end
local function flat(a: Vector3, b: Vector3): number return (Vector3.new(a.X, 0, a.Z) - Vector3.new(b.X, 0, b.Z)).Magnitude end

-- a área mais perto que serve, na hora e no clima de agora (ou em qualquer hora). Já dentro dela, a seta some: é só procurar
local function area(from: Vector3, fits: (any, string) -> boolean): (Vector3?, any)
	for _, when in { Rules.moment(RS:GetAttribute("Night") == true, RS:GetAttribute("Weather") == "Storm"), "day", "night" } do
		local best, bd = nil :: any, math.huge
		for _, z in W.Zones do local d = flat(z.center, from) if d < bd and fits(z, when) then best, bd = z, d end end
		if best then return if bd < best.radius * 0.6 then nil else best.center, best end
	end
	return nil, nil
end
local function fire(from: Vector3): Vector3
	local best = W.Fires.village.pos
	for _, f in W.Fires do if flat(f.pos, from) < flat(best, from) then best = f.pos end end
	return best
end
-- onde se cumpre o pedido de um amigo
local function where(s: any, need: any, from: Vector3): Vector3?
	if need.pos then return need.pos end
	if need.kind == "cook" then return fire(from) end
	if need.kind == "weapon" then return Sense.npc("brasa") end
	local function serves(id: string): boolean return (not need.species or id == need.species) and (not need.element or Cards.Species[id].element == need.element) end
	-- a carta já é sua, só falta pôr no deck: isso se faz na fogueira
	if need.kind == "bring" then for _, c in s.cards do if serves(c.species) then return fire(from) end end end
	return (area(from, function(z, when) for id in Rules.table(z, when) do if serves(id) then return true end end return false end))
end
-- o que fazer agora: (título, linha de baixo, ponto no mapa)
-- pedido de amizade aceito. done = só os que já dá para contar a quem pediu
local function favor(s: any, done: boolean, from: Vector3): (string?, string?, Vector3?)
	for npc, n in Story.Npcs do
		local f = s.friendship[npc]
		local q = if type(f) == "table" and f.quest and not Friend.blocked(s, npc) then (Friend.next(s, npc)) else nil
		if q and Friend.ready(s, npc, os.time()) then return Text.pick(q.title), L("Conte para ", "Go tell ") .. n.name, Sense.npc(npc) end
		if q and not done then
			local have, total = Friend.progress(s, npc, os.time())
			return L("Pedido: ", "Request: ") .. n.name, Text.pick(q.task) .. (if total > 1 then ("  %d/%d"):format(have, total) else ""), where(s, q.need, from)
		end
	end
	return nil, nil, nil
end
-- a Memória do Dia de hoje ainda paga prêmio e dá para encarar? (o dia é o do servidor: Plugins/DailyService)
local STRETCH = 2 -- níveis acima do seu que até quem está começando ainda vence (medido: 60% ou mais em todas as regras)
local function memory(s: any): boolean
	if not Flags.isOn("DailyMemory") or not Unlocks.has(s, "daily") then return false end
	local ok, now = pcall(function() return workspace:GetServerTimeNow() end)
	local day = math.floor((if ok and type(now) == "number" and now > 1e6 then now else os.time()) / 86400)
	return s.daily.lastClaim ~= day and s.trainer.level >= Daily.today(day).level - STRETCH
end
-- o Poço da praça chama quem já acendeu a primeira chama (Configs/Well): a linha é o recorde da pessoa. nil = ainda dorme
-- o título inteiro (Well.Goal.title) tem 162 pontos e aqui cabem 150: no painel ele é mais curto
local function snoring(): string return L("O poço ainda ronca", "The well still snores") end
local function deep(s: any): string?
	if not Flags.isOn("Well") or JR.lit(s) < Well.Flames then return nil end
	local best = if type(s.well) == "table" then tonumber(s.well.best) or 0 else 0
	return if best > 0 then Text.pick(Well.Goal.line):format(best) else Text.pick(Well.Goal.first)
end
-- caminho pedido no Menu ("Ver o caminho"): a seta leva até a fogueira ou a banca. Devolve nil quando a pessoa chegou
function H.way(to: string, from: Vector3): (string?, string?, Vector3?)
	-- "Ir" do Meu Caminho: o lugar e o nome vêm de Lib/PathScreen
	if to == "spot" then
		local at, name = lp:GetAttribute("WaySpot"), lp:GetAttribute("WayName")
		if typeof(at) ~= "Vector3" or flat(at, from) < 12 then return nil, nil, nil end
		return if type(name) == "string" then name else L("Ali", "Over there"), L("Siga a seta", "Follow the arrow"), at
	end
	if to == "stall" then
		local at = Sense.npc("brasa")
		if flat(at, from) < 10 then return nil, nil, nil end
		return "Dona Brasa", L("Siga a seta até a banca", "Follow the arrow to the stall"), at
	end
	local at, name = W.Fires.village.pos, W.Fires.village.name
	for _, f in W.Fires do if flat(f.pos, from) < flat(at, from) then at, name = f.pos, f.name end end
	if flat(at, from) < 10 then return nil, nil, nil end
	return Text.pick(name), L("Siga a seta para descansar", "Follow the arrow to rest"), at
end
-- ===== falta nível para o Chefe: a coisa mais interessante que há para fazer, e para que ela serve =====
local THE = { boss1 = "o ", boss2 = "o ", boss3 = "o " } -- o Ferrabrasa, o Gravorn, o Aquilão
local function bossName(b: string): string return Text.pick(Cards.Species[Enemies.Bosses[b].species].name) end
-- o Chefe aceita o desafio antes, mas só mandamos para lá quem está quase no nível dele
local function needOf(b: string): number return math.max(Enemies.Bosses[b].needLevel, Enemies.Bosses[b].level - 1) end
local function nextBoss(s: any): string?
	for _, b in BOSSES do if (s.stats.bossWins[b] or 0) < 1 then return b end end
	return nil
end
local function short(s: any): boolean
	local b = nextBoss(s)
	return b ~= nil and not (s.trainer.level >= needOf(b) and Enemies.canFace(b, s.trainer.level, s.stats.bossWins))
end
-- o acontecimento que está vivo agora, já anunciado, perto e com tempo de chegar. A tela dele usa esta: por isso o require vem tarde
local HAP_NEAR, HAP_LEFT = 120, 6 -- passos e segundos
local function happening(from: Vector3): (string?, Vector3?)
	if not Flags.isOn("Happenings") then return nil, nil end
	local ok, M = pcall(function(): any return (require :: any)(script.Parent.HappeningsController) end)
	local c = if ok and type(M) == "table" and M.now then M.now() else nil
	if not c or not c.told or c.till - os.clock() < HAP_LEFT or not Plates.Plate[c.plate] then return nil, nil end
	local at = if c.body and c.body:IsA("BasePart") then c.body.Position else c.pos
	if flat(at, from) > HAP_NEAR then return nil, nil end
	local name = Text.pick(Plates.Plate[c.plate].name)
	return if c.who and Road.Meets[c.who] then name:format(Text.pick(Road.Meets[c.who].name)) else name, at
end
-- o cartaz aberto mais perto do nível da pessoa; empate fica com o mais perto no mapa. Forte demais para agora não entra
local function poster(s: any, from: Vector3): Wanted.Poster?
	if not Flags.isOn("Wanted") then return nil end
	local lv = s.trainer.level
	local night = RS:GetAttribute("Night") == true or not Flags.isOn("WorldLife")
	local best, bd = nil :: Wanted.Poster?, math.huge
	for _, id in Wanted.Order do
		local w = Wanted.Posters[id]
		local gap = Enemies.wildLevel(w.level, w.top, lv) - lv
		local d = math.abs(gap) * 1000 + flat(w.pos, from)
		if gap <= STRETCH and d < bd and WR.out(s, id, night) then best, bd = w, d end
	end
	return best
end
-- achados que a pessoa já teve à vista nesta aventura, desde que abriu o jogo. Os outros continuam segredo: o painel não os entrega
local spotted: { [string]: boolean } = {}
local spottedOf: any = nil
function H.look(s: any, from: Vector3)
	if s.id ~= spottedOf then spottedOf = s.id table.clear(spotted) end
	for _, f in Finds.List do if not spotted[f.id] and flat(f.pos, from) < Finds.Sniff then spotted[f.id] = true end end
end
local function find(s: any, from: Vector3): Finds.Find?
	if not Flags.isOn("Finds") or s.id ~= spottedOf then return nil end
	local c, w = s.vanguard and s.cards[s.vanguard], RS:GetAttribute("Weather")
	local now = { night = RS:GetAttribute("Night") == true, rain = w == "Rain" or w == "Storm", still = not Flags.isOn("WorldLife"), element = if c and Cards.Species[c.species] then Cards.Species[c.species].element else nil }
	local best, bd = nil :: Finds.Find?, math.huge
	for _, f in Finds.List do
		local d = flat(f.pos, from)
		if spotted[f.id] and d < bd and not FR.has(s, f.id) and not FR.locked(f, now) then best, bd = f, d end
	end
	return best
end
-- o que as outras frentes têm a fazer (Logic/LeagueRules e Logic/WorkRules, quando existirem): next(slot) -> lugar, frase
local OTHERS = { { "WorkRules", "work", { pt = "Obra da vila", en = "Village work" } }, { "LeagueRules", "rival", { pt = "A Liga", en = "The League" } } }
local function other(s: any): (string?, string?, Vector3?, string?)
	for _, o in OTHERS do
		local ok, at, line = pcall(function() return (require :: any)((RS.Shared.Logic :: any)[o[1]]).next(s) end) -- o módulo pode não existir
		if ok and type(line) == "table" then return Text.pick(o[3] :: any), Text.pick(line), if typeof(at) == "Vector3" then at else nil, o[2] :: string end
	end
	return nil, nil, nil, nil
end
-- o primeiro Recado do dia ainda aberto
local function note(s: any): (string?, string?)
	if not Flags.isOn("Renown") or not Flags.isOn("Notes") or RR.rank(s) < Ren.NotesRank then return nil, nil end
	local e = Notes.open(s)[1]
	if not e then return nil, nil end
	local d = Notes.ById[e.id]
	return L("Recado do mural", "Board note"), ("%s (%d/%d)"):format(Text.pick(d.text), e.n, d.n)
end
-- (nome da coisa, para quê, onde, o que fazer lá, de onde vem Renome)
local function meanwhile(s: any, from: Vector3): (string, string, Vector3?, string?, string?)
	local b = nextBoss(s) :: string
	local lv, need = s.trainer.level, needOf(b)
	local miss, nm = need - lv, L(THE[b], "") .. bossName(b)
	local what = if miss == 1 then L("Falta 1 nível para ", "1 level to go for ") .. nm else L(("Faltam %d níveis para "):format(miss), ("%d levels to go for "):format(miss)) .. nm
	local name, at = happening(from)
	if name then return name, what, at, nil end
	local ft, fs, fp = favor(s, true, from)
	if ft then return ft, what, fp, fs, "friend" end
	local w = poster(s, from)
	if w then
		-- o "Procurado:" sai quando o nome é comprido: o papel desenhado no painel já diz o que é
		local long = L("Procurado: ", "Wanted: ") .. Text.pick(w.name)
		return if TextService:GetTextSize(long, 11, T.fontBold, Vector2.new(4000, 40)).X <= 150 then long else Text.pick(w.name), what, w.pos, Text.pick(w.where), "wanted"
	end
	ft, fs, fp = favor(s, false, from)
	if ft then return ft, what, fp, fs, "friend" end
	if Flags.isOn("Friendship") then
		for _, cid in Story.Order do
			local npc = Story.Contracts[cid].npc
			if Friend.next(s, npc) and not Friend.blocked(s, npc) then return Story.Npcs[npc].name .. L(" tem um pedido", " has a favor to ask"), what, Sense.npc(npc), nil, "friend" end
		end
	end
	-- regra nova por dia e prêmio de verdade
	if memory(s) then return L("Memória do Dia", "Daily Memory"), what, fire(from), L("Regra nova hoje, na fogueira", "New rule today, at the campfire") end
	local f = find(s, from)
	-- achado não dá XP: aqui a linha não promete nível
	if f then return if f.kind == "name" then L("Um nome apagado", "A faded name") else Text.pick(f.name), L("Tem algo escondido por aqui", "Something is hidden around here"), f.pos, if f.kind == "chest" then L("Está fechado. Por enquanto.", "Still shut. For now.") elseif f.kind == "scope" then L("Dá para ver longe dali", "You can see far from there") else L("Uma pedra esperando alguém ler", "A stone waiting to be read"), "find" end
	local ot, ol, op, os2 = other(s)
	if ot then return ot, what, op, ol, os2 end
	local fathom = deep(s)
	if fathom then return snoring(), what, Well.Pos, fathom, "well" end
	local spot, z = area(from, function(z) return z.level[1] <= lv and z.top >= lv end)
	if not z then z = W.Zones[1] for _, q in W.Zones do if flat(q.center, from) < flat(z.center, from) then z = q end end end
	return Text.pick(z.name), L(("%s%s espera você no nível %d"):format(THE[b]:upper(), bossName(b), need), ("%s awaits you at level %d"):format(bossName(b), need)), spot, nil
end
-- o papel que fugiu e o chapéu que voou: mudam a seta do passo da vez (mensagem Step). Vale até o passo recomeçar ou acabar
local moved: { id: string?, hops: { [number]: boolean }, hat: Vector3? } = { id = nil, hops = {}, hat = nil }
function H.moved(d: any)
	if type(d) ~= "table" then return end
	local w = d.what
	if w == "hop" and type(d.i) == "number" then
		if moved.id ~= d.id then moved = { id = d.id, hops = {}, hat = nil } end
		moved.hops[d.i] = true
	elseif w == "hat" and typeof(d.pos) == "Vector3" then moved = { id = d.id, hops = {}, hat = d.pos }
	elseif w == "start" or w == "done" or w == "off" then moved = { id = nil, hops = {}, hat = nil } end
end
-- devolve título, linha, lugar, a frase de baixo (por que, ou o que fazer lá), o passo da vez (se for um) e a fonte de Renome (Configs/Renown)
function H.goal(s: any, from: Vector3): (string?, string?, Vector3?, string?, string?, string?)
	-- a chama do Chefe está na mão: nada é mais importante do que levar para casa
	if Flags.isOn("Lume") and JR.carrying(s) then return Text.pick(Journey.Carry.title), Text.pick(Journey.Carry.task), Journey.Pos, nil, nil, "flame" end
	-- o passo próprio da vez (Configs/Steps)
	local id = SR.current(s)
	local p = if id then SR.panel(s, id) else nil
	if id and p then
		local mine = moved.id == id
		if mine and moved.hat then return Text.pick(p.title), L("Pegue o chapéu que você não tem", "Catch the hat you do not have"), moved.hat, Text.pick(p.why), id, "step" end
		return Text.pick(p.title), Text.pick(p.line), SR.place(id, p.n, mine and moved.hops[p.n + 1] == true), Text.pick(p.why), id, "step"
	end
	-- o nome novo espera no fogo. Depois de cair algumas vezes o painel volta à história (a Prova continua no Meu Caminho)
	local rank = if Flags.isOn("Renown") then RR.ready(s) else nil
	if rank and RR.data(s).tries < Ren.TrialTired then
		return Text.pick(Ren.Text.readyGoal), Text.pick(Ren.Text.readyLine):format(Text.pick(Ren.Trials[rank].name)), fire(from), Text.pick(Ren.Text.readyWhy)
	end
	for _, want in { "hunt", "ready", "active" } do
		for _, cid in Story.Order do
			local ct, st = Story.Contracts[cid], s.contracts[cid]
			if st and (st.state == want or (want == "ready" and st.state == "rolling")) then
				local title = Text.pick(ct.title)
				if want == "hunt" then return title, L("Enfrente ", "Face ") .. Text.pick(Cards.Species[ct.target.species].name), ct.site, nil, nil, "contract" end
				if want == "ready" then return title, L("Decida com ", "Decide with ") .. Story.Npcs[ct.npc].name, Sense.npc(ct.npc), nil, nil, "contract" end
				local n, best, bd = 0, nil :: Vector3?, math.huge
				for i, clue in ct.clues do
					if st.clues[tostring(i)] then n += 1
					else local d = flat(clue.pos, from) if d < bd then best, bd = clue.pos, d end end
				end
				return title, L("Pistas: ", "Clues: ") .. n .. "/" .. #ct.clues, best, nil, nil, "contract"
			end
		end
	end
	local ft, fs, fp = favor(s, true, from)
	local new: any = nil -- contrato que já dá para pegar
	for _, cid in Story.Order do
		local ct, st = Story.Contracts[cid], s.contracts[cid]
		if (not st or st.state == "none") and s.trainer.level >= ct.level then new = ct break end
	end
	if ft and (new or not short(s)) then return ft, fs, fp, nil, nil, "friend" end
	if new then return if new.hook then Text.pick(new.hook) else L("Precisam de você", "Someone needs you"), L("Fale com ", "Talk to ") .. Story.Npcs[new.npc].name, Sense.npc(new.npc), nil, nil, "contract" end
	local b = nextBoss(s)
	if b and short(s) then
		local a, c, at, n, src = meanwhile(s, from)
		return a, c, at, n, nil, src
	end
	if b then return Text.pick((Enemies.Bosses[b] :: any).name or Cards.Species[Enemies.Bosses[b].species].name), L("Chefe: ", "Boss: ") .. Text.pick(W.Bosses[b].name), W.Bosses[b].pos, nil, nil, "boss" end
	ft, fs, fp = favor(s, false, from)
	if ft then return ft, fs, fp, nil, nil, "friend" end
	-- depois das três chamas o maior mistério vem antes da luta do dia: o cartaz com a cara da pessoa
	local you = Wanted.Posters.voce
	if you and Flags.isOn("Wanted") and WR.out(s, "voce", RS:GetAttribute("Night") == true or not Flags.isOn("WorldLife")) then return Text.pick(you.name), L("Tem um cartaz com a sua cara", "There is a poster with your face on it"), you.pos, nil, nil, "wanted" end
	-- sem história para contar: a vila, a Liga e os Recados do mural
	local ot, ol, op, osrc = other(s)
	if ot then return ot, ol, op, nil, nil, osrc end
	local nt, nl = note(s)
	if nt then return nt, nl, nil, nil, nil, "note" end
	-- e o que nunca acaba: o Poço. A regra nova do dia vira a frase de baixo
	local fathom = deep(s)
	if fathom then return snoring(), fathom, Well.Pos, if memory(s) then L("E tem regra nova hoje, na fogueira", "And there's a new rule today, at the campfire") else nil, nil, "well" end
	return L("Memória do Dia", "Daily Memory"), if memory(s) then L("Regra nova hoje, na fogueira", "New rule today, at the campfire") else L("Lute na fogueira", "Fight at the campfire"), fire(from)
end

-- para onde a seta aponta agora (o Pavio vai na frente, nesta direção)
H.aimed = nil :: Vector3?
function H.target(): Vector3? return H.aimed end
-- lugar logo abaixo do painel, para a plaquinha de outra tela (HappeningsController): desce com ele e sai com ele. arrow = a mesma seta em pixel
H.below = nil :: Frame?
H.arrow = nil :: ((Instance, number, UDim2) -> (Frame, (Vector3, Vector3) -> ()))?
-- o cartão do prêmio (StepView) faz XP, ouro e Selos voarem até aqui: purse = as peças do painel; hold = os números esperam a chegada; release = chegou
H.purse = {} :: { [string]: GuiObject }
H.hold = function(_: number) end
H.release = function() end
-- as formas e as cores das quatro pedras e das notas dos cataventos, na ordem de Configs/Steps: círculo, triângulo, quadrado e losango
H.NoteColors = { Color3.fromRGB(255, 112, 98), Color3.fromRGB(255, 206, 74), Color3.fromRGB(92, 150, 255), Color3.fromRGB(72, 224, 196) } -- iguais a Lib/StepArt.Stones
-- o lugar e o que esperar dele: os níveis que a pessoa vai encontrar de verdade (a área acompanha quem chega) e a hora que muda as espécies
function H.place(p: Vector3, level: number): (string?, string?)
	for id, b in W.Bosses do if flat(p, b.pos) < 38 then return Text.pick(b.name), Text.pick(b.sub) end end
	if flat(p, W.Village.center) < W.Village.radius then return Text.pick(W.Village.name), L("Aqui ninguém ataca você", "Nobody attacks you here") end
	local best, bk = nil :: any, 1
	for _, z in W.Zones do local k = flat(p, z.center) / z.radius if k < bk then best, bk = z, k end end
	if not best then return nil, nil end
	local lo, hi = Rules.zoneLevel(best, Enemies.wildLevel, level)
	local when = Rules.moment(RS:GetAttribute("Night") == true, RS:GetAttribute("Weather") == "Storm")
	return Text.pick(best.name), (if lo == hi then L("Criaturas nível ", "Creatures level ") .. lo else L(("Criaturas nível %d a %d"):format(lo, hi), ("Creatures level %d to %d"):format(lo, hi)))
		.. (if when == "night" then L("  ·  noite", "  ·  night") elseif when == "storm" then L("  ·  tempestade", "  ·  storm") else "")
end

-- o lugar para a trilha: covil de Chefe, vila ou região
function H.zone(p: Vector3): string?
	for _, b in W.Bosses do if flat(p, b.pos) < 38 then return "lair" end end
	if flat(p, W.Village.center) < W.Village.radius then return "village" end
	local best, bk = nil :: string?, 1
	for _, z in W.Zones do local k = flat(p, z.center) / z.radius if k < bk then best, bk = z.id, k end end
	return best
end
-- Faro: o que está mais perto entre pista aberta, Elite e espécie seguida. Devolve o nome e onde está.
-- skip = pista que a seta do objetivo já mostra
function H.sniff(s: any, from: Vector3, skip: Vector3?): (string?, Vector3?)
	local pings: { Rules.Ping } = {}
	for _, c in CollectionService:GetTagged("Clue") do
		if not c:IsA("BasePart") then continue end
		local cs = s.contracts[c:GetAttribute("ContractId") :: string]
		if not cs or cs.state ~= "active" or cs.clues[tostring(c:GetAttribute("ClueIndex"))] then continue end
		if skip and flat(c.Position, skip) < 3 then continue end
		table.insert(pings, { kind = "clue", dist = flat(c.Position, from), id = c })
	end
	local tracked = s.album.tracked
	for _, c in CollectionService:GetTagged("Creature") do
		if not c:IsA("BasePart") or c:GetAttribute("Boss") or c:GetAttribute("Engaged") or c:GetAttribute("Leaving") or c:GetAttribute("Nap") or Sense.foreign(c) then continue end
		local wanted = tracked ~= nil and c:GetAttribute("Species") == tracked
		if wanted or c:GetAttribute("Elite") then table.insert(pings, { kind = if wanted then "tracked" else "elite", dist = flat(c.Position, from), id = c }) end
	end
	local best = Rules.radar(pings, B.Map.RadarRange)
	if not best then return nil, nil end
	local at = best.id :: BasePart
	local name = if best.kind == "clue" then L("Pista", "Clue") elseif best.kind == "elite" then Sense.eliteName(at:GetAttribute("Elite") :: string) else Text.pick(Cards.Species[tracked].name)
	return name, at.Position
end

function H.start()
	-- a mochila, a lista e os gestos do Roblox não têm uso aqui e tapariam o botão Menu
	task.spawn(function()
		for _ = 1, 10 do
			local ok = pcall(function() for _, t in { Enum.CoreGuiType.Backpack, Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.EmotesMenu } do StarterGui:SetCoreGuiEnabled(t, false) end end)
			if ok then return end
			task.wait(0.5)
		end
	end)
	local gui = UI.gui("WorldHud", 5)
	UI.scaleToFit(gui, 820, 400)
	local col = UI.frame(gui, { Size = UDim2.fromOffset(196, 134), BackgroundTransparency = 1 })
	-- quando outra tela abre, o painel sai pela esquerda e volta com ela fechando. Na luta some na hora: a cortina cobre
	local at = UDim2.new()
	local up = true
	local function show(on: boolean, now: boolean?)
		up = on
		UI.show(col, on, at, UDim2.fromOffset(-215, 0), now)
	end
	local function dock()
		local _, h = UI.topbar(gui)
		at = UDim2.fromOffset(8, math.max(8, h + 2))
		if up then UI.tween(col, 0, { Position = at }) end
	end
	col.Visible = false
	up = false
	dock()
	pcall(function() GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(dock) end)
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function() task.defer(dock) end)
	-- nível, XP e bolsa
	local st = UI.panel(col, { Size = UDim2.fromOffset(170, 44), BackgroundTransparency = 0.15 })
	local badge = UI.frame(st, { Size = UDim2.fromOffset(34, 34), Position = UDim2.fromOffset(5, 5), BackgroundColor3 = T.accent })
	UI.px(badge, Color3.fromRGB(255, 232, 168))
	local lv = UI.label(badge, "1", { Size = UDim2.fromScale(1, 1), Font = T.fontBold, TextSize = 20, TextColor3 = T.bg, TextXAlignment = Enum.TextXAlignment.Center })
	local coinIcon = Icons.put(st, "coin", 15, UDim2.fromOffset(46, 6), 2)
	local bag = UI.label(st, "", { Size = UDim2.fromOffset(50, 18), Position = UDim2.fromOffset(65, 5), Font = T.fontBold, TextSize = 13, TextWrapped = false })
	local sealIcon = Icons.put(st, "seal", 15, UDim2.fromOffset(118, 6), 2)
	local sealsL = UI.label(st, "", { Size = UDim2.fromOffset(30, 18), Position = UDim2.fromOffset(137, 5), Font = T.fontBold, TextSize = 13, TextWrapped = false })
	local xp = UI.bar(st, T.parry, { Position = UDim2.fromOffset(46, 26), Size = UDim2.fromOffset(116, 11) })
	H.purse = { xp = xp.frame, gold = coinIcon, seals = sealIcon, level = badge }
	-- a patente, sempre à vista e sem crescer o painel: o nome embaixo do ouro e, dentro da barra do próximo degrau, o que falta.
	-- A barra de XP passa para baixo do nível. O painel todo abre o Meu Caminho
	local rankName = UI.label(st, "", { Own = true, Name = "Rank", Size = UDim2.fromOffset(144, 14), Position = UDim2.fromOffset(46, 16), Font = T.fontBold, TextSize = 12, TextColor3 = T.accent, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, Visible = false })
	local rankBar = UI.bar(st, T.main, { Position = UDim2.fromOffset(46, 30), Size = UDim2.fromOffset(144, 13) })
	rankBar.frame.Name, rankBar.frame.Visible = "RankBar", false
	local open = UI.new("TextButton", st, { Name = "Open", Text = "", BackgroundTransparency = 1, AutoButtonColor = false, Size = UDim2.fromScale(1, 1), ZIndex = 8, Visible = false }) :: TextButton
	open.Activated:Connect(function() Sfx.play("click") PathScreen.open() end)
	local rankShown = nil :: number?
	local waiting = false -- a Prova pronta: o aviso ao lado do nome alterna devagar
	-- arruma o painel com ou sem a patente
	local function drawRank(s: any)
		local on = Flags.isOn("Renown") and s.tutorialDone == true
		rankName.Visible, rankBar.frame.Visible, open.Visible = on, on, on
		st.Size = UDim2.fromOffset(if on then 196 else 170, 44)
		xp.frame.Position, xp.frame.Size = if on then UDim2.fromOffset(5, 40) else UDim2.fromOffset(46, 26), if on then UDim2.fromOffset(34, 4) else UDim2.fromOffset(116, 11)
		local row = if on then 1 else 6
		coinIcon.Position, bag.Position = UDim2.fromOffset(46, row), UDim2.fromOffset(65, row - 1)
		sealIcon.Position, sealsL.Position = UDim2.fromOffset(118, row), UDim2.fromOffset(137, row - 1)
		if not on then waiting = false return end
		local rank, nx = RR.rank(s), RR.next(s)
		waiting = nx ~= nil and nx.ready
		rankName.Text = Text.pick(RR.name(rank))
		rankBar.text(if not nx then Text.pick(Ren.Text.top) elseif nx.ready then Text.pick(Ren.Text.readyShort) else Text.pick(Ren.Text.short):format(nx.togo))
		rankBar.set(if nx then nx.frac else 1, rankShown ~= nil)
		rankShown = rank
	end
	-- objetivo
	local ob = UI.panel(col, { Size = UDim2.fromOffset(196, 44), Position = UDim2.fromOffset(0, 50), BackgroundTransparency = 0.15, Visible = false })
	-- seta em pixel, em oito direções: dois desenhos (reta e na diagonal) girados de 90 em 90 graus
	local function newArrow(parent: Instance, size: number, pos: UDim2): (Frame, (Vector3, Vector3) -> ())
		local f = UI.frame(parent, { Size = UDim2.fromOffset(size, size), Position = pos, BackgroundTransparency = 1 })
		local straight, diagonal = Icons.put(f, "north", size, UDim2.new()), Icons.put(f, "northeast", size, UDim2.new())
		return f, function(from: Vector3, target: Vector3)
			local cf = workspace.CurrentCamera.CFrame
			local to = target - from
			local ahead = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
			if ahead.Magnitude < 0.01 then return end
			local step = math.floor(math.deg(math.atan2(to:Dot(cf.RightVector), to:Dot(ahead.Unit))) / 45 + 0.5) % 8
			straight.Visible, diagonal.Visible = step % 2 == 0, step % 2 == 1
			f.Rotation = math.floor(step / 2) * 90
		end
	end
	-- o capítulo e as três chamas do Lume: para que serve tudo isto
	local ch = UI.label(ob, "", { Size = UDim2.fromOffset(132, 14), Position = UDim2.fromOffset(8, 4), Font = T.fontBold, TextSize = 11, TextColor3 = T.dim, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
	local pips: { { box: Frame, on: boolean? } } = {}
	for i in Journey.Flames do pips[i] = { box = UI.frame(ob, { Size = UDim2.fromOffset(11, 15), Position = UDim2.fromOffset(139 + i * 14, 3), BackgroundTransparency = 1 }) } end
	local ASH = { Color3.fromRGB(88, 82, 112), Color3.fromRGB(62, 57, 84), Color3.fromRGB(62, 57, 84) }
	local function pip(i: number, on: boolean)
		local q = pips[i]
		if q.on == on then return end
		q.on = on
		q.box:ClearAllChildren()
		Fire.ui(q.box, UDim2.fromScale(1, 1), UDim2.new(), if on then Journey.Flames[i].colors else ASH, 2)
	end
	local arrow, aim = newArrow(ob, 28, UDim2.fromOffset(6, 24))
	local ot = UI.label(ob, "", { Size = UDim2.fromOffset(152, 18), Position = UDim2.fromOffset(42, 20), Font = T.fontBold, TextSize = 13, TextColor3 = T.accent, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
	ot:SetAttribute("TextOwn", true)
	local titled = ""
	local os_ = UI.label(ob, "", { Size = UDim2.fromOffset(152, 80), Position = UDim2.fromOffset(42, 38), TextSize = 12, TextYAlignment = Enum.TextYAlignment.Top })
	-- a frase de baixo: por que o passo importa, ou o que fazer lá
	local why = UI.label(ob, "", { Name = "Note", Size = UDim2.fromOffset(178, 60), Position = UDim2.fromOffset(10, 60), TextSize = 11, TextColor3 = T.dim, TextYAlignment = Enum.TextYAlignment.Top, Visible = false })
	-- as partes do passo em desenho: tochas, pedaços de papel, rodadas ou os cinco cataventos
	local parts = UI.frame(ob, { Name = "Parts", Size = UDim2.fromOffset(150, 20), Position = UDim2.fromOffset(42, 56), BackgroundTransparency = 1, Visible = false })
	local halo = nil :: Frame? -- atrás da parte da vez: pisca devagar
	local turning: { Frame } = {} -- cataventos prontos
	local partsKey, partsOf, partsN = "", nil :: string?, 0
	local function pop(f: Instance) UI.tween(UI.new("UIScale", f, { Scale = 2 }), 0.35, { Scale = 1 }, Enum.EasingStyle.Back) end
	local function drawParts(s: any, id: string): boolean
		local d = Steps.ById[id]
		local n = SR.count(s, id)
		local kind = if d.vane then "vane" elseif d.total > 1 then d.kind else ""
		local spun = if kind == "vane" then SR.vanes(s) else {}
		local key = ("%s/%s/%d/%s"):format(tostring(s.id), id, n, Text.lang)
		if key == partsKey then return kind ~= "" end
		local grew = if partsOf == id and n > partsN then n else 0
		partsKey, partsOf, partsN = key, id, n
		parts:ClearAllChildren()
		halo = nil
		table.clear(turning)
		if kind == "" then return false end
		local wide = if kind == "paper" then 22 else 26
		for i = 1, if kind == "vane" then 5 else d.total do
			local done, now = i <= n, i == n + 1
			if kind == "vane" then done, now = spun[i] == true, i == d.vane end
			local x = (i - 1) * wide
			if now then
				halo = UI.frame(parts, { Name = "Halo", Size = UDim2.fromOffset(if kind == "paper" then wide else 24, 20), Position = UDim2.fromOffset(if kind == "paper" then x else x - 1, 0), BackgroundColor3 = T.accent, BackgroundTransparency = 0.8, ZIndex = 1 })
				UI.corner(halo :: Frame, 4)
			end
			local pic: Frame
			if kind == "torch" then pic = Icons.put(parts, if done then "torch" else "torchoff", 20, UDim2.fromOffset(x + 1, 0), 2)
			elseif kind == "vane" then
				pic = Icons.put(parts, "vane", 18, UDim2.fromOffset(x + 2, 1), 2, if done then H.NoteColors[Steps.Melody[i]] else Color3.fromRGB(96, 90, 124))
				if done then table.insert(turning, pic) end
			elseif kind == "paper" then
				-- pedaços vizinhos: sem folga entre eles, e um dente que entra no seguinte
				pic = UI.frame(parts, { Name = "Piece", Size = UDim2.fromOffset(wide - (if done then 0 else 2), 16), Position = UDim2.fromOffset(x, 2), BackgroundColor3 = if done then Color3.fromRGB(238, 222, 184) else Color3.fromRGB(78, 70, 108), ZIndex = 2 })
				if done then
					UI.frame(pic, { Size = UDim2.new(1, -8, 0, 2), Position = UDim2.fromOffset(3 + i % 3, 4 + i % 2 * 2), BackgroundColor3 = Color3.fromRGB(150, 118, 84), ZIndex = 3 })
					UI.frame(pic, { Size = UDim2.new(1, -12, 0, 2), Position = UDim2.fromOffset(5, 10), BackgroundColor3 = Color3.fromRGB(190, 160, 120), ZIndex = 3 })
					if i < d.total then UI.frame(pic, { Size = UDim2.fromOffset(3, 5), Position = UDim2.new(1, 0, 0, 3 + i % 2 * 4), BackgroundColor3 = Color3.fromRGB(238, 222, 184), ZIndex = 4 }) end
				end
			else
				pic = UI.frame(parts, { Name = "Round", Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(x + 3, 2), BackgroundColor3 = if done then T.accent else Color3.fromRGB(78, 70, 108), ZIndex = 2 })
				UI.corner(pic, 8)
				UI.stroke(pic, if done or now then T.accent else T.edge, 2)
				if done then Icons.put(pic, "check", 14, UDim2.fromOffset(1, 1), 3) end
			end
			if grew > 0 and done and (i == grew or i == d.vane) then pop(pic) end
		end
		return true
	end
	-- quanto a coisa do painel vale em Renome
	local worth = UI.frame(ob, { Name = "Worth", Size = UDim2.fromOffset(178, 14), Position = UDim2.fromOffset(10, 60), BackgroundTransparency = 1, Visible = false })
	Icons.put(worth, "star", 12, UDim2.fromOffset(0, 1), 3, T.accent)
	local worthL = UI.label(worth, "", { Own = true, Size = UDim2.fromOffset(160, 14), Position = UDim2.fromOffset(16, 0), Font = T.fontBold, TextSize = 11, TextColor3 = T.accent, TextWrapped = false })
	-- Faro: só aparece com a carta certa no deck e com algo por perto
	local rd = UI.panel(col, { Size = UDim2.fromOffset(196, 30), Position = UDim2.fromOffset(0, 100), BackgroundTransparency = 0.15, Visible = false })
	UI.tint(rd, T.trap)
	local _, sniff = newArrow(rd, 20, UDim2.fromOffset(10, 5))
	local rt = UI.label(rd, "", { Size = UDim2.fromOffset(152, 20), Position = UDim2.fromOffset(42, 5), TextSize = 12, Font = T.fontBold, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
	local below = UI.frame(col, { Name = "Below", Size = UDim2.fromOffset(196, 50), Position = UDim2.fromOffset(0, 50), BackgroundTransparency = 1 })
	H.below, H.arrow = below, newArrow
	-- nome do lugar
	local zone = UI.frame(gui, { Size = UDim2.fromOffset(420, 64), Position = UDim2.new(0.5, -210, 0.17, 0), BackgroundTransparency = 0.35, BackgroundColor3 = T.bg, Visible = false, ZIndex = 0 })
	UI.new("UIGradient", zone, { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0), NumberSequenceKeypoint.new(0.7, 0), NumberSequenceKeypoint.new(1, 1) }) })
	local zn = UI.label(zone, "", { Size = UDim2.new(1, 0, 0, 36), Font = T.fontPixel, TextSize = 24, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.5 })
	local line = UI.frame(zone, { Size = UDim2.fromOffset(0, 2), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 39), BackgroundColor3 = T.accent })
	local zs = UI.label(zone, "", { Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 44), TextSize = 14, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.6 })
	local zoneToken = 0
	local function banner(name: string, sub: string)
		zoneToken += 1
		local my = zoneToken
		zn.Text, zs.Text = name, sub
		-- em tela estreita o nome fica à direita do painel do objetivo, que acaba em 208. Letra maior ou nome comprido afasta mais
		local sc = gui:FindFirstChildOfClass("UIScale")
		local mid = workspace.CurrentCamera.ViewportSize.X / (if sc then sc.Scale else 1) / 2
		local function wide(l: TextLabel): number return TextService:GetTextSize(l.Text, l.TextSize, l.Font, Vector2.new(4000, 100)).X end
		zone.Position = UDim2.new(0.5, math.max(0, 344 - mid, 212 + math.max(wide(zn), wide(zs)) / 2 - mid) - 210, 0.17, 0)
		zone.Visible = true
		zone.BackgroundTransparency = 1
		UI.tween(zone, 0.35, { BackgroundTransparency = 0.12 }) -- escuro o bastante para o nome de uma criatura atrás não se misturar
		lp:SetAttribute("Naming", true) -- e as criaturas calam o nome delas enquanto isso
		for _, l in { zn, zs } do l.TextTransparency = 1 l.TextStrokeTransparency = 1 UI.tween(l, 0.35, { TextTransparency = 0, TextStrokeTransparency = 0.5 }) end
		line.Size = UDim2.fromOffset(0, 2) line.BackgroundTransparency = 0
		UI.tween(line, 0.5, { Size = UDim2.fromOffset(260, 2) })
		Sfx.play("reveal", 0.02, 0.35, 0.7)
		task.delay(2.6, function()
			if my ~= zoneToken then return end
			for _, l in { zn, zs } do UI.tween(l, 0.35, { TextTransparency = 1, TextStrokeTransparency = 1 }) end
			UI.tween(line, 0.35, { BackgroundTransparency = 1 })
			UI.tween(zone, 0.35, { BackgroundTransparency = 1 })
			task.wait(0.35)
			if my == zoneToken then zone.Visible = false lp:SetAttribute("Naming", nil) end
		end)
	end

	local goalPos: Vector3? = nil
	local radarPos: Vector3? = nil
	local radarName = ""
	local lastGoal = ""
	local lastGold = nil :: number?
	local waitTill = 0 -- o prêmio ainda está voando: os números mudam quando ele chega
	local function refresh()
		local s = Data.slot()
		if not s or os.clock() < waitTill then return end
		local tr = s.trainer
		lv.Text = tostring(tr.level)
		bag.Text = Text.num(s.gold) sealsL.Text = Text.num(s.seals)
		if tr.level >= B.Progression.MaxLevel then xp.set(1) else xp.set(tr.xp / CM.xpForLevel(tr.level)) end
		if lastGold and s.gold > lastGold then bag.TextColor3 = T.accent UI.tween(bag, 1.2, { TextColor3 = T.text }) end
		lastGold = s.gold
		drawRank(s)
	end
	Data.onChange(refresh)
	H.release = function() waitTill = 0 refresh() end
	H.hold = function(secs: number)
		waitTill = os.clock() + secs
		task.delay(secs + 0.05, function() if waitTill > 0 and os.clock() >= waitTill then H.release() end end)
	end
	Net.on("Step", H.moved)

	-- marcas nas pistas abertas
	local marks: { [Instance]: { part: Part, dot: Frame, spark: number } } = {}
	local function clueMark(c: BasePart)
		local p = Instance.new("Part")
		p.Name = "ClueMark" p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Transparency = 1 p.Size = Vector3.one p.Position = c.Position + Vector3.new(0, 2, 0)
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromScale(2.4, 2.4) bb.LightInfluence = 0 bb.Brightness = 1.4 bb.Adornee = p bb.Parent = p
		local dot = UI.frame(bb, { Size = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Rotation = 45, BackgroundColor3 = T.trap })
		UI.frame(dot, { Size = UDim2.fromScale(0.6, 0.6), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = Color3.new(1, 1, 1) })
		local l = Instance.new("PointLight") l.Color = T.trap l.Range = 10 l.Brightness = 1.6 l.Parent = p
		p.Parent = workspace
		marks[c] = { part = p, dot = dot, spark = 0 }
	end

	-- há lugar para o painel agora? No celular a faixa do narrador ocupa este canto: ele dá a vez
	local function fit()
		local telling = lp:GetAttribute("Telling") ~= nil
		local fight = lp:GetAttribute("InBattle") ~= nil or lp:GetAttribute("Arena") ~= nil
		local free = not Interact.blocked()
		show(free and Data.slot() ~= nil and not (telling and UI.view(gui).X < 1060), fight)
		if not free and zone.Visible then
			zoneToken += 1
			if not fight then UI.leave(zone, -20) end
			zone.Visible = false
			lp:SetAttribute("Naming", nil)
		end
	end
	-- na mesma hora em que a outra tela abre ou fecha, sem esperar a volta do laço
	for _, a in { "Dialog", "MenuOpen", "InBattle", "Arena", "Cinema", "Telling" } do lp:GetAttributeChangedSignal(a):Connect(fit) end

	local lastPlace, placeAt = "", 0
	local chapter = nil :: number?
	task.spawn(function()
		while true do
			task.wait(0.25)
			local s, p = Data.slot(), rootPos()
			local free = not Interact.blocked()
			local telling = lp:GetAttribute("Telling") ~= nil
			fit()
			if not s or not p then continue end
			-- pistas
			for _, c in CollectionService:GetTagged("Clue") do
				local cs = s.contracts[c:GetAttribute("ContractId") :: string]
				local on = cs ~= nil and cs.state == "active" and not cs.clues[tostring(c:GetAttribute("ClueIndex"))]
				if on and not marks[c] and c:IsA("BasePart") then clueMark(c) end
				if not on and marks[c] then
					Fx.burst(marks[c].part.Position, T.trap, 14, 9, { up = true, life = 0.7 })
					marks[c].part:Destroy() marks[c] = nil
				end
			end
			for c, m in marks do if not c.Parent then m.part:Destroy() marks[c] = nil end end
			if not free then continue end
			-- objetivo
			H.look(s, p)
			local a, b, g, note, step, src = nil :: string?, nil :: string?, nil :: Vector3?, nil :: string?, nil :: string?, nil :: string?
			local way = lp:GetAttribute("Way")
			if way then
				a, b, g = H.way(way :: string, p)
				if not a then lp:SetAttribute("Way", nil) end
			end
			if not a then a, b, g, note, step, src = H.goal(s, p) end
			drawRank(s)
			-- a Prova pronta: a barra alterna devagar (menos efeitos: fica acesa)
			if waiting then rankBar.fill.BackgroundColor3 = if Sense.less() or os.clock() % 1.2 < 0.6 then T.accent else T.main else rankBar.fill.BackgroundColor3 = T.main end
			-- na festa de um passo o palco é de quem foi ajudado (no celular o painel tapava a pessoa e a fala dela). O próximo objetivo entra quando ela acaba
			local was = ob.Visible
			ob.Visible = a ~= nil and s.tutorialDone == true and lp:GetAttribute("StepParty") == nil
			if ob.Visible and not was then UI.enter(ob, UDim2.fromOffset(-40, 0)) elseif was and not ob.Visible then UI.leave(ob, UDim2.fromOffset(-60, 0)) end
			goalPos = g
			H.aimed = if ob.Visible then g else nil
			arrow.Visible = g ~= nil
			-- capítulo: o nome no canto e, quando muda, no meio da tela com o porquê
			local part = JR.now(s)
			local lit = JR.lit(s)
			local C = if part then Journey.Chapters[part.chapter] else nil
			ch.Text = if C and part then (L("CAPÍTULO ", "CHAPTER ") .. part.chapter .. "  ·  " .. Text.pick(C.name)) else Text.pick(Journey.End.name)
			for i in pips do pip(i, i <= lit or (i == lit + 1 and JR.carrying(s) ~= nil and os.clock() % 1.2 < 0.6)) end -- a que está na mão pisca
			local chap = if part then part.chapter else 0
			if ob.Visible and chap ~= chapter and not telling and not zone.Visible then
				if chapter ~= nil or chap == 1 then banner(if C then (L("Capítulo ", "Chapter ") .. chap .. ": " .. Text.pick(C.name)) else Text.pick(Journey.End.name), Text.pick(if C then C.why else Journey.End.why)) end
				chapter = chap
			end
			-- título com voz é mais comprido que os antigos: a letra desce um ponto antes de cortar palavra
			local sized = (a or "") .. UI.textScale
			if sized ~= titled then
				titled = sized
				local px = math.floor(13 * UI.textScale + 0.5)
				while px > 11 and TextService:GetTextSize(a or "", px, T.fontBold, Vector2.new(4000, 40)).X > 150 do px -= 1 end
				ot.TextSize = px
			end
			ot.Text = a or ""
			local far = if g then ("%d m"):format(math.floor(flat(p, g) * 0.28 + 0.5)) else nil
			os_.Text = (b or "") .. (if far then "  ·  " .. far else "")
			-- não coube na mesma linha: a distância desce inteira, sem deixar um "m" sozinho
			if far and b and os_.Text ~= b then
				local function high(txt: string): number return TextService:GetTextSize(txt, os_.TextSize, os_.Font, Vector2.new(152, 1000)).Y end
				if high(os_.Text) > high(b) then os_.Text = b .. "\n" .. far end
			end
			-- o painel cresce com o texto: pedido de amigo passa de uma linha
			local y = 38 + math.clamp(math.max(os_.TextBounds.Y, TextService:GetTextSize(os_.Text, os_.TextSize, os_.Font, Vector2.new(152, 1000)).Y), 16, 80)
			parts.Visible = step ~= nil and drawParts(s, step)
			if parts.Visible then
				parts.Position = UDim2.fromOffset(42, y + 4)
				y += 26
				if halo then UI.tween(halo, 0.24, { BackgroundTransparency = if os.clock() % 1 < 0.5 then 0.45 else 0.9 }) end
			end
			why.Visible = note ~= nil
			if note then
				why.Text = note
				why.Position = UDim2.fromOffset(10, y + 4)
				y += 4 + math.clamp(TextService:GetTextSize(note, why.TextSize, why.Font, Vector2.new(178, 1000)).Y, 11, 60)
			end
			-- "vale +15 Renome": só quando ainda rende e há altura na tela
			local pays = if src and Flags.isOn("Renown") then (if src == "note" then Ren.Pay.daily.renown else RR.worth(s, src)) else 0
			-- só se o painel não descer no canto dos botões de andar (130 px de baixo)
			local view = UI.view(gui)
			worth.Visible = pays > 0 and at.Y.Offset + 50 + y + 24 <= view.Y * (1 - 128 / math.max(1, workspace.CurrentCamera.ViewportSize.Y))
			if worth.Visible then
				worth.Position = UDim2.fromOffset(10, y + 4)
				worthL.Text = Text.pick(Ren.Text.worth):format(pays)
				y += 18
			end
			local tall = y + 6
			ob.Size = UDim2.fromOffset(196, tall)
			local key = (a or "") .. (b or "")
			if key ~= lastGoal and (ob.Visible or lastGoal == "") then
				if lastGoal ~= "" then
					UI.tint(ob, T.accent) UI.tint(ob, T.edge, 1.5)
					Sfx.play("reveal", 0.02, 0.4)
				end
				lastGoal = key
			end
			-- Faro
			local rn, rp: Vector3? = nil, nil
			if s.tutorialDone == true and Sense.carries("radar") then rn, rp = H.sniff(s, p, if a then g else nil) end
			radarPos = rp
			rd.Visible = rp ~= nil
			local under = if ob.Visible then 56 + tall else 50
			rd.Position = UDim2.fromOffset(0, under)
			below.Position = UDim2.fromOffset(0, if rd.Visible then under + 36 else under)
			if rn and rp then
				rt.Text = rn .. ("   %d m"):format(math.floor(flat(p, rp) * 0.28 + 0.5))
				if rn ~= radarName then UI.tint(rd, T.accent) UI.tint(rd, T.trap, 1.2) Sfx.play("hover", 0.02, 1.2) end
			end
			radarName = rn or ""
			Music.place(H.zone(p))
			-- lugar: precisa ficar um instante nele para o nome aparecer
			local zname, zsub = H.place(p, s.trainer.level)
			if zname and zname ~= lastPlace then
				placeAt += 0.25
				if placeAt >= 0.75 and not telling then lastPlace = zname placeAt = 0 banner(zname, zsub or "") end
			else placeAt = 0 end
		end
	end)
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		local here = if ob.Visible or rd.Visible then rootPos() else nil
		if parts.Visible and #turning > 0 and not Sense.less() then for i, v in turning do v.Rotation = (t * 70 + i * 40) % 360 end end
		if here and ob.Visible and goalPos then aim(here, goalPos) end
		if here and rd.Visible and radarPos then sniff(here, radarPos) end
		for c, m in marks do
			m.part.Position = (c :: BasePart).Position + Vector3.new(0, 2 + math.sin(t * 2.4) * 0.35, 0)
			m.dot.Rotation = 45 + math.sin(t * 1.2) * 20
			if t > m.spark then m.spark = t + 1.1 if (workspace.CurrentCamera.CFrame.Position - m.part.Position).Magnitude < 90 then Fx.burst(m.part.Position, T.trap, 3, 4, { up = true, life = 0.8 }) end end
		end
	end)
end
return H
