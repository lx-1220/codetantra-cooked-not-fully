$out = "D:\hermes\workspace\test2\lockwatch.log"
"start $(Get-Date -Format HH:mm:ss)" | Out-File $out -Encoding utf8
$last = ""
for ($i = 0; $i -lt 150; $i++) {
  $wk = (Get-Process WinKeyServer -ErrorAction SilentlyContinue | Measure-Object).Count
  $nb = (Get-Process nbdy -ErrorAction SilentlyContinue | Measure-Object).Count
  $mb = (Get-Process menubar -ErrorAction SilentlyContinue | Measure-Object).Count
  $app = (Get-Process | Where-Object { $_.ProcessName -like '*CodeTantra*' } | Measure-Object).Count
  $state = "wk=$wk nbdy=$nb menubar=$mb app=$app"
  if ($state -ne $last) {
    "$(Get-Date -Format HH:mm:ss) $state" | Out-File $out -Append -Encoding utf8
    $last = $state
  }
  Start-Sleep -Seconds 1
}
"end $(Get-Date -Format HH:mm:ss) last=$last" | Out-File $out -Append -Encoding utf8
