--!strict
-- Anima os sprites trocando quadros. Espelha pela direção da câmera. Cada quadro é desenhado uma vez e guardado.
local RunService = game:GetService("RunService")
local Gen = require(script.Parent.SpriteGen)
local Pixel = require(script.Parent.Pixel)
local A = {}
A.__index = A
export type Spec = { kind: string, species: string?, shiny: boolean?, appearance: any? }
export type Animator = typeof(setmetatable({} :: { holder: Instance, spec: Spec, cache: { [string]: Frame }, pose: string, frame: number, t: number, mirror: boolean, current: Frame?, hurtFlash: number, onDone: (() -> ())?, flashing: boolean }, A))

function A.new(holder: Instance, spec: Spec): Animator
	local self = setmetatable({ holder = holder, spec = spec, cache = {}, pose = "idle", frame = 1, t = 0, mirror = false, current = nil, hurtFlash = 0, onDone = nil, flashing = false }, A)
	self:_show()
	return self
end
function A._build(self: Animator, pose: string, frame: number, mirror: boolean, hurt: boolean): Frame
	local key = ("%s:%d:%s:%s"):format(pose, frame, tostring(mirror), tostring(hurt))
	local f = self.cache[key]
	if f then return f end
	local spec = self.spec
	local grid, pal
	if spec.kind == "creature" then
		grid = Gen.creature(spec.species :: string, pose, frame)
		pal = Gen.palette(require(game.ReplicatedStorage.Shared.Configs.Cards).Species[spec.species :: string], spec.shiny, hurt)
	else
		grid = Gen.trainer(spec.appearance, pose, frame)
		pal = Gen.trainerPalette(spec.appearance, hurt)
	end
	f = Pixel.render(grid, pal, self.holder, mirror)
	f.Visible = false
	self.cache[key] = f
	return f
end
function A._show(self: Animator)
	local f = self:_build(self.pose, self.frame, self.mirror, self.flashing)
	if self.current and self.current ~= f then self.current.Visible = false end
	f.Visible = true
	self.current = f
end
function A.play(self: Animator, pose: string, onDone: (() -> ())?)
	if self.pose == pose and Gen.poses[pose].loop then return end
	self.pose = pose
	self.frame = 1
	self.t = 0
	self.onDone = onDone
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
	self.t += dt
	local step = 1 / def.fps
	if self.t >= step then
		self.t -= step
		if self.frame >= def.frames then
			if def.loop then self.frame = 1
			else
				local cb = self.onDone
				self.onDone = nil
				self.pose = "idle" self.frame = 1
				if cb then cb() end
			end
		else self.frame += 1 end
		self:_show()
	end
end
function A.destroy(self: Animator) for _, f in self.cache do f:Destroy() end table.clear(self.cache) end

-- Todos os animadores vivos são atualizados por um laço só
local live: { Animator } = {}
function A.track(self: Animator): Animator table.insert(live, self) return self end
function A.untrack(self: Animator) local i = table.find(live, self) if i then table.remove(live, i) end end
A.paused = false
RunService.RenderStepped:Connect(function(dt) if A.paused then return end for i = #live, 1, -1 do local a = live[i] if not a.holder.Parent then table.remove(live, i) else a:update(dt) end end end)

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
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.Parent = bb
	local an = A.new(holder, spec):track()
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
