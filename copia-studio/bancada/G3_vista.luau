--!nocheck
-- Obra G3b: fotografa um pedaço do mapa em três dimensões, no navegador: as peças, os textos nas faces e os desenhos virados para a câmera.
-- uso (de outro teste): V.map(x, z, raio) uma vez -> peças do mapa; V.save(d, caminho, peças, { olho, alvo, noite })
local fs = require("@lune/fs")
local CF = require("@lune/roblox").CFrame
local serde = require("@lune/serde")
local M = require("./servidor")
local V = {}
local function rgb(c) if not c then return { 163, 162, 165 } end return { math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255) } end
local function take(out, c, X, Z, R)
	if c.ClassName ~= "Part" and c.ClassName ~= "WedgePart" or not c.Size or (c.Transparency or 0) >= 0.98 then return end
	local cf, h = c.CFrame or CF.new(c.Position), c.Size.Magnitude / 2
	if math.max(math.abs(cf.X - X), math.abs(cf.Z - Z)) > R + (if h > 200 then 1e5 else h) then return end
	local s = c.Size
	local e = { s = { s.X, s.Y, s.Z }, c = { cf:GetComponents() }, k = rgb(c.Color), t = c.Transparency or 0, n = c.Material ~= nil and c.Material.Name == "Neon", y = c.Shape ~= nil and c.Shape.Name == "Cylinder" }
	table.insert(out, e)
	return e
end
local function guis(c, e, Tela)
	for _, g in c:GetChildren() do
		if g.ClassName == "SurfaceGui" and g.Face ~= nil and g.Face.Name == "Back" then
			local w, h = c.Size.X * g.PixelsPerStud, c.Size.Y * g.PixelsPerStud
			e.g = { w = w, h = h, html = Tela.sheet(g, w, h) }
		end
	end
end
function V.map(X, Z, R)
	local Tela = require("./D_tela")
	local s = M.server("mapa da foto", { studio = true })
	s.over["ServerScriptService/Server/Plugins/MapBuilder"] = nil
	M.spawn(s, function() s.req("ServerScriptService/Server/Plugins/MapBuilder").build() end)
	M.runFor(60)
	local out = {}
	local function walk(o) for _, c in o:GetChildren() do local e = take(out, c, X, Z, R) if e then guis(c, e, Tela) end walk(c) end end
	walk(s.workspace:FindFirstChild("World"))
	return out
end
function V.save(d, path, map, o)
	local Tela = require("./D_tela")
	local parts, bills = table.clone(map), {}
	local at = o.at
	-- na bancada o chão é y = 0; no mapa montado ele fica um palmo acima: quem nasceu do chão sobe junto
	local walk
	function walk(x, up)
		for _, c in x:GetChildren() do
			if c.Name == "World" then local b = c:FindFirstChild("WantedBoard") if b then walk(b, up) end continue end
			if c.Name == "Pavio" or c.Name == "HumanoidRootPart" then continue end
			if c.Name == "WantedViews" then up = 0.46 end
			local e = take(parts, c, at.X, at.Z, 60)
			if e then e.c[2] += up guis(c, e, Tela) end
			for _, bb in c:GetChildren() do
				if bb.ClassName ~= "BillboardGui" or bb.Enabled == false or not c.Position then continue end
				local S = bb.Size
				if S.X.Scale > 0 then
					local k = 40
					local q, off = c.Position, bb.StudsOffset
					table.insert(bills, { p = { q.X, q.Y + up, q.Z }, o = if off then { off.X, off.Y, off.Z } else { 0, 0, 0 }, w = S.X.Scale, h = S.Y.Scale, k = k, html = Tela.sheet(bb, S.X.Scale * k, S.Y.Scale * k) })
				else
					local so, w = bb.SizeOffset, bb.StudsOffsetWorldSpace
					table.insert(bills, { p = { c.Position.X, c.Position.Y + up + (if w then w.Y else 0), c.Position.Z }, px = { S.X.Offset, S.Y.Offset }, so = if so then so.Y else 0, html = Tela.sheet(bb, S.X.Offset, S.Y.Offset) })
				end
			end
			walk(c, up)
		end
	end
	walk(d.ws, 0)
	local data = serde.encode("json", { parts = parts, bills = bills, eye = { o.eye.X, o.eye.Y, o.eye.Z }, at = { at.X, at.Y, at.Z }, night = o.night == true })
	fs.writeFile(path, [==[<!doctype html><meta charset=utf-8><style>]==] .. Tela.fonts() .. [==[html,body{margin:0;overflow:hidden}#v{position:relative;width:900px;height:500px;overflow:hidden}#v.d{background:linear-gradient(#8fc4ea,#cfe4ee 60%)}#v.n{background:linear-gradient(#1a2350,#33406e 60%)}
#s,#s>div{position:absolute;left:0;top:0;transform-origin:0 0;transform-style:preserve-3d}#s div div{position:absolute}#v>p>div,#v>p>div div{position:absolute}p{margin:0}
#s div p,#v p p{position:absolute;inset:0;margin:0;display:flex;z-index:1}p span{max-width:100%}</style><div id=v><div id=s></div></div><script>const D=]==] .. data:gsub("</", "<\\/") .. [==[;
const v=document.getElementById('v'),s=document.getElementById('s'),W=900,H=500,U=24;v.className=D.night?'n':'d';
const sub=(a,b)=>a.map((x,i)=>x-b[i]),dot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2],cr=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]],nm=a=>{const l=Math.hypot(...a);return a.map(x=>x/l)};
const E=D.eye,f=nm(sub(D.at,E)),r=nm(cr(f,[0,1,0])),u=cr(r,f),F=H/2/Math.tan(35*Math.PI/180);v.style.perspective=F+'px';v.style.perspectiveOrigin='50% 50%';
// do mundo para a câmera, já em pixels do css (x à direita, y para baixo, z para quem olha)
const cam=p=>{const q=sub(p,E);return[W/2+dot(q,r)*U,H/2-dot(q,u)*U,F-dot(q,f)*U]};
const L=D.night?.5:1,sun=nm([-.45,.8,.4]);
function plane(o,ax,ay,w,h,html,col,op,round){ // o = canto de cima à esquerda; ax, ay = lados em studs para w, h pixels
 const A=cam(o),X=cam(o.map((x,i)=>x+ax[i])),Y=cam(o.map((x,i)=>x+ay[i])),a=X.map((x,i)=>(x-A[i])/w),b=Y.map((x,i)=>(x-A[i])/h),n=nm(cr(a,b));
 if([A,X,Y].every(p=>p[2]>F-4))return;const e=document.createElement('div');e.style.cssText=`width:${w}px;height:${h}px;transform:matrix3d(${[...a,0,...b,0,...n,0,...A,1].map(x=>x.toFixed(5)).join(',')});${col?`background:${col};`:''}${op<1?`opacity:${op};`:''}${round?'border-radius:50%;':''}`;if(html){e.style.willChange="transform";e.style.overflow="visible";e.innerHTML=html}s.append(e)}
