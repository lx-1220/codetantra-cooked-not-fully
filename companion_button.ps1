Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies "System.Windows.Forms","System.Drawing" -TypeDefinition @"
using System;
using System.Windows.Forms;
using System.Runtime.InteropServices;

public class NoActivateForm : Form {
  protected override bool ShowWithoutActivation { get { return true; } }
  protected override CreateParams CreateParams {
    get {
      CreateParams cp = base.CreateParams;
      cp.ExStyle |= 0x08000000; // WS_EX_NOACTIVATE
      cp.ExStyle |= 0x00000080; // WS_EX_TOOLWINDOW
      return cp;
    }
  }
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int cx, int cy, uint f);
  public void KeepTop() { SetWindowPos(this.Handle, new IntPtr(-1), 0,0,0,0, 0x0003); } // HWND_TOPMOST
}

public class CG {
  [DllImport("user32.dll")] public static extern void keybd_event(byte bVk, byte bScan, uint dwFlags, UIntPtr extra);
  public static void AltI() {
    keybd_event(0x12,0,0,UIntPtr.Zero);
    System.Threading.Thread.Sleep(40);
    keybd_event(0x49,0,0,UIntPtr.Zero);
    System.Threading.Thread.Sleep(40);
    keybd_event(0x49,0,2,UIntPtr.Zero);
    System.Threading.Thread.Sleep(40);
    keybd_event(0x12,0,2,UIntPtr.Zero);
  }
}
"@

$log = "D:\hermes\workspace\test2\companion_button.log"
function Log($m) { "$(Get-Date -Format HH:mm:ss) $m" | Out-File $log -Append -Encoding utf8 }

function CompanionRunning {
  $p = Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -like '*hermes-companion.ps1*' }
  return [bool]$p
}

$b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
$w = 132; $h = 50
$f = New-Object NoActivateForm
$f.FormBorderStyle = 'None'
$f.StartPosition = 'Manual'
$f.TopMost = $true
$f.ShowInTaskbar = $false
$f.BackColor = [System.Drawing.Color]::FromArgb(24,24,28)
$f.Size = New-Object System.Drawing.Size($w, $h)
$f.Location = New-Object System.Drawing.Point(($b.Right - 262 - $w - 8), ($b.Bottom - $h - 4))

$btn = New-Object System.Windows.Forms.Button
$btn.Text = "Hermes"
$btn.FlatStyle = 'Flat'
$btn.FlatAppearance.BorderColor = [System.Drawing.Color]::FromArgb(70,130,180)
$btn.BackColor = [System.Drawing.Color]::FromArgb(32,34,40)
$btn.ForeColor = [System.Drawing.Color]::White
$btn.Font = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)
$btn.Dock = 'Fill'
$f.Controls.Add($btn)

$btn.Add_Click({
  if (CompanionRunning) {
    [CG]::AltI()
    Log "toggle (Alt+I) - already running"
  } else {
    Start-Process -FilePath "$env:SystemRoot\System32\wscript.exe" -ArgumentList '"D:\hermes\companion\HermesCompanion.vbs"'
    Log "started companion"
  }
})

$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 1000
$timer.Add_Tick({ try { $f.KeepTop() } catch {} })
$timer.Start()

Log ("button up at " + $f.Location.X + "," + $f.Location.Y)
[System.Windows.Forms.Application]::Run($f)
