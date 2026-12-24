# Бенчмарки XS vs XL

## Итог

**Победитель: UD-IQ2_XS (XS)** — быстрее в ~1.5–2 раза и такой же по качеству (3/3 задач pass).
Рекомендация: XS по умолчанию для скорости, XL — когда нужно качество на длинном контексте (64k vs 32k).

- Полный отчёт (8 задач): [Bench-Report-8Zadach-XS-vs-XL-full.html](Bench-Report-8Zadach-XS-vs-XL-full.html)
- Короткий отчёт: [Bench-Report-8Zadach-XS-vs-XL.html](Bench-Report-8Zadach-XS-vs-XL.html)
- Методика и 3-задачный прогон: [QWEN4_BENCHMARK.md](QWEN4_BENCHMARK.md)
- CSV оригинального прогона: [benchmark_results.csv](benchmark_results.csv)

## Ключевые цифры (3 задачи, non-stream)

| Модель | Режим | math | code | creative |
|---|---|---|---|---|
| IQ2_XS | fast | 29.7 tok/s | 41.5 tok/s | 4.7 tok/s |
| IQ2_XS | think | 59.9 tok/s | 52.4 tok/s | 53.0 tok/s |
| Q2_K_XL | fast | 15.6 tok/s | 20.2 tok/s | 4.0 tok/s |
| Q2_K_XL | think | 30.8 tok/s | 36.2 tok/s | 37.6 tok/s |

Аномалия «fast + creative ~4 tok/s» — артефакт холодного кэша после переключения режима, детали в [QWEN4_BENCHMARK.md](QWEN4_BENCHMARK.md).

## Как воспроизвести

```powershell
# 1. Запустить сервер XS или XL (polystrata/start_qwen4.bat)
# 2. Прогнать бенчмарк:
python scripts\PolyStrata-Bench.py
# или полный прогон всех режимов:
powershell -File .\polystrata\switch_qwen4_mode.ps1   # переключение режимов
```