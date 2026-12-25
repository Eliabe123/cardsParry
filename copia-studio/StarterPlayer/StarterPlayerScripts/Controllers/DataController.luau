--!strict
-- Guarda o que o servidor mostra do save do jogador e avisa quem quiser saber das mudanças.
local RS = game:GetService("ReplicatedStorage")
local Net = require(RS.Shared.NetClient)
local Text = require(RS.Shared.Configs.Text)
local Sfx = require(script.Parent.Parent.Lib.Sfx)
local UI = require(script.Parent.Parent.Lib.UI)
local CardFace = require(script.Parent.Parent.Lib.CardFace)
local Cosmetics = require(RS.Shared.Configs.Cosmetics)
local D = {}
D.snapshot = nil :: any
local listeners: { (any) -> () } = {}
function D.get(): any return D.snapshot end
function D.slot(): any return D.snapshot and D.snapshot.slot end
function D.account(): any return D.snapshot and D.snapshot.account end
function D.settings(): any return D.snapshot and D.snapshot.account.settings or { language = Text.of(game:GetService("Players").LocalPlayer.LocaleId), shake = 1, reducedFlash = false, assisted = false, textScale = 1, swapSides = false, lowFx = false }
end
function D.onChange(fn: (any) -> ()): () -> ()
	table.insert(listeners, fn)
	if D.snapshot then task.spawn(fn, D.snapshot) end
	return function() local i = table.find(listeners, fn) if i then table.remove(listeners, i) end end
end
function D.start()
	Text.lang = Text.of(game:GetService("Players").LocalPlayer.LocaleId) -- até o save chegar
	-- pede de novo enquanto não chegar: nenhuma tela pode ficar esperando para sempre
	task.spawn(function()
		task.wait()
		for _ = 1, 20 do
			if D.snapshot then return end
			Net.fire("RequestSnapshot", true)
			task.wait(4)
		end
	end)
	Net.on("DataSnapshot", function(s)
		D.snapshot = s
		local st = s and s.account and s.account.settings
		if st then
			Text.lang = st.language or "pt"
			Sfx.volume = st.sfxVolume or 0.8
			Sfx.music = st.musicVolume or 0.7
			UI.setTextScale(st.textScale or 1)
		end
		local look = s and s.slot and s.slot.look
		local fr = look and look.frame and Cosmetics.Items[look.frame]
		CardFace.myFrame = if fr and Cosmetics.owns(s.account, fr.id) then fr.color else nil
		for _, fn in table.clone(listeners) do task.spawn(fn, s) end
	end)
end
return D
