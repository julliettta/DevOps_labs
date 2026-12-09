$ErrorActionPreference = 'Stop'
$checks = @(
    @{Name='Public page'; Path='/'; Before='200'; After='200'},
    @{Name='Directory listing'; Path='/files/'; Before='200'; After='403'},
    @{Name='Restricted page'; Path='/admin/'; Before='200'; After='403'},
    @{Name='Demo backup'; Path='/demo-backup.txt'; Before='200'; After='404'}
)
foreach ($c in $checks) {
    $before = curl.exe -sS -o NUL -w '%{http_code}' "http://127.0.0.1:8082$($c.Path)"
    if ($LASTEXITCODE -ne 0) { throw 'Before server unavailable' }
    $after = curl.exe -sS -o NUL -w '%{http_code}' "http://127.0.0.1:8083$($c.Path)"
    if ($LASTEXITCODE -ne 0) { throw 'After server unavailable' }
    $result = if ($before -eq $c.Before -and $after -eq $c.After) {'PASS'} else {'CHECK'}
    Write-Output ("{0}: {1} -> {2} [{3}]" -f $c.Name,$before,$after,$result)
}
