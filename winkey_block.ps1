param([switch]$Allow)
Add-Type -AssemblyName System.Windows.Forms
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class WinKeyBlock {
  private delegate IntPtr LowLevelKeyboardProc(int nCode, IntPtr wParam, IntPtr lParam);
  [DllImport("user32.dll", SetLastError=true)]
  static extern IntPtr SetWindowsHookEx(int idHook, LowLevelKeyboardProc lpfn, IntPtr hMod, uint dwThreadId);
  [DllImport("user32.dll")] static extern bool UnhookWindowsHookEx(IntPtr hhk);
  [DllImport("user32.dll")] static extern IntPtr CallNextHookEx(IntPtr hhk, int nCode, IntPtr wParam, IntPtr lParam);
  [DllImport("kernel32.dll")] static extern IntPtr GetModuleHandle(string lpModuleName);

  const int WH_KEYBOARD_LL = 13;
  static IntPtr hookId = IntPtr.Zero;
  static LowLevelKeyboardProc proc = HookCallback;

  public static bool Install() {
    hookId = SetWindowsHookEx(WH_KEYBOARD_LL, proc, GetModuleHandle(null), 0);
    return hookId != IntPtr.Zero;
  }
  static IntPtr HookCallback(int nCode, IntPtr wParam, IntPtr lParam) {
    if (nCode >= 0) {
      int vk = Marshal.ReadInt32(lParam);
      if (vk == 0x5B || vk == 0x5C) return (IntPtr)1;
    }
    return CallNextHookEx(hookId, nCode, wParam, lParam);
  }
}
"@
$ok = [WinKeyBlock]::Install()
$PID | Out-File -Encoding ascii -FilePath "D:\hermes\workspace\test2\hook.pid" -Force
[Console]::Out.WriteLine("HOOK_INSTALLED=" + $ok)
[Console]::Out.Flush()

# message pump so the low-level hook actually receives callbacks
$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 1000
$timer.Add_Tick({})
$timer.Start()
[System.Windows.Forms.Application]::Run()
