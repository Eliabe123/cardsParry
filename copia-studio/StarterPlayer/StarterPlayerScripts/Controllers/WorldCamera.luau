--!strict
-- Câmera do mundo: mais longe e com menos distorção, para o mapa parecer uma maquete e os personagens não esticarem nas pontas da tela.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local C = {}
C.FOV = 48
-- enquadramento de quem está andando pelo mundo
function C.home(root: BasePart): CFrame return CFrame.lookAt(root.Position + Vector3.new(0, 11, 25), root.Position + Vector3.new(0, 2, 0)) end
-- entrega a câmera ao jogador nesse enquadramento: segura a distância um instante e depois solta o zoom
function C.settle(root: BasePart)
	local lp, cam = Players.LocalPlayer, workspace.CurrentCamera
	lp.CameraMinZoomDistance = 27
	RunService.RenderStepped:Wait()
	if cam.CameraType == Enum.CameraType.Custom then cam.CFrame = C.home(root) end
	task.wait(0.6)
	lp.CameraMinZoomDistance = 12
end
-- Cenas curtas no mundo. Uma de cada vez: a nova toma a câmera da anterior sem corte, e C.back devolve ao jogador.
C.subject = Vector3.zero -- o que a cena está mostrando (o Cutaway abre caminho até aqui)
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
	film(0.45, function(dt) at = at:Lerp(mid(), 1 - math.exp(-6 * dt)) C.subject = at return view + at + arm end)
end
-- mostra um lugar do mapa, bem devagar em volta dele
function C.show(pos: Vector3, dist: number)
	local t = 0
	C.subject = pos
	film(1.1, function(dt)
		t += dt
		return CFrame.lookAt(pos + CFrame.Angles(0, 0.25 - t * 0.05, 0):VectorToWorldSpace(Vector3.new(0, dist * 0.42, dist)), pos)
	end)
end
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
	lp.CameraMaxZoomDistance = 46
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
