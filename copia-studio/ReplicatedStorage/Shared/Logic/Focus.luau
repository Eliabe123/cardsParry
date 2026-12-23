--!strict
-- #09 Árvore de Focus. O Sync de nascença define quantos pontos e quais galhos abrem. Lógica pura.
local F = {}
-- Cada galho tem 2 especializações que se excluem. Raiz custa 2; Ramos A e B custam 3; Ápice custa 3 e pede A ou B.
F.Branches = {
	root = { cost = 2, minSync = 50, requires = nil, picks = {
		a = { name = { pt = "Pele Dura", en = "Tough Skin" }, hp = 0.08 },
		b = { name = { pt = "Garra Afiada", en = "Sharp Claw" }, atk = 0.06 } } },
	A = { cost = 3, minSync = 70, requires = "root", picks = {
		a = { name = { pt = "Fôlego Longo", en = "Long Breath" }, hp = 0.12 },
		b = { name = { pt = "Golpe Forte", en = "Heavy Strike" }, atk = 0.10 } } },
	B = { cost = 3, minSync = 85, requires = "root", picks = {
		a = { name = { pt = "Coração Firme", en = "Steady Heart" }, hp = 0.10, atk = 0.04 },
		b = { name = { pt = "Instinto", en = "Instinct" }, atk = 0.14 } } },
	apex = { cost = 3, minSync = 95, requires = "AorB", picks = {
		a = { name = { pt = "Ápice da Muralha", en = "Apex of the Wall" }, hp = 0.20 },
		b = { name = { pt = "Ápice da Fúria", en = "Apex of Fury" }, atk = 0.22 } } },
}
F.Order = { "root", "A", "B", "apex" }
function F.points(sync: number): number return 3 + math.floor((math.clamp(sync, 50, 100) - 50) / 7) end

-- focus: { [branch]: "a" | "b" }. Devolve ok, motivo.
function F.validate(focus: any, sync: number): (boolean, string?)
	if type(focus) ~= "table" then return false, "format" end
	local spent = 0
	for br, pick in focus do
		local def = F.Branches[br]
		if not def or (pick ~= "a" and pick ~= "b") then return false, "unknown" end
		if sync < def.minSync then return false, "sync" end
		spent += def.cost
		if def.requires == "root" and not focus.root then return false, "needs_root" end
		if def.requires == "AorB" and not (focus.A or focus.B) then return false, "needs_branch" end
	end
	if spent > F.points(sync) then return false, "points" end
	return true, nil
end
function F.spent(focus: any): number
	local n = 0
	for br in focus do n += F.Branches[br].cost end
	return n
end
function F.bonus(focus: any?): (number, number) -- atk, hp
	local atk, hp = 0, 0
	if type(focus) ~= "table" then return 0, 0 end
	for br, pick in focus do
		local d = F.Branches[br] and F.Branches[br].picks[pick]
		if d then atk += d.atk or 0 hp += d.hp or 0 end
	end
	return atk, hp
end
return F
