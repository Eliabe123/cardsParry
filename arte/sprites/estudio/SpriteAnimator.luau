--!strict
-- Anima os sprites: troca o desenho (poucos, guardados) e transforma um "palco" que contém o desenho (muitos quadros, de graça).
-- Espelha pela direção da câmera. O pé fica preso no chão ao esticar, achatar e inclinar.
local RunService = game:GetService("RunService")
local Gen = require(script.Parent.SpriteGen)
local Pixel = require(script.Parent.Pixel)
local A = {}
A.__index = A
export type Spec = Gen.Spec
export type Animator = typeof(setmetatable({} :: {
	holder: Instance, spec: Spec, cache: { [string]: Frame }, stage: Frame?, pals: { [string]: any }, pose: string, base: string, frame: number, t: number,
	mirror: boolean, current: Frame?, hurtFlash: number, onDone: (() -> ())?, flashing: boolean, blink: boolean, held: boolean, frozen: boolean, part: BasePart?,
}, A))

function A.new(holder: Instance, spec: Spec): Animator
	local self = setmetatable({
		holder = holder, spec = spec, cache = {}, stage = nil, pals = {}, pose = "idle", base = "idle", frame = 1, t = 0,
		mirror = false, current = nil, hurtFlash = 0, onDone = nil, flashing = false, blink = false, held = false, frozen = false, part = nil,
	}, A)
	-- cada um começa num ponto da respiração, para o grupo não respirar junto
	self.frame = math.random(1, Gen.poses.idle.frames)
	self:_show()
	return self
end

function A._stage(self: Animator): Frame
	local s = self.stage
	if s and s.Parent then return s end
	local f = Instance.new("Frame")
	f.Name = "Palco"
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Size = UDim2.fromScale(1, 1)
	f.Parent = self.holder
	self.stage = f
	return f
end

function A._build(self: Animator, v: string, e: string, p: number): Frame
	-- carta não tem pose de corpo: o desenho dela só muda com rosto e fase
	if self.spec.kind == "creature" then v = "" end
	local key = ("%s:%s:%d:%s:%s"):format(v, e, p, tostring(self.mirror), tostring(self.flashing))
	local f = self.cache[key]
	if f then return f end
	local pk = if self.flashing then "white" else "normal"
	local pal = self.pals[pk]
	if not pal then
		pal = Gen.palette(self.spec, self.flashing)
		self.pals[pk] = pal
	end
	f = Pixel.render(Gen.grid(self.spec, v, e, p), pal, self:_stage(), self.mirror)
	f.Visible = false
	self.cache[key] = f
	return f
end

function A._show(self: Animator)
	local def = Gen.poses[self.pose]
	local k = def.keys[self.frame] or def.keys[1]
	local e = k.e or "open"
	if self.blink and self.pose == "idle" and (self.frame == 6 or self.frame == 7) then e = "blink" end
	local f = self:_build(k.v or "stand", e, k.p or 1)
	if self.current and self.current ~= f then self.current.Visible = false end
	f.Visible = true
	self.current = f
	-- transformação em volta do pé: o centro do palco sai de cima do pé conforme a altura e a inclinação
	local dir = if self.mirror then -1 else 1
	local w, h, r = k.w or 1, k.h or 1, (k.r or 0) * dir
	local a = math.rad(r)
	local s = self:_stage()
	s.Size = UDim2.fromScale(w, h)
	s.Rotation = r
	s.Position = UDim2.fromScale(0.5 + (k.x or 0) * dir / 24 + math.sin(a) * h / 2, 1 + (k.y or 0) / 24 - math.cos(a) * h / 2)
end

function A.play(self: Animator, pose: string, onDone: (() -> ())?)
	if pose == "idle" then pose = self.base end
	local def = Gen.poses[pose]
	if not def then pose = self.base def = Gen.poses[pose] end
	if self.pose == pose and def.loop then return end
	self.pose = pose
	self.frame = 1
	self.t = 0
	self.held = false
	self.onDone = onDone
	self:_show()
end
-- pose de descanso: "idle" (normal), "tired" (pouca vida), "stunned" (Postura quebrada), "victory"...
function A.setBase(self: Animator, pose: string)
	if not Gen.poses[pose] or self.base == pose then return end
	local resting = self.pose == self.base
	self.base = pose
	if resting then self.pose = pose self.frame = 1 self.t = 0 self:_show() end
end
-- volta tudo ao normal (fim de luta): tira queda, cansaço e tontura
function A.reset(self: Animator)
	self.base = "idle"
	self.pose = "idle"
	self.frame = 1
	self.t = 0
	self.held = false
	self.onDone = nil
	self:_show()
end
function A.setMirror(self: Animator, m: boolean) if self.mirror ~= m then self.mirror = m self:_show() end end
function A.flash(self: Animator, secs: number) self.hurtFlash = secs self.flashing = true self:_show() end

