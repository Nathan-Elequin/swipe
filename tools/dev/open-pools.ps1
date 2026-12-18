# Opens the pool pyramids in Zen. Starts the local writer on 127.0.0.1:8767 if it is not already up.
$ErrorActionPreference = "Stop"
$repo = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
Set-Location $repo
$url = "http://127.0.0.1:8767/pools.html"

function Test-Pools {
    try {
        Invoke-WebRequest -Uri "http://127.0.0.1:8767/api/health" -UseBasicParsing -TimeoutSec 2 | Out-Null
        return $true
    } catch {
        return $false
    }
}

if (-not (Test-Pools)) {
    Start-Process -FilePath "py" -ArgumentList @("-3", "tools/buckets_editor_server.py") -WorkingDirectory $repo -WindowStyle Hidden
    $ok = $false
    for ($i = 0; $i -lt 24; $i++) {
        Start-Sleep -Milliseconds 250
        if (Test-Pools) { $ok = $true; break }
    }
    if (-not $ok) {
        Write-Error "Pools server did not start on $url"
        exit 1
    }
}

$zen = "C:\Program Files\Zen Browser\zen.exe"
if (Test-Path $zen) {
    Start-Process $zen $url
} else {
    Start-Process $url
}
Write-Host "Pools $url"
exit 0
