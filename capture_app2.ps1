Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class FS2 {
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
# minimise everything except the app
Get-Process | Where-Object {
  $_.MainWindowHandle -ne 0 -and $_.ProcessName -notlike '*CodeTantra*' -and $_.ProcessName -ne 'explorer'
} | ForEach-Object { [void][FS2]::ShowWindow($_.MainWindowHandle, 6) }
Start-Sleep -Milliseconds 500

$p = Get-Process | Where-Object { $_.ProcessName -like '*CodeTantra*' -and $_.MainWindowHandle -ne 0 } | Select-Object -First 1
if (-not $p) { Write-Output "NO_WINDOW"; exit 1 }
$h = $p.MainWindowHandle
[void][FS2]::keybd_event(0x12,0,0,[UIntPtr]::Zero); [void][FS2]::keybd_event(0x12,0,2,[UIntPtr]::Zero)
Start-Sleep -Milliseconds 150
$fgH = [FS2]::GetForegroundWindow(); $fgT = 0
[void][FS2]::GetWindowThreadProcessId($fgH, [ref]$fgT)
$myT = [FS2]::GetCurrentThreadId()
[void][FS2]::AttachThreadInput($fgT,$myT,$true)
[void][FS2]::ShowWindow($h,9); [void][FS2]::BringWindowToTop($h); [void][FS2]::SetForegroundWindow($h)
[void][FS2]::AttachThreadInput($fgT,$myT,$false)
Start-Sleep -Milliseconds 1200

$fg = [FS2]::GetForegroundWindow(); $pid2 = 0
[void][FS2]::GetWindowThreadProcessId($fg, [ref]$pid2)
Write-Output ("FG: " + (Get-Process -Id $pid2 -ErrorAction SilentlyContinue).ProcessName)

$b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
$bmp = New-Object System.Drawing.Bitmap $b.Width, $b.Height
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen($b.X, $b.Y, 0, 0, $bmp.Size)
$out = "D:\hermes\workspace\test2\app_window.png"
$bmp.Save($out, [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()
Write-Output ("SAVED: " + $out)
