--!strict
-- Fogueiras: quem está perto de qual e como pôr alguém ao lado de uma. Um lugar só, para todos os serviços medirem igual.
local CollectionService = game:GetService("CollectionService")
local W = require(game:GetService("ReplicatedStorage").Shared.Configs.World)
local F = {}
F.RANGE = 16 -- passos

function F.root(pl: Player): BasePart?
	local ch = pl.Character
	return ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
end
function F.dist(a: Player, b: Player): number
	local ra, rb = F.root(a), F.root(b)
	return if ra and rb then (ra.Position - rb.Position).Magnitude else math.huge
end
-- a fogueira mais perto dentro do alcance (nil = nenhuma)
function F.at(pl: Player, range: number?): (string?, Vector3?)
	local r = F.root(pl)
	if not r then return nil, nil end
	local best, id, pos = range or F.RANGE, nil :: string?, nil :: Vector3?
	for _, f in CollectionService:GetTagged("Fogueira") do
		local p = if f:IsA("BasePart") then f.Position else (f :: Model):GetPivot().Position
		local d = (p - r.Position).Magnitude
		if d <= best then best = d id = f:GetAttribute("FireId") or "village" pos = p end
	end
	return id, pos
end
function F.near(pl: Player): boolean return F.at(pl) ~= nil end

-- Põe a pessoa ao lado da fogueira (cada uma num ponto da roda). Não mexe em quem está lutando.
function F.place(pl: Player, id: string?)
	local fire = (W.Fires :: any)[id or ""] or W.Fires.village
	local a = (pl.UserId % 8) / 8 * math.pi * 2
	local to = fire.pos + Vector3.new(math.cos(a) * 7, 0, math.sin(a) * 7)
	-- quem acabou de entrar no servidor ainda não tem corpo
	local t = os.clock()
	while pl.Parent and not F.root(pl) and os.clock() - t < 10 do task.wait(0.2) end
	-- o mapa daquele pedaço chega antes da pessoa: sem isso ela cai no vazio em celular lento
	pcall(function() pl:RequestStreamAroundAsync(to, 2) end)
	if not F.root(pl) or not pl.Character or pl:GetAttribute("InBattle") then return end
	local ok, ground = pcall(function() return (require(script.Parent.Parent.Map.Ground) :: any).near(to) end)
	if ok and typeof(ground) == "Vector3" then to = ground end
	pl.Character:PivotTo(CFrame.lookAt(to + Vector3.new(0, 3.2, 0), Vector3.new(fire.pos.X, to.Y + 3.2, fire.pos.Z)))
end
return F
