# SETUP.md — пошаговое восстановление

## 1. Предусловия

- Windows 10/11, GPU ≥6 ГБ VRAM
- Git, Docker Desktop, uv/uvx (`winget install astral-sh.uv`), Python 3.11+
- GitHub PAT (scope `repo`) — для github MCP

## 2. PolyStrata

```powershell
git clone https://github.com/polystrata-ai/polystrata C:\PolyStrata   # или свой путь
# скопировать strata-*.json из polystrata/ в терминал-папку PolyStrata
# скачать GGUF: polystrata\download_q2kxl.ps1
```

Запуск: `start_qwen4.bat` (XL, порт 8080) / XS (порт 8081). Переключение: `switch_qwen4_mode.ps1`.

## 3. OpenCode

```powershell
copy config\opencode.jsonc $env:USERPROFILE\.config\opencode\
copy config\QWEN4-RULES.md $env:USERPROFILE\.config\opencode\
mkdir $env:USERPROFILE\.config\opencode\agents
copy config\agents\* $env:USERPROFILE\.config\opencode\agents\
mkdir $env:USERPROFILE\.config\opencode\skills
copy skills\* $env:USERPROFILE\.config\opencode\skills\ -Recurse
copy config\AGENTS.md $env:USERPROFILE\AGENTS.md
```

Внимание: в `opencode.jsonc` прописаны абсолютные пути (`C:/Users/Kikuzen/...`) — поправить под своего пользователя.

## 4. MCP-серверы

См. `mcp/README.md`: markitdown, word-document-server (uvx), github (Docker + PAT).
Для github: `[Environment]::SetEnvironmentVariable('GITHUB_PERSONAL_ACCESS_TOKEN','<token>','User')`.

## 5. Скрипты

```powershell
copy scripts\* $env:USERPROFILE\.config\opencode\scripts\
copy polystrata\* C:\PolyStrata\
```

## 6. Проверка

1. `start_qwen4.bat` → `curl http://127.0.0.1:8080/v1/models`
2. OpenCode: `/mcps` — все серверы connected
3. `python scripts\PolyStrata-Bench.py` — прогон бенча