Add-Type -AssemblyName System.Windows.Forms
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class W {
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern int GetWindowThreadProcessId(IntPtr h, out int pid);
  [DllImport("user32.dll")] public static extern IntPtr GetShellWindow();
}
"@

$p = Get-Process | Where-Object { $_.ProcessName -like '*CodeTantra*' -and $_.MainWindowHandle -ne 0 } | Select-Object -First 1
if (-not $p) { Write-Output "NO_WINDOW"; exit 1 }
Write-Output ("TARGET: " + $p.Id + " title=[" + $p.MainWindowTitle + "]")
[void][W]::SetForegroundWindow($p.MainWindowHandle)
Start-Sleep -Milliseconds 400

$fg = [W]::GetForegroundWindow()
$pid1 = 0
[void][W]::GetWindowThreadProcessId($fg, [ref]$pid1)
$before = (Get-Process -Id $pid1 -ErrorAction SilentlyContinue).ProcessName
Write-Output ("FOREGROUND_BEFORE: " + $before)

# send the Windows key
[System.Windows.Forms.SendKeys]::SendWait("{LWIN}")
Start-Sleep -Milliseconds 1200

$fg2 = [W]::GetForegroundWindow()
$pid2 = 0
[void][W]::GetWindowThreadProcessId($fg2, [ref]$pid2)
$after = (Get-Process -Id $pid2 -ErrorAction SilentlyContinue).ProcessName
Write-Output ("FOREGROUND_AFTER_WIN: " + $after)
Write-Output ("STARTMENU_RUNNING: " + [bool](Get-Process StartMenuExperienceHost -ErrorAction SilentlyContinue))
Write-Output ("WINKEY_HANDLED: " + ($after -ne $before))
