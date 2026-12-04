param([int]$TickMs = 1000)
Add-Type -TypeDefinition @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class TM {
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetWindowThreadProcessId(IntPtr h, out int pid);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern int GetWindowTextW(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h, int idx);
  public static string StripAll(int pid) {
    var res = new StringBuilder();
    EnumWindows((h, l) => {
      int p; GetWindowThreadProcessId(h, out p);
      if (p == pid && IsWindowVisible(h)) {
        int ex = GetWindowLong(h, -20);          // GWL_EXSTYLE
        bool topmost = (ex & 0x00000008) != 0;   // WS_EX_TOPMOST
        SetWindowPos(h, new IntPtr(-2), 0,0,0,0, 0x0003); // HWND_NOTOPMOST
        if (topmost) res.Append(h.ToInt64() + " ");
      }
      return true;
    }, IntPtr.Zero);
    return res.ToString().Trim();
  }
}
"@
$log = "D:\hermes\workspace\test2\topmost_strip.log"
"$(Get-Date -Format HH:mm:ss) strip-topmost started" | Out-File $log -Append -Encoding utf8

while ($true) {
  $hit = ""
  foreach ($p in (Get-Process | Where-Object { $_.ProcessName -like '*CodeTantra*' })) {
    try { $r = [TM]::StripAll($p.Id); if ($r) { $hit += $r + " " } } catch {}
  }
  if ($hit) { "$(Get-Date -Format HH:mm:ss) stripped $hit" | Out-File $log -Append -Encoding utf8 }
  Start-Sleep -Milliseconds $TickMs
}
