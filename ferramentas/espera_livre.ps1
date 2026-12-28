# Espera o dono parar de jogar antes de abrir o Studio. So olha: nao fecha, nao mexe em janela nenhuma.
# uso: powershell -File espera_livre.ps1 [minutos seguidos sem jogo, padrao 3]
param([int]$Minutos = 3)
Add-Type -Name W -Namespace U -MemberDefinition '[DllImport("user32.dll")] public static extern System.IntPtr GetForegroundWindow(); [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(System.IntPtr h, out uint p);'
$jogos = 'cs2', 'FC26', 'FortniteClient-Win64-Shipping'
$livre = 0
while ($livre -lt $Minutos) {
	Start-Sleep -Seconds 60
	$p = 0
	[void][U.W]::GetWindowThreadProcessId([U.W]::GetForegroundWindow(), [ref]$p)
	$frente = (Get-Process -Id $p -ErrorAction SilentlyContinue).ProcessName
	$aberto = @(Get-Process $jogos -ErrorAction SilentlyContinue).Count
	if ($aberto -eq 0 -and $frente -ne 'RobloxPlayerBeta') { $livre++ } else { $livre = 0 }
}
"livre as {0}; na frente: {1}; memoria livre: {2} MB" -f (Get-Date -Format 'HH:mm'), $frente, [int]((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory/1KB)
