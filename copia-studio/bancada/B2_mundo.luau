--!nocheck
-- Obra B2: hora, clima, moradores com casa, ajuda das cartas e encontros na estrada, com o servidor de verdade.
-- uso: lune run B2_mundo
local M = require("./servidor")
local V3 = require("@lune/roblox").Vector3
math.randomseed(3)
local fails, checks = 0, 0
local function check(name, ok, info) checks += 1 if not ok then fails += 1 end print((ok and "ok      " or "FALHOU  ") .. name .. (info ~= nil and ("  |  " .. tostring(info)) or "")) end
-- cada mundo com gente so dele: os servidores dividem o mesmo save, e o anterior ainda segura a trava
local worlds = 0
local function world(name, attrs) local s = M.server(name, { studio = true, attrs = attrs }) s.start() M.runFor(3) s.R = s.Registry() worlds += 1 local base, join = worlds * 100, s.join s.join = function(i, po) return join(base + i, po) end s.rs = s.node("ReplicatedStorage", "ReplicatedStorage", nil) return s end
local function spot(s, id) for _, p in s.tags.NpcSpot do if p:GetAttribute("NpcId") == id then return p end end end
local function flat(a, b) return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2) end

-- ===== moradores: trabalho, fogueira e casa =====
do
	local s = world("rotina")
	local W = s.req("ReplicatedStorage/Shared/Configs/World")
	local function all(field) for id, n in W.Npcs do if flat(spot(s, id).Position, n[field]) > 1 then return false, id .. " " .. tostring(spot(s, id).Position) end end return true end
	s.Lighting.ClockTime = 12 M.runFor(3)
	check("de dia, no trabalho", all("pos"))
	s.Lighting.ClockTime = 18.6 M.runFor(25)
	check("no comeco da noite, na fogueira", all("seat"))
	check("a peca diz o que ele faz", spot(s, "mara"):GetAttribute("Doing") == "fire")
	s.Lighting.ClockTime = 23.1 M.runFor(25)
	check("de madrugada, na porta de casa", all("home"))
	s.Lighting.ClockTime = 6.1 M.runFor(30)
	check("de manha, de volta ao trabalho", all("pos"))
	-- para quando alguem chega perto
	s.Lighting.ClockTime = 18.6 M.runFor(1)
	local p = s.join(1, { pos = spot(s, "tito").Position + V3.new(-2, 2, 0) })
	M.runFor(1)
	local a = spot(s, "tito").Position
	M.runFor(5)
	check("para para conversar com quem chega", flat(a, spot(s, "tito").Position) < 0.01)
	M.runFor(42)
	check("mas ninguem prende o morador", flat(a, spot(s, "tito").Position) > 5)
	-- chave desligada
	s.rs:SetAttribute("Weather", "Rain")
	s.rs:SetAttribute("Flag_WorldLife", false)
	M.runFor(140)
	check("sem a chave: manha, ceu limpo, todos no trabalho", s.rs:GetAttribute("Weather") == "Clear" and not s.rs:GetAttribute("Night") and s.rs:GetAttribute("Clock") == 9 and all("pos"))
end

-- ===== o vento sempre avisa antes da chuva =====
do
	local s = world("clima")
	local prev, bad, rains = "Clear", 0, 0
	for _ = 1, 4000 do
		M.runFor(1)
		local w = s.rs:GetAttribute("Weather")
		if w ~= prev then
			if w == "Rain" then rains += 1 if prev ~= "Wind" then bad += 1 end end
			if w == "Storm" and prev ~= "Rain" then bad += 1 end
			prev = w
		end
	end
	check("vento antes da chuva, chuva antes da tempestade", rains > 10 and bad == 0, rains .. " chuvas")
end

