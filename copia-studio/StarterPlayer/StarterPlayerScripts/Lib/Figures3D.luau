--!strict
-- Figuras articuladas locais. Unidades de oficina: seis por personagem.
local Gen = require(script.Parent.SpriteGen)
local R = {}
local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local steel, bronze, gold = rgb(90,108,119),rgb(139,85,48),rgb(223,174,92)
local ink, leather, bone = rgb(22,24,32),rgb(60,38,36),rgb(218,202,164)
local metal, glow = Enum.Material.Metal, Enum.Material.Neon
local families = {
 brasinha="wolf",fagulha="bird",forjao="giant",lume="spirit",
 gotinha="knight",maresia="spirit",bolha="giant",anzol="wolf",
 zunido="wolf",pedraio="giant",chispa="bird",pilha="spirit",
 pluma="bird",rajada="wolf",redemunho="spirit",ventania="bird",
 cascalho="giant",raiz="knight",geodo="spirit",tocaia="wolf"
}
local colors = {
 brasinha={0x51222A,0xB64223,0xFF9A33},fagulha={0x65252D,0xE65B22,0xFFCB63},forjao={0x382E35,0x8F4837,0xFF7226},lume={0x753124,0xDE8E42,0xFFF1AB},
 gotinha={0x122C43,0x247789,0x69F9FF},maresia={0x1F4354,0x52B7A7,0xBDFFEA},bolha={0x2B3762,0x5581A7,0x81CFFF},anzol={0x142338,0x306373,0x8DE7E4},
 zunido={0x392342,0x8357A5,0xFFDC47},pedraio={0x39334E,0x785D9C,0xFFC352},chispa={0x372049,0xAA547C,0xFFE95A},pilha={0x433259,0xA0874D,0xE1FF61},
 pluma={0x203F46,0x68A79A,0xD1FFE7},rajada={0x2C4B53,0x8BBDB7,0xA0FFF1},redemunho={0x263A4E,0x62799A,0xB5FEFF},ventania={0x263649,0x517F91,0x54FFC4},
 cascalho={0x44332B,0x8B654A,0xFFB856},raiz={0x362827,0x657335,0xD7FA77},geodo={0x382F46,0x9470A8,0xF7A1FF},tocaia={0x2F3027,0x71523A,0xF3BD57}
}
local function hex(x:number):Color3 return rgb(math.floor(x/65536),math.floor(x/256)%256,x%256) end
type Piece = {p:BasePart, cf:CFrame, color:Color3}
function R.create(spec:Gen.Spec,scale:number,parent:Instance)
 local id=spec.species or "brasinha"
 local kind=if spec.kind=="creature" then families[id] or "giant" else "human"
 local tones=colors[id] or colors.brasinha
 local dark,mid,light=hex(tones[1]),hex(tones[2]),hex(tones[3])
 if spec.gold then dark,mid,light=leather,gold,rgb(255,239,167)
 elseif spec.shiny then dark,mid,light=dark:Lerp(steel,.5),mid:Lerp(bone,.54),rgb(255,242,190) end
 local model=Instance.new("Model")
 model.Name="Figura_"..(if kind=="human" then "Vigia" else id)
 local groups:{[string]:{Piece}}={}
 local piv:{[string]:Vector3}={}
 local group="body"
 local function joint(name:string,x:number,y:number,z:number)
  group=name
  piv[name]=V(x,y,z)*scale
  groups[name]={}
 end
 joint("body",0,2.7,0)
 local function shape(x:number,y:number,z:number,w:number,h:number,d:number,col:Color3,rot:CFrame?,form:string?,mat:Enum.Material?)
  local b:BasePart
  if form=="w" then b=Instance.new("WedgePart") else
   local p=Instance.new("Part")
   if form=="o" then p.Shape=Enum.PartType.Ball elseif form=="c" then p.Shape=Enum.PartType.Cylinder end
   b=p
  end
  b.Anchored=true b.CanCollide=false b.CanQuery=false b.CanTouch=false b.CastShadow=w*h*d>.12
  b.Material=mat or Enum.Material.SmoothPlastic b.Color=col b.Size=V(w,h,d)*scale
  b.Name=group b.Parent=model
  table.insert(groups[group],{p=b,cf=C(V(x,y,z)*scale-piv[group])*(rot or CFrame.identity),color=col})
 end
 local function bar(a:Vector3,b:Vector3,w:number,h:number,col:Color3,mat:Enum.Material?)
  local p=(a+b)/2
  shape(p.X,p.Y,p.Z,w,h,(a-b).Magnitude,col,CFrame.lookAt(Vector3.zero,b-a,V(0,0,1):Cross((b-a).Unit).Magnitude<.01 and V(0,1,0) or V(0,0,1)),nil,mat)
 end
 local function jewel(x:number,y:number,z:number,r:number,col:Color3)
  shape(x,y,z,r*1.4,r*1.4,r*.55,bronze,A(0,0,.785),nil,metal)
  shape(x,y,z+r*.23,r,r,r*.42,col,A(0,0,.785),nil,glow)
 end
 local sides={-1,1}
 local vault=game:GetService("ReplicatedStorage"):FindFirstChild("DuelArt")
 local hero=kind=="human" and not Gen.look(spec.appearance).prop
 local prop=Gen.look(spec.appearance).prop
 local ranger=kind=="human" and prop=="hat"
 local template=if vault then vault:FindFirstChild(if hero then "trainer" elseif ranger then "ranger" elseif kind=="human" then "" else id) else nil
 local sculpt=template and template:IsA("Model")
 if template and template:IsA("Model") then
  local source=template:Clone()
  local box,sz=source:GetBoundingBox()
  local wolf=kind=="wolf"
  local wings=kind=="bird" or kind=="spirit"
  local factor=(if wolf then 5.48 elseif wings then 4.55 elseif kind=="human" then 6.02 elseif kind=="giant" then 5.7 else 6.36)/sz.Y
  local function atMesh(p:BasePart):CFrame
   local loc=A(0,math.pi,0)*box:ToObjectSpace(p.CFrame)
   return C((loc.Position+V(0,sz.Y/2,0))*factor)*loc.Rotation
  end
  if kind=="knight" then
   shape(.23,5.35,.31,.57,.56,.56,dark,nil,"o")
  end
  for _,p in source:GetDescendants() do
   if not p:IsA("MeshPart") then continue end
   local cf=atMesh(p)
   local n=p.Name
   local side=if n:find("left") then "-1" else "1"
   local g=if n:find("head") or n:find("helmet") then "head" elseif n:find("tail") then "tail" elseif n:find("arm") or n:find("front") or n:find("wing") then "arm"..side elseif n:find("leg") then "leg"..side else "body"
   local pos=cf.Position
   if n:find("helmet") then cf-=V(0,.13,0) end
   if not groups[g] then
    if g=="head" then joint(g,pos.X,pos.Y-(if wolf then .82 else .5),pos.Z-(if wolf then .52 else .18))
    elseif g=="tail" then joint(g,0,if wings then 2.31 else 3.06,if wings then -.32 else -1.29)
    elseif g:find("arm") then joint(g,if wings then pos.X*.36 else pos.X,if wings then 3.01 elseif wolf then 2.48 elseif kind=="giant" then 3.45 else 4.54,if wolf then 1.18 elseif wings then .45 else 0)
    else joint(g,pos.X,if wolf then 2.78 elseif hero then 1.55 else 2.81,pos.Z) end
   end
   p.Size*=factor*scale
   p.Parent=model
   p.CastShadow=true
   if spec.shiny then p.Color=rgb(183,227,255) elseif spec.gold then p.Color=rgb(255,214,119) end
   if hero and g=="body" then
    local colors=Gen.look(spec.appearance).outfit
    p.Color=Color3.new(1,1,1):Lerp(rgb(colors[1],colors[2],colors[3]),.19)
   end
   table.insert(groups[g],{p=p,cf=C(cf.Position*scale-piv[g])*cf.Rotation,color=p.Color})
  end
  source:Destroy()
 elseif kind=="human" or kind=="knight" then
  local human=kind=="human"
  local look=Gen.look(spec.appearance)
  local function tone(t:{number}):Color3 return rgb(t[1],t[2],t[3]) end
  local cloth=if human then tone(look.outfit):Lerp(ink,.31) else mid
  local plate=if human then steel else dark:Lerp(steel,.35)
  local edge=if human then gold elseif id=="raiz" then bronze else rgb(146,199,194)
  if human then light=rgb(255,161,62) end
  shape(0,3.42,0,1.33,1.69,.84,ink,nil,"o")
  shape(0,3.72,.09,1.47,1.14,.87,plate,A(.09,0,0),"o",metal)
  for i=0,2 do
   shape(0,3.46-.235*i,.19,1.21-.06*i,.25,.59,if i%2==0 then plate else plate:Lerp(ink,.22),A(-.1,0,0),nil,metal)
  end
  bar(V(-.62,4.15,.43),V(.49,3.1,.5),.13,.1,leather)
  shape(0,2.78,0,1.27,.28,.96,leather)
  shape(0,2.8,.5,.36,.23,.11,edge,nil,nil,metal)
  shape(0,2.8,.57,.19,.09,.05,ink)
  shape(0,2.32,.48,.54,.72,.12,if look.prop=="apron" then leather else cloth,A(-.12,0,0))
  shape(0,2.01,.53,.53,.052,.13,edge)
  for _,s in sides do
   shape(.55*s,2.42,0,.41,.75,.88,plate,A(0,0,s*.19),nil,metal)
   joint("leg"..s,s*.36,2.55,0)
   local z=s*.19
   shape(.41*s,1.92,z,.52,1.34,.58,ink,A(-s*.21,0,s*.07))
   shape(.46*s,.77,z,.5,1.13,.54,leather,A(s*.06,0,0))
   shape(.46*s,.26,z+.12,.57,.47,.88,ink,A(0,s*.13,0))
   shape(.46*s,.32,z+.43,.56,.29,.42,plate,A(.19,s*.13,0),"o",metal)
   shape(.46*s,1.29,z+.19,.58,.56,.43,plate,nil,"o",metal)
   for _,y in {.61,1.04} do shape(.46*s,y,z,.525,.078,.57,bronze) end
   joint("arm"..s,s*.85,4,0)
   shape(s*.91,3.57,0,.46,1.08,.55,ink,A(0,0,s*.12))
   shape(s*.94,4.01,0,.88,.72,1.02,plate,A(0,0,s*.21),"o",metal)
   shape(s*.97,3.87,0,.87,.14,.98,edge,A(0,0,s*.21),"o",metal)
   shape(s*.99,3.11,.26,.49,.89,.51,plate,A(-.57,0,0),nil,metal)
   shape(s*.99,2.86,.43,.52,.13,.55,edge,A(-.57,0,0))
   shape(s*.99,2.65,.59,.49,.5,.48,leather,nil,"o")
   if s==1 and human and (not look.prop or look.prop=="band" or look.prop=="hood") then
    local angle=A(-.22,-.82,-.21)
    shape(1,2.82,1,.59,.89,.092,edge,angle,nil,metal)
    shape(.954,2.847,1.041,.516,.8,.057,ink,angle)
    shape(.919,2.857,1.078,.263,.263,.052,bronze,angle*A(0,0,.785))
    shape(.89,2.866,1.109,.16,.16,.04,light,angle*A(0,0,.785),nil,glow)
   elseif s==1 and not human then
    bar(V(.99,2.8,.3),V(.99,2.42,1.03),.12,.12,bronze)
    shape(.99,2.43,1.02,.16,.91,.12,edge,A(.46,0,0),nil,metal)
    bar(V(.99,2.43,1),V(.99,1.33,3.17),.105,.27,if human then rgb(180,197,203) else edge,metal)
    bar(V(1.052,2.43,1),V(1.052,1.35,3.12),.035,.044,light,glow)
    shape(.99,1.21,3.4,.098,.26,.62,edge,A(.47,0,0),"w",metal)
   elseif s==-1 and (not human or look.prop=="band") then
    shape(-1.27,3,.53,.19,1.68,1.18,edge,A(-.17,0,0),"c",metal)
    shape(-1.38,3,.53,.13,1.51,1.02,dark,A(-.17,0,0),"c")
    shape(-1.47,3,.53,.09,.46,.46,light,A(.78,0,0),nil,glow)
   end
  end
  joint("cape",0,4.21,-.39)
  for i=-2,2 do
   local h=3.18-.21*math.abs(i)+.12*math.sin(i*4)
   shape(i*.388,4.21-h*.48,-.85+.06*math.abs(i),.48,h,.17,cloth:Lerp(ink,.13*(i%2)),A(.31,0,i*.079))
   shape(i*.48,4.24-h*.96,-1.3+.06*math.abs(i),.46,.08,.18,bronze,A(.31,0,i*.079))
  end
  joint("head",0,4.4,0)
  shape(0,4.34,.01,1.59,.52,1.22,cloth,A(.12,0,-.09),"o")
  jewel(.36,4.26,.565,.18,light)
  if human and look.prop~="hood" then
   local hair=tone(look.hair):Lerp(ink,.18)
   local skin=tone(look.skin)
   shape(0,5.02,.045,.99,1.22,.98,skin,nil,"o")
   shape(0,5.36,-.08,1.16,.99,1.15,hair,A(.18,0,-.10),"o")
   shape(0,5.02,-.31,1.08,1.21,.85,hair,nil,"o")
   for _,s in sides do
    shape(s*.46,5.06,.1,.23,.77,.49,hair,A(-.18,0,s*.12),"o")
    shape(s*.216,5.02,.503,.236,.085,.07,ink,A(0,s*.4,s*.12))
    shape(s*.197,5.02,.543,.065,.058,.032,gold)
    shape(s*.216,5.13,.49,.299,.07,.09,hair,A(0,s*.34,s*.19))
    shape(s*.49,4.93,0,.16,.32,.2,skin,nil,"o")
   end
   shape(0,4.94,.53,.12,.21,.13,skin,A(-.18,0,0),"w")
   shape(0,4.65,.22,1.04,.52,.86,if look.prop=="beard" then hair else cloth,A(-.17,0,0),"o")
   for i=-2,2 do
    shape(.19*i,5.46+.07*math.cos(i),.38,.28,.54,.48,hair:Lerp(ink,.09*(i%2)),A(.56,.17*i,-.33),"w")
   end
   if look.style==2 then shape(0,5.56,-.69,.67,.66,.65,hair,nil,"o")
   elseif look.style==3 then shape(0,4.7,-.57,1.12,1.71,.54,hair,A(.21,0,0),"o") end
   if look.prop=="hat" then
    shape(0,5.51,0,.115,1.94,1.86,leather,A(0,0,1.5),"c")
    shape(0,5.78,0,.5,1.15,1.13,leather,A(0,0,1.5),"c")
   elseif look.prop=="band" then shape(0,5.28,0,1.18,.15,1.14,cloth,nil,"o") end
  else
   shape(0,5.06,-.1,1.39,1.68,1.34,if human then cloth else plate,nil,"o")
   shape(0,5.02,.42,1.11,1.13,.54,ink,nil,"o")
   for _,s in sides do
    shape(s*.245,5.05,.69,.37,.082,.07,light,A(0,.23*s,.28*s),nil,glow)
    shape(s*.48,4.78,.48,.22,.92,.29,plate,A(.21,0,s*.29),nil,metal)
    shape(s*.36,5.33,.55,.77,.14,.28,edge,A(0,.26*s,.43*s),nil,metal)
    if not human then
     shape(s*.57,5.6,-.26,.32,1.31,.78,mid,A(.18,math.pi,s*-.34),"w")
     shape(s*.72,5.99,-.62,.1,.93,.21,edge,A(-.39,0,-s*.32),nil,metal)
    end
   end
   jewel(0,5.5,.55,.21,light)
   if id=="raiz" then
    for _,s in sides do
     bar(V(.5*s,5.38,0),V(1.22*s,6.44,-.5),.24,.21,bronze)
     bar(V(.95*s,6,-.31),V(1.66*s,6.12,-.35),.14,.14,bone)
     shape(1.26*s,6.39,-.54,.42,.83,.39,mid,A(.41,0,-.7*s),"w")
    end
   end
  end
 elseif kind=="wolf" then
  local flame=id=="brasinha"
  shape(0,2.17,-.13,1.73,1.88,3.53,dark,A(-.11,0,0),"o")
  shape(0,2.5,.87,2.13,2.37,2.05,mid,nil,"o")
  shape(0,2.35,1.41,1.55,2.01,1.35,if flame then bone else steel,A(-.37,0,0),"o")
  for _,s in sides do
   for i=0,2 do
    shape(s*(.81-.09*i),2.76-i*.28,.61-i*.36,.65,1.13,1.69,if i==1 then mid else dark,A(.4,0,s*.41),"w")
   end
   for _,j in sides do
    joint((if j==1 then "arm" else "leg")..s,.63*s,2.32,j*1.09)
    shape(.66*s,1.78,1.12*j,.91,1.66,1.05,if j==1 then dark else mid,A(.24,0,0),"o")
    shape(.66*s,.99,j*1.16-.09,.53,1.55,.54,dark,A(-.19,0,0))
    shape(.66*s,.69,j*1.16,.58,.16,.58,if flame then bronze else steel)
    shape(.66*s,.33,j*1.16+.17,.72,.62,1.03,ink,nil,"o")
    for k=-1,1 do shape(.66*s+.18*k,.23,j*1.16+.6,.133,.21,.41,bone,A(0,math.pi,0),"w") end
   end
  end
  joint("head",0,2.95,1)
  shape(0,3.46,1.44,1.82,1.58,1.87,mid,A(-.15,0,0),"o")
  shape(0,3.05,2.21,1.24,.81,1.54,mid:Lerp(bone,.54),A(.13,0,0),"o")
  shape(0,3.08,2.83,.64,.34,.42,ink,nil,"o")
  shape(0,2.82,2.37,.91,.11,.98,ink,A(.11,0,0))
  for _,s in sides do
   shape(.65*s,4.19,1.12,.68,1.74,1.02,dark,A(-.24,math.pi,-.29*s),"w")
   shape(.69*s,4.27,1.28,.41,1.19,.78,mid,A(-.24,math.pi,-.29*s),"w")
   shape(.64*s,3.55,2.01,.66,.38,.25,ink,A(0,s*.83,.32*s),"o")
   shape(.66*s,3.55,2.104,.44,.13,.155,light,A(0,s*.83,.29*s),nil,glow)
   shape(.71*s,3.81,1.91,.89,.2,.35,dark,A(0,s*.82,.38*s))
   shape(.85*s,3.13,1.72,.38,.17,1.21,bronze,A(.44,0,.33*s),nil,metal)
   shape(.82*s,3.12,1.31,.72,1.29,1.53,mid,A(.62,0,s*.49),"w")
   shape(.43*s,2.78,2.49,.14,.35,.19,bone,A(math.pi,0,0),"w")
  end
  jewel(0,3.9,2.17,.23,light)
  if id=="tocaia" then
   for _,s in sides do shape(.61*s,3.16,2.67,.21,1.19,.31,bone,A(0,0,-.28*s),"w") end
  elseif id=="anzol" then
   shape(0,4.3,1.12,.2,1.29,1.91,light,A(.2,0,0),"w")
  elseif id=="rajada" then
   for _,s in sides do for i=1,3 do shape(.92*s,3.56-i*.22,.88-i*.24,.28,.52,2.53,bone,A(.47,0,-.27*s),"w") end end
  elseif id=="zunido" then
   for _,s in sides do shape(.57*s,4.57,.71,.23,1.99,.5,light,A(-.55,0,-.34*s),"w",glow) end
  end
  joint("tail",0,2.31,-1.38)
  for i=1,5 do
   local q=i/5
   if flame and i>2 then shape(-.23,2.17+q*q*2.3,-1.63-q*2.26,.49,.68,1.72,mid,A(.39+q,0,.21),"w") end
   shape(0,2.23+q*q*2.3,-1.36-q*2.28,1.07-.095*i,1.14-.065*i,1.67,if i==5 then light elseif i>1 then mid else dark,A(.3+q,0,0),if i>3 then "w" else "o",if i==5 then glow else nil)
   if i>1 then shape(.31,2.25+q*q*2.3,-1.45-q*2.28,.21,.27,1.13,light,A(q+.27,0,0),"w",glow) end
  end
 else
  local bird=kind=="bird"
  local giant=kind=="giant"
  local h=if giant then 3 else 3.25
  shape(0,h,0,if giant then 3.1 else 1.93,2.66,2,dark,nil,"o")
  for i=0,2 do shape(0,h+.42-i*.43,.73,2.03-.4*i,.69,.64,mid,A(-.22,0,0),"o",metal) end
  jewel(0,h,.99,.5,light)
  for _,s in sides do
   joint("arm"..s,s*.94,h+.69,0)
   if giant then
    shape(s*1.77,h+.43,0,1.64,1.78,1.84,mid,A(.2,.22,s*.35),nil,metal)
    shape(s*2.14,2.12,.29,1.26,1.76,1.47,dark,A(-.24,0,s*.18))
    shape(s*2.14,2.3,.29,1.32,.16,1.53,light,A(-.24,0,s*.18),nil,glow)
    joint("leg"..s,s*.8,2,0)
    shape(s*.82,1,0,1.15,1.94,1.33,mid)
    shape(s*.82,.42,.21,1.33,.78,1.88,dark)
   else
    for i=0,4 do
     shape(s*(1.13+.42*i),h+.19+.22*i,-.2*i,.61,1.49+.21*i,.82,if i==4 then light elseif i%2==0 then mid else dark,A(.27,0,s*(if bird then -1.13 else .22)),"w",if i==4 then glow else nil)
    end
   end
  end
  joint("head",0,h+.83,0)
  shape(0,h+1.28,.26,1.73,1.51,1.63,mid,nil,"o")
  shape(0,h+1.29,.85,1.59,.83,.71,ink,nil,"o")
  if bird then shape(0,h+1.04,1.37,.61,.69,1.16,gold,A(0,math.pi,0),"w") end
  for _,s in sides do
   shape(s*.37,h+1.33,1.17,.55,.16,.13,light,A(0,s*.31,s*.25),nil,glow)
   shape(s*.71,h+1.91,0,.52,1.29,.78,if giant then bone else dark,A(.28,0,-s*.44),"w")
  end
  if id=="geodo" or id=="pedraio" or id=="cascalho" then
   for i=-2,2 do shape(.43*i,h+1.97-.15*math.abs(i),-.19,.36,if id=="cascalho" then .69 else 1.31,.49,if i%2==0 then mid else light,A(-.22,0,-.38*i),"w") end
  elseif id=="bolha" or id=="maresia" then
   for i=0,7 do shape(1.33*math.cos(i*.785),h+1+1.27*math.sin(i*.785),-.44,.38,.38,.38,if i%2==0 then mid else light,nil,"o") end
  elseif id=="ventania" or id=="pilha" or id=="lume" then
   for i=0,9 do shape(.97*math.cos(i*.628),h+1.63+.97*math.sin(i*.628),-.44,.12,.6,.14,light,A(0,0,i*.628),nil,glow) end
  elseif id=="chispa" or id=="fagulha" or id=="redemunho" then
   for i=1,3 do shape(0,h+2+i*.13,-.23*i,.32,1.26,1.12,if i==1 then light else mid,A(-.48,0,0),"w") end
  end
  if not giant then
   joint("tail",0,2.66,-.32)
   for i=-1,1 do shape(i*.51,1.82,-.72,.55,2.1,.72,if i==0 then mid else dark,A(.55,0,i*.31),"w") end
  end
 end
 joint("fx",0,0,0)
 for i=1,6 do shape(0,0,0,.064,.18+.041*i,.06,light,A(0,0,i),nil,glow) end
 local parts:{BasePart}={}
 local frames:{CFrame}={}
 local trail:Trail?=nil
 local limb=if kind=="wolf" then groups.head elseif kind=="bird" or kind=="spirit" then groups["arm1"] else groups.arm1
 if limb and limb[1] and parent==workspace then
  local arm=limb[1].p
  local function pin(y:number):Attachment
   local a=Instance.new("Attachment")
   a.Position=Vector3.new(0,arm.Size.Y*y,0)
   a.Parent=arm
   return a
  end
  local ribbon=Instance.new("Trail")
  ribbon.Enabled=false
  ribbon.Attachment0=pin(if kind=="wolf" then .24 else -.23)
  ribbon.Attachment1=pin(-.46)
  ribbon.Color=ColorSequence.new(light,mid)
  ribbon.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.08),NumberSequenceKeypoint.new(.4,.51),NumberSequenceKeypoint.new(1,1)})
  ribbon.WidthScale=NumberSequence.new(1,0)
  ribbon.Lifetime=.17 ribbon.LightEmission=.78 ribbon.MinLength=.04 ribbon.FaceCamera=true
  ribbon.Parent=arm trail=ribbon
 end
 local age=0
 local gait=0
 local pace=0
 local lean=0
 local recoil=0
 local tension=0
 local lastYaw=0
 local yaw=0
 local oldFlash=false
 local lastPose=""
 local phase=0
 local function step(base:CFrame,dt:number,pose:string,progress:number,dir:number,flash:boolean,calm:boolean,rate:number,bearing:number?)
  if pose~=lastPose then phase=0 lastPose=pose end
  age+=dt phase+=dt
  local sin,cos=math.sin,math.cos
  local walk=pose=="walk"
  local quadruped=kind=="wolf"
  local fly=kind=="bird" or kind=="spirit"
  local wave=sin(age*(if quadruped then 3.5 else 2.45))
  local breath=wave*.7+sin(age*1.31)*.3
  local glance=(math.max(0,cos(age*1.13))^9)*sin(age*2.5)
  pace+=((if walk then 1 else 0)-pace)*(1-math.exp(-15*dt))
  gait+=dt*(if quadruped then 12 else 10.6)*math.clamp(rate,.6,1.7)
  local stride=sin(gait)*pace
  local rise=math.abs(sin(gait)) * pace
  local hit=if pose=="attack" or pose=="cast" then math.exp(-((progress-.39)^2)/.036) else 0
  local swingPhase=if pose=="attack" or pose=="cast" then sin(math.pi*math.clamp((progress-.15)/.8,0,1)) else 0
  if trail then trail.Enabled=not calm and dt<.08 and (hit>.29 or pose=="parry" and progress<.6) end
  tension+=((if pose=="windup" then 1 else 0)-tension)*(1-math.exp(-dt*(if hit>.25 then 28 else 12)))
  local wind=tension*(.92+.08*sin(age*11))
  recoil+=((if pose=="hurt" then 1 else 0)-recoil)*(1-math.exp(-dt*16))
  local guard=if pose=="parry" then sin(math.pi*progress) else 0
  local pain=if pose=="hurt" then sin(progress*math.pi) else 0
  local dodge=if pose=="dodge" then sin(progress*math.pi) else 0
  local sit=pose=="sit" or pose=="drink" or pose=="write" or pose=="fish"
  local down=if pose=="down" or pose=="sleep" then math.min(1,phase*4) else 0
  local cheer=pose=="victory" or pose=="wave" or pose=="dance"
  local target=bearing or dir*(if quadruped then 1.26 elseif kind=="human" then 1.31 else 1.19)
  local turn=math.atan2(sin(target-yaw),cos(target-yaw))
  yaw=if age==dt then target else yaw+turn*(1-math.exp(-dt*16))
  lean+=(math.clamp(lastYaw-yaw,-.21,.21)-lean)*(1-math.exp(-dt*9))
  lastYaw=yaw
  local lift=.11*rise+(if quadruped then .52 else .16)*hit-.105*wind-.13*dodge+(if fly then .78+.285*sin(age*3.8) else 0)
  if sit then lift-=1.28 end
  local root=base*A(0,yaw,0)*C(0,lift*scale,(.86*hit-.35*wind-.42*pain-1.08*dodge)*scale)
  root*=C(0,.57*scale*down,0)*A(-down*1.51,0,0)
  local pivot=piv.body
  local bodyBob=.061*breath+.058*rise-.19*wind-.17*dodge-.12*recoil
  local torso=root*C(pivot+V(.042*sin(age*1.75)+.082*stride,bodyBob,.04*wave)*scale)
   *A(.23*hit+.155*wind-.19*pain+.12*pace+.026*wave,(if kind=='human' then .24 else -.41)*hit+.32*wind+.19*stride+.052*sin(age*1.88),lean+.14*dodge+.049*stride+.021*wave)*C(-pivot)
  table.clear(parts) table.clear(frames)
  for name,set in groups do
   local cf=torso*C(piv[name])
   if name=="head" then
    cf*=A((if quadruped then .12 else .06)*wave+.22*wind+.135*glance-.075*rise+(if pose=="tired" or pose=="stunned" or pose=="sad" then .41 else 0)-.18*hit+.2*pain+(if pose=="talk" then .11*sin(age*12) else 0),-.05*dir+.15*sin(age*1.6)+.25*glance,.067*wave-.09*glance)
   elseif name=="cape" then cf*=A(.09*wave+.34*math.abs(stride)+.41*hit,0,.075*sin(age*2))
   elseif name=="tail" then cf*=A(.24*wave-.48*hit-.29*pace,.53*sin(age*4.2)+.15*stride,.11*wave)
   elseif name=="fx" then
    local active=not calm and (hit>.19 or guard>.14 or wind>0 or flash or fly)
    for i,o in set do
     local t=(age*1.27+i*.163)%1
     local radius=if hit>.19 or guard>.14 then 1.4 else .73
     local z=if hit>.19 or guard>.14 then 2.4 elseif quadruped then -1.8 else .2
     local y=if quadruped then 2.45 else 2
     o.p.Transparency=if active then .13+.85*t else 1
     table.insert(parts,o.p)
     table.insert(frames,root*C(radius*sin(i*9+t)*scale,(y+2*t)*scale,(z+cos(i*7)*radius)*scale)*A(t,.4,i+.3*t))
    end
    continue
   else
    local s=if string.sub(name,-2)=="-1" then -1 else 1
    if string.sub(name,1,3)=="leg" then
     local legLift=pace*math.max(0,-s*cos(gait))
     cf=root*C(piv[name]+V(0,.23*legLift,-.09*s*stride)*scale)
      *A(if sit then -1.34 else -(if hero then .56 else .39)*s*stride+.23*hit*s+.065*dodge*s,0,s*.085*wind)
    elseif string.sub(name,1,3)=="arm" then
     local swing=(if sculpt then .25 else .51)*s*stride-(if s==1 and not quadruped and not sculpt then (if kind=="human" then .46 else .18) else 0)
     if fly then cf*=A(.15*wave,.31*hit,s*(.64*sin(age*5.3)+.12*sin(age*10.6)+.45*wind-.43*hit))
     elseif quadruped then cf=root*C(piv[name]+V(0,.19*pace*math.max(0,s*cos(gait)),.065*s*stride)*scale)*A(.44*stride*s-.68*hit+.24*wind+.08*swingPhase,0,s*.044*wind)
     else
      local action=if pose=="tired" or pose=="stunned" then -.2 elseif cheer then 1.97+.37*sin(age*6) elseif pose=="forge" then .98+.95*sin(age*6) elseif sit then .63 else 0
      local brandish=if s==1 then (if kind=="knight" then .19+.18*(1+sin(age*2.1))+.74*swingPhase elseif hero then .13*wave+.31*swingPhase else .18*wave) else .1*sin(age*2.9)
      cf*=A(swing-action-brandish-(if s==1 then (if kind=='human' then .28 else .71)*hit+(if kind=='human' then .26 else 1.14)*wind else 1.24*guard+.36*hit)+.043*wave,-s*(.39*guard+.56*hit+.12*sin(age*1.93)),s*((if sculpt then .014 else .11)+.16*wind))
     end
    end
   end
   for _,o in set do
    if flash~=oldFlash then o.p.Color=if flash then o.color:Lerp(bone,.68) else o.color end
    table.insert(parts,o.p) table.insert(frames,cf*o.cf)
   end
  end
  oldFlash=flash
  if not model.Parent then model.Parent=parent end
  if parent==workspace then workspace:BulkMoveTo(parts,frames,Enum.BulkMoveMode.FireCFrameChanged)
  else for i,p in parts do p.CFrame=frames[i] end end
 end
 return {model=model,step=step}
end
return R