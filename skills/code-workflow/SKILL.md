---
name: code-workflow
description: "Use for coding, debugging, refactoring, running tests, and repository edits. Enforces short, verifiable steps suited to a local quantized model."
---

# Code workflow

Work in small, verifiable steps. The local Qwen4 model is fast but strongly quantized; precision beats verbosity.

1. **Inspect first.** Use `glob`/`grep`/`read` to locate the exact file and lines before proposing an edit. Never guess file paths or symbol names.
2. **Minimal edits.** Prefer `edit` with exact unique `oldString` over rewriting whole files. Keep changes scoped to the request.
3. **Verify every edit.** Run the project's own check (build, linter, test, or `read` back the changed lines) and report the concrete result.
4. **MCP docs for APIs.** For unfamiliar library APIs, call `context7` (resolve library ID → query docs) instead of recalling signatures from memory.
5. **No filler.** Do not repeat the user's request, do not write long summaries, and stop as soon as the task is done. One short final answer with what changed and how it was verified.
6. **When unsure:** state the exact ambiguity in one sentence and stop, rather than inventing a plausible-looking implementation.
7. **Safety:** never delete or overwrite user config/data without a backup; ask before destructive commands.
