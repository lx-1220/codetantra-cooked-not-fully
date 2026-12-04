Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName Microsoft.VisualBasic
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class S {
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern int GetWindowThreadProcessId(IntPtr h, out int pid);
  [DllImport("user32.dll")] public static extern void keybd_event(byte bVk, byte bScan, uint dwFlags, UIntPtr extra);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool AttachThreadInput(int a, int b, bool f);
  [DllImport("kernel32.dll")] public static extern int GetCurrentThreadId();
}
"@

$target = Get-Process | Where-Object { $_.ProcessName -eq 'firefox' -and $_.MainWindowHandle -ne 0 } | Select-Object -First 1
if (-not $target) { $target = Get-Process | Where-Object { $_.MainWindowHandle -ne 0 -and $_.ProcessName -notlike '*CodeTantra*' } | Select-Object -First 1 }
Write-Output ("TARGET: " + $target.ProcessName)

[void][S]::keybd_event(0x12,0,0,[UIntPtr]::Zero)
[void][S]::keybd_event(0x12,0,2,[UIntPtr]::Zero)
Start-Sleep -Milliseconds 100
$fgH = [S]::GetForegroundWindow()
$fgT = 0; [void][S]::GetWindowThreadProcessId($fgH, [ref]$fgT)
$myT = [S]::GetCurrentThreadId()
[void][S]::AttachThreadInput($fgT,$myT,$true)
[void][S]::SetForegroundWindow($target.MainWindowHandle)
[void][S]::AttachThreadInput($fgT,$myT,$false)
Start-Sleep -Milliseconds 900

$fgH2 = [S]::GetForegroundWindow(); $p2 = 0
[void][S]::GetWindowThreadProcessId($fgH2, [ref]$p2)
Write-Output ("FOREGROUND: " + (Get-Process -Id $p2 -ErrorAction SilentlyContinue).ProcessName)

$b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
$bmp = New-Object System.Drawing.Bitmap $b.Width, $b.Height
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen($b.X, $b.Y, 0, 0, $bmp.Size)
$out = "D:\hermes\workspace\test2\desktop.png"
$bmp.Save($out, [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()
Write-Output ("SAVED: " + $out)
