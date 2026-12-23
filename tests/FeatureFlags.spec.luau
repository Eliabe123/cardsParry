--!strict
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local igual = require("./apoio").igual

return function()
	local values: { [string]: unknown } =
		{ Shop = true, VIP = true, BackpackPlus = true, Save = true, Combat = true }
	local snapshot = { UpdateAvailable = {} }
	local broken = false
	local refreshed = false
	function snapshot:GetValue(key)
		if values[key] == "error" then
			error("leitura")
		end
		return values[key]
	end
	function snapshot:Refresh()
		assert(not broken)
		refreshed = true
	end
	local update: (() -> ())? = nil
	local trove = {}
	function trove:Connect(signal, callback)
		assert(signal == snapshot.UpdateAvailable and not update)
		update = callback
	end
	function trove:Destroy()
		update = nil
	end
	local services = {
		ConfigService = {
			GetConfigAsync = function()
				assert(not broken)
				return snapshot
			end,
		},
		ReplicatedStorage = {
			Packages = { Trove = {
				new = function()
					return trove
				end,
			} },
		},
	}
	local flags = luau.load(fs.readFile("src/server/Core/FeatureFlags.luau"), {
		environment = {
			game = {
				GetService = function(_, name)
					return assert(services[name])
				end,
			},
			require = function(module)
				return module
			end,
		},
	})()
	local function change()
		local notify = assert(update)
		notify()
	end
	igual(flags.enabled("Shop"), false, "antes de carregar")
	broken = true
	flags.init()
	igual(flags.enabled("Shop"), false, "sem ConfigService")
	flags.destroy()
	broken = false
	flags.init()
	igual(flags.enabled("Shop"), true, "loja explicitamente ligada")
	igual(flags.enabled("BackpackPlus"), true, "Mochila+ independente")
	igual(flags.enabled("VIP"), true, "passe ligado")
	igual(flags.enabled("DoubleLoot"), false, "passe ausente")
	igual(flags.enabled("Save"), false, "save fora das chaves")
	igual(flags.enabled("Combat"), false, "luta fora das chaves")
	igual(flags.enabled("NetworkTest"), true, "teste disponível")
	values.NetworkTest = false
	values.Shop = "error"
	change()
	igual(refreshed, true, "atualizou a configuração")
	igual(flags.enabled("NetworkTest"), false, "desliga na sessão")
	igual(flags.enabled("Capture"), true, "captura independente")
	igual(flags.enabled("Shop"), false, "erro de leitura fecha loja")
	values.Shop = true
	values.VIP = "true"
	change()
	igual(flags.enabled("VIP"), false, "texto não libera passe")
	broken = true
	change()
	igual(flags.enabled("Shop"), false, "falha de atualização revoga loja")
	igual(flags.enabled("NetworkTest"), false, "falha preserva desligamento")
	broken = false
	values.NetworkTest = true
	change()
	igual(flags.enabled("NetworkTest"), true, "religa na sessão")
	flags.destroy()
	igual(update == nil, true, "sem ouvinte após encerrar")
	igual(flags.enabled("Shop"), false, "sem autorização antiga")
end
