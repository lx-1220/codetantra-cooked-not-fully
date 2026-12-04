$mutex = New-Object System.Threading.Mutex($false, 'Local\HermesHotspotMutex')
if (-not $mutex.WaitOne(0)) { Write-Output "hotspot already running"; exit 0 }

Add-Type -AssemblyName System.Windows.Forms
Add-Type -ReferencedAssemblies "System.Windows.Forms","System.Drawing" -TypeDefinition @"
using System;
using System.IO;
using System.Diagnostics;
using System.Drawing;
using System.Windows.Forms;
using System.Runtime.InteropServices;

public class HermesHotspot {
  public delegate IntPtr HookProc(int nCode, IntPtr wParam, IntPtr lParam);

  [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X; public int Y; }
  [StructLayout(LayoutKind.Sequential)] public struct MSLLHOOKSTRUCT {
    public POINT pt; public uint mouseData; public uint flags; public uint time; public IntPtr dwExtraInfo;
  }

  [DllImport("user32.dll", SetLastError=true)] static extern IntPtr SetWindowsHookEx(int idHook, HookProc lpfn, IntPtr hMod, uint dwThreadId);
  [DllImport("user32.dll")] static extern bool UnhookWindowsHookEx(IntPtr hhk);
  [DllImport("user32.dll")] static extern IntPtr CallNextHookEx(IntPtr hhk, int nCode, IntPtr wParam, IntPtr lParam);
  [DllImport("kernel32.dll", CharSet=CharSet.Auto)] static extern IntPtr GetModuleHandle(string lpModuleName);
  [DllImport("user32.dll")] static extern bool GetCursorPos(out POINT p);

  const int WH_MOUSE_LL = 14;
  const int WM_LBUTTONDOWN = 0x0201;

  static HookProc _proc;   // must stay alive
  static IntPtr _hook = IntPtr.Zero;
  public static int RX, RY, RW, RH;
  public static string TogglePath = "";
  public static string LogPath = "";

  static void Log(string s) {
    try { File.AppendAllText(LogPath, DateTime.Now.ToString("HH:mm:ss.fff") + " " + s + Environment.NewLine); } catch {}
  }

  static string Fire(string why) {
    try {
      if (File.Exists(TogglePath)) {
        Process.Start(new ProcessStartInfo("wscript.exe", "\"" + TogglePath + "\"") { UseShellExecute = false, CreateNoWindow = true });
        Log("FIRE (" + why + ")");
        return "fired";
      }
      Log("MISSING " + TogglePath);
      return "missing";
    } catch (Exception ex) { Log("err " + ex.Message); return "err"; }
  }

  // Cached by a background timer: NEVER enumerate processes inside the hook
  // callback. A low-level hook that takes >~300 ms is silently uninstalled.
  static volatile bool _ctRunning = false;
  static System.Threading.Timer _watch;

  static void RefreshCt() {
    try {
      Process[] ps = Process.GetProcessesByName("CodeTantra-SEA");
      _ctRunning = ps != null && ps.Length > 0;
    } catch { _ctRunning = false; }
  }

  static IntPtr Callback(int nCode, IntPtr wParam, IntPtr lParam) {
    try {
      if (nCode >= 0 && wParam.ToInt32() == WM_LBUTTONDOWN) {
        MSLLHOOKSTRUCT ms = (MSLLHOOKSTRUCT)Marshal.PtrToStructure(lParam, typeof(MSLLHOOKSTRUCT));
        int x = ms.pt.X, y = ms.pt.Y;
        if (x >= RX && x < RX + RW && y >= RY && y < RY + RH) {
          if (!_ctRunning) return CallNextHookEx(_hook, nCode, wParam, lParam);
          // Do the work off the hook thread so the callback returns instantly.
          System.Threading.ThreadPool.QueueUserWorkItem(delegate {
            Fire("hook " + x + "," + y);
          });
          return (IntPtr)1; // swallow so the app never sees it
        }
      }
    } catch {}
    return CallNextHookEx(_hook, nCode, wParam, lParam);
  }

  public static bool Install() {
    _proc = new HookProc(Callback);
    _hook = SetWindowsHookEx(WH_MOUSE_LL, _proc, GetModuleHandle(null), 0);
    RefreshCt();
    _watch = new System.Threading.Timer(delegate { RefreshCt(); }, null, 1500, 1500);
    Log(_hook == IntPtr.Zero ? "HOOK FAILED err=" + Marshal.GetLastWin32Error() : "hook installed rect=" + RX + "," + RY + " " + RW + "x" + RH);
    return _hook != IntPtr.Zero;
  }

  public static void Test() {
    POINT p; GetCursorPos(out p);
    Log("self-test cursor=" + p.X + "," + p.Y + " -> " + Fire("selftest"));
  }
}
"@

[HermesHotspot]::RX = 2246
[HermesHotspot]::RY = 1548
[HermesHotspot]::RW = 50
[HermesHotspot]::RH = 50
[HermesHotspot]::TogglePath = "D:\hermes\companion\ShowCompanion.vbs"
[HermesHotspot]::LogPath = "D:\hermes\workspace\test2\hermes_hotspot.log"

if ($args.Count -ge 4) {
  [HermesHotspot]::RX = [int]$args[0]
  [HermesHotspot]::RY = [int]$args[1]
  [HermesHotspot]::RW = [int]$args[2]
  [HermesHotspot]::RH = [int]$args[3]
}

if ($args.Count -ge 1 -and $args[0] -eq "selftest") { [HermesHotspot]::Test(); exit }

$ok = [HermesHotspot]::Install()
if (-not $ok) { Write-Output "HOOK INSTALL FAILED"; exit 1 }
Write-Output "hook up pid=$PID"
[System.Windows.Forms.Application]::Run((New-Object System.Windows.Forms.ApplicationContext))
