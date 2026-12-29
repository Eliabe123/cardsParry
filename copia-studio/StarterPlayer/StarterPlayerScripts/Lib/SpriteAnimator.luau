--!strict
-- Anima os sprites: troca o desenho (poucos, guardados) e transforma o desenho da vez (muitos quadros, de graça).
-- Espelha pela direção da câmera. O pé fica preso no chão ao esticar, achatar e inclinar.
local RunService = game:GetService("RunService")
local Gen = require(script.Parent.SpriteGen)
local Pixel = require(script.Parent.Pixel)
local Figures = require(script.Parent.Figures3D)
type ReturnRig = typeof(Figures.create({kind="trainer"},1,workspace))
local A = {}
A.__index = A
export type Spec = Gen.Spec
export type Animator = typeof(setmetatable({} :: {
	holder: Instance, spec: Spec, cache: { [string]: Frame }, stage: Frame?, pals: { [string]: any }, pose: string, base: string, frame: number, t: number,
	mirror: boolean, current: Frame?, born: Frame?, hurtFlash: number, onDone: (() -> ())?, flashing: boolean, blink: boolean, held: boolean, frozen: boolean, part: BasePart?, size: number, side: { [Frame]: boolean }, rate: number,
}, A))

function A.new(holder: Instance, spec: Spec, mirror: boolean?): Animator
	local self = setmetatable({
		holder = holder, spec = spec, cache = {}, stage = nil, pals = {}, pose = "idle", base = "idle", frame = 1, t = 0,
		mirror = mirror == true, current = nil, born = nil, hurtFlash = 0, onDone = nil, flashing = false, blink = false, held = false, frozen = false, part = nil, size = 6, side = {}, rate = 1,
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

function A._build(self: Animator, v: string, e: string, p: number, white: boolean): Frame
	v = Gen.body(self.spec, v)
	local key = ("%s:%s:%d:%s"):format(v, e, p, tostring(white))
	local done = self.cache[key]
	if done then
		if self.side[done] ~= self.mirror then Pixel.flip(done) self.side[done] = self.mirror end -- vira só o que vai aparecer
		return done
	end
	local pk = if white then "white" else "normal"
	local pal = self.pals[pk]
	if not pal then
		pal = Gen.palette(self.spec, white)
		self.pals[pk] = pal
	end
	local grid = Gen.grid(self.spec, v, e, p)
	local f = Pixel.render(grid, pal, self:_stage(), self.mirror)
	-- já nasce do tamanho e no lugar em que vai aparecer: o motor pinta o primeiro quadro com a medida de quando o desenho foi guardado,
	-- e um golpe em folha maior aparecia pela metade por um instante
	local big = #grid / Gen.size(self.spec)
	f.Size = UDim2.fromScale(big, big)
	f.Position = UDim2.fromScale(0.5, 1 - big / 2)
	f.Visible = false
	self.cache[key] = f
	self.side[f] = self.mirror
	self.born = f
	return f
end

-- desenho novo leva uns 2 quadros para o motor pintar: o antigo só sai depois disso (senão o sprite piscava e sumia)
local leaving: { { f: Frame, an: any, n: number } } = {}
local function sweep()
	for i = #leaving, 1, -1 do
		local l = leaving[i]
		l.n -= 1
		if l.n <= 0 then
			if l.an.current ~= l.f then l.f.Visible = false end
			table.remove(leaving, i)
		end
	end
end

local function forget(an: any) for i = #leaving, 1, -1 do if leaving[i].an == an then table.remove(leaving, i) end end end

function A._show(self: Animator)
	self.born = nil
	local def = Gen.poseOf(self.spec, self.pose)
	local k = def.keys[self.frame] or def.keys[1]
	local e = k.e or "open"
	if self.blink and self.pose == "idle" and (self.frame == 6 or self.frame == 7) then e = "blink" end
	local f = self:_build(k.v or "stand", e, k.p or 1, self.flashing)
	local old = self.current
	if old and old ~= f then
		local wait = nil
		for _, l in leaving do if l.an == self then wait = l end end
		if self.born ~= f then old.Visible = false
		elseif wait then old.Visible = false wait.n = 3 -- já há um antigo segurando a tela: no máximo dois à vista
		else table.insert(leaving, { f = old, an = self, n = 3 }) end
	end
	f.Visible = true
	self.current = f
	-- transformação em volta do pé: o centro do palco sai de cima do pé conforme a altura e a inclinação
	local dir = if self.mirror then -1 else 1
	local grid = Gen.grid(self.spec, k.v or "stand", e, k.p or 1)
	local big = #grid / Gen.size(self.spec) -- folha maior (golpe de Chefe): mesmo tamanho de pixel, mesmo pé
	local w, h, r = (k.w or 1) * big, (k.h or 1) * big, (k.r or 0) * dir
	local a = math.rad(r)
	-- inclinado, o canto de baixo entraria no chão: sobe até o ponto mais baixo encostar (y = altura desse ponto)
	local low, ra = 0, math.rad(k.r or 0)
	if ra ~= 0 then
		for _, q in Pixel.edge(grid) do low = math.max(low, math.sin(ra) * q[1] * w + math.cos(ra) * q[2] * h) end
	end
	-- vai no desenho da vez, não no palco: assim os guardados não são recalculados a cada quadro
	f.Size = UDim2.fromScale(w, h)
	f.Rotation = r
	f.Position = UDim2.fromScale(0.5 + (k.x or 0) * dir / 24 + math.sin(a) * h / 2, 1 + (k.y or 0) / 24 - low - math.cos(a) * h / 2)
end

function A.play(self: Animator, pose: string, onDone: (() -> ())?)
	if pose == "idle" then pose = self.base end
	local def = Gen.poseOf(self.spec, pose)
	if not def then pose = self.base def = Gen.poseOf(self.spec, pose) end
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
	if resting then self.pose = pose self.frame = 1 self.t = 0 self.held = false self:_show() end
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
function A.setMirror(self: Animator, m: boolean)
	if self.mirror == m then return end
	self.mirror = m
	self:_show()
end
-- desenha antes da hora, um por quadro, para o toque do Parry não criar nada; white prepara também o clarão
function A.warm(self: Animator, names: { string }, white: boolean?)
	if Gen.poseOf(self.spec, "stunned") ~= Gen.poses.stunned and table.find(names, "windup") then
		names = table.clone(names) -- Chefe: a queda da Postura também tem desenho só dele
		table.insert(names, "stunned")
	end
	task.spawn(function()
		local kinds: { boolean } = if white then { false, true } else { false }
		for _, name in names do for _, k in Gen.poseOf(self.spec, name).keys do for _, w in kinds do
			if not self.holder.Parent then return end
			local n = #self:_stage():GetChildren()
			self:_build(k.v or "stand", k.e or "open", k.p or 1, w)
			if #self:_stage():GetChildren() > n then task.wait() end
		end end end
	end)
end
A.calm = false -- opção "Menos clarão": nenhum corpo fica branco
function A.flash(self: Animator, secs: number) if A.calm then return end self.hurtFlash = secs self.flashing = true self:_show() end

function A.fade(self: Animator, dt: number)
	if self.hurtFlash <= 0 then return end
	self.hurtFlash -= dt
	if self.hurtFlash <= 0 then self.flashing = false self:_show() end
end

function A.update(self: Animator, dt: number)
	self:fade(dt)
	local def = Gen.poseOf(self.spec, self.pose)
	if self.held then return end
	self.t += if self.pose == "walk" then dt * self.rate else dt -- o passo acompanha a velocidade de quem anda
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
		if def.from then self.frame = def.from elseif def.hold then self.held = true else self.pose = self.base self.frame = 1 end
		self:_show()
		if cb then cb() end
		return
	end
	self:_show()
end
function A.destroy(self: Animator)
	forget(self)
	for _, f in self.cache do f:Destroy() end
	table.clear(self.cache)
	table.clear(self.side)
	table.clear(self.pals)
	self.current = nil
	if self.stage then self.stage:Destroy() self.stage = nil end
end

-- solta os desenhos guardados que não estão na tela (sprite longe, fim de luta)
function A.trim(self: Animator)
	forget(self)
	for key, f in self.cache do
		if f ~= self.current then f:Destroy() self.side[f] = nil self.cache[key] = nil end
	end
end

-- Todos os animadores vivos são atualizados por um laço só
local live: { Animator } = {}
function A.track(self: Animator): Animator table.insert(live, self) return self end
function A.all(): { Animator } return live end
function A.untrack(self: Animator) local i = table.find(live, self) if i then table.remove(live, i) end end
A.paused = false
local FREEZE = 170 -- studs: mais longe que isto o sprite sempre congela
local MIN_PX = 12 -- e também quando fica menor que isto na tela: aí respirar mexe menos de 1 pixel
RunService.RenderStepped:Connect(function(dt)
	sweep()
	if A.paused then
		-- a pausa do golpe segura o corpo, não o clarão: o inimigo passava metade da troca de golpes todo branco
		for _, a in live do a:fade(dt) end
		return
	end
	local cam = workspace.CurrentCamera
	local eye = if cam then cam.CFrame.Position else Vector3.zero
	local reach = if cam then cam.ViewportSize.Y / (2 * math.tan(math.rad(cam.FieldOfView) / 2) * MIN_PX) else math.huge -- studs por stud de altura
	for i = #live, 1, -1 do
		local a = live[i]
		if not a then continue end -- um callback pode ter tirado itens da lista no meio do laço
		if not a.holder.Parent then
			table.remove(live, i)
		elseif a.part and (a.part.Position - eye).Magnitude > math.min(FREEZE, a.size * reach) then
			if not a.frozen then a.frozen = true a:trim() end
		else
			a.frozen = false
			a:update(dt)
		end
	end
end)

-- Sombra redonda no chão sob cada sprite (Régua: "a sombra encosta no pé"). Segue o sprite e cola no chão por raio.
local shadows: { { part: Part, ad: BasePart, bb: BillboardGui, holder: Instance, feet: number, size: number, an: any, at: Vector3, due: number } } = {}
local shadowFolder: Folder? = nil
local function ensureShadowFolder(): Folder
	if shadowFolder and shadowFolder.Parent then return shadowFolder end
	local f = Instance.new("Folder")
	f.Name = "SpriteShadows"
	f.Parent = workspace
	shadowFolder = f
	return f
end
local figures:{[BillboardGui]:{rig:ReturnRig,app:unknown,nextTime:number,at:number,bearing:number?,position:Vector3}}={}
local function dropFigure(bb:BillboardGui)
 local state=figures[bb]
 if state then state.rig.model:Destroy() figures[bb]=nil end
end
local function body3d(bb:BillboardGui,an:Animator,ad:BasePart,cam:Camera?,size:number)
 local stage=an.stage
 if not stage then return end
 local dist=if cam then (cam.CFrame.Position-ad.Position).Magnitude else 9999
 local state=figures[bb]
 if not bb.Enabled or not (an.holder :: Frame).Visible or not bb:IsDescendantOf(game) or not ad.Parent or dist>115 or not cam then
  if state then dropFigure(bb) end
  stage.Visible=true
  return
 end
 local now=os.clock()
 if state and state.app~=an.spec.appearance then dropFigure(bb) state=nil end
 if state and now<state.nextTime then return end
 local pos=ad.Position+Vector3.new(0,bb.StudsOffset.Y-bb.Size.Y.Scale/4.8,0)+cam.CFrame.RightVector*bb.StudsOffset.X+bb.StudsOffsetWorldSpace
 local screen=cam:WorldToViewportPoint(pos)
 if screen.Z<0 or screen.X < -200 or screen.X>cam.ViewportSize.X+200 or screen.Y < -200 or screen.Y>cam.ViewportSize.Y+350 then
  if state then state.nextTime=now+.12 end
  return
 end
 if not state then
  state={rig=Figures.create(an.spec,size/6,workspace),app=an.spec.appearance,nextTime=0,at=now-1/60,bearing=nil,position=ad.Position}
  figures[bb]=state
 end
 local def=Gen.poseOf(an.spec,an.pose)
 local progress=math.clamp((an.frame-1+an.t*def.fps)/def.frames,0,1)
 local look=cam.CFrame.LookVector
 local arena=workspace:FindFirstChild("ArenaScene")~=nil
 local heading=if arena then 0 else math.atan2(-look.X,-look.Z)
 local cf=CFrame.new(pos)*CFrame.Angles(0,heading,0)
 local delta=ad.Position-state.position
 state.position=ad.Position
 if arena then
  state.bearing=nil
 elseif an.pose=="walk" then
  local v=if ad.Name=="HumanoidRootPart" then ad.AssemblyLinearVelocity else delta
  if v.X*v.X+v.Z*v.Z>.00003 then state.bearing=math.atan2(v.X,v.Z) end
 end
 if state.bearing and (an.pose=="idle" or an.pose=="walk") then cf=CFrame.new(pos) else state.bearing=nil end
 local dt=math.clamp(now-state.at,.001,.15)
 state.at=now state.nextTime=now+(if dist>90 then .04 else 0) -- a cada quadro: a 25 por segundo o passo parecia travar
 state.rig.step(cf,if A.paused then 0 else dt,an.pose,progress,if an.mirror then -1 else 1,an.flashing,A.calm,an.rate,state.bearing)
 stage.Visible=false
end
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
RunService.RenderStepped:Connect(function()
	for i = #shadows, 1, -1 do
		local e = shadows[i]
		local cam = workspace.CurrentCamera
		if e.holder.Parent then body3d(e.bb,e.an,e.ad,cam,e.size) end
		if not e.holder.Parent then
			dropFigure(e.bb) -- sprite destruído
			e.part:Destroy()
			table.remove(shadows, i)
		elseif not e.bb.Enabled or not (e.holder :: Frame).Visible or not e.bb:IsDescendantOf(game) or (cam and (cam.CFrame.Position - e.ad.Position).Magnitude > 140) then
			if e.part.Transparency ~= 1 then e.part.Transparency = 1 end -- escondido (criatura em luta) ou longe: sem raio, e a sombra volta depois
			e.due = 0
		else
			local origin = e.ad.Position
			local k = Gen.poseOf(e.an.spec, e.an.pose).keys[e.an.frame]
			if cam and k then -- a sombra vai junto no bote, no recuo e na queda
				local r = k.r or 0
				local x = (k.x or 0) + (if math.abs(r) > 45 then math.sin(math.rad(r)) * 12 else 0) -- deitado: no meio do corpo
				origin += cam.CFrame.RightVector * (x * (if e.an.mirror then -1 else 1) / 24 * e.size)
			end
			-- quem está parado não precisa de um raio por quadro: basta conferir o chão de vez em quando
			local now = os.clock()
			if now < e.due and (origin - e.at).Magnitude < 0.04 then continue end
			e.at, e.due = origin, now + 0.4
			-- a sombra fica nos PÉS do sprite: o raio parte de um pouco acima dos pés e só vale se achar chão logo abaixo
			local feetY = origin.Y + e.feet
			rayParams.FilterDescendantsInstances = { ensureShadowFolder(), (e.ad.Parent or e.ad) :: Instance }
			local hit = workspace:Raycast(Vector3.new(origin.X, feetY + 1.5, origin.Z), Vector3.new(0, -5, 0), rayParams)
			local y = if hit then hit.Position.Y + 0.05 else feetY + 0.05
			e.part.CFrame = CFrame.new(origin.X, y, origin.Z) * CFrame.Angles(0, 0, math.pi / 2)
			e.part.Transparency = if figures[e.bb] then 0.77 else 0.38
		end
	end
end)

-- BillboardGui pronto para pôr em cima de uma peça. size em studs.
-- o BillboardGui não desenha objeto que fique INTEIRO fora dele, nem com ClipsDescendants = false: a folga cabe o bote e o pulo
local ROOM = 2.4
function A.billboard(adornee: BasePart, spec: Spec, sizeStuds: number, offsetY: number?, mirror: boolean?): (BillboardGui, Animator)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Sprite"
	bb.Adornee = adornee
	bb.Size = UDim2.fromScale(sizeStuds * ROOM, sizeStuds * ROOM)
	bb.StudsOffset = Vector3.new(0, offsetY or 0, 0)
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.MaxDistance = 400
	bb.ResetOnSpawn = false
	bb.ClipsDescendants = false -- o golpe e o pulo saem da caixa do sprite
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromScale(1 / ROOM, 1 / ROOM)
	holder.Parent = bb
	local an = A.new(holder, spec, mirror):track()
	an.part = adornee
	an.size = sizeStuds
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
	table.insert(shadows, { part = sh, ad = adornee, bb = bb, holder = holder :: Instance, feet = (offsetY or 0) - sizeStuds * 0.5, size = sizeStuds, an = an, at = Vector3.zero, due = 0 })
	return bb, an
end
return A
