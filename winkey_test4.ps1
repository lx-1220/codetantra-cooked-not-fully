Add-Type @"
using System;
using System.Runtime.InteropServices;
public class W4 {
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern int GetWindowThreadProcessId(IntPtr h, out int pid);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);
  [DllImport("user32.dll")] public static extern bool AttachThreadInput(int a, int b, bool f);
  [DllImport("kernel32.dll")] public static extern int GetCurrentThreadId();
  [DllImport("user32.dll")] public static extern void keybd_event(byte bVk, byte bScan, uint dwFlags, UIntPtr extra);
}
"@
function FgName {
  $h = [W4]::GetForegroundWindow(); $p = 0
  [void][W4]::GetWindowThreadProcessId($h, [ref]$p)
  (Get-Process -Id $p -ErrorAction SilentlyContinue).ProcessName
}
function Tap([byte]$vk) {
  [void][W4]::keybd_event($vk,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [void][W4]::keybd_event($vk,0,2,[UIntPtr]::Zero)
}

# 1. close any start menu / popup
Tap 0x1B
Start-Sleep -Milliseconds 500

# 2. force CodeTantra to the foreground
$p = Get-Process | Where-Object { $_.ProcessName -like '*CodeTantra*' -and $_.MainWindowHandle -ne 0 } | Select-Object -First 1
$h = $p.MainWindowHandle
[void][W4]::keybd_event(0x12,0,0,[UIntPtr]::Zero)
[void][W4]::keybd_event(0x12,0,2,[UIntPtr]::Zero)
Start-Sleep -Milliseconds 120
$fgH = [W4]::GetForegroundWindow(); $fgT = 0
[void][W4]::GetWindowThreadProcessId($fgH, [ref]$fgT)
$myT = [W4]::GetCurrentThreadId()
[void][W4]::AttachThreadInput($fgT,$myT,$true)
[void][W4]::ShowWindow($h,9); [void][W4]::BringWindowToTop($h); [void][W4]::SetForegroundWindow($h)
[void][W4]::AttachThreadInput($fgT,$myT,$false)
Start-Sleep -Milliseconds 800

$before = FgName
Write-Output ("FG_BEFORE: " + $before)

# 3. press Win and see if Start opens
Tap 0x5B
Start-Sleep -Milliseconds 1400
$after = FgName
Write-Output ("FG_AFTER_WIN: " + $after)
Write-Output ("START_OPENED: " + ($after -match 'SearchHost|StartMenu'))

Tap 0x1B
Start-Sleep -Milliseconds 400
Write-Output ("FG_FINAL: " + (FgName))
