--!strict
-- Desenha as criaturas do mapa como sprites. Interpola o movimento do servidor para ficar liso.
-- A Elite tem cor própria na luz, no anel e no nome; quem dorme ou bebe água mostra; a caçada dos outros nem aparece.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Fx = require(Lib.PixelFx)
local Animator = require(Lib.SpriteAnimator)
local Sense = require(Lib.WorldSense)
require(Lib.WorldPoses)
local Text = require(RS.Shared.Configs.Text)
local Cards = require(RS.Shared.Configs.Cards)
local Enemies = require(RS.Shared.Configs.Enemies)
local World = require(RS.Shared.Configs.World)
local Net = require(RS.Shared.NetClient)
local Data = require(script.Parent.DataController)
local W = {}
W.raise = {} :: { [BasePart]: number } -- quem está sentada em cima de alguma coisa (o baú do cata-vento): quanto o desenho sobe
type View = {
	part: Part, an: any, bb: BillboardGui, label: TextLabel, zzz: TextLabel?, tint: Color3, elite: any?, species: string, boss: boolean, light: PointLight?, ring: Part?,
	hidden: boolean, foreign: boolean, engaged: boolean, leaving: boolean, alert: boolean, asleep: boolean, drinking: boolean, mute: boolean?, size: number, tall: number, nextFx: number, tagFor: () -> string, conns: { RBXScriptConnection }, act: { till: number, push: Vector3 }?,
}
local views: { [BasePart]: View } = {}
local ALERT = Color3.fromRGB(255, 90, 90)
local NEAR_NAME, NEAR_FX = 60, 70 -- passos: nome, brilho em volta (a dica da Elite mora no botão Lutar)
local folder: Folder
local lp = Players.LocalPlayer
local FLAT = CFrame.Angles(0, 0, math.rad(90)) -- cilindro deitado no chão

local function myLevel(): number
	local me = Data.slot()
	return if me then me.trainer.level else 1
end

-- carta que falta na coleção: a placa avisa de longe. No começo quase tudo falta, então só vale com 4 espécies registradas
local FEW = 4
local lacking, count = {} :: { [string]: boolean }, 0
local function fresh(species: string): boolean return count >= FEW and lacking[species] == true end
local function album(): string
	local me = Data.slot()
	table.clear(lacking)
	count = 0
	if not me then return "" end
	for id in Cards.Species do if (me.album.captured[id] or 0) > 0 then count += 1 else lacking[id] = true end end
	return tostring(count)
end

