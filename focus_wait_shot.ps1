param([int]$Delay = 0)
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Windows.Forms
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class FW {
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern int GetWindowThreadProcessId(IntPtr h, out int pid);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);
  [DllImport("user32.dll")] public static extern bool AttachThreadInput(int a, int b, bool f);
  [DllImport("kernel32.dll")] public static extern int GetCurrentThreadId();
  [DllImport("user32.dll")] public static extern void keybd_event(byte bVk, byte bScan, uint dwFlags, UIntPtr extra);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
}
"@
function FgName { $h=[FW]::GetForegroundWindow(); $p=0; [void][FW]::GetWindowThreadProcessId($h,[ref]$p); (Get-Process -Id $p -ErrorAction SilentlyContinue).ProcessName }
$p = Get-Process | Where-Object { $_.ProcessName -like '*CodeTantra*' -and $_.MainWindowHandle -ne 0 } | Select-Object -First 1
$h = $p.MainWindowHandle
for ($i=1; $i -le 15; $i++) {
  if ((FgName) -like '*CodeTantra*') { break }
  [void][FW]::keybd_event(0x12,0,0,[UIntPtr]::Zero); [void][FW]::keybd_event(0x12,0,2,[UIntPtr]::Zero)
  $fgH=[FW]::GetForegroundWindow(); $fgT=0
  [void][FW]::GetWindowThreadProcessId($fgH,[ref]$fgT)
  $myT=[FW]::GetCurrentThreadId()
  [void][FW]::AttachThreadInput($fgT,$myT,$true)
  [void][FW]::ShowWindow($h,9); [void][FW]::BringWindowToTop($h); [void][FW]::SetForegroundWindow($h)
  [void][FW]::SetWindowPos($h,[IntPtr](-1),0,0,0,0,0x0003)
  [void][FW]::AttachThreadInput($fgT,$myT,$false)
  Start-Sleep -Milliseconds 400
}
Write-Output ("FG: " + (FgName))
Start-Sleep -Milliseconds $Delay
$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds
$bmp=New-Object System.Drawing.Bitmap $b.Width,$b.Height
$g=[System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen($b.X,$b.Y,0,0,$bmp.Size)
$bmp.Save("D:\hermes\workspace\test2\app_window.png",[System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()
Write-Output "SAVED"
