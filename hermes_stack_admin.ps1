# Hermes companion stack - single elevated launcher.
# Runs the mouse hotspot, companion keeper, topmost stripper and visual tile
# all at Administrator level, so they can manipulate an elevated CodeTantra
# window (UIPI blocks that from a normal-integrity process).
$ErrorActionPreference = 'SilentlyContinue'

$root    = 'D:\hermes\workspace\test2'
$status  = Join-Path $root 'stack_status.txt'

# --- self-elevate -----------------------------------------------------------
$id = [Security.Principal.WindowsIdentity]::GetCurrent()
$pr = New-Object Security.Principal.WindowsPrincipal($id)
if (-not $pr.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList @(
        '-NoProfile','-ExecutionPolicy','Bypass','-File',('"' + $PSCommandPath + '"')
    )
    exit
}

function Write-Status([string]$m) {
    Add-Content -Path $status -Value ("{0} {1}" -f (Get-Date -Format 'HH:mm:ss'), $m)
}

# --- stop any previous (non-elevated or stale) instances --------------------
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" |
    Where-Object { $_.CommandLine -and (
        $_.CommandLine -like '*hermes_hotspot.ps1*' -or
        $_.CommandLine -like '*companion_keeper.ps1*' -or
        $_.CommandLine -like '*strip_topmost.ps1*' -or
        $_.CommandLine -like '*companion_button5.ps1*') } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Milliseconds 800

Write-Status "=== elevated stack start (user=$($id.Name)) ==="

# --- launch components (hidden consoles, own message pumps) ----------------
$components = @(
    @{ Name = 'strip';  Args = @('-NoProfile','-ExecutionPolicy','Bypass','-File', "$root\strip_topmost.ps1", '-TickMs','300') },
    @{ Name = 'keeper'; Args = @('-NoProfile','-ExecutionPolicy','Bypass','-File', "$root\companion_keeper.ps1") },
    @{ Name = 'tile';   Args = @('-NoProfile','-ExecutionPolicy','Bypass','-File', "$root\companion_button5.ps1") },
    @{ Name = 'hook';   Args = @('-NoProfile','-ExecutionPolicy','Bypass','-File', "$root\hermes_hotspot.ps1") }
)

foreach ($c in $components) {
    $p = Start-Process -FilePath 'powershell.exe' -ArgumentList $c.Args -WindowStyle Hidden -PassThru
    Write-Status ("started " + $c.Name + " pid=" + $p.Id)
    Start-Sleep -Milliseconds 700
}

Start-Sleep -Seconds 2
Write-Status "stack ready"
exit 0
