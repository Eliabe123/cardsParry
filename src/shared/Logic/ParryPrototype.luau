--!strict
local shared = script.Parent.Parent
local balance = require(shared.Configs.BalanceConfig)
local judge = require(script.Parent.DefenseJudge)

local config = balance.ParryPrototype
local preset = balance.Defense.TimingPresets.Expedition
local windows: judge.Windows = {
	ParryWindowMs = preset.ParryWindowMs,
	DodgeWindowMs = preset.DodgeWindowMs,
	LateGraceMs = balance.Defense.LateGraceMs,
	TriesPerHit = preset.TriesPerHit,
}

type Rhythm = "Normal" | "Delayed" | "Feint"

local rhythmOrder: { Rhythm } = { "Normal", "Delayed", "Feint" }
local windupMs: { [Rhythm]: number } = {
	Normal = config.NormalWindupMs,
	Delayed = config.DelayedWindupMs,
	Feint = config.FeintWindupMs,
}

export type TrialHit = {
	startMs: number,
	rhythm: Rhythm,
	hit: judge.Hit,
	feintAtMs: number?,
	attempt: judge.Action?,
	result: judge.Result?,
	health: number,
	closed: boolean,
	parryAtMs: number?,
}

type Combo = {
	hit: TrialHit,
	results: { judge.Result },
	finished: boolean,
	counter: boolean,
}

local function emptyScore()
	return {
		judged = 0,
		parryAttempts = 0,
		dodgeAttempts = 0,
		parries = 0,
		dodges = 0,
		perfectDodges = 0,
		errors = 0,
	}
end

type Session = {
	deadlineMs: number,
	expired: boolean,
	combo: Combo,
	score: { [Rhythm]: typeof(emptyScore()) },
	counterAtMs: number?,
}

local function begin(
	startMs: number,
	rhythm: Rhythm?,
	health: number?,
	previousImpactMs: number?
): TrialHit
	local kind = rhythm or "Normal"
	local impactMs = startMs + math.max(windupMs[kind], balance.Defense.MinTelegraphMs)
	if previousImpactMs ~= nil then
		impactMs = math.max(impactMs, previousImpactMs + balance.Defense.MinHitSpacingMs)
	end
	return {
		startMs = startMs,
		rhythm = kind,
		hit = { ImpactMs = impactMs, Telegraph = "Standard" },
		feintAtMs = if kind == "Feint" then startMs + config.FeintAtMs else nil,
		health = health or config.MaxHealth,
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

local function beginCombo(startMs: number): Combo
	return {
		hit = begin(startMs, rhythmOrder[1]),
		results = {},
		finished = false,
		counter = false,
	}
end

-- Retorna true só quando começa o preparo de um novo golpe.
local function advanceCombo(combo: Combo, nowMs: number): boolean
	if combo.finished then
		return false
	end
	local trial = combo.hit
	advance(trial, nowMs)
	local result = trial.result
	if not result or not canStartNext(trial, nowMs) then
		return false
	end
	table.insert(combo.results, result)
	local nextRhythm = rhythmOrder[#combo.results + 1]
	if nextRhythm then
		combo.hit = begin(nowMs, nextRhythm, trial.health, trial.hit.ImpactMs)
		return true
	end
	combo.finished = true
	combo.counter = judge.earnsCounter(combo.results)
	return false
end

local function beginSession(nowMs: number): Session
	local score = {}
	for _, rhythm in rhythmOrder do
		score[rhythm] = emptyScore()
	end
	return {
		deadlineMs = nowMs + config.SessionDurationMs,
		expired = false,
		combo = beginCombo(nowMs),
		score = score,
	}
end

local function expire(session: Session, nowMs: number): boolean
	if nowMs >= session.deadlineMs then
		session.expired = true
	end
	return session.expired
end

local function closeAndScore(session: Session, nowMs: number)
	local trial = session.combo.hit
	if trial.closed or not advance(trial, nowMs) then
		return
	end
	local score = session.score[trial.rhythm]
	score.judged += 1
	if trial.attempt == "Parry" then
		score.parryAttempts += 1
	elseif trial.attempt == "Dodge" then
		score.dodgeAttempts += 1
	end
	if trial.result == "Parry" then
		score.parries += 1
	elseif trial.result == "Hit" then
		score.errors += 1
	elseif trial.result == "Dodge" or trial.result == "PerfectDodge" then
		score.dodges += 1
		if trial.result == "PerfectDodge" then
			score.perfectDodges += 1
		end
	end
end

local function advanceSession(session: Session, nowMs: number): boolean
	if expire(session, nowMs) then
		return false
	end
	closeAndScore(session, nowMs)
	local combo = session.combo
	if advanceCombo(combo, nowMs) then
		return true
	end
	if not combo.finished then
		return false
	end
	if combo.counter then
		local counterAtMs = session.counterAtMs or nowMs
		session.counterAtMs = counterAtMs
		if nowMs < counterAtMs + config.CounterMotionMs then
			return false
		end
	end
	session.combo = beginCombo(nowMs)
	session.counterAtMs = nil
	return true
end

local function pressSession(session: Session, nowMs: number, action: judge.Action)
	if expire(session, nowMs) then
		return
	end
	closeAndScore(session, nowMs)
	press(session.combo.hit, nowMs, action)
end

return table.freeze({
	begin = begin,
	beginCombo = beginCombo,
	advanceCombo = advanceCombo,
	advance = advance,
	inHitstop = inHitstop,
	canStartNext = canStartNext,
	press = press,
	rhythms = table.freeze(rhythmOrder),
	beginSession = beginSession,
	advanceSession = advanceSession,
	pressSession = pressSession,
})
