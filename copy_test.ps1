Add-Type -AssemblyName System.Windows.Forms
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class CT {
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
[void][CT]::keybd_event(0x12,0,0,[UIntPtr]::Zero); [void][CT]::keybd_event(0x12,0,2,[UIntPtr]::Zero)
Start-Sleep -Milliseconds 120
$fgH = [CT]::GetForegroundWindow(); $fgT = 0
[void][CT]::GetWindowThreadProcessId($fgH, [ref]$fgT)
$myT = [CT]::GetCurrentThreadId()
[void][CT]::AttachThreadInput($fgT,$myT,$true)
[void][CT]::ShowWindow($h,9); [void][CT]::BringWindowToTop($h); [void][CT]::SetForegroundWindow($h)
[void][CT]::AttachThreadInput($fgT,$myT,$false)
Start-Sleep -Milliseconds 700

Set-Clipboard -Value "EMPTY_MARKER"
Start-Sleep -Milliseconds 300
[System.Windows.Forms.SendKeys]::SendWait("COPYWITHNOPATCH")
Start-Sleep -Milliseconds 400
[System.Windows.Forms.SendKeys]::SendWait("^a")
Start-Sleep -Milliseconds 250
[System.Windows.Forms.SendKeys]::SendWait("^c")
Start-Sleep -Milliseconds 800
$clip = Get-Clipboard
Write-Output ("CLIPBOARD: " + $clip)
Write-Output ("COPY_WORKS: " + ($clip -eq "COPYWITHNOPATCH"))
