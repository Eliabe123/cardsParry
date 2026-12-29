--!strict
-- Professor da primeira luta: um balão com seta em cima do botão certo, uma frase por vez, e a moldura que fecha em volta do
-- botão de defesa e chega nele exatamente na hora do golpe. O 1º inimigo ensina a Esquiva; o 2º, Parry, AP, técnica, Break e captura.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Input = require(Lib.Input)
local Sfx = require(Lib.Sfx)
local Net = require(RS.Shared.NetClient)
local Text = require(RS.Shared.Configs.Text)
local El = require(RS.Shared.Logic.Elements)
local Combat = require(script.Parent.CombatController)
local T = UI.T
local M = {}
local function L(pt: string, en: string): string return if Text.lang == "en" then en else pt end
local W, H = 270, 56
local APPROACH = 900 -- ms: a moldura começa a fechar

function M.start()
	local gui: ScreenGui? = nil
	local loop: RBXScriptConnection? = nil
	local function stop()
		if loop then loop:Disconnect() loop = nil end
		if gui then gui:Destroy() gui = nil end
	end
	local function run()
		stop()
		local g = UI.gui("Coach", 14)
		gui = g
		UI.scaleToFit(g, 820, 400)
		local box = UI.frame(g, { Size = UDim2.fromOffset(W, H), Visible = false, BackgroundColor3 = T.panel, ZIndex = 20 })
		UI.tint(box, T.accent)
		local pop = Instance.new("UIScale")
		pop.Parent = box
		UI.stroke(box,T.accent,1)
  local txt = UI.label(box, "", { Size = UDim2.new(1, -20, 1, -8), Position = UDim2.fromOffset(10, 4), TextSize = 15, Font = T.fontBold, TextColor3 = T.text, TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center, ZIndex = 21 })
		-- seta em degraus, apontando para baixo
		local arrow = UI.frame(g, { Size = UDim2.fromOffset(28, 16), BackgroundTransparency = 1, Visible = false, ZIndex = 20 })
		local tip = UI.frame(g, { Size = UDim2.fromOffset(16, 28), BackgroundTransparency = 1, Visible = false, ZIndex = 20 }) -- a mesma seta, deitada
		for i = 0, 3 do UI.frame(tip, { Size = UDim2.fromOffset(4, 28 - i * 8), Position = UDim2.fromOffset(i * 4, i * 4), BackgroundColor3 = T.accent, ZIndex = 20 }) end
		for i = 0, 3 do UI.frame(arrow, { Size = UDim2.fromOffset(28 - i * 8, 4), Position = UDim2.fromOffset(i * 4, i * 4), BackgroundColor3 = T.accent, ZIndex = 20 }) end
		-- moldura do tempo
		local ring = UI.frame(g, { BackgroundTransparency = 1, Visible = false, ZIndex = 18 })
		local rs = UI.new("UIStroke", ring, { Thickness = 5, Color = Color3.new(1, 1, 1), LineJoinMode = Enum.LineJoinMode.Miter }) :: UIStroke
		local sc = g:FindFirstChildOfClass("UIScale") :: UIScale
		local zero = UI.frame(g, { Size = UDim2.fromOffset(1, 1), BackgroundTransparency = 1 }) -- o canto da nossa tela (a barra do Roblox desloca as posições)
		local parries, dodges, lastText = 0, 0, ""
		local seenAt = nil :: Vector2?
		local usedTech = false
		loop = RunService.RenderStepped:Connect(function()
			local p = Combat.peek()
			local e = p.els
			local target: GuiObject? = nil
			local text = ""
			ring.Visible = false
			if p.active and p.state and e and e.root and e.root.Parent then
				local s = p.state
				if p.mode == "player" and not s.you.mainDone and not s.you.downed then
					local en = s.enemy
					local first = s.wave == 1
					-- o Break é a hora de capturar; se ele demorar, com metade da vida já serve
					-- na primeira aula quem diz se o Selo já abriu é o servidor
					local weak = if s.teach then s.sealOk == true else not first and (en.broken or en.hp < en.maxHp * 0.45)
					if p.menu == "cards" then
						target = e.sub
						text = L("Escolha uma técnica. Ela gasta AP.", "Pick a technique. It spends AP.")
						for _, t in s.you.techs do if t.power > 0 and El.multiplier(t.element, en.element) > 1 then text = L("▲ FORTE: fere mais e gasta mais Postura. Escolha uma técnica!", "▲ STRONG: hurts more and wears more Posture. Pick a technique!") break end end
					elseif p.menu == "main" and s.teach and s.wave == 2 and s.you.overdrive >= s.you.overdriveMax and e.b_overdrive.Visible then
						-- a barra cheia vem primeiro: é o grande momento da aula
						target = e.b_overdrive
						text = L("A barra encheu. Toque no SUPREMO!", "The bar is full. Tap ULTIMATE!")
					elseif p.menu == "main" and weak and s.you.seals > 0 then
						target = e.b_seal
						text = if en.broken then L("QUEBROU! Ele perde a vez. Use um Selo: a primeira captura nunca falha.", "BROKEN! It loses its turn. Use a Seal: the first capture never fails.")
							else L("Ele está fraco! Use um Selo: a primeira captura nunca falha.", "It's weak! Use a Seal: the first capture never fails.")
					elseif p.menu == "main" and not first and e.b_cards.Visible and (parries > 0 or s.teach) and not usedTech and s.you.ap >= 2 then
						target = e.b_cards
						text = if parries > 0 then L("O Parry deu AP. Gaste numa técnica da sua carta.", "Parry gave you AP. Spend it on a card technique.") else L("Você juntou AP. Gaste numa técnica da sua carta.", "You saved up AP. Spend it on a card technique.")
					elseif p.menu == "main" then
						target = e.b_attack
						text = if first then (if dodges > 0 then L("Boa! Agora é sua vez: ataque.", "Nice! Now it's your turn: attack.") else L("Ataque Nácar.", "Attack! It loses health."))
							elseif parries > 0 then L("Ataque! Cada golpe também gasta a Postura dele.", "Attack! Every hit also wears down its Posture.")
							else L("Este aguenta mais. Ataque!", "This one is tougher. Attack!")
					end
				elseif p.mode == "qte" then
					usedTech = true
					target = e.qteBtn
					text = L("Aperte quando o risco branco entrar no verde!", "Press when the white line enters the green!")
				elseif p.mode == "defense" and p.defense then
					local d = p.defense
					local dodge = s.wave == 1 -- a primeira lição é a Esquiva: janela maior, sem risco
					local ms = (os.clock() - d.start) * 1000
					local good, miss = false, false
					local nxt: any = nil
					for i, h in d.hits do
						local r = d.resolved[i]
						if r == "Parry" or dodge and (r == "Dodge" or r == "PerfectDodge") then good = true elseif r and r ~= "Dodge" and r ~= "PerfectDodge" then miss = true end
						if not nxt and not r and ms < h.ImpactMs + 60 then nxt = h end
					end
					local btn = if dodge then e.dodgeBtn else e.parryBtn
					target = btn
					local key = if Input.isTouch() then "" else " (" .. Input.keyLabel(if dodge then "Dodge" else "Parry") .. ")"
					if good then
						text = if dodge then L("Isso! Nem encostou em você.", "Yes! It never touched you.") else L("PARRY! Você ganha 1 AP e contra-ataca.", "PARRY! You gain 1 AP and strike back.")
						if d.coached ~= true then d.coached = true if dodge then dodges += 1 else parries += 1 end end
					elseif miss then text = L("Quase! Espere a moldura fechar.", "Close! Wait for the frame to shut.")
					elseif dodge then text = L("Esquive quando a moldura fechar" .. key, "It's attacking! When the frame shuts: DODGE" .. key)
					elseif parries == 0 then text = L("Agora o PARRY" .. key .. ": é mais apertado, mas vale AP e um contra-ataque.", "Now PARRY" .. key .. ": tighter timing, but it gives AP and a counter.")
					else text = L("Quando a moldura fechar: PARRY" .. key, "When the frame shuts: PARRY" .. key) end
					if nxt then
						local left = nxt.ImpactMs - ms
						if left < APPROACH then
							local k = math.clamp(left / APPROACH, 0, 1)
							local b = btn
							local o = (b.AbsolutePosition - zero.AbsolutePosition) / sc.Scale
							local z = b.AbsoluteSize / sc.Scale
							local m = 90 * k
							ring.Position = UDim2.fromOffset(o.X - m, o.Y - m)
							ring.Size = UDim2.fromOffset(z.X + m * 2, z.Y + m * 2)
							rs.Color = if left < (if dodge then d.windows.DodgeWindowMs else d.windows.ParryWindowMs) then (if dodge then T.dodge else T.good) else Color3.new(1, 1, 1)
							rs.Transparency = k * 0.5
							ring.Visible = true
						end
					end
				end
			end
			local was = box.Visible
			-- botão recém-criado ainda não tem lugar na tela: sem esperar um quadro parado, o balão piscava no canto
			if target and not was then
				local here = target.AbsolutePosition + e.b_attack.AbsolutePosition
				if here ~= seenAt or target.AbsoluteSize.X < 2 then seenAt = here target = nil end
			end
			if was and not target then UI.leave(box, 8, 0.15) end
			box.Visible = target ~= nil
			arrow.Visible = false
			tip.Visible = false
			if target then
				if not was or text ~= lastText then
					pop.Scale = 0.86
					UI.tween(pop, 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
				end
				if text ~= lastText then
					lastText = text
					txt.Text = text
					Sfx.play("talk", 0.1, 1.2, 1.2)
				end
				local view = workspace.CurrentCamera.ViewportSize / sc.Scale
				local o, z = (target.AbsolutePosition - zero.AbsolutePosition) / sc.Scale, target.AbsoluteSize / sc.Scale
				-- o balão nunca tapa os botões, a barra do tempo nem o inimigo: fica à esquerda deles, e a seta vai no botão
				local swing = math.sin(os.clock() * 5) * 3
				local left = (e.b_attack.AbsolutePosition.X - zero.AbsolutePosition.X) / sc.Scale
				local bottom = view.Y - 4
				local wide = left - W - 26 > 262
				-- com a fileira de cima vazia (começo da aula), o balão senta em cima do próprio botão que ele manda apertar
				local above = not wide and p.mode == "player" and p.menu == "main" and (target == e.b_cards or target == e.b_attack) and not (e.b_flask.Visible or e.b_seal.Visible or e.b_overdrive.Visible)
				-- na tela estreita ele fica no alto à esquerda, em cima do painel de Estilo: ali não tapa o Treinador
				-- e nunca passa por cima da vida do inimigo: em tela quase quadrada ele fica mais fino e mais alto
				local free = (e.top.AbsolutePosition.X - zero.AbsolutePosition.X) / sc.Scale - 16
				local w = if wide then W else math.clamp(free, 150, 224)
				local h = if wide then H elseif w < 200 then 84 else 62
				local top = if wide then math.min(o.Y + z.Y / 2 - h / 2, bottom - h) else e.tlY or 6
				box.Size = UDim2.fromOffset(w, h)
				txt.TextSize = if wide then 15 else 14
				-- botão da fileira de baixo: a seta taparia o botão de cima, então quem aponta é uma moldura dourada. O Selo ganha as duas
				local low = p.mode == "player" and p.menu == "main" and (target == e.b_cards or target == e.b_attack)
				if low or target == e.b_seal or target == e.b_overdrive then
					ring.Position, ring.Size = UDim2.fromOffset(o.X, o.Y), UDim2.fromOffset(z.X, z.Y)
					rs.Color, rs.Transparency = T.accent, 0.2 + swing / 20
					ring.Visible = true
				end
				if above then
					-- frase curta, balão baixo: assim ele não encosta no pé do inimigo
					local tall = TextService:GetTextSize(text, txt.TextSize, txt.Font, Vector2.new(W - 20, 1000)).Y + 20
					box.Size = UDim2.fromOffset(W, tall)
					box.Position = UDim2.fromOffset(math.min(o.X - 4, view.X - W - 8), o.Y - tall - 20)
					arrow.Position = UDim2.fromOffset(o.X + z.X / 2 - 14, o.Y - 20 + swing)
					arrow.Visible = true
				elseif wide and o.X - left < 6 then
					box.Position = UDim2.fromOffset(left - w - 26 + swing, top)
					tip.Position = UDim2.fromOffset(left - 24 + swing, top + h / 2 - 14)
					tip.Visible = true
				else
					box.Position = UDim2.fromOffset(if wide then left - w - 26 else 8, top)
					arrow.Position = UDim2.fromOffset(o.X + z.X / 2 - 14, o.Y - 20 + swing)
					arrow.Visible = not low
				end
			end
		end)
	end
	Net.on("CombatStarted", function(info) if info.lesson then run() else stop() end end)
	Net.on("CombatEnded", stop)
end
return M
