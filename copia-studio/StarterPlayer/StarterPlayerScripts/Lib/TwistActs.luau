--!strict
-- O desenho de cada uma das oito lutas do mural e das três dos passos da Jornada (cha, fila, pressa): o que se vê e se ouve quando a regra age.
-- Lib/TwistView chama; as regras moram no servidor (Core/Twists).
-- Por id: spec(h) o boneco, se não for a criatura do cartaz · start(h, tw) · refresh(h, tw, s) a cada estado · event(h, ev) true = já desenhei ·
-- defer(h, ev) segundos a esperar · step(h, dt) por quadro · plate(h, tw) a plaquinha · over(h, r) acabou, devolve a duração do fim · stop(h)
-- h = o que a luta empresta (view, popup, callout, say, flash, shake, punch, hitstop, look...) e: h.data (desta luta), h.own(peça) some no fim,
-- h.after(seg, fn), h.run(seg, fn(0 a 1), fim), h.calm "Menos clarão", h.less "Menos efeitos"
local RS = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local Lib = script.Parent
local UI = require(Lib.UI)
local Sfx = require(Lib.Sfx)
local Fx = require(Lib.PixelFx)
local Animator = require(Lib.SpriteAnimator)
local Gen = require(Lib.SpriteGen)
local Icons = require(Lib.Icons)
local Pixel = require(Lib.Pixel)
require(Lib.WorldPoses) -- sentar e acenar, para quem assiste
local Cards = require(RS.Shared.Configs.Cards)
local Text = require(RS.Shared.Configs.Text)
local Road = require(RS.Shared.Configs.Road)
local Steps = require(RS.Shared.Configs.Steps)
local League = require(RS.Shared.Configs.League)
local Trials = require(RS.Shared.Configs.Trials)
local Music = require(Lib.Parent.Controllers.Music)
local Pattern = require(RS.Shared.Logic.Pattern)
local T = UI.T
local A = {}
type H = any
local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local V3 = Vector3.new
local MID = Enum.TextXAlignment.Center
local L: { [string]: { [string]: (...any) -> any } } = {}
A.List = L

-- ícones que só existem aqui (12 x 12, como em Lib/Icons)
A.Pal = { k = rgb(26, 18, 40), w = rgb(250, 246, 236), y = rgb(255, 208, 92), o = rgb(246, 142, 54), g = rgb(168, 172, 196), G = rgb(104, 106, 138), l = rgb(206, 214, 232), p = rgb(150, 98, 226), P = rgb(206, 160, 255) } :: { [string]: Color3 }
A.Icons = {
	moon = { "....kkkk....", "..kkyyyk....", ".kyyyyk.....", ".kyyyk......", "kyyyyk......", "kyyyyk......", "kyyyyyk...kk", "kyyyyyykkkyk", ".kyyyyyyyyk.", ".kyyyyyyyyk.", "..kkyyyykk..", "....kkkk...." },
	sun = { ".....yy.....", ".y...yy...y.", "..y.kkkk.y..", "...kyyyyk...", "..kyywwyyk..", "yykywwwyykyy", "yykywwyyykyy", "..kyyyyyyk..", "...kyyyyk...", "..y.kkkk.y..", ".y...yy...y.", ".....yy....." },
	zzz = { "............", "kkkkkk......", "kwwwwk......", "kkkwkk......", ".kwkk.......", "kwkkkkkkkkkk", "kwwwkwwwwwwk", "kkkkkkkkwwkk", "......kwwkk.", ".....kwwkkkk", "....kwwwwwwk", "....kkkkkkkk" },
	weight = { "....kkkk....", "...kggggk...", "...kg..gk...", "...kg..gk...", "..kkkkkkkk..", ".klggggGGGk.", ".kggggGGGGk.", "klggggGGGGGk", "kgggggGGGGGk", "kggggGGGGGGk", "kGGGGGGGGGGk", "kkkkkkkkkkkk" },
	mask = { "............", ".kkkkkkkkkk.", "kPPPPPPPPPPk", "kPkkPPPPkkPk", "kPkwkPPkwkPk", "kPPPPPPPPPPk", "kpPPPPPPPPpk", "kppPkkkkPppk", ".kppPPPPppk.", "..kppppppk..", "...kkkkkk...", "............" },
	form = { "............", ".....kk.....", "....kyyk....", "...kyyyyk...", "..kyyyyyyk..", ".kkkkyykkkk.", ".....kk.....", "....kook....", "...kooook...", "..koooooook.", ".kkkkkkkkkk.", "............" },
	kettle = { "....kkkk....", "...k....k...", "...k.kk.k...", "..kkkyykkk..", ".koooooook.k", "koyoooooookk", "koyooooooook", "koooooooook.", "koooooooook.", ".koooooook..", "..kkkkkkk...", "............" },
	sugar = { "............", "....kkkkkk..", "...kwwwwkk..", "..kkkkkkwk..", "..kwwwwklk..", "..kwwlwklk..", "..kwwwwkk...", "kkkkkkkkkkk.", "kwwwwkwwwwk.", "kwlwwkwwlwk.", "kwwwwkwwwwk.", "kkkkkkkkkkk." },
} :: { [string]: { string } }

-- ===== o boneco em campo =====
-- pup = { part, bb, an, base, size, k = tamanho, wide = largura, lift = altura do pulo, ox = tremor }: só mexe no desenho; o lugar é da luta
local function pupOf(part: any, an: any, size: number): any
	local bb = part and part:FindFirstChildOfClass("BillboardGui")
	return { part = part, bb = bb, an = an, base = if bb then bb.Size.X.Scale else size, size = size, k = 1, wide = 1, lift = 0, ox = 0 }
end
function A.adopt(h: H) h.pup = pupOf(h.view.enemyPart, h.view.enemyAn, h.view.enemySize) end
local function put(h: H, p: any)
	if not p.bb or not p.bb.Parent then return end
	p.bb.Size = UDim2.fromScale(p.base * p.k * p.wide, p.base * p.k)
	p.bb.StudsOffset = V3(p.ox, p.size * p.k * 0.28 + p.lift, 0)
	if p.part == h.view.enemyPart then h.view.lift = p.lift end -- o aviso do golpe sobe junto (CombatController.enemyCenter)
end
-- muda o tamanho sem tirar o pé do chão; a luta mede tudo por enemySize e enemyHome
local function grow(h: H, p: any, k: number)
	p.k = k
	local v = h.view
	if p.part == v.enemyPart then
		v.enemySize = p.size * k
		v.enemyHome = V3(v.enemyHome.X, h.floor + p.size * k * 0.22, v.enemyHome.Z)
		p.part.Position = V3(p.part.Position.X, v.enemyHome.Y, p.part.Position.Z)
	end
	put(h, p)
end
local function hop(h: H, p: any, tall: number, secs: number)
	h.run(secs, function(a) p.lift = math.sin(a * math.pi) * tall put(h, p) end)
end
-- pinta o boneco: cada cor anda k na direção de color; o contorno e o branco do olho ficam. Sem cor, volta ao normal
local function dye(an: any, color: Color3?, k: number?)
	if not an or not an.pals then return end
	an:destroy()
	if color then
		local pal = Gen.palette(an.spec)
		for key, c in pal do if key ~= "K" and key ~= "z" and key ~= "W" then pal[key] = c:Lerp(color, k or 0.4) end end
		an.pals.normal = pal
	end
	an:_show()
end
local function headOf(h: H, p: any, up: number?): Vector3 return p.part.Position + V3(0, p.size * p.k * 0.78 + p.lift + (up or 0), 0) end
local function cry(h: H, tone: number, vol: number?) Sfx.play("cry", 0.03, vol or 1.3, h.voice(h.poster_of.species) * tone) end
-- peça lisa do cenário, presa e sem colisão
local function block(h: H, size: Vector3, at: Vector3, color: Color3, tr: number, neon: boolean?): any
	local p = Instance.new("Part")
	p.Name = "TwistPiece" p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false
	p.Size = size p.Color = color p.Transparency = tr p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Position = at p.CFrame = CFrame.new(at)
	p.Parent = workspace
	return h.own(p)
end
local AWAY = V3(0, -60, 0) -- guardada: debaixo do mapa
-- disco em degraus deitado no chão: fileiras de tamanhos diferentes. set(lugar, 0 fechado a 1 aberto)
local function disc(h: H, r: number, rows: number, color: Color3, tr: number, neon: boolean?): (Vector3, number) -> ()
	local list = {}
	local step = 2 * r / rows
	for i = 1, rows do
		local z = -r + step * (i - 0.5)
		list[i] = { p = block(h, V3(1, 0.06, step), AWAY, color, tr, neon), z = z, w = 2 * math.sqrt(math.max(0.1, r * r - z * z)) }
	end
	return function(at: Vector3, k: number)
		for _, e in list do
			local pos = if k <= 0 then AWAY else at + V3(0, 0, e.z * k)
			e.p.Size = V3(math.max(0.05, e.w * k), 0.06, math.max(0.05, step * k))
			e.p.Position = pos e.p.CFrame = CFrame.new(pos)
		end
	end
end
-- placa pequena que flutua no mundo, em pontos de tela
local function tag(h: H, part: any, w: number, tall: number): (any, any)
	local bb = Instance.new("BillboardGui")
	local k = math.clamp(workspace.CurrentCamera.ViewportSize.Y / 375, 1, 2)
	bb.Name = "TwistTag" bb.Size = UDim2.fromOffset(w * k, tall * k) bb.LightInfluence = 0 bb.MaxDistance = 400 bb.Adornee = part
	local f = UI.frame(bb, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.ink, BackgroundTransparency = 0.12 })
	UI.px(f, T.edge)
	bb.Parent = part
	h.own(bb)
	return bb, f
end
local function elColor(el: string): Color3 return Cards.Elements[el] or T.dim end
local function facing(): Vector3 return -workspace.CurrentCamera.CFrame.LookVector end
local function times(n: number): string return "×" .. (if Text.lang == "en" then tostring(n) else (tostring(n):gsub("%.", ","))) end
local function pct(x: number): string return ("%d%%"):format(x * 100 + 0.5) end

-- ===== Brasinha, o Terrível: três poses e um tombo =====
-- cai de cara: o contrário da queda comum, que é de costas
if not Gen.poses.faceplant then
	Gen.poses.faceplant = { fps = 14, loop = false, hold = true, from = nil, frames = 7, keys = {
		{ v = "aim", e = "hurt", h = 1.06, w = 0.95, r = 8 }, { v = "aim", e = "hurt", x = 0.5, r = 30 }, { v = "ouch", e = "hurt", x = -2, r = 62 }, { v = "ouch", e = "hurt", x = -6, r = 90, h = 0.95 },
		{ v = "ouch", e = "blink", x = -6, y = -2, r = 82 }, { v = "ouch", e = "blink", x = -6, y = -0.4, r = 88 }, { v = "ouch", e = "blink", x = -6, y = 0.3, r = 90 },
	} } :: any
end
local FORMS: { [number]: any } = {
	[2] = { k = 1.15, color = rgb(240, 30, 48), mix = 0.5, tone = 0.8, secs = 1, pt = "SEGUNDA FORMA!!", en = "SECOND FORM!!" },
	[3] = { k = 1.3, color = rgb(126, 92, 255), mix = 0.55, tone = 0.62, secs = 1.05, pt = "TERCEIRA FORMA!!!", en = "THIRD FORM!!!" },
}
-- a queda: uma pose enorme, e então fica do tamanho do orgulho dele e cai de cara
local function finalForm(h: H)
	local p = h.pup
	h.view.sealUntil = os.clock() + 3.1 -- vitória, painel e música esperam, como na cena do Selo
	local from = p.k
	h.data.pose = "idle"
	h.tw = { id = h.id, form = 4 }
	h.after(0.3, function()
		h.redraw()
		h.callout(h.two("FORMA FINAL!!!!", "FINAL FORM!!!!"), T.accent, 1.1)
		cry(h, 0.5, 1.8) Sfx.play("rumble", 0.02, 1, 0.8) h.shake(1.2)
		if p.an then p.an:setBase("idle") p.an:play("cast") end
		h.run(0.7, function(a) if p.an and a > 0.05 then p.an:setBase(h.data.pose) end p.ox = if h.less then 0 else math.sin(a * 60) * 0.16 grow(h, p, from + (1.62 - from) * math.min(1, a * 1.25)) end)
	end)
	h.after(1.25, function()
		Sfx.play("close", 0.02, 1.4, 1.5) Fx.ring(h.center(), T.accent, 12)
		h.run(0.4, function(a) p.ox = 0 grow(h, p, 1.62 + (0.34 - 1.62) * a) end, function() cry(h, 1.9, 0.9) end)
	end)
	h.after(1.95, function() h.data.pose = "faceplant" if p.an then p.an:setBase("faceplant") p.an:play("faceplant") end end)
	h.after(2.2, function() Sfx.play("hit", 0.02, 0.6, 1.5) Fx.dust(p.part.Position, -1, 5) Fx.dust(p.part.Position, 1, 5) h.popup(headOf(h, p, 0.6), h.two("Ai.", "Ow."), T.text) end)
	h.after(2.95, function()
		Fx.burst(p.part.Position, elColor("Fire"), 14, 6, { up = true, life = 0.9 }) Sfx.play("perfect", 0, 0.5, 1.4)
		if p.bb then p.bb.Enabled = false end
	end)
