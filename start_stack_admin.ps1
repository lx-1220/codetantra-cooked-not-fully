# Elevated launcher: starts the exam app AND the helper stack at admin level.
# A non-elevated stripper cannot touch an elevated window (UIPI), so all of it must be elevated.
$ErrorActionPreference = 'SilentlyContinue'
$dir = 'D:\hermes\workspace\test2'
$log = Join-Path $dir 'admin_stack.log'

$id = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = New-Object Security.Principal.WindowsPrincipal($id)
$elevated = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
"$(Get-Date -Format HH:mm:ss) launcher elevated=$elevated user=$($id.Name)" | Out-File $log -Append -Encoding utf8

if (-not $elevated) {
    "NOT ELEVATED - aborting so it runs as admin" | Out-File $log -Append -Encoding utf8
    Write-Output 'not elevated'
    exit 1
}

function Start-Hidden([string]$script, [string[]]$extra) {
    $a = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', (Join-Path $dir $script)) + $extra
    Start-Process -FilePath 'powershell.exe' -ArgumentList $a -WindowStyle Hidden
    "$(Get-Date -Format HH:mm:ss) started $script $($extra -join ' ')" | Out-File $log -Append -Encoding utf8
}

Start-Hidden 'hermes_hotspot.ps1' @()
Start-Sleep -Milliseconds 700
Start-Hidden 'strip_topmost.ps1' @('-TickMs', '300')
Start-Sleep -Milliseconds 700
Start-Hidden 'companion_keeper.ps1' @()
Start-Sleep -Seconds 2

$exe = Join-Path $dir 'program_experiment\codetantra-sea\CodeTantra-SEA.exe'
Start-Process -FilePath $exe
"$(Get-Date -Format HH:mm:ss) launched app $exe" | Out-File $log -Append -Encoding utf8
Write-Output 'stack started elevated'