local function attach(src: BasePart, born: boolean)
	if views[src] or not src.Parent or src:GetAttribute("Wanted") then return end -- Procurado: quem desenha é o WantedFolk
	local species = src:GetAttribute("Species")
	if type(species) ~= "string" or not Cards.Species[species] then return end
	local sp = Cards.Species[species]
	local view = Instance.new("Part")
	view.Name = "CreatureView"
	view.Anchored = true view.CanCollide = false view.CanQuery = false view.CanTouch = false view.Transparency = 1 view.Size = Vector3.one
	view.Position = src.Position
	view.Parent = folder
	local size = (src:GetAttribute("Size") :: number?) or 6
	local kind = src:GetAttribute("Elite") :: string?
	local elite = kind and Enemies.Elites[kind]
	local bb, an = Animator.billboard(view, { kind = "creature", species = species }, size, size * 0.3, true)
	bb.Parent = view
	-- o nível acompanha o jogador até o teto da área, então o nome é refeito quando ele sobe
	local function tagFor(): string
		local tag = (if not src:GetAttribute("Boss") and fresh(species) then (if Text.lang == "en" then "NEW  ·  " else "NOVA  ·  ") else "") .. Text.pick(sp.name) .. "  " .. Text.get("lv") .. " " .. Enemies.wildLevel((src:GetAttribute("Level") :: number?) or 1, src:GetAttribute("Top") :: number?, myLevel())
		if src:GetAttribute("Boss") then tag = "★ " .. tag end
		if kind then tag = Sense.eliteName(kind) .. "\n" .. tag end
		return tag
	end
	local tint = if elite then elite.color else UI.T.text
	local label = UI.label(an.holder, tagFor(), {
		Size = UDim2.new(1.6, 0, if elite then 0.26 else 0.2, 0), Position = UDim2.new(-0.3, 0, if elite then -0.38 else -0.26, 0),
		TextXAlignment = Enum.TextXAlignment.Center, TextScaled = true, Font = UI.T.fontBold, TextColor3 = tint, TextStrokeTransparency = 0.3, Visible = false,
	})
	local v: View = {
		part = view, an = an, bb = bb, label = label, tint = tint, elite = elite, species = species, boss = src:GetAttribute("Boss") ~= nil, hidden = false, foreign = Sense.foreign(src),
		engaged = src:GetAttribute("Engaged") == true, leaving = src:GetAttribute("Leaving") == true, alert = src:GetAttribute("Alert") == true,
		asleep = src:GetAttribute("Asleep") == true, drinking = src:GetAttribute("Drinking") == true, size = size, tall = if elite then 0.26 else 0.2, nextFx = 0, tagFor = tagFor, conns = {},
	}
	if elite then
		local l = Instance.new("PointLight") l.Color = elite.color l.Range = 22 l.Brightness = 2.5 l.Enabled = not Sense.less() l.Parent = view
		local ring = Instance.new("Part") ring.Name = "Aura" ring.Anchored = true ring.CanCollide = false ring.CanQuery = false ring.CanTouch = false ring.CastShadow = false
		ring.Shape = Enum.PartType.Cylinder ring.Size = Vector3.new(0.2, size * 0.9, size * 0.9) ring.Color = elite.color ring.Material = Enum.Material.Neon ring.Transparency = 0.5
		ring.CFrame = CFrame.new(src.Position.X, 0.7, src.Position.Z) * FLAT ring.Parent = view
		v.light, v.ring = l, ring
	end
	views[src] = v
	local function rest() an:setBase(if v.asleep then "sleep" elseif v.drinking then "drink" else "idle") end
	rest()
	-- a mesma peça pode sair do aparelho e voltar (longe e perto de novo): as ligações saem junto com o desenho
	local function on(name: string, fn: (boolean) -> ()) table.insert(v.conns, src:GetAttributeChangedSignal(name):Connect(function() fn(src:GetAttribute(name) == true) end)) end
	on("Engaged", function(x) v.engaged = x end)
	on("Alert", function(x) v.alert = x end)
	on("Asleep", function(x)
		v.asleep = x
		rest()
		if not x and not v.hidden then an:play("look") end -- acordou: susto e uma olhada em volta
	end)
	on("Drinking", function(x) v.drinking = x rest() end)
	on("Leaving", function(x)
		if not x then return end
		v.leaving = true
		UI.tween(bb, 1, { Size = UDim2.fromScale(0, 0) }, Enum.EasingStyle.Quad)
		if v.ring then UI.tween(v.ring, 0.8, { Transparency = 1 }) end
		if v.light then v.light.Enabled = false end
	end)
	table.insert(v.conns, src:GetAttributeChangedSignal("Owner"):Connect(function() v.foreign = Sense.foreign(src) end))
	if born and not v.engaged and not v.foreign then an:play("appear") end
end
-- outra tela dirige esta criatura por um instante (a briga e o cerco dos Acontecimentos): pose, lado e um empurrão no desenho
function W.act(src: BasePart, pose: string, right: boolean, push: Vector3, secs: number)
	local v = views[src]
	if not v or v.hidden or v.leaving then return end
	v.act = { till = os.clock() + secs, push = push }
	v.an:setMirror(not right)
	v.an:play("idle")
	v.an:play(pose)
end
function W.drawn(src: BasePart): BasePart? local v = views[src] return if v and not v.hidden then v.part else nil end
local function detach(src: BasePart)
	local v = views[src]
	if not v then return end
	for _, c in v.conns do c:Disconnect() end
	v.an:untrack() v.part:Destroy() views[src] = nil
end

-- a caçada de outra pessoa: sem desenho e sem botão nesta tela (o Roblox mostra um botão por vez, e o dela tomaria o lugar do meu)
local function owners()
	for src, v in views do
		if src:GetAttribute("Owner") == nil then continue end
		v.foreign = Sense.foreign(src)
		local pp = src:FindFirstChildOfClass("ProximityPrompt")
		if not pp then continue end
		local want = not v.foreign and not v.engaged and not v.leaving and src:GetAttribute("Nap") == nil and src:GetAttribute("StepExtra") == nil
		if pp.Enabled ~= want then pp.Enabled = want end
	end
