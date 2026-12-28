-- Colar em execute_luau (Client) com o jogo em Play: ouvido das falas, dos avisos e dos passos, e pernas de pessoa.
-- _G.__log (falas e textos de passo), _G.__msgs (recados do passo), _G.cw(lugar, folga, segundos), _G.toca(id, errar)
local RS = game.ReplicatedStorage
local lp = game.Players.LocalPlayer
if _G.__fala then _G.__fala:Disconnect() end
local t0 = os.clock()
_G.__log = {}
_G.__zera = function() t0 = os.clock() table.clear(_G.__log) end
local function put(s) table.insert(_G.__log, ("%5.1f %s"):format(os.clock() - t0, s)) end
_G.__put = put
_G.__fala = workspace.DescendantAdded:Connect(function(d)
	if d.Name ~= "Balloon" or not d:IsA("BillboardGui") then return end
	local a = os.clock()
	local who = d.Parent and d.Parent.Name or "?"
	task.defer(function()
		local l = d:FindFirstChildWhichIsA("TextLabel", true)
		local text = l and l.Text or "?"
		local i = #_G.__log + 1
		put("[" .. who .. "] " .. text)
		d.Destroying:Once(function() local e = _G.__log[i] if e then _G.__log[i] = e .. (" (%.1fs%s)"):format(os.clock() - a, if l and l.MaxVisibleGraphemes ~= -1 then ", CORTADA" else "") end end)
	end)
end)
_G.__tela = _G.__tela or {}
for _, c in _G.__tela do c:Disconnect() end table.clear(_G.__tela)
local function watch(g)
	if g.Name ~= "Steps" and g.Name ~= "Toasts" and g.Name ~= "StepAsk" and g.Name ~= "StepDie" then return end
	table.insert(_G.__tela, g.DescendantAdded:Connect(function(x) if x:IsA("TextLabel") then task.defer(function() if x.Text ~= "" and #x.Text > 1 then put("<" .. g.Name .. "> " .. x.Text) end end) end end))
end
for _, g in lp.PlayerGui:GetChildren() do watch(g) end
table.insert(_G.__tela, lp.PlayerGui.ChildAdded:Connect(watch))
local St = require(RS.Shared.Configs.Steps)
_G.__msgs = {}
if _G.__ouve then _G.__ouve:Disconnect() end
_G.__ouve = RS.Remotes:WaitForChild("Step").OnClientEvent:Connect(function(m)
	local s = {}
	for k, v in m do table.insert(s, k .. "=" .. (type(v) == "table" and table.concat(v, ",") or tostring(v))) end
	table.insert(_G.__msgs, ("%.1f %s"):format(os.clock() % 10000, table.concat(s, " ")))
	if m.what == "show" then _G.__seq = m.seq _G.__seqAt = os.clock() + (m.lead or 0) + #m.seq * (m.gap or 0.55) end
end)
_G.cw = function(to, tol, max)
	local ch = lp.Character
	local h, r = ch:FindFirstChildOfClass("Humanoid"), ch:FindFirstChild("HumanoidRootPart")
	local t = os.clock()
	while os.clock() - t < (max or 12) do
		if lp:GetAttribute("InBattle") then return false end
		local d = Vector3.new(to.X - r.Position.X, 0, to.Z - r.Position.Z)
		if d.Magnitude < (tol or 1.2) then h:MoveTo(r.Position) return true end
		h:MoveTo(Vector3.new(to.X, r.Position.Y, to.Z))
		task.wait(0.05)
	end
	return false
end
_G.pedra = function(id, i) local d = St.ById[id] return d.tune.stones[i] end
_G.toca = function(id, wrong)
	local d = St.ById[id]
	local seq = _G.__seq
	if not seq then return "sem sequência" end
	while os.clock() < _G.__seqAt + 0.6 do task.wait() end
	_G.__seq = nil
	for k, i in seq do
		local go = i
		if wrong and k == #seq then go = i % 4 + 1 end
		if not _G.cw(_G.pedra(id, go), 0.9, 6) then return "parei na " .. k end
		task.wait(0.35)
		_G.cw(d.tune.center, 1.5, 4)
	end
	return table.concat(seq, ",")
end
return "ouvindo"
