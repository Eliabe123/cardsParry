--!strict
-- Fogo em pixel: colunas que sobem e descem em degraus, no mesmo traço dos personagens. Serve fogueira, braseiro e forja.
local RunService = game:GetService("RunService")
local M = {}
local SHAPE = { 0.22, 0.5, 0.78, 1, 0.86, 0.55, 0.26 }
local N = #SHAPE
type Fire = { bb: Instance, part: BasePart?, cols: { { Frame } }, seed: number }
local list: { Fire } = {}
local running = false

local function draw(f: Fire, now: number)
	for i, layers in f.cols do
		local wob = 0.76 + 0.15 * math.sin(now * 8 + i * 1.9 + f.seed) + 0.13 * math.sin(now * 13.7 + i * 3.1 + f.seed * 2)
		for k, q in layers do
			local h = math.max(0, SHAPE[i] * wob * (1.2 - k * 0.3) - (if k == 3 and (i < 3 or i > 5) then 1 else 0))
			q.Size = UDim2.fromScale(1 / N + 0.004, math.floor(h * 10 + 0.5) / 10)
		end
	end
end
local function light(bb: Instance, part: BasePart?, colors: { Color3 }, z: number?)
	local cols = {}
	for i = 1, N do
		local layers = {}
		for k, c in colors do
			local q = Instance.new("Frame")
			q.BorderSizePixel = 0 q.BackgroundColor3 = c q.AnchorPoint = Vector2.new(0, 1) q.ZIndex = (z or 0) + k q.Position = UDim2.fromScale((i - 1) / N, 1) q.Parent = bb
			layers[k] = q
		end
		cols[i] = layers
	end
	local f: Fire = { bb = bb, part = part, cols = cols, seed = math.random() * 10 }
	draw(f, os.clock())
	table.insert(list, f)
	if not running then
		running = true
		local acc = 0
		RunService.Heartbeat:Connect(function(dt)
			acc += dt
			if acc < 0.09 then return end
			acc = 0
			local cam = workspace.CurrentCamera
			local now = os.clock()
			for i = #list, 1, -1 do
				local e = list[i]
				local p = e.part
				if not e.bb:IsDescendantOf(game) or (p and not p:IsDescendantOf(workspace)) then e.bb:Destroy() table.remove(list, i)
				elseif not p or (cam and (cam.CFrame.Position - p.Position).Magnitude < 170) then draw(e, now) end
			end
		end)
	end
end
-- no mundo: w e h em studs; colors = de fora para dentro
function M.attach(part: BasePart, w: number, h: number, lift: number, colors: { Color3 }): BillboardGui
	local bb = Instance.new("BillboardGui")
	bb.Name = "PixelFlame"
	bb.Size = UDim2.fromScale(w, h) bb.StudsOffsetWorldSpace = Vector3.new(0, h / 2 + lift, 0) bb.LightInfluence = 0 bb.Brightness = 1.3 bb.MaxDistance = 260
	bb.Adornee = part
	bb.Parent = part
	light(bb, part, colors)
	return bb
end
-- na tela: atrás de uma letra ou de um ícone (some junto com o quadro)
function M.ui(parent: Instance, size: UDim2, pos: UDim2, colors: { Color3 }, z: number?): Frame
	local f = Instance.new("Frame")
	f.Name = "PixelFlame" f.BackgroundTransparency = 1 f.BorderSizePixel = 0 f.Size = size f.Position = pos f.ZIndex = z or 1
	f.Parent = parent
	light(f, nil, colors, z)
	return f
end
M.VIOLET = { Color3.fromRGB(122, 44, 214), Color3.fromRGB(206, 110, 255), Color3.fromRGB(255, 226, 255) }
M.WARM = { Color3.fromRGB(226, 74, 34), Color3.fromRGB(255, 154, 48), Color3.fromRGB(255, 236, 150) }
return M
