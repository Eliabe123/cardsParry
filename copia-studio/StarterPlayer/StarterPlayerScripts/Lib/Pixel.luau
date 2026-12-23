--!strict
-- Desenha uma matriz de caracteres como retângulos coloridos (arte de pixel feita por código).
-- Junta pixels iguais em faixas e faixas iguais em blocos, para gastar o mínimo de objetos no celular.
local P = {}
export type Grid = { string }
export type Block = { x: number, y: number, w: number, h: number, ch: string }

-- blocos de uma matriz: guardados por matriz, porque a mesma arte é usada por muitos sprites
local blocksOf: { [Grid]: { Block } } = setmetatable({} :: any, { __mode = "k" })
function P.blocks(grid: Grid): { Block }
	local done = blocksOf[grid]
	if done then return done end
	local out: { Block } = {}
	local open: { [string]: Block } = {} -- faixas da linha de cima que ainda podem crescer
	for y = 1, #grid do
		local row = grid[y]
		local w = #row
		local nextOpen: { [string]: Block } = {}
		local x = 1
		while x <= w do
			local ch = row:sub(x, x)
			local x2 = x
			while x2 < w and row:sub(x2 + 1, x2 + 1) == ch do x2 += 1 end
			if ch ~= "." then
				local key = x .. ":" .. x2 .. ch
				local up = open[key]
				if up then up.h += 1 nextOpen[key] = up
				else
					local b: Block = { x = x, y = y, w = x2 - x + 1, h = 1, ch = ch }
					table.insert(out, b)
					nextOpen[key] = b
				end
			end
			x = x2 + 1
		end
		open = nextOpen
	end
	blocksOf[grid] = out
	return out
end

-- sobra mínima de cada bloco: sem ela aparecem riscos entre os pixels quando o sprite estica ou inclina
local LAP = 0.05
function P.render(grid: Grid, palette: { [string]: Color3 }, parent: Instance, mirror: boolean?): Frame
	local h = #grid
	local w = #grid[1]
	local root = Instance.new("Frame")
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.Size = UDim2.fromScale(1, 1)
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.5)
	for _, b in P.blocks(grid) do
		local col = palette[b.ch]
		if col then
			local f = Instance.new("Frame")
			f.BorderSizePixel = 0
			f.BackgroundColor3 = col
			local px = if mirror then w - (b.x - 1 + b.w) else b.x - 1
			f.Position = UDim2.fromScale(px / w, (b.y - 1) / h)
			f.Size = UDim2.fromScale((b.w + LAP) / w, (b.h + LAP) / h)
			f.Parent = root
		end
	end
	root.Parent = parent
	return root
end
-- vira um desenho pronto para o outro lado sem criar objeto
function P.flip(root: Frame)
	for _, c in root:GetChildren() do
		local f = c :: Frame
		f.Position = UDim2.fromScale(1 - f.Position.X.Scale - f.Size.X.Scale, f.Position.Y.Scale)
	end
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
-- pontas de baixo de cada linha, medidas a partir do pé (fração do sprite): servem para pousar o desenho inclinado
local edgeOf: { [Grid]: { { number } } } = setmetatable({} :: any, { __mode = "k" })
function P.edge(grid: Grid): { { number } }
	local out = edgeOf[grid]
	if out then return out end
	out = {}
	local n = #grid
	for y = 1, n do
		local a = grid[y]:find("[^%.]")
		if a then
			local b = n + 1 - (grid[y]:reverse():find("[^%.]") :: number)
			table.insert(out, { (a - 1) / n - 0.5, (y - n) / n })
			table.insert(out, { b / n - 0.5, (y - n) / n })
		end
	end
	edgeOf[grid] = out
	return out
end
return P
