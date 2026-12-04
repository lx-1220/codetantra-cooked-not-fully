Add-Type @"
using System;
using System.Runtime.InteropServices;
public class T {
  [DllImport("user32.dll")] public static extern void keybd_event(byte bVk, byte bScan, uint dwFlags, UIntPtr extra);
}
"@
$UP = 0x2
$CTRL = 0x11; $ALT = 0x12; $SPACE = 0x20
[void][T]::keybd_event($CTRL,0,0,[UIntPtr]::Zero)
[void][T]::keybd_event($ALT,0,0,[UIntPtr]::Zero)
Start-Sleep -Milliseconds 60
[void][T]::keybd_event($SPACE,0,0,[UIntPtr]::Zero)
Start-Sleep -Milliseconds 80
[void][T]::keybd_event($SPACE,0,$UP,[UIntPtr]::Zero)
Start-Sleep -Milliseconds 60
[void][T]::keybd_event($ALT,0,$UP,[UIntPtr]::Zero)
[void][T]::keybd_event($CTRL,0,$UP,[UIntPtr]::Zero)
Write-Output "SENT Ctrl+Alt+Space"
