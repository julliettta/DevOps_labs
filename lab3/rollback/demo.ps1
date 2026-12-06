param([Parameter(Mandatory=$true)][ValidateSet('prepare','break','rollback','status','stop')][string]$Action)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
Set-Location $root
$compose = 'lab3/rollback/compose.yml'
$env:ROLLBACK_IMAGE = 'notes-rollback:v1'
$url = 'http://127.0.0.1:8081/api/health'
function Run-Docker {
    & docker @args
    if ($LASTEXITCODE -ne 0) { throw "Docker failed (exit $LASTEXITCODE): $args" }
}
function DC { Run-Docker compose -p lab3rollback -f $compose @args }
function Probe([string]$Expected) {
    $tmp = [System.IO.Path]::GetTempFileName()
    try {
        for ($i=0; $i -lt 45; $i++) {
            $code = & curl.exe -s --max-time 2 -o $tmp -w '%{http_code}' $url
            if ($LASTEXITCODE -eq 0 -and $code -eq $Expected) {
                Write-Host "GET $url -> HTTP $code"
                Get-Content $tmp
                return
            }
            Start-Sleep -Seconds 1
        }
        throw "Expected HTTP $Expected, got $code"
    } finally { Remove-Item $tmp -ErrorAction SilentlyContinue }
}
switch ($Action) {
    'prepare' {
        Run-Docker build -t notes-rollback:v1 -f lab3/Dockerfile lab2/backend
        Run-Docker build -t notes-rollback:v2 -f lab3/rollback/Dockerfile.broken lab3/rollback
        Run-Docker image ls notes-rollback
        DC build frontend
        DC up -d --no-build --wait --wait-timeout 120
        DC ps
        Probe '200'
        Write-Host 'V1 deployed successfully. Open http://localhost:8081 and add a note.'
    }
    'break' {
        $env:ROLLBACK_IMAGE = 'notes-rollback:v2'
        Write-Host "Deploying $env:ROLLBACK_IMAGE (intentional regression)"
        DC up -d --no-build --no-deps --force-recreate backend
        Probe '503'
        DC ps
        Write-Host 'V2 failed the HTTP health check as expected.'
    }
    'rollback' {
        $watch = [System.Diagnostics.Stopwatch]::StartNew()
        Write-Host "Rolling back to $env:ROLLBACK_IMAGE (no build)"
        DC up -d --no-build --no-deps --force-recreate --wait --wait-timeout 120 backend
        Probe '200'
        $watch.Stop()
        Write-Host ('Rollback time: {0:F2} seconds' -f $watch.Elapsed.TotalSeconds)
        DC ps
        & curl.exe -fsS http://127.0.0.1:8081/api/notes
        if ($LASTEXITCODE -ne 0) { throw 'Notes check failed' }
        Write-Host ''
    }
    'status' { DC ps; Run-Docker image ls notes-rollback }
    'stop' { DC down }
}
