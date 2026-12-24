# MCP-серверы

Все описаны в `config/opencode.jsonc`. Для установки нужны: uv/uvx, Docker Desktop, GitHub PAT.

## markitdown (конвертация в markdown)

```powershell
uvx markitdown-mcp   # проверка запуска
```

В конфиге: `"protocol": "legacy"` (без него OpenCode даёт ошибку handshake 2026-07-28).

## word-document-server (правка .docx)

```powershell
uvx --from office-word-mcp-server word_mcp_server
```

## github (Docker + PAT)

1. Создай PAT (scope `repo`, классический `ghp_...`).
2. Сохрани в User scope: `[Environment]::SetEnvironmentVariable('GITHUB_PERSONAL_ACCESS_TOKEN','<token>','User')`
3. OpenCode запускает контейнер, читая токен из реестра (не из конфига):

```powershell
docker pull ghcr.io/github/github-mcp-server
docker run -i --rm -e GITHUB_PERSONAL_ACCESS_TOKEN=$t ghcr.io/github/github-mcp-server
```

При первом запуске скачает ~200 МБ образа.

## Остальные (из конфига)

- `computer-use`, `context7`, `filesystem`, `memory` — ставятся через npm/npx автоматически, см. `config/opencode.jsonc`.