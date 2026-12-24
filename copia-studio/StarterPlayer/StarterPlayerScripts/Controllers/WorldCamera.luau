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
function C.start()
	local lp = Players.LocalPlayer
	local cam = workspace.CurrentCamera
	cam.FieldOfView = C.FOV
	lp.CameraMaxZoomDistance = 46
	local function framed(char: Model)
		local root = char:WaitForChild("HumanoidRootPart", 10) :: BasePart?
		if not root then return end
		C.settle(root)
	end
	if lp.Character then task.spawn(framed, lp.Character) end
	lp.CharacterAdded:Connect(framed)
end
return C