end
L.brasao = {
	start = function(h, tw)
		-- marcas na vida: é ali que ele muda
		local bar = h.els.hpE and h.els.hpE.frame
		for _, at in { h.num.second, h.num.third } do if bar then UI.frame(bar, { Name = "Fase", Size = UDim2.new(0, 3, 1, 4), Position = UDim2.new(at, -1, 0, -2), BackgroundColor3 = T.accent, ZIndex = 6 }) end end
		local f = FORMS[tw.form]
		h.data.form = tw.form
		if f then grow(h, h.pup, f.k) dye(h.pup.an, f.color, f.mix) end
	end,
	refresh = function(h) -- ainda na pose: a tontura e a queda comum esperam
		local pose = h.data.pose or (if os.clock() < (h.data.busy or 0) then "idle" else nil)
		if pose and h.pup.an then h.pup.an:setBase(pose) end
	end,
	event = function(h, ev)
		if ev.type ~= "twist" then return false end
		local p, d = h.pup, h.data
		local f = FORMS[ev.n]
		if not f then finalForm(h) return true end
		if ev.n <= (d.form or 1) then return true end
		d.form, d.busy = ev.n, os.clock() + 0.34 + f.secs + 0.1
		local from = p.k
		h.after(0.34, function() -- depois de o golpe chegar: congela um instante
			h.hitstop(260)
			h.look("big", 1.2)
			if p.an then p.an:setBase("idle") end
			h.after(0.26, function()
				dye(p.an, f.color, f.mix)
				if p.an then p.an:play("cast") end
				h.callout(h.two(f.pt, f.en), f.color:Lerp(WHITE, 0.35), f.secs - 0.15)
				cry(h, f.tone, 1.8) Sfx.play("roar", 0.02, 0.7, 1.7 - ev.n * 0.2)
				local at = h.center()
				Fx.ring(at, f.color, 14) Fx.burst(at, f.color, 24, 14, { up = true, life = 0.9 })
				h.shake(0.9 + ev.n * 0.2) h.punch(2) h.flash(f.color, 0.22)
				h.run(0.6, function(a)
					p.ox = if h.less then 0 else math.sin(a * 55) * 0.2 * (1 - a)
					grow(h, p, from + (f.k * 1.06 - from) * (math.floor(math.min(1, a * 1.4) * 3 + 0.5) / 3)) -- em três degraus, como quem enche o peito
				end, function() p.ox = 0 grow(h, p, f.k) end)
			end)
			if ev.n == 3 then
				h.after(f.secs + 0.08, function() -- e tropeça na própria pose
					h.popup(headOf(h, p, 0.4), h.two("Opa.", "Oops."), T.text)
					if p.an then p.an:setBase("stunned") p.an:play("hurt") end
					Sfx.play("dodge", 0.02, 0.8, 0.6) Fx.dust(p.part.Position - V3(0, 1, 0), -1, 8)
				end)
			end
		end)
		return true
	end,
	defer = function(h, ev) return if ev.type == "break" or ev.type == "enemyStunned" then (h.data.busy or 0) - os.clock() else 0 end,
	plate = function(h, tw)
		local n = tw.form
		if n == 1 then return { key = 1, icon = "form", text = h.two("Muda de forma com", "Changes form at"), num = pct(h.num.second), color = T.break_ } end
		if n == 2 then return { key = 2, icon = "form", text = h.two("2ª forma! A próxima com", "2nd form! Next one at"), num = pct(h.num.third), color = FORMS[2].color:Lerp(WHITE, 0.25), tone = 0.8 } end
		return { key = 3, icon = "form", text = if n == 3 then h.two("3ª forma. Tropeçou nela.", "3rd form. Tripped on it.") else h.two("Forma final: esta aí.", "Final form: that's it."), color = FORMS[3].color:Lerp(WHITE, 0.4), tone = 0.7 }
	end,
}

-- ===== Pinga e Ping: uma na frente, a outra esperando atrás =====
local TWIN = { { pt = "Pinga", en = "Drip", color = rgb(110, 190, 255) }, { pt = "Ping", en = "Drop", color = rgb(255, 150, 206) } }
local BACK = V3(7.2, 0, -4.6) -- atrás e à direita: na frente dela a outra tapava
local function twinSpot(h: H, p: any): Vector3 return V3(h.data.home.X, h.floor + p.size * p.k * 0.22, h.data.home.Z) + BACK end
-- troca quem está em campo. secs = 0: já aparece trocada (quem chegou no meio)
local function twinSwap(h: H, n: number, secs: number)
	local d = h.data
	local new, old = d.p[n], d.p[3 - n]
	d.front = n
	local v = h.view
	v.enemyPart, v.enemy, v.enemyAn = new.part, new.part, new.an
	v.enemySize, v.enemyHome = new.size, d.home
	h.pup = new
	d.token = (d.token or 0) + 1
	if secs == 0 then
		new.k, old.k, new.lift, old.lift = 1, 0.7, 0, 0
		new.part.Position = d.home old.part.Position = twinSpot(h, old)
		put(h, old) put(h, new)
		return
	end
	-- pulo cruzado: cada uma por um lado
	local my = d.token
	d.jump = os.clock() + secs
	Sfx.play("dodge", 0.04, 0.8, 1.3) cry(h, if n == 1 then 1 else 1.25, 0.9)
	Fx.dust(new.part.Position - V3(0, 1, 0), -1, 5) Fx.dust(old.part.Position - V3(0, 1, 0), 1, 5)
	local a0, b0 = new.part.Position, old.part.Position
	h.run(secs, function(a)
		if d.token ~= my then return end
		local e = a * a * (3 - 2 * a)
		new.k, old.k = 0.7 + 0.3 * e, 1 - 0.3 * e
		new.lift = math.sin(a * math.pi) * 3.6
		old.lift = if d.down[3 - n] then 0 else math.sin(a * math.pi) * 1.8
		new.part.Position = a0:Lerp(d.home, e) old.part.Position = b0:Lerp(twinSpot(h, old), e)
		put(h, old) put(h, new)
	end, function() Sfx.play("hit", 0.04, 0.5, 1.5) Fx.dust(d.home - V3(0, 1, 0), -1, 6) end)
end
L.gemeas = {
	start = function(h, tw)
		local d, v = h.data, h.view
		d.home, d.down = v.enemyHome, {}
		local one = h.pup
		local part = block(h, Vector3.one, d.home, WHITE, 1)
		local bb, an = Animator.billboard(part, { kind = "creature", species = h.poster_of.species }, one.size, one.size * 0.28, true)
		bb.MaxDistance = math.huge
		bb.Parent = part
		an:play("appear")
		h.own(one.part)
		d.p = { one, pupOf(part, an, one.size) }
		dye(an, TWIN[2].color, 0.5)
		d.tag = {}
		for i = 1, 2 do
			local g, f = tag(h, d.p[i].part, 104, 20)
			g.StudsOffset = V3(0, one.size * 0.62, 0) g.Enabled = false
			d.tag[i] = { g = g, l = UI.label(f, "", { Size = UDim2.fromScale(1, 0.68), Position = UDim2.fromScale(0, 0.16), TextScaled = true, Font = T.fontBold, TextXAlignment = MID, TextColor3 = TWIN[i].color, ZIndex = 2, Own = true }) }
		end
		twinSwap(h, if tw.twins[2].on then 2 else 1, 0)
	end,
	refresh = function(h, tw, s)
		local d = h.data
		local on = if tw.twins[2].on then 2 else 1
		if on ~= d.front and s.phase ~= "wave" then twinSwap(h, on, 0) end
		for i, t in tw.twins do
			local down = t.hp <= 0
			d.down[i] = down
			local g = d.tag[i]
			g.g.Enabled = down and i ~= d.front and (t.rise or 0) > 0
			if t.rise then g.l.Text = h.two("levanta em ", "gets up in ") .. t.rise end
			if i ~= d.front and d.p[i].an then d.p[i].an:setBase(if down then "down" else "idle") end
		end
	end,
	event = function(h, ev)
		local d = h.data
		if ev.type == "foeDown" then
			local p = h.pup
			Sfx.play("good", 0, 0.7)
			d.down[d.front] = true
			if p.an then p.an:setBase("down") if p.an.pose ~= "hurt" then p.an:play("down") end end
			h.after(0.35, function() h.popup(headOf(h, p), h.two("Uma já foi!", "One down!"), T.accent) end)
			return true
		elseif ev.type == "nextFoe" then
			twinSwap(h, 3 - d.front, 0.5)
			h.callout(h.two("Falta uma! Corra!", "One left! Hurry!"), T.accent, 1.1)
			return true
		elseif ev.type ~= "twist" then return false end
		if ev.what == "swap" then if ev.n ~= d.front then twinSwap(h, ev.n, 0.5) end
		elseif ev.what == "rise" then
			local p = d.p[ev.n]
			d.down[ev.n] = false
			d.tag[ev.n].g.Enabled = false
			if p.an then p.an:setBase("idle") p.an:play("appear") end
			hop(h, p, 3, 0.5)
			Sfx.play("hit", 0.02, 1.1, 1.5) Sfx.play("open", 0.02, 0.8, 1.3) cry(h, 1.3, 1)
			-- o respingo
			Fx.burst(p.part.Position + V3(0, 0.5, 0), TWIN[ev.n].color, 26, 11) Fx.ring(p.part.Position, elColor("Water"), 9)
			h.popup(headOf(h, p), h.two("Voltei!", "I'm back!"), TWIN[ev.n].color:Lerp(WHITE, 0.3), true)
		end
		return true
	end,
	step = function(h, dt)
		local d = h.data
		local p = d.p[3 - d.front]
		if os.clock() > (d.jump or 0) then p.part.Position = p.part.Position:Lerp(twinSpot(h, p), 1 - math.exp(-8 * dt)) end
	end,
	over = function(h, r)
		local d = h.data
		for _, t in d.tag do t.g.Enabled = false end
		local p = d.p[3 - d.front]
		if r.win then
			if p.an then p.an:setBase("down") end
			h.after(1, function() Fx.burst(p.part.Position, elColor("Water"), 14, 7, { up = true, life = 0.8 }) if p.bb then p.bb.Enabled = false end end)
		elseif p.an and not d.down[3 - d.front] then p.an:setBase("victory") end
		return 0
	end,
	plate = function(h, tw)
		local key = ""
		for _, t in tw.twins do key ..= (if t.on then "on" else "") .. (if t.hp <= 0 then "x" .. (t.rise or 0) else "") .. "|" end
		return { key = key, color = TWIN[h.data.front or 1].color, tone = 1.2, custom = function(p)
			local d = h.data
			if not d.rows then
				p.icon.Visible = false
				d.rows = {}
				for i = 1, 2 do
					local f = UI.frame(p.f, { Size = UDim2.new(0.5, -6, 1, -6), Position = UDim2.new((i - 1) * 0.5, 4 - (i - 1) * 2, 0, 3), BackgroundColor3 = TWIN[i].color, ZIndex = 5 })
					d.rows[i] = {
						f = f, name = UI.label(f, h.two(TWIN[i].pt, TWIN[i].en), { Size = UDim2.new(0, 40, 1, 0), Position = UDim2.fromOffset(6, 0), Font = T.fontBold, TextSize = 12, TextWrapped = false, TextColor3 = TWIN[i].color:Lerp(WHITE, 0.4), ZIndex = 6 }),
						bar = UI.bar(f, T.bad, { Size = UDim2.new(1, -54, 0, 10), Position = UDim2.new(0, 48, 0.5, -5), ZIndex = 6 }),
						up = UI.label(f, "", { Size = UDim2.new(1, -50, 1, 0), Position = UDim2.fromOffset(46, 0), Font = T.fontBold, TextSize = 11, TextWrapped = false, ZIndex = 7 }),
					}
				end
			end
			for i, t in tw.twins do
				local r = d.rows[i]
				local down = t.hp <= 0
				r.f.BackgroundTransparency = if t.on and not down then 0.62 else 1
				r.name.TextTransparency = if t.on or down then 0 else 0.35
				r.bar.frame.Visible = not down
				r.bar.set(t.hp / t.maxHp)
				r.up.Text = if not down then "" elseif (t.rise or 0) > 0 then h.two("levanta em ", "up in ") .. t.rise else h.two("caiu!", "down!")
			end
			return 256
		end }
	end,
}

