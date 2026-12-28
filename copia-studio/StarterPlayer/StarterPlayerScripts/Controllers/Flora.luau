--!strict
-- Grama, flores, pedrinhas e cogumelos em volta do jogador, só no cliente. As peças são reaproveitadas conforme ele anda:
-- o mapa inteiro parece plantado e o celular carrega sempre a mesma quantia. A grama balança com o vento e abre caminho para quem passa.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local W = require(RS.Shared.Configs.World)
local Finds = require(RS.Shared.Configs.Finds)
local Wanted = require(RS.Shared.Configs.Wanted)
local Steps = require(RS.Shared.Configs.Steps)
local Sense = require(script.Parent.Parent.Lib.WorldSense)
local F = {}
local rgb = Color3.fromRGB
local CELL = 4
local GRASS: { [string]: { Color3 } } = {
	grass = { rgb(104, 158, 86), rgb(142, 194, 104) }, meadow = { rgb(132, 180, 86), rgb(186, 214, 108) }, forest = { rgb(62, 116, 78), rgb(100, 154, 88) },
	ruins = { rgb(124, 112, 88), rgb(156, 140, 104) }, peak = { rgb(98, 112, 130), rgb(134, 146, 166) }, burrow = { rgb(112, 92, 66), rgb(142, 116, 80) },
}
local PETALS = { rgb(250, 120, 130), rgb(252, 208, 92), rgb(246, 246, 250), rgb(168, 132, 236), rgb(110, 176, 244) }
-- quanto de cada região é ocupado, e quanto disso é flor
local DENSITY: { [string]: { number } } = { grass = { 0.5, 0.12 }, meadow = { 0.85, 0.5 }, forest = { 0.55, 0.06 }, ruins = { 0.2, 0 }, peak = { 0.14, 0 }, burrow = { 0.16, 0 } }
type Clump = { parts: { Part }, base: { CFrame }, pos: Vector3, tall: boolean, phase: number }
local live: { [string]: Clump } = {}
local free: { Clump } = {}
local folder: Folder
local AWAY = CFrame.new(0, -500, 0)

local function hash(x: number, z: number, k: number): number return (math.sin(x * 12.9898 + z * 78.233 + k * 37.719) * 43758.5453) % 1 end
local function newClump(): Clump
	local parts = {}
	for i = 1, 3 do
		local p = Instance.new("Part")
		p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
		p.Material = Enum.Material.Plaster p.CFrame = AWAY p.Parent = folder
		parts[i] = p
	end
	return { parts = parts, base = { AWAY, AWAY, AWAY }, pos = Vector3.zero, tall = false, phase = 0 }
end
local function set(c: Clump, i: number, cf: CFrame, x: number, y: number, z: number, color: Color3)
	local p = c.parts[i]
	p.Size = Vector3.new(x, y, z)
	p.Color = color
	c.base[i] = cf * CFrame.new(0, y / 2, 0)
	p.CFrame = c.base[i]
