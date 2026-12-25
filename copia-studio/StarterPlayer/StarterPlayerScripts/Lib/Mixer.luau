--!strict
-- Mesa de som: música, efeitos, avisos de golpe e som do lugar entram aqui e saem por um limitador só, para a soma nunca estourar.
-- O aviso de golpe também entra na escuta do compressor da música: enquanto ele soa, a música abaixa sozinha.
local SoundService = game:GetService("SoundService")
local M = {}
local buses: { [string]: any } = {}
local places: { [string]: any } = {} -- entrada pronta de cada posição, para não criar peça a cada som
local root: Folder? = nil

function M.wire(a: Instance, b: Instance, pin: string?)
	local w = Instance.new("Wire")
	w.SourceInstance = a
	w.TargetInstance = b
	if pin then w.TargetName = pin end
	w.Parent = a
end
local wire = M.wire
local function build()
	local f = Instance.new("Folder")
	f.Name = "Mixer"
	local function add(class: string, name: string): any local i = Instance.new(class) i.Name = name i.Parent = f return i end
	local out = add("AudioDeviceOutput", "Out")
	local limit = add("AudioLimiter", "Limit")
	limit.MaxLevel = -1
	limit.Release = 0.08
	wire(limit, out)
	for _, n in { "Music", "Sfx", "Warn", "Place" } do buses[n] = add("AudioFader", n) end
	buses.Music.Volume = 0.8 -- a música serve de fundo: quem manda é o aviso
	local duck = add("AudioCompressor", "Duck")
	duck.Threshold, duck.Ratio, duck.Attack, duck.Release = -30, 1.6, 0.005, 0.25 -- de 4 a 9 dB: abaixa sem abrir buraco na música
	wire(buses.Music, duck)
	wire(buses.Warn, duck, "Sidechain")
	wire(duck, limit)
	for _, n in { "Sfx", "Warn", "Place" } do wire(buses[n], limit) end
	f.Parent = SoundService
	root = f
end
function M.bus(name: string): Instance
	if not root then build() end
	return buses[name]
end
-- entrada de um som num lugar da cena: x = -1 (esquerda) a 1 (direita). to = para onde vai (sem dizer, o canal com esse nome)
function M.pan(name: string, x: number, to: Instance?): Instance
	if not root then build() end
	local dest = to or buses[name]
	if math.abs(x) < 0.03 then return dest end
	local key = ("%s%.2f"):format(name, x)
	if places[key] then return places[key] end
	local box = Instance.new("AudioFader")
	box.Name = key
	local join = Instance.new("AudioChannelMixer")
	join.Layout = Enum.AudioChannelLayout.Stereo
	join.Parent = box
	-- mesma força em qualquer posição: no meio dá 1 dos dois lados
	local a = (math.clamp(x, -1, 1) + 1) * math.pi / 4
	for side, v in { Left = math.cos(a), Right = math.sin(a) } do
		local g = Instance.new("AudioFader")
		g.Volume = v * math.sqrt(2)
		g.Parent = box
		wire(box, g)
		wire(g, join, side)
	end
	wire(join, dest)
	box.Parent = root
	places[key] = box
	return box
end
return M
