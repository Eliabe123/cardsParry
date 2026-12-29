--!strict
-- Câmera do mundo: mais longe e com menos distorção, para o mapa parecer uma maquete e os personagens não esticarem nas pontas da tela.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local C = {}
C.FOV = 36
-- enquadramento de quem está andando pelo mundo
local offset = Vector3.new(-.505,.757,.414).Unit
function C.home(root: BasePart): CFrame
 local target=root.Position-Vector3.new(0,.7,0)
 return CFrame.lookAt(target+offset*43,target)
end
-- entrega a câmera ao jogador nesse enquadramento: segura a distância um instante e depois solta o zoom
function C.settle(root: BasePart)
	local lp, cam = Players.LocalPlayer, workspace.CurrentCamera
	lp.CameraMinZoomDistance = 39
	RunService.RenderStepped:Wait()
	if cam.CameraType == Enum.CameraType.Custom then cam.CFrame = C.home(root) end
	task.wait(0.6)
	lp.CameraMinZoomDistance = 31
end
-- Cenas curtas no mundo. Uma de cada vez: a nova toma a câmera da anterior sem corte, e C.back devolve ao jogador.
C.subject = Vector3.zero -- o que a cena está mostrando (o Cutaway abre caminho até aqui)
C.cast = {} :: { Vector3 } -- quem faz parte da cena, além do assunto: nunca some da frente
C.near = {} :: { Vector3 } -- quem está ao alcance (aviso Falar ou Lutar na tela, posto pelo Interact): folha e bandeirinha não ficam na frente
C.shot = nil :: Vector3? -- assunto do filme de abertura ou da tela de título, que têm câmera própria
C.free = nil :: { number }? -- pedaço da tela que o Menu deixa livre: esquerda, topo, direita, fundo (0 a 1)
local home: CFrame? = nil -- de onde o jogador estava olhando, em relação a ele
local turn = 0
local held = false -- uma cena daqui está com a câmera (luta, arena, filme e tela de título têm a delas)
local function rootPart(): BasePart? local c = Players.LocalPlayer.Character return c and c:FindFirstChild("HumanoidRootPart") :: BasePart? end
-- luta, arena e filme mandam mais: a cena larga a câmera na hora
local function busy(): boolean
	local lp = Players.LocalPlayer
	return lp:GetAttribute("InBattle") ~= nil or lp:GetAttribute("Arena") ~= nil or lp:GetAttribute("Cinema") ~= nil or rootPart() == nil
end
local function film(secs: number, at: (number) -> CFrame, done: (() -> ())?)
	local cam = workspace.CurrentCamera
	local root = rootPart()
	if busy() or not root then return end
	if cam.CameraType == Enum.CameraType.Custom then home = cam.CFrame.Rotation + (cam.CFrame.Position - root.Position) end
	turn += 1
	local my, from, t0 = turn, cam.CFrame, os.clock()
	cam.CameraType = Enum.CameraType.Scriptable
	held = true
	task.spawn(function()
		while my == turn do
			local dt = RunService.RenderStepped:Wait()
			if my ~= turn then return end
			-- luta ou filme tomou a câmera; sem corpo (renascendo), quem devolve é framed
			if busy() then home = nil held = rootPart() == nil return end
			local k = math.min(1, (os.clock() - t0) / secs)
			cam.CFrame = from:Lerp(at(dt), 1 - (1 - k) ^ 3)
			if k >= 1 and done then done() return end
		end
	end)
