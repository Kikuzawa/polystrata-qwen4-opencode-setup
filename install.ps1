# install.ps1 — установка стека на новый ПК (Windows). Запуск: .\install.ps1
$ErrorActionPreference = "Stop"
$root = $PSScriptRoot
$oc = "$env:USERPROFILE\.config\opencode"

Write-Host "== 1/6 OpenCode config ==" -ForegroundColor Cyan
New-Item -ItemType Directory -Force -Path "$oc\agents","$oc\skills","$oc\scripts" | Out-Null
Copy-Item "$root\config\opencode.jsonc" $oc -Force
Copy-Item "$root\config\QWEN4-RULES.md" $oc -Force
Copy-Item "$root\config\agents\*" "$oc\agents\" -Force
Copy-Item "$root\config\AGENTS.md" "$env:USERPROFILE\" -Force
Copy-Item "$root\skills\*" "$oc\skills\" -Recurse -Force
Copy-Item "$root\scripts\*" "$oc\scripts\" -Force

Write-Host "== 2/6 Vendor skills ==" -ForegroundColor Cyan
Copy-Item "$root\vendor-skills\*" "$oc\vendor-skills\" -Recurse -Force

Write-Host "== 3/6 PolyStrata ==" -ForegroundColor Cyan
$ps = "$env:USERPROFILE\PolyStrata"
if (-not (Test-Path $ps)) { Write-Host "PolyStrata not found at $ps — see docs/SETUP.md" -Yellow }
else { Copy-Item "$root\polystrata\*" $ps -Force }

Write-Host "== 4/6 Docker github MCP ==" -ForegroundColor Cyan
docker pull ghcr.io/github/github-mcp-server

Write-Host "== 5/6 GitHub token ==" -ForegroundColor Cyan
if (-not [Environment]::GetEnvironmentVariable('GITHUB_PERSONAL_ACCESS_TOKEN','User')) {
    Write-Host "Set GITHUB_PERSONAL_ACCESS_TOKEN (User scope) manually, see mcp/README.md" -Yellow
}

Write-Host "== 6/6 Done ==" -ForegroundColor Green
Write-Host "Review config\opencode.jsonc paths, then start: $ps\start_qwen4.bat"