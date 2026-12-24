#!/usr/bin/env python
"""PolyStrata benchmark: TTFT / TPS / tokens / quality checks.

Sends the built-in 8-task stress prompt to an OpenAI-compatible
PolyStrata server, streams the answer, measures TTFT and TPS,
counts tokens, and runs per-task quality checks.

Usage:
  python PolyStrata-Bench.py --port 8080
  python PolyStrata-Bench.py --port 8081 --model qwen4-35b-a3b-ud-iq2_xs
"""
import argparse
import json
import os
import re
import sys
import time

import requests

PROMPT = """Выполни строго 8 задач ниже. Не добавляй вступлений, приветствий и заключений. Начинай ответ сразу с заголовка "### Задача 1".

### Задача 1: Стресс-тест генерации (замер TPS)
Напиши связный, детальный технический рассказ о том, как устроена архитектура современных нейросетей (трансформеры, механизм внимания, токенизация, квантование). Объем текста должен составлять ровно 400–500 слов. Пиши максимально плотно и информативно, без списков, сплошным текстом.

### Задача 2: Логика и рассуждения (Reasoning)
Реши задачу пошагово, но кратко:
У фермера есть 3 корзины с яблоками: Красная, Синяя и Зеленая. На каждой корзине висит табличка, но ни одна из них не соответствует содержимому. Таблички гласят:
- Красная корзина: "Здесь 10 яблок"
- Синяя корзина: "Здесь не 10 яблок"
- Зеленая корзина: "В Красной корзине 5 яблок"
Известно, что в одной корзине 5 яблок, в другой 10, а в третьей 15. Сколько яблок в каждой корзине? Выведи итоговый ответ в формате JSON: {"red": X, "blue": Y, "green": Z}.

### Задача 3: Следование жестким ограничениям (Instruction Following)
Напиши короткое стихотворение из 4 строк о космосе. 
Строгие правила:
1. Не используй букву "о" (ни строчную, ни заглавную) ни в одном слове.
2. Каждая строка должна заканчиваться на восклицательный знак.

### Задача 4: Кодинг и алгоритмы
Напиши функцию на Python, которая принимает список строк и возвращает словарь, где ключи — это уникальные анаграммы (в отсортированном виде), а значения — списки исходных слов. Добавь аннотации типов и обработку пустого списка. Код должен быть оптимальным по времени выполнения.

### Задача 5: Интерактивный 3D-аквариум (креатив + физика)
Напиши один самодостаточный HTML-файл (Three.js подключи из CDN), который отображает интерактивный аквариум:
- стеклянный аквариум с водой и хотя бы 8 рыбками;
- рыбки плавают в своих направлениях, плавно разворачиваются и отражаются от стенок аквариума, не застревая в углах;
- скорость рыбок должна зависеть от delta time, а не от FPS;
- камера: орбитальное вращение мышью (drag) и зум колесом (OrbitControls);
- кнопка Reset, которая возвращает рыбок в исходные позиции.
Верни только один блок кода ```html ... ``` без пояснений и без текста вокруг.

### Задача 6: Рисующий код (SVG)
Нарисуй картинку в SVG: рыжий лис, сидящий в глубоком снегу, за ним берёзовые стволы и падающий снег.
Строгие правила:
1. Минимум 25 фигур (circle, rect, ellipse, path, polygon и т.п.).
2. Никаких внешних картинок и тегов <image>, <img>, <use xlink>.
3. Ответ — только один блок кода ```svg ... ``` без пояснений.

### Задача 7: Физика (20 мячей в семиугольнике)
Напиши один самодостаточный HTML-файл: 20 пронумерованных мячей падают и отскакивают внутри вращающегося семиугольника.
Строгие правила:
1. Гравитация, трение и столкновения мячей между собой и со стенами.
2. Ни один мяч не должен вылетать за пределы фигуры.
3. Движение зависит от delta time.
4. Ответ — только один блок кода ```html ... ``` без пояснений.

### Задача 8: Игра Breakout
Напиши один самодостаточный HTML-файл: игра Breakout на canvas — 5 рядов кирпичей, ракетка и мяч.
Строгие правила:
1. Управление стрелками, мышью или пальцем (touch).
2. Счёт, 3 жизни и экраны game over / победы.
3. Пауза по пробелу.
4. Ответ — только один блок кода ```html ... ``` без пояснений."""


def first_chunk(content: str) -> str:
    """Return the first non-empty stripped chunk, '' if none."""
    for line in content.splitlines():
        s = line.strip()
        if s:
            return s
    return ""


