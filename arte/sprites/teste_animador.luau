-- lune run teste_animador.luau : roda os módulos do jogo (estudio/*) com um Roblox de mentira e confere o comportamento
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local fails, checks = 0, 0
local function ok(c: any, m: string) checks += 1 if not c then fails += 1 print("FALHA " .. m) end end

local steps = {}
local service = { RenderStepped = { Connect = function(_, f) table.insert(steps, f) return { Disconnect = function() end } end } }
local env: any = {
	Instance = roblox.Instance, UDim2 = roblox.UDim2, Color3 = roblox.Color3, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3, CFrame = roblox.CFrame, Enum = roblox.Enum,
	RaycastParams = { new = function() return {} end }, workspace = { CurrentCamera = nil }, game = { GetService = function() return service end },
}
local paths = { SpriteArt = "SpriteArt.luau", SpritePoses = "SpritePoses.luau", Pixel = "estudio/Pixel.luau", SpriteGen = "estudio/SpriteGen.luau", SpriteAnimator = "estudio/SpriteAnimator.luau" }
local loaded = {}
local function req(name: any): any
	if loaded[name] then return loaded[name] end
	local e = table.clone(env)
	e.script = { Parent = setmetatable({}, { __index = function(_, k) return k end }) }
	e.require = req
	loaded[name] = luau.load(fs.readFile(paths[name]), { debugName = name, environment = e })()
	return loaded[name]
end
local Gen, An, Pixel, Art = req("SpriteGen"), req("SpriteAnimator"), req("Pixel"), req("SpriteArt")

-- 1. custo: objetos por desenho
local worst, sum, n, worstId = 0, 0, 0, ""
for id in Art.Species do
	for _, e in { "open", "blink", "happy", "angry", "scared", "hurt", "tired", "dizzy", "say" } do for p = 1, 2 do
		local g = Art.creature(id, e, p)
		local w = #g[1]
		for y, r in g do ok(#r == w, id .. " linha " .. y .. " com largura errada") end
		ok(#g == w, id .. " nao e quadrado")
		local pal = Art.palette(id)
		for _, r in g do for ch in r:gmatch("[^%.]") do ok(pal[ch] ~= nil, id .. " cor sem paleta: " .. ch) end end
		local c = #Pixel.blocks(g) sum += c n += 1
		if c > worst then worst, worstId = c, id end
	end end
end
print(("cartas: media %d objetos por desenho, pior %d (%s)"):format(sum // n, worst, worstId))
local tw = 0
for _, v in { "stand", "walk1", "walk2", "aim", "fire", "guard", "cheer", "cast", "talk", "crouch", "kneel" } do tw = math.max(tw, #Pixel.blocks(Gen.grid({ kind = "trainer" }, v, "open", 1))) end
print("treinador: pior " .. tw .. " objetos por desenho")

-- 2. blocos cobrem exatamente os mesmos pixels da matriz
for id in Art.Species do
	local g = Art.creature(id, "open", 1)
	local seen = {}
	for _, b in Pixel.blocks(g) do for y = b.y, b.y + b.h - 1 do for x = b.x, b.x + b.w - 1 do
		local k = y * 100 + x
		ok(not seen[k], id .. " pixel pintado duas vezes") seen[k] = true
		ok(g[y]:sub(x, x) == b.ch, id .. " pixel trocado")
	end end end
	for y, r in g do for x = 1, #r do if r:sub(x, x) ~= "." then ok(seen[y * 100 + x], id .. " pixel faltando") end end end
end

-- 3. animador: toda pose, dos dois lados, para carta e Treinador
local function near(a: number, b: number): boolean return math.abs(a - b) < 1e-4 end
for _, spec in { { kind = "creature", species = "brasinha" }, { kind = "creature", species = "ventania", shiny = true }, { kind = "trainer", appearance = { body = 1, hair = 2, outfit = 3, skin = 4, hairColor = 5 } }, { kind = "trainer" } } do
	local holder = env.Instance.new("Frame")
	local a = An.new(holder, spec)
	for _, m in { false, true } do
		a:setMirror(m)
		for name, def in Gen.poses do
			a:reset()
			local called = 0
			a:play(name, function() called += 1 end)
			for _ = 1, def.frames + 2 do
				a:update(1 / def.fps + 1e-6)
				-- o pé (meio da base do palco) tem de ficar onde a pose manda
				local k = Gen.poses[a.pose].keys[a.frame]
				local s = a.current
				local r = math.rad(s.Rotation)
				local fx, fy = s.Position.X.Scale - math.sin(r) * s.Size.Y.Scale / 2, s.Position.Y.Scale + math.cos(r) * s.Size.Y.Scale / 2
				ok(near(fx, 0.5 + (k.x or 0) * (if m then -1 else 1) / 24) and fy <= 1 + (k.y or 0) / 24 + 1e-4, name .. " pe fora do lugar")
				local vis = 0
				for _, f in a.stage:GetChildren() do if f.Visible then vis += 1 end end
				ok(s.Visible and vis <= 2, name .. " com " .. vis .. " desenhos visiveis") -- o antigo segura a tela ate o novo ser pintado
				for _ = 1, 3 do steps[1](0) end
				vis = 0
				for _, f in a.stage:GetChildren() do if f.Visible then vis += 1 end end
				ok(vis == 1, name .. " com " .. vis .. " desenhos visiveis depois de 3 quadros")
			end
			if def.loop then ok(called == 0, name .. " laco chamou o fim") else ok(called == 1, name .. " chamou o fim " .. called .. " vezes") end
			if def.hold then ok(a.pose == name and a.frame >= (def.from or def.frames), name .. " nao segurou o fim") elseif not def.loop then ok(a.pose == "idle", name .. " nao voltou") end
		end
	end
	-- descanso trocado: golpe volta para o cansaço, "idle" vira cansaço, reset limpa
	a:reset() a:setBase("tired") ok(a.pose == "tired", "setBase nao aplicou")
	a:play("hurt") for _ = 1, 9 do a:update(1) end ok(a.pose == "tired", "hurt nao voltou para tired")
	a:play("idle") ok(a.pose == "tired", "idle ignorou a base") a:reset() ok(a.pose == "idle", "reset falhou")
	a:play("nao_existe") ok(a.pose == "idle", "pose inexistente quebrou")
	-- clarão acende e apaga
	a:flash(0.1) ok(a.flashing, "flash nao acendeu") a:update(0.2) ok(not a.flashing, "flash nao apagou")
	-- troca de visual como o HD2D faz
	a:destroy() a.cache = {} a:_show() ok(a.current and a.current.Visible, "nao redesenhou depois de destroy")
	-- memória: respirar por 60 s não pode criar desenho sem fim
	for _ = 1, 600 do a:update(0.1) end
	local c = 0 for _ in a.cache do c += 1 end
	ok(c <= 4, "respirar guardou " .. c .. " desenhos")
	a:trim() c = 0 for _ in a.cache do c += 1 end
	ok(c == 1 and a.current.Visible and #a.stage:GetChildren() == 1, "trim deixou " .. c .. " desenhos")
	a:play("attack") for _ = 1, 12 do a:update(0.05) end ok(a.pose == "idle" and a.current.Visible, "nao anima depois do trim")
end
print(("%d conferencias, %d falhas"):format(checks, fails))
if fails > 0 then process.exit(1) end
