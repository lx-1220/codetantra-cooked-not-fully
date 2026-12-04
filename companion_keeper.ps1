# Keeps the Hermes Companion window above the exam app whenever it is visible.
# Only re-asserts TOPMOST (never steals focus), so typing/clicking is unaffected.
$ErrorActionPreference = 'SilentlyContinue'

$mutex = New-Object System.Threading.Mutex($false, 'Local\HermesCompanionTopMutex')
if (-not $mutex.WaitOne(0)) { exit 0 }

$profileDir = Join-Path (Join-Path $env:LOCALAPPDATA 'HermesCompanion') 'edge-profile'
$logFile    = Join-Path (Join-Path $env:LOCALAPPDATA 'HermesCompanion') 'top.log'

function Log([string]$m) {
    try { Add-Content -Path $logFile -Value ("{0} {1}" -f (Get-Date -Format 'HH:mm:ss'), $m) } catch {}
}

Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text;
public static class K {
    public delegate bool EnumProc(IntPtr h, IntPtr l);
    [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc cb, IntPtr l);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
    [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
    [DllImport("user32.dll")] static extern int GetWindowTextLength(IntPtr h);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);

    public static IntPtr FindVisible(int[] pids) {
        HashSet<uint> want = new HashSet<uint>();
        foreach (int p in pids) want.Add((uint)p);
        IntPtr found = IntPtr.Zero;
        EnumWindows(delegate(IntPtr h, IntPtr l) {
            uint pid; GetWindowThreadProcessId(h, out pid);
            if (!want.Contains(pid)) return true;
            if (GetWindowTextLength(h) == 0) return true;
            StringBuilder sb = new StringBuilder(256);
            GetClassName(h, sb, sb.Capacity);
            if (sb.ToString() != "Chrome_WidgetWin_1") return true;
            if (IsWindowVisible(h)) { found = h; return false; }
            return true;
        }, IntPtr.Zero);
        return found;
    }
    public static void Raise(IntPtr h) {
        // plain z-order raise; the companion app itself clears WS_EX_TOPMOST,
        // so asking for TOPMOST here just gets undone again
        SetWindowPos(h, IntPtr.Zero, 0, 0, 0, 0, 0x0001 | 0x0002 | 0x0010); // HWND_TOP | NOSIZE | NOMOVE | NOACTIVATE
    }
}
'@ -Language CSharp

Log "keeper started"
$lastState = ""
while ($true) {
    $pids = @(Get-CimInstance Win32_Process -Filter "Name='msedge.exe'" -ErrorAction SilentlyContinue |
              Where-Object { $_.CommandLine -and $_.CommandLine.IndexOf($profileDir, [StringComparison]::OrdinalIgnoreCase) -ge 0 } |
              ForEach-Object { [int]$_.ProcessId })
    if ($pids.Count -gt 0) {
        $h = [K]::FindVisible([int[]]$pids)
        if ($h -ne [IntPtr]::Zero) {
            [K]::Raise($h)
            if ($lastState -ne "raised") { Log ("raising hwnd=" + $h); $lastState = "raised" }
        } elseif ($lastState -ne "hidden") { Log "companion hidden - idle"; $lastState = "hidden" }
    } elseif ($lastState -ne "none") { Log "no companion edge process"; $lastState = "none" }
    Start-Sleep -Milliseconds 400
}
