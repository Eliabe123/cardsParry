// Grava só o som que o Roblox Studio está tocando (nenhum outro programa), para medir o jogo.
// uso: ouvido.exe <pid do Studio> <segundos> <saida.wav> [ganho]   Escreve a hora do primeiro som em <saida.wav>.txt
// ganho: 50 devolve o volume cheio quando o Studio está em 0,02 no misturador (volume.exe). Assim o teste não faz barulho no PC.
using System;
using System.IO;
using System.Runtime.InteropServices;
using System.Threading;

static class Ouvido {
  [ComImport, Guid("72A22D78-CDE4-431D-B8CC-843A71199B6D"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IOp { void GetActivateResult(out int hr, [MarshalAs(UnmanagedType.IUnknown)] out object itf); }
  [ComImport, Guid("41D949AB-9862-444A-80F6-C261334DA5EB"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IDone { void ActivateCompleted(IOp op); }
  [ComImport, Guid("94EA2B94-E9CC-49E0-C0FF-EE64CA8F5B90"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IAgileObject { }
  [ComVisible(true)]
  class Done : IDone, IAgileObject {
    public ManualResetEvent ev = new ManualResetEvent(false);
    public void ActivateCompleted(IOp op) { ev.Set(); }
  }
  [DllImport("Mmdevapi.dll", ExactSpelling = true)]
  static extern int ActivateAudioInterfaceAsync([MarshalAs(UnmanagedType.LPWStr)] string path, ref Guid riid, IntPtr prop, IDone h, out IOp op);

  [ComImport, Guid("1CB9AD4C-DBFA-4c32-B178-C2F568A703B2"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IAudioClient {
    [PreserveSig] int Initialize(int shareMode, uint flags, long bufferDuration, long periodicity, IntPtr format, IntPtr session);
    [PreserveSig] int GetBufferSize(out uint frames);
    [PreserveSig] int GetStreamLatency(out long latency);
    [PreserveSig] int GetCurrentPadding(out uint padding);
    [PreserveSig] int IsFormatSupported(int mode, IntPtr f, out IntPtr closest);
    [PreserveSig] int GetMixFormat(out IntPtr f);
    [PreserveSig] int GetDevicePeriod(out long def, out long min);
    [PreserveSig] int Start();
    [PreserveSig] int Stop();
    [PreserveSig] int Reset();
    [PreserveSig] int SetEventHandle(IntPtr h);
    [PreserveSig] int GetService(ref Guid iid, [MarshalAs(UnmanagedType.IUnknown)] out object o);
  }
  [ComImport, Guid("C8ADBD64-E71E-48a0-A4DE-185C395CD317"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface ICapture {
    [PreserveSig] int GetBuffer(out IntPtr data, out uint frames, out uint flags, out ulong devPos, out ulong qpc);
    [PreserveSig] int ReleaseBuffer(uint frames);
    [PreserveSig] int GetNextPacketSize(out uint frames);
  }

  static void Ck(int hr, string o) { if (hr < 0) throw new Exception(o + " 0x" + hr.ToString("X8")); }

  [MTAThread]
  static int Main(string[] a) {
    int pid = int.Parse(a[0]); double secs = double.Parse(a[1], System.Globalization.CultureInfo.InvariantCulture); string file = a[2]; float gan = a.Length > 3 ? float.Parse(a[3], System.Globalization.CultureInfo.InvariantCulture) : 1f; long teto = 0;
    IntPtr par = Marshal.AllocHGlobal(12);
    Marshal.WriteInt32(par, 0, 1); Marshal.WriteInt32(par, 4, pid); Marshal.WriteInt32(par, 8, 0);
    IntPtr pv = Marshal.AllocHGlobal(24);
    for (int i = 0; i < 24; i++) Marshal.WriteByte(pv, i, 0);
    Marshal.WriteInt16(pv, 0, 65); Marshal.WriteInt32(pv, 8, 12); Marshal.WriteIntPtr(pv, 16, par);
    Guid iac = new Guid("1CB9AD4C-DBFA-4c32-B178-C2F568A703B2"); Done d = new Done(); IOp op;
    Ck(ActivateAudioInterfaceAsync("VAD\\Process_Loopback", ref iac, pv, d, out op), "abrir");
    if (!d.ev.WaitOne(8000)) throw new Exception("sem resposta do Windows");
    int hr; object o; op.GetActivateResult(out hr, out o); Ck(hr, "ativar");
    IAudioClient ac = (IAudioClient)o;
    IntPtr wf = Marshal.AllocHGlobal(18); // 48 kHz, 2 canais, 32 bits com vírgula
    Marshal.WriteInt16(wf, 0, 3); Marshal.WriteInt16(wf, 2, 2); Marshal.WriteInt32(wf, 4, 48000); Marshal.WriteInt32(wf, 8, 384000); Marshal.WriteInt16(wf, 12, 8); Marshal.WriteInt16(wf, 14, 32); Marshal.WriteInt16(wf, 16, 0);
    Ck(ac.Initialize(0, 0x00020000u | 0x00040000u | 0x80000000u, 2000000, 0, wf, IntPtr.Zero), "preparar");
    AutoResetEvent ev = new AutoResetEvent(false);
    Ck(ac.SetEventHandle(ev.SafeWaitHandle.DangerousGetHandle()), "evento");
    Guid icc = new Guid("C8ADBD64-E71E-48a0-A4DE-185C395CD317"); object co; Ck(ac.GetService(ref icc, out co), "captura"); ICapture cap = (ICapture)co;
    using (FileStream fs = new FileStream(file, FileMode.Create)) using (BinaryWriter w = new BinaryWriter(fs)) {
      w.Write(new byte[44]); long bytes = 0; bool first = true; ulong q0 = 0; long lost = 0;
      Ck(ac.Start(), "comecar"); DateTime end = DateTime.Now.AddSeconds(secs); byte[] buf = new byte[1 << 16]; float[] fb = new float[1 << 15];
      while (DateTime.Now < end) {
        ev.WaitOne(200); uint n; Ck(cap.GetNextPacketSize(out n), "tamanho");
        while (n > 0) {
          IntPtr p; uint fr, fl; ulong dp, q; Ck(cap.GetBuffer(out p, out fr, out fl, out dp, out q), "ler");
          int len = (int)fr * 4; if (buf.Length < len) { buf = new byte[len]; fb = new float[len / 2]; }
          if (first) { first = false; q0 = q; File.WriteAllText(file + ".txt", DateTime.Now.ToString("HH:mm:ss.fff")); }
          else { // silêncio que o Windows não entrega: preenche pelo relógio, para a hora bater com as fotos
            long esperado = (long)((q - q0) * 48000.0 / 1e7) * 4; long falta = esperado - bytes;
            if (falta > 48000 * 4 / 20) { falta -= falta % 4; lost += falta; byte[] z = new byte[4096]; while (falta > 0) { int k = (int)Math.Min(falta, z.Length); w.Write(z, 0, k); bytes += k; falta -= k; } }
          }
          if ((fl & 2) != 0) Array.Clear(buf, 0, len);
          else {
            Marshal.Copy(p, fb, 0, (int)fr * 2);
            for (int i = 0; i < fr * 2; i++) { float v = fb[i] * gan * 32767f; if (v > 32767f) { v = 32767f; teto++; } else if (v < -32767f) { v = -32767f; teto++; } short s = (short)Math.Round(v); buf[i * 2] = (byte)s; buf[i * 2 + 1] = (byte)(s >> 8); }
          }
          w.Write(buf, 0, len); bytes += len; Ck(cap.ReleaseBuffer(fr), "soltar"); Ck(cap.GetNextPacketSize(out n), "tamanho");
        }
      }
      ac.Stop(); w.Flush(); fs.Position = 0;
      w.Write(System.Text.Encoding.ASCII.GetBytes("RIFF")); w.Write((int)(36 + bytes)); w.Write(System.Text.Encoding.ASCII.GetBytes("WAVEfmt ")); w.Write(16); w.Write((short)1); w.Write((short)2); w.Write(48000); w.Write(192000); w.Write((short)4); w.Write((short)16); w.Write(System.Text.Encoding.ASCII.GetBytes("data")); w.Write((int)bytes);
      Console.WriteLine("gravou {0:0.0} s, {1:0.0} s de silencio preenchido, {2} amostras acima do teto", bytes / 192000.0, lost / 192000.0, teto);
    }
    return 0;
  }
}
