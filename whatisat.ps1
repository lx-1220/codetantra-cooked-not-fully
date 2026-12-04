Add-Type -TypeDefinition @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class PT {
  [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X; public int Y; }
  [DllImport("user32.dll")] public static extern IntPtr WindowFromPoint(POINT p);
  [DllImport("user32.dll")] public static extern int GetWindowThreadProcessId(IntPtr h, out int pid);
  [DllImport("user32.dll")] public static extern int GetWindowTextW(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern IntPtr GetAncestor(IntPtr h, uint f);
  [DllImport("user32.dll")] public static extern int GetClassNameW(IntPtr h, StringBuilder s, int n);
  public static string At(int x, int y) {
    POINT p; p.X = x; p.Y = y;
    IntPtr h = WindowFromPoint(p);
    IntPtr root = GetAncestor(h, 2);
    int pid; GetWindowThreadProcessId(root, out pid);
    var t = new StringBuilder(256); GetWindowTextW(root, t, 256);
    var c = new StringBuilder(256); GetClassNameW(root, c, 256);
    return "hwnd=" + root.ToInt64() + " pid=" + pid + " class=" + c + " title='" + t + "'";
  }
}
"@
Write-Output ("at(2271,1573): " + [PT]::At(2271,1573))
Write-Output ("at(2350,1573): " + [PT]::At(2350,1573))
Write-Output ("at(2246,1548): " + [PT]::At(2246,1548))