-- ===== Pe Ligeiro =====
do
	local s = world("passo")
	local p = s.join(2)
	M.runFor(4)
	local hum = p.Character:FindFirstChildOfClass("Humanoid") if not hum then hum = s.new("Humanoid", { WalkSpeed = 16 }) hum.Parent = p.Character end
	local D = s.R.DataService
	M.runFor(3)
	check("sem a carta, passo normal", math.abs(hum.WalkSpeed - 16) < 0.01, hum.WalkSpeed)
	p:SetAttribute("Field_speed", true)
	M.runFor(0.1)
	check("com Pe Ligeiro, 10% mais rapido", math.abs(hum.WalkSpeed - 17.6) < 0.01, hum.WalkSpeed)
	p:SetAttribute("Field_speed", nil)
	M.runFor(0.1)
	check("tirou a carta, volta ao normal", math.abs(hum.WalkSpeed - 16) < 0.01)
	local card = D.newCard("pluma", {}) D.addCard(p, card, "teste") local slot = D.slot(p)
	if not table.find(slot.deck, card.uuid) then table.insert(slot.deck, card.uuid) end
	M.runFor(3)
	check("sem o atributo, o deck do save basta", math.abs(hum.WalkSpeed - 17.6) < 0.01, hum.WalkSpeed)
	hum.WalkSpeed = 60
	M.runFor(2.5)
	check("valor trocado por fora volta ao certo", math.abs(hum.WalkSpeed - 17.6) < 0.01)
	s.leave(p)
	M.runFor(3)