-- ===== Pedraio Soneca =====
if not Gen.poses.snooze then
	-- esparramado no chão, o peito sobe devagar e desce mais devagar ainda
	local keys = {}
	for i, k in { 0, 0.03, 0.07, 0.1, 0.11, 0.11, 0.09, 0.06, 0.03, 0.01, 0, 0 } do keys[i] = { e = "blink", h = 0.66 + k, w = 1.2 - k * 0.5, r = -4 } end
	Gen.poses.snooze = { fps = 4, loop = true, hold = nil, from = nil, frames = #keys, keys = keys } :: any
end
local SLEEPY = rgb(214, 226, 255)
local ANGRY = rgb(255, 48, 40)
L.dorminhoco = {
	start = function(h, tw)
		local d, p = h.data, h.pup
		local bb = Instance.new("BillboardGui")
		bb.Name = "TwistZzz" bb.Size = UDim2.fromScale(5, 5) bb.LightInfluence = 0 bb.MaxDistance = 400 bb.Adornee = p.part bb.StudsOffset = V3(1.6, p.size * 0.66, 0)
		bb.Parent = p.part
		d.zzz, d.z = h.own(bb), {}
		for i = 1, 3 do d.z[i] = UI.label(bb, "Z", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.2, 0.2), TextScaled = true, Font = T.fontPixel, TextXAlignment = MID, TextColor3 = SLEEPY, TextStrokeTransparency = 0.2, TextStrokeColor3 = T.ink, Own = true }) end
		d.next, d.awake = os.clock() + 3, not tw.asleep
		if not tw.asleep then dye(p.an, ANGRY, 0.34) elseif p.an then p.an:setBase("snooze") p.an:play("snooze") end
	end,
	refresh = function(h, tw, s)
		local p = h.pup
		if p.an and tw.asleep and not s.enemy.broken and h.mode() ~= "result" then p.an:setBase("snooze") end
	end,
	event = function(h, ev)
		if ev.type ~= "twist" then return false end
		local p, d = h.pup, h.data
		if ev.what == "wake" then
			d.awake = true
			dye(p.an, ANGRY, 0.34) -- a cara vermelha
			if p.an then p.an:setBase("idle") p.an:play("cast") end
			hop(h, p, 4, 0.5)
			h.callout(h.two("QUEM FOI?!", "WHO DID THAT?!"), T.bad, 1.2)
			cry(h, 0.62, 2) Sfx.play("roar", 0.02, 0.7, 1.4)
			h.after(0.48, function()
				h.shake(1.3) Sfx.play("break_", 0.02, 0.7, 0.8)
				Fx.dust(p.part.Position - V3(0, 1.4, 0), -1, 10) Fx.dust(p.part.Position - V3(0, 1.4, 0), 1, 10)
				Fx.burst(headOf(h, p), rgb(236, 236, 244), 12, 7, { up = true, life = 0.9 }) -- fumaça pelas orelhas
			end)
		elseif ev.what == "sleep" then
			d.awake = false
			dye(p.an)
			if p.an then p.an:setBase("snooze") p.an:play("snooze") end
			h.popup(headOf(h, p), h.two("Uaaaah...", "Yaaawn..."), SLEEPY, true)
			cry(h, 0.45, 1) h.after(0.3, function() cry(h, 0.36, 0.8) end)
			h.run(0.7, function(a) p.wide = 1 + math.sin(a * math.pi) * 0.12 put(h, p) end)
		elseif ev.what == "snore" then
			h.popup(headOf(h, p), "Zzzz...", SLEEPY, true)
			Sfx.play("growl", 0.02, 0.9, 0.9)
		end
		return true
	end,
	step = function(h)
		local d = h.data
		local now = os.clock()
		local on = not d.awake and h.mode() ~= "result" and not (h.state and h.state.enemy.broken)
		d.zzz.Enabled = on
		if not on then return end
		for i, l in d.z do
			local a = if h.less then i * 0.26 else (now / 2.7 + i / 3) % 1
			l.Position = UDim2.fromScale(0.16 + a * 0.5 + math.sin(a * 7) * 0.05, 0.9 - a * 0.72)
			local s = 0.11 + a * 0.16
			l.Size = UDim2.fromScale(s, s)
			local t = if a > 0.8 then (a - 0.8) * 5 else 0
			l.TextTransparency, l.TextStrokeTransparency = t, 0.2 + t * 0.8
		end
		if now > d.next and h.mode() ~= "defense" then
			d.next = now + 2.9
			Sfx.play("growl", 0.04, 0.35, 0.8) -- ronco baixinho
			h.after(1.3, function() if not d.awake then Sfx.play("close", 0.03, 0.22, 0.6) end end)
		end
	end,
	over = function(h) h.data.zzz.Enabled = false return 0 end,
	plate = function(h, tw)
		if tw.asleep then return { key = "z" .. tw.left, icon = "zzz", text = h.two("Dormindo! Acorda em", "Asleep! Wakes up in"), num = tostring(tw.left), color = rgb(150, 176, 255), tone = 0.7, hot = tw.left == 1 } end
		return { key = "a" .. tw.left, icon = "attack", text = h.two("De mau humor! Dorme em", "Grumpy! Asleep in"), num = tostring(tw.left), color = T.bad, tone = 0.9 }
	end,
}

-- ===== Zunido Atrasado =====
L.atrasado = {
	event = function(h, ev)
		if ev.type ~= "twist" then return false end
		local p = h.pup
		if ev.what == "tick" then
			local late = ev.left <= 2
			Sfx.play("click", 0, if late then 2 else 1.4, 1.5) h.after(0.24, function() Sfx.play("click", 0, if late then 2 else 1.4, 1.1) end)
			if p.an then p.an:play("look") end
			hop(h, p, if late then 1.6 else 0.8, 0.28)
			h.popup(headOf(h, p), if ev.left == 1 then h.two("Tô indo!", "Gotta go!") elseif late then h.two("Ai, a hora!", "Oh, the time!") else h.two("Tic, tac...", "Tick, tock..."), if late then T.bad else T.text, late)
		elseif ev.what == "leave" then
			h.data.gone = os.clock()
			h.callout(h.two("Tchau! Tô atrasado!", "Bye! I'm so late!"), T.accent, 1.5)
			hop(h, p, 2.4, 0.3)
			cry(h, 1.3, 1.4)
			h.after(0.34, function()
				local home = h.view.enemyHome
				if p.an then p.an:setMirror(false) p.an.rate = 2 p.an:setBase("walk") p.an:play("walk") end
				Sfx.play("dodge", 0.02, 1, 0.9)
				local puff = 0
				h.run(1.25, function(a)
					h.view.enemyHome = home + V3(a * a * 34, 0, 0)
					p.part.Position = h.view.enemyHome
					p.lift = math.abs(math.sin(a * 22)) * 0.5 put(h, p)
					if a * 9 > puff then puff += 1 Fx.dust(p.part.Position - V3(1.6, 1, 0), -1, 9) Sfx.play("step", 0.1, 2.4, 1.3) end
				end, function() if p.bb then p.bb.Enabled = false end end)
			end)
		end
		return true
	end,
	step = function(h)
		-- com a hora chegando, não para quieto: bate o pé
		local d, now = h.data, os.clock()
		if (h.tw.left or 9) <= 2 and h.mode() == "player" and not d.gone and now > (d.next or 0) and not h.less then d.next = now + 0.9 hop(h, h.pup, 0.5, 0.2) end
	end,
	over = function(h) return if h.data.gone then math.max(0, 1.7 - (os.clock() - h.data.gone)) else 0 end,
	plate = function(h, tw)
		local n = tw.left
		if n <= 1 then return { key = n, icon = "clock", text = h.two("Último turno!", "Last turn!"), num = "1", color = T.bad, hot = true, tone = 1.7 } end
		return { key = n, icon = "clock", text = if n == 2 then h.two("Já está saindo! Turnos:", "Almost gone! Turns:") else h.two("Vai embora em", "Leaves in"), num = tostring(n), color = if n == 2 then T.bad else T.accent, hot = n == 2, tone = 1 + (6 - n) * 0.12 }
	end,
}

-- ===== Fagulha Apaga-Luz =====
local NIGHT = rgb(9, 8, 22)
local LAMP = rgb(255, 214, 140)
local EYES = { fagulha = { x = -0.02, y = 0.07 } } :: { [string]: { x: number, y: number } }
-- O cenário escurece de verdade: as peças da arena mudam de cor e os braseiros apagam. Barras, botões e o aviso do golpe ficam como são.
-- As runas o próprio cenário repinta: continuam acesas, e é bom que se vejam
local function gather(h: H)
	local d = h.data
	local scene = workspace:FindFirstChild("ArenaScene")
	for _, x in if scene then scene:GetDescendants() else {} do
		if x:IsA("BasePart") then if x.Transparency < 1 and d.was[x] == nil then d.was[x] = x.Color end
		elseif x:IsA("PointLight") or x:IsA("BillboardGui") then d.fire[x] = true end
	end
end
local function dim(h: H, k: number)
	local d = h.data
	for x, c in d.was do if x.Parent then x.Color = c:Lerp(NIGHT, 0.86 * k) else d.was[x] = nil end end
	for x in d.fire do if x.Parent then x.Enabled = k < 0.5 else d.fire[x] = nil end end
end
-- um círculo de luz no chão, embaixo de cada pessoa e da carta dela
local function lights(h: H, k: number)
	local d, n = h.data, 0
	local ids = { h.eye() }
	if h.state then for _, o in h.state.others do table.insert(ids, o.userId) end end
	for _, id in ids do
		local r = h.rig(id)
		if not r or not r.root then continue end
		n += 1
		local at = V3(r.root.Position.X + 2.4, h.floor + 0.12, r.root.Position.Z)
		local e = d.pool[n]
		if not e then
			e = { a = disc(h, 7, 12, LAMP, 0.76, true), b = disc(h, 5.4, 10, LAMP:Lerp(WHITE, 0.2), 0.62, true), at = block(h, Vector3.one, at, WHITE, 1), li = Instance.new("PointLight") }
			e.li.Color = LAMP e.li.Range = 18 e.li.Brightness = 2.2 e.li.Parent = e.at
			d.pool[n] = e
		end
		e.a(at, k) e.b(at + V3(0, 0.05, 0), k)
		e.at.Position = at + V3(0, 6, 2)
		e.li.Enabled = k > 0.3
	end
	for i = n + 1, #d.pool do d.pool[i].a(AWAY, 0) d.pool[i].b(AWAY, 0) d.pool[i].li.Enabled = false end
end
-- lit = aceso. secs = quanto leva: acender é um estalo, apagar é devagar
local function setLight(h: H, lit: boolean, secs: number)
	local d = h.data
	d.lit = lit
	d.turn = (d.turn or 0) + 1
	gather(h)
	local my, from, to, last = d.turn, d.dark, if lit then 0 else 1, -1
	h.run(secs, function(a)
		local step = math.floor(a * 6 + 0.001) -- em seis degraus: são centenas de peças
		if d.turn ~= my or step == last then return end
		last = step
		d.dark = from + (to - from) * step / 6
		dim(h, d.dark) lights(h, d.dark)
	end)
end
L.escuro = {
	start = function(h, tw)
		local d, p = h.data, h.pup
		d.was, d.fire, d.pool, d.dark = {}, {}, {}, 0
		-- os olhos: só eles aparecem no escuro
		local bb = Instance.new("BillboardGui")
		bb.Name = "TwistEyes" bb.Size = UDim2.fromScale(p.size, p.size) bb.LightInfluence = 0 bb.Brightness = 1.6 bb.MaxDistance = 400
		local host = block(h, Vector3.one * 0.2, p.part.Position, WHITE, 1)
		bb.Adornee = host bb.Parent = host
		d.eyes, d.host, d.lids = bb, host, {}
		local at = EYES[h.poster_of.species] or { x = 0, y = 0 }
		for i, x in { -0.1, 0.1 } do
			local out = UI.frame(bb, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.13, 0.13), Position = UDim2.fromScale(0.5 + at.x + x, 0.5 + at.y), BackgroundColor3 = rgb(255, 176, 48), BackgroundTransparency = 0.55 })
			UI.frame(out, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.62, 0.62), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = rgb(255, 240, 150) })
			d.lids[i] = out
		end
		-- a luz some depois da cortina, na frente da pessoa
		if tw.lit then d.lit = true else h.after(0.3, function() if not d.lit then Sfx.play("close", 0.02, 1, 0.6) setLight(h, false, 0.8) end end) end
	end,
	refresh = function(h) if h.data.dark > 0.9 then lights(h, 1) end end, -- alguém entrou ou mudou de lugar
	event = function(h, ev)
		if ev.type ~= "twist" then return false end
		if ev.what == "lit" then
			setLight(h, true, 0.18)
			h.flash(rgb(255, 226, 170), 0.4)
			local at = h.worldPos(h.eye()) - V3(0, 4, 0)
			Fx.ring(at, LAMP, 26) Fx.burst(at, LAMP, 20, 14, { up = true, life = 0.9 })
			Sfx.play("perfect", 0, 0.9, 0.8) Sfx.play("open", 0.02, 1, 0.8)
			if h.pup.an then h.pup.an:play("hurt") end
			h.popup(headOf(h, h.pup), h.two("Meus olhos!", "My eyes!"), T.accent)
		elseif ev.what == "dark" then
			setLight(h, false, 1.1)
			Sfx.play("close", 0.02, 1.2, 0.55) cry(h, 0.8, 0.7)
		end
		return true
	end,
	step = function(h)
		local d, p = h.data, h.pup
		-- o vulto: no "já!" o corpo clareia e volta a aparecer, senão o aviso sumia no escuro
		local seen = if p.an and p.an.flashing then 1 else 1 - 0.9 * d.dark
		if p.bb and d.seen ~= seen then d.seen = seen p.bb.Brightness = seen end
		d.eyes.Enabled = d.dark > 0.4 and seen < 0.9 and p.bb ~= nil and p.bb.Enabled ~= false
		if not d.eyes.Enabled then return end
		d.host.Position = p.part.Position + V3(0, p.size * p.k * 0.28 + p.lift, 0) + facing() * 0.6
		local tall = if (os.clock() % 3.4) < 0.14 then 0.03 else 0.13 -- pisca
		for _, o in d.lids do o.Size = UDim2.fromScale(0.13, tall) end
	end,
	over = function(h) if h.data.dark > 0 or not h.data.lit then setLight(h, true, 0.6) end return 0 end, -- o fim da luta é de luz acesa
	plate = function(h, tw)
		if tw.lit then return { key = 1, icon = "sun", text = h.two("ACESO! Seu dano", "LIT! Your damage"), num = times(h.num.lit), color = T.accent, tone = 1.5 } end
		return { key = 0, icon = "moon", text = h.two("Escuro. Parry acende. Seu dano", "Dark. Parry lights it. Your damage"), num = times(h.num.dark), color = rgb(150, 140, 230), tone = 0.6 }
	end,
}

-- ===== Pluma de Chumbo =====
local LEAD = rgb(92, 96, 122)
-- rachadura em pixel na barra de Postura, saindo do ponto em que ela parou
local CRACK = { { 0, 0.5 }, { 1, 0.2 }, { 2, 0.5 }, { 3, 0.8 }, { 4, 0.5 }, { 5, 0.2 }, { -1, 0.8 }, { -2, 0.5 }, { -3, 0.2 }, { -4, 0.5 }, { 6, 0.5 }, { -5, 0.8 } }
local function land(h: H)
	local p, d = h.pup, h.data
	if not d.up then return end
	d.up = false
	p.lift = 0 put(h, p)
	d.shadow(AWAY, 0)
