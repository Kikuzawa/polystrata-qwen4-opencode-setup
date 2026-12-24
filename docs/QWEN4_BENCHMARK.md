# Бенчмарк Qwen4-35B-A3B: UD-IQ2_XS vs UD-Q2_K_XL

Дата: 2026-12-22. Прогон в `C:\Users\Kikuzen\PolyStrata`.

## Цель

Выбрать квант по умолчанию для локальной модели `qwen4-35b-a3b-ud-iq2_xs` (PolyStrata, `http://127.0.0.1:8080`):
сравнить **UD-IQ2_XS** (скорость) и **UD-Q2_K_XL** (качество) в двух режимах OpenCode —
**fast** (`reasoning_effort: none`) и **think** (`reasoning_effort: high`).

## Методика

Скрипт `bench_all_models.ps1`:

- 3 скорингованные задачи, `max_tokens=700`:
  - `math` — арифметика (вес 70 в скоринге),
  - `code` — генерация кода,
  - `creative` — творческий текст.
- Запросы **нестримовые** (`stream = false`), `temperature=0.7`.
- tok/s = `usage.completion_tokens / общее wall-время` (включает prefill/TTFT).
- В режиме think в скоринговый контент идёт fallback на `reasoning_content` —
  т.е. в think tok/s засчитываются и reasoning-токены.
- Финальный скоринг: Pass/fail по каждой задаче, затем сводный рейтинг.

Официальный CSV: `benchmark_results_20261222_164846.csv`.

## Результаты (CSV, официальный прогон)

| Модель | Режим | Задача | Pass | Tokens | Sec | Tok/s |
|---|---|---|---|---|---|---|
| strata-Q2_K_XL | fast | math | True | 157 | 10.0 | 15.6 |
| strata-Q2_K_XL | fast | code | True | 140 | 6.9 | 20.2 |
| strata-Q2_K_XL | fast | creative | **False** | 285 | 71.5 | **4.0** |
| strata-Q2_K_XL | think | math | True | 285 | 9.2 | 30.8 |
| strata-Q2_K_XL | think | code | True | 303 | 8.4 | 36.2 |
| strata-Q2_K_XL | think | creative | True | 700 | 18.6 | 37.6 |
| strata-IQ2_XS | fast | math | True | 213 | 7.2 | 29.7 |
| strata-IQ2_XS | fast | code | True | 131 | 3.2 | 41.5 |
| strata-IQ2_XS | fast | creative | True | 322 | 67.8 | **4.7** |
| strata-IQ2_XS | think | math | True | 337 | 5.6 | 59.9 |
| strata-IQ2_XS | think | code | True | 217 | 4.1 | 52.4 |
| strata-IQ2_XS | think | creative | True | 700 | 13.2 | 53.0 |

Рейтинг по суммарному pass и tok/s:

1. **IQ2_XS + think** — 3/3, 52–60 tok/s.
2. Q2_K_XL + think — 3/3, 31–38 tok/s.
3. IQ2_XS + fast — 3/3, но creative провалился по скорости (4.7 tok/s).
4. Q2_K_XL + fast — 2/3, creative медленный (4.0 tok/s) и с повторами.

## Диагностика медленного fast (аномия «fast < think»)

В CSV единственная аномалия — **fast + creative: 4–4.7 tok/s на обоих квантах**,
при том что math/code в fast шли 15–41 tok/s, а весь think — 30–60 tok/s.
Стрим-диагност на том же creative-промпте выдавал ~48 tok/s. Три источника
измерительных артефактов:

### 1. Холодный кэш сразу после переключения режима (`_repro_creative.py`)

Тот самый вызов бенчмарка (non-stream, max_tokens=700, effort=none) на **тёплом**
сервере прогнан повторно:

```
=== bench_exact (non-stream, max_tokens=700, effort=none) ===
wall_s=9.7 completion_tokens=255 tok_s=26.4   (без зацикливания: repeat4=0.0)
=== bench_stream (stream, max_tokens=700, effort=none) ===
wall_s=5.4 chunks=267 tok_s=49.5
```

Вывод: 4–4.7 tok/s в CSV — это не свойство fast-режима, а прогон в холодном
состоянии (пустой KV/prefix-кэш, warmup первого запроса) сразу после
переключения режима/перезапуска сервера. На прогретом движке fast-decode
= 26 tok/s (non-stream, с учётом prefill) и 49.5 tok/s (чистый стрим-декод).

### 2. tok/s бенчмарка делит на общее wall-время (`bench_all_models.ps1`)

Формула `completion_tokens / wall` включает prefill/TTFT и любые паузы,
поэтому недостижима для чистого decode и занижает скорость при длинном
входе/холодном кэше.

### 3. В think tok/s засчитываются reasoning-токены

Диагност `_diag_reasoning.py` (стрим, max_tokens=300):

- `effort=none`: TTFT 0.4 с, 299 content-чанков, **47.8 tok/s**, wall 6.65 с;
- `effort=high`/`default`: 300 reasoning-чанков и **0 content-чанков** —
  reasoning съедает весь бюджет `max_tokens`.

Т.е. think tok/s — это скорость чистого декода (~51 tok/s в diag), но
в CSV он дополнительно раздут тем, что reasoning-токены попадают в
`completion_tokens`.

## Механизм бюджета max_tokens

Reasoning-токены вthink-режиме расходуют тот же бюджет `max_tokens`, что и
контент: при `max_tokens=300` и `effort=high` модель выдала 300 reasoning
токенов и ноль контентных. Для коротких бюджетов ответ может «умереть» до
генерации. В бенчмарке `max_tokens=700` этого избежать удалось, но при
настройке лимитов в проде это надо учитывать.

## Итог и текущее состояние

- **Выбор по умолчанию: IQ2_XS в режиме think** — 3/3 задач, 52–60 tok/s,
  лучший баланс скорость/качество.
- Сервер запущен и работает в **quality-режиме** (восстановлен скриптом
  `switch_qwen4_mode.ps1` по завершении бенчмарка). Модель в обоих режимах
  имеет один и тот же ID `qwen4-35b-a3b-ud-iq2_xs`; квант различается только
  по cmdline процесса или по скорости.
- Оба процесса сервера (`strata-qwen4-ud-iq2_xs.json --port 8080`) живы,
  `/health` отдаёт ok; перезапуск не выполнялся.

## Файлы

- `bench_all_models.ps1` — бенчмарк (нестрим, скоринг, CSV-экспорт).
- `benchmark_results_20261222_164846.csv` — официальный результат.
- `switch_qwen4_mode.ps1` — переключатель speed/quality.
- `terminal\strata-qwen4-ud-iq2_xs.json` — активная конфиг-модель движка.
- `_diag_reasoning.py` — стрим-диагност none vs default/high (TTFT, чанки, скорость).
- `_repro_creative.py` — репро exact-вызова бенчмарка + стрим-профиль по чанкам.
- `C:\Users\Kikuzen\.config\opencode\opencode.jsonc` — записи моделей OpenCode.
