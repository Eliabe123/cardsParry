--!nocheck
-- Obra C: o que o save, a rede e as chaves de mentira das bancadas "luta" e "telas" precisam ter para os servicos novos ligarem.
-- Nada aqui troca o que a bancada ja definiu: so completa.
local A = {}
function A.luta(w, D, G)
	local core = "ServerScriptService/Server/Core/"
	local R = w.over[core .. "NetworkRouter"]
	R.maintenance = R.maintenance or function(pl) R.send("WorldNotice", pl, { text = { pt = "Em manutenção.", en = "Under maintenance." } }) end
	R.sendAll = R.sendAll or function() end
	local F = w.over["ReplicatedStorage/Shared/Configs/Flags"]
	F.onChange = F.onChange or function() return { Disconnect = function() end } end
	F.Defaults = F.Defaults or {}
	D.ready, D.changes = {}, {}
	D.gold = D.gold or function(pl, n) if pl.slot.gold + n < 0 then return false end pl.slot.gold += math.floor(n) return true end
	D.addMaterial = D.addMaterial or function(pl, el, n) pl.slot.pouch[el] = (pl.slot.pouch[el] or 0) + n end
	D.giveGear = D.giveGear or function(pl, kind, id) local f = (if kind == "relic" then "relic_" else "own_") .. id if pl.slot.flags[f] then return false end pl.slot.flags[f] = true return true end
	D.giveCosmetic = D.giveCosmetic or function(pl, id) if pl.account.cosmetics[id] then return false end pl.account.cosmetics[id] = true return true end
	D.maxCards = D.maxCards or function() return G.B.Inventory.MaxCards end
	D.onReady = D.onReady or function(fn) table.insert(D.ready, fn) end
	D.onChange = D.onChange or function(fn) table.insert(D.changes, fn) end
	D.onMail = D.onMail or function() end
	D.sendMail = D.sendMail or function() return true end
	D.registerScrubber = D.registerScrubber or function() end
	D.cosmetics = D.cosmetics or function(pl) return pl.account.cosmetics end
	D.owns = D.owns or function(pl, id) return pl.account.cosmetics[id] == true or id == "aceno" end
end
-- nas telas, mudar o save avisa os servicos (aparencia, carta da frente...) antes de a tela receber
function A.telas(D, G, signal)
	local player = G.player
	function G.player(o)
		local pl = player(o)
		function pl:GetAttributeChangedSignal(a) self.sigs[a] = self.sigs[a] or signal() return self.sigs[a] end
		return pl
	end
	local push = D.push
	function D.push(pl)
		for _, fn in D.changes do if pl.slot then fn(pl, pl.slot) end end
		push(pl)
	end
end
return A