end
-- ===== encontros na estrada =====
do
	local s = world("estrada", { Flag_Creatures = false, Flag_Happenings = false }) -- sem criaturas: ninguem e puxado para luta no meio do teste. A estrada junto com os Acontecimentos: G2_acontece
	local Road = s.req("ReplicatedStorage/Shared/Configs/Road")
	local D, R = s.R.DataService, s.R.RoadService
	local function folk() local n = 0 for _, p in s.workspace.RoadFolk:GetChildren() do if p.Name:sub(1, 5) == "Road_" then n += 1 end end return n end
	local function put(p, v, vel) local r = p.Character:FindFirstChild("HumanoidRootPart") r.Position = v r.CFrame = require("@lune/roblox").CFrame.new(v) r.AssemblyLinearVelocity = vel or V3.zero end
	local ana, bia = s.join(11, { name = "Ana" }), s.join(12, { name = "Bia" })
	local got = {}
	for _, p in { ana, bia } do got[p] = setmetatable({}, { __index = function(_, i) local m = s.heard(p, "StoryView")[i] return m and m.d end, __len = function() return #s.heard(p, "StoryView") end }) end
	M.runFor(3)
	local ROAD = V3.new(112, 3, 16)
	for _, p in { ana, bia } do put(p, ROAD) end
	D.slot(ana).trainer.past = "" -- como o save de verdade nasce
	D.slot(bia).trainer.past = "cacador"
	M.runFor(Road.FirstSeconds + 20)
	check("quem ainda esta na aula nao e interrompido", R.live(ana) == nil)
	local m = R.live(bia)
	check("sozinha no mapa, alguem aparece no caminho", m ~= nil and folk() == 1)
	local d = flat(m.pos, ROAD)
	check("fora da vista, mas perto", d > 28 and d < 95, math.floor(d))
	check("a peca tem dono e o botao nas duas linguas", m.part:GetAttribute("Owner") == bia.UserId and m.part:FindFirstChildOfClass("ProximityPrompt"):GetAttribute("SubEn") ~= nil)
	local prompt = m.part:FindFirstChildOfClass("ProximityPrompt")
	-- de longe ou por outra pessoa: nada
	prompt.Triggered:Fire(bia) M.runFor(0.2)
	check("de longe nao abre conversa", #got[bia] == 0)
	put(ana, m.pos) prompt.Triggered:Fire(ana) M.runFor(0.2)
	check("o encontro e so do dono", #got[ana] == 0)
	put(bia, m.pos + V3.new(3, 2, 0)) prompt.Triggered:Fire(bia) M.runFor(0.2)
	local v = got[bia][1]
	check("a pergunta chega pela janela de conversa", v and v.npc == m.id and v.answer == "RoadAnswer" and v.friend == nil and v.app ~= nil and v.pos ~= nil and #v.options == 3 and v.options[3].id == "close")
	check("a opcao mostra o premio", v.options[1].label:find("\n+", 1, true) ~= nil, v.options[1].label:gsub("\n", " / "))
	check("ninguem ataca durante a conversa", s.R.WorldSpawns.isSafe(bia))
	-- pedidos forjados
	local slot = D.slot(bia)
	local function wealth() local n = slot.gold + slot.seals * 1000 for _, k in slot.pouch do n += k * 100000 end return n end
	local w0 = wealth()
	s.fire(bia, "RoadAnswer", { npc = m.id, opt = "x" }) s.fire(bia, "RoadAnswer", { npc = "mara", opt = v.options[1].id })
	M.runFor(1.1)
	s.fire(bia, "RoadAnswer", { npc = m.id }) s.fire(bia, "RoadAnswer", "x") s.fire(ana, "RoadAnswer", { npc = m.id, opt = v.options[1].id })
	M.runFor(1.1)
	check("resposta que nao existe nao paga", wealth() == w0)
	put(bia, m.pos + V3.new(30, 2, 0)) s.fire(bia, "RoadAnswer", { npc = m.id, opt = v.options[1].id }) M.runFor(1.1)
	check("resposta de longe nao paga", wealth() == w0)
	put(bia, m.pos + V3.new(3, 2, 0))
	for _ = 1, 3 do s.fire(bia, "RoadAnswer", { npc = m.id, opt = v.options[1].id }) end
	M.runFor(0.3)
	local give = Road.Meets[m.id].choices[1].give
	local want = w0 + (give.gold or 0) + (give.seals or 0) * 1000 + (give.n or 0) * 100000
	check("responder paga uma vez so, o premio combinado", wealth() == want, wealth() - w0)
	check("a pessoa responde com o premio ao lado", #got[bia] == 2 and #got[bia][2].options == 1 and got[bia][2].note ~= nil, got[bia][2] and got[bia][2].note)
	check("fica marcado no save", slot.road.seen[m.id] == true and slot.road.last > 0)
	M.runFor(12)
	check("depois segue viagem", R.live(bia) == nil and folk() == 0, folk())
	M.runFor(100)
	check("e a proxima demora", R.live(bia) == nil)
	-- a lista inteira, sem repetir
	D.slot(ana).trainer.past = "cacador" put(ana, V3.new(0, 3, 400)) -- longe das trilhas
	D.slot(bia).steps = { socorro = 1, arvore = 1 } -- Dona Cida já saiu do muro e o Nilo da árvore: antes disso os dois não estão na estrada (G4_passos)
	local order, twice = { m.id }, false
	for _ = 2, #Road.Order do
		put(bia, ROAD)
		local t = 0
		while not R.live(bia) and t < 400 do M.runFor(2) t += 2 end
		local x = R.live(bia)
		if not x then break end
		if table.find(order, x.id) then twice = true end
		table.insert(order, x.id)
		put(bia, x.pos + V3.new(3, 2, 0))
		s.fire(bia, "RoadAnswer", { npc = x.id, opt = Road.Meets[x.id].choices[2].id }) M.runFor(12)
	end
	check("a lista inteira passa sem repetir ninguem", #order == #Road.Order and not twice, table.concat(order, " "))
	put(bia, ROAD)
	local t = 0 while not R.live(bia) and t < 400 do M.runFor(2) t += 2 end
	check("e recomeca com outra pessoa", R.live(bia) ~= nil and R.live(bia).id ~= order[#order], R.live(bia) and R.live(bia).id)
	check("longe da trilha ninguem aparece", R.live(ana) == nil)
	-- sair, desligar, ir embora
	put(bia, V3.new(-300, 3, 300)) M.runFor(6)
	check("se voce se afasta, ela segue viagem", R.live(bia) == nil and folk() == 0)
	put(bia, ROAD) t = 0 while not R.live(bia) and t < 400 do M.runFor(2) t += 2 end
	check("e outra aparece mais tarde", R.live(bia) ~= nil)
	s.rs:SetAttribute("Flag_Road", false) M.runFor(1)
	check("mecanica desligada: some na hora", R.live(bia) == nil and folk() == 0)
	M.runFor(200)
	check("e nao volta enquanto desligada", R.live(bia) == nil)
	s.rs:SetAttribute("Flag_Road", nil) t = 0 while not R.live(bia) and t < 400 do M.runFor(2) t += 2 end
	check("religou: volta a aparecer", R.live(bia) ~= nil)
	s.leave(bia) M.runFor(1)
	check("saiu do jogo no meio: nada fica no mapa", folk() == 0, folk())
end

if #M.log > 0 then fails += 1 print("erros em tarefas: " .. #M.log) end
print(("B2_mundo: %d conferidos, %d falhas"):format(checks, fails))
