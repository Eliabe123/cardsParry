-- Mesma conta de soma_geral.py, dentro do Studio (modo Edit). VER = "" mostra so a soma; com um nome de pasta, mostra as linhas dela
local VER = ""
local function soma(s: string): number local a = 7 for i = 1, #s do a = (a * 31 + string.byte(s, i)) % 1000000007 end return a end
local linhas = {}
for _, n in { "ReplicatedFirst", "ReplicatedStorage", "ServerScriptService", "StarterPlayer" } do
	for _, o in game:GetService(n):GetDescendants() do
		if o:IsA("LuaSourceContainer") then
			local p, x = o.Name, o.Parent
			while x and x ~= game do p = x.Name .. "/" .. p x = x.Parent end
			linhas[#linhas + 1] = p .. " " .. soma(o.Source)
		end
	end
end
table.sort(linhas)
local v = {}
if VER ~= "" then for _, l in linhas do if l:find(VER, 1, true) then v[#v + 1] = l end end end
return table.concat(v, "\n") .. #linhas .. " scripts, soma geral " .. soma(table.concat(linhas, "\n"))
