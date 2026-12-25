--!strict
-- Chaves com o jogo no ar: o dono muda "Flag_<nome>" no painel (Creator Hub > Configs) e, em cerca de um minuto, todos os servidores seguem.
-- Valor do painel ganha do valor de fábrica (Configs/Flags). Tirou do painel, volta o de fábrica. Painel fora do ar: fica como está.
local RS = game:GetService("ReplicatedStorage")
local Flags = require(RS.Shared.Configs.Flags)
local F = {}
local fromPanel: { [string]: boolean } = {} -- quais nomes o painel já mandou (só esses voltam sozinhos ao valor de fábrica)

-- get(chave) devolve o valor do painel ou nil. Devolve quantas chaves mudaram.
function F.apply(get: (string) -> any): number
	local n = 0
	for name in Flags.Defaults do
		local v = get("Flag_" .. name)
		local before = Flags.isOn(name)
		-- só verdadeiro ou falso conta; número ou texto por engano não liga nem desliga nada
		if type(v) == "boolean" then
			fromPanel[name] = true
			Flags.set(name, v)
		elseif fromPanel[name] then
			fromPanel[name] = nil
			Flags.set(name, nil)
		end
		if Flags.isOn(name) ~= before then n += 1 end
	end
	return n
end

function F.start()
	-- nunca segura o carregamento do servidor: sem o painel, valem as chaves de fábrica
	task.spawn(function()
		local wait = 10
		local snap: any = nil
		while not snap do
			local ok, res = pcall(function() return (game:GetService("ConfigService") :: any):GetConfigAsync() end)
			if ok and res then snap = res else
				task.wait(wait)
				wait = math.min(wait * 2, 300)
			end
		end
		local function read()
			local ok, err = pcall(function() F.apply(function(k) return snap:GetValue(k) end) end)
			if not ok then warn("[FlagSync] " .. tostring(err)) end
		end
		read()
		snap.UpdateAvailable:Connect(function()
			local ok = pcall(function() snap:Refresh() end)
			if ok then read() end
		end)
	end)
end
return F
