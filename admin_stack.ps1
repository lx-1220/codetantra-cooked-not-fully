# Starts the whole CodeTantra work stack ELEVATED, from a single UAC prompt.
# Elevated matters: a normal-integrity process cannot touch an elevated window
# (SetWindowPos / SetForegroundWindow are blocked by UIPI) and cannot kill
# WinKeyServer.exe.
$ErrorActionPreference = 'Continue'
$here = 'D:\hermes\workspace\test2'
$app  = Join-Path $here 'program_experiment\codetantra-sea\CodeTantra-SEA.exe'
$log  = Join-Path $here 'admin_stack.log'

function Log([string]$m) {
    Add-Content -Path $log -Value ('{0} {1}' -f (Get-Date -Format 'HH:mm:ss'), $m)
}

Log ('=== admin stack starting pid=' + $PID + ' ===')
$id = [Security.Principal.WindowsIdentity]::GetCurrent()
$pr = New-Object Security.Principal.WindowsPrincipal($id)
Log ('elevated=' + $pr.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator))

# 1) helpers, all as elevated children
foreach ($s in @('strip_topmost.ps1', 'hermes_hotspot.ps1', 'companion_keeper.ps1')) {
    $p = Join-Path $here $s
    if (Test-Path $p) {
        if ($s -eq 'strip_topmost.ps1') {
            Start-Process powershell -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File',"`"$p`"",'-TickMs','300') -WorkingDirectory $here -WindowStyle Hidden
        } else {
            Start-Process powershell -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File',"`"$p`"") -WorkingDirectory $here -WindowStyle Hidden
        }
        Log ('started ' + $s)
    } else { Log ('MISSING ' + $s) }
}

Start-Sleep -Milliseconds 800

# 2) the exam app itself, elevated
if (Test-Path $app) {
    Start-Process -FilePath $app -WorkingDirectory (Split-Path $app)
    Log 'started CodeTantra-SEA (elevated)'
} else { Log ('MISSING app: ' + $app) }

# 3) show the companion so it is already up in the corner system
Start-Sleep -Seconds 3
$show = 'D:\hermes\companion\ShowCompanion.vbs'
if (Test-Path $show) {
    Start-Process -FilePath "$env:SystemRoot\System32\wscript.exe" -ArgumentList ('"' + $show + '"')
    Log 'companion show requested'
}

Log '=== admin stack done ==='
