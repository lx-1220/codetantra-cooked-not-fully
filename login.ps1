Add-Type -AssemblyName System.Windows.Forms
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class LG {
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
$p = Get-Process | Where-Object { $_.ProcessName -like '*CodeTantra*' -and $_.MainWindowHandle -ne 0 } | Select-Object -First 1
if (-not $p) { Write-Output "NO_WINDOW"; exit 1 }
$h = $p.MainWindowHandle
[void][LG]::keybd_event(0x12,0,0,[UIntPtr]::Zero); [void][LG]::keybd_event(0x12,0,2,[UIntPtr]::Zero)
Start-Sleep -Milliseconds 150
$fgH = [LG]::GetForegroundWindow(); $fgT = 0
[void][LG]::GetWindowThreadProcessId($fgH, [ref]$fgT)
$myT = [LG]::GetCurrentThreadId()
[void][LG]::AttachThreadInput($fgT,$myT,$true)
[void][LG]::ShowWindow($h,9); [void][LG]::BringWindowToTop($h); [void][LG]::SetForegroundWindow($h)
[void][LG]::AttachThreadInput($fgT,$myT,$false)
Start-Sleep -Milliseconds 900

# clear whatever is focused, then type email
[System.Windows.Forms.SendKeys]::SendWait("^a")
Start-Sleep -Milliseconds 150
[System.Windows.Forms.SendKeys]::SendWait("{DEL}")
Start-Sleep -Milliseconds 150

# ---------------------------------------------------------------
# WRITE YOUR CREDENTIAL HERE BABY
# Replace the two lines below with your own login id and password.
# This file used to hold the author's real university credentials.
# They were removed. Do not commit real credentials to a repo.
# ---------------------------------------------------------------
[System.Windows.Forms.SendKeys]::SendWait("TYPE_YOUR_EMAIL_HERE_BABY")
Start-Sleep -Milliseconds 400
Write-Output "typed email"

[System.Windows.Forms.SendKeys]::SendWait("{TAB}")
Start-Sleep -Milliseconds 400
[System.Windows.Forms.SendKeys]::SendWait("TYPE_YOUR_PASSWORD_HERE_BABY")
Start-Sleep -Milliseconds 400
Write-Output "typed password"

Start-Sleep -Milliseconds 200
[System.Windows.Forms.SendKeys]::SendWait("{ENTER}")
Start-Sleep -Milliseconds 3000
Write-Output "submitted"