end
L.chumbo = {
	start = function(h)
		local p, d = h.pup, h.data
		dye(p.an, LEAD, 0.62)
		d.shadow = disc(h, 1, 8, rgb(8, 6, 16), 0.45)
		-- chega caindo
		h.data.late = 0.6
		p.lift = 17 put(h, p)
		h.after(0.35, function()
			Sfx.play("close", 0.02, 1.2, 0.5)
			h.run(0.42, function(a) p.lift = 17 * (1 - a * a) put(h, p) end, function()
				Sfx.play("break_", 0.02, 1.2, 0.55) Sfx.play("rumble", 0.02, 0.9, 0.7)
				h.shake(2.4) h.punch(3)
				local foot = V3(p.part.Position.X, h.floor + 0.4, p.part.Position.Z)
				Fx.dust(foot, -1, 14) Fx.dust(foot, 1, 14) Fx.ring(foot, rgb(214, 200, 178), 13)
				h.run(0.35, function(a) p.wide = 1 + 0.3 * (1 - a) put(h, p) end)
			end)
		end)
	end,
	event = function(h, ev)
		if ev.type ~= "twist" then return false end
		local d = h.data
		d.cracked, d.amount = os.clock() + 2.4, ev.amount
		h.popup(headOf(h, h.pup), h.two("POSTURA -", "POSTURE -") .. ev.amount, T.break_, true)
		Sfx.play("break_", 0.02, 0.9, 1.5) Sfx.play("hit", 0.02, 0.8, 1.7)
		Fx.burst(h.center(), rgb(170, 176, 204), 18, 12)
		local bar = h.els.postE and h.els.postE.frame
		if bar then
			local s = h.state
			local at = if s then math.clamp((s.enemy.posture - ev.amount) / s.enemy.maxPosture, 0.08, 0.92) else 0.5
			local list = {}
			for _, c in CRACK do
				for z, w in { 6, 3 } do table.insert(list, h.own(UI.frame(bar, { Name = "Racha", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(w, w), Position = UDim2.new(at, c[1] * 4, c[2], 0), BackgroundColor3 = if z == 1 then T.ink else WHITE, ZIndex = 6 + z }))) end
			end
			h.after(2.4, function()
				for _, f in list do UI.tween(f, 0.4, { BackgroundTransparency = 1 }) end
				h.after(0.5, function() for _, f in list do f:Destroy() end end)
			end)
		end
		h.redraw()
		h.after(2.5, h.redraw)
		return true
	end,
	step = function(h)
		-- sobe devagar, a sombra cresce em cima da carta; no "já!" despenca
		local p, d = h.pup, h.data
		local df = h.defense()
		local hit = df and df.hits and df.hits[1]
		if not hit then land(h) return end
		local ms = (os.clock() - df.start) * 1000
		local go = hit.ImpactMs - Pattern.GO_MS
		if ms < hit.CueMs or ms > hit.ImpactMs + 260 then land(h) return end
		if not d.up then d.up, d.boom = true, false Sfx.play("rumble", 0.02, 0.5, 0.6) end
		local a = math.clamp((ms - hit.CueMs) / (go - hit.CueMs), 0, 1)
		local fall = math.clamp((ms - go) / Pattern.GO_MS, 0, 1)
		p.lift = 1.3 * (1 - (1 - a) ^ 2) * (1 - fall * fall)
		put(h, p)
		local home = h.view["home_" .. h.eye()] or p.part.Position - V3(5, 0, 0)
		if ms < hit.ImpactMs then d.shadow(V3(home.X + 0.8, h.floor + 0.14, home.Z + 0.6), 0.8 + 3.4 * a + 0.8 * fall)
		elseif not d.boom then
			d.boom = true
			h.shake(2) Sfx.play("break_", 0.02, 0.8, 0.6)
			Fx.dust(V3(home.X + 2, h.floor + 0.4, home.Z), -1, 12) Fx.dust(V3(home.X + 2, h.floor + 0.4, home.Z), 1, 12)
			d.shadow(AWAY, 0)
		end
	end,
	over = function(h) land(h) return 0 end,
	plate = function(h, tw)
		local d = h.data
		local part = pct(tw.crack or h.num.crack)
		if os.clock() < (d.cracked or 0) then return { key = "r" .. d.cracked, icon = "weight", text = h.two("RACHOU! Postura", "CRACKED! Posture"), num = "-" .. d.amount, color = T.break_, tone = 1.6 } end
		return { key = part, icon = "weight", text = h.two("Um golpe só. Parry racha", "Just one hit. Parry cracks"), num = part, color = rgb(176, 182, 210) }
	end,
}

-- ===== Geodo Espelhado =====
local function mirror(h: H, el: string, now: boolean?)
	local d, p = h.data, h.pup
	local col = elColor(el)
	d.el = el
	dye(p.an, col, 0.46)
	for i, q in d.ring do q.Color = if i % 3 == 0 then col:Lerp(WHITE, 0.6) else col end
	d.li.Color = col
	h.view.aura_enemy = { at = os.clock() + 0.6, color = col, part = p.part, size = 8, lift = p.size * 0.1 }
	if now then return end
	-- o lampejo: uma faixa clara atravessa o corpo
	Sfx.play("perfect", 0.02, 0.9, 1.25) Sfx.play("reveal", 0.02, 0.7, 1.6)
	Fx.ring(h.center(), col, 13) Fx.ring(h.center(), WHITE, 9)
	d.gleam.Enabled = true
	d.shine = (d.shine or 0) + 1
	local my = d.shine
	h.run(0.42, function(a)
		if d.shine ~= my then return end
		for i, f in d.bars do f.Position = UDim2.fromScale(-0.1 + a * 1.2 - (i - 1) * 0.16, 0.5) f.BackgroundTransparency = (if h.calm then 0.7 else 0.35) + 0.6 * math.abs(a - 0.5) * (if h.calm then 0.5 else 1) end
	end, function() if d.shine == my then d.gleam.Enabled = false end end)
	h.popup(headOf(h, p), h.two("Virou ", "Now ") .. Text.get(el) .. "!", col:Lerp(WHITE, 0.25), true)
end
L.espelho = {
	start = function(h, tw)
		local d, p = h.data, h.pup
		d.ring, d.bars = {}, {}
		for i = 1, 18 do d.ring[i] = block(h, V3(0.5, 0.5, 0.5), AWAY, WHITE, 0, true) end
		d.li = h.own(Instance.new("PointLight"))
		d.li.Range = 16 d.li.Brightness = 2 d.li.Parent = p.part
		local bb = Instance.new("BillboardGui")
		bb.Name = "TwistGleam" bb.Size = UDim2.fromScale(p.size * 0.86, p.size * 0.86) bb.LightInfluence = 0 bb.Brightness = 1.3 bb.MaxDistance = 400 bb.ClipsDescendants = true bb.Enabled = false
		local host = block(h, Vector3.one * 0.2, p.part.Position, WHITE, 1)
		bb.Adornee = host bb.Parent = host
		d.gleam, d.host = bb, host
		for i, w in { 0.13, 0.05 } do d.bars[i] = UI.frame(bb, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(w, 1.5), Rotation = 18, BackgroundColor3 = WHITE, BackgroundTransparency = 0.4 }) end
		mirror(h, tw.element, true)
	end,
	refresh = function(h, tw) if tw.element ~= h.data.el and os.clock() > (h.data.wait or 0) then mirror(h, tw.element) end end,
	event = function(h, ev)
		if ev.type ~= "twist" then return false end
		h.data.wait = os.clock() + 0.3 -- muda quando o golpe chega, não antes
		h.after(0.28, function() if ev.element ~= h.data.el then mirror(h, ev.element) end end)
		return true
	end,
	step = function(h)
		-- anel deitado nos pés, girando devagar: de pé em volta do corpo ficaria igual ao aviso do golpe
		local d, p = h.data, h.pup
		local t = if h.less then 0 else os.clock() * 0.35
		local c = p.part.Position
		for i, q in d.ring do
			local a = t + i / #d.ring * math.pi * 2
			local at = V3(c.X + math.cos(a) * p.size * 0.72, h.floor + 0.8, c.Z + math.sin(a) * p.size * 0.5)
			q.Position = at q.CFrame = CFrame.new(at)
		end
		d.host.Position = c + V3(0, p.size * 0.28, 0) + facing() * 1.2
	end,
	over = function(h) h.data.gleam.Enabled = false for _, q in h.data.ring do UI.tween(q, 0.5, { Transparency = 1 }) end return 0 end,
	plate = function(h, tw)
		local weak = h.state and h.state.enemy.weak
		return { key = tw.element, icon = tw.element, text = h.two("Agora é ", "Now ") .. Text.get(tw.element) .. (if weak then h.two(". Fraco contra", ". Weak to") else ""), badge = weak, after = if weak then Text.get(weak) else nil, color = elColor(tw.element), tone = 1.4 }
	end,
}

