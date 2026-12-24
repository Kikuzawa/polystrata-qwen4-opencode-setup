---
name: obsidian-vault
description: "Use when reading, creating, editing, searching, or organizing notes in the user's Obsidian LifeOS vault (C:/Users/Kikuzen/Documents/LifeOS)."
---

# Obsidian LifeOS vault

Vault root: `C:/Users/Kikuzen/Documents/LifeOS`. Treat `.md` files as notes; `.obsidian/` holds settings and must not be edited casually.

## Folder map
- `00 Inbox` — uncaptured notes, quick input; triage into the folders below when asked.
- `10 Projects` — active projects with a deadline/output.
- `20 Areas` — ongoing responsibilities without an end date.
- `30 Resources` — reference material, topics, how-tos.
- `40 Archives` — finished/inactive material.
- `Journal` — dated daily/weekly notes.
- `Releases`, `RPG`, `System` — personal tracks, game/campaign notes, templates/scripts.

## Conventions
- Preserve YAML frontmatter (`---` block) when editing a note; update `tags`, `created`, `modified` only when the user asks or when adding a new note.
- Use Obsidian wikilinks `[[Note name]]` for internal links, `![[image.png]]` for embeds. Do not rewrite links unless requested.
- Plugins installed: `dataview`, `templater-obsidian`, `obsidian-meta-bind-plugin`, `js-engine`, `pdf-plus`. Dataview queries are fenced code blocks tagged `dataview`; leave them intact.
- New notes: UTF-8 Markdown, clear H1 title, minimal frontmatter (`tags: []`), placed in the folder the user names or the best-fitting folder above. Confirm the target folder if ambiguous.
- Search with `grep`/`glob` scoped to the vault before creating a note, to avoid duplicates.

## Tool choice
The `filesystem` MCP is scoped to this vault; built-in `read`/`edit`/`glob`/`grep` also work. Prefer built-in tools for simple single-file edits and `filesystem` when batch directory operations are useful.
