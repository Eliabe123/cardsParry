--!strict
-- Liga a arte (SpriteArt) e as animações (SpritePoses) ao jogo: escolhe desenho e cores de cada sprite.
-- A criatura do mapa e a carta usam o mesmo desenho.
local Art = require(script.Parent.SpriteArt)
local Poses = require(script.Parent.SpritePoses)
local G = {}

export type Appearance = { body: number, hair: number, outfit: number, skin: number, hairColor: number, prop: string? }
export type Spec = { kind: string, species: string?, shiny: boolean?, appearance: any? }

local skinTones = { { 255, 220, 185 }, { 235, 185, 140 }, { 190, 135, 95 }, { 120, 80, 55 }, { 245, 205, 205 } }
local hairColors = { { 74, 50, 42 }, { 225, 190, 90 }, { 190, 70, 50 }, { 60, 90, 180 }, { 235, 235, 240 }, { 150, 60, 190 } }
local outfitColors = { { 70, 110, 170 }, { 170, 70, 80 }, { 70, 140, 90 }, { 150, 110, 60 }, { 110, 80, 150 }, { 122, 168, 52 } } -- a 6ª é o Manto de Folhas, prêmio do Álbum
local HAIR_STYLES = 3
-- hairStyles = quantos o jogador pode escolher; tem de bater com Shared/Configs/Looks
G.Customize = { skins = #skinTones, hairColors = #hairColors, outfits = #outfitColors, hairStyles = HAIR_STYLES, bodies = 1 }

local function pick(list: { any }, i: any): any return list[((math.floor(tonumber(i) or 1) - 1) % #list) + 1] end
function G.look(app: any): Art.Look
	local a = app or {}
	return {
		skin = pick(skinTones, a.skin), hair = pick(hairColors, a.hairColor), outfit = pick(outfitColors, a.outfit),
		style = (math.floor(tonumber(a.hair) or 1) - 1) % HAIR_STYLES + 1, prop = a.prop, leaves = tonumber(a.outfit) == 6 or nil,
	}
end

local WHITE = Color3.new(1, 1, 1)
-- white = clarão de quando leva golpe (olho e contorno continuam escuros, para a forma não sumir)
function G.palette(spec: Spec, white: boolean?): { [string]: Color3 }
	local raw: { [string]: { number } } = if spec.kind == "creature" then Art.palette(spec.species or "brasinha", spec.shiny) else Art.trainerPalette(G.look(spec.appearance))
	local out: { [string]: Color3 } = {}
	for k, v in raw do
		local c = Color3.fromRGB(v[1], v[2], v[3])
		if white and k ~= "K" and k ~= "z" then c = c:Lerp(WHITE, 0.75) end
		out[k] = c
	end
	return out
end

local trainerCache: { [string]: { string } } = {}
function G.grid(spec: Spec, v: string, e: string, p: number): { string }
	if spec.kind == "creature" then return Art.creature(spec.species or "brasinha", e, p) end
	-- o desenho do Treinador só depende do cabelo e do adereço; as cores vêm da paleta
	local look = G.look(spec.appearance)
	local key = look.style .. (look.prop or "") .. (if look.leaves then "folhas" else "") .. v .. e .. p
	local g = trainerCache[key]
	if not g then
		g = Art.trainerGrid(look, v, e, p)
		trainerCache[key] = g
	end
	return g
end

G.poses = {} :: { [string]: { fps: number, loop: boolean, hold: boolean?, from: number?, frames: number, keys: { Poses.Key } } }
for name, p in Poses do G.poses[name] = { fps = p.fps, loop = p.loop, hold = p.hold, from = p.from, frames = #p.keys, keys = p.keys } end
return G
