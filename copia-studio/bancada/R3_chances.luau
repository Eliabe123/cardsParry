--!nocheck
-- Revisao R3: as chances que a loja mostra contra 300 mil lutas sorteadas do jeito que o jogo sorteia (carta primeiro; reliquia so se a carta nao caiu).
local T = require("./c_teste")("R3_chances")
local s = T.server()
local Drops = s.req("ReplicatedStorage/Shared/Logic/Drops")
T.test("chance mostrada = chance de verdade, e cada linha soma 100%", function()
	math.randomseed(1)
	local soma = {}
	for _, r in s.R.ShopService.rates() do
		for col, list in { [1] = r.base, [2] = r.double } do
			for rank = 1, #list do
				local k = r.tier .. col .. rank soma[k] = (soma[k] or 0) + list[rank]
				if rank ~= 1 and rank ~= 6 then continue end
				local n, hit = 300000, 0
				for _ = 1, n do
					local got = "none"
					for _, kind in Drops.Kinds do
						local base, total = Drops.chance(r.tier, kind, rank, col)
						if Drops.roll(base, total, math.random(), false) then got = kind break end
					end
					if got == r.kind then hit += 1 end
				end
				local p, q = list[rank], hit / n
				assert(math.abs(p - q) < 4 * math.sqrt(p * (1 - p) / n), ("%s %s x%d rank %d: mostra %.4f, sai %.4f"):format(r.tier, r.kind, col, rank, p, q))
			end
		end
	end
	for k, x in soma do assert(math.abs(x - 1) < 1e-9, k .. " soma " .. x) end
end)
T.done()
