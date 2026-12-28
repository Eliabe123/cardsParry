--!nocheck
-- Obra D: calcula onde cada peça da interface fica (como o motor faria) e devolve uma página que o navegador desenha.
-- Serve para ver e conferir as telas sem abrir o Studio: tamanho do toque, texto que não cabe, botão fora da tela.
local roblox = require("@lune/roblox")
local F = require("./fonte")
local T = {}
local V2 = roblox.Vector2
local FILES = { GothamMedium = "Montserrat-Medium.ttf", GothamBold = "Montserrat-Bold.ttf", Arcade = "PressStart2P-Regular.ttf", Merriweather = "Merriweather-Regular.ttf", Fondamento = "Fondamento-Regular.ttf", Kalam = "Kalam-Regular.ttf" }
T.Files = FILES
local fonts = {}
local function font(name)
	if not fonts[name] then local f = F.load(FILES[name] or FILES.GothamMedium) f.k = f.upem / (f.asc - f.desc) fonts[name] = f end
	return fonts[name]
end
-- todas de uma vez: ler arquivo no meio de uma tela pararia a rotina dela
for name in FILES do font(name) end
-- largura em pixels: TextSize é a altura da linha inteira, não o tamanho do "em"
local widthOf = {}
local function wide(text, size, name)
	local key = name .. "|" .. text
	local w = widthOf[key]
	if not w then local ok, v = pcall(F.em, font(name), text) w = (if ok then v else #text * 0.6) * font(name).k widthOf[key] = w end
	return w * size
end
T.wide = wide
-- quebra em linhas como o motor (por palavra)
local function lines(text, size, name, maxW)
	local n, widest, fits = 0, 0, true
	for _, para in text:split("\n") do
		local cur = ""
		n += 1
		for _, word in para:split(" ") do
			local try = if cur == "" then word else cur .. " " .. word
			if wide(try, size, name) <= maxW + 0.01 or cur == "" then cur = try
			else widest = math.max(widest, wide(cur, size, name)) n += 1 cur = word end
			if wide(cur, size, name) > maxW + 0.5 and cur == word then fits = false end
		end
		widest = math.max(widest, wide(cur, size, name))
	end
	return n, widest, fits
end
T.lines = lines
-- a medida que o jogo pede ao motor
T.TextService = { GetTextSize = function(_, text, size, f, box) local n, w = lines(text, size, f.Name, box.X) return V2.new(w, n * size) end }

local function child(o, class) for _, c in o:GetChildren() do if c.ClassName == class then return c end end return nil end
local function isGui(c) return c.AbsoluteSize ~= nil end
local function hal(a) return if a == nil or a.Name == "Left" or a.Name == "Top" then 0 elseif a.Name == "Center" then 0.5 else 1 end

local place
local function contents(o, x, y, w, h, k)
	local pad = child(o, "UIPadding")
	if pad then
		local l, r, t, b = pad.PaddingLeft, pad.PaddingRight, pad.PaddingTop, pad.PaddingBottom
		local function v(u, s) return if u then u.Scale * s + u.Offset * k else 0 end
		x += v(l, w) y += v(t, h) w -= v(l, w) + v(r, w) h -= v(t, h) + v(b, h)
	end
	local list, grid = child(o, "UIListLayout"), child(o, "UIGridLayout")
	local kids = {}
	for i, c in o:GetChildren() do if isGui(c) then table.insert(kids, { c = c, i = i }) end end
	local ox, oy = x, y
	if o.ClassName == "ScrollingFrame" then oy -= (o.CanvasPosition and o.CanvasPosition.Y or 0) * 1 end
	local bottom = 0
	if list or grid then
		table.sort(kids, function(a, b) local p, q = a.c.LayoutOrder or 0, b.c.LayoutOrder or 0 if p ~= q then return p < q end return a.i < b.i end)
		local vis = {}
		for _, q in kids do if q.c.Visible then table.insert(vis, q.c) else place(q.c, ox, oy, w, h, k) end end
		if grid then
			local cw, ch = grid.CellSize.X.Scale * w + grid.CellSize.X.Offset * k, grid.CellSize.Y.Scale * h + grid.CellSize.Y.Offset * k
			local px, py = grid.CellPadding.X.Offset * k, grid.CellPadding.Y.Offset * k
			local per = math.max(1, math.floor((w + px + 0.01) / (cw + px)))
			for i, c in vis do
				local cx, cy = (i - 1) % per, (i - 1) // per
				place(c, ox, oy, w, h, k, { x = ox + cx * (cw + px), y = oy + cy * (ch + py), w = cw, h = ch })
				bottom = math.max(bottom, (cy + 1) * (ch + py))
			end
		else
			local horiz = list.FillDirection ~= nil and list.FillDirection.Name == "Horizontal"
			local gap = if list.Padding then list.Padding.Offset * k + list.Padding.Scale * (if horiz then w else h) else 0
			local total, sizes = 0, {}
			for i, c in vis do local cw, ch = T.size(c, w, h, k) sizes[i] = { cw, ch } total += (if horiz then cw else ch) + (if i > 1 then gap else 0) end
			local at = if horiz then hal(list.HorizontalAlignment) * (w - total) else hal(list.VerticalAlignment) * (h - total)
			for i, c in vis do
				local cw, ch = sizes[i][1], sizes[i][2]
				if horiz then place(c, ox, oy, w, h, k, { x = ox + at, y = oy + hal(list.VerticalAlignment) * (h - ch), w = cw, h = ch }) at += cw + gap
				else place(c, ox, oy, w, h, k, { x = ox + hal(list.HorizontalAlignment) * (w - cw), y = oy + at, w = cw, h = ch }) at += ch + gap end
			end
			bottom = if horiz then 0 else total
		end
	else
		for _, q in kids do
			place(q.c, ox, oy, w, h, k)
			if o.ClassName == "ScrollingFrame" and q.c.Visible then bottom = math.max(bottom, rawget(T.rect, q.c).y - oy + rawget(T.rect, q.c).h) end
		end
	end
	if o.ClassName == "ScrollingFrame" then T.canvas[o] = bottom / k end
end
function T.size(o, pw, ph, k)
	local s = o.Size
	local w, h = s.X.Scale * pw + s.X.Offset * k, s.Y.Scale * ph + s.Y.Offset * k
	local auto = o.AutomaticSize and o.AutomaticSize.Name
	if auto and auto ~= "None" and o.TextSize and o.Text ~= "" and (o.ClassName == "TextLabel" or o.ClassName == "TextButton") then
		local pad = child(o, "UIPadding")
		local pr = if pad and pad.PaddingRight then pad.PaddingRight.Offset * k else 0
		local n, tw = lines(o.Text, o.TextSize * k, o.Font.Name, if auto == "Y" then w else 1e6)
		if auto == "X" or auto == "XY" then w = math.max(w, tw + pr) end
		if auto == "Y" or auto == "XY" then h = math.max(h, n * o.TextSize * k * (o.LineHeight or 1)) end
	end
	if auto and auto ~= "None" and o.ClassName == "Frame" then
		-- moldura que cresce com o que tem dentro (as etiquetas de estado da luta)
		local pad, mx, my = child(o, "UIPadding"), 0, 0
		for _, c in o:GetChildren() do if isGui(c) and c.Visible then
			local cw, ch = T.size(c, 0, 0, k)
			mx, my = math.max(mx, c.Position.X.Offset * k + cw), math.max(my, c.Position.Y.Offset * k + ch)
		end end
		if auto == "X" or auto == "XY" then w = math.max(w, mx + (if pad and pad.PaddingRight then pad.PaddingRight.Offset * k else 0)) end
		if auto == "Y" or auto == "XY" then h = math.max(h, my + (if pad and pad.PaddingBottom then pad.PaddingBottom.Offset * k else 0)) end
	end
	local sc = child(o, "UIScale")
	if sc then w *= sc.Scale h *= sc.Scale end
	return w, h
end
place = function(o, px, py, pw, ph, k, cell)
	local x, y, w, h
	if cell then x, y, w, h = cell.x, cell.y, cell.w, cell.h
	else
		w, h = T.size(o, pw, ph, k)
		local p, a = o.Position, o.AnchorPoint
		x = px + p.X.Scale * pw + p.X.Offset * k - (if a then a.X else 0) * w
		y = py + p.Y.Scale * ph + p.Y.Offset * k - (if a then a.Y else 0) * h
	end
	local sc = child(o, "UIScale")
	local ck = if sc then k * sc.Scale else k
	T.rect[o] = { x = x, y = y, w = w, h = h, k = ck }
	o.AbsolutePosition, o.AbsoluteSize = V2.new(x, y), V2.new(w, h)
	contents(o, x, y, w, h, ck)
end
-- calcula tudo. d = aparelho da bancada
function T.layout(d)
	T.rect, T.canvas = {}, {}
	local v = d.cam.ViewportSize
	local list = {}
	for _, g in d.pg:GetChildren() do if g.ClassName == "ScreenGui" and g.Enabled then table.insert(list, g) end end
	table.sort(list, function(a, b) return (a.DisplayOrder or 0) < (b.DisplayOrder or 0) end)
	for _, g in list do
		local sc = child(g, "UIScale")
		contents(g, 0, 0, v.X, v.Y, if sc then sc.Scale else 1)
	end
	return list
end
-- visível de verdade e dentro do que rola? devolve o pedaço à vista
function T.shown(o)
	local r = T.rect[o]
	if not r then return nil end
	local x0, y0, x1, y1 = r.x, r.y, r.x + r.w, r.y + r.h
	local at = o
	while at and at.ClassName ~= "ScreenGui" do
		if at.Visible == false or at.Name == "Leaving" then return nil end
		local q = T.rect[at]
		if at ~= o and q and (at.ClipsDescendants or at.ClassName == "ScrollingFrame" or at.ClassName == "CanvasGroup") then x0, y0, x1, y1 = math.max(x0, q.x), math.max(y0, q.y), math.min(x1, q.x + q.w), math.min(y1, q.y + q.h) end
		at = at.Parent
	end
	if not at or x1 - x0 < 1 or y1 - y0 < 1 then return nil end
	return { x = x0, y = y0, w = x1 - x0, h = y1 - y0 }
end
-- defeitos de tela: toque pequeno, texto que não cabe, peça fora da tela, botão por cima de botão
function T.audit(d, only)
	local out, touch = {}, {}
	local v = d.cam.ViewportSize
	for _, g in T.layout(d) do
		if only and not only[g.Name] then continue end
		for _, o in g:GetDescendants() do
			local class = o.ClassName
			if not isGui(o) or class == "Frame" then continue end
			local r, s = T.rect[o], T.shown(o)
			if not r or not s then continue end
			local text = (o.Text or ""):gsub("\n", " / ")
			-- embaixo dos botões do Roblox não se lê nem se toca
			local bar = d.GS and d.GS.TopbarInset
			if bar and (text ~= "" and class ~= "ImageLabel" and (o.TextTransparency or 0) < 0.9 or ((class == "TextButton" or class == "TextBox") and o.Active)) then
				local tx, tw = s.x, s.w
				if class == "TextLabel" and not o.TextWrapped then
					local real = wide(o.Text, o.TextSize * r.k, o.Font.Name)
					local al = o.TextXAlignment and o.TextXAlignment.Name or "Left"
					tw = math.min(tw, real) tx = if al == "Center" then s.x + (s.w - tw) / 2 elseif al == "Right" then s.x + s.w - tw else s.x
				elseif class == "TextLabel" then
					local _, real = lines(o.Text, o.TextSize * r.k, o.Font.Name, r.w)
					local al = o.TextXAlignment and o.TextXAlignment.Name or "Left"
					tw = math.min(tw, real) tx = if al == "Center" then s.x + (s.w - tw) / 2 elseif al == "Right" then s.x + s.w - tw else s.x
				end
				if tx < bar.Min.X - 4 and s.y < bar.Max.Y - 6 and tx + tw > 8 then table.insert(out, ("embaixo dos botoes do Roblox (%.0f,%.0f) [%s] %s"):format(tx, s.y, g.Name, if text ~= "" then text else d.textOf(o))) end
			end
			if (class == "TextButton" or class == "TextBox") and o.Active then
				if math.min(r.w, r.h) < 43.5 then table.insert(out, ("toque pequeno %.0fx%.0f [%s] %s"):format(r.w, r.h, g.Name, if text ~= "" then text else d.textOf(o))) end
				if s.x < -1 or s.y < -1 or s.x + s.w > v.X + 1 or s.y + s.h > v.Y + 1 then table.insert(out, ("botao fora da tela [%s] %s"):format(g.Name, if text ~= "" then text else d.textOf(o))) end
				table.insert(touch, { o = o, g = g, s = s })
			end
			if (class == "TextLabel" or class == "TextButton" or class == "TextBox") and text ~= "" and (o.TextTransparency or 0) < 0.9 and not o.TextScaled then
				local size = o.TextSize * r.k
				local wrap = o.TextWrapped == true
				local n, w, ok = lines(o.Text, size, o.Font.Name, if wrap then r.w else 1e6)
				local cut = o.TextTruncate and o.TextTruncate.Name ~= "None"
				if not wrap and w > r.w + 1 and not (o.AutomaticSize and o.AutomaticSize.Name ~= "None") then table.insert(out, ("texto %s %.0f>%.0f [%s] %s"):format(if cut then "cortado" else "vaza de lado", w, r.w, g.Name, text)) end
				if n * size * (o.LineHeight or 1) > r.h + size * 0.35 or not ok then table.insert(out, ("texto nao cabe %d linhas x %.0f > %.0f [%s] %s"):format(n, size, r.h, g.Name, text)) end
				if size < 10.5 then table.insert(out, ("letra pequena %.1f [%s] %s"):format(size, g.Name, text)) end
			end
		end
	end
	for i, a in touch do for j = i + 1, #touch do
		local b = touch[j]
		if a.g == b.g and a.o.Parent.Name ~= "Field" and not a.o:IsDescendantOf(b.o) and not b.o:IsDescendantOf(a.o) then
			local w = math.min(a.s.x + a.s.w, b.s.x + b.s.w) - math.max(a.s.x, b.s.x)
			local h = math.min(a.s.y + a.s.h, b.s.y + b.s.h) - math.max(a.s.y, b.s.y)
			if w > 3 and h > 3 then table.insert(out, ("botao por cima de botao [%s] %s | %s"):format(a.g.Name, d.textOf(a.o), d.textOf(b.o))) end
		end
	end end
	return out
end

-- ===== página para o navegador =====
local function css(c, tr) return ("rgba(%d,%d,%d,%.3f)"):format(math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255), 1 - (tr or 0)) end
local function esc(s) return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub("\n", "<br>")) end
local JUST = { Left = "flex-start", Center = "center", Right = "flex-end", Top = "flex-start", Bottom = "flex-end" }
local function draw(o, buf, px, py)
	if not isGui(o) or not o.Visible then return end
	local r = T.rect[o]
	if not r then return end
	local st = { ("left:%.2fpx;top:%.2fpx;width:%.2fpx;height:%.2fpx;z-index:%d"):format(r.x - px, r.y - py, math.max(0, r.w), math.max(0, r.h), (o.ZIndex or 1) + 5) }
	local class = o.ClassName
	local bt = o.BackgroundTransparency or 0
	local grad, corner, stroke = child(o, "UIGradient"), child(o, "UICorner"), child(o, "UIStroke")
	if bt < 1 then
		if grad and class ~= "TextLabel" and grad.Color then
			local a, b = grad.Color.Keypoints[1].Value, grad.Color.Keypoints[#grad.Color.Keypoints].Value
			table.insert(st, ("background:linear-gradient(%ddeg,%s,%s)"):format((grad.Rotation or 0) + 90, css(a, bt), css(b, bt)))
		elseif grad and grad.Transparency then
			local ks = {}
			for _, q in grad.Transparency.Keypoints do table.insert(ks, css(o.BackgroundColor3, 1 - (1 - bt) * (1 - q.Value)) .. (" %.0f%%"):format(q.Time * 100)) end
			table.insert(st, ("background:linear-gradient(%ddeg,%s)"):format((grad.Rotation or 0) + 90, table.concat(ks, ",")))
		else table.insert(st, "background:" .. css(o.BackgroundColor3, bt)) end
	end
	if corner then table.insert(st, ("border-radius:%.1fpx"):format(corner.CornerRadius.Offset * r.k + corner.CornerRadius.Scale * math.min(r.w, r.h))) end
	if stroke and class ~= "TextLabel" and stroke.Enabled ~= false then table.insert(st, ("box-shadow:0 0 0 %.1fpx %s"):format((stroke.Thickness or 1) * r.k, css(stroke.Color, stroke.Transparency))) end
	if o.ClipsDescendants or class == "ScrollingFrame" or class == "CanvasGroup" then table.insert(st, "overflow:hidden") end
	if (o.Rotation or 0) ~= 0 then table.insert(st, ("transform:rotate(%.1fdeg)"):format(o.Rotation)) end
	if class == "CanvasGroup" and (o.GroupTransparency or 0) > 0 then table.insert(st, ("opacity:%.2f"):format(1 - o.GroupTransparency)) end
	table.insert(buf, '<div style="' .. table.concat(st, ";") .. '">')
	local text = o.Text
	if class == "TextBox" and text == "" then text = o.PlaceholderText or "" end
	if (class == "TextLabel" or class == "TextButton" or class == "TextBox") and text and text ~= "" and (o.TextTransparency or 0) < 1 then
		local name = o.Font.Name
		local size = (if o.TextScaled then math.min(r.h, r.w / math.max(0.1, wide(text, 1, name)), if child(o, "UITextSizeConstraint") then child(o, "UITextSizeConstraint").MaxTextSize else math.huge) else (o.TextSize or 14) * r.k)
		local cut = o.TextTruncate and o.TextTruncate.Name ~= "None" and not o.TextWrapped
		local align = o.TextXAlignment and o.TextXAlignment.Name or "Center"
		local s = { ("font:%.2fpx/%.2fpx '%s'"):format(size * font(name).k, size * (o.LineHeight or 1), if FILES[name] then name else "GothamMedium"), "color:" .. css(o.TextColor3, o.TextTransparency), "text-align:" .. align:lower(), "justify-content:" .. JUST[align], "align-items:" .. JUST[o.TextYAlignment and o.TextYAlignment.Name or "Center"] }
		if not o.TextWrapped then table.insert(s, "white-space:nowrap") end
		if o.TextStrokeTransparency and o.TextStrokeTransparency < 1 then local c = css(o.TextStrokeColor3 or roblox.Color3.new(), o.TextStrokeTransparency) table.insert(s, ("text-shadow:1px 0 %s,-1px 0 %s,0 1px %s,0 -1px %s"):format(c, c, c, c)) end
		if stroke and class == "TextLabel" and stroke.Enabled ~= false then table.insert(s, ("-webkit-text-stroke:%.1fpx %s;paint-order:stroke fill"):format((stroke.Thickness or 1) * 2 * r.k, css(stroke.Color, stroke.Transparency))) end
		table.insert(buf, '<p style="' .. table.concat(s, ";") .. '"><span' .. (if cut then ' class="c"' else "") .. ">" .. esc(text) .. "</span></p>")
	end
	for _, c in o:GetChildren() do draw(c, buf, r.x, r.y) end
	table.insert(buf, "</div>")
end
-- back = cor ou desenho de fundo em html (o mundo atrás da interface)
function T.html(d, back)
	local v = d.cam.ViewportSize
	local dir = "file:///" .. F.DIR
	local buf = { "<!doctype html><meta charset=utf-8><style>" }
	for name, file in FILES do table.insert(buf, ("@font-face{font-family:'%s';src:url('%s%s')}"):format(name, dir, file)) end
	table.insert(buf, ("html,body{margin:0;background:#000}#t{position:relative;width:%dpx;height:%dpx;overflow:hidden;background:#3d6b4a}#t div{position:absolute;isolation:isolate}p{position:absolute;inset:0;margin:0;display:flex;z-index:1}p span{max-width:100%%}.c{overflow:hidden;text-overflow:ellipsis}</style><div id=t>"):format(v.X, v.Y))
	table.insert(buf, back or "")
	for i, g in T.layout(d) do
		table.insert(buf, ('<div style="inset:0;z-index:%d">'):format(i))
		for _, c in g:GetChildren() do draw(c, buf, 0, 0) end
		table.insert(buf, "</div>")
	end
	-- os botões do próprio Roblox (menu e chat), que ficam por cima de tudo
	for _, x in { 14, 66 } do table.insert(buf, ('<div style="z-index:999;left:%dpx;top:8px;width:44px;height:44px;border-radius:22px;background:rgba(18,18,21,.75)"></div>'):format(x)) end
	table.insert(buf, '<div style="z-index:998;left:0;top:0;width:200px;height:58px;border:1px dashed rgba(255,80,80,.6);box-sizing:border-box"></div></div>')
	return table.concat(buf)
end
-- O mundo atrás da interface: cada BillboardGui da luta (bonecos, aviso de golpe, números) no lugar e no tamanho em que a câmera o vê.
-- Devolve o html para o "back" de T.html e a caixa de cada um na tela (T.seen[peça] = { x, y, w, h }).
function T.world(d, tint)
	T.rect, T.canvas, T.seen = {}, {}, {}
	local cam, v = d.cam, d.cam.ViewportSize
	local tan = math.tan(math.rad(cam.FieldOfView / 2))
	local list = {}
	for _, bb in d.ws:GetDescendants() do
		local part = bb.ClassName == "BillboardGui" and bb.Enabled ~= false and bb.Parent
		if not part or not part.Position then continue end
		local off = bb.StudsOffset or roblox.Vector3.new()
		local at = cam.CFrame:PointToObjectSpace(part.Position) + off
		if -at.Z > 1 and -at.Z < 120 then table.insert(list, { bb = bb, part = part, at = at }) end
	end
	table.sort(list, function(a, b) return a.at.Z < b.at.Z end)
	local buf = { ("<div style=\"inset:0;background:linear-gradient(%s)\"></div>"):format(tint or "#6d86a8,#c9b79a 45%,#5a5148 60%") }
	for i, e in list do
		local z = -e.at.Z
		local k = v.Y / (2 * z * tan) -- pixels por stud nessa distância
		local s = e.bb.Size
		local w, h = s.X.Scale * k + s.X.Offset, s.Y.Scale * k + s.Y.Offset
		local x, y = v.X / 2 + e.at.X * k - w / 2, v.Y / 2 - e.at.Y * k - h / 2
		contents(e.bb, x, y, w, h, 1)
		T.seen[e.part] = { x = x, y = y, w = w, h = h, z = z, bb = e.bb }
		table.insert(buf, ("<div style=\"inset:0;z-index:%d\">"):format(i))
		for _, c in e.bb:GetChildren() do draw(c, buf, 0, 0) end
		table.insert(buf, "</div>")
	end
	-- a interface começa por cima de tudo isto
	return "<div style=\"inset:0;z-index:0\">" .. table.concat(buf) .. "</div>"
end
function T.fonts()
	local buf = {}
	for name, file in FILES do table.insert(buf, ("@font-face{font-family:'%s';src:url('file:///%s%s')}"):format(name, F.DIR, file)) end
	return table.concat(buf)
end
-- obra G3b: uma SurfaceGui (ou BillboardGui) sozinha, em pixels, para G3_vista colar na face de uma peça
function T.sheet(g, w, h)
	contents(g, 0, 0, w, h, 1)
	local buf = {}
	for _, c in g:GetChildren() do draw(c, buf, 0, 0) end
	return table.concat(buf)
end
return T
