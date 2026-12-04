$mutex = New-Object System.Threading.Mutex($false, 'Local\HermesTileMutex')
if (-not $mutex.WaitOne(0)) { exit 0 }

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies "System.Windows.Forms","System.Drawing" -TypeDefinition @"
using System;
using System.IO;
using System.Diagnostics;
using System.Drawing;
using System.Windows.Forms;
using System.Runtime.InteropServices;

public class TileForm : Form {
  public static string TogglePath = "";
  public static string LogPath = "";
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int cx, int cy, uint f);
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();

  public TileForm() {
    FormBorderStyle = FormBorderStyle.None;
    StartPosition = FormStartPosition.Manual;
    TopMost = true;
    ShowInTaskbar = false;
    BackColor = Color.FromArgb(30, 30, 34);

    var btn = new Label();
    btn.Text = "H";
    btn.Dock = DockStyle.Fill;
        btn.BackColor = Color.FromArgb(30, 30, 34);
    btn.ForeColor = Color.FromArgb(235, 235, 240);
    btn.Font = new Font("Segoe UI", 14, FontStyle.Bold);
    btn.TextAlign = ContentAlignment.MiddleCenter;
    // no click handler: the global hook owns the trigger
    Controls.Add(btn);
  }
  protected override bool ShowWithoutActivation { get { return true; } }
  protected override CreateParams CreateParams {
    get {
      CreateParams cp = base.CreateParams;
      cp.ExStyle |= 0x08000000; // WS_EX_NOACTIVATE
      cp.ExStyle |= 0x00000080; // WS_EX_TOOLWINDOW
      return cp;
    }
  }
  static void Log(string s) {
    try { File.AppendAllText(LogPath, DateTime.Now.ToString("HH:mm:ss") + " " + s + Environment.NewLine); } catch {}
  }
  public void Fire() {
    Log("click");
    try {
      if (File.Exists(TogglePath)) {
        Process.Start(new ProcessStartInfo("wscript.exe", "\"" + TogglePath + "\"") { UseShellExecute = false, CreateNoWindow = true });
        Log("ran ToggleCompanion.vbs");
      } else { Log("MISSING " + TogglePath); }
    } catch (Exception ex) { Log("err " + ex.Message); }
  }
  public void KeepTop() {
    if (Handle == IntPtr.Zero) return;
    // drop then re-raise: a plain TOPMOST call is a no-op when already topmost
    SetWindowPos(Handle, new IntPtr(-2), 0, 0, 0, 0, 0x0003);
    SetWindowPos(Handle, new IntPtr(-1), 0, 0, 0, 0, 0x0003);
  }
}
"@

[TileForm]::SetProcessDPIAware()
[TileForm]::TogglePath = "D:\hermes\companion\ToggleCompanion.vbs"
[TileForm]::LogPath = "D:\hermes\workspace\test2\companion_button.log"

$b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
$size = 50
$f = New-Object TileForm
$f.Size = New-Object System.Drawing.Size($size, $size)
$f.Location = New-Object System.Drawing.Point(($b.Right - 262 - $size - 2), ($b.Bottom - $size - 2))
$f.Show()
$f.KeepTop()

"$(Get-Date -Format HH:mm:ss) tile5 up ${size}x${size} at $($f.Location.X),$($f.Location.Y) screen=$($b.Width)x$($b.Height) hwnd=$($f.Handle)" |
  Out-File "D:\hermes\workspace\test2\companion_button.log" -Append -Encoding utf8

$tick = 0
while ($true) {
  [System.Windows.Forms.Application]::DoEvents()
  Start-Sleep -Milliseconds 100
  $tick++
  try { $f.KeepTop() } catch {}
}
