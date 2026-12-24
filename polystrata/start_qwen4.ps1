param(
    [int]$Port = 8080,
    [int]$WaitSeconds = 600,
    [switch]$NoWait
)

# Start the local Qwen4-35B-A3B server (PolyStrata) on 127.0.0.1:$Port
$root    = 'C:\Users\Kikuzen\PolyStrata'
$py      = Join-Path $root 'terminal\.venv\Scripts\python.exe'
$cfg     = Join-Path $root 'terminal\strata-qwen4-ud-iq2_xs.json'
$pidFile = Join-Path $root 'server.pid'
$out     = Join-Path $root 'server.out'
$err     = Join-Path $root 'server.err'
$baseUrl = "http://127.0.0.1:$Port"

function Test-Health {
    try {
        $r = Invoke-WebRequest -Uri "$baseUrl/health" -TimeoutSec 2 -UseBasicParsing
        return ($r.StatusCode -eq 200)
    } catch { return $false }
}

if (Test-Health) {
    Write-Host "Qwen4 server is already running: $baseUrl"
    exit 0
}

if (Test-Path $out) { Move-Item $out "$out.prev" -Force }
if (Test-Path $err) { Move-Item $err "$err.prev" -Force }

$p = Start-Process -FilePath $py `
    -ArgumentList @('serve\server.py', '--engine', 'strata', '--config', $cfg, '--port', "$Port") `
    -WorkingDirectory (Join-Path $root 'terminal') `
    -RedirectStandardOutput $out `
    -RedirectStandardError $err `
    -WindowStyle Hidden -PassThru

Set-Content -Path $pidFile -Value $p.Id
Write-Host "Started server PID $($p.Id) on $baseUrl. Loading the model (1-3 minutes)..."

if ($NoWait) { exit 0 }

$deadline = (Get-Date).AddSeconds($WaitSeconds)
while ((Get-Date) -lt $deadline) {
    if ($p.HasExited) {
        Write-Host "Server exited early, code $($p.ExitCode). Log tail:"
        Get-Content $out -Tail 25 -ErrorAction SilentlyContinue
        Get-Content $err -Tail 15 -ErrorAction SilentlyContinue
        exit 1
    }
    if (Test-Health) {
        Write-Host "Ready: $baseUrl/v1"
        try {
            $m = Invoke-RestMethod -Uri "$baseUrl/v1/models" -TimeoutSec 5
            foreach ($item in $m.data) {
                Write-Host ("model: {0}   context: {1}" -f $item.id, $item.max_model_len)
            }
        } catch { }
        try {
            nvidia-smi --query-gpu=memory.used,memory.free --format=csv,noheader | ForEach-Object { Write-Host "VRAM: $_" }
        } catch { }
        exit 0
    }
    Start-Sleep -Seconds 5
}

Write-Host "Timed out after $WaitSeconds s. Log tail:"
Get-Content $out -Tail 25 -ErrorAction SilentlyContinue
Get-Content $err -Tail 15 -ErrorAction SilentlyContinue
exit 1
