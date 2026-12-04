Add-Type -TypeDefinition @"
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public class EW {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetWindowThreadProcessId(IntPtr h, out int pid);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h, int i);
  public struct RECT { public int Left, Top, Right, Bottom; }
  public static List<string> List() {
    var res = new List<string>();
    EnumWindows((h, l) => {
      int pid; GetWindowThreadProcessId(h, out pid);
      if (IsWindowVisible(h)) {
        RECT r; GetWindowRect(h, out r);
        int w = r.Right - r.Left, hh = r.Bottom - r.Top;
        if (w > 60 && w < 300 && hh > 20 && hh < 120) {
          int ex = GetWindowLong(h, -20);
          res.Add("pid=" + pid + " hwnd=" + h.ToInt64() + " " + w + "x" + hh + " @(" + r.Left + "," + r.Top + ") topmost=" + (((ex & 0x8) != 0)) + " noactivate=" + (((ex & 0x08000000) != 0)));
        }
      }
      return true;
    }, IntPtr.Zero);
    return res;
  }
}
"@
[EW]::List() | ForEach-Object { Write-Output $_ }
