--!strict
-- O desenho de cada uma das oito lutas do mural: o que se vê e se ouve quando a regra age. Lib/TwistView chama; as regras moram no servidor (Core/Twists).
-- Por id: spec(h) o boneco, se não for a criatura do cartaz · start(h, tw) · refresh(h, tw, s) a cada estado · event(h, ev) true = já desenhei ·
-- defer(h, ev) segundos a esperar · step(h, dt) por quadro · plate(h, tw) a plaquinha · over(h, r) acabou, devolve a duração do fim · stop(h)
-- h = o que a luta empresta (view, popup, callout, say, flash, shake, punch, hitstop, look...) e: h.data (desta luta), h.own(peça) some no fim,
-- h.after(seg, fn), h.run(seg, fn(0 a 1), fim), h.calm "Menos clarão", h.less "Menos efeitos"
local RS = game:GetService("ReplicatedStorage")
local Lib = script.Parent
local UI = require(Lib.UI)
local Sfx = require(Lib.Sfx)
local Fx = require(Lib.PixelFx)
local Animator = require(Lib.SpriteAnimator)
local Gen = require(Lib.SpriteGen)
local Icons = require(Lib.Icons)
local Cards = require(RS.Shared.Configs.Cards)
local Text = require(RS.Shared.Configs.Text)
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
return A
