--!nocheck
-- Obra C: pedidos validos e regras do save para o "lixo". pedido(nome, jogador, aventura) devolve nil quando nao e desta obra.
return function(A, D, R)
	local X = {}
	local function any(t) return t[math.random(1, #t)] end
	local function one(slot) local l = {} for u in slot.cards do table.insert(l, u) end return any(l) end
	local Cards = A.req("ReplicatedStorage/Shared/Configs/Cards")
	local Cos = A.req("ReplicatedStorage/Shared/Configs/Cosmetics")
	local U = A.req("ReplicatedStorage/Shared/Logic/Unlocks")
	local B = A.req("ReplicatedStorage/Shared/Configs/BalanceConfig")
	local EL = { "Fire", "Water", "Lightning", "Wind", "Earth", "x" }
	local REL = { "brasa", "perola", "apito", "selo", "trevo", "lente", "x", false }
	local P = {
		RequestSelectSlot = function() return { id = any({ "slot1", "slot2", "slot3", "slot4" }), create = any({ true, false, nil }) } end,
		SetName = function() return { name = any({ "Lia", "feio", "a", "", string.rep("é", 40), "<b>oi</b>", "\0\1\2", "Zé da Lagoa" }) } end,
		RedeemCode = function() return { code = any({ "faisca50", "FAISCA-50", "x", "" }) } end,
		TrackSpecies = function() return { id = any({ any(Cards.Order), "x", false }) } end,
		MarkSeen = function() return { key = any({ any(U.Order), "x", "deck" }) } end,
		SetLook = function() return { title = any({ "colecionador", "pioneiro", "dourada", "x", false, nil }), frame = any({ "dourada", "violeta", "guia", false, nil }) } end,
		Emote = function() return { id = any({ "aceno", "danca", "x" }) } end,
		MakeOil = function() return { element = any(EL) } end,
		Cook = function() return { id = any({ "stew", "roast", "tea", "feast", "x" }) } end,
		SetRelicPassive = function(_, s) return { uuid = one(s), relic = any(REL) } end,
		HubClosed = function() return true end,
		PartyInvite = function() return { userId = math.random(1, 5) } end,
		PartyRemove = function() return { userId = math.random(1, 5) } end,
		TutorialStart = function() return any({ true, { skip = true }, { again = true } }) end,
		SetAppearance = function() return { hair = math.random(0, 7), skin = math.random(0, 7), outfit = math.random(0, 7), hairColor = math.random(0, 7) } end,
		SetSetting = function() return { key = any({ "musicVolume", "sfxVolume", "shake", "textScale", "swapSides", "lowFx", "reducedFlash", "assisted", "language", "x" }), value = any({ true, false, 0.5, 0, 1, 1.15, 1.3, -3, 9, 0 / 0, "en", "pt", "fr" }) } end,
	}
	function X.pedido(name, pl, s) local f = P[name] if f then return f(pl, s) end return nil end
	-- de vez em quando o mundo muda: material, vitoria com reliquia, visual ganho, contrato terminado
	function X.mundo(pl, s)
		local r = math.random()
		if r < 0.3 then D.addMaterial(pl, any({ "Fire", "Water", "Earth" }), math.random(1, 4))
		elseif r < 0.5 then local k = any({ "brasa", "perola", "selo", "trevo" }) s.trainer.relicUse[k] = (s.trainer.relicUse[k] or 0) + 8
		elseif r < 0.6 then D.giveCosmetic(pl, any(Cos.Order))
		elseif r < 0.7 then s.pouchRisk = true
		elseif r < 0.8 then D.giveGear(pl, "relic", any({ "brasa", "perola", "selo" }), "teste") end
	end
	function X.confere(pl, s, bad)
		local acc = D.account(pl)
		local n = 0 for id, x in acc.slots do n += 1 if x.id ~= id then bad["aventura com o nome trocado"] = true end end
		if n > 3 then bad["aventuras demais"] = true end
		for _, t in { s.materials, s.pouch } do for el, q in t do if q < 1 or q > B.Inventory.MaxMaterials or not table.find(EL, el) then bad["material " .. el .. " " .. q] = true end end end
		local learned, seen = 0, {}
		for _, c in s.cards do if c.relic then learned += 1 if seen[c.relic] then bad["mesma reliquia em duas cartas"] = true end seen[c.relic] = true end end
		if learned > B.Relics.MaxLearned then bad["passivas demais: " .. learned] = true end
		local a = s.trainer.appearance
		if a.outfit > 5 and not acc.cosmetics.manto then bad["roupa que nao ganhou"] = true end
		for k, id in s.look do local it = Cos.Items[id] if not it or it.kind ~= k or not (acc.cosmetics[id] or it.free) then bad["visual que nao tem: " .. tostring(id)] = true end end
		if utf8.len(s.name) == nil or utf8.len(s.name) > 20 or utf8.len(s.name) < 1 then bad["nome estranho"] = true end
		for k in s.novelty do if not U.Items[k] then bad["novidade inventada " .. k] = true end end
		if s.album.tracked and not s.album.seen[s.album.tracked] then bad["segue especie que nunca viu"] = true end
		for k in s.flags do local id = k:match("^relic_(.+)") or k:match("^own_(.+)") if id then local has = false for _, g in s.gear do if g.id == id then has = true end end if not has then bad["marca sem peca: " .. k] = true end end end
	end
	return X
end
