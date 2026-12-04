Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public class CLI {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern IntPtr SetThreadDpiAwarenessContext(IntPtr ctx);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT p);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint x, uint y, uint d, UIntPtr e);
  [DllImport("user32.dll")] public static extern IntPtr WindowFromPoint(POINT p);
  [DllImport("user32.dll")] public static extern IntPtr GetAncestor(IntPtr h, uint f);
  [DllImport("user32.dll")] public static extern int GetWindowThreadProcessId(IntPtr h, out int pid);
  [DllImport("user32.dll")] public static extern int GetClassNameW(IntPtr h, System.Text.StringBuilder s, int n);
  public struct POINT { public int X; public int Y; }
  public static string Click(int x, int y) {
    SetCursorPos(x, y);
    System.Threading.Thread.Sleep(200);
    POINT p; GetCursorPos(out p);
    IntPtr h = WindowFromPoint(p);
    IntPtr root = GetAncestor(h, 2);
    int pid; GetWindowThreadProcessId(root, out pid);
    var c = new System.Text.StringBuilder(256); GetClassNameW(root, c, 256);
    string under = "pid=" + pid + " class=" + c + " cursor=" + p.X + "," + p.Y;
    mouse_event(0x0002, 0, 0, 0, UIntPtr.Zero);
    System.Threading.Thread.Sleep(120);
    mouse_event(0x0004, 0, 0, 0, UIntPtr.Zero);
    return under;
  }
}
"@
[void][CLI]::SetProcessDPIAware()
# -4 = DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2; works per-thread even if host is DPI-unaware
[void][CLI]::SetThreadDpiAwarenessContext([IntPtr](-4))
$x = [int]$args[0]
$y = [int]$args[1]
Write-Output ([CLI]::Click($x, $y))
