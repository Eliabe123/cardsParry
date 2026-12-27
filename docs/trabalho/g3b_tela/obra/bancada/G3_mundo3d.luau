--!nocheck
-- Obra G3: o fundo da foto com as peças 3D de verdade (chão, colunas, discos de luz, sombras), que a bancada não desenhava: quem abre a página
-- pinta cada bloco numa tela com profundidade. Por cima vão os bonecos de Tela.world, com o brilho (bb.Brightness) que cada um tem na hora.
-- uso: back = require("./G3_mundo3d")(Tela, d)
local FACES = { { 1, 2, 4, 3, 0 }, { 5, 7, 8, 6, 0 }, { 1, 5, 6, 2, -1 }, { 3, 4, 8, 7, 1 }, { 1, 3, 7, 5, 2 }, { 2, 6, 8, 4, 2 } }
local JS = [[
const S=1.4,C=document.getElementById('w3'),X=C.getContext('2d'),I=X.createImageData(W,H),D=I.data,Z=new Float32Array(W*H).fill(1e9);
for(let i=0;i<W*H;i++){const t=Math.floor(i/W)/H;D[i*4]=SKY[0]*(1-t*.5);D[i*4+1]=SKY[1]*(1-t*.5);D[i*4+2]=SKY[2]*(1-t*.4);D[i*4+3]=255}
function tri(a,b,c,r,g,bl,al){const x0=Math.max(0,Math.ceil(Math.min(a[0],b[0],c[0]))),x1=Math.min(W-1,Math.floor(Math.max(a[0],b[0],c[0]))),y0=Math.max(0,Math.ceil(Math.min(a[1],b[1],c[1]))),y1=Math.min(H-1,Math.floor(Math.max(a[1],b[1],c[1])));
const d=(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0]);if(Math.abs(d)<1e-6)return;
for(let y=y0;y<=y1;y++)for(let x=x0;x<=x1;x++){const u=((b[0]-x)*(c[1]-y)-(b[1]-y)*(c[0]-x))/d,v=((c[0]-x)*(a[1]-y)-(c[1]-y)*(a[0]-x))/d,w=1-u-v;if(u<0||v<0||w<0)continue;
const q=1/(u/a[2]+v/b[2]+w/c[2]),i=y*W+x;if(q>=Z[i])continue;if(al>.98)Z[i]=q;const j=i*4;D[j]+=(r-D[j])*al;D[j+1]+=(g-D[j+1])*al;D[j+2]+=(bl-D[j+2])*al}}
for(const f of F)for(let i=2;i<f.p.length;i++)tri(f.p[0],f.p[i-1],f.p[i],f.c[0],f.c[1],f.c[2],f.a);
X.putImageData(I,0,0);
]]
return function(Tela, d)
	local V3 = require("@lune/roblox").Vector3
	local cam, v = d.cam, d.cam.ViewportSize
	local tan = math.tan(math.rad(cam.FieldOfView / 2))
	local k = v.Y / (2 * tan)
	local solid, glass = {}, {}
	for _, p in d.ws:GetDescendants() do
		if (p.ClassName ~= "Part" and p.ClassName ~= "WedgePart") or not p.Size or not p.Color or (p.Transparency or 0) >= 0.99 then continue end
		local cf = p.CFrame
		if not cf then continue end
		local neon = p.Material and p.Material.Name == "Neon"
		local s = p.Size / 2
		local at = {}
		for i, o in { { -1, -1, -1 }, { 1, -1, -1 }, { -1, 1, -1 }, { 1, 1, -1 }, { -1, -1, 1 }, { 1, -1, 1 }, { -1, 1, 1 }, { 1, 1, 1 } } do at[i] = cam.CFrame:PointToObjectSpace(cf:PointToWorldSpace(V3.new(o[1] * s.X, o[2] * s.Y, o[3] * s.Z))) end
		for n, f in FACES do
			local poly = {}
			for i = 1, 4 do -- corta no plano da câmera
				local a, b = at[f[i]], at[f[i % 4 + 1]]
				local ia, ib = -a.Z > 0.5, -b.Z > 0.5
				if ia then table.insert(poly, a) end
				if ia ~= ib then table.insert(poly, a:Lerp(b, (-0.5 - a.Z) / (b.Z - a.Z))) end
			end
			if #poly < 3 then continue end
			local shade = if neon then 1 elseif n == 4 then 1 elseif n == 3 then 0.45 elseif n <= 2 then 0.78 else 0.64
			local c, t = p.Color, p.Transparency or 0
			local pts, far = {}, 0
			for i, q in poly do pts[i] = ("[%.1f,%.1f,%.2f]"):format(v.X / 2 + q.X * k / -q.Z, v.Y / 2 - q.Y * k / -q.Z, -q.Z) far += -q.Z / #poly end
			if t > 0.02 and n ~= 4 then continue end -- peça de vidro: só o tampo, que é o que se vê
			table.insert(if t > 0.02 then glass else solid, { far = far, s = ("{p:[%s],c:[%d,%d,%d],a:%.2f}"):format(table.concat(pts, ","), c.R * 255 * shade, c.G * 255 * shade, c.B * 255 * shade, 1 - t) })
		end
	end
	table.sort(glass, function(a, b) return a.far > b.far end)
	local all = {}
	for _, list in { solid, glass } do for _, f in list do table.insert(all, f.s) end end
	-- o brilho de cada boneco: escurece as cores só para a foto
	local undo = {}
	for _, bb in d.ws:GetDescendants() do
		local q = bb.ClassName == "BillboardGui" and bb.Brightness
		if type(q) == "number" and q < 1 then
			for _, f in bb:GetDescendants() do
				local c = f.ClassName == "Frame" and f.BackgroundColor3
				if c then undo[f] = c f.BackgroundColor3 = c:Lerp(require("@lune/roblox").Color3.new(0, 0, 0), 1 - q) end
			end
		end
	end
	local world = Tela.world(d, "transparent,transparent")
	for f, c in undo do f.BackgroundColor3 = c end
	local sky = d.sky or { 126, 160, 190 }
	return ('<canvas id="w3" width="%d" height="%d" style="position:absolute;left:0;top:0"></canvas><script>const W=%d,H=%d,SKY=[%d,%d,%d],F=[%s];%s</script>'):format(v.X, v.Y, v.X, v.Y, sky[1], sky[2], sky[3], table.concat(all, ","), JS) .. world
end