def quality_checks(text: str) -> dict:
    results = {}
    # Task 1: word count of the technical essay (lenient header matching).
    m = re.search(r"Задача\s*1(.*?)(?:Задача\s*2|$)", text, re.S)
    essay = m.group(1) if m else ""
    words = re.findall(r"\b[\w-]+\b", essay, re.U)
    n = len(words)
    results["task1_words"] = n
    results["task1_ok"] = 400 <= n <= 520  # small tolerance

    # Task 2: JSON {"red": X, "blue": Y, "green": Z}
    m = re.search(r'\{\s*"red"\s*:\s*(\d+)\s*,\s*"blue"\s*:\s*(\d+)\s*,\s*"green"\s*:\s*(\d+)\s*\}', text)
    results["task2_json"] = bool(m)
    if m:
        r, b, g = (int(x) for x in m.groups())
        results["task2_ok"] = sorted([r, b, g]) == [5, 10, 15] and len({r, b, g}) == 3
    else:
        results["task2_ok"] = False

    # Task 3: poem without letter "о", 4 lines, each ends with "!"
    m = re.search(r"Задача\s*3(.*?)(?:Задача\s*4|$)", text, re.S)
    poem = m.group(1).strip() if m else ""
    lines = [l for l in poem.splitlines()
             if l.strip() and not l.strip().startswith(("#", ":"))]
    has_o = bool(re.search(r"[оО]", "\n".join(lines)))
    results["task3_lines"] = len(lines)
    results["task3_no_o"] = (not has_o) and bool(lines)
    results["task3_excl"] = bool(lines) and all(l.strip().endswith("!") for l in lines)
    results["task3_ok"] = len(lines) == 4 and not has_o and all(
        l.strip().endswith("!") for l in lines)

    # Task 4: python code compiles
    m = re.search(r"```python\s*\n(.*?)```", text, re.S)
    code = m.group(1) if m else ""
    try:
        compile(code, "<bench>", "exec")
        results["task4_ok"] = bool(code)
    except SyntaxError:
        results["task4_ok"] = False

    # Task 5: self-contained HTML aquarium (scoped to its section)
    m = re.search(r"Задача\s*5(.*?)(?:Задача\s*6|$)", text, re.S)
    sec5 = m.group(1) if m else ""
    m = re.search(r"```html\s*\n(.*?)```", sec5, re.S)
    html = m.group(1) if m else ""
    h = html.lower()
    results["task5_html"] = bool(html)
    results["task5_threejs"] = "three" in h and ("cdn" in h or "jsdelivr" in h or "unpkg" in h)
    results["task5_orbit"] = "orbitcontrols" in h
    results["task5_deltatime"] = "getdelta" in h or "getelapsedtime" in h
    results["task5_reset"] = "reset" in h
    results["task5_ok"] = bool(html) and "orbitcontrols" in h and (
        "getdelta" in h or "getelapsedtime" in h) and "reset" in h

    # Task 6: SVG fox, >=25 shapes, no external images
    m = re.search(r"Задача\s*6(.*?)(?:Задача\s*7|$)", text, re.S)
    sec6 = m.group(1) if m else ""
    m = re.search(r"```svg\s*\n(.*?)```", sec6, re.S)
    svg = m.group(1) if m else ""
    shapes = len(re.findall(r"<(circle|rect|ellipse|polygon|polyline|path|line|g)\b", svg))
    has_image = bool(re.search(r"<(image|img)\b|xlink:href", svg, re.I))
    results["task6_svg"] = bool(svg)
    results["task6_shapes"] = shapes
    results["task6_no_images"] = bool(svg) and not has_image
    results["task6_ok"] = shapes >= 25 and not has_image

    # Task 7: 20 balls in a spinning heptagon (canvas physics)
    m = re.search(r"Задача\s*7(.*?)(?:Задача\s*8|$)", text, re.S)
    sec7 = m.group(1) if m else ""
    m = re.search(r"```html\s*\n(.*?)```", sec7, re.S)
    html7 = m.group(1) if m else ""
    h7 = html7.lower()
    results["task7_html"] = bool(html7)
    results["task7_canvas"] = "<canvas" in h7
    results["task7_anim"] = "requestanimationframe" in h7
    results["task7_physics"] = ("gravity" in h7 or "vy" in h7) and ("bounce" in h7 or "veloc" in h7)
    results["task7_ok"] = bool(html7) and "<canvas" in h7 and "requestanimationframe" in h7

    # Task 8: Breakout game
    m = re.search(r"Задача\s*8(.*?)$", text, re.S)
    sec8 = m.group(1) if m else ""
    m = re.search(r"```html\s*\n(.*?)```", sec8, re.S)
    html8 = m.group(1) if m else ""
    h8 = html8.lower()
    results["task8_html"] = bool(html8)
    results["task8_canvas"] = "<canvas" in h8
    results["task8_score"] = "score" in h8
    results["task8_lives"] = "life" in h8 or "lives" in h8
    results["task8_controls"] = "arrowleft" in h8 or "keydown" in h8 or "touch" in h8
    results["task8_ok"] = bool(html8) and "<canvas" in h8 and "score" in h8 and (
        "life" in h8 or "lives" in h8)
    return results