end
local function plant(cx: number, cz: number): Clump?
	local x, z = (cx + 0.15 + hash(cx, cz, 1) * 0.7) * CELL, (cz + 0.15 + hash(cx, cz, 2) * 0.7) * CELL
	local b = W.biome(x, z)
	if b == "grass" and W.biome(x, z, 24) == "peak" then b = "peak" end -- a beira da subida já é seca: nada de flor ao lado da neve
	local d = DENSITY[b]
	if not d or hash(cx, cz, 3) > d[1] or x * x + (z - 10) ^ 2 < 54 * 54 or W.pathGap(x, z) < 1.4 or Finds.close(x, z, 3) or Wanted.close(x, z, 5) or Steps.close(x, z, 3) then return nil end
	for _, q in W.Bosses do if (x - q.pos.X) ^ 2 + (z - q.pos.Z) ^ 2 < 34 * 34 then return nil end end
	for _, q in W.Fires do if (x - q.pos.X) ^ 2 + (z - q.pos.Z) ^ 2 < 36 then return nil end end
	local c = table.remove(free) or newClump()
	local at = CFrame.new(x, 0.44, z) * CFrame.Angles(0, hash(cx, cz, 4) * 6.28, 0)
	c.pos, c.phase, c.tall = at.Position, hash(cx, cz, 5) * 6.28, true
	local g = GRASS[b]
	local kind = hash(cx, cz, 6)
	local s = 0.8 + hash(cx, cz, 7) * 0.7
	if kind < d[2] then
		local col = PETALS[math.floor(hash(math.floor(cx / 5), math.floor(cz / 5), 8) * #PETALS) + 1] -- canteiros: flores vizinhas têm a mesma cor
		set(c, 1, at, 0.18, 1.1 * s, 0.18, g[1])
		set(c, 2, at * CFrame.new(0, 1 * s, 0), 0.75, 0.4, 0.75, col)
		set(c, 3, at * CFrame.new(0, 1.25 * s, 0), 0.32, 0.3, 0.32, if col == PETALS[2] then rgb(196, 108, 60) else rgb(255, 232, 140))
	elseif kind > 0.95 then
		c.tall = false
		if b == "forest" then
			set(c, 1, at, 0.3, 0.6, 0.3, rgb(240, 230, 210)) set(c, 2, at * CFrame.new(0, 0.5, 0), 0.95, 0.4, 0.95, rgb(220, 92, 82)) set(c, 3, at * CFrame.new(0.15, 0.85, 0.1), 0.28, 0.12, 0.28, rgb(255, 246, 236))
		else
			set(c, 1, at, 0.9, 0.45, 0.7, rgb(150, 146, 156)) set(c, 2, at * CFrame.new(0.6, 0, 0.4), 0.5, 0.3, 0.5, rgb(126, 122, 136)) set(c, 3, at * CFrame.new(-0.5, 0, 0.5), 0.35, 0.22, 0.4, rgb(170, 166, 174))
		end
	else
		for i = 1, 3 do
			local a = i * 2.1
			set(c, i, at * CFrame.new(math.cos(a) * 0.32, 0, math.sin(a) * 0.32) * CFrame.Angles(math.sin(a) * 0.22, 0, -math.cos(a) * 0.22), 0.26, (0.8 + hash(cx, cz, 8 + i) * 0.8) * s, 0.26, g[1]:Lerp(g[2], hash(cx, cz, 11 + i)))
		end
	end
	return c
end

function F.start()
	folder = Instance.new("Folder")
	folder.Name = "Flora"
	folder.Parent = workspace
	local lp = Players.LocalPlayer
	local full = if UserInputService.PreferredInput == Enum.PreferredInput.Touch then 30 else 50
	local radius, slack = full, 8 -- slack: folga antes de recolher uma planta que ficou para trás
	local lastX, lastZ = math.huge, math.huge
	-- "Menos efeitos": metade da área plantada, na hora. O que sobra é apagado, não só escondido
	Sense.onLess(function(less)
		radius, slack = if less then math.floor(full * 0.7) else full, if less then 1 else 8
		lastX, lastZ = math.huge, math.huge
		if less then
			task.delay(0.5, function()
				if not Sense.less() then return end
				for i = #free, 1, -1 do for _, q in free[i].parts do q:Destroy() end free[i] = nil end
			end)
		end
	end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 1 / 24 then return end
		acc = 0
		local root = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root or lp:GetAttribute("Arena") then return end
		local p = root.Position
		if math.abs(p.X - lastX) + math.abs(p.Z - lastZ) > CELL then
			lastX, lastZ = p.X, p.Z
			for key, c in live do
				if (c.pos.X - p.X) ^ 2 + (c.pos.Z - p.Z) ^ 2 > (radius + slack) ^ 2 then
					live[key] = nil
					for _, q in c.parts do q.CFrame = AWAY end
					table.insert(free, c)
				end
			end
			local n = math.ceil(radius / CELL)
			local cx, cz = math.floor(p.X / CELL), math.floor(p.Z / CELL)
			for x = cx - n, cx + n do
				for z = cz - n, cz + n do
					if (x - cx) ^ 2 + (z - cz) ^ 2 <= n * n then
						local key = x .. "," .. z
						if live[key] == nil then
							local c = plant(x, z)
							if c then live[key] = c end
						end
					end
				end
			end
		end
		-- vento e passagem
		local wind = ({ Wind = 2, Rain = 1.5, Storm = 3 })[RS:GetAttribute("Weather") or ""] or 1
		local t = os.clock()
		local ps, cfs = {}, {}
		for _, c in live do
			if not c.tall then continue end
			local dx, dz = c.pos.X - p.X, c.pos.Z - p.Z
			local d2 = dx * dx + dz * dz
			if d2 > 30 * 30 then continue end
			local bx, bz = math.sin(t * 1.7 + c.phase + c.pos.X * 0.12) * 0.07 * wind + 0.04 * wind, math.cos(t * 1.3 + c.phase) * 0.04 * wind
			if d2 < 10 and d2 > 0.01 and math.abs(p.Y - c.pos.Y) < 6 then
				local k = (1 - math.sqrt(d2) / 3.2) * 0.95 / math.sqrt(d2)
				bx += dx * k bz += dz * k
			end
			-- inclina em torno do pé da planta
			local foot = CFrame.new(c.pos)
			local tilt = foot * CFrame.Angles(bz, 0, -bx) * foot:Inverse()
			for i = 1, 3 do table.insert(ps, c.parts[i]) table.insert(cfs, tilt * c.base[i]) end
		end
		if #ps > 0 then workspace:BulkMoveTo(ps, cfs, Enum.BulkMoveMode.FireCFrameChanged) end
	end)
end
return F