-- ===== Você?: a sua cara, os seus golpes =====
local SHADE = rgb(120, 70, 200)
local VIOLET = rgb(206, 160, 255)
local ACT = {
	basic = { icon = "attack", pt = "Ataque", en = "Attack" }, tech = { icon = "cards", pt = "Técnica", en = "Technique" }, flask = { icon = "flask", pt = "Frasco", en = "Flask" },
	aim = { icon = "aim", pt = "Mira", en = "Aim" }, overdrive = { icon = "overdrive", pt = "Overdrive", en = "Overdrive" },
} :: { [string]: any }
local function faceOf(h: H): any return h.appearance((h.tw and h.tw.face) or h.eye()) end
L.voce = {
	spec = function(h) return { kind = "trainer", appearance = faceOf(h) } end,
	start = function(h, tw)
		local d, v = h.data, h.view
		local part = v.enemyPart
		-- troca a criatura pelo boneco da pessoa, no mesmo lugar
		local old = part:FindFirstChildOfClass("BillboardGui")
		if old then old:Destroy() end
		local size = 6.4
		v.enemyHome = V3(v.enemyHome.X, h.floor + size * 0.22, v.enemyHome.Z)
		part.Position = v.enemyHome
		local bb, an = Animator.billboard(part, h.spec(), size, size * 0.28, true)
		bb.MaxDistance = math.huge
		bb.Parent = part
		v.enemyAn, v.enemySize, v.enemyBox = an, size, { up = 1, hit = 0.42, hurt = 0.42 }
		h.pup = pupOf(part, an, size)
		d.face = tw.face
		dye(an, SHADE, 0.16) -- quase igual: um tom de sombra
		an:play("appear")
		an:warm({ "idle", "windup", "attack", "hurt" }, true)
		local q = Instance.new("BillboardGui")
		q.Name = "TwistAsk" q.Size = UDim2.fromScale(2.4, 2.4) q.LightInfluence = 0 q.MaxDistance = 400 q.StudsOffset = V3(2.6, size * 0.72, 0) q.Adornee = part q.Parent = part
		UI.label(q, "?", { Size = UDim2.fromScale(1, 1), TextScaled = true, Font = T.fontPixel, TextXAlignment = MID, TextColor3 = VIOLET, TextStrokeTransparency = 0, TextStrokeColor3 = T.ink, Own = true })
		d.ask = q
		local g, f = tag(h, part, 104, 30)
		g.StudsOffset = V3(5.4, size * 0.34, 1.5) g.Enabled = false
		d.say, d.slot = g, UI.frame(f, { Size = UDim2.fromScale(0.2, 1), Position = UDim2.fromScale(0.05, 0), BackgroundTransparency = 1, ZIndex = 3 })
		d.word = UI.label(f, "", { Size = UDim2.fromScale(0.68, 0.56), Position = UDim2.fromScale(0.28, 0.22), TextScaled = true, Font = T.fontBold, TextColor3 = VIOLET:Lerp(WHITE, 0.4), ZIndex = 3, Own = true })
	end,
	refresh = function(h, tw)
		local d, an = h.data, h.pup.an
		if tw.face ~= d.face and an and an.pals then -- em grupo, imita quem agiu por último
			d.face = tw.face
			an.spec.appearance = faceOf(h)
			dye(an, SHADE, 0.16)
			Fx.burst(h.center(), VIOLET, 12, 8) Sfx.play("reveal", 0.02, 0.5, 0.7)
		end
	end,
	event = function(h, ev)
		if ev.type ~= "twist" then return false end
		local d, p = h.data, h.pup
		if ev.what == "copy" then
			local c = ACT[ev.copy] or ACT.basic
			d.slot:ClearAllChildren()
			local s = math.floor(d.say.Size.Y.Offset * 0.7)
			Icons.put(d.slot, c.icon, s, UDim2.new(0, 0, 0.5, -s // 2), 4)
			d.word.Text = h.two(c.pt, c.en) .. "!"
			d.say.Enabled = true
			d.hide = os.clock() + 1.5
			Sfx.play("reveal", 0.02, 0.8, 0.7) cry(h, 0.8, 0.7)
		elseif ev.what == "heal" then
			h.popup(headOf(h, p), "+" .. ev.amount, T.good, true)
			Fx.burst(p.part.Position, T.good, 16, 9, { up = true, life = 0.9 }) Sfx.play("good", 0.02, 0.7)
			if p.an then p.an:play("cast") end
		end
		return true
	end,
	step = function(h)
		local d = h.data
		local df = h.defense()
		local hit = df and df.hits and df.hits[1]
		-- a forma do primeiro golpe vai aparecer: a placa sai da frente dela
		if d.say.Enabled and (os.clock() > (d.hide or 0) or (hit and (os.clock() - df.start) * 1000 > hit.CueMs - 60)) then d.say.Enabled = false end
		d.ask.Enabled = not d.say.Enabled and not df and h.mode() ~= "result"
		d.ask.StudsOffset = V3(2.6, h.pup.size * 0.72 + (if h.less then 0 else math.sin(os.clock() * 2.2) * 0.22), 0)
	end,
	over = function(h) h.data.say.Enabled = false h.data.ask.Enabled = false return 0 end,
	plate = function(h, tw)
		local c = tw.copy and ACT[tw.copy]
		if not c then return { key = "?", icon = "mask", text = h.two("Vai repetir o que você fizer", "It will repeat your move"), num = "?", color = rgb(190, 140, 255) } end
		return { key = tw.copy, icon = "mask", text = h.two("Vai repetir:", "Will repeat:"), badge = c.icon, after = h.two(c.pt, c.en), color = rgb(190, 140, 255), tone = 0.8 }
	end,
}
-- o retrato do cartaz usa as mesmas cores da luta
function A.dress(h: H, an: any)
	if h.id == "chumbo" then dye(an, LEAD, 0.62) elseif h.id == "voce" then dye(an, SHADE, 0.16) end
end

-- ===== as três lutas dos passos da Jornada (Configs/Steps.Fights): aqui não há cartaz, e quem ajuda ou atrapalha está em cena =====
-- Os lugares contam do meio da arena. A câmera deixa livre a faixa entre a mensagem do turno e os botões: num celular ela é estreita,
-- e por isso quem assiste fica nas pontas, em cima de alguma coisa.
local function spot(h: H, x: number, y: number, z: number): Vector3 local c = h.view.center return V3(c.X + x, h.floor + y, c.Z + z) end
-- peça do cenário que pode vir virada
local function slab(h: H, size: Vector3, cf: CFrame, color: Color3, neon: boolean?): any
	local p = block(h, size, cf.Position, color, 0, neon)
	if not neon then p.Material = Enum.Material.Plaster end
	p.CFrame = cf
	return p
end
-- gente ou criatura que não luta: foot = onde pisa
local function guest(h: H, spec: any, foot: Vector3, size: number, mirror: boolean): any
	local part = block(h, Vector3.one, foot + V3(0, size * 0.22, 0), WHITE, 1)
	local bb, an = Animator.billboard(part, spec, size, size * 0.28, mirror)
	bb.MaxDistance = math.huge
	bb.Parent = part
	return pupOf(part, an, size)
end
-- só o tremor e a altura. O tamanho fica: o Selo encolhe o desenho por conta própria
local function nudge(p: any) if p.bb and p.bb.Parent then p.bb.StudsOffset = V3(p.ox, p.size * p.k * 0.28 + p.lift, 0) end end
-- ponto do mundo na régua da interface
local function onGui(h: H, at: Vector3): (number, number)
	local sc = h.gui:FindFirstChildOfClass("UIScale")
	local k = if sc then sc.Scale else 1
	local p = workspace.CurrentCamera:WorldToViewportPoint(at)
	return p.X / k, p.Y / k
end
-- coisa jogada de um lado ao outro. Vai na interface: no celular a placa do turno fica bem no caminho, e no mundo o voo sumia atrás dela
local function fly(h: H, icon: string, size: number, from: Vector3, to: () -> Vector3, secs: number, arc: number, steam: boolean, done: () -> ())
	local function piece(props: any): any
		local f = UI.frame(h.gui, props)
		f.Name = "TwistFly" f.AnchorPoint = Vector2.new(0.5, 0.5)
		return h.own(f)
	end
	local x0, y0 = onGui(h, from)
	local f = piece({ Size = UDim2.fromOffset(size, size), Position = UDim2.fromOffset(x0, y0), BackgroundTransparency = 1, ZIndex = 34 })
	if A.Icons[icon] then Pixel.render(A.Icons[icon], A.Pal, f) else Icons.put(f, icon, size, UDim2.new(), 35) end
	local puff = 0
	h.run(secs, function(a)
		local x1, y1 = onGui(h, to())
		local x, y = x0 + (x1 - x0) * a, y0 + (y1 - y0) * a - math.sin(a * math.pi) * arc
		f.Position = UDim2.fromOffset(x, y)
		f.Rotation = if h.less then math.sin(a * 6) * 14 else a * 360
		if steam and a * 8 > puff then
			puff += if h.less then 3 else 1
			local s = 6 + puff % 3 * 2
			local w = piece({ Size = UDim2.fromOffset(s, s), Position = UDim2.fromOffset(x, y - size * 0.4), BackgroundColor3 = WHITE, BackgroundTransparency = 0.25, ZIndex = 33 })
			UI.tween(w, 0.45, { Position = UDim2.fromOffset(x - 6, y - size * 0.4 - 18), BackgroundTransparency = 1 })
			h.after(0.5, function() w:Destroy() end)
		end
	end, function() f:Destroy() done() end)
end
-- Fala de quem assiste, em balão ao lado dele, no lugar da mensagem do turno enquanto dura (como os avisos grandes). Espera a vez da pessoa
-- e a frase da regra ser lida; sai da frente no golpe
local function speak(h: H, who: any, text: string, wait: number, tone: number)
	h.data.line = { who = who, text = text, at = os.clock() + wait, tone = tone }
end
local function rest(who: any) if who.an and who.an.pose == "talk" then who.an:play("idle") end end
local function hush(h: H)
	local b = h.data.bub
	if not b then return end
	h.data.bub = nil
	b.f:Destroy()
	rest(b.who)
	if h.els.banner and not h.calling() then h.els.banner.Visible, h.els.hint.Visible = true, true end
end
local function talkStep(h: H)
	local d, now = h.data, os.clock()
	local free = h.mode() == "player" and not h.defense() and not h.calling()
	local b, w = d.bub, d.line
	if b and (not free or now > b.over) then hush(h) b = nil end
	if not b and w and free and now > w.at then
		d.line = nil
		-- o balão abre para o lado que tem mais tela: quem está à esquerda fala para a direita
		local right = onGui(h, headOf(h, w.who)) < onGui(h, h.center())
		local f = h.own(UI.panel(h.els.root, { Name = "TwistBubble", AnchorPoint = Vector2.new(if right then 0 else 1, 0), ZIndex = 7 }))
		UI.tint(f, T.accent)
		local box = TextService:GetTextSize(w.text, 15 * UI.textK(f), T.fontBold, Vector2.new(196, 1000))
		f.Size = UDim2.fromOffset(math.ceil(box.X) + 24, math.ceil(box.Y) + 14)
		UI.frame(f, { Name = "Tail", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(9, 9), Position = UDim2.new(if right then 0 else 1, if right then -2 else 2, 0.5, 0), Rotation = 45, BackgroundColor3 = T.accent, ZIndex = 6 })
		local l = UI.label(f, w.text, { Size = UDim2.new(1, -18, 1, 0), Position = UDim2.fromOffset(10, 0), Font = T.fontBold, TextSize = 15, ZIndex = 8 })
		local n = utf8.len(w.text) or #w.text
		b = { f = f, l = l, who = w.who, right = right, t0 = now, over = now + 1.9 + n * 0.055, n = n, tone = w.tone, beat = 0 }
		d.bub = b
		if b.who.an then b.who.an:play("talk") end
		local pop = UI.new("UIScale", f, { Scale = 0.5 })
		UI.tween(pop, 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	if not b then return end
	if h.els.banner then h.els.banner.Visible, h.els.hint.Visible = false, false end
	local seen = math.floor((now - b.t0) * 34)
	b.l.MaxVisibleGraphemes = if seen >= b.n then -1 else seen
	if seen < b.n then
		if seen // 5 > b.beat then b.beat = seen // 5 Sfx.play("talk", 0.12, 0.7, b.tone) end
	elseif not b.shut then b.shut = true rest(b.who) end
	local x, y = onGui(h, headOf(h, b.who, -b.who.size * 0.25))
	local lid = 6 + (h.els.topH or 70) + (h.els.tw or 0) + 4 -- embaixo da vida e da plaquinha
	b.f.Position = UDim2.fromOffset(if b.right then x + 34 else math.max(b.f.Size.X.Offset + 8, x - 30), math.max(lid, y - b.f.Size.Y.Offset / 2))
end
-- a queda da última: a câmera fica mais um instante na arena, para se ver quem ajudou comemorar. O fim comum espera, como na cena do Selo
local function lastFall(h: H, secs: number): boolean
	local v = h.view
	if (v.sealUntil or 0) > os.clock() then return false end -- foi para dentro da carta
	v.sealUntil = os.clock() + secs
	local p = h.pup
	Sfx.play("good")
	h.after(0.18, function() if p.an then p.an:setBase("down") if p.an.pose ~= "hurt" then p.an:play("down") end end end)
	h.after(0.95, function()
		Fx.burst(p.part.Position + V3(0, 0.4, 0), elColor(if h.state then h.state.enemy.element else "Fire"), 22, 9, { up = true, life = 1 })
		if p.bb then p.bb.Enabled = false end
	end)
	return true
end
local function lookOf(id: string): any local a = table.clone(Road.Meets[id].app) a.prop = a.prop or "none" return a end -- sem adereço, a arte põe uma besta na mão
if not Gen.poses.toss then
	-- pega impulso para trás e joga com o corpo todo
	Gen.poses.toss = { fps = 13, loop = false, hold = nil, from = nil, frames = 9, keys = {
		{ v = "crouch", e = "angry", h = 0.95, w = 1.03, r = -5 }, { v = "crouch", e = "angry", h = 0.9, w = 1.06, x = -0.8, r = -10 }, { v = "crouch", e = "angry", p = 2, h = 0.89, w = 1.06, x = -1, r = -13 },
		{ v = "crouch", e = "angry", h = 0.88, w = 1.07, x = -1.2, r = -15 }, { v = "crouch", e = "angry", p = 2, h = 0.9, w = 1.06, x = -1, r = -13 },
		{ v = "talk", e = "angry", h = 1.08, w = 0.95, x = 1.4, r = 13 }, { v = "talk", e = "angry", p = 2, h = 1.02, x = 1.2, r = 10 }, { v = "talk", e = "happy", x = 0.6, r = 5 }, { v = "talk", e = "happy" },
	} } :: any
	-- pendurado pelas mãos
	Gen.poses.dangle = { fps = 13, loop = true, hold = nil, from = nil, frames = 8, keys = {
		{ v = "cheer", e = "scared", h = 1.05, w = 0.96, r = -10 }, { v = "cheer", e = "scared", p = 2, h = 1.06, w = 0.96, r = -7 }, { v = "cheer", e = "scared", h = 1.07, w = 0.95 }, { v = "cheer", e = "scared", p = 2, h = 1.06, w = 0.96, r = 7 },
		{ v = "cheer", e = "scared", h = 1.05, w = 0.96, r = 10 }, { v = "cheer", e = "scared", p = 2, h = 1.06, w = 0.96, r = 7 }, { v = "cheer", e = "scared", h = 1.07, w = 0.95 }, { v = "cheer", e = "scared", p = 2, h = 1.06, w = 0.96, r = -7 },
	} } :: any
end

-- ===== Socorro: Dona Cida em cima do muro, de chaleira na mão =====
local TEA = rgb(176, 104, 48)
local BRICK = rgb(128, 104, 108)
local CIDA = 5.8
-- as peças do muro, contadas do meio dele: { x, y, z, largura, altura, fundura, tom, virada }
local WALL: { { number } } = {
	{ 0, 1.85, 0, 7.6, 3.7, 2.2, 0 }, { 0.1, 3.62, 0, 7.9, 0.36, 2.5, 0.12 }, { -3.7, 3, -0.1, 2, 6, 2, -0.08 }, { -3.9, 6.2, -0.1, 1.2, 0.9, 1.7, 0.04 }, { 4.8, 1.3, 0.2, 2.4, 2.6, 2, -0.12 },
	{ 0.2, 2.5, 1.12, 7.2, 0.16, 0.1, -0.3 }, { 0.2, 1.2, 1.12, 7.2, 0.16, 0.1, -0.3 }, { -1.2, 1.85, 1.12, 0.16, 1.2, 0.1, -0.3 }, { 1.7, 3, 1.12, 0.16, 0.9, 0.1, -0.3 }, { 6.9, 0.45, 1.1, 1.7, 0.9, 1.3, 0.05, 0.5 },
}
local function layCida(h: H)
	local d = h.data
	local x = if h.state and #h.state.others > 0 then -14.3 else -10 -- em grupo, ela vai para o vão entre os dois da frente
	if d.x == x then return end
	d.x = x
	for i, w in WALL do d.wall[i].CFrame = CFrame.new(spot(h, x + w[1], w[2], -9.4 + w[3])) * CFrame.Angles(0, w[8] or 0, if w[8] then 0.12 else 0) end
	d.cida.part.Position = spot(h, x + 0.4, 3.8 + CIDA * 0.22, -9.2)
end
local function wet(h: H, on: boolean)
	local d = h.data
	if d.wet == on or on and h.mode() == "result" then return end -- a xícara que ainda voava não molha quem já caiu
	d.wet = on
	d.drops.Enabled = on
end
L.cha = {
	start = function(h, tw)
		local d, p = h.data, h.pup
		d.wall = {}
		for i, w in WALL do d.wall[i] = slab(h, V3(w[4], w[5], w[6]), CFrame.new(AWAY), if w[7] >= 0 then BRICK:Lerp(WHITE, w[7]) else BRICK:Lerp(T.ink, -w[7])) end
		d.wall[2].CanQuery = true -- a sombra dela cai em cima do muro
		d.cida = guest(h, { kind = "trainer", appearance = lookOf("cida") }, AWAY, CIDA, false)
		layCida(h)
		-- a chaleira na mão, soltando fumaça
		d.host = block(h, Vector3.one * 0.2, AWAY, WHITE, 1)
		local bb = Instance.new("BillboardGui")
		bb.Name = "TwistKettle" bb.Size = UDim2.fromScale(2.3, 4.6) bb.LightInfluence = 0 bb.MaxDistance = 400 bb.Adornee = d.host bb.Parent = d.host
		d.kettle = UI.frame(bb, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(1, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 2 })
		Pixel.render(A.Icons.kettle, A.Pal, d.kettle)
		d.steam = {}
		for i = 1, 3 do d.steam[i] = UI.frame(bb, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.14, 0.07), Position = UDim2.fromScale(0.9, 0.3 - i * 0.06), BackgroundColor3 = WHITE, BackgroundTransparency = 0.4 }) end
		-- molhada: as gotinhas no corpo e o sinal de golpe fraco ao lado
		local g = Instance.new("BillboardGui")
		g.Name = "TwistDrops" g.Size = UDim2.fromScale(p.size * 0.9, p.size * 0.9) g.LightInfluence = 0 g.MaxDistance = 400 g.StudsOffset = V3(0, p.size * 0.28, 0.6) g.Enabled = false g.Adornee = p.part g.Parent = p.part
		d.drops, d.drop = h.own(g), {}
		for i = 1, 5 do
			local o = UI.frame(g, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.045, 0.075), Position = UDim2.fromScale(0.26 + i * 0.09, 0.4 + i % 2 * 0.2), BackgroundColor3 = TEA })
			UI.frame(o, { Size = UDim2.fromScale(0.45, 0.4), BackgroundColor3 = rgb(255, 214, 150) })
			d.drop[i] = o
		end
		local t, f = tag(h, p.part, 74, 34)
		t.StudsOffset = V3(p.size * 0.5 + 2.2, p.size * 0.12, 0.8) t.Enabled = false
		UI.tint(f, TEA)
		UI.label(f, h.two("GOLPE FRACO", "WEAK HIT"), { Size = UDim2.fromScale(0.92, 0.36), Position = UDim2.fromScale(0.04, 0.08), TextScaled = true, Font = T.fontBold, TextXAlignment = MID, ZIndex = 2, Own = true })
		UI.label(f, "-" .. pct(1 - h.num.weak), { Size = UDim2.fromScale(0.92, 0.5), Position = UDim2.fromScale(0.04, 0.46), TextScaled = true, Font = T.fontBold, TextXAlignment = MID, TextColor3 = T.good, ZIndex = 2, Own = true })
		d.weak = t
		if tw.weak then wet(h, true) end -- quem chegou no meio
		h.after(0.8, function()
			d.cheer = os.clock() + 1
			hop(h, d.cida, 0.9, 0.3) cry(h, 0.9, 0.4)
			speak(h, d.cida, h.two("Eu ajudo daqui!", "I'll help from here!"), 1.6, 0.85)
		end)
	end,
	refresh = function(h, tw)
		layCida(h)
		if not tw.weak then wet(h, false) elseif not h.data.cup then wet(h, true) end
	end,
	event = function(h, ev)
		if ev.type ~= "twist" then return false end
		local d, p, c = h.data, h.pup, h.data.cida
		if ev.what == "tea" then
			-- gira a chaleira, joga, e só então molha
			local cup = {}
			d.cup, d.busy = cup, os.clock() + 0.75
			h.after(3, function() if d.cup == cup then d.cup = nil end end) -- nunca fica esperando uma xícara que não chegou
			-- o grito do último açúcar ainda está na tela: o letreiro espera ele acabar
			h.after(math.max(0, (d.shout or 0) - 0.7 - os.clock()), function() h.callout(Text.pick(Steps.ById.socorro.say.tea[1]), T.accent, 0.8) end)
			if c.an then c.an:setBase("idle") c.an:play("toss") end
			Sfx.play("open", 0.02, 0.8, 1.2) h.after(0.2, function() Sfx.play("open", 0.02, 0.8, 1.5) end)
			h.run(0.4, function(a) d.kettle.Rotation = if h.less then 0 else -360 * a end)
			h.after(0.4, function()
				Sfx.play("dodge", 0.02, 1.2, 0.8)
				d.kettle.Rotation = 50
				h.after(0.35, function() d.kettle.Rotation = 0 end)
				fly(h, "tea", 34, headOf(h, c), h.center, 0.52, 34, true, function()
					d.cup = nil
					if h.mode() == "result" then return end
					local at = h.center()
					wet(h, h.tw.weak == true)
					Sfx.play("hit", 0.02, 1.2, 1.5) Sfx.play("close", 0.02, 1.4, 1.9) -- a batida e o chiado
					Fx.burst(at, TEA, 24, 12) Fx.burst(at + V3(0, 1, 0), WHITE, 12, 9, { up = true, life = 0.9 }) Fx.ring(at, rgb(255, 200, 130), 9)
					h.shake(0.7)
					if p.an then p.an:flash(0.08) p.an:play("hurt") end
					cry(h, 1.35, 1.1)
					h.run(0.6, function(a) p.ox = if h.less then 0 else math.sin(a * 70) * 0.2 * (1 - a) nudge(p) end)
					if (ev.amount or 0) > 0 then h.popup(headOf(h, p), h.two("POSTURA -", "POSTURE -") .. ev.amount, T.break_, true)
					else h.popup(headOf(h, p), h.two("Quente!", "Hot!"), T.break_, true) end
				end)
			end)
		elseif ev.what == "sugar" then
			-- os Parries de uma defesa chegam juntos: um cubinho por vez, cada um num tom acima
			local now = os.clock()
			local late = math.max(0, (d.queue or 0) - now)
			d.queue = now + late + 0.17
			d.combo = if late > 0 then (d.combo or 0) + 1 else 0
			local tone = 1.1 + math.min(d.combo, 6) * 0.13
			d.cheer = now + late + 1.1
			if now > (d.shout or 0) then
				d.shout = now + 1.6
				h.popup(headOf(h, c, 0.3), Text.pick(Steps.ById.socorro.say.sugar[1]), T.accent, true)
				Sfx.play("cry", 0.02, 1.2, 0.8)
			end
			h.after(late, function()
				hop(h, c, 0.7, 0.16)
				fly(h, "sugar", 22, headOf(h, c, -1), h.center, 0.26, 14, false, function()
					local at = h.center()
					Fx.burst(at, rgb(255, 244, 236), 14, 11) Fx.burst(at, rgb(255, 190, 214), 7, 8)
					Sfx.play("perfect", 0, 0.7, tone) Sfx.play("hit", 0.05, 0.6, 1.8)
					if p.an and h.mode() ~= "result" then p.an:play("hurt") end
					h.popup(headOf(h, p, 0.2), tostring(ev.amount), T.accent, true)
				end)
			end)
		end
		return true
	end,
	step = function(h)
		local d, c, now = h.data, h.data.cida, os.clock()
		-- ela vive a luta junto: encolhe no golpe, pula a cada Parry
		local df = h.defense()
		local n = 0
		for _, r in df and df.resolved or {} do if r == "Parry" then n += 1 end end
		if n > (d.parries or 0) then d.cheer = now + 0.7 hop(h, c, 1.1, 0.3) end
		d.parries = n
		d.weak.Enabled = d.wet == true and not df -- no golpe, só o aviso
		if h.mode() ~= "result" and now > (d.busy or 0) then
			local you = h.state and h.state.you
			local base = if now < (d.cheer or 0) then "victory" elseif df or you and you.hp / you.maxHp < 0.3 then "fear" else "idle"
			if c.an and c.an.base ~= base then c.an:setBase(base) c.an:play(base) end
		end
		d.host.Position = c.part.Position + V3(2, CIDA * 0.1 + c.lift, 0.5)
		talkStep(h)
		if h.less then return end
		for i, o in d.steam do
			local a = (now * 0.7 + i / 3) % 1
			o.Position = UDim2.fromScale(0.92 + math.sin(now * 3 + i * 2) * 0.05, 0.36 - a * 0.3) o.BackgroundTransparency = 0.25 + a * 0.7
		end
		if d.wet then for i, o in d.drop do o.Position = UDim2.fromScale(0.26 + i * 0.09, 0.28 + (now * 0.45 + i * 0.37) % 1 * 0.5) end end
	end,
	over = function(h, r)
		local d, c = h.data, h.data.cida
		hush(h)
		wet(h, false)
		local pose = if r.win then "victory" else "sad"
		if c.an then c.an:setBase(pose) c.an:play(pose) end
		if r.win and lastFall(h, 1.25) then
			h.run(0.9, function(a) d.kettle.Rotation = if h.less then 0 else -720 * a end)
			for i = 0, 2 do h.after(0.15 + i * 0.3, function() Fx.burst(headOf(h, c, 0.5), ({ T.accent, TEA, WHITE })[i + 1], 12, 10, { life = 0.9 }) Sfx.play("reveal", 0.02, 0.5, 1 + i * 0.25) end) end
		end
		return 0
	end,
	plate = function(h, tw)
		if tw.next then
			return { key = tw.next .. tostring(tw.weak), icon = "tea", text = if tw.weak then h.two("Golpe fraco! Mais chá em", "Weak hit! More tea in") else h.two("Chá da Dona Cida em", "Old Cida's tea in"), num = tostring(tw.next), color = if tw.weak then T.good else rgb(240, 170, 100), hot = tw.next == 1, tone = 1.3 }
		end
		if tw.weak then return { key = "w", icon = "tea", text = h.two("Golpe fraco!", "Weak hit!"), num = "-" .. pct(1 - h.num.weak), color = T.good, tone = 1.3 } end
		return { key = "s", icon = "sugar", text = h.two("O chá acabou. Parry leva açúcar", "Tea's gone. Parries get sugar"), num = "+" .. h.num.sugar, color = rgb(255, 206, 222), tone = 0.9 }
	end,
}