def run_bench(port: int, model: str, max_tokens: int | None, timeout: int) -> dict:
    base = f"http://127.0.0.1:{port}"
    # Resolve model name if not given.
    if not model:
        try:
            data = requests.get(base + "/v1/models", timeout=10).json()
            model = data["data"][0]["id"]
        except Exception as e:
            print(f"ERROR: cannot fetch models from {base}: {e}")
            sys.exit(1)

    payload = {
        "model": model,
        "messages": [{"role": "user", "content": PROMPT}],
        "stream": True,
        "max_tokens": max_tokens or 4096,
    }

    print(f"Server : {base}")
    print(f"Model  : {model}")
    print("Streaming request, measuring...")

    t0 = time.perf_counter()
    ttft = None
    first_text_time = None
    finish_reason = None
    chunks = 0
    reasoning_chunks = 0
    tokens = 0
    text_parts = []
    usage = None

    try:
        with requests.post(
            base + "/v1/chat/completions",
            json=payload,
            stream=True,
            timeout=(10, timeout),
        ) as resp:
            resp.raise_for_status()
            resp.encoding = "utf-8"
            for raw in resp.iter_lines(decode_unicode=True):
                if not raw or not raw.startswith("data:"):
                    continue
                data = raw[5:].strip()
                if data == "[DONE]":
                    break
                try:
                    obj = json.loads(data)
                except json.JSONDecodeError:
                    continue
                if obj.get("usage"):
                    usage = obj["usage"]
                for choice in obj.get("choices", []):
                    if choice.get("finish_reason"):
                        finish_reason = choice["finish_reason"]
                    delta = choice.get("delta", {})
                    if ttft is None and (delta.get("content") or delta.get("reasoning_content")):
                        ttft = time.perf_counter() - t0
                    piece = delta.get("content")
                    if piece:
                        chunks += 1
                        if first_text_time is None and piece.strip():
                            first_text_time = time.perf_counter() - t0
                        text_parts.append(piece)
                    elif delta.get("reasoning_content"):
                        reasoning_chunks += 1
    except requests.RequestException as e:
        print(f"ERROR: request failed: {e}")
        sys.exit(1)

    t_end = time.perf_counter()
    total = t_end - t0
    text = "".join(text_parts)

    # Token accounting: prefer usage from the server.
    prompt_tokens = usage.get("prompt_tokens") if usage else None
    completion_tokens = usage.get("completion_tokens") if usage else chunks
    # Tokens include reasoning, so measure generation from the first chunk.
    ref = ttft if ttft is not None else 0.0
    gen_time = total - ref
    tps = (completion_tokens / gen_time) if gen_time > 0 else 0.0

    print()
    print("=== Timing ===")
    print(f"TTFT (to first chunk) : {ttft:.2f} s" if ttft is not None else "TTFT: n/a")
    print(f"TTFT (to first text)  : {first_text_time:.2f} s" if first_text_time else "TTFT text: n/a")
    print(f"Generation time       : {gen_time:.2f} s")
    print(f"Total time            : {total:.2f} s")
    print(f"Prompt tokens         : {prompt_tokens if prompt_tokens is not None else 'n/a'}")
    print(f"Completion tokens     : {completion_tokens}")
    print(f"TPS (tokens/s)        : {tps:.2f}")
    print(f"Finish reason         : {finish_reason}")
    if finish_reason == "length":
        print("WARNING: output truncated at max_tokens - quality checks may fail.")
    print(f"Answer length         : {len(text)} chars, {len(text.split())} words")
    qc = quality_checks(text)
    print()
    print("=== Quality checks ===")
    for k, v in qc.items():
        print(f"{k}: {v}")
    return save_results(model, port, t0, ttft, first_text_time, gen_time, total,
                        prompt_tokens, completion_tokens, tps, finish_reason,
                        text, qc)


