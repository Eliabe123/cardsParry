--!strict
local shared = game:GetService("ReplicatedStorage").Shared
local prototype = require(shared.Logic.ParryPrototype)

export type TrialHit = prototype.TrialHit

return prototype
