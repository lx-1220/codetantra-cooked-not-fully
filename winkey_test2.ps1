Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName Microsoft.VisualBasic
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class K {
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern int GetWindowThreadProcessId(IntPtr h, out int pid);
  [DllImport("user32.dll")] public static extern void keybd_event(byte bVk, byte bScan, uint dwFlags, UIntPtr extra);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
}
"@
$VK_LWIN = 0x5B
$KEYUP = 0x2

function FgName {
  $h = [K]::GetForegroundWindow(); $p = 0
  [void][K]::GetWindowThreadProcessId($h, [ref]$p)
  (Get-Process -Id $p -ErrorAction SilentlyContinue).ProcessName
}

$p = Get-Process | Where-Object { $_.ProcessName -like '*CodeTantra*' -and $_.MainWindowHandle -ne 0 } | Select-Object -First 1
if (-not $p) { Write-Output "NO_WINDOW"; exit 1 }

# force focus
[void][K]::ShowWindow($p.MainWindowHandle, 9)   # SW_RESTORE
[void][K]::BringWindowToTop($p.MainWindowHandle)
try { [Microsoft.VisualBasic.Interaction]::AppActivate($p.Id) } catch {}
Start-Sleep -Milliseconds 200
[void][K]::SetForegroundWindow($p.MainWindowHandle)
Start-Sleep -Milliseconds 600

$before = FgName
Write-Output ("FOREGROUND_BEFORE: " + $before)

# tap the Windows key
[K]::keybd_event($VK_LWIN, 0, 0, [UIntPtr]::Zero)
Start-Sleep -Milliseconds 120
[K]::keybd_event($VK_LWIN, 0, $KEYUP, [UIntPtr]::Zero)
Start-Sleep -Milliseconds 1500

$after = FgName
Write-Output ("FOREGROUND_AFTER_WIN: " + $after)
$sm = Get-Process StartMenuExperienceHost -ErrorAction SilentlyContinue
Write-Output ("STARTMENU_RUNNING: " + [bool]$sm)
Write-Output ("WINKEY_OPENED_START: " + ($after -ne $before))

# close start menu
[K]::keybd_event(0x1B, 0, 0, [UIntPtr]::Zero)
Start-Sleep -Milliseconds 80
[K]::keybd_event(0x1B, 0, $KEYUP, [UIntPtr]::Zero)
Start-Sleep -Milliseconds 400
Write-Output ("FOREGROUND_FINAL: " + (FgName))
