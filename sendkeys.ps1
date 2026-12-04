param([string]$keys = "^c")
Add-Type -AssemblyName System.Windows.Forms
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class K2 {
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern int GetWindowThreadProcessId(IntPtr h, out int pid);
}
"@
function FgName {
  $h = [K2]::GetForegroundWindow(); $p = 0
  [void][K2]::GetWindowThreadProcessId($h, [ref]$p)
  (Get-Process -Id $p -ErrorAction SilentlyContinue).ProcessName
}
Write-Output ("FG_BEFORE: " + (FgName))
[System.Windows.Forms.SendKeys]::SendWait($keys)
Start-Sleep -Milliseconds 900
Write-Output ("FG_AFTER: " + (FgName))
