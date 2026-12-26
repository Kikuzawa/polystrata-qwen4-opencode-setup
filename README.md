# polystrata-qwen4-opencode-setup

Восстановление локального стека: **PolyStrata** (инференс Qwen4 на GPU) + **OpenCode** (агент) + настроенные скиллы, агенты, MCP-серверы.

Что восстанавливается:
- **PolyStrata**: два режима запуска — XL (`qwen4-35b-a3b-ud-q2_k_xl`, порт 8080, ctx 64k) и XS (`ud-iq2_xs`, порт 8081, ctx 32k)
- **OpenCode**: конфиг с провайдерами PolyStrata, 1 агент (qwen-coder, без субагентов), правила QWEN4-RULES, 9 скиллов, 6 vendor-skills, 8 плагинов (V2): dcp, context-mode, opencode-browser, opencode-pty, opencode-vibeguard, awesome-opencode-market, @babico/opencode-tps, opencode-tweaks
- **MCP-серверы**: markitdown, word-document-server, github (Docker + PAT)

## Требования

- Windows 10/11
- GPU с ≥6 ГБ VRAM (тестировалось на AMD; см. PolyStrata docs)
- [Git](https://git-scm.com/), [Docker Desktop](https://www.docker.com/products/docker-desktop/), [uv/uvx](https://docs.astral.sh/uv/)
- Python 3.11+ (для PolyStrata)

## Быстрый старт

```powershell
git clone https://github.com/Kikuzawa/polystrata-qwen4-opencode-setup
cd polystrata-qwen4-opencode-setup
.\install.ps1
```

Дальше см. [docs/SETUP.md](docs/SETUP.md) — пошаговое описание каждого шага.

## Структура

```
├── install.ps1          # one-shot установка
├── config/              # opencode.jsonc, правила, агенты
├── skills/              # 9 скиллов: свои 5 + grilling, blast-radius, repo-tidy, show-me (Lancetnik/skills)
├── vendor-skills/       # 6 внешних (см. VENDOR-SOURCES.md)
├── scripts/             # Bench.py, Service.bat, Switch.ps1
├── polystrata/          # start/stop/switch + JSON-конфиги моделей
├── mcp/                 # настройка MCP-серверов
└── docs/
    ├── SETUP.md         # пошаговое восстановление
    ├── BENCHMARKS.md    # результаты XS vs XL
    ├── QWEN4_BENCHMARK.md
    └── images/          # скриншоты
```

## Модели

GGUF-модели (~20+ ГБ) в репозиторий не включены. Скачать XL: `polystrata/download_q2kxl.ps1`. XS — из оригинального репозитория PolyStrata (см. docs/SETUP.md).

## Результаты бенчмарков

XS vs XL (8 задач): [docs/BENCHMARKS.md](docs/BENCHMARKS.md), полные HTML-отчёты в `docs/`.

## Лицензии

Оригинальный PolyStrata — см. LICENSE в его репозитории. Vendor-skills — лицензии и авторы в `vendor-skills/VENDOR-SOURCES.md`.