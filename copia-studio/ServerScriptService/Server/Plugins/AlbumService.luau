--!strict
-- Álbum: prêmio das metas (5, 10, 15 e 20 espécies), espécie seguida (Rastro) e o que a pessoa já viu no menu.
local RS = game:GetService("ReplicatedStorage")
local Core = script.Parent.Parent.Core
local Router = require(Core.NetworkRouter)
local Data = require(Core.DataService)
local Flags = require(RS.Shared.Configs.Flags)
local B = require(RS.Shared.Configs.BalanceConfig)
local Cards = require(RS.Shared.Configs.Cards)
local Unlocks = require(RS.Shared.Logic.Unlocks)
local S = {}
type Goal = { n: number, seals: number?, title: string?, cosmetic: string?, frame: string? }

function S.count(slot: any): number
	local n = 0
	for id, k in slot.album.captured do if k > 0 and Cards.Species[id] then n += 1 end end
	return n
end
-- metas batidas e ainda não pagas nesta aventura
function S.due(slot: any): { Goal }
	local n, out = S.count(slot), {}
	for _, g in B.Album.Goals :: { Goal } do if n >= g.n and not slot.album.goals[tostring(g.n)] then table.insert(out, g) end end
	return out
end
-- paga e avisa. Roda a cada mudança do save, então também paga quem já tinha as espécies antes de a meta existir.
local function pay(pl: Player, slot: any)
	if not Flags.isOn("Album") then return end
	for _, g in S.due(slot) do
		slot.album.goals[tostring(g.n)] = true -- a marca antes do prêmio: nunca paga duas vezes
		if g.seals then slot.seals += g.seals end
		local look = g.title or g.cosmetic or g.frame
		if look then Data.giveCosmetic(pl, look) end
		Data.save(pl, false) Data.push(pl)
		task.spawn(function()
			-- a captura acontece no meio da luta: o aviso espera a pessoa voltar ao mapa
			local t = os.clock()
			while pl.Parent and pl:GetAttribute("InBattle") and os.clock() - t < 180 do task.wait(0.5) end
			if pl.Parent then Router.send("TrainerNotice", pl, { key = "goal", extra = g.n }) end
		end)
	end
end
-- id = false para de seguir. Só espécie que a pessoa já viu.
function S.track(pl: Player, id: any): string?
	local slot = Data.slot(pl)
	if not slot then return nil end
	if id == false then
		if not slot.album.tracked then return nil end
		slot.album.tracked = nil
	else
		if not Cards.Species[id] or not slot.album.seen[id] then return "locked" end
		slot.album.tracked = id
	end
	Data.touch(pl)
	return if id then "tracked" else "untracked"
end
function S.markSeen(pl: Player, key: string)
	local slot = Data.slot(pl)
	if not slot or not Unlocks.isNew(slot, key) then return end
	slot.novelty[key] = true
	Data.touch(pl)
end

function S.init() for _, n in { "TrackSpecies", "MarkSeen", "TrainerNotice" } do Router.declare(n) end end
function S.start()
	Data.onChange(pay)
	Router.register("TrackSpecies", { flag = "Album", limit = { MaxRequests = 4, WindowSeconds = 1 },
		validate = function(_, d) return type(d) == "table" and (d.id == false or type(d.id) == "string" and #d.id <= 24) end,
		handler = function(pl, d)
			local key = S.track(pl, d.id)
			if key then Router.send("TrainerNotice", pl, { key = key, extra = d.id }) end
		end })
	Router.register("MarkSeen", { limit = { MaxRequests = 8, WindowSeconds = 1 },
		validate = function(_, d) return type(d) == "table" and type(d.key) == "string" and #d.key <= 24 end,
		handler = function(pl, d) S.markSeen(pl, d.key) end })
end
return S
