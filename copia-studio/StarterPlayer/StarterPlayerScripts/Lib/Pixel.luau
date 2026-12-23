--!strict
-- Desenha uma matriz de caracteres como retângulos coloridos (arte de pixel feita por código).
-- Linhas contíguas da mesma cor viram um retângulo só, para gastar pouco.
local P = {}
export type Grid = { string }
function P.render(grid: Grid, palette: { [string]: Color3 }, parent: Instance, mirror: boolean?): Frame
	local h = #grid
	local w = #grid[1]
	local root = Instance.new("Frame")
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.Size = UDim2.fromScale(1, 1)
	for y = 1, h do
		local row = grid[y]
		local x = 1
		while x <= w do
			local ch = row:sub(x, x)
			local x2 = x
			while x2 < w and row:sub(x2 + 1, x2 + 1) == ch do x2 += 1 end
			local col = palette[ch]
			if ch ~= "." and col then
				local f = Instance.new("Frame")
				f.BorderSizePixel = 0
				f.BackgroundColor3 = col
				local px, run = x - 1, x2 - x + 1
				if mirror then px = w - (px + run) end
				f.Position = UDim2.fromScale(px / w, (y - 1) / h)
				f.Size = UDim2.fromScale(run / w, 1 / h)
				f.Parent = root
			end
			x = x2 + 1
		end
	end
	root.Parent = parent
	return root
end
function P.blank(w: number, h: number): { { string } }
	local g = {}
	for y = 1, h do g[y] = {} for x = 1, w do g[y][x] = "." end end
	return g
end
function P.toGrid(cells: { { string } }): Grid
	local out = {}
	for y, row in cells do out[y] = table.concat(row) end
	return out
end
return P
