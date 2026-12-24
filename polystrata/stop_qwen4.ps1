# Stop the local Qwen4-35B-A3B server (PolyStrata) on 127.0.0.1:8080
$root    = 'C:\Users\Kikuzen\PolyStrata'
$pidFile = Join-Path $root 'server.pid'

$targets = @()

if (Test-Path $pidFile) {
    $procId = [int](Get-Content $pidFile -ErrorAction SilentlyContinue | Select-Object -First 1)
    if (Get-Process -Id $procId -ErrorAction SilentlyContinue) { $targets += $procId }
}

try {
    Get-NetTCPConnection -LocalPort 8080 -State Listen -ErrorAction Stop |
        ForEach-Object { $targets += [int]$_.OwningProcess }
} catch { }

$targets = $targets | Sort-Object -Unique

if (-not $targets) {
    Write-Host 'Qwen4 server is not running.'
} else {
    foreach ($procId in $targets) {
        Write-Host "Stopping PID $procId (process tree)..."
        taskkill /PID $procId /T /F 2>$null | Out-Null
    }
}

# the engine is a child of the server; catch leftovers by config name
Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -eq 'strata-poly.exe' -and $_.CommandLine -match 'strata-qwen4-ud-iq2_xs' } |
    ForEach-Object {
        Write-Host "Stopping engine PID $($_.ProcessId)..."
        taskkill /PID $_.ProcessId /T /F 2>$null | Out-Null
    }

Remove-Item $pidFile -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2

try {
    Invoke-WebRequest -Uri 'http://127.0.0.1:8080/health' -TimeoutSec 2 -UseBasicParsing | Out-Null
    Write-Host 'WARNING: port 8080 still answers.'
} catch {
    Write-Host 'Stopped: port 8080 is free.'
}
