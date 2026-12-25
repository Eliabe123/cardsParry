--!nocheck
-- Revisao R2: a roda da fogueira vista por quem descansa. Projeta cada pessoa e criatura na tela e confere:
-- todos inteiros dentro do pedaco livre, ninguem gigante, ninguem tapando ninguem. Com o Menu ao lado e fechado, de 1 a 8 pessoas.
-- uso: lune run R2_roda [arquivo .json para o desenho]
local X = require("./telas")
local rb = require("@lune/roblox")
local V3, V2 = rb.Vector3, rb.Vector2
local ok, bad = 0, 0
local function is(c, m, info) if c then ok += 1 else bad += 1 print("  FALHOU: " .. m .. (info ~= nil and ("  |  " .. tostring(info)) or "")) end end
local out = {}
local SP = { "brasinha", "bolha", "brasinha", "bolha", "brasinha", "bolha", "brasinha", "bolha" }
local function run(s) X.W.run(function() return false end, s) end
for _, view in { { 844, 390 }, { 1920, 1080 }, { 1180, 820 }, { 1024, 768 }, { 667, 375 } } do
	for _, n in { 1, 2, 4, 8 } do
		local ps = {} for i = 1, n do ps[i] = { level = 3, deck = { SP[i] }, past = "cacador" } end
		local d = X.new({ noIntro = true, w = view[1], h = view[2], real = { "Controllers/HD2D" }, players = ps })
		for _, p in d.all do
			if not p.GetAttributeChangedSignal then function p:GetAttributeChangedSignal(a) p.sigs[a] = p.sigs[a] or X.K.signal() return p.sigs[a] end end
			p.DisplayName = p.Name or "p"
			local r = d.root(p) r.AssemblyLinearVelocity = V3.zero
			rawset(p.Character, "DescendantAdded", X.K.signal())
		end
		rawset(d.ws, "Raycast", function(_, from) return { Position = V3.new(from.X, 0.5, from.Z) } end)
		local cam = d.cam
		cam.CameraType = X.K.Enum.CameraType.Custom
		local Cam = d.req(d.top.Controllers.WorldCamera)
		local HD, Camp, Hub = d.req(d.top.Controllers.HD2D), d.req(d.top.Controllers.CampCircle), d.req(d.top.Controllers.HubController)
		local Net, sent = d.req(d.RS.Shared.NetClient), 0
		local fire = Net.fire
		Net.fire = function(n, ...) if n == "HubClosed" then sent += 1 end return fire(n, ...) end
		X.K.spawn(HD.start) X.K.spawn(Camp.start) run(1)
		X.flags.set("Creatures", false) for _, c in d.mods.WorldSpawns.creatures() do c.part:SetAttribute("Engaged", true) c.part.Parent = nil end
		local lp = d.lp
		for id, f in d.WorldCfg.Fires do
			for i, p in d.all do
				d.mods.WorldSpawns.calm(p, 60) -- a fogueira da mata fica no meio das criaturas: 1 vez em 900 alguém era puxado antes de sentar
				local r = d.root(p) d.go(p, f.pos + V3.new(i % 3 * 3 - 3, 3, 9)) -- todos do lado de ca
				local g = HD.rig(p == d.all[1] and d.lp or p) if g then g.humanoid.MoveDirection = V3.zero end
				p:SetAttribute("Front", SP[i])
			end
			run(0.3)
			local home = Cam.home(d.root(lp)) cam.CameraType = X.K.Enum.CameraType.Custom cam.CFrame = home run(0.5)
			lp:SetAttribute("Resting", id) Hub.toggle(true)
			for _, p in d.all do p:SetAttribute("Resting", id) end
			run(8) if #X.K.errors > 0 then print(X.K.errors[1].err, X.K.errors[1].tb) require("@lune/process").exit(1) end
			for _, open in { true, false } do
				if not open then Hub.toggle(false) run(4) end
				local free = Cam.free or { 0, 0, 1, 1 }
				local tag = ("%dx%d %s %d pessoas menu %s"):format(view[1], view[2], id, n, tostring(open))
				if open then
					local gui = d.pg:FindFirstChild("Hub") local k = gui:FindFirstChildOfClass("UIScale").Scale
					for _, w in gui:GetChildren() do if w.ClassName == "Frame" and w.Visible and w.Size.X.Offset == 614 then
						local x0, y0 = w.Position.X.Offset * k / view[1], w.Position.Y.Offset * k / view[2]
						local x1, y1 = x0 + 614 * k / view[1], y0 + 330 * k / view[2]
						is(x0 >= -0.02 and y0 >= -0.02 and x1 <= 1.02 and y1 <= 1.02, tag .. ": janela dentro da tela", ("%.2f %.2f %.2f %.2f"):format(x0, y0, x1, y1))
						if Cam.free then is(x0 >= free[3] - 0.01 or y0 >= free[4] - 0.01, tag .. ": janela fora da parte livre") end
						if id == "village" then print(("  janela %.2f a %.2f, %.2f a %.2f; livre %s"):format(x0, x1, y0, y1, Cam.free and table.concat(Cam.free, " ") or "tudo")) end
					end end
				end
				is(Cam.camping(), tag .. ": camera na roda")
				local tan = math.tan(math.rad(Cam.FOV / 2)) local asp = view[1] / view[2]
				local boxes = {}
				for _, p in d.ws:FindFirstChild("CampCircle"):GetChildren() do
					local q = cam.CFrame:PointToObjectSpace(p.Position)
					local size = 6.2 local kind = "gente"
					if p.Position.Y < 2.6 then kind = "bicho" size = 4 end
					local cy = kind == "gente" and 0 or size * 0.5 - 1.6
					local up = cam.CFrame:VectorToObjectSpace(V3.new(0, 1, 0))
					local function px(x, y) return (x / -q.Z / (tan * asp) + 1) / 2, (1 - y / -q.Z / tan) / 2 end
					local w = kind == "gente" and 1.7 or 1.6
					local x0, y0 = px(q.X - w, q.Y + cy + size / 2) local x1, y1 = px(q.X + w, q.Y + cy - size / 2)
					table.insert(boxes, { kind = kind, x0 = x0, y0 = y0, x1 = x1, y1 = y1, z = -q.Z })
				end
				is(#boxes == n * 2, tag .. ": todos sentados", #boxes)
				local small, big = math.huge, 0
				for i, b in boxes do
					is(b.x0 >= free[1] - 0.005 and b.x1 <= free[3] + 0.005 and b.y0 >= free[2] - 0.005 and b.y1 <= free[4] + 0.005, tag .. ": inteiro na parte livre", ("%s %.2f..%.2f, %.2f..%.2f"):format(b.kind, b.x0, b.x1, b.y0, b.y1))
					local h = (b.y1 - b.y0) * view[2]
					if b.kind == "gente" then small = math.min(small, h) big = math.max(big, h) end
					for j, c in boxes do if j > i then
						local ix, iy = math.min(b.x1, c.x1) - math.max(b.x0, c.x0), math.min(b.y1, c.y1) - math.max(b.y0, c.y0)
						if ix > 0 and iy > 0 then
							local back = b.z > c.z and b or c
							local part = ix * iy / ((back.x1 - back.x0) * (back.y1 - back.y0))
							is(part < 0.4, tag .. ": ninguem tapado", ("%s atras de %s, %.0f%%"):format(back.kind, (back == b and c or b).kind, part * 100))
						end
					end end
				end
				is(big / view[2] < 0.42 and big / small < 1.5, tag .. ": ninguem gigante", ("%.0f a %.0f px"):format(small, big))
				if id == "village" then print(("  %s: gente de %.0f a %.0f px"):format(tag, small, big)) end
				table.insert(out, { tag = tag, w = view[1], h = view[2], boxes = boxes, free = free })
			end
			-- fechar o menu nao levanta; andar levanta e devolve a camera
			is(lp:GetAttribute("Resting") == id, "fechou o menu e continua sentado")
			is(sent == 0, "fechar o menu nao manda levantar")
			local hum = HD.rig(d.lp).humanoid
			hum.MoveDirection = V3.new(1, 0, 0) run(0.6)
			is(sent > 0, "andar pede para levantar") sent = 0
			for _, p in d.all do p:SetAttribute("Resting", nil) end run(2) hum.MoveDirection = V3.zero
			is(cam.CameraType == X.K.Enum.CameraType.Custom and not Cam.filming(), "levantou: a camera volta para a pessoa")
		end
		is(#X.K.errors == 0, "sem erros", X.K.errors[1] and X.K.errors[1].err)
	end
end
print(("R2_roda: %d conferidos, %d falhas"):format(ok, bad))
local file = require("@lune/process").args[1]
if file then require("@lune/fs").writeFile(file, require("@lune/serde").encode("json", out)) end
if bad > 0 then require("@lune/process").exit(1) end
