param(
    [int]$Seconds = 540
)

$ErrorActionPreference = 'Continue'
$dir = 'C:\Users\Kikuzen\PolyStrata-data\models\qwen4-Q2_K_XL'
$out = Join-Path $dir 'Qwen4-35B-A3B-UD-Q2_K_XL-00001-of-00002.gguf'
$shard2 = 'C:\Users\Kikuzen\PolyStrata-data\models\qwen4-UD-IQ2_XS\Qwen4-35B-A3B-UD-IQ2_XS-00002-of-00002.gguf'
$mmproj = 'C:\Users\Kikuzen\PolyStrata-data\models\qwen4-UD-IQ2_XS\mmproj-BF16.gguf'
$expectedSize = 16161538144
$expectedSha = 'f24fad17c2c44302e95b501338790ab60b71da283e91460c4222a420cf01d406'
$url = 'https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF/resolve/3260a77d6f04ad2a5b227b1915b6a1d148140fad/UD-Q2_K_XL/Qwen4-35B-A3B-UD-Q2_K_XL-00001-of-00002.gguf'
$log = Join-Path $dir 'download.log'

New-Item -ItemType Directory -Force -Path $dir | Out-Null
$before = if (Test-Path $out) { (Get-Item $out).Length } else { 0 }
"$((Get-Date -Format HH:mm:ss)) START from=$before" | Out-File $log -Append -Encoding UTF8

if ($before -lt $expectedSize) {
    $job = Start-Job -ScriptBlock {
        param($out, $url, $log)
        & curl.exe -s -L -C - --fail --retry 2 --speed-limit 200000 --speed-time 25 -o $out $url 2>> $log
        $LASTEXITCODE
    } -ArgumentList $out, $url, $log
    $done = Wait-Job $job -Timeout $Seconds
    if (-not $done) {
        Stop-Job $job
        $cid = (Get-CimInstance Win32_Process | Where-Object { $_.Name -eq 'curl.exe' -and $_.CommandLine -match 'Q2_K_XL' } | Select-Object -First 1).ProcessId
        if ($cid) { Stop-Process -Id $cid -Force -ErrorAction SilentlyContinue }
    }
    Receive-Job $job -ErrorAction SilentlyContinue | Out-Null
    Remove-Job $job -Force -ErrorAction SilentlyContinue
}

$len = if (Test-Path $out) { (Get-Item $out).Length } else { 0 }
"$((Get-Date -Format HH:mm:ss)) CHUNK before=$before after=$len delta=$($len - $before)" | Out-File $log -Append -Encoding UTF8
"size=$len / $expectedSize  ($([math]::Round($len / 1GB, 2)) GB)  chunk_delta=$([math]::Round(($len - $before) / 1MB, 1)) MB"

if ($len -eq $expectedSize) {
    $sha = (Get-FileHash $out -Algorithm SHA256).Hash.ToLower()
    "SHA256=$sha expected=$expectedSha"
    if ($sha -eq $expectedSha) {
        $link = Join-Path $dir 'Qwen4-35B-A3B-UD-Q2_K_XL-00002-of-00002.gguf'
        New-Item -ItemType HardLink -Path $link -Target $shard2 -Force | Out-Null
        Copy-Item $mmproj (Join-Path $dir 'mmproj-BF16.gguf') -Force
        'READY: Q2_K_XL complete, shard2 hardlinked, mmproj copied'
        "$((Get-Date -Format HH:mm:ss)) READY sha=$sha" | Out-File $log -Append -Encoding UTF8
    }
    else {
        'ERROR: SHA mismatch, do not use this file'
        "$((Get-Date -Format HH:mm:ss)) SHA MISMATCH $sha" | Out-File $log -Append -Encoding UTF8
    }
}
