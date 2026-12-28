-- Colar em execute_luau (Server) com o jogo em Play: _G.dev(cenario, atributos, segundos), _G.passo(id, n, cansado),
-- _G.acaba(segundos) termina a luta de agora com um robô forte, _G.walk(lugar, velocidade) anda e para na hora se a luta começar
local RS = game.ReplicatedStorage
_G.St = require(RS.Shared.Configs.Steps)
_G.dev = function(nome, props, espera)
	for k, v in props or {} do RS:SetAttribute(k, v) end
	RS:SetAttribute("DevResult", nil)
	RS:SetAttribute("DevRun", nil)
	task.wait(0.25)
	RS:SetAttribute("DevRun", nome)
	local t = os.clock()
	while RS:GetAttribute("DevResult") == nil and os.clock() - t < (espera or 6) do task.wait(0.1) end
	return tostring(RS:GetAttribute("DevResult"))
end
_G.passo = function(id, n, tired) return _G.dev("passo", { FxStep = id, FxStepN = n or 0, FxStepTired = tired == true }) end
_G.acaba = function(secs) return _G.dev("joga", { FxP = 0.97, FxThink = 0.12 }, secs or 120) end
_G.walk = function(to, speed)
	local pl = game.Players:GetPlayers()[1]
	local ch = pl.Character
	local r = ch.HumanoidRootPart
	speed = speed or 40
	local t = os.clock()
	while os.clock() - t < 60 do
		if pl:GetAttribute("InBattle") then return "luta" end
		local p = r.Position
		local d = Vector3.new(to.X - p.X, 0, to.Z - p.Z)
		if d.Magnitude < 1 then return "cheguei" end
		local dt = task.wait()
		if pl:GetAttribute("InBattle") then return "luta" end
		local np = r.Position + d.Unit * math.min(d.Magnitude, speed * dt)
		ch:PivotTo(CFrame.lookAt(np, np + d.Unit))
	end
	return "tempo"
end
return "pronto"
