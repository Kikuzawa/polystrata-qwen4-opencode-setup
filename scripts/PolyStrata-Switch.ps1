# PolyStrata server switch (non-interactive)
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File PolyStrata-Switch.ps1 status
#   powershell -NoProfile -ExecutionPolicy Bypass -File PolyStrata-Switch.ps1 use-xs
#   powershell -NoProfile -ExecutionPolicy Bypass -File PolyStrata-Switch.ps1 use-xl
# Output lines (machine-readable):
#   STATE=running CONFIG=XS PID=1234 | STATE=stopped
#   STATE=ok CONFIG=XL PID=... | STATE=error REASON=stop-failed|timeout

param(
    [ValidateSet('status', 'use-xs', 'use-xl')]
    [string]$Action = 'status',
    [int]$TimeoutSec = 240
)

$ErrorActionPreference = 'Stop'
$Port   = 8080
$Term   = 'C:\Users\Kikuzen\PolyStrata\terminal'
$Py     = Join-Path $Term '.venv\Scripts\python.exe'
$CfgXl  = Join-Path $Term 'strata-qwen4-q2kxl.json'
$CfgXs  = Join-Path $Term 'strata-qwen4-ud-iq2_xs.json'
$Url    = "http://127.0.0.1:$Port/v1/models"

function Get-ListenerPid {
    $c = Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($c) { return [int]$c.OwningProcess }
    return $null
}

function Get-ConfigOf([int]$ProcId) {
    $cl = (Get-CimInstance Win32_Process -Filter "ProcessId=$ProcId" -ErrorAction SilentlyContinue).CommandLine
    if (-not $cl) { return 'unknown' }
    if ($cl -match 'q2kxl')  { return 'XL' }
    if ($cl -match 'iq2_xs') { return 'XS' }
    return 'unknown'
}

function Test-Up {
    try {
        $null = Invoke-WebRequest -Uri $Url -UseBasicParsing -TimeoutSec 3
        return $true
    } catch {
        # Any HTTP answer (even 4xx/5xx) means the server process is alive
        if ($_.Exception.Response) { return $true }
        return $false
    }
}

function Wait-Up([int]$Seconds) {
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    while ($sw.Elapsed.TotalSeconds -lt $Seconds) {
        if (Test-Up) { return $true }
        Start-Sleep -Seconds 2
    }
    return $false
}

function Stop-Server {
    $p = Get-ListenerPid
    if (-not $p) { return $true }
    taskkill /F /PID $p 2>&1 | Out-Null
    for ($i = 0; $i -lt 15; $i++) {
        if (-not (Get-ListenerPid)) { return $true }
        Start-Sleep -Seconds 1
    }
    return $false
}

function Start-Server([string]$Cfg) {
    Start-Process -FilePath $Py `
        -ArgumentList 'serve\server.py', '--engine', 'strata', '--config', $Cfg, '--port', "$Port" `
        -WorkingDirectory $Term -WindowStyle Minimized
}

if ($Action -eq 'status') {
    $p = Get-ListenerPid
    if ($p) {
        Write-Output "STATE=running CONFIG=$(Get-ConfigOf $p) PID=$p"
    } else {
        Write-Output 'STATE=stopped'
    }
    exit 0
}

# use-xs / use-xl
$target = if ($Action -eq 'use-xs') { 'XS' } else { 'XL' }
$cfg    = if ($target -eq 'XS') { $CfgXs } else { $CfgXl }

$p = Get-ListenerPid
if ($p) {
    $cur = Get-ConfigOf $p
    if ($cur -eq $target) {
        Write-Output "STATE=ok CONFIG=$target PID=$p"
        exit 0
    }
    Write-Output "ACTION=stopping PID=$p CURRENT=$cur"
    if (-not (Stop-Server)) {
        Write-Output 'STATE=error REASON=stop-failed'
        exit 1
    }
}

Write-Output "ACTION=starting CONFIG=$target"
Start-Server $cfg
if (Wait-Up $TimeoutSec) {
    $p2 = Get-ListenerPid
    Write-Output "STATE=ok CONFIG=$target PID=$p2"
    exit 0
}
Write-Output 'STATE=error REASON=timeout'
exit 1
