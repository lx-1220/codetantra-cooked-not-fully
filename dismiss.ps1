Add-Type @"
using System;
using System.Runtime.InteropServices;
public class M {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint dwFlags, uint dx, uint dy, uint dwData, UIntPtr extra);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern int GetWindowThreadProcessId(IntPtr h, out int pid);
}
"@
[void][M]::SetCursorPos(1000, 640)
Start-Sleep -Milliseconds 200
[M]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
Start-Sleep -Milliseconds 60
[M]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
Start-Sleep -Milliseconds 800
$h = [M]::GetForegroundWindow(); $p = 0
[void][M]::GetWindowThreadProcessId($h, [ref]$p)
Write-Output ("FG_NOW: " + (Get-Process -Id $p -ErrorAction SilentlyContinue).ProcessName)
