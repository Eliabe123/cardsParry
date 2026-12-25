--!strict
-- Códigos de brinde: só Selos e visuais, 1 vez por conta. A lista mora só aqui, no servidor: o cliente manda o texto e recebe sim ou não.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Core = script.Parent.Parent.Core
local Router = require(Core.NetworkRouter)
local Data = require(Core.DataService)
local Registry = require(Core.Registry)
local Flags = require(RS.Shared.Configs.Flags)
local S = {}

export type Code = { seals: number?, cosmetic: string?, ends: number? } -- ends = última hora em que vale (os.time), nil = sem prazo
-- O dono acrescenta aqui (nome em MAIÚSCULAS, sem espaço nem traço). Nunca apagar um código usado: trocar o prazo. Ver OPERACAO.md.
S.Codes = {
	-- teste fechado: quem usa fica marcado na conta, e dá para saber quantos vieram dele (evento "Codigo" nas métricas)
	FAISCA50 = { seals = 5, cosmetic = "pioneiro", ends = os.time({ year = 2027, month = 3, day = 31, hour = 23, min = 59, sec = 59 }) },
} :: { [string]: Code }

local TRIES, WINDOW = 8, 300 -- palpites errados antes de esperar 5 minutos
local wrong: { [Player]: { n: number, at: number } } = {}

function S.clean(raw: string): string return (raw:upper():gsub("[^%w]", "")) end
-- devolve ok, motivo ("none" não existe, "used" já usou, "late" passou do prazo, "off" desligado) e o prêmio
function S.redeem(pl: Player, raw: string): (boolean, string?, Code?)
	local acc, slot = Data.account(pl), Data.slot(pl)
	if not Flags.isOn("Codes") then return false, "off" end
	if not acc or not slot then return false, "none" end
	local w = wrong[pl]
	if w and os.clock() - w.at > WINDOW then wrong[pl] = nil w = nil end
	if w and w.n >= TRIES then return false, "none" end
	local id = S.clean(raw)
	local code = S.Codes[id]
	if not code then
		wrong[pl] = { n = (if w then w.n else 0) + 1, at = if w then w.at else os.clock() }
		return false, "none"
	end
	if acc.redeemed[id] then return false, "used" end
	if code.ends and os.time() > code.ends then return false, "late" end
	acc.redeemed[id] = true -- a marca e o prêmio vão na mesma gravação
	if code.seals then slot.seals += code.seals end
	if code.cosmetic then Data.giveCosmetic(pl, code.cosmetic) end
	Data.save(pl, false) Data.push(pl)
	if Registry.MetricsService then Registry.MetricsService.note(pl, "Codigo", 1, id) end
	return true, nil, code
end

function S.init() for _, n in { "RedeemCode", "CodeResult" } do Router.declare(n) end end
function S.start()
	Router.register("RedeemCode", { limit = { MaxRequests = 2, WindowSeconds = 2 },
		validate = function(_, d) return type(d) == "table" and type(d.code) == "string" and #d.code <= 40 end,
		handler = function(pl, d)
			local ok, why, code = S.redeem(pl, d.code)
			Router.send("CodeResult", pl, { ok = ok, why = why, seals = code and code.seals, cosmetic = code and code.cosmetic })
		end })
	Players.PlayerRemoving:Connect(function(pl) wrong[pl] = nil end)
end
return S
