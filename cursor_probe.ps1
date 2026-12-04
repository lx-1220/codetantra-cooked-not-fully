Add-Type -TypeDefinition @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class CUR {
  [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X; public int Y; }
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT p);
  [DllImport("user32.dll")] public static extern IntPtr WindowFromPoint(POINT p);
  [DllImport("user32.dll")] public static extern IntPtr GetAncestor(IntPtr h, uint f);
  [DllImport("user32.dll")] public static extern int GetWindowThreadProcessId(IntPtr h, out int pid);
  [DllImport("user32.dll")] public static extern int GetClassNameW(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  public static string Probe(int x, int y) {
    SetCursorPos(x, y);
    System.Threading.Thread.Sleep(150);
    POINT p; GetCursorPos(out p);
    IntPtr h = WindowFromPoint(p);
    IntPtr root = GetAncestor(h, 2);
    int pid; GetWindowThreadProcessId(root, out pid);
    var c = new StringBuilder(256); GetClassNameW(root, c, 256);
    return "asked=" + x + "," + y + " cursor=" + p.X + "," + p.Y + " under_pid=" + pid + " class=" + c;
  }
}
"@
[void][CUR]::SetProcessDPIAware()
Write-Output ([CUR]::Probe(1808, 1250))
Write-Output ([CUR]::Probe(1830, 1255))
Add-Type -AssemblyName System.Windows.Forms
Write-Output ("virtual screen: " + [System.Windows.Forms.SystemInformation]::VirtualScreen)
