// Mostra ou muda o volume de um programa só, no misturador do Windows. uso: volume.exe <pid> [0 a 1]
using System;
using System.Runtime.InteropServices;
static class Volume {
  [ComImport, Guid("BCDE0395-E52F-467C-8E3D-C4579291692E")] class Enumerador { }
  [ComImport, Guid("A95664D2-9614-4F35-A746-DE8DB63617E6"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IEnum { [PreserveSig] int EnumAudioEndpoints(int f, int m, out ICol c); [PreserveSig] int GetDefaultAudioEndpoint(int f, int r, out IDev d); }
  [ComImport, Guid("0BD7A1BE-7A1A-44DB-8397-CC5392387B5E"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface ICol { [PreserveSig] int GetCount(out uint n); [PreserveSig] int Item(uint i, out IDev d); }
  [ComImport, Guid("D666063F-1587-4E43-81F1-B948E807363F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IDev { [PreserveSig] int Activate(ref Guid iid, int ctx, IntPtr p, [MarshalAs(UnmanagedType.IUnknown)] out object o); }
  [ComImport, Guid("77AA99A0-1BD6-484F-8BC7-2C654C9A9B6F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IMan { [PreserveSig] int a(); [PreserveSig] int b(); [PreserveSig] int GetSessionEnumerator(out ISes e); }
  [ComImport, Guid("E2F5BB11-0570-40CA-ACDD-3AA01277DEE8"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface ISes { [PreserveSig] int GetCount(out int n); [PreserveSig] int GetSession(int i, out ICtl c); }
  [ComImport, Guid("BFB7FF88-7239-4FC9-8FA2-07C950BE9C6D"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface ICtl { [PreserveSig] int a(); [PreserveSig] int b(); [PreserveSig] int c(); [PreserveSig] int d(); [PreserveSig] int e(); [PreserveSig] int f(); [PreserveSig] int g(); [PreserveSig] int h(); [PreserveSig] int i(); [PreserveSig] int j(); [PreserveSig] int k(); [PreserveSig] int GetProcessId(out uint pid); }
  [ComImport, Guid("87CE5498-68D6-44E5-9215-6DA47EF883D8"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IVol { [PreserveSig] int SetMasterVolume(float v, ref Guid g); [PreserveSig] int GetMasterVolume(out float v); [PreserveSig] int SetMute(int m, ref Guid g); [PreserveSig] int GetMute(out int m); }
  [MTAThread]
  static int Main(string[] a) {
    uint pid = uint.Parse(a[0]); IEnum en = (IEnum)(new Enumerador()); ICol col; en.EnumAudioEndpoints(0, 1, out col); uint nd; col.GetCount(out nd); int achou = 0;
    for (uint k = 0; k < nd; k++) {
      IDev d; col.Item(k, out d); Guid im = new Guid("77AA99A0-1BD6-484F-8BC7-2C654C9A9B6F"); object o; if (d.Activate(ref im, 23, IntPtr.Zero, out o) < 0) continue;
      ISes s; ((IMan)o).GetSessionEnumerator(out s); int n; s.GetCount(out n);
      for (int i = 0; i < n; i++) {
        ICtl c; s.GetSession(i, out c); uint p; c.GetProcessId(out p); if (p != pid) continue;
        IVol v = (IVol)c; float x; int m; v.GetMasterVolume(out x); v.GetMute(out m); achou++;
        if (a.Length > 1) { Guid g = Guid.Empty; v.SetMasterVolume(float.Parse(a[1], System.Globalization.CultureInfo.InvariantCulture), ref g); float y; v.GetMasterVolume(out y); Console.WriteLine("saida {0}: era {1:0.000} mudo {2}, agora {3:0.000}", k, x, m, y); }
        else Console.WriteLine("saida {0}: volume {1:0.000} mudo {2}", k, x, m);
      }
    }
    if (achou == 0) Console.WriteLine("nenhum som aberto por este programa"); return 0;
  }
}