function A.update(self: Animator, dt: number)
	if self.hurtFlash > 0 then
		self.hurtFlash -= dt
		if self.hurtFlash <= 0 then self.flashing = false self:_show() end
	end
	local def = Gen.poses[self.pose]
	if self.held then return end
	self.t += dt
	local step = 1 / def.fps
	if self.t < step then return end
	self.t -= step
	if self.t > step then self.t = 0 end -- depois de uma travada, não corre atrás do tempo perdido
	if self.frame < def.frames then
		self.frame += 1
	elseif def.loop then
		self.frame = 1
		if self.pose == "idle" then self.blink = math.random() < 0.45 end
	else
		local cb = self.onDone
		self.onDone = nil
		if def.hold then self.held = true else self.pose = self.base self.frame = 1 end
		self:_show()
		if cb then cb() end
		return
	end
	self:_show()
end
function A.destroy(self: Animator)
	for _, f in self.cache do f:Destroy() end
	table.clear(self.cache)
	table.clear(self.pals)
	self.current = nil
	if self.stage then self.stage:Destroy() self.stage = nil end
end

-- solta os desenhos guardados que não estão na tela (sprite longe, fim de luta)
function A.trim(self: Animator)
	for key, f in self.cache do
		if f ~= self.current then f:Destroy() self.cache[key] = nil end
	end
end

-- Todos os animadores vivos são atualizados por um laço só
local live: { Animator } = {}
function A.track(self: Animator): Animator table.insert(live, self) return self end
function A.untrack(self: Animator) local i = table.find(live, self) if i then table.remove(live, i) end end
A.paused = false
local FREEZE = 170 -- studs: mais longe que isto o sprite congela (poupa o celular; mal se vê)
RunService.RenderStepped:Connect(function(dt)
	if A.paused then return end
	local cam = workspace.CurrentCamera
	local eye = if cam then cam.CFrame.Position else Vector3.zero
	for i = #live, 1, -1 do
		local a = live[i]
		if not a then continue end -- um callback pode ter tirado itens da lista no meio do laço
		if not a.holder.Parent then
			table.remove(live, i)
		elseif a.part and (a.part.Position - eye).Magnitude > FREEZE then
			if not a.frozen then a.frozen = true a:trim() end
		else
			a.frozen = false
			a:update(dt)
		end
	end
end)

-- Sombra redonda no chão sob cada sprite (Régua: "a sombra encosta no pé"). Segue o sprite e cola no chão por raio.
local shadows: { { part: Part, ad: BasePart, bb: BillboardGui, size: number, seen: boolean, feet: number } } = {}
local shadowFolder: Folder? = nil
local function ensureShadowFolder(): Folder
	if shadowFolder and shadowFolder.Parent then return shadowFolder end
	local f = Instance.new("Folder")
	f.Name = "SpriteShadows"
	f.Parent = workspace
	shadowFolder = f
	return f
end
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
RunService.RenderStepped:Connect(function()
	for i = #shadows, 1, -1 do
		local e = shadows[i]
		if e.bb:IsDescendantOf(game) then e.seen = true end
		if not e.ad.Parent or (e.seen and not e.bb:IsDescendantOf(game)) then
			e.part:Destroy()
			table.remove(shadows, i)
		else
			local origin = e.ad.Position
			-- a sombra fica nos PÉS do sprite: o raio parte de um pouco acima dos pés e só vale se achar chão logo abaixo
			local feetY = origin.Y + e.feet
			rayParams.FilterDescendantsInstances = { ensureShadowFolder(), e.ad.Parent :: Instance }
			local hit = workspace:Raycast(Vector3.new(origin.X, feetY + 1.5, origin.Z), Vector3.new(0, -5, 0), rayParams)
			local y = if hit then hit.Position.Y + 0.05 else feetY + 0.05
			e.part.CFrame = CFrame.new(origin.X, y, origin.Z) * CFrame.Angles(0, 0, math.pi / 2)
			-- quem está longe demais da câmera não precisa de sombra
			local cam = workspace.CurrentCamera
			e.part.Transparency = if cam and (cam.CFrame.Position - origin).Magnitude > 140 then 1 else 0.38
		end
	end
end)

-- BillboardGui pronto para pôr em cima de uma peça. size em studs.
function A.billboard(adornee: BasePart, spec: Spec, sizeStuds: number, offsetY: number?): (BillboardGui, Animator)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Sprite"
	bb.Adornee = adornee
	bb.Size = UDim2.fromScale(sizeStuds, sizeStuds)
	bb.StudsOffset = Vector3.new(0, offsetY or 0, 0)
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.MaxDistance = 400
	bb.ResetOnSpawn = false
	bb.ClipsDescendants = false -- o golpe e o pulo saem da caixa do sprite
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.Parent = bb
	local an = A.new(holder, spec):track()
	an.part = adornee
	local d = math.max(1.4, sizeStuds * 0.62)
	local sh = Instance.new("Part")
	sh.Name = "SpriteShadow"
	sh.Shape = Enum.PartType.Cylinder
	sh.Size = Vector3.new(0.08, d, d)
	sh.Color = Color3.new(0, 0, 0)
	sh.Material = Enum.Material.SmoothPlastic
	sh.Transparency = 0.55
	sh.Anchored = true
	sh.CanCollide = false
	sh.CanQuery = false
	sh.CanTouch = false
	sh.CastShadow = false
	sh.Parent = ensureShadowFolder()
	table.insert(shadows, { part = sh, ad = adornee, bb = bb, size = sizeStuds, seen = false, feet = (offsetY or 0) - sizeStuds * 0.5 })
	return bb, an
end
return A
