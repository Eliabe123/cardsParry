--!nocheck
-- Monta o mapa de verdade e guarda as peças perto de um ponto, com um morador no gesto dele, para N2_arena.py desenhar. uso: lune run N2_vila <saida.json> <x> <z> <raio> <morador/pose do corpo/rosto/x/z/virado 0|1> ...
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local M = require("./servidor")
local A = require("./D_apoio")
local out, X, Z, R = table.unpack(process.args)
X, Z, R = tonumber(X), tonumber(Z), tonumber(R)
local s = M.server("mapa", { studio = true })
s.over["ServerScriptService/Server/Plugins/MapBuilder"] = nil
M.spawn(s, function() s.req("ServerScriptService/Server/Plugins/MapBuilder").build() end)
M.runFor(60)
local Story = s.req("ReplicatedStorage/Shared/Configs/Story")
local d = A.new({})
local G = d.req(d.top.Lib.SpriteGen)
local function rgb(c) return { math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255) } end
local r = { parts = {}, bands = {}, puffs = {}, flames = {}, sprites = {} }
local function walk(x)
	for _, c in x:GetChildren() do
		if c.ClassName == "Part" and (c.Transparency or 0) < 1 then
			local cf, h = c.CFrame, c.Size.Magnitude / 2
			if math.abs(cf.X - X) < R + h and math.abs(cf.Z - Z) < R + h then
				local a, b, g, m0, m1, m2, m3, m4, m5, m6, m7, m8 = cf:GetComponents()
				table.insert(r.parts, { s = { c.Size.X, c.Size.Y, c.Size.Z }, c = { a, b, g, m0, m1, m2, m3, m4, m5, m6, m7, m8 }, k = rgb(c.Color), n = tostring(c.Material):find("Neon") ~= nil, t = c.Transparency or 0 })
			end
		end
		walk(c)
	end
end
walk(s.workspace:FindFirstChild("World"))
for i = 5, #process.args do
	local id, v, e, x, z, f = process.args[i]:match("([^/]+)/([^/]+)/([^/]+)/([^/]+)/([^/]+)/(%d)")
	local app = Story.Npcs[id].app
	local spec = { kind = "trainer", appearance = app }
	local pal = {} for k, c in G.palette(spec) do pal[k] = rgb(c) end
	local y = 0.5 -- o pé no chão, como no jogo (a peça do morador nasce em y = 1)
	table.insert(r.sprites, { at = { tonumber(x), y + 3.1, tonumber(z) }, size = 6.2, flip = f == "1", q = { grid = G.grid(spec, v, e, 1), pal = pal, n = 28 } })
end
fs.writeFile(out, serde.encode("json", { r }))
print(#r.parts, "peças")
