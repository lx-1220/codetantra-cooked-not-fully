Add-Type -TypeDefinition @"
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public class TW {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetWindowThreadProcessId(IntPtr h, out int pid);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern int GetWindowTextW(IntPtr h, StringBuilder s, int n);
  public struct RECT { public int Left, Top, Right, Bottom; }
  public static List<string> List(int pidTarget) {
    var res = new List<string>();
    EnumWindows((h, l) => {
      int pid; GetWindowThreadProcessId(h, out pid);
      if (pid == pidTarget && IsWindowVisible(h)) {
        RECT r; GetWindowRect(h, out r);
        var sb = new StringBuilder(256); GetWindowTextW(h, sb, 256);
        res.Add("hwnd=" + h.ToInt64() + " rect=(" + r.Left + "," + r.Top + ")-(" + r.Right + "," + r.Bottom + ") " + (r.Right-r.Left) + "x" + (r.Bottom-r.Top) + " title='" + sb.ToString() + "'");
      }
      return true;
    }, IntPtr.Zero);
    return res;
  }
}
"@
$p = Get-Process | Where-Object { $_.ProcessName -like '*CodeTantra*' -and $_.MainWindowHandle -ne 0 } | Select-Object -First 1
if (-not $p) { Write-Output "NO APP"; exit }
Write-Output ("APP PID=" + $p.Id)
[TW]::List($p.Id) | ForEach-Object { Write-Output $_ }
Add-Type -AssemblyName System.Windows.Forms
$b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
Write-Output ("SCREEN: " + $b.Width + "x" + $b.Height + " origin=" + $b.X + "," + $b.Y)