end
function C.filming(): boolean return home ~= nil and workspace.CurrentCamera.CameraType == Enum.CameraType.Scriptable end
-- o assunto da vez, de qualquer cena; nil = a câmera é do jogador, ou de uma luta
function C.scene(): Vector3? return C.shot or (if C.filming() then C.subject else nil) end
-- os dois lado a lado, na parte da tela que o painel deixa livre (free = fração livre em cima)
function C.talk(root: BasePart, spot: BasePart, free: number)
	local look = workspace.CurrentCamera.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z).Unit
	local axis = Vector3.new(spot.Position.X - root.Position.X, 0, spot.Position.Z - root.Position.Z)
	if axis.Magnitude > 1 then
		local side = axis.Unit:Cross(Vector3.yAxis)
		if side:Dot(flat) < 0 then side = -side end
		local ang = math.acos(math.clamp(side:Dot(flat), -1, 1))
		flat = CFrame.Angles(0, math.min(ang, math.rad(65)) * (if flat:Cross(side).Y >= 0 then 1 else -1), 0):VectorToWorldSpace(flat)
	end
	local tan = math.tan(math.rad(C.FOV / 2))
	local rise = math.rad(13)
	local down = math.atan((1 - 2 * free * 0.56) * tan)
	local dist = math.clamp(9.6 / (free * 2 * tan), 16, 30)
	local view = CFrame.lookAt(Vector3.zero, flat) * CFrame.Angles(-(rise + down), 0, 0)
	local arm = -flat * math.cos(rise) * dist + Vector3.new(0, math.sin(rise) * dist, 0)
	local function mid(): Vector3 return (root.Position + spot.Position) / 2 + Vector3.new(0, 1.4, 0) end
	local at = mid()
	C.cast = { root.Position, spot.Position }
	film(0.45, function(dt) at = at:Lerp(mid(), 1 - math.exp(-6 * dt)) C.subject = at return view + at + arm end)
end
-- mostra um lugar do mapa, bem devagar em volta dele. yaw = de que lado a câmera olha (0 = do sul);
-- star = raio em volta do lugar que não pode sumir (Cutaway): sem isto a casa que era o assunto da cena desaparecia da frente
C.star = nil :: { at: Vector3, r: number }?
function C.show(pos: Vector3, dist: number, yaw: number?, star: number?)
	local t, side = 0, yaw or 0
	C.subject, C.cast = pos, {}
	C.star = if star then { at = pos, r = star } else nil
	film(1.1, function(dt)
		t += dt
		return CFrame.lookAt(pos + CFrame.Angles(0, side + 0.25 - t * 0.05, 0):VectorToWorldSpace(Vector3.new(0, dist * 0.42, dist)), pos)
	end)
end
-- Roda da fogueira: de frente e de cima, com todos os pontos dentro do pedaço livre da tela, o mais perto que der.
local PITCH, NEAR, FAR = math.rad(30), 23, 110
function C.fit(center: Vector3, pts: { Vector3 }): CFrame
	local view = workspace.CurrentCamera.ViewportSize
	local f = C.free or { 0, 0, 1, 1 }
	local ty = math.tan(math.rad(C.FOV / 2))
	local tx = ty * view.X / math.max(1, view.Y)
	local mx, my = (f[3] - f[1]) * 0.05, (f[4] - f[2]) * 0.05
	local x0, x1 = ((f[1] + mx) * 2 - 1) * tx, ((f[3] - mx) * 2 - 1) * tx
	local y0, y1 = (1 - (f[4] - my) * 2) * ty, (1 - (f[2] + my) * 2) * ty
	-- pedaço livre fora do meio: a câmera vira para que a roda continue vista de frente e de cima
	local rot = CFrame.Angles(0, math.atan((f[1] + f[3] - 1) * tx), 0) * CFrame.Angles(-PITCH - math.atan((1 - f[2] - f[4]) * ty), 0, 0)
	local q = {}
	for i, p in pts do q[i] = rot:VectorToObjectSpace(p - center) end
	-- a esta distância, onde a câmera pode ficar (de lado e de altura) para nenhum ponto sair; sem lugar, não cabe
	local function room(d: number): (number, number, number, number)
		local xa, xb, ya, yb = -math.huge, math.huge, -math.huge, math.huge
		for _, p in q do
			local z = d - p.Z
			xa, xb = math.max(xa, p.X - x1 * z), math.min(xb, p.X - x0 * z)
			ya, yb = math.max(ya, p.Y - y1 * z), math.min(yb, p.Y - y0 * z)
		end
		return xa, xb, ya, yb
	end
	local lo, hi = NEAR, FAR
	for _ = 1, 12 do
		local d = (lo + hi) / 2
		local xa, xb, ya, yb = room(d)
		if xa <= xb and ya <= yb then hi = d else lo = d end
	end
	local xa, xb, ya, yb = room(hi)
	return rot + center + rot:VectorToWorldSpace(Vector3.new((xa + xb) / 2, (ya + yb) / 2, hi))
