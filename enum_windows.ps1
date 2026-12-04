Add-Type @"
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public class EN {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetWindowThreadProcessId(IntPtr h, out int pid);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern int GetWindowTextW(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  public struct RECT { public int Left, Top, Right, Bottom; }

  public static List<string> List(int targetPid) {
    var res = new List<string>();
    EnumWindows((h, l) => {
      int pid; GetWindowThreadProcessId(h, out pid);
      if (pid == targetPid) {
        var sb = new StringBuilder(256);
        GetWindowTextW(h, sb, 256);
        RECT r; GetWindowRect(h, out r);
        res.Add(h.ToInt64() + "|" + IsWindowVisible(h) + "|" + (r.Right-r.Left) + "x" + (r.Bottom-r.Top) + "|" + sb.ToString());
      }
      return true;
    }, IntPtr.Zero);
    return res;
  }
}
"@
$p = Get-Process | Where-Object { $_.ProcessName -like '*CodeTantra*' -and $_.MainWindowHandle -ne 0 } | Select-Object -First 1
Write-Output ("PID=" + $p.Id)
[EN]::List($p.Id) | ForEach-Object { Write-Output $_ }
