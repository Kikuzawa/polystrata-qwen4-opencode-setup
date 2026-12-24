param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('speed', 'quality')]
    [string]$Mode,
    [int]$WaitSeconds = 240
)

# Switch the active PolyStrata Qwen4 engine between IQ2_XS (speed) and Q2_K_XL (quality).
# Model ID stays qwen4-35b-a3b-ud-iq2_xs so OpenCode needs no changes.
$ErrorActionPreference = 'Stop'
$root = 'C:\Users\Kikuzen\PolyStrata'
$active = Join-Path $root 'terminal\strata-qwen4-ud-iq2_xs.json'
$source = switch ($Mode) {
    'speed'  { Join-Path $root 'terminal\strata-qwen4-ud-iq2_xs-speed.json' }
    'quality' { Join-Path $root 'terminal\strata-qwen4-q2kxl.json' }
}
if (-not (Test-Path $source)) { throw "Missing config: $source" }
$targetShard = if ($Mode -eq 'quality') {
    'C:\Users\Kikuzen\PolyStrata-data\models\qwen4-Q2_K_XL\Qwen4-35B-A3B-UD-Q2_K_XL-00001-of-00002.gguf'
} else {
    'C:\Users\Kikuzen\PolyStrata-data\models\qwen4-UD-IQ2_XS\Qwen4-35B-A3B-UD-IQ2_XS-00001-of-00002.gguf'
}
if (-not (Test-Path $targetShard)) { throw "Missing model shard: $targetShard" }

$stamp = Get-Date -Format yyyyMMdd-HHmmss
Copy-Item $active "$active.bak-$stamp" -Force
Copy-Item $source $active -Force
Write-Host "Active config set to $Mode (backup: $active.bak-$stamp)"

& cmd /c (Join-Path $root 'stop_qwen4.bat')
if ($LASTEXITCODE -ne 0) { throw 'stop_qwen4.bat failed' }
& (Join-Path $root 'start_qwen4.ps1') -WaitSeconds $WaitSeconds
if ($LASTEXITCODE -ne 0) { throw 'start_qwen4.ps1 failed' }

$h = Invoke-RestMethod -Uri 'http://127.0.0.1:8080/health' -TimeoutSec 5
Write-Host ("Mode={0} health={1} images={2} context={3}" -f $Mode, $h.status, $h.images, $h.max_context)
