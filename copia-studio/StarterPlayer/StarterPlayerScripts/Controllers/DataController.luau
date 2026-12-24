--!strict
-- Guarda o que o servidor mostra do save do jogador e avisa quem quiser saber das mudanças.
local RS = game:GetService("ReplicatedStorage")
local Net = require(RS.Shared.NetClient)
local Text = require(RS.Shared.Configs.Text)
local Sfx = require(script.Parent.Parent.Lib.Sfx)
local D = {}
D.snapshot = nil :: any
local listeners: { (any) -> () } = {}
function D.get(): any return D.snapshot end
function D.slot(): any return D.snapshot and D.snapshot.slot end
function D.settings(): any return D.snapshot and D.snapshot.account.settings or { language = Text.of(game:GetService("Players").LocalPlayer.LocaleId), reducedShake = false, reducedFlash = false, assisted = false }
end
function D.onChange(fn: (any) -> ()): () -> ()
	table.insert(listeners, fn)
	if D.snapshot then task.spawn(fn, D.snapshot) end
	return function() local i = table.find(listeners, fn) if i then table.remove(listeners, i) end end
end
function D.start()
	Text.lang = Text.of(game:GetService("Players").LocalPlayer.LocaleId) -- até o save chegar
	task.defer(function() Net.fire("RequestSnapshot", true) end)
	Net.on("DataSnapshot", function(s)
		D.snapshot = s
		local st = s and s.account and s.account.settings
		if st then
			Text.lang = st.language or "pt"
			Sfx.volume = st.sfxVolume or 0.8
			Sfx.music = st.musicVolume or 0.7
		end
		for _, fn in table.clone(listeners) do task.spawn(fn, s) end
	end)
end
return D
