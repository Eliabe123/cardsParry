--!strict
type Service = { init: (() -> ())?, start: (() -> ())? }
local services: { Service } = {}

local function discover(folder: Instance?)
	if not folder then
		return
	end
	for _, child in folder:GetChildren() do
		if child:IsA("ModuleScript") then
			local service: Service = require(child)
			table.insert(services, service)
		end
	end
end

discover(script.Core)
discover(script:FindFirstChild("Plugins"))

for _, service in services do
	if service.init then
		service.init()
	end
end
for _, service in services do
	if service.start then
		service.start()
	end
end
