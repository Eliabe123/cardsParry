--!strict
-- Liga a arte (SpriteArt) e as animações (SpritePoses) ao jogo: escolhe desenho e cores de cada sprite.
-- A criatura do mapa e a carta usam o mesmo desenho.
local Art = require(script.Parent.SpriteArt)
local Poses = require(script.Parent.SpritePoses)
local Boss = require(script.Parent.BossSprites) -- põe os desenhos de golpe nos três Chefes (os das outras criaturas estão em SpriteArt)
local G = {}

export type Appearance = { body: number, hair: number, outfit: number, skin: number, hairColor: number, prop: string? }
export type Spec = { kind: string, species: string?, shiny: boolean?, gold: boolean?, appearance: any?, big: boolean? }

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
	local raw: { [string]: { number } } = if spec.kind == "creature" then Art.palette(spec.species or "brasinha", spec.shiny, spec.gold) else Art.trainerPalette(G.look(spec.appearance))
	local out: { [string]: Color3 } = {}
	for k, v in raw do
		local c = Color3.fromRGB(v[1], v[2], v[3])
		if white and k ~= "K" and k ~= "z" then c = c:Lerp(WHITE, if spec.big then 0.4 else 0.75) end -- corpo de Chefe ocupa meia tela: clareia menos
		out[k] = c
	end
	return out
end

local trainerCache: { [string]: { string } } = {}
function G.grid(spec: Spec, v: string, e: string, p: number): { string }
	if spec.kind == "creature" then return Art.creature(spec.species or "brasinha", e, p, v) end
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
local heavy: { [string]: any } = {}
for name, p in Boss.poses do heavy[name] = { fps = p.fps, loop = p.loop, hold = p.hold, from = p.from, frames = #p.keys, keys = p.keys } end
-- criaturas comuns: o gesto já está no desenho, então o corpo avança, inclina e estica menos. Mesmos tempos de SpritePoses: o 4º quadro do golpe cai no impacto
-- golpe e "levou" duram menos de 0,3 s: um desenho só para cada, para a luta não guardar mais desenhos do que antes (celular simples)
local light: { [string]: any } = {
	-- o tremor de quem segura troca de fase 2 vezes por segundo, nunca a cada quadro
	windup = { fps = 14, loop = false, hold = true, from = 5, keys = {
		{ v = "aim", e = "angry", x = -0.4, h = 1.05, w = 0.97 }, { v = "aim", e = "angry", x = -1.2, h = 0.92, w = 1.05, r = -3 }, { v = "aim", e = "angry", x = -2.2, h = 0.94, w = 1.04, r = -5 }, { v = "aim", e = "angry", x = -2.6, h = 0.97, w = 1.02, r = -5 },
		{ v = "aim", e = "angry", x = -2.2, h = 0.98, w = 1.02, r = -4 }, { v = "aim", e = "angry", x = -2.6, h = 0.97, w = 1.02, r = -5 }, { v = "aim", e = "angry", x = -2.2, h = 0.98, w = 1.02, r = -4 },
		{ v = "aim", e = "angry", p = 2, x = -2.6, h = 0.97, w = 1.03, r = -5 }, { v = "aim", e = "angry", p = 2, x = -2.2, h = 0.98, w = 1.02, r = -4 }, { v = "aim", e = "angry", p = 2, x = -2.6, h = 0.97, w = 1.03, r = -5 },
	} },
	attack = { fps = 22, loop = false, keys = {
		{ v = "aim", e = "angry", x = -3, h = 0.93, w = 1.04, r = -6 }, { v = "aim", e = "angry", x = -3.4, h = 0.88, w = 1.07, r = -7 }, { v = "fire", e = "angry", x = 1.6, y = -1.6, h = 1.04, w = 0.97, r = 3 },
		{ v = "fire", e = "angry", x = 3, h = 0.92, w = 1.01, r = 2 }, { v = "fire", e = "angry", x = 3.2, h = 0.96, r = 1 }, { v = "fire", e = "angry", x = 2.8, h = 1, w = 0.99, r = 1 },
		{ v = "fire", e = "angry", x = 2, h = 1.02, w = 0.98 }, { x = 1, h = 1.04, w = 0.98 }, { x = 0.3, h = 0.98, w = 1.02 },
	} },
	-- técnica que não bate: junta a força, cresce, segura e solta. Usa só o desenho do preparo, que já está pronto
	cast = { fps = 15, loop = false, keys = {
		{ v = "aim", e = "angry", h = 0.95, w = 1.03 }, { v = "aim", e = "angry", h = 0.9, w = 1.06 }, { v = "aim", e = "angry", y = -1, h = 1.03, w = 0.98 }, { v = "aim", e = "angry", y = -1.6, h = 1.05, w = 0.97 },
		{ v = "aim", e = "angry", y = -2, h = 1.06, w = 0.96 }, { v = "aim", e = "angry", y = -1.8, h = 1.05, w = 0.97 }, { v = "aim", e = "angry", y = -2, h = 1.06, w = 0.96 },
		{ p = 2, x = 1, y = -1, h = 1.06, w = 0.96 }, { p = 2, x = 0.6, h = 0.94, w = 1.05 }, { h = 1.01 },
	} },
	hurt = { fps = 18, loop = false, keys = {
		{ v = "ouch", e = "hurt", x = -2, h = 0.88, w = 1.08, r = -5 }, { v = "ouch", e = "hurt", x = -3.4, y = -1, h = 1.04, w = 0.97, r = -8 }, { v = "ouch", e = "hurt", x = -3.8, h = 0.94, w = 1.02, r = -5 },
		{ v = "ouch", e = "hurt", x = -3.4, h = 0.98, r = -3 }, { v = "ouch", e = "hurt", x = -2.8, h = 1.02, r = -1 }, { x = -1.6, h = 1.03, w = 0.98, r = -1 }, { x = -0.5, h = 0.98, w = 1.02 },
	} },
}
for _, p in light do p.frames = #p.keys end
local function drawn(spec: Spec): any return if spec.kind == "creature" then Art.Species[spec.species or "brasinha"] else nil end
-- a animação desta figura: Chefe e criatura comum têm preparo e golpe próprios
function G.poseOf(spec: Spec, name: string): any
	local d = drawn(spec)
	local own = if not d then nil elseif d.light then light[name] elseif d.acts then heavy[name] else nil
	return own or G.poses[name]
end
-- pose do corpo que muda o desenho (na criatura, só as que ela sabe fazer)
function G.body(spec: Spec, v: string): string return if spec.kind == "creature" then Art.act(spec.species or "brasinha", v) else v end
-- lado do desenho parado, em pixels: folha maior que isso sai do quadro na mesma medida
function G.size(spec: Spec): number local d = drawn(spec) return if d then d.n else 28 end
return G
