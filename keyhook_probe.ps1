Add-Type -AssemblyName System.Windows.Forms
Add-Type -ReferencedAssemblies "System.Windows.Forms" -TypeDefinition @"
using System;
using System.IO;
using System.Runtime.InteropServices;
using System.Windows.Forms;

public class KeyProbe {
  public delegate IntPtr HookProc(int nCode, IntPtr wParam, IntPtr lParam);
  [StructLayout(LayoutKind.Sequential)] public struct KBDLLHOOKSTRUCT {
    public uint vkCode; public uint scanCode; public uint flags; public uint time; public IntPtr dwExtraInfo;
  }
  [DllImport("user32.dll", SetLastError=true)] static extern IntPtr SetWindowsHookEx(int id, HookProc cb, IntPtr hMod, uint tid);
  [DllImport("user32.dll")] static extern IntPtr CallNextHookEx(IntPtr h, int code, IntPtr w, IntPtr l);
  [DllImport("kernel32.dll", CharSet=CharSet.Auto)] static extern IntPtr GetModuleHandle(string name);

  const int WH_KEYBOARD_LL = 13;
  static HookProc _proc;
  static IntPtr _hook = IntPtr.Zero;
  public static string LogPath = "";

  static void Log(string s) {
    try { File.AppendAllText(LogPath, DateTime.Now.ToString("HH:mm:ss.fff") + " " + s + Environment.NewLine); } catch {}
  }

  static IntPtr Callback(int nCode, IntPtr wParam, IntPtr lParam) {
    try {
      if (nCode >= 0) {
        KBDLLHOOKSTRUCT k = (KBDLLHOOKSTRUCT)Marshal.PtrToStructure(lParam, typeof(KBDLLHOOKSTRUCT));
        int msg = wParam.ToInt32();
        bool down = (msg == 0x0100 || msg == 0x0104);
        // log Win keys always; log everything else only if a Win key is involved
        if (k.vkCode == 0x5B || k.vkCode == 0x5C) {
          bool injected = (k.flags & 0x10) != 0;
          Log("VK=" + k.vkCode + (down ? " DOWN" : " UP") + " injected=" + injected);
        }
      }
    } catch {}
    return CallNextHookEx(_hook, nCode, wParam, lParam); // never swallow: pure probe
  }

  public static bool Install() {
    _proc = new HookProc(Callback);
    _hook = SetWindowsHookEx(WH_KEYBOARD_LL, _proc, GetModuleHandle(null), 0);
    Log(_hook == IntPtr.Zero ? "HOOK FAILED err=" + Marshal.GetLastWin32Error() : "keyboard hook installed");
    return _hook != IntPtr.Zero;
  }
}
"@

$mutex = New-Object System.Threading.Mutex($false, 'Local\HermesKeyProbeMutex')
if (-not $mutex.WaitOne(0)) { Write-Output "already running"; exit 0 }

[KeyProbe]::LogPath = "D:\hermes\workspace\test2\keyhook.log"
if (-not [KeyProbe]::Install()) { Write-Output "INSTALL FAILED"; exit 1 }
Write-Output "key probe up pid=$PID"
[System.Windows.Forms.Application]::Run((New-Object System.Windows.Forms.ApplicationContext))
