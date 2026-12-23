--!strict
-- Câmera do mundo: mais longe e com menos distorção, para o mapa parecer uma maquete e os personagens não esticarem nas pontas da tela.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local C = {}
C.FOV = 48
function C.start()
	local lp = Players.LocalPlayer
	local cam = workspace.CurrentCamera
	cam.FieldOfView = C.FOV
	lp.CameraMaxZoomDistance = 46
	local function framed(char: Model)
		local root = char:WaitForChild("HumanoidRootPart", 10) :: BasePart?
		if not root then return end
		lp.CameraMinZoomDistance = 27 -- segura a distância inicial e depois solta
		RunService.RenderStepped:Wait()
		if cam.CameraType == Enum.CameraType.Custom then cam.CFrame = CFrame.lookAt(root.Position + Vector3.new(0, 11, 25), root.Position + Vector3.new(0, 2, 0)) end
		task.wait(0.6)
		lp.CameraMinZoomDistance = 12
	end
	if lp.Character then task.spawn(framed, lp.Character) end
	lp.CharacterAdded:Connect(framed)
end
return C
