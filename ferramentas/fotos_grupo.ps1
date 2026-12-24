# Fotografa só as janelas de teste abertas agora ("Place1", processos do Studio com -playTestSessionGuid). Uso: fotos_grupo.ps1 <pasta> <prefixo>
param([string]$pasta, [string]$prefixo)
Add-Type -ReferencedAssemblies System.Drawing @"
using System; using System.Drawing; using System.Runtime.InteropServices;
public static class Jan2 {
 [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr dc, uint f);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out R r);
 [StructLayout(LayoutKind.Sequential)] public struct R { public int L,T,Ri,B; }
 public static string Foto(IntPtr h, string arq) { R r; GetWindowRect(h, out r); int w=r.Ri-r.L, a=r.B-r.T; if (w<50||a<50) return "pequena"; using (var b=new Bitmap(w,a)) { using (var g=Graphics.FromImage(b)) { var dc=g.GetHdc(); PrintWindow(h, dc, 2); g.ReleaseHdc(dc);} b.Save(arq, System.Drawing.Imaging.ImageFormat.Png);} return arq+" "+w+"x"+a; }
}
"@
$n = 0
Get-CimInstance Win32_Process -Filter "Name='RobloxStudioBeta.exe'" | Where-Object { $_.CommandLine -match '-instanceId StudioPlayer_\d+ -playTestSessionGuid' } | Sort-Object CreationDate | ForEach-Object {
	$n++; $p = Get-Process -Id $_.ProcessId; [Jan2]::Foto($p.MainWindowHandle, (Join-Path $pasta ($prefixo + $n + ".png")))
}
