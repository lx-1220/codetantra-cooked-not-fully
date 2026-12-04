param([string]$keys = "^c", [int]$settleMs = 700)
Add-Type -AssemblyName System.Windows.Forms
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class F {
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern int GetWindowThreadProcessId(IntPtr h, out int pid);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);
  [DllImport("user32.dll")] public static extern bool AttachThreadInput(int a, int b, bool f);
  [DllImport("kernel32.dll")] public static extern int GetCurrentThreadId();
  [DllImport("user32.dll")] public static extern void keybd_event(byte bVk, byte bScan, uint dwFlags, UIntPtr extra);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetWindow(IntPtr h, uint cmd);
}
"@
function FgInfo {
  $h = [F]::GetForegroundWindow(); $p = 0
  [void][F]::GetWindowThreadProcessId($h, [ref]$p)
  $n = (Get-Process -Id $p -ErrorAction SilentlyContinue).ProcessName
  return "$n($p)"
}

$p = Get-Process | Where-Object { $_.ProcessName -like '*CodeTantra*' -and $_.MainWindowHandle -ne 0 } | Select-Object -First 1
if (-not $p) { Write-Output "NO_WINDOW"; exit 1 }
$h = $p.MainWindowHandle

# tap ALT to unlock the Windows foreground lock, then steal focus
[void][F]::keybd_event(0x12, 0, 0, [UIntPtr]::Zero)
[void][F]::keybd_event(0x12, 0, 2, [UIntPtr]::Zero)
Start-Sleep -Milliseconds 120

$fgH = [F]::GetForegroundWindow()
$fgT = 0; [void][F]::GetWindowThreadProcessId($fgH, [ref]$fgT)
$myT = [F]::GetCurrentThreadId()

[void][F]::AttachThreadInput($fgT, $myT, $true)
[void][F]::ShowWindow($h, 9)
[void][F]::BringWindowToTop($h)
[void][F]::SetForegroundWindow($h)
[void][F]::AttachThreadInput($fgT, $myT, $false)
Start-Sleep -Milliseconds $settleMs

Write-Output ("FG_BEFORE: " + (FgInfo))
[System.Windows.Forms.SendKeys]::SendWait($keys)
Start-Sleep -Milliseconds 900
Write-Output ("FG_AFTER: " + (FgInfo))
