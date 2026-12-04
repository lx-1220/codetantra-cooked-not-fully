param([int]$TickMs = 500)
Add-Type -AssemblyName System.Windows.Forms
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class CTK {
  [DllImport("user32.dll")] public static extern bool RegisterHotKey(IntPtr hWnd, int id, uint fsModifiers, uint vk);
  [DllImport("user32.dll")] public static extern bool UnregisterHotKey(IntPtr hWnd, int id);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
}
"@

Add-Type -ReferencedAssemblies "System.Windows.Forms","System.Drawing" -TypeDefinition @"
using System;
using System.Windows.Forms;
using System.Runtime.InteropServices;
public static class CTCore {
  public static bool Locked = false;
  public static Action OnToggle;
  public static Action OnPaste;
  public static void Toggle() { Locked = !Locked; if (OnToggle != null) OnToggle(); }
  public static void PasteClipboard() { if (OnPaste != null) OnPaste(); }
}
public static class CTHook {
  private delegate IntPtr Proc(int nCode, IntPtr wParam, IntPtr lParam);
  [DllImport("user32.dll", SetLastError=true)] static extern IntPtr SetWindowsHookEx(int idHook, Proc lpfn, IntPtr hMod, uint dwThreadId);
  [DllImport("user32.dll")] static extern bool UnhookWindowsHookEx(IntPtr hhk);
  [DllImport("user32.dll")] static extern IntPtr CallNextHookEx(IntPtr hhk, int nCode, IntPtr wParam, IntPtr lParam);
  [DllImport("kernel32.dll")] static extern IntPtr GetModuleHandle(string name);
  static IntPtr id = IntPtr.Zero;
  static Proc cb = Hook;
  static IntPtr Hook(int nCode, IntPtr wParam, IntPtr lParam) {
    if (nCode >= 0) {
      int vk = Marshal.ReadInt32(lParam);
      if (vk == 0x5B || vk == 0x5C) return (IntPtr)1;
    }
    return CallNextHookEx(id, nCode, wParam, lParam);
  }
  public static bool Enable() {
    if (id != IntPtr.Zero) return true;
    id = SetWindowsHookEx(13, cb, GetModuleHandle(null), 0);
    return id != IntPtr.Zero;
  }
  public static void Disable() {
    if (id != IntPtr.Zero) { UnhookWindowsHookEx(id); id = IntPtr.Zero; }
  }
}
public class CTForm : Form {
  protected override void WndProc(ref Message m) {
    base.WndProc(ref m);
    if (m.Msg == 0x0312) {
      int id = m.WParam.ToInt32();
      if (id == 9001) { CTCore.Toggle(); }
      if (id == 9002) { CTCore.PasteClipboard(); }
      if (id == 9003) { CTCore.Toggle(); }
    }
  }
}
"@

$MOD_CONTROL = 0x0002
$MOD_SHIFT   = 0x0004
$MOD_ALT     = 0x0001
$VK_Z        = 0x5A
$VK_V        = 0x56
$HWND_NOTOPMOST = [IntPtr](-2)
$SWP = 0x0003
$LOG = "D:\hermes\workspace\test2\ext_tool.log"

function Find-CtWindow {
  $procs = Get-Process | Where-Object { $_.ProcessName -like '*CodeTantra*' -and $_.MainWindowHandle -ne 0 }
  if ($procs) { return $procs[0].MainWindowHandle } else { return [IntPtr]::Zero }
}

function Kill-Blockers {
  foreach ($n in @('WinKeyServer','nbdy','menubar')) {
    $p = Get-Process -Name $n -ErrorAction SilentlyContinue
    if ($p) { $p | ForEach-Object { try { $_.Kill() } catch {} } }
  }
}

function Strip-Topmost {
  $h = Find-CtWindow
  if ($h -ne [IntPtr]::Zero) { [void][CTK]::SetWindowPos($h, $HWND_NOTOPMOST, 0,0,0,0, $SWP) }
}

function Escape-SendKeys([string]$s) {
  $sb = New-Object System.Text.StringBuilder
  foreach ($ch in $s.ToCharArray()) {
    if ('+^%~(){}[]'.Contains([string]$ch)) { [void]$sb.Append('{').Append($ch).Append('}') }
    elseif ($ch -eq "`n") { [void]$sb.Append('{ENTER}') }
    elseif ($ch -eq "`t") { [void]$sb.Append('{TAB}') }
    else { [void]$sb.Append($ch) }
  }
  return $sb.ToString()
}

[CTCore]::OnToggle = {
  if ([CTCore]::Locked) { $hooked = [CTHook]::Enable() } else { [CTHook]::Disable(); $hooked = "off" }
  $state = if ([CTCore]::Locked) { "LOCKED" } else { "UNLOCKED" }
  "$(Get-Date -Format HH:mm:ss) mode=$state winhook=$hooked" | Out-File $LOG -Append -Encoding utf8
}.GetNewClosure()

[CTCore]::OnPaste = {
  try {
    $txt = Get-Clipboard -Raw
    if ($txt) { [System.Windows.Forms.SendKeys]::SendWait((Escape-SendKeys $txt)) }
  } catch {}
}.GetNewClosure()

$f = New-Object CTForm
$f.ShowInTaskbar = $false
$f.Opacity = 0
$f.WindowState = 'Minimized'
$f.Text = "CT external"

$okZ = [CTK]::RegisterHotKey($f.Handle, 9001, $MOD_CONTROL, $VK_Z)
$okV = [CTK]::RegisterHotKey($f.Handle, 9002, ($MOD_CONTROL -bor $MOD_SHIFT), $VK_V)
$okA = [CTK]::RegisterHotKey($f.Handle, 9003, ($MOD_CONTROL -bor $MOD_ALT), 0x20)

$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = $TickMs
$timer.Add_Tick({
  if (-not [CTCore]::Locked) {
    Kill-Blockers
    Strip-Topmost
  }
})
$timer.Start()

"$(Get-Date -Format HH:mm:ss) started ctrlZ=$okZ ctrlShiftV=$okV ctrlAltSpace=$okA" | Out-File $LOG -Append -Encoding utf8
[System.Windows.Forms.Application]::Run($f)
