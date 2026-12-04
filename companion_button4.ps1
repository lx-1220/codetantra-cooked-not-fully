Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies "System.Windows.Forms","System.Drawing" -TypeDefinition @"
using System;
using System.IO;
using System.Diagnostics;
using System.Drawing;
using System.Windows.Forms;
using System.Runtime.InteropServices;

public class HermesTile : Form {
  public static string TogglePath = "";
  public static string LogPath = "";
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int cx, int cy, uint f);
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();

  public HermesTile() {
    SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.UserPaint | ControlStyles.OptimizedDoubleBuffer, true);
    BackColor = Color.FromArgb(30, 30, 34);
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
  protected override void OnPaint(PaintEventArgs e) {
    var g = e.Graphics;
    g.Clear(BackColor);
    using (var p = new Pen(Color.FromArgb(64, 64, 74))) { g.DrawRectangle(p, 0, 0, Width - 1, Height - 1); }
    using (var b = new SolidBrush(Color.FromArgb(235, 235, 240)))
    using (var f = new Font("Segoe UI", 14, FontStyle.Bold)) {
      var s = "H";
      var sz = g.MeasureString(s, f);
      g.DrawString(s, f, b, (Width - sz.Width) / 2f, (Height - sz.Height) / 2f - 1f);
    }
  }
  protected override void WndProc(ref Message m) {
    if (m.Msg == 0x0201) { // WM_LBUTTONDOWN
      Log("click");
      try {
        if (File.Exists(TogglePath)) {
          Process.Start(new ProcessStartInfo("wscript.exe", "\"" + TogglePath + "\"") { UseShellExecute = false, CreateNoWindow = true });
          Log("ran ToggleCompanion.vbs");
        } else { Log("MISSING " + TogglePath); }
      } catch (Exception ex) { Log("err " + ex.Message); }
    }
    base.WndProc(ref m);
  }
  public void KeepTop() { SetWindowPos(Handle, new IntPtr(-1), 0, 0, 0, 0, 0x0003); }
}
"@

[HermesTile]::SetProcessDPIAware()
[HermesTile]::TogglePath = "D:\hermes\companion\ToggleCompanion.vbs"
[HermesTile]::LogPath = "D:\hermes\workspace\test2\companion_button.log"

$b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
$size = 50
$x = $b.Right - 262 - $size - 2
$y = $b.Bottom - $size - 2

$t = New-Object HermesTile
$t.FormBorderStyle = 'None'
$t.StartPosition = 'Manual'
$t.TopMost = $true
$t.ShowInTaskbar = $false
$t.Size = New-Object System.Drawing.Size($size, $size)
$t.Location = New-Object System.Drawing.Point($x, $y)

$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 1000
$timer.Add_Tick({ try { $t.KeepTop() } catch {} })
$timer.Start()

"$(Get-Date -Format HH:mm:ss) tile4 up ${size}x${size} at $x,$y screen=$($b.Width)x$($b.Height)" | Out-File "D:\hermes\workspace\test2\companion_button.log" -Append -Encoding utf8
[System.Windows.Forms.Application]::Run($t)
