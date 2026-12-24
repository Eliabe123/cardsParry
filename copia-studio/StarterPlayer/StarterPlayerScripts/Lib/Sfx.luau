--!strict
-- Sons que já vêm com o Roblox, tocados pela Audio API (AudioPlayer -> AudioDeviceOutput). Sem áudio, o jogo segue.
local SoundService = game:GetService("SoundService")
local Sfx = {}
local out: AudioDeviceOutput? = nil
Sfx.volume = 0.8 -- efeitos (opção do jogador)
Sfx.music = 0.7 -- música (opção do jogador), lida por Controllers/Music
Sfx.muted = false
local lib: { [string]: { id: string, pitch: number, vol: number } } = {
	parry = { id = "rbxasset://sounds/swordlunge.wav", pitch = 1.5, vol = 1.0 },
	swordlunge_parry = { id = "rbxasset://sounds/swordlunge.wav", pitch = 1.5, vol = 1.0 },
	perfect = { id = "rbxasset://sounds/electronicpingshort.wav", pitch = 1.8, vol = 0.9 },
	dodge = { id = "rbxasset://sounds/swordslash.wav", pitch = 1.9, vol = 0.7 },
	hit = { id = "rbxasset://sounds/impact_water.mp3", pitch = 0.8, vol = 1.0 },
	cue = { id = "rbxasset://sounds/switch.mp3", pitch = 0.9, vol = 0.6 },
	fake = { id = "rbxasset://sounds/clickfast.wav", pitch = 0.6, vol = 0.5 },
	click = { id = "rbxasset://sounds/button.wav", pitch = 1.1, vol = 0.5 },
	hover = { id = "rbxasset://sounds/clickfast.wav", pitch = 1.6, vol = 0.18 },
	break_ = { id = "rbxasset://sounds/impact_explosion_03.mp3", pitch = 1.2, vol = 1.0 },
	good = { id = "rbxasset://sounds/victory.wav", pitch = 1.0, vol = 0.8 },
	bad = { id = "rbxasset://sounds/uuhhh.mp3", pitch = 1.0, vol = 0.6 },
	seal = { id = "rbxasset://sounds/bass.wav", pitch = 1.4, vol = 0.8 },
	reveal = { id = "rbxasset://sounds/electronicpingshort.wav", pitch = 1.0, vol = 1.0 },
	open = { id = "rbxasset://sounds/swoosh.wav", pitch = 1.25, vol = 1.1 },
	close = { id = "rbxasset://sounds/swoosh.wav", pitch = 0.85, vol = 0.8 },
	page = { id = "rbxasset://sounds/snap.mp3", pitch = 1.7, vol = 0.14 },
	talk = { id = "rbxasset://sounds/clickfast.wav", pitch = 1.0, vol = 0.32 },
	step = { id = "rbxasset://sounds/action_footsteps_plastic.mp3", pitch = 1.0, vol = 0.2 },
}
Sfx.layers = {
	parry = { { name = "swordlunge_parry", delay = 0, vol = 1.0 }, { name = "perfect", delay = 0, vol = 0.7 }, { name = "click", delay = 0.03, vol = 0.8 } },
}
-- Régua: 4 variações de tom e volume por som, nunca a mesma duas vezes seguidas
local VARIANTS = { { 1.00, 1.00 }, { 0.94, 0.92 }, { 1.07, 1.05 }, { 1.12, 0.96 } }
local lastVariant: { [string]: number } = {}
function Sfx.pickVariant(name: string): (number, number)
	local i = math.random(1, #VARIANTS)
	if i == lastVariant[name] then i = i % #VARIANTS + 1 end
	lastVariant[name] = i
	return VARIANTS[i][1], VARIANTS[i][2]
end
local function output(): AudioDeviceOutput
	if out and out.Parent then return out end
	local o = Instance.new("AudioDeviceOutput")
	o.Parent = SoundService
	out = o
	return o
end
function Sfx.play(name: string, pitchJitter: number?, volMul: number?, pitchMul: number?)
	if Sfx.muted or Sfx.volume <= 0 then return end
	-- Régua: o Parry soa em 3 camadas (corpo, brilho, estalo), cada uma com variação de tom, nunca igual duas vezes
	local layers = Sfx.layers[name]
	if layers then
		for _, l in layers do
			if l.delay > 0 then task.delay(l.delay, Sfx.play, l.name, 0.12, (volMul or 1) * l.vol)
			else Sfx.play(l.name, 0.12, (volMul or 1) * l.vol) end
		end
		return
	end
	local s = lib[name]
	if not s then return end
	local vp, vv = Sfx.pickVariant(name)
	local ok = pcall(function()
		local p = Instance.new("AudioPlayer")
		p.Asset = s.id
		p.Volume = math.min(3, s.vol * Sfx.volume * (volMul or 1) * vv)
		p.PlaybackSpeed = s.pitch * (pitchMul or 1) * vp * (1 + ((math.random() - 0.5) * 2) * (pitchJitter or 0.04))
		p.Parent = SoundService
		local w = Instance.new("Wire")
		w.SourceInstance = p
		w.TargetInstance = output()
		w.Parent = p
		p.Ended:Once(function() p:Destroy() end)
		task.delay(4, function() if p.Parent then p:Destroy() end end)
		p:Play()
	end)
	if not ok then Sfx.muted = true end
end
return Sfx
