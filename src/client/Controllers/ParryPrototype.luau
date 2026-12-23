--!strict
local shared = game:GetService("ReplicatedStorage").Shared
local balance = require(shared.Configs.BalanceConfig)
local judge = require(shared.Logic.DefenseJudge)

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
}

local function begin(startMs: number): TrialHit
	return {
		startMs = startMs,
		hit = { ImpactMs = startMs + balance.ParryPrototype.NormalWindupMs, Telegraph = "Standard" },
	}
end

local function advance(trial: TrialHit, nowMs: number): boolean
	if nowMs <= trial.hit.ImpactMs + windows.LateGraceMs then
		return false
	end
	trial.result = trial.result or "Hit"
	return true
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
end

return table.freeze({ begin = begin, advance = advance, press = press })
