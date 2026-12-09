param([int]$Seconds=20,[int]$Workers=8)
$jobs = 1..$Workers | ForEach-Object { Start-Job -ArgumentList $Seconds -ScriptBlock { param($s) $end=(Get-Date).AddSeconds($s); $ok=0; $bad=0; while ((Get-Date) -lt $end) { try { $r=Invoke-WebRequest -UseBasicParsing http://127.0.0.1:8084/api/notes -TimeoutSec 3; if ($r.StatusCode -eq 200) {$ok++} else {$bad++} } catch {$bad++} }; [pscustomobject]@{OK=$ok;Failed=$bad} } }
$jobs | Wait-Job | Out-Null
$r=$jobs | Receive-Job
$r | Format-Table
Write-Host "Total OK: $(($r | Measure-Object OK -Sum).Sum); Failed: $(($r | Measure-Object Failed -Sum).Sum)"
$jobs | Remove-Job
