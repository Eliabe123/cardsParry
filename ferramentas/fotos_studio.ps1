# Fotografa só a janela do Studio (nunca a tela toda), de tempos em tempos, em JPG pequeno, mesmo atrás de outras janelas.
# Uso: fotos_studio.ps1 <processo do Studio> <pasta> <segundos entre fotos> <quantas> [largura]
param([int]$processo, [string]$pasta, [double]$cada, [int]$quantas, [int]$largura = 960)
Add-Type -ReferencedAssemblies System.Drawing @"
using System; using System.Drawing; using System.Drawing.Drawing2D; using System.Drawing.Imaging; using System.Runtime.InteropServices;
public static class Jan3 {
 [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr dc, uint f);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out R r);
 [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
 [StructLayout(LayoutKind.Sequential)] public struct R { public int L,T,Ri,B; }
 public static string Foto(IntPtr h, string arq, int larg) {
  if (IsIconic(h)) return "minimizada";
  R r; GetWindowRect(h, out r); int w=r.Ri-r.L, a=r.B-r.T; if (w<50||a<50) return "pequena";
  using (var b=new Bitmap(w,a)) { using (var g=Graphics.FromImage(b)) { var dc=g.GetHdc(); PrintWindow(h, dc, 2); g.ReleaseHdc(dc); }
   int na=(int)(a*(double)larg/w); using (var p=new Bitmap(larg,na)) { using (var g=Graphics.FromImage(p)) { g.InterpolationMode=InterpolationMode.HighQualityBilinear; g.DrawImage(b,0,0,larg,na); }
    p.Save(arq, ImageFormat.Jpeg); } }
  return "ok " + w + "x" + a; }
}
"@
New-Item -ItemType Directory -Force $pasta | Out-Null
$h = (Get-Process -Id $processo).MainWindowHandle
for ($i = 1; $i -le $quantas; $i++) {
	$r = [Jan3]::Foto($h, (Join-Path $pasta ("{0:D5}_{1}.jpg" -f $i, (Get-Date -Format HHmmss))), $largura)
	if ($i -eq 1 -or $r -notlike "ok*") { Write-Output "$i $r" }
	if ($i -lt $quantas) { Start-Sleep -Milliseconds ([int]($cada * 1000)) }
}
