Add-Type @"
using System;
using System.Runtime.InteropServices;
public class W5 {
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern int GetWindowThreadProcessId(IntPtr h, out int pid);
  [DllImport("user32.dll")] public static extern void keybd_event(byte bVk, byte bScan, uint dwFlags, UIntPtr extra);
}
"@
function FgName { $h=[W5]::GetForegroundWindow(); $p=0; [void][W5]::GetWindowThreadProcessId($h,[ref]$p); (Get-Process -Id $p -ErrorAction SilentlyContinue).ProcessName }
[void][W5]::keybd_event(0x5B,0,0,[UIntPtr]::Zero)
Start-Sleep -Milliseconds 100
[void][W5]::keybd_event(0x5B,0,2,[UIntPtr]::Zero)
$seq = @()
for ($i=0; $i -lt 15; $i++) { $seq += (FgName); Start-Sleep -Milliseconds 200 }
Write-Output ("SEQUENCE: " + ($seq -join " > "))
[void][W5]::keybd_event(0x1B,0,0,[UIntPtr]::Zero); Start-Sleep -Milliseconds 60; [void][W5]::keybd_event(0x1B,0,2,[UIntPtr]::Zero)
