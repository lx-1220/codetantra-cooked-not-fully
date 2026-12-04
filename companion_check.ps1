$procs = Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -like '*hermes-companion.ps1*' }
if ($procs) {
  Write-Output ("ALREADY RUNNING pid=" + (($procs | ForEach-Object { $_.ProcessId }) -join ','))
} else {
  Write-Output "NOT RUNNING"
}
Write-Output ("vbs exists: " + (Test-Path 'D:\hermes\companion\HermesCompanion.vbs'))
Write-Output ("ps1 exists: " + (Test-Path 'D:\hermes\companion\hermes-companion.ps1'))
$edge = Get-CimInstance Win32_Process -Filter "Name='msedge.exe'" | Where-Object { $_.CommandLine -like '*HermesCompanion\edge-profile*' }
Write-Output ("edge companion procs: " + (@($edge).Count))
