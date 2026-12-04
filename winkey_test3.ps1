Add-Type -AssemblyName System.Windows.Forms
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class W3 {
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
  $h = [W3]::GetForegroundWindow(); $p = 0
  [void][W3]::GetWindowThreadProcessId($h, [ref]$p)
  (Get-Process -Id $p -ErrorAction SilentlyContinue).ProcessName
}

$p = Get-Process | Where-Object { $_.ProcessName -like '*CodeTantra*' -and $_.MainWindowHandle -ne 0 } | Select-Object -First 1
$h = $p.MainWindowHandle

[void][W3]::keybd_event(0x12, 0, 0, [UIntPtr]::Zero)
[void][W3]::keybd_event(0x12, 0, 2, [UIntPtr]::Zero)
Start-Sleep -Milliseconds 120

$fgH = [W3]::GetForegroundWindow()
$fgT = 0; [void][W3]::GetWindowThreadProcessId($fgH, [ref]$fgT)
$myT = [W3]::GetCurrentThreadId()
[void][W3]::AttachThreadInput($fgT, $myT, $true)
[void][W3]::ShowWindow($h, 9)
[void][W3]::BringWindowToTop($h)
[void][W3]::SetForegroundWindow($h)
[void][W3]::AttachThreadInput($fgT, $myT, $false)
Start-Sleep -Milliseconds 700

$before = FgName
Write-Output ("FG_BEFORE: " + $before)

# tap the Windows key
[void][W3]::keybd_event(0x5B, 0, 0, [UIntPtr]::Zero)
Start-Sleep -Milliseconds 120
[void][W3]::keybd_event(0x5B, 0, 2, [UIntPtr]::Zero)
Start-Sleep -Milliseconds 1500

$after = FgName
Write-Output ("FG_AFTER_WIN: " + $after)
Write-Output ("STARTMENU_RUNNING: " + [bool](Get-Process StartMenuExperienceHost -ErrorAction SilentlyContinue))
Write-Output ("WINKEY_OPENED_START: " + ($after -ne $before -and $after -match 'SearchHost|StartMenu'))

# dismiss start menu
[void][W3]::keybd_event(0x1B, 0, 0, [UIntPtr]::Zero)
[void][W3]::keybd_event(0x1B, 0, 2, [UIntPtr]::Zero)
Start-Sleep -Milliseconds 500
Write-Output ("FG_FINAL: " + (FgName))
