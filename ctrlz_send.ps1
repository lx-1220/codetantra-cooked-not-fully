Add-Type @"
using System;
using System.Runtime.InteropServices;
public class CZ {
  [DllImport("user32.dll")] public static extern void keybd_event(byte bVk, byte bScan, uint dwFlags, UIntPtr extra);
}
"@
$UP = 0x2
[void][CZ]::keybd_event(0x11,0,0,[UIntPtr]::Zero)   # ctrl down
Start-Sleep -Milliseconds 60
[void][CZ]::keybd_event(0x5A,0,0,[UIntPtr]::Zero)   # z down
Start-Sleep -Milliseconds 80
[void][CZ]::keybd_event(0x5A,0,$UP,[UIntPtr]::Zero)
Start-Sleep -Milliseconds 60
[void][CZ]::keybd_event(0x11,0,$UP,[UIntPtr]::Zero)
Write-Output "SENT Ctrl+Z"
