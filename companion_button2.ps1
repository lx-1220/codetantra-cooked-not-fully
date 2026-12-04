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
      cp.ExStyle |= 0x08000000; // WS_EX_NOACTIVATE - click must not steal focus
      cp.ExStyle |= 0x00000080; // WS_EX_TOOLWINDOW - keep out of alt-tab
      return cp;
    }
  }
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int cx, int cy, uint f);
  public void KeepTop() { SetWindowPos(this.Handle, new IntPtr(-1), 0,0,0,0, 0x0003); }
}
"@

$log = "D:\hermes\workspace\test2\companion_button.log"
function Log($m) { "$(Get-Date -Format HH:mm:ss) $m" | Out-File $log -Append -Encoding utf8 }

$TOGGLE = "D:\hermes\companion\ToggleCompanion.vbs"
$b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds

# toolbar occupies the bottom-right ~210x42; sit immediately left of it, same 50px tile size
$size = 50
$x = $b.Right - 210 - $size - 4
$y = $b.Bottom - $size - 4

$f = New-Object NoActivateForm
$f.FormBorderStyle = 'None'
$f.StartPosition = 'Manual'
$f.TopMost = $true
$f.ShowInTaskbar = $false
$f.BackColor = [System.Drawing.Color]::FromArgb(30,30,34)
$f.Size = New-Object System.Drawing.Size($size, $size)
$f.Location = New-Object System.Drawing.Point($x, $y)

$btn = New-Object System.Windows.Forms.Button
$btn.Text = "H"
$btn.FlatStyle = 'Flat'
$btn.FlatAppearance.BorderSize = 0
$btn.BackColor = [System.Drawing.Color]::FromArgb(30,30,34)
$btn.ForeColor = [System.Drawing.Color]::FromArgb(230,230,235)
$btn.Font = New-Object System.Drawing.Font("Segoe UI", 13, [System.Drawing.FontStyle]::Bold)
$btn.Dock = 'Fill'
$btn.TabStop = $false
$f.Controls.Add($btn)

$tip = New-Object System.Windows.Forms.ToolTip
$tip.SetToolTip($btn, "Hermes Companion (Alt+I)")

$btn.Add_Click({
  try {
    if (Test-Path $TOGGLE) {
      Start-Process -FilePath "$env:SystemRoot\System32\wscript.exe" -ArgumentList ('"' + $TOGGLE + '"')
      Log "ran ToggleCompanion.vbs"
    } else {
      Log "MISSING $TOGGLE"
    }
  } catch { Log ("error " + $_.Exception.Message) }
})

$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 1000
$timer.Add_Tick({ try { $f.KeepTop() } catch {} })
$timer.Start()

Log ("tile up " + $size + "x" + $size + " at " + $x + "," + $y)
[System.Windows.Forms.Application]::Run($f)
