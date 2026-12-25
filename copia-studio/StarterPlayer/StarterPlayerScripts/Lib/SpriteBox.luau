--!strict
-- Quanto o desenho de uma pose sai da caixa parada, medido no próprio desenho: a câmera e o bote usam isto, e um golpe novo não pede número novo.
-- Em tamanhos da figura (1 = a caixa dela parada): top = do pé até o ponto mais alto; front = do meio até a ponta que vai para a frente.
local Gen = require(script.Parent.SpriteGen)
local Pixel = require(script.Parent.Pixel)
local M = {}
export type Box = { top: number, front: number }
-- under = para a frente só conta o que está abaixo desta altura (braço erguido passa por cima da carta, garra baixa não)
-- rest = chamado depois de cada desenho, para não desenhar tudo num quadro só
function M.measure(spec: any, pose: string, under: number?, rest: (() -> ())?): Box
	local top, front = 0, 0
	local n = Gen.size(spec)
	for _, k in Gen.poseOf(spec, pose).keys do
		local grid = Gen.grid(spec, Gen.body(spec, k.v or "stand"), k.e or "open", k.p or 1)
		local big = #grid / n
		local w, h, a, lift = (k.w or 1) * big, (k.h or 1) * big, math.rad(k.r or 0), (k.y or 0) / 24
		local s, c = math.sin(a), math.cos(a)
		-- a mesma conta do SpriteAnimator: gira no pé e sobe até o ponto mais baixo encostar no chão
		local low = 0
		for _, q in Pixel.edge(grid) do low = math.max(low, s * q[1] * w + c * q[2] * h) end
		for _, q in Pixel.edge(grid) do
			local y = low - lift - (s * q[1] * w + c * q[2] * h)
			top = math.max(top, y)
			if y <= (under or math.huge) then front = math.max(front, (k.x or 0) / 24 + c * q[1] * w - s * q[2] * h) end
		end
		if rest then rest() end
	end
	return { top = top, front = front }
end
return M
