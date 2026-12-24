--!strict
-- Só no Studio. Executa cenários de teste dentro do servidor real e devolve o resultado em atributos.
-- Uso (de fora): RS:SetAttribute("DevRun", "nome")  ->  lê RS:GetAttribute("DevResult")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Registry = require(script.Parent.Parent.Core.Registry)
local M = {}
function M.start()
	if not RunService:IsStudio() then return end
	local tests = script.Parent.Parent.Tests
	RS:GetAttributeChangedSignal("DevRun"):Connect(function()
		local name = RS:GetAttribute("DevRun")
		if type(name) ~= "string" or name == "" then return end
		RS:SetAttribute("DevRun", "")
		task.spawn(function()
			local mod = tests:FindFirstChild("Scenarios")
			local ok, res
			if not mod then ok, res = false, "sem Scenarios" else
				local c = mod:Clone() c.Parent = tests
				local rok, S = pcall(require, c)
				c:Destroy()
				if not rok then ok, res = false, tostring(S)
				elseif type(S[name]) ~= "function" then ok, res = false, "cenário inexistente: " .. name
				else ok, res = pcall(S[name], Registry, game.Players:GetPlayers()[1]) end
			end
			local enc = HttpService:JSONEncode({ ok = ok, name = name, res = if ok then res else tostring(res) })
			RS:SetAttribute("DevResult", enc)
			RS:SetAttribute("DevDone", (RS:GetAttribute("DevDone") or 0) + 1)
		end)
	end)
	RS:SetAttribute("DevBridge", true)
end
return M
