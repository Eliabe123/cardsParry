--!nocheck
-- Um jogador faz de tudo ao acaso, em todas as telas; no fim fecha tudo e nada pode ter ficado preso.
local process = require("@lune/process")
local X = require("./telas")
local K, W, L = X.K, X.W, X.L
local V3 = require("@lune/roblox").Vector3
local A, B = tonumber(process.args[1] or "1"), tonumber(process.args[2] or "12")
local function pick(t) return t[math.random(1, #t)] end
local ACTIONS = { "Menu", "Cancel", "Parry", "Dodge", "Trap", "Attack", "Aim", "Tactic", "Confirm" }
local erros, first, presos, exPreso, recusas, exRec, conta = {}, {}, {}, {}, {}, {}, {}
local function c(k) conta[k] = (conta[k] or 0) + 1 end
for seed = A, B do
	math.randomseed(seed * 131 + 7)
	local n = math.random(1, 3)
	local players = {}
	for i = 1, n do players[i] = { level = math.random(1, 14), deck = pick({ { "brasinha" }, { "brasinha", "zunido", "anzol" }, { "forjao", "bolha", "raiz" } }), locale = pick({ "pt-br", "en-us" }), past = if math.random() < 0.5 then "cacador" else "", tutorialDone = math.random() < 0.8, sync = pick({ 60, 88, 97 }) } end
	local d = X.new({ players = players, touch = math.random() < 0.5, fps = 30, lat = 0.03 + math.random() * 0.15 })
	local me = d.all[1]
	me.slot.gold, me.slot.seals = 5000, 9
	for i = 1, 5 do local sp = pick(d.G.Cards.Order) d.G.Data.addCard(me, d.G.Data.newCard(sp, { sync = math.random(40, 100) }), "sim") end
	local trilha = {}
	local function log(s) table.insert(trilha, ("%.1f %s"):format(W.clock, s)) if #trilha > 40 then table.remove(trilha, 1) end end
	-- amigos: jogam qualquer coisa
	for i = 2, n do local pl = d.all[i] pl.hear = function(nm, dd)
		if nm == "PartyInvited" then W.delay(1, function() d.G.handlers.PartyAccept(pl, true) end) end
		if nm == "CombatStateUpdated" and dd.phase == "player" and not dd.you.mainDone and not dd.you.downed and not dd.you.qte then W.delay(0.5 + math.random() * 4, function() if pl.Parent then d.G.handlers.CombatAction(pl, { action = pick({ "Basic", "Aim", "Basic", "Overdrive" }), battleId = dd.id }) end end) end
	end end
	local function near()
		local spots = {}
		for _, x in d.ws:GetDescendants() do if x.ClassName == "ProximityPrompt" and x.Parent and x.Parent.Position then table.insert(spots, x.Parent) end end
		return pick(spots)
	end
	local stop = false
	local function step()
		if stop then return end
		local r = math.random()
		local fight = me.attrs.InBattle ~= nil
		if fight then
			local b = d.G.C.battleOf(me)
			if b and math.random() < 0.10 then if math.random() < 0.7 then b.enemy.hp = 1 else b.byUser[me.UserId].hp = 1 end end
		end
		if r < 0.14 and not fight and me.attrs.Arena == nil then
			local p = near() d.go(me, p.Position + V3.new(math.random() * 4 - 2, 2, math.random() * 4 - 2)) c("anda") log("anda ate " .. p.Name)
			if n > 1 then for i = 2, n do if math.random() < 0.7 then d.go(d.all[i], p.Position + V3.new(3, 2, 3)) end end end
		elseif r < 0.34 then
			local list = {} for x in d.shown do table.insert(list, x) end
			if #list > 0 then local x = pick(list) if d.trigger(x) then c("usa aviso") log("usa aviso de " .. x.Parent.Name .. " " .. tostring(x.Parent:GetAttribute("NpcId") or x.Parent:GetAttribute("Species") or "")) end end
		elseif r < 0.48 then local a = pick(ACTIONS) c("tecla") log("tecla " .. a) d.press(a)
		elseif r < 0.90 then
			local bs = d.buttons()
			if #bs > 0 then local b = pick(bs) c("botao") log("botao " .. d.textOf(b):gsub("\n", " ")) d.click(b) if math.random() < 0.12 then d.click(b) end end
		elseif r < 0.92 and n > 1 then
			d.G.handlers.PartyInvite(d.all[2], { userId = me.UserId }) c("convite") log("amigo convida")
		elseif r < 0.94 and n > 1 and not fight then
			-- o amigo começa uma luta e puxa o grupo, esteja eu fazendo o que for
			local g = d.mods.PartyService.group(d.all[2])
			local ids = {} for id, cr in d.mods.WorldSpawns.creatures() do if not cr.engaged then table.insert(ids, id) end end
			if #ids > 0 and not d.all[2].attrs.InBattle then d.mods.WorldSpawns.startEncounter(g, pick(ids), false) c("amigo puxa luta com " .. #g) log("amigo puxa luta, grupo de " .. #g) end
		elseif r < 0.955 and not fight and me.Character then
			-- renasce
			local old = me.Character me.Character = nil old:Destroy() log("morre") c("renasce")
			W.delay(math.random() * 2, function() me.Character = X.body(V3.new(-4, 3, 12)) me.CharacterAdded:Fire(me.Character) end)
		elseif r < 0.97 then me.slot.trainer.level = math.random(1, 30) d.G.Data.push(me)
		elseif r < 0.98 then d.RS:SetAttribute("Night", math.random() < 0.5)
		end
		W.delay(0.05 + math.random() ^ 2 * 2.2, step)
	end
	W.delay(1.5, step)
	-- vigia: câmera presa fora de cena?
	local since, dito = nil, false
	local function vigia()
		if stop then return end
		local a = me.attrs
		local livre = a.InBattle == nil and a.Arena == nil and a.Cinema == nil and a.Dialog == nil
		if livre and d.cam.CameraType.Name == "Scriptable" then
			since = since or W.clock
			if W.clock - since > 9 and not dito then
				dito = true
				print(("PRESA semente %d desde t=%.1f"):format(seed, since))
				for _, l in trilha do if tonumber(l:match("^%S+")) > since - 14 and tonumber(l:match("^%S+")) < since + 1.5 then print("    " .. l) end end
			end
		else since = nil end
		W.delay(0.1, vigia)
	end
	vigia()
	W.run(function() return false end, 420)
	stop = true
	-- agora a pessoa só quer voltar ao mapa
	local limpo = false
	local function estado()
		local t = {}
		for _, a in { "InBattle", "Arena", "Dialog", "MenuOpen", "Cinema", "Telling" } do if me.attrs[a] ~= nil then table.insert(t, a) end end
		if d.cam.CameraType.Name ~= "Custom" then table.insert(t, "camera " .. d.cam.CameraType.Name) end
		if not d.PPS.Enabled then table.insert(t, "avisos desligados") end
		if not d.GS.TouchControlsEnabled then table.insert(t, "toque desligado") end
		if d.pg:FindFirstChild("Combat") then table.insert(t, "tela da luta") end
		if d.pg:FindFirstChild("Coach") then table.insert(t, "professor") end
		local mb = nil
		for _, b in d.pg.Hub:GetChildren() do if b.ClassName == "TextButton" and b.Text:find("^Menu") then mb = b end end
		if not mb or not mb.Visible then table.insert(t, "botao Menu sumido") end
		return t
	end
	-- longe de tudo, para nada novo começar
	for i = 1, 90 do
		local b = d.G.C.battleOf(me)
		if b then b.enemy.hp = 1 d.G.handlers.CombatAction(me, { action = "Basic", battleId = b.id })
		else
			if me.attrs.Arena == nil and me.Character then d.go(me, V3.new(0, 3, -8)) end
			local x = d.choice() or d.findBtn("^Escolher$") or d.findBtn("^Choose$") or d.findBtn("^Continuar") or d.findBtn("^Continue") or d.findBtn("^Voltar$") or d.findBtn("^Leave$") or d.findBtn("^Sair$") or d.findBtn("^JOGAR") or d.findBtn("^PLAY") or d.findBtn("^X$") or d.findBtn("^Caçador") or d.findBtn("^Hunter") or d.findBtn("^Back$") or d.findBtn("^Pronto") or d.findBtn("^Done") -- obra D: criação
			if x then d.click(x) end
		end
		W.run(function() return false end, 1)
		if #estado() == 0 then limpo = true break end
	end
	if not limpo then
		local k = table.concat(estado(), " + ")
		presos[k] = (presos[k] or 0) + 1
		exPreso[k] = exPreso[k] or ("semente " .. seed .. "\n    " .. table.concat(trilha, "\n    "))
	end
	for _, e in K.errors do
		local k = tostring(e.err):gsub("%d+%.%d+", "N")
		erros[k] = (erros[k] or 0) + 1
		first[k] = first[k] or ("semente " .. seed .. " t=" .. ("%.1f"):format(e.t) .. "\n" .. tostring(e.tb) .. "\n    " .. table.concat(trilha, "\n    ", math.max(1, #trilha - 12)))
	end
	for _, w in d.warns do local k = "warn: " .. w erros[k] = (erros[k] or 0) + 1 end
	for _, r in L.refused do local k = r.n .. " (" .. r.why .. ")" recusas[k] = (recusas[k] or 0) + 1 end
	c("sementes")
end
print("== feito ==") for k, v in conta do print("  ", k, v) end
print("== erros ==") for k, v in erros do print("x" .. v, k) print(first[k] or "") end
print("== presos ==") for k, v in presos do print("x" .. v, k, exPreso[k]) end
print("== pedidos recusados pela rede ==") for k, v in recusas do print("  x" .. v, k) end
