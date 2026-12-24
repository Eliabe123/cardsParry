import re
R='C:/cardsParry/.lab/'
def rep(p, pairs):
    s=open(R+p,encoding='utf8').read()
    for a,b in pairs:
        if s.count(a)==0:
            cut=lambda t:'\n'.join(l[1:] if l.startswith('\t') else l for l in t.split('\n'))
            a,b=cut(a),cut(b)
        assert s.count(a)==1,(p,s.count(a),a[:80])
        s=s.replace(a,b)
    open(R+p,'w',encoding='utf8',newline='\n').write(s)
CS='ServerScriptService/Server/Plugins/CombatService.luau'
rep(CS,[
 ("aimShots = p.aimShots, aimMax","shield = p.shield, boon = p.boon, aimShots = p.aimShots, aimMax"),
 ("	if p.markBonus > 0 and ctx.kind ~= \"aim\" then mult.extra *= (1 + p.markBonus) end\n",
  "	if p.markBonus > 0 and ctx.kind ~= \"aim\" then mult.extra *= (1 + p.markBonus) end\n	-- Marcado (a Mira sem óleo): todo golpe que não é tiro bate mais forte enquanto dura\n	if e.status and e.status.element == \"Mark\" and ctx.kind ~= \"aim\" then mult.extra *= B.Combat.MarkDamage end\n	if p.boon > 0 and ctx.kind ~= \"aim\" then mult.extra *= B.Combat.BoonDamage end -- Bênção do Suporte\n"),
 ("			if p.boon > 0 then extra *= 1.25 end\n",""),
 ("		p.swapUsed = false" if False else "			p.muralha = math.max(0, p.muralha - 1)\n","			p.swapUsed = false -- Rodízio vale uma vez por turno\n			p.muralha = math.max(0, p.muralha - 1)\n"),
 ("			if b.turn == 1 and b.firstStrike then addAP(p, B.Combat.FirstStrikeAP + (if has(p, \"abertura\") then 1 else 0)) end\n",
  "			if b.turn == 1 and b.firstStrike then addAP(p, B.Combat.FirstStrikeAP) end\n			if b.turn == 1 and has(p, \"abertura\") then addAP(p, 2) end\n"),
 ("if has(p, \"marcar_alvo\") then p.markBonus = 0.10 for _, o in b.participants do if o ~= p then o.markBonus = math.max(o.markBonus, 0.10) end end end",
  "if has(p, \"marcar_alvo\") then for _, o in b.participants do o.markBonus = math.max(o.markBonus, 0.20) end end"),
 ("				fx(b, { type = \"heal\", target = o.userId, amount = amt })\n			end\n",
  "				fx(b, { type = \"heal\", target = o.userId, amount = amt })\n			end\n			hitEnemy(b, p, { kind = \"tech\", atk = totalAtk(p), power = B.Combat.SupportStrike, element = sp.element, posture = 4 })\n"),
 ("		for _, o in b.participants do o.boon = 2 end\n		fx(b, { type = \"buff\", userId = p.userId })\n",
  "		for _, o in b.participants do o.boon = 3 end -- vale já no contra-ataque e nos 2 próximos turnos\n		fx(b, { type = \"buff\", userId = p.userId })\n		hitEnemy(b, p, { kind = \"tech\", atk = totalAtk(p), power = B.Combat.SupportStrike, element = sp.element, posture = 4 })\n"),
 ("				elseif has(p, \"corrente\") and not p.reactionUsed then\n					p.reactionUsed = true\n					addAP(p, 1)\n",
  "				elseif has(p, \"corrente\") then\n					addAP(p, 1)\n"),
 ("				b.enemy.status = nil\n				p.style += 20\n			end\n",
  "				b.enemy.status = nil\n				p.style += 20\n			elseif t.kind == \"react\" and b.enemy.status.element == \"Mark\" then\n				-- a Explosão do Mago também detona o Marcado, com metade da força de uma reação\n				extra = 1 + (Mods.apply(\"reactionMult\", p.sources, p, B.Combat.ReactionMultiplier) - 1) * 0.5\n				posture += B.Combat.ReactionPosture / 2\n				fx(b, { type = \"reaction\", userId = p.userId })\n				b.enemy.status = nil\n			end\n"),
 ("	if not p.techUsedAdvantage and has(p, \"economia\") and El","	if has(p, \"economia\") and El"),
 ("then cost = math.max(0, cost - 1) end","then cost = math.max(1, cost - 1) end"),
 ("	if cost < t.ap then p.techUsedAdvantage = true end\n",""),
 ("math.min(B.Combat.OverdriveMax, o.overdrive + 10)","math.min(B.Combat.OverdriveMax, o.overdrive + 25)"),
 ("					dmg = dmg * (100 / (100 + p.def))\n					if p.muralha > 0 then dmg *= 0.8 end\n",
  "					-- a Defesa da Vanguarda protege o Treinador: é o papel do Tanque\n					local front = vanguard(p)\n					dmg = dmg * (100 / (100 + p.def + (if front and not front.fallen then front.def else 0)))\n					if p.muralha > 0 then dmg *= 0.6 end\n"),
 ("if has(p, \"muralha\") then p.muralha = 2 end","if has(p, \"muralha\") then p.muralha = 3 end"),
 ("if has(p, \"mao_amiga\") and #b.participants == 1 then addAP(p, 1) end","if has(p, \"mao_amiga\") and #b.participants == 1 then addAP(p, 2) end"),
 ("if has(p, \"sincronia\") then bonus += 0.15 end","if has(p, \"sincronia\") then bonus += 0.25 end"),
 ("elseif has(p, \"sincronia\") and n >= 4 then power *= 1.15 end","elseif has(p, \"sincronia\") and n >= 3 then power *= 1.25 end"),
 ("local bond = if sources[\"laco_forte\"] then 1.2 else 1","local bond = if sources[\"laco_forte\"] then 1.5 else 1"),
 ("sources[\"meal_\" .. ml.id] = true end end","sources[\"meal_\" .. ml.id] = true if sources[\"banquete\"] then sources[\"feast_\" .. ml.id] = true end end end"),
])
rep('ReplicatedStorage/Shared/Configs/BalanceConfig.luau',[
 ("CardDEFScale = 1,","CardDEFScale = 2, MarkDamage = 1.10, BoonDamage = 1.30, SupportStrike = 70,"),
])
rep('ServerScriptService/Server/Plugins/TrainerService.luau',[
 ('T("segundo_folego", "flaskHeal", function(_, v) return v * 1.3 end)','T("segundo_folego", "flaskHeal", function(_, v) return v * 1.4 end)'),
 ('T("gatilho", "aimFirstShot", function(_, v) return v * 1.3 end)','T("gatilho", "aimFirstShot", function(_, v) return v * 1.6 end)'),
 ('T("contragolpe", "counterMult", function(_, v) return v * 1.2 end)','T("contragolpe", "counterMult", function(_, v) return v * 1.35 end)'),
 ('T("calma", "failedDodgeMult", function(_, v) return math.min(v, 0.5) end)','T("calma", "failedDodgeMult", function(_, v) return math.min(v, 0.35) end)'),
 ('T("passo_leve", "perfectDodgePosture", function(_, v) return v * 2 end)','T("passo_leve", "perfectDodgePosture", function(_, v) return v * 3 end)'),
 ('T("detonar", "reactionMult", function(_, v) return v * 1.2 end)','T("detonar", "reactionMult", function(_, v) return v * 1.25 end)'),
 ('	T("meal_tea", "flaskHeal", function(_, v) return v * 1.2 end)\n','	T("meal_tea", "flaskHeal", function(_, v) return v * 1.2 end)\n	-- Banquete: a comida rende mais metade\n	T("feast_stew", "maxHP", function(_, v) return v * 1.05 end)\n	T("feast_roast", "postureDealt", function(_, v) return v * 1.04 end)\n	T("feast_tea", "flaskHeal", function(_, v) return v * 1.1 end)\n'),
])
