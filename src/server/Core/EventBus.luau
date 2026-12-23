--!strict
-- Um canal por aviso do contrato. O sinal fica privado para impedir disparos por ouvintes.
local storage = game:GetService("ReplicatedStorage")
local Signal = require(storage.Packages.Signal)
local Trove = require(storage.Packages.Trove)
local events = require(storage.Shared.Events.EventBusContract).ServerEvents

local function channel<T...>(signal: Signal.Signal<T...>)
	local claimed = false

	-- O dono reserva uma vez no init e guarda a função mesmo ao desligar a mecânica.
	local function claim(): ((T...) -> ())?
		if claimed then
			return nil
		end
		claimed = true
		return function(...: T...)
			signal:Fire(...)
		end
	end

	local function listen(trove: Trove.Trove, callback: (T...) -> ())
		trove:Add(signal:Connect(callback))
	end

	return table.freeze({ claim = claim, listen = listen })
end

local networkTest: Signal.Signal<Player> = Signal.new()
return table.freeze({
	[events.NetworkTestRequested] = channel(networkTest),
})
