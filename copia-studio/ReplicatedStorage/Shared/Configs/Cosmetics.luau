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
	-- os oito do mural (Configs/Wanted): só o WantedService dá
	w_brasao = { id = "w_brasao", kind = "title", name = { pt = "Quase Terrível", en = "Almost Terrible" }, how = { pt = "Capture Varkos, o Terrível, do mural", en = "Catch Varkos the Terrible, from the board" } },
	w_gemeas = { id = "w_gemeas", kind = "title", name = { pt = "Vê em Dobro", en = "Sees Double" }, how = { pt = "Capture Pinga e Ping, do mural", en = "Catch Drip and Drop, from the board" } },
	w_dorminhoco = { id = "w_dorminhoco", kind = "title", name = { pt = "Despertador", en = "Alarm Clock" }, how = { pt = "Capture o Pedraio Soneca, do mural", en = "Catch Snoozing Stonebolt, from the board" } },
	w_atrasado = { id = "w_atrasado", kind = "title", name = { pt = "Hora Marcada", en = "Right on Time" }, how = { pt = "Capture o Zunido Atrasado, do mural", en = "Catch Late Buzzfang, from the board" } },
	w_escuro = { id = "w_escuro", kind = "title", name = { pt = "Dorme de Luz Apagada", en = "Sleeps Lights-Out" }, how = { pt = "Capture a Fagulha Apaga-Luz, do mural", en = "Catch Lights-Out Sparkmage, from the board" } },
	w_chumbo = { id = "w_chumbo", kind = "title", name = { pt = "Peso Pena", en = "Featherweight" }, how = { pt = "Capture a Pluma de Chumbo, do mural", en = "Catch Lead Featherkin, from the board" } },
	w_espelho = { id = "w_espelho", kind = "title", name = { pt = "Cópia Autenticada", en = "Certified Copy" }, how = { pt = "Capture o Geodo Espelhado, do mural", en = "Catch Mirror Geodeling, from the board" } },
	w_voce = { id = "w_voce", kind = "title", name = { pt = "Só Existe Um", en = "One and Only" }, how = { pt = "Capture Você?, do mural", en = "Catch You?, from the board" } },
	-- os do Poço (Configs/Well.Firsts): a 1ª vez em cada fundo
	p_pes = { id = "p_pes", kind = "title", name = { pt = "Molhou os Pés", en = "Got Their Feet Wet" }, how = { pt = "Chegue ao andar 5 do poço", en = "Reach floor 5 of the well" } },
	p_quase = { id = "p_quase", kind = "title", name = { pt = "Quase no Fundo", en = "Near the Bottom" }, how = { pt = "Chegue ao andar 10 do poço", en = "Reach floor 10 of the well" } },
	p_moldura = { id = "p_moldura", kind = "frame", color = Color3.fromRGB(110, 200, 255), name = { pt = "Fundo de Poço", en = "Bottom of the Well" }, how = { pt = "Chegue ao andar 15 do poço", en = "Reach floor 15 of the well" } },
	p_fundo = { id = "p_fundo", kind = "title", name = { pt = "Já Viu o Fundo", en = "Has Seen the Bottom" }, how = { pt = "Chegue ao andar 20 do poço", en = "Reach floor 20 of the well" } },
	p_mora = { id = "p_mora", kind = "title", name = { pt = "Mora no Poço", en = "Lives in the Well" }, how = { pt = "Chegue ao andar 30 do poço", en = "Reach floor 30 of the well" } },
	-- da Liga do Vale e das Provas do Bento (Configs/League e Configs/Trials)
	liga_lembrou = { id = "liga_lembrou", kind = "title", name = { pt = "Lembrou de Mim", en = "You Remembered Me" }, how = { pt = "Não deixe o Caio Fósforo sumir", en = "Keep Matchstick Kai from fading" } },
	liga_campeao = { id = "liga_campeao", kind = "title", name = { pt = "Lenda do Vale", en = "Vale Champion" }, how = { pt = "Vença a Campeã Alzira", en = "Beat Champion Alzira" } },
	liga_moldura = { id = "liga_moldura", kind = "frame", color = Color3.fromRGB(255, 120, 80), name = { pt = "Moldura da Liga", en = "League Frame" }, how = { pt = "Vença a Campeã Alzira", en = "Beat Champion Alzira" } },
	liga_ouro = { id = "liga_ouro", kind = "title", name = { pt = "Volta de Ouro", en = "Golden Lap" }, how = { pt = "Vença os dez na Volta de Ouro", en = "Beat all ten on the Golden Lap" } },
	liga_ouro_moldura = { id = "liga_ouro_moldura", kind = "frame", color = Color3.fromRGB(214, 164, 40), name = { pt = "Moldura de Ouro Velho", en = "Old Gold Frame" }, how = { pt = "Vença os dez na Volta de Ouro", en = "Beat all ten on the Golden Lap" } },
	prova_fria = { id = "prova_fria", kind = "title", name = { pt = "Cabeça Fria", en = "Cool Head" }, how = { pt = "Junte 36 estrelas nas Provas do Bento", en = "Earn 36 stars in Bento's Trials" } },
	prova_dez = { id = "prova_dez", kind = "title", name = { pt = "Nota Dez", en = "Full Marks" }, how = { pt = "Junte as 72 estrelas nas Provas do Bento", en = "Earn all 72 stars in Bento's Trials" } },
	prova_moldura = { id = "prova_moldura", kind = "frame", color = Color3.fromRGB(120, 230, 160), name = { pt = "Moldura Nota Dez", en = "Full Marks Frame" }, how = { pt = "Junte as 72 estrelas nas Provas do Bento", en = "Earn all 72 stars in Bento's Trials" } },
	-- as patentes (Configs/Renown)
	r_nome = { id = "r_nome", kind = "title", name = { pt = "Tem Nome", en = "Has a Name" }, how = { pt = "Vença a Prova do Nome", en = "Pass the Trial of the Name" } },
	r_inesquecivel = { id = "r_inesquecivel", kind = "title", name = { pt = "Inesquecível", en = "Unforgettable" }, how = { pt = "Chegue à última patente", en = "Reach the last rank" } },
	r_cantiga = { id = "r_cantiga", kind = "frame", color = Color3.fromRGB(255, 138, 176), name = { pt = "Cantiga", en = "The Song" }, how = { pt = "Vença a Prova da Cantiga", en = "Pass the Trial of the Song" } },
	manto = { id = "manto", kind = "outfit", outfit = 6, name = { pt = "Manto de Folhas", en = "Leaf Mantle" }, how = { pt = "Registre 15 espécies no Álbum", en = "Register 15 species in the Album" } },
	dourada = { id = "dourada", kind = "frame", color = Color3.fromRGB(255, 205, 90), name = { pt = "Moldura Dourada", en = "Golden Frame" }, how = { pt = "Registre as 20 espécies no Álbum", en = "Register all 20 species in the Album" } },
	aceno = { id = "aceno", kind = "emote", pose = "wave", free = true, name = { pt = "Acenar", en = "Wave" }, how = { pt = "De todos", en = "For everyone" } },
	danca = { id = "danca", kind = "emote", pose = "dance", name = { pt = "Dança da Fogueira", en = "Campfire Dance" }, how = { pt = "Traga um amigo novo", en = "Bring a new friend" } },
	-- Obras do Lume
	o_pedreiro = { id = "o_pedreiro", kind = "title", name = { pt = "Mão na Massa", en = "Hands On" }, how = { pt = "Levante 8 degraus de obra na vila", en = "Raise 8 building stages in the village" } },
	o_fundador = { id = "o_fundador", kind = "title", name = { pt = "Refez a Vila", en = "Rebuilt the Village" }, how = { pt = "Termine as 8 obras da vila", en = "Finish all 8 village works" } },
	patrono = { id = "patrono", kind = "title", pass = "vip", name = { pt = "Patrono", en = "Patron" }, how = { pt = "Passe VIP", en = "VIP pass" } },
	violeta = { id = "violeta", kind = "frame", pass = "vip", color = Color3.fromRGB(178, 132, 255), name = { pt = "Moldura do Patrono", en = "Patron Frame" }, how = { pt = "Passe VIP", en = "VIP pass" } },
} :: { [string]: Item }
C.PassOrder = { "patrono", "violeta" }
C.Order = { "colecionador", "pioneiro", "guia", "lembra", "w_brasao", "w_gemeas", "w_dorminhoco", "w_atrasado", "w_escuro", "w_chumbo", "w_espelho", "w_voce", "p_pes", "p_quase", "p_fundo", "p_mora", "o_pedreiro", "o_fundador", "liga_lembrou", "liga_campeao", "liga_ouro", "prova_fria", "prova_dez", "liga_moldura", "liga_ouro_moldura", "prova_moldura", "r_nome", "r_inesquecivel", "r_cantiga", "manto", "dourada", "p_moldura", "aceno", "danca" }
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
