--!strict
-- Pavio, o companheiro: flutua ao lado da pessoa, aponta o caminho indo à frente e comenta o que acontece (falas em Configs/Pavio).
-- Só existe na tela de cada um: não bate em nada, não pesa no servidor e some em luta, cena, conversa e menu.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Fire = require(Lib.PixelFlame)
local Balloon = require(Lib.Balloon)
local Text = require(RS.Shared.Configs.Text)
local Flags = require(RS.Shared.Configs.Flags)
local P = require(RS.Shared.Configs.Pavio)
local J = require(RS.Shared.Configs.Journey)
local W = require(RS.Shared.Configs.World)
local R = require(RS.Shared.Logic.JourneyRules)
local Net = require(RS.Shared.NetClient)
local Data = require(script.Parent.DataController)
local Interact = require(script.Parent.Interact)
local Hud = require(script.Parent.WorldHud)
local Lume = require(script.Parent.LumeController)
local M = {}
local lp = Players.LocalPlayer
local rng = Random.new()
local SIDE, AHEAD, UP = 2.7, 4.2, 1.7 -- passos: ao lado, à frente quando há objetivo, acima do meio do corpo
local GROW = { [0] = 1, 1.16, 1.32, 1.5 } -- tamanho por chama acesa
local IDLE = 40 -- segundos parado até ele puxar assunto
local body: Part
local bb: BillboardGui
local eyes: { Frame } = {}
local pos: Vector3? = nil
local lastSaid, sinceMove, spot = 0, 0, Vector3.zero
local said: { [string]: number } = {}
local queue: string? = nil
local scent: Vector3? = nil -- o faro: onde está o que ele sentiu (FindsController)
local lean: Frame -- a chama inteira, que se inclina para lá
-- o passo da vez pode mandar nele (StepWorld): (pessoa, onde ele está, segundos) -> para onde ir agora. nil = fica do lado dela, como sempre
M.lead = nil :: ((Vector3, Vector3?, number) -> Vector3?)?
local hush = 0 -- até quando outra pessoa está falando

local function rootPos(): Vector3?
	local r = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return if r then r.Position else nil
end
local function flat(a: Vector3, b: Vector3): number return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude end

-- o desenho: chama com dois olhos, um toco de barbante e um pé de cera
local function draw(stage: number)
	bb:ClearAllChildren()
	table.clear(eyes)
	lean = UI.frame(bb, { Name = "Lean", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	local k = GROW[stage] or 1
	bb.Size = UDim2.fromScale(1.7 * k, 2.5 * k)
	local wax = Color3.fromRGB(244, 232, 206)
	UI.frame(lean, { Size = UDim2.fromScale(0.5, 0.12), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), BackgroundColor3 = wax, ZIndex = 1 })
	UI.frame(lean, { Size = UDim2.fromScale(0.3, 0.07), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.44, 0.89), BackgroundColor3 = wax:Lerp(Color3.new(1, 1, 1), 0.5), ZIndex = 1 })
	UI.frame(lean, { Size = UDim2.fromScale(0.12, 0.2), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.86), BackgroundColor3 = Color3.fromRGB(58, 42, 52), ZIndex = 2 })
	local colors = { Fire.WARM[1], Fire.WARM[2], Fire.WARM[3] }
	if stage > 0 then colors[1] = J.Flames[stage].colors[1] end
	Fire.ui(lean, UDim2.fromScale(1, 0.74), UDim2.fromScale(0, 0), colors, 3)
	for _, x in { 0.34, 0.58 } do
		table.insert(eyes, UI.frame(lean, { Size = UDim2.fromScale(0.1, 0.13), Position = UDim2.fromScale(x, 0.47), BackgroundColor3 = Color3.fromRGB(52, 26, 34), ZIndex = 9 }))
	end
end

-- pode falar agora?
local function free(): boolean
	return bb.Enabled and not Interact.blocked() and lp:GetAttribute("Telling") == nil and lp:GetAttribute("Naming") == nil and lp:GetAttribute("Cinema") == nil
		and lp:GetAttribute("StepParty") == nil -- na festa de um passo a vez é de quem foi ajudado