-- ===== Árvore Velha: três em fila, e o Nilo dando palpite do galho =====
local BARK, LEAF, GLOW = rgb(116, 82, 68), rgb(70, 126, 84), rgb(92, 226, 208) -- as cores dela no mapa (Server/Map/Landmarks)
local NILO, PERCH = 5, V3(23.4, 5.1, -11)
local QUEUE = { V3(5.8, 0, -5.8), V3(0.9, 0, -8) } -- quem é a próxima, e quem vem depois dela
local SMALL = 0.74
local function tree(h: H)
	local function at(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, roll: number?, neon: boolean?): any
		return slab(h, V3(sx, sy, sz), CFrame.new(spot(h, x, y, z)) * CFrame.Angles(0, 0, roll or 0), c, neon)
	end
	at(32.6, 5, -18, 13, 12, 9, BARK) at(33.2, 15, -18.4, 11, 9, 8, BARK:Lerp(WHITE, 0.06)) -- só um pedaço cabe na tela: ela é enorme
	for _, q in { { 28, 5.6, 7 }, { 31, 7.4, 5 }, { 34, 5, 8 } } do at(q[1], q[2], -13.4, 0.5, q[3], 0.3, BARK:Lerp(T.ink, 0.35)) end
	at(26.2, 0.2, -14.4, 7, 2.4, 3, BARK:Lerp(T.ink, 0.12), 0.26) at(31, 0, -12.8, 5, 2.2, 3.4, BARK:Lerp(WHITE, 0.04), -0.1)
	local limb = at(24, 4.52, -11.4, 9.8, 1.15, 1.5, BARK:Lerp(WHITE, 0.08), 0.05) -- o galho dele
	limb.CanQuery = true
	local twig = at(18.7, 4, -11.4, 2.4, 0.6, 0.8, BARK:Lerp(WHITE, 0.12), -0.35)
	h.data.limb = { limb, twig, at(17.8, 4.4, -11.5, 2.4, 1.5, 1.8, LEAF) }
	at(27.6, 13.2, -13, 15, 2.6, 5, LEAF:Lerp(T.ink, 0.16)) at(23.4, 11.9, -12.4, 6, 1.4, 4, LEAF:Lerp(WHITE, 0.07))
	at(26.8, 2, -13, 2, 0.5, 1.6, GLOW, 0, true) at(29.4, 3.8, -13, 1.6, 0.45, 1.4, GLOW, 0, true)
end
-- a sombra de quem vai cair, no lugar da que caiu
local function shadeAt(h: H, k: number) h.data.shadow(V3(h.view.enemyHome.X, h.floor + 0.14, h.view.enemyHome.Z), k) end
-- anda até o lugar dela na fila. slot 1 = a próxima
local function queueUp(h: H, p: any, slot: number, secs: number)
	local to = spot(h, QUEUE[slot].X, p.size * p.k * 0.22, QUEUE[slot].Z)
	if secs == 0 then p.part.Position = to return end
	local from = p.part.Position
	h.run(secs, function(a) p.part.Position = from:Lerp(to, a) p.lift = math.abs(math.sin(a * math.pi * 2)) * 0.7 put(h, p) end)
end
local function perch(n: any) if n.an then n.an:setBase("sit") n.an:play("sit") end end
-- comemora demais, escorrega, fica pendurado e sobe de volta
local function slip(h: H)
	local n = h.data.nilo
	h.data.slip = true
	h.popup(headOf(h, n, 0.2), h.two("Opa!", "Whoa!"), T.bad, true)
	Sfx.play("dodge", 0.02, 1, 0.55) Sfx.play("cry", 0.02, 1.1, 1.25)
	Fx.burst(n.part.Position, LEAF:Lerp(WHITE, 0.2), 10, 8)
	if n.an then n.an:setBase("dangle") n.an:play("dangle") end
	h.run(0.2, function(a) n.lift = -NILO * 0.82 * a * a put(h, n) end, function() Sfx.play("hit", 0.02, 0.7, 1.4) h.shake(0.4) end)
	h.after(1.05, function()
		h.run(0.28, function(a) n.lift = -NILO * 0.82 * (1 - a) + math.sin(a * math.pi) * 0.8 put(h, n) end, function()
			h.data.slip = false
			n.lift = 0 put(h, n)
			if h.mode() ~= "result" then perch(n) end
			Sfx.play("step", 0.05, 2, 1.2)
		end)
	end)
end
local function bravo(h: H, big: boolean?)
	local n = h.data.nilo
	if h.data.slip then return end
	hop(h, n, if big then 1.3 else 0.9, 0.3)
	if n.an then n.an:play("wave") end
	Sfx.play("cry", 0.03, 0.9, 1.5)
	Fx.burst(headOf(h, n, 0.4), T.accent, 10, 8, { life = 0.7 })
