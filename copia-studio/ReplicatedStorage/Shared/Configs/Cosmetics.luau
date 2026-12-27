--!strict
-- Visuais que se ganham jogando ou por código. Nunca mudam a força. Valem para a conta toda (account.cosmetics[id] = true).
-- kind: "title" (embaixo do nome no mapa), "frame" (moldura das cartas no Menu), "outfit" (roupa a mais em Looks), "emote" (gesto do Treinador)
local C = {}
export type Item = { id: string, kind: string, name: { pt: string, en: string }, how: { pt: string, en: string }, free: boolean?, outfit: number?, color: Color3?, pose: string?, pass: string? }
-- pass: vem de um passe da loja. Só existe para quem tem o passe e com a chave dele ligada; não fica gravado na conta.
C.Items = {
	colecionador = { id = "colecionador", kind = "title", name = { pt = "Colecionador", en = "Collector" }, how = { pt = "Registre 10 espécies no Álbum", en = "Register 10 species in the Album" } },
	pioneiro = { id = "pioneiro", kind = "title", name = { pt = "Pioneiro", en = "Pioneer" }, how = { pt = "Código do teste fechado", en = "Closed test code" } },
	guia = { id = "guia", kind = "title", name = { pt = "Guia", en = "Guide" }, how = { pt = "Traga um amigo novo", en = "Bring a new friend" } },
	lembra = { id = "lembra", kind = "title", name = { pt = "Quem Lembra", en = "The One Who Remembers" }, how = { pt = "Lembre os 12 nomes perdidos do vale", en = "Remember the valley's 12 lost names" } },
	manto = { id = "manto", kind = "outfit", outfit = 6, name = { pt = "Manto de Folhas", en = "Leaf Mantle" }, how = { pt = "Registre 15 espécies no Álbum", en = "Register 15 species in the Album" } },
	dourada = { id = "dourada", kind = "frame", color = Color3.fromRGB(255, 205, 90), name = { pt = "Moldura Dourada", en = "Golden Frame" }, how = { pt = "Registre as 20 espécies no Álbum", en = "Register all 20 species in the Album" } },
	aceno = { id = "aceno", kind = "emote", pose = "wave", free = true, name = { pt = "Acenar", en = "Wave" }, how = { pt = "De todos", en = "For everyone" } },
	danca = { id = "danca", kind = "emote", pose = "dance", name = { pt = "Dança da Fogueira", en = "Campfire Dance" }, how = { pt = "Traga um amigo novo", en = "Bring a new friend" } },
	patrono = { id = "patrono", kind = "title", pass = "vip", name = { pt = "Patrono", en = "Patron" }, how = { pt = "Passe VIP", en = "VIP pass" } },
	violeta = { id = "violeta", kind = "frame", pass = "vip", color = Color3.fromRGB(178, 132, 255), name = { pt = "Moldura do Patrono", en = "Patron Frame" }, how = { pt = "Passe VIP", en = "VIP pass" } },
} :: { [string]: Item }
C.PassOrder = { "patrono", "violeta" }
C.Order = { "colecionador", "pioneiro", "guia", "lembra", "manto", "dourada", "aceno", "danca" }
function C.owns(account: any, id: string): boolean
	local it = C.Items[id]
	return it ~= nil and (it.free == true or account ~= nil and type(account.cosmetics) == "table" and account.cosmetics[id] == true)
end
-- O que mostrar na lista desta conta: tudo o que se ganha jogando, e os de passe só para quem já os tem
function C.visible(account: any): { string }
	local out = table.clone(C.Order)
	for _, id in C.PassOrder do if C.owns(account, id) then table.insert(out, id) end end
	return out
end
return C