def save_results(model, port, t0, ttft, first_text_time, gen_time, total,
                 prompt_tokens, completion_tokens, tps, finish_reason, text, qc):
    desktop = r"C:\Users\Kikuzen\Desktop"
    stamp = time.strftime("%Y%m%d-%H%M%S")
    tag = re.sub(r"[^A-Za-z0-9_.-]", "_", model)
    folder = os.path.join(desktop, f"Bench-{tag}-{stamp}")
    os.makedirs(folder, exist_ok=True)

    # 1. Full answer.
    with open(os.path.join(folder, "answer.txt"), "w", encoding="utf-8") as f:
        f.write(text)

    # 2. Per-task sections (best effort).
    sections = {
        "task1_essay": re.search(r"Задача\s*1(.*?)(?:Задача\s*2|$)", text, re.S),
        "task2_logic": re.search(r"Задача\s*2(.*?)(?:Задача\s*3|$)", text, re.S),
        "task3_poem": re.search(r"Задача\s*3(.*?)(?:Задача\s*4|$)", text, re.S),
        "task4_code": re.search(r"Задача\s*4(.*?)(?:Задача\s*5|$)", text, re.S),
        "task5_aquarium": re.search(r"Задача\s*5(.*?)(?:Задача\s*6|$)", text, re.S),
        "task6_svg": re.search(r"Задача\s*6(.*?)(?:Задача\s*7|$)", text, re.S),
        "task7_heptagon": re.search(r"Задача\s*7(.*?)(?:Задача\s*8|$)", text, re.S),
        "task8_breakout": re.search(r"Задача\s*8(.*?)$", text, re.S),
    }
    for name, m in sections.items():
        body = m.group(1).strip() if m else ""
        with open(os.path.join(folder, name + ".txt"), "w", encoding="utf-8") as f:
            f.write(body or "(section not found)")

    # 3. Machine-readable report.
    report = {
        "model": model,
        "port": port,
        "timestamp": stamp,
        "metrics": {
            "ttft_first_chunk_s": round(ttft, 2) if ttft else None,
            "ttft_first_text_s": round(first_text_time, 2) if first_text_time else None,
            "generation_time_s": round(gen_time, 2),
            "total_time_s": round(total, 2),
            "prompt_tokens": prompt_tokens,
            "completion_tokens": completion_tokens,
            "tps": round(tps, 2),
            "finish_reason": finish_reason,
            "answer_chars": len(text),
            "answer_words": len(text.split()),
        },
        "quality_checks": qc,
        "quality_passed": sum(1 for k, v in qc.items() if k.endswith("_ok") and v),
        "quality_total": sum(1 for k in qc if k.endswith("_ok")),
    }
    with open(os.path.join(folder, "report.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, ensure_ascii=False, indent=2)

    # 4. Human-readable summary.
    m = report["metrics"]
    lines = [
        f"PolyStrata bench: {model} (port {port})",
        f"Time: {stamp}",
        "",
        f"TTFT (first chunk) : {m['ttft_first_chunk_s']} s",
        f"TTFT (first text)  : {m['ttft_first_text_s']} s",
        f"Generation time    : {m['generation_time_s']} s",
        f"Total time         : {m['total_time_s']} s",
        f"Prompt tokens      : {m['prompt_tokens']}",
        f"Completion tokens  : {m['completion_tokens']}",
        f"TPS                : {m['tps']}",
        f"Finish reason      : {m['finish_reason']}",
        f"Answer             : {m['answer_chars']} chars / {m['answer_words']} words",
        "",
        f"Quality passed: {report['quality_passed']}/{report['quality_total']}",
    ]
    lines += [f"  {k}: {v}" for k, v in qc.items()]
    with open(os.path.join(folder, "summary.txt"), "w", encoding="utf-8") as f:
        f.write("\n".join(lines))

    print()
    print(f"Results saved to      : {folder}")
    print("Files: answer.txt, task1..8 sections, report.json, summary.txt")
    return report


def main():
    ap = argparse.ArgumentParser(description="PolyStrata TTFT/TPS/quality benchmark")
    ap.add_argument("--port", type=int, default=8080, help="server port (8080=XL, 8081=XS)")
    ap.add_argument("--model", default=None, help="model id (default: first from /v1/models)")
    ap.add_argument("--max-tokens", type=int, default=32768, help="cap completion tokens")
    ap.add_argument("--timeout", type=int, default=900, help="read timeout seconds")
    args = ap.parse_args()
    run_bench(args.port, args.model, args.max_tokens, args.timeout)


if __name__ == "__main__":
    main()