end
L.fila = {
	start = function(h, tw)
		local d = h.data
		d.at, d.wait = tw.at, {}
		tree(h)
		d.nilo = guest(h, { kind = "trainer", appearance = lookOf("nilo") }, spot(h, PERCH.X, PERCH.Y, PERCH.Z), NILO, true)
		perch(d.nilo)
		d.shadow = disc(h, 1, 8, rgb(8, 6, 16), 0.45)
		for i = tw.at + 1, #tw.line do
			local size = Cards.Species[tw.line[i]].size * 0.9 * 2.5 -- a mesma conta de quem entra (CombatService.buildEnemy e seatEnemy)
			local p = guest(h, { kind = "creature", species = tw.line[i] }, AWAY, size, true)
			p.k = SMALL put(h, p)
			queueUp(h, p, i - tw.at, 0)
			d.wait[i] = p
		end
		speak(h, d.nilo, Text.pick(Steps.ById.arvore.say.foe[tw.at]), 3.4, 1.15) -- depois de a frase da regra ser lida
	end,
	refresh = function(h, _, s)
		-- com quatro na luta, a lista do grupo desce até o Nilo: o galho fica mais baixo
		if #s.others > 2 and not h.data.low then
			h.data.low = true
			for _, x in h.data.limb do x.CFrame += V3(0, -2.2, 0) end
			h.data.nilo.part.Position += V3(0, -2.2, 0)
		end
		-- entre uma e outra o estado ainda traz a que caiu: ela continua no chão
		if h.data.falling and h.pup.an then h.pup.an:setBase("down") end
	end,
	event = function(h, ev)
		local d, say = h.data, Steps.ById.arvore.say
		if ev.type == "twist" then
			if ev.what ~= "foe" then return true end
			d.at = ev.at
			-- na última ele ainda está se segurando quando a vez começa
			if ev.at > 1 then speak(h, d.nilo, Text.pick(say.foe[ev.at]), if ev.left == 1 then 2.3 else 1.4, 1.15) end
			return true
		elseif ev.type == "foeDown" then
			local p, left = h.pup, #h.tw.line - d.at + 1
			d.falling = true
			hush(h)
			h.after(0.14, function() -- o golpe que a derrubou chega primeiro
				Sfx.play("good", 0, 0.7)
				if h.pup == p and p.an then p.an:setBase("down") p.an:play("down") end
				h.callout(Text.pick(say.left[left] or say.left[1]), T.accent, 0.9)
			end)
			h.after(0.44, function()
				if h.pup ~= p then return end
				Fx.burst(p.part.Position + V3(0, 0.4, 0), elColor("Earth"), 20, 9, { up = true, life = 0.8 })
				if p.bb then p.bb.Enabled = false end
			end)
			-- a próxima se abaixa para o pulo, e o chão já escurece onde ela vai cair
			local n = d.wait[d.at]
			if n then h.after(0.2, function() h.run(0.38, function(a) if d.wait[d.at] ~= n then return end n.wide = 1 + 0.2 * a n.ox = if h.less then 0 else math.sin(a * 40) * 0.08 put(h, n) shadeAt(h, 0.6 + a) end) end) end
			h.after(0.1, function() bravo(h) end)
			if left == 1 then h.after(0.62, function() slip(h) end) end
			return true
		elseif ev.type == "nextFoe" then
			local old = d.wait[d.at]
			local from = if old then old.part.Position else spot(h, QUEUE[1].X, 1, QUEUE[1].Z)
			d.falling = false
			h.seat(ev.enemy)
			A.adopt(h)
			h.poster_of.species = ev.enemy.species
			if old then d.wait[d.at] = nil old.part:Destroy() end
			for i, w in d.wait do queueUp(h, w, math.clamp(i - d.at, 1, 2), 0.5) end -- a fila anda
			local p, home = h.pup, h.view.enemyHome
			p.k = SMALL put(h, p)
			p.part.Position = from
			if p.an then p.an:play("cast") end
			cry(h, 0.8, 1.1) Sfx.play("dodge", 0.02, 0.9, 0.7)
			Fx.dust(from - V3(0, 0.6, 0), -1, 7)
			h.run(0.42, function(a)
				p.k = SMALL + (1 - SMALL) * a
				p.lift = math.sin(a * math.pi) * 3.4
				p.part.Position = from:Lerp(home, a) put(h, p)
				shadeAt(h, 1.6 + a * 1.2)
			end, function()
				p.k, p.lift = 1, 0 put(h, p)
				Sfx.play("break_", 0.02, 1, 0.6) Sfx.play("rumble", 0.02, 0.6, 0.8)
				h.shake(1.7) h.punch(2)
				local foot = V3(home.X, h.floor + 0.4, home.Z)
				Fx.dust(foot, -1, 13) Fx.dust(foot, 1, 13) Fx.ring(foot, rgb(214, 200, 178), 12)
				h.run(0.26, function(a) p.wide = 1 + 0.26 * (1 - a) put(h, p) shadeAt(h, 2.8 * (1 - a)) end)
			end)
			return true
		end
		return false
	end,
	step = function(h)
		talkStep(h)
		-- quem espera não fica parada: espia a luta por cima
		local d, now = h.data, os.clock()
		if now < (d.peek or 0) or h.mode() == "result" then return end
		d.peek = now + 1.9
		d.who = (d.who or 1) % 3 + 1
		local w = d.wait[d.who]
		if w and w.an and not d.falling then w.an:play("look") if not h.less then hop(h, w, 0.5, 0.24) end end
	end,
	over = function(h, r)
		local d, n = h.data, h.data.nilo
		d.line = nil
		hush(h)
		d.shadow(AWAY, 0)
		if r.win and lastFall(h, 1.5) then
			h.after(0.12, function() bravo(h, true) end)
			h.after(0.6, function() if n.an then n.an:setBase("victory") n.an:play("victory") end h.popup(headOf(h, n, 0.4), h.two("Eu sabia!", "I knew it!"), T.accent, true) end)
		elseif not r.win then for _, w in d.wait do if w.an then w.an:setBase("victory") w.an:play("victory") end end end
		return 0
	end,
	plate = function(h, tw)
		return { key = tw.at, color = if tw.left == 1 then T.accent else rgb(232, 176, 120), hot = tw.left == 1, tone = 0.9 + tw.at * 0.2, custom = function(p)
			local d = h.data
			local shade = rgb(40, 34, 58)
			if not d.face then
				p.icon.Visible = false
				d.face = {}
				for i, sp in tw.line do
					local f = UI.frame(p.f, { Name = "Cara", Size = UDim2.fromOffset(22, 22), Position = UDim2.fromOffset(7 + (i - 1) * 27, 2), BackgroundColor3 = shade, ZIndex = 5 })
					d.face[i] = { f = f, sp = sp, pic = UI.frame(f, { Size = UDim2.fromOffset(20, 20), Position = UDim2.fromOffset(1, 1), BackgroundTransparency = 1, ZIndex = 6 }) }
					UI.px(f, T.edge, 1, 9)
				end
			end
			for i, e in d.face do
				local look = if i < tw.at then "out" elseif i == tw.at then "on" else "wait"
				if e.look == look then continue end
				e.look = look
				e.pic:ClearAllChildren()
				local spec: any = { kind = "creature", species = e.sp }
				local pal = Gen.palette(spec)
				if look ~= "on" then for k, c in pal do pal[k] = c:Lerp(shade, if look == "out" then 0.7 else 0.36) end end
				Pixel.render(Gen.grid(spec, "stand", if look == "out" then "blink" else "open", 1), pal, e.pic)
				UI.tint(e.f, if look == "on" then T.accent else T.edge)
				e.f.BackgroundColor3 = if look == "on" then rgb(96, 70, 40) else shade
				if look == "out" then for _, r in { 45, -45 } do UI.frame(e.f, { Name = "Risco", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(25, 3), Position = UDim2.fromScale(0.5, 0.5), Rotation = r, BackgroundColor3 = T.bad, ZIndex = 8 }) end end
			end
			local x = 7 + #tw.line * 27 + 4
			local text = if tw.left == 1 then Text.pick(Steps.ById.arvore.say.left[1]) else h.two("Faltam " .. tw.left, tw.left .. " left")
			local w = math.ceil(TextService:GetTextSize(text, 12 * UI.textK(p.f), T.fontBold, Vector2.new(1000, 100)).X) + 4
			p.text.Text, p.text.Size, p.text.Position = text, UDim2.new(0, w, 1, 0), UDim2.fromOffset(x, 0)
			return x + w + 8
		end }
	end,
}

-- ===== Zunido do catavento: tudo nele tem pressa =====
local CLOTH = { rgb(92, 190, 200), rgb(246, 200, 92), rgb(170, 120, 214), rgb(232, 104, 96) } -- os panos dos cataventos do mapa
local BREEZE = rgb(190, 246, 230)
local HUB = V3(23.6, 7.2, -12)
-- o catavento, travado pelo ninho; solto, gira
local function turnVane(h: H, rot: number)
	local hub = CFrame.new(spot(h, HUB.X, HUB.Y, HUB.Z)) * CFrame.Angles(0, -0.2, 0)
	for j, b in h.data.blade do b.CFrame = hub * CFrame.Angles(0, 0, rot + (j - 1) * math.pi / 2) * CFrame.new(2.1, 0.45, 0) end
end
local function nestAt(h: H, off: Vector3)
	for _, e in h.data.nest do e.p.CFrame = CFrame.new(spot(h, HUB.X, HUB.Y + 0.7, HUB.Z + 0.6) + e.at + off) * CFrame.Angles(0, 0, e.r) end
end
L.pressa = {
	start = function(h)
		local d, p = h.data, h.pup
		slab(h, V3(0.8, HUB.Y + 1.4, 0.8), CFrame.new(spot(h, HUB.X, HUB.Y / 2 - 0.7, HUB.Z - 0.7)), rgb(110, 78, 62))
		for j = 0, 2 do slab(h, V3(1.7, 1.2, 1.4), CFrame.new(spot(h, HUB.X - 1.4 + j * 1.4, -0.6, HUB.Z + 0.2 - j % 2)) * CFrame.Angles(0, j, 0), rgb(112, 118, 148):Lerp(T.ink, 0.1 * j)) end
		slab(h, V3(1.1, 1.1, 0.8), CFrame.new(spot(h, HUB.X, HUB.Y, HUB.Z + 0.1)), rgb(240, 190, 90))
		d.blade = {}
		for j = 1, 4 do d.blade[j] = slab(h, V3(3.4, 1.4, 0.26), CFrame.new(AWAY), CLOTH[j]) end
		-- o ninho em cima do eixo, com caixa de correio: ele é vizinho
		d.nest = {}
		local function straw(x: number, y: number, z: number, size: Vector3, c: Color3, r: number) table.insert(d.nest, { p = slab(h, size, CFrame.new(AWAY), c), at = V3(x, y, z), r = r }) end
		local hay = rgb(142, 104, 66)
		straw(0, 0, 0, V3(3, 0.7, 1.7), hay, 0.03) straw(-1.3, 0.45, 0, V3(0.7, 0.8, 1.5), hay:Lerp(WHITE, 0.12), 0.3) straw(1.3, 0.45, 0, V3(0.7, 0.8, 1.5), hay:Lerp(WHITE, 0.12), -0.3)
		straw(0.1, 0.55, 0, V3(2.2, 0.3, 1.8), hay:Lerp(WHITE, 0.24), -0.06)
		straw(-2, 0.7, 0.5, V3(0.8, 0.7, 0.6), rgb(214, 74, 70), 0) straw(-1.6, 1.2, 0.7, V3(0.12, 0.6, 0.12), rgb(250, 230, 160), 0)
		d.rot = 0.35
		turnVane(h, d.rot) nestAt(h, Vector3.zero)
		-- risquinhos de vento, atrás dele
		local bb = Instance.new("BillboardGui")
		bb.Name = "TwistWind" bb.Size = UDim2.fromScale(p.size * 1.7, p.size) bb.LightInfluence = 0 bb.MaxDistance = 400 bb.StudsOffset = V3(p.size * 0.3, p.size * 0.28, -0.5) bb.Adornee = p.part bb.Parent = p.part
		d.wind, d.gust = h.own(bb), {}
		for i = 1, 6 do d.gust[i] = UI.frame(bb, { AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromScale(0.2, 0.034), Position = UDim2.fromScale(0.62 + i % 3 * 0.1, 0.1 + i * 0.13), BackgroundColor3 = if i % 2 == 0 then WHITE else BREEZE, BackgroundTransparency = 0.35 }) end
	end,
	event = function(h, ev)
		if ev.type ~= "twist" then return false end
		if ev.what ~= "rush" then return true end
		-- vrum: sobe de tom e acaba antes do primeiro aviso, que manda no som dali em diante
		local d, p = h.data, h.pup
		d.fast = os.clock() + 0.36
		for i = 0, 4 do h.after(i * 0.07, function() Sfx.play("open", 0, 0.55 + i * 0.1, 0.6 + i * 0.26) if i % 2 == 0 then cry(h, 0.7 + i * 0.2, 0.45) end end) end
		if h.less then return true end
		Fx.dust(p.part.Position - V3(-1, 1, 0), 1, 8)
		h.run(0.34, function(a) p.ox = math.sin(a * 60) * 0.14 * (1 - a) + math.sin(a * math.pi) * 0.7 nudge(p) end, function() p.ox = 0 nudge(p) end)
		return true
	end,
	step = function(h)
		local d, p, now = h.data, h.pup, os.clock()
		if d.free then return end
		local on = h.mode() ~= "result" and not (h.state and h.state.enemy.broken)
		d.wind.Enabled = on and p.bb ~= nil and p.bb.Enabled ~= false
		if h.less then return end
		-- não sabe ficar parado: treme e, de vez em quando, quase sai. No golpe fica firme, para o aviso se ler
		if now > (d.fast or 0) then
			if on and not h.defense() then
				local dart = math.max(0, math.sin(now * 2.6) - 0.86) * 5
				p.ox = math.sin(now * 43) * 0.07 - dart * math.sin(now * 19) * 0.5
				p.lift = math.abs(math.sin(now * 9)) * 0.16
				nudge(p)
			elseif p.ox ~= 0 or p.lift ~= 0 then p.ox, p.lift = 0, 0 nudge(p) end
		end
		if d.wind.Enabled then
			local v = if now < (d.fast or 0) then 3.4 else 1.5
			for i, f in d.gust do
				local a = (now * v + i * 0.31) % 1
				f.Position = UDim2.fromScale(0.5 + a * 0.36, 0.1 + i * 0.13) f.Size = UDim2.fromScale(0.08 + 0.24 * math.sin(a * math.pi), 0.034) f.BackgroundTransparency = 0.2 + a * 0.7
			end
		end
		-- o catavento força contra o ninho e não consegue
		if now > (d.tug or 0) then d.tug = now + 0.06 turnVane(h, d.rot + math.sin(now * 5) * 0.05) end
		h.plate.icon.Rotation = math.sin(now * 10) * 14
	end,
	over = function(h, r)
		local d, p = h.data, h.pup
		d.wind.Enabled = false
		p.ox, p.lift = 0, 0 nudge(p)
		if not r.win or not lastFall(h, 1.8) then return 0 end
		d.free = true
		-- o ninho desce e o vento volta: o catavento gira cada vez mais
		h.after(0.35, function()
			Sfx.play("hit", 0.02, 0.8, 1.3)
			h.run(0.45, function(a) nestAt(h, V3(-3.4 * a, math.sin(a * math.pi) * 1.4 - (HUB.Y + 0.4) * a * a, 1.4 * a)) end, function() Sfx.play("step", 0.02, 3, 0.8) Fx.dust(spot(h, HUB.X - 3.4, 0.4, HUB.Z + 2), -1, 7) end)
			for i = 0, 5 do h.after(0.1 + i * 0.17, function() Sfx.play("open", 0, 0.6, 0.7 + i * 0.16) end) end
			Fx.burst(spot(h, HUB.X, HUB.Y, HUB.Z + 1), BREEZE, 16, 14, { life = 0.9 })
			h.run(12, function(a) local t = a * 12 turnVane(h, d.rot + (if h.less then 1.2 else 7) * t * t / (t + 1.2)) end)
		end)
		return 0
	end,
	plate = function(h) return { key = "p", icon = "clock", text = h.two("Com pressa! O golpe dói", "In a hurry! Hits hurt"), num = "-" .. pct(1 - h.num.hurt), color = rgb(150, 236, 214) } end,
}