end
local camp = 0
function C.camping(): boolean return camp ~= 0 and camp == turn and C.filming() end
function C.camp(center: Vector3, pts: () -> { Vector3 })
	if busy() then return end
	local pos: Vector3? = nil
	C.subject = center + Vector3.new(0, 2, 0)
	film(0.8, function(dt)
		local goal = C.fit(center, pts())
		-- alguém sentou ou levantou, ou o Menu abriu: a câmera se ajeita devagar
		pos = if pos then pos:Lerp(goal.Position, 1 - math.exp(-5 * dt)) else goal.Position
		return goal.Rotation + pos :: Vector3
	end)
	camp = turn
end
function C.leaveCamp() if C.camping() then C.back() end camp = 0 end
function C.back()
	local h = home
	if not h or not C.filming() then return end
	film(0.4, function() local r = rootPart() if r then C.subject = r.Position end return if r then h + r.Position else workspace.CurrentCamera.CFrame end, function()
		home = nil
		held = false
		if not busy() then workspace.CurrentCamera.CameraType = Enum.CameraType.Custom end
	end)
end
function C.start()
	local lp = Players.LocalPlayer
	local cam = workspace.CurrentCamera
	cam.FieldOfView = C.FOV
	lp.CameraMaxZoomDistance = 59
 local focus:Vector3?=nil
 local distance=43
 -- Siga o corpo em vez de herdar a rotação do mouse. O zoom continua no controle padrão.
 RunService:BindToRenderStep("ValeCamera",(Enum.RenderPriority.Camera.Value or 200)+2,function(dt)
  local camera=workspace.CurrentCamera
  if not camera or camera.CameraType~=Enum.CameraType.Custom or busy() or held or C.shot then focus=nil return end
  local root=rootPart()
  if not root then return end
  local vel=root.AssemblyLinearVelocity
  local lead=Vector3.new(vel.X,0,vel.Z)
  if lead.Magnitude>21 then lead=lead.Unit*21 end
  local goal=root.Position-Vector3.new(0,.7,0)+lead*.13
  local prev=focus
  local target=if prev and (prev-goal).Magnitude<13 then prev:Lerp(goal,1-math.exp(-11*dt)) else goal
  focus=target
  local requested=math.clamp((camera.Focus.Position-camera.CFrame.Position).Magnitude,31,59)
  distance+=(requested-distance)*(1-math.exp(-9*dt))
  camera.FieldOfView=C.FOV
  camera.CFrame=CFrame.lookAt(target+offset*distance,target)
  camera.Focus=CFrame.new(target)
 end)
	local function framed(char: Model)
		local root = char:WaitForChild("HumanoidRootPart", 10) :: BasePart?
		if not root then return end
		-- renasceu no meio de uma conversa ou cena curta: o corpo dela não existe mais, a câmera volta para o novo
		if held and lp:GetAttribute("InBattle") == nil and lp:GetAttribute("Arena") == nil and lp:GetAttribute("Cinema") == nil then
			held = false
			turn += 1
			home = nil
			local view = workspace.CurrentCamera
			view.CameraType = Enum.CameraType.Custom
			view.CameraSubject = char:FindFirstChildOfClass("Humanoid")
		end
		C.settle(root)
	end
	if lp.Character then task.spawn(framed, lp.Character) end
	lp.CharacterAdded:Connect(framed)
end
return C