for(const p of D.parts){const c=p.c,o=c.slice(0,3),ex=[c[3],c[6],c[9]],ey=[c[4],c[7],c[10]],ez=[c[5],c[8],c[11]],[x,y,z]=p.s;
 const at=(i,j,k)=>o.map((q,n)=>q+ex[n]*i*x/2+ey[n]*j*y/2+ez[n]*k*z/2),mul=(a,k)=>a.map(q=>q*k);
 const faces=[[ez,at(-1,1,1),mul(ex,x),mul(ey,-y),x,y],[mul(ez,-1),at(1,1,-1),mul(ex,-x),mul(ey,-y),x,y],[ex,at(1,1,1),mul(ez,-z),mul(ey,-y),z,y],[mul(ex,-1),at(-1,1,-1),mul(ez,z),mul(ey,-y),z,y],[ey,at(-1,1,-1),mul(ex,x),mul(ez,z),x,z],[mul(ey,-1),at(-1,-1,1),mul(ex,x),mul(ez,-z),x,z]];
 faces.forEach(([n,q,ax,ay,w,h],i)=>{if(dot(n,sub(E,q))<=0)return;const k=p.n?1.1:(.66+.4*Math.max(0,dot(n,sun)))*L,col=`rgb(${p.k.map(q=>Math.min(255,q*k)|0)})`;
  if(p.y&&i!=2&&i!=3&&x<1)return;plane(q,ax,ay,Math.max(2,w*U),Math.max(2,h*U),'',col,1-p.t,p.y&&(i==2||i==3));
  if(i==0&&p.g)plane(q.map((a,j)=>a+ez[j]*.03),ax,ay,p.g.w,p.g.h,p.g.html,'',1)})}
// os desenhos virados para a câmera vão por cima das peças (o navegador corta planos que se cruzam); o que ficaria abaixo do chão é cortado
D.bills.sort((a,b)=>dot(sub(b.p,E),f)-dot(sub(a.p,E),f));
for(const b of D.bills){if(b.w){const c=b.p.map((q,i)=>q+r[i]*b.o[0]+u[i]*b.o[1]-f[i]*b.o[2]),q=sub(c,E),z=dot(q,f);if(z<1)continue;
 const k=F/z,w=b.w*k,h=b.h*k,x=W/2+dot(q,r)*k-w/2,y=H/2-dot(q,u)*k-h/2,g=sub([b.p[0],.3,b.p[2]],E),gy=H/2-dot(g,u)/dot(g,f)*F-y;
 const e=document.createElement("p");e.innerHTML=`<div style="left:${x}px;top:${y}px;width:${w}px;height:${Math.max(0,gy)}px;overflow:hidden"><div style="transform-origin:0 0;transform:scale(${k/b.k});width:${b.w*b.k}px;height:${b.h*b.k}px">${b.html}</div></div>`;v.append(e)}
 else{const q=sub(b.p,E),z=dot(q,f);if(z<1)continue;const e=document.createElement('p');e.innerHTML=`<div style="left:${W/2+dot(q,r)/z*F-b.px[0]/2}px;top:${H/2-dot(q,u)/z*F-b.px[1]/2-b.so*b.px[1]}px;width:${b.px[0]}px;height:${b.px[1]}px">${b.html}</div>`;v.append(e)}}
</script>]==])
end
return V