-- ===== O baú no eixo: a luta é comum, só o banco dela está em cena. Devolve o que fazer quando ela cai: abrir =====
local SEAT = 20.6
function A.chest(h: H): () -> ()
	local wood, gold = rgb(126, 82, 52), rgb(246, 200, 92)
	local function at(x: number, y: number, z: number, size: Vector3, c: Color3): any return slab(h, size, CFrame.new(spot(h, SEAT + x, y, -4.6 + z)), c) end
	at(0, 1.1, 0, V3(4.8, 2.2, 3), wood)
	for _, x in { -1.7, 1.7 } do at(x, 1.1, 0, V3(0.5, 2.24, 3.1), gold) end
	local lid, lock = at(0, 2.65, 0, V3(5, 0.95, 3.2), wood:Lerp(WHITE, 0.14)), at(0, 2.1, 1.6, V3(0.8, 1, 0.24), gold)
	local glow = block(h, V3(4.2, 0.2, 2.4), AWAY, rgb(255, 226, 130), 0, true)
	return function()
		glow.CFrame = CFrame.new(spot(h, SEAT, 2.3, -4.6))
		lid.CFrame = CFrame.new(spot(h, SEAT, 3.5, -6)) * CFrame.Angles(math.rad(-62), 0, 0)
		lock.CFrame = CFrame.new(AWAY)
		Sfx.play("open", 0.02, 1, 0.7) Sfx.play("good", 0, 0.6, 1.2)
		local up = spot(h, SEAT, 2.9, -4)
		Fx.burst(up, T.accent, 24, 12, { up = true, life = 1.1 }) Fx.ring(up, T.accent, 11)
	end
end
-- ===== Duelo (Liga do Vale e Provas do Bento): quem manda o time fica em cena, apresenta, fala e reage; os bichos esperam em fila =====
local LINE = { V3(6, 0, -6.2), V3(1.4, 0, -8.4), V3(-3.2, 0, -9.6), V3(-7.6, 0, -10.2), V3(-12, 0, -10.6) }
local function lineUp(h: H, p: any, slot: number, secs: number)
	local at = LINE[math.clamp(slot, 1, #LINE)]
	local to = spot(h, at.X, p.size * p.k * 0.22, at.Z)
	if secs == 0 then p.part.Position = to return end
	local from = p.part.Position
	h.run(secs, function(a) p.part.Position = from:Lerp(to, a) p.lift = math.abs(math.sin(a * math.pi * 2)) * 0.7 put(h, p) end)
end
-- quem é o dono do time desta luta, e o que ele fala
local function duelist(id: string): (any, any)
	local trial = Trials.ById[id]
	if trial then return { app = Trials.App, name = { pt = "Seu Bento", en = "Old Bento" }, trade = trial.name }, { intro = trial.tip } end
	local f = League.Fights[id]
	return League.person(f.npc), f
end
-- a apresentação: os dois nomes entram pelos lados e o VS bate no meio. Passa sozinha e não segura a luta
local function versus(h: H, who: any, golden: boolean)
	local band = h.own(UI.frame(h.gui, { Name = "Versus", Size = UDim2.new(1, 0, 0, 86), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.4), BackgroundColor3 = T.ink, BackgroundTransparency = 0.12, ZIndex = 30, ClipsDescendants = true }))
	UI.frame(band, { Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = if golden then T.accent else T.bad, ZIndex = 31 })
	UI.frame(band, { Size = UDim2.new(1, 0, 0, 3), Position = UDim2.new(0, 0, 1, -3), BackgroundColor3 = if golden then T.accent else T.bad, ZIndex = 31 })
	local function side(right: boolean, name: string, sub: string, spec: any)
		local f = UI.frame(band, { Name = if right then "Foe" else "Me", Size = UDim2.new(0.5, -34, 1, 0), Position = UDim2.fromScale(if right then 1 else -0.5, 0), BackgroundTransparency = 1, ZIndex = 32 })
		local face = UI.frame(f, { Size = UDim2.fromOffset(70, 70), AnchorPoint = Vector2.new(if right then 0 else 1, 0.5), Position = UDim2.new(if right then 0 else 1, 0, 0.5, 0), BackgroundTransparency = 1, ZIndex = 33 })
		Animator.new(face, spec, right):track()
		local x = Enum.TextXAlignment
		UI.label(f, name, { Size = UDim2.new(1, -80, 0, 26), Position = UDim2.new(0, if right then 76 else 4, 0.5, -24), Font = T.fontPixel, TextSize = 18, TextXAlignment = if right then x.Left else x.Right, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 33 })
		UI.label(f, sub, { Size = UDim2.new(1, -80, 0, 18), Position = UDim2.new(0, if right then 76 else 4, 0.5, 6), TextSize = 12, TextColor3 = T.dim, TextXAlignment = if right then x.Left else x.Right, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 33 })
		UI.tween(f, 0.32, { Position = UDim2.new(if right then 0.5 else 0, if right then 34 else 0, 0, 0) }, Enum.EasingStyle.Back)
	end
	side(false, h.two("Você", "You"), if golden then Text.pick(League.Golden.badge) else h.two("desafiante", "challenger"), { kind = "trainer", appearance = h.appearance(h.me) })
	side(true, Text.pick(who.name), Text.pick(who.trade), { kind = "trainer", appearance = who.app })
	local vs = UI.label(band, "VS", { Size = UDim2.fromOffset(70, 40), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Font = T.fontPixel, TextSize = 32, TextColor3 = T.accent, TextXAlignment = MID, TextStrokeTransparency = 0, ZIndex = 34, Visible = false })
	Sfx.play("open", 0.02, 1, 0.7)
	h.after(0.34, function()
		vs.Visible = true
		local pop = UI.new("UIScale", vs, { Scale = 2.2 })
		UI.tween(pop, 0.16, { Scale = 1 })
		Sfx.play("hit", 0.02, 1, 0.6)
		h.shake(0.8)
	end)
	h.after(1.7, function()
		for _, c in band:GetChildren() do if c.Name == "Me" then UI.tween(c, 0.2, { Position = UDim2.fromScale(-0.5, 0) }) elseif c.Name == "Foe" then UI.tween(c, 0.2, { Position = UDim2.fromScale(1, 0) }) end end
		vs.Visible = false
		UI.tween(band, 0.25, { Size = UDim2.new(1, 0, 0, 0) }).Completed:Once(function() band:Destroy() end)
	end)
end
L.duelo = {
	start = function(h, tw)
		local d = h.data
		d.at, d.wait = tw.at, {}
		local who, say = duelist(h.id)
		d.who, d.say = who, say
		local trial = Trials.ById[h.id] ~= nil
		d.rival = guest(h, { kind = "trainer", appearance = who.app }, spot(h, 12.4, 0, -4.4), 5.6, true)
		for i = tw.at + 1, #tw.line do
			local size = Cards.Species[tw.line[i]].size * 0.9 * 2.5 -- a mesma conta de quem entra
			local p = guest(h, { kind = "creature", species = tw.line[i] }, AWAY, size, true)
			p.k = SMALL put(h, p)
			lineUp(h, p, i - tw.at, 0)
			d.wait[i] = p
		end
		if not trial then
			versus(h, who, tw.golden == true)
			Music.set("boss", h.poster_of.species) -- música de gente grande, não de bicho do mato
		end
		speak(h, d.rival, Text.pick(if tw.golden then League.Golden.intro else say.intro), if trial then 1.6 else 2.2, 0.9)
	end,
	event = function(h, ev)
		local d = h.data
		if ev.type == "twist" then
			if ev.what ~= "foe" then return true end
			d.at = ev.at
			if ev.mania then h.callout(h.two("Nova mania: ", "New quirk: ") .. Text.pick(ev.mania), T.accent, 1.3) Sfx.play("reveal", 0.02, 0.8, 0.7) end
			if ev.at > 1 and d.say.next then
				local names = d.say.names -- o Caio vai lembrando o próprio nome
				speak(h, d.rival, Text.pick(if names then names[math.min(ev.at - 1, #names)] else d.say.next), 0.5, 0.95)
			end
			return true
		elseif ev.type == "foeDown" then
			local p, left = h.pup, #h.tw.line - d.at
			d.falling = true
			hush(h)
			h.after(0.14, function()
				Sfx.play("good", 0, 0.7)
				if h.pup == p and p.an then p.an:setBase("down") p.an:play("down") end
				if d.say.names then h.callout(Text.pick(d.say.names[math.min(d.at, #d.say.names)]), T.accent, 1)
				else h.callout(if left == 1 then h.two("Só falta um!", "One to go!") else h.two("Faltam " .. left, left .. " to go"), T.accent, 0.9) end
				if d.rival.an then d.rival.an:play("hurt") end
				hop(h, d.rival, 0.7, 0.26)
			end)
			h.after(0.5, function()
				if h.pup ~= p then return end
				Fx.burst(p.part.Position + V3(0, 0.4, 0), elColor(if h.state then h.state.enemy.element else "Fire"), 20, 9, { up = true, life = 0.8 })
				if p.bb then p.bb.Enabled = false end
			end)
			return true
		elseif ev.type == "nextFoe" then
			local old = d.wait[d.at]
			local from = if old then old.part.Position else spot(h, LINE[1].X, 1, LINE[1].Z)
			d.falling = false
			h.seat(ev.enemy)
			A.adopt(h)
			h.poster_of.species = ev.enemy.species
			if old then d.wait[d.at] = nil old.part:Destroy() end
			for i, w in d.wait do lineUp(h, w, i - d.at, 0.5) end
			if d.rival.an then d.rival.an:play("cast") end -- manda o próximo
			local p, home = h.pup, h.view.enemyHome
			p.k = SMALL put(h, p)
			p.part.Position = from
			cry(h, 0.9, 1.1) Sfx.play("dodge", 0.02, 0.9, 0.7)
			h.run(0.42, function(a)
				p.k = SMALL + (1 - SMALL) * a
				p.lift = math.sin(a * math.pi) * 3.4
				p.part.Position = from:Lerp(home, a) put(h, p)
			end, function()
				p.k, p.lift = 1, 0 put(h, p)
				Sfx.play("break_", 0.02, 0.8, 0.8)
				h.shake(1.1)
				local foot = V3(home.X, h.floor + 0.4, home.Z)
				Fx.dust(foot, -1, 10) Fx.dust(foot, 1, 10) Fx.ring(foot, rgb(214, 200, 178), 10)
			end)
			return true
		elseif ev.type == "damage" and ev.kind == "parry" and not d.parried and d.say.parry and not d.line then
			d.parried = true
			speak(h, d.rival, Text.pick(d.say.parry), 0.2, 1.05)
		end
		return false
	end,
	refresh = function(h) if h.data.falling and h.pup.an then h.pup.an:setBase("down") end end,
	step = function(h)
		talkStep(h)
		local d, now = h.data, os.clock()
		if now < (d.peek or 0) or h.mode() == "result" then return end
		d.peek = now + 2.3
		if d.rival.an and not d.bub and not h.less then hop(h, d.rival, 0.35, 0.24) end
	end,
	over = function(h, r)
		local d = h.data
		local n = d.rival
		d.line = nil
		hush(h)
		if n.an then local pose = if r.win then "sad" else "victory" n.an:setBase(pose) n.an:play(pose) end
		if r.win then
			h.popup(headOf(h, n, 0.4), h.two("Não...!", "No...!"), T.text, true)
			lastFall(h, 1.3)
		else
			h.popup(headOf(h, n, 0.4), h.two("Isso!", "Yes!"), T.accent, true)
			for _, w in d.wait do if w.an then w.an:setBase("victory") w.an:play("victory") end end
		end
		return 0
	end,
	plate = function(h, tw) return L.fila.plate(h, tw) end,
}
for id in League.Fights do L[id] = L.duelo end
for id in Trials.Fights do L[id] = L.duelo end

return A