end

-- Nomes na tela. O limite de letra do Roblox não vale numa placa do mundo (o nome de quem chegava perto da câmera virava letreiro), então a altura é medida aqui.
-- A mais perto da pessoa fala primeiro, e quem ficaria em cima do nome dela se cala. Colada na câmera, ninguém
local CLOSE, LINE, BIG = 13, 0.029, 0.037 -- passos da câmera; altura de uma linha, em partes da tela; a de um Chefe
local FAT = 0.23 -- meia largura de uma letra, em alturas de linha
local function hush()
	local cam = workspace.CurrentCamera
	local me = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not cam or not me then return end
	local screen = cam.ViewportSize.Y
	local focal = screen / (2 * math.tan(math.rad(cam.FieldOfView / 2)))
	local list = {}
	for _, v in views do
		local p = v.part.Position
		local d = (p - me.Position).Magnitude
		if d < NEAR_NAME and not v.hidden then table.insert(list, { v = v, d = d, p = p }) else v.mute = false end
	end
	table.sort(list, function(a, b) return a.d < b.d end)
	local taken: { { x: number, y: number, w: number, h: number } } = {}
	for _, e in list do
		local v = e.v
		local rows, tall, gap = if v.elite then 2 else 1, if v.elite then 0.26 else 0.2, if v.elite then 0.12 else 0.06 -- em alturas do desenho
		local s, on = cam:WorldToViewportPoint(e.p + cam.CFrame.UpVector * v.size * (0.8 + gap + v.tall / 2))
		local mute = not on or s.Z < CLOSE
		if not mute then
			local full = v.size * focal / s.Z -- altura do desenho nesta distância
			local h = math.min(tall, math.max(12, screen * (if v.boss then BIG else LINE)) * rows / full)
			if math.abs(h - v.tall) > v.tall * 0.06 then
				v.tall = h
				v.label.Size, v.label.Position = UDim2.new(1.6, 0, h, 0), UDim2.new(-0.3, 0, -gap - h, 0)
			end
			local wide = 0
			for line in v.label.Text:gmatch("[^\n]+") do wide = math.max(wide, utf8.len(line) or #line) end
			local box = { x = s.X, y = s.Y, w = wide * h * full / rows * FAT + 4, h = h * full / 2 + 1 }
			for _, o in taken do if math.abs(o.x - box.x) < o.w + box.w and math.abs(o.y - box.y) < o.h + box.h then mute = true break end end
			if not mute then table.insert(taken, box) end
		end
		v.mute = mute
	end
end
function W.start()
	folder = Instance.new("Folder") folder.Name = "CreatureViews" folder.Parent = workspace
	CollectionService:GetInstanceAddedSignal("Creature"):Connect(function(i) if i:IsA("BasePart") then task.defer(attach, i, true) end end)
	CollectionService:GetInstanceRemovedSignal("Creature"):Connect(function(i) if i:IsA("BasePart") then detach(i) end end)
	for _, i in CollectionService:GetTagged("Creature") do if i:IsA("BasePart") then attach(i, false) end end
	Sense.onLess(function(less)
		Fx.less = less or Data.settings().reducedFlash == true
		for _, v in views do if v.light then v.light.Enabled = not less and not v.hidden and not v.leaving end end
	end)
	-- subiu de nível, trocou de idioma ou ganhou carta nova: o nome das criaturas acompanha
	album()
	local lastKey = ""
	task.spawn(function()
		while true do
			task.wait(0.3)
			owners()
			hush()
			local key = myLevel() .. Text.lang .. "/" .. album()
			if key ~= lastKey then
				lastKey = key
				for _, v in views do
					v.label.Text = v.tagFor()
				end
			end
		end
	end)
	RunService.RenderStepped:Connect(function(dt)
		local cam = workspace.CurrentCamera
		if not cam then return end
		local now = os.clock()
		local film = lp:GetAttribute("Cinema") ~= nil
		local naming = lp:GetAttribute("Naming") ~= nil -- o nome do lugar está na tela
		local me = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local here = if me then me.Position else nil
		local ease = 1 - math.exp(-12 * dt)
		local right = cam.CFrame.RightVector
		for src, v in views do
			if not src.Parent then detach(src) continue end
			local hide = v.engaged or v.foreign or not v.an.holder.Visible -- na frente do assunto de uma cena (Cutaway)
			if hide ~= v.hidden then
				-- some o desenho, não a peça: tirar a peça do mapa apagava a sombra para sempre
				v.hidden = hide
				v.bb.Enabled = not hide
				if v.light then v.light.Enabled = not hide and not Sense.less() end
				if v.ring then v.ring.Transparency = if hide then 1 else 0.5 end
			end
			local act = v.act
			if act and now >= act.till then act = nil v.act = nil if v.an.pose ~= v.an.base then v.an:play("idle") end end
			local target, cur = src.Position + (if act then act.push else Vector3.zero) + Vector3.new(0, W.raise[src] or 0, 0), v.part.Position
			local nxt = cur
			if (target - cur).Magnitude > 0.01 then
				nxt = cur:Lerp(target, ease)
				v.part.Position = nxt
				if v.ring then v.ring.CFrame = CFrame.new(nxt.X, 0.7, nxt.Z) * FLAT end
			end
			if hide then continue end
			local vel = (nxt - cur) / math.max(dt, 1e-3)
			local flat = Vector3.new(vel.X, 0, vel.Z)
			if act then -- a pose é de quem dirige
			elseif flat.Magnitude > 0.5 then
				local d = flat.Unit:Dot(right)
				if math.abs(d) > 0.2 then v.an:setMirror(d < 0) end -- a arte olha para a direita
				v.an.rate = math.clamp(flat.Magnitude / 7, 0.6, 1.6)
				v.an:play("walk")
			elseif v.an.pose == "walk" then v.an:play("idle") end
			local dist = if here then (here - nxt).Magnitude else math.huge
			-- nome só de perto: de longe vira poluição
			-- colada na câmera ou atrás do nome de outra mais perto: sem nome, senão as letras tapam a cena
			local named = not film and not naming and not v.leaving and dist < NEAR_NAME and not v.mute
			if v.label.Visible ~= named then v.label.Visible = named end
			if named then
				local color = if v.alert then ALERT elseif v.elite == nil and not v.boss and fresh(v.species) then UI.T.accent else v.tint
				if v.label.TextColor3 ~= color then v.label.TextColor3 = color end
			end
			-- dormindo: "z z z" que cresce e recomeça
			local snore = v.asleep and named
			if snore and not v.zzz then v.zzz = UI.label(v.an.holder, "z", { Size = UDim2.new(0.5, 0, 0.16, 0), Position = UDim2.new(0.66, 0, 0.02, 0), TextScaled = true, Font = UI.T.fontBold, TextStrokeTransparency = 0.4, TextColor3 = Color3.fromRGB(186, 206, 255) }) end
			if v.zzz then
				v.zzz.Visible = snore
				if snore then v.zzz.Text = ({ "z", "z z", "z z z" })[math.floor(now / 0.7) % 3 + 1] end
			end
			if v.drinking then
				local d = (World.Pond.center - nxt):Dot(right)
				if math.abs(d) > 2 then v.an:setMirror(d < 0) end -- de frente para a água
			end
			if now >= v.nextFx and dist < NEAR_FX and not film then
				if v.elite then
					v.nextFx = now + (if Sense.less() then 2.4 else 1.1)
					Fx.burst(nxt, v.elite.color, 5, 7, { up = true, life = 0.9 })
				elseif v.drinking then
					v.nextFx = now + 1.7
					local to = Vector3.new(World.Pond.center.X - nxt.X, 0, World.Pond.center.Z - nxt.Z)
					if to.Magnitude > 1 then Fx.burst(Vector3.new(nxt.X, 1, nxt.Z) + to.Unit * 2.4, Color3.fromRGB(150, 214, 250), 4, 4, { up = true, life = 0.5 }) end
				end
			end
		end
	end)
	Net.on("WorldNotice", function(d) UI.toast(if type(d.text) == "table" then Text.pick(d.text) else d.text, UI.T.accent, 3) end)
end
return W
