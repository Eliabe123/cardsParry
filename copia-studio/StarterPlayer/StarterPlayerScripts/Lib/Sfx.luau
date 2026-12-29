--!strict
-- Sons que já vêm com o Roblox, tocados pela Audio API (AudioPlayer -> Mixer). Sem áudio, o jogo segue.
local SoundService = game:GetService("SoundService")
local Mixer = require(script.Parent.Mixer)
local Sfx = {}
Sfx.volume = 0.8 -- efeitos (opção do jogador)
Sfx.music = 0.7 -- música (opção do jogador), lida por Controllers/Music
Sfx.muted = false
-- from = começa daqui, quando o arquivo demora a soar. exact = aviso de golpe: o tom quase não varia, e a música abaixa enquanto ele soa. pan = lado da cena (inimigo à direita, Treinador à esquerda)
local lib: { [string]: { id: string, pitch: number, vol: number, exact: boolean?, flat: boolean?, pan: number?, bus: string?, long: number?, from: number? } } = {
	parry = { id = "rbxasset://sounds/swordlunge.wav", pitch = 1.5, vol = 1.0 },
	swordlunge_parry = { id = "rbxasset://sounds/swordlunge.wav", pitch = 1.5, vol = 1.3, bus = "Warn" }, -- no Parry a música também abre espaço
	perfect = { id = "rbxasset://sounds/electronicpingshort.wav", pitch = 1.8, vol = 1.3, bus = "Warn" },
	dodge = { id = "rbxasset://sounds/swordslash.wav", pitch = 1.9, vol = 0.7, pan = -0.25 },
	hit = { id = "rbxasset://sounds/impact_water.mp3", pitch = 0.8, vol = 1.0 },
	-- avisos de golpe: cada tipo tem um som que não se confunde com outro (dá para defender de olhos fechados)
	-- volumes medidos no som gravado do jogo (ferramentas/ouvido): 12 dB acima da música na melhor faixa. A música só usa o timbre dos sinos
	cue_body = { id = "rbxasset://sounds/Kerplunk.wav", pitch = 1.15, vol = 2.4, exact = true, pan = 0.35 }, -- "lá vem": corpo e ponta (Sfx.layers.cue)
	cue_tip = { id = "rbxasset://sounds/SWITCH3.wav", pitch = 1.4, vol = 3, exact = true, pan = 0.35 },
	hold = { id = "rbxasset://sounds/unsheath.wav", pitch = 0.95, vol = 1.1, exact = true, pan = 0.35, from = 0.2 }, -- a lâmina sai devagar: ele está segurando
	go = { id = "rbxasset://sounds/metal.mp3", pitch = 1.35, vol = 1.8, exact = true, pan = 0.35 }, -- "já!": o golpe vem, aperte
	gosp = { id = "rbxasset://sounds/swoosh.wav", pitch = 0.75, vol = 3, exact = true, pan = 0.35, from = 0.08 }, -- "já!" do golpe especial: saia daí
	bell1 = { id = "rbxasset://sounds/electronicpingshort.wav", pitch = 0.5, vol = 3, exact = true, pan = 0.3 },
	bell2 = { id = "rbxasset://sounds/electronicpingshort.wav", pitch = 0.53, vol = 2.6, exact = true, pan = 0.3 },
	fake = { id = "rbxasset://sounds/clickfast.wav", pitch = 0.6, vol = 2.1, pan = 0.2 },
	-- vozes curtas, tiradas de um grito só em tons diferentes
	grunt = { id = "rbxasset://sounds/uuhhh.mp3", pitch = 1.22, vol = 0.32, pan = -0.3 }, -- o Treinador leva um golpe
	cry = { id = "rbxasset://sounds/uuhhh.mp3", pitch = 2.0, vol = 0.4 }, -- a carta chama (o tom muda com a espécie)
	growl = { id = "rbxasset://sounds/uuhhh.mp3", pitch = 0.36, vol = 1.0, pan = 0.2 }, -- o Chefe ruge
	rumble = { id = "rbxasset://sounds/HalloweenThunder.wav", pitch = 1.5, vol = 0.7 },
	click = { id = "rbxasset://sounds/button.wav", pitch = 1.1, vol = 0.5 },
	hover = { id = "rbxasset://sounds/clickfast.wav", pitch = 1.6, vol = 0.18 },
	break_ = { id = "rbxasset://sounds/impact_explosion_03.mp3", pitch = 1.2, vol = 1.0 },
	good = { id = "rbxasset://sounds/victory.wav", pitch = 1.0, vol = 0.8 },
	bad = { id = "rbxasset://sounds/uuhhh.mp3", pitch = 1.0, vol = 0.6 },
	seal = { id = "rbxasset://sounds/bass.wav", pitch = 1.4, vol = 0.8 },
	reveal = { id = "rbxasset://sounds/electronicpingshort.wav", pitch = 1.0, vol = 1.0 },
	note = { id = "rbxasset://sounds/electronicpingshort.wav", pitch = 1.0, vol = 1.0, flat = true }, -- nota de melodia: sempre no tom pedido (StepArt.tone)
	open = { id = "rbxasset://sounds/swoosh.wav", pitch = 1.25, vol = 1.1 },
	close = { id = "rbxasset://sounds/swoosh.wav", pitch = 0.85, vol = 0.8 },
	page = { id = "rbxasset://sounds/snap.mp3", pitch = 1.7, vol = 0.14 },
	talk = { id = "rbxasset://sounds/clickfast.wav", pitch = 1.0, vol = 0.32 },
	step = { id = "rbxasset://sounds/action_footsteps_plastic.mp3", pitch = 1.0, vol = 0.2 },
	thunder = { id = "rbxasset://sounds/HalloweenThunder.wav", pitch = 1.5, vol = 0.8, bus = "Place", long = 14 }, -- o trovão da tempestade rola até o fim
	-- o Poço da praça (Controllers/WellWorld)
	snore_in = { id = "rbxasset://sounds/uuhhh.mp3", pitch = 0.3, vol = 0.45, bus = "Place", long = 6 }, -- puxa o ar
	snore_out = { id = "rbxasset://sounds/uuhhh.mp3", pitch = 0.2, vol = 0.95, bus = "Place", long = 7 }, -- e solta, bem lá do fundo
	snort = { id = "rbxasset://sounds/uuhhh.mp3", pitch = 0.44, vol = 0.8, bus = "Place" }, -- engasgo e arroto
	creak = { id = "rbxasset://sounds/unsheath.wav", pitch = 0.42, vol = 0.8, bus = "Place", from = 0.2 }, -- corda e manivela
	bloop = { id = "rbxasset://sounds/Kerplunk.wav", pitch = 0.75, vol = 1.1, bus = "Place" }, -- bolha
	splash = { id = "rbxasset://sounds/impact_water.mp3", pitch = 0.55, vol = 1.5, bus = "Place" }, -- tchibum
	anvil = { id = "rbxasset://sounds/metal.mp3", pitch = 0.78, vol = 0.3, bus = "Place" }, -- o martelo da Dona Brasa: mais grave que o "já!" da luta
	-- os momentos grandes (Lib/Supreme)
	thump = { id = "rbxasset://sounds/bass.wav", pitch = 0.55, vol = 1.5, exact = true }, -- uma batida do coração
	whoosh = { id = "rbxasset://sounds/swoosh.wav", pitch = 0.55, vol = 1.6 },
	boom = { id = "rbxasset://sounds/impact_explosion_03.mp3", pitch = 0.75, vol = 1.3 },
	ding = { id = "rbxasset://sounds/electronicpingshort.wav", pitch = 1.35, vol = 1.3, flat = true },
}
-- Banco: um tocador parado por arquivo, só para o som ficar carregado. Sem ele o Roblox descarrega o arquivo quando o som acaba e o
-- próximo começa 0,3 s depois do pedido (medido no Studio): o "já!" do golpe especial chegava tarde demais.
pcall(function()
	local bank, has = Instance.new("Folder"), {}
	bank.Name = "SfxBank"
	for _, s in lib do
		if has[s.id] then continue end
		has[s.id] = true
		local p = Instance.new("AudioPlayer")
		p.Asset = s.id
		p.Parent = bank
	end
	bank.Parent = SoundService
end)
-- jit = quanto o tom de cada camada varia (0,12 se não disser)
Sfx.layers = {
	cue = { { name = "cue_body", delay = 0, vol = 1, jit = 0.02 }, { name = "cue_tip", delay = 0, vol = 1, jit = 0.02 } },
	parry = { { name = "swordlunge_parry", delay = 0, vol = 1.0 }, { name = "perfect", delay = 0, vol = 0.7 }, { name = "click", delay = 0.03, vol = 0.8 } },
	special = { { name = "bell1", delay = 0, vol = 1, jit = 0 }, { name = "bell2", delay = 0, vol = 1, jit = 0 } }, -- dois sinos graves quase no mesmo tom: soa errado, e é para soar
	roar = { { name = "growl", delay = 0, vol = 1, jit = 0.05 }, { name = "rumble", delay = 0.05, vol = 1, jit = 0.05 } },
	supreme = { { name = "whoosh", delay = 0, vol = 1, jit = 0.02 }, { name = "rumble", delay = 0.05, vol = 1, jit = 0.02 }, { name = "ding", delay = 0.22, vol = 1, jit = 0 } },
	finish = { { name = "boom", delay = 0, vol = 1, jit = 0.02 }, { name = "swordlunge_parry", delay = 0, vol = 0.8, jit = 0.02 }, { name = "ding", delay = 0.3, vol = 0.8, jit = 0 } },
	heart = { { name = "thump", delay = 0, vol = 1, jit = 0 }, { name = "thump", delay = 0.18, vol = 0.65, jit = 0 } },
	warn = { { name = "hold", delay = 0, vol = 0.6 }, { name = "seal", delay = 0.04, vol = 0.8 } }, -- o inimigo prepara algo grande
	crit = { { name = "perfect", delay = 0, vol = 1, jit = 0 }, { name = "ding", delay = 0.07, vol = 1, jit = 0 }, { name = "hit", delay = 0, vol = 0.8 } },
	cut = { { name = "break_", delay = 0, vol = 0.7 }, { name = "ding", delay = 0.1, vol = 1, jit = 0 } }, -- INTERROMPIDO!
} :: { [string]: { { name: string, delay: number, vol: number, jit: number? } } }
-- Régua: 4 variações de tom e volume por som, nunca a mesma duas vezes seguidas
local VARIANTS = { { 1.00, 1.00 }, { 0.94, 0.92 }, { 1.07, 1.05 }, { 1.12, 0.96 } }
local lastVariant: { [string]: number } = {}
function Sfx.pickVariant(name: string): (number, number)
	local i = math.random(1, #VARIANTS)
	if i == lastVariant[name] then i = i % #VARIANTS + 1 end
	lastVariant[name] = i
	return VARIANTS[i][1], VARIANTS[i][2]
end
function Sfx.play(name: string, pitchJitter: number?, volMul: number?, pitchMul: number?)
	if Sfx.muted or Sfx.volume <= 0 then return end
	-- Régua: o Parry soa em 3 camadas (corpo, brilho, estalo), cada uma com variação de tom, nunca igual duas vezes
	local layers = Sfx.layers[name]
	if layers then
		for _, l in layers do
			if l.delay > 0 then task.delay(l.delay, Sfx.play, l.name, l.jit or 0.12, (volMul or 1) * l.vol, pitchMul)
			else Sfx.play(l.name, l.jit or 0.12, (volMul or 1) * l.vol, pitchMul) end
		end
		return
	end
	local s = lib[name]
	if not s then return end
	local vp, vv = Sfx.pickVariant(name)
	if s.flat then vp = 1 elseif s.exact then vp = 1 + (vp - 1) * 0.25 end
	local ok = pcall(function()
		local p = Instance.new("AudioPlayer")
		p.Asset = s.id
		p.Volume = math.min(3, s.vol * Sfx.volume * (volMul or 1) * vv)
		p.PlaybackSpeed = s.pitch * (pitchMul or 1) * vp * (1 + ((math.random() - 0.5) * 2) * (pitchJitter or 0.04))
		if s.from then p.TimePosition = s.from end
		p.Parent = SoundService
		local w = Instance.new("Wire")
		w.SourceInstance = p
		w.TargetInstance = Mixer.pan(s.bus or (if s.exact then "Warn" else "Sfx"), s.pan or 0)
		w.Parent = p
		p.Ended:Once(function() p:Destroy() end)
		task.delay(s.long or 4, function() if p.Parent then p:Destroy() end end)
		p:Play()
	end)
	if not ok then Sfx.muted = true end
end
return Sfx