end
-- o que ele sente no mapa (nil = nada): brilha mais e inclina a chama para lá. Quem procura é o FindsController
function M.sense(at: Vector3?) scent = at end
-- onde ele está na tela agora (nil = não está)
function M.where(): Vector3? return pos end
-- outra fala está na tela: ele espera a vez
function M.hold(secs: number) hush = math.max(hush, os.clock() + secs) end
-- quem fala por ele (nil = não está à vista, ou a pessoa pediu silêncio)
function M.mouth(): BasePart? return if body and bb.Enabled and Data.settings().quietGuide ~= true then body else nil end
function M.say(why: string): boolean?
	local e = P.When[why]
	if not e or not Flags.isOn("Pavio") or Data.settings().quietGuide == true or (e.once and said[why]) then return false end
	if not free() then if e.first then queue = why end return false end
	local now = os.clock()
	if now < hush then if e.first then queue = why end return false end
	if Balloon.busy(body) and not e.first then return false end
	if not e.first and now - lastSaid < P.Gap then return false end
	if e.first and now - lastSaid < 3 then queue = why return false end
	said[why] = (said[why] or 0) + 1
	lastSaid = now
	Balloon.say(body, Text.pick(e.lines[(said[why] - 1) % #e.lines + 1]), { lift = 2.2, pitch = P.Pitch, color = Fire.WARM[2] })
	return true
end

local function watch()
	local s, me = Data.slot(), rootPos()
	if not s or not me or s.tutorialDone ~= true then return end
	if queue and free() and os.clock() - lastSaid >= 3 then local q = queue queue = nil M.say(q :: string) end
	local lit = R.lit(s)
	if lit == 0 and flat(me, J.Pos) < 40 then M.say("arrive") end
	for _, h in J.Houses do if lit < h.flame and flat(me, h.pos) < 20 then M.say("gray") break end end
	if R.carrying(s) and (said.carry == nil or os.clock() - lastSaid > 45) then M.say("carry") end
	local zone = Hud.zone(me)
	if zone == "lair" then
		for id, b in W.Bosses do if flat(me, b.pos) < 38 and (s.stats.bossWins[id] or 0) < 1 and not said["at_" .. id] then said["at_" .. id] = 1 M.say("lair") end end
	elseif zone and P.When[zone] then M.say(zone) end
	-- parado há um tempo, sem nada na tela
	if flat(me, spot) > 2 then spot = me sinceMove = os.clock() elseif os.clock() - sinceMove > IDLE and lp:GetAttribute("Resting") == nil then sinceMove = os.clock() M.say("idle") end
end

function M.start()
	body = Instance.new("Part")
	body.Name = "Pavio"
	body.Anchored = true body.CanCollide = false body.CanQuery = false body.CanTouch = false body.CastShadow = false body.Transparency = 1
	body.Size = Vector3.one
	bb = Instance.new("BillboardGui")
	bb.Name = "PavioFace" bb.LightInfluence = 0 bb.Brightness = 1.25 bb.MaxDistance = 90 bb.Adornee = body bb.Enabled = false bb.Parent = body
	local light = Instance.new("PointLight") light.Color = Fire.WARM[2] light.Range = 13 light.Brightness = 0.9 light.Enabled = false light.Parent = body
	body.Parent = workspace
	draw(Lume.stage())
	Lume.onChange(function(n: number)
		draw(n)
		if n > 0 and pos then task.wait(1.5) M.say("home" .. n) end
	end)
	RS:GetAttributeChangedSignal("Weather"):Connect(function()
		local w = RS:GetAttribute("Weather")
		M.say(if w == "Rain" then "rain" elseif w == "Storm" then "storm" else "dry")
	end)
	RS:GetAttributeChangedSignal("Night"):Connect(function() if RS:GetAttribute("Night") == true then M.say("night") end end)
	Net.on("CombatEnded", function(d)
		if d.captured then task.delay(3, function() M.say("capture") end)
		elseif d.win then task.delay(3, function() M.say("win") end)
		elseif d.result ~= "Escaped" then queue = "lose" end -- ela foi embora: ninguém perdeu, ninguém precisa de consolo
	end)
	local level = nil :: number?
	Data.onChange(function()
		local s = Data.slot()
		if not s then return end
		if level and s.trainer.level > level then task.delay(4, function() M.say("level") end) end
		level = s.trainer.level
	end)
	task.spawn(function() while true do task.wait(0.5) local ok, err = pcall(watch) if not ok then warn("[Pavio] " .. tostring(err)) task.wait(5) end end end)
	local blink = os.clock() + 2
	RunService.RenderStepped:Connect(function(dt)
		local me = rootPos()
		local cam = workspace.CurrentCamera
		local s = Data.slot()
		local on = me ~= nil and s ~= nil and s.tutorialDone == true and Flags.isOn("Pavio") and lp:GetAttribute("InBattle") == nil and lp:GetAttribute("Arena") == nil
		if bb.Enabled ~= on then bb.Enabled = on light.Enabled = on if not on then Balloon.hush(body, true) pos = nil end end
		if not on or not me or not cam then return end
		local now = os.clock()
		local goal = Hud.target()
		local right = Vector3.new(cam.CFrame.RightVector.X, 0, cam.CFrame.RightVector.Z)
		local want = me + right.Unit * SIDE
		if goal and flat(goal, me) > 14 then
			local to = Vector3.new(goal.X - me.X, 0, goal.Z - me.Z).Unit
			want = me + to * AHEAD + right.Unit * 1.1
		end
		-- faro: puxa um pouco para o lado do achado, com a chama inclinada e a luz mais forte
		local side = 0
		if scent then
			local to = Vector3.new(scent.X - me.X, 0, scent.Z - me.Z)
			if to.Magnitude > 1 then want += to.Unit * 1.4 side = to.Unit:Dot(right.Unit) end
		end
		lean.Rotation += (side * (26 + math.sin(now * 5) * 5) - lean.Rotation) * (1 - math.exp(-6 * dt))
		light.Brightness = if scent then 1.9 + math.sin(now * 5) * 0.35 else 0.9
		light.Range = if scent then 18 else 13
		want += Vector3.new(0, UP + math.sin(now * 2.6) * 0.28, 0)
		local cur = pos or (want + Vector3.new(0, 4, 0))
		local led = if M.lead then M.lead(me, pos, dt) else nil
		if led then want = led elseif (cur - want).Magnitude > 45 then cur = want + Vector3.new(0, 4, 0) end -- a pessoa foi para longe de uma vez
		cur = cur:Lerp(want, 1 - math.exp((if led then -30 else -4.2) * dt))
		pos = cur
		body.Position = cur
		-- pisca e olha para onde vai
		if now > blink then blink = now + 2.2 + rng:NextNumber() * 2.6 for _, e in eyes do e.Size = UDim2.fromScale(0.1, 0.03) end task.delay(0.11, function() for _, e in eyes do if e.Parent then e.Size = UDim2.fromScale(0.1, 0.13) end end end) end
		local look = math.clamp((want - cur):Dot(right.Unit) * 0.12, -0.07, 0.07)
		for i, e in eyes do e.Position = UDim2.fromScale((if i == 1 then 0.34 else 0.58) + look, 0.47) end
	end)
end
return M
