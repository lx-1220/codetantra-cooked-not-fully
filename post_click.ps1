Add-Type -TypeDefinition @"
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public class PM {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetWindowThreadProcessId(IntPtr h, out int pid);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint msg, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h, int i);
  public struct RECT { public int Left, Top, Right, Bottom; }

  public static string FindTile() {
    IntPtr found = IntPtr.Zero;
    EnumWindows((h, l) => {
      if (IsWindowVisible(h)) {
        RECT r; GetWindowRect(h, out r);
        int w = r.Right - r.Left, hh = r.Bottom - r.Top;
        int ex = GetWindowLong(h, -20);
        bool noact = (ex & 0x08000000) != 0;
        bool top = (ex & 0x8) != 0;
        if (noact && top && w >= 45 && w <= 60 && hh >= 45 && hh <= 60) { found = h; }
      }
      return true;
    }, IntPtr.Zero);
    if (found == IntPtr.Zero) return "NOT FOUND";
    RECT rr; GetWindowRect(found, out rr);
    PostMessage(found, 0x0201, new IntPtr(1), IntPtr.Zero); // WM_LBUTTONDOWN
    System.Threading.Thread.Sleep(150);
    PostMessage(found, 0x0202, IntPtr.Zero, IntPtr.Zero);  // WM_LBUTTONUP
    return "posted to hwnd=" + found.ToInt64() + " rect=(" + rr.Left + "," + rr.Top + ")-(" + rr.Right + "," + rr.Bottom + ")";
  }
}
"@
Write-Output ([PM]::FindTile())
