--!strict
type Component = { init: (() -> ())?, start: (() -> ())? }
local components: { Component } = {}

local function discover(folder: Instance)
	for _, child in folder:GetChildren() do
		if child:IsA("ModuleScript") then
			local component: Component = require(child)
			table.insert(components, component)
		end
	end
end

discover(script.Controllers)
discover(script.UI)
for _, component in components do
	if component.init then
		component.init()
	end
end
for _, component in components do
	if component.start then
		component.start()
	end
end
