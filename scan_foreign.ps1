Add-Type -TypeDefinition @"
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public class Scan {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetWindowThreadProcessId(IntPtr h, out int pid);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowTextW(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassNameW(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h, int i);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  public static List<string> Foreign(string[] ownNames) {
    var res = new List<string>();
    EnumWindows((h, l) => {
      if (!IsWindowVisible(h)) return true;
      var t = new StringBuilder(256); GetWindowTextW(h, t, 256);
      if (t.Length == 0) return true;
      int pid; GetWindowThreadProcessId(h, out pid);
      string pname = "";
      try { pname = System.Diagnostics.Process.GetProcessById(pid).ProcessName; } catch { pname = "?"; }
      int ex = GetWindowLong(h, -20);
      bool topmost = (ex & 0x8) != 0;
      bool layered = (ex & 0x80000) != 0;
      bool transparent = (ex & 0x20) != 0;
      bool noactivate = (ex & 0x08000000) != 0;
      RECT r; GetWindowRect(h, out r);
      int w = r.Right - r.Left, hh = r.Bottom - r.Top;
      res.Add((topmost ? "[TOP] " : "      ") + pname + " pid=" + pid
        + (layered ? " layered" : "") + (transparent ? " clickthrough" : "") + (noactivate ? " noactivate" : "")
        + " " + w + "x" + hh + " '" + t.ToString() + "'");
      return true;
    }, IntPtr.Zero);
    return res;
  }
}
"@
$own = @('CodeTantra-SEA')
Write-Output "=== VISIBLE foreign top-level windows (what their detector can see) ==="
[Scan]::Foreign($own) | ForEach-Object { Write-Output $_ }
