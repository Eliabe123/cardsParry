--!strict
local shared = game:GetService("ReplicatedStorage").Shared
local balance = require(shared.Configs.BalanceConfig)
local judge = require(shared.Logic.DefenseJudge)

local config = balance.ParryPrototype
local preset = balance.Defense.TimingPresets.Expedition
local windows: judge.Windows = {
	ParryWindowMs = preset.ParryWindowMs,
	DodgeWindowMs = preset.DodgeWindowMs,
	LateGraceMs = balance.Defense.LateGraceMs,
	TriesPerHit = preset.TriesPerHit,
}

type TrialHit = {
	startMs: number,
	hit: judge.Hit,
	attempt: judge.Action?,
	result: judge.Result?,
	health: number,
	closed: boolean,
	parryAtMs: number?,
}

local function begin(startMs: number): TrialHit
	return {
		startMs = startMs,
		hit = { ImpactMs = startMs + config.NormalWindupMs, Telegraph = "Standard" },
		health = config.MaxHealth,
		closed = false,
	}
end

local function advance(trial: TrialHit, nowMs: number): boolean
	if trial.closed then
		return true
	end
	if nowMs <= trial.hit.ImpactMs + windows.LateGraceMs then
		return false
	end
	local result = trial.result or "Hit"
	trial.result = result
	local damage = judge.damageTaken(
		result,
		trial.attempt,
		config.HitDamage,
		balance.Combat.FailedDodgeDamageMultiplier
	)
	trial.health = math.max(0, trial.health - damage)
	trial.closed = true
	return true
end

local function inHitstop(trial: TrialHit, nowMs: number): boolean
	local parryAtMs = trial.parryAtMs
	return parryAtMs ~= nil and nowMs < parryAtMs + config.HitstopMs
end

local function canStartNext(trial: TrialHit, nowMs: number): boolean
	return trial.closed and not inHitstop(trial, nowMs)
end

local function press(trial: TrialHit, nowMs: number, action: judge.Action)
	if advance(trial, nowMs) or trial.attempt then
		return
	end
	trial.attempt = action
	local result = judge.judgePress(trial.hit, { AtMs = nowMs, Action = action }, windows, true)
	if result ~= "TooEarly" then
		trial.result = result
	end
	if result == "Parry" then
		trial.parryAtMs = nowMs
	end
end

return table.freeze({
	begin = begin,
	advance = advance,
	inHitstop = inHitstop,
	canStartNext = canStartNext,
	press = press,
})
