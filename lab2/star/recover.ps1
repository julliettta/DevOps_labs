$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$id = docker compose -p lab2star -f compose.yml ps -q db
if (!$id) { throw 'DB container not found' }
docker inspect --format 'Before: restart={{.RestartCount}} status={{.State.Status}}' $id
# Terminate PID 1 from inside the container, not via docker stop (manual stop suppresses restart policy).
docker exec -u postgres $id sh -c 'pg_ctl -D "$PGDATA" stop -m immediate -W'
$sw = [Diagnostics.Stopwatch]::StartNew()
for ($i=0; $i -lt 40; $i++) {
  $state = docker inspect --format '{{.RestartCount}} {{.State.Health.Status}}' $id
  $code = curl.exe -s -o NUL -w '%{http_code}' --max-time 3 http://127.0.0.1:8084/api/notes
  Write-Host "DB: $state; HTTP: $code"
  if ($state -match '^[1-9][0-9]* healthy$' -and $code -eq '200') { break }
  Start-Sleep -Seconds 1
}
$sw.Stop()
docker inspect --format 'After: restart={{.RestartCount}} status={{.State.Status}}' $id
curl.exe -fsS http://127.0.0.1:8084/api/notes
if ($LASTEXITCODE -ne 0 -or $state -notmatch '^[1-9][0-9]* healthy$') { throw 'Recovery not confirmed' }
Write-Host "Recovery observed after $($sw.Elapsed.TotalSeconds) seconds"
