---
name: CLAUDE_OBLIGATIONS_PROJECT
description: The project's overarching rules every agent follows, plus routing rows to the docs that hold the detail; read right after claude/CLAUDE_OBLIGATIONS.
obligations: []
metadata:
  type: reference
---

# CLAUDE_OBLIGATIONS_PROJECT — Project Rules for All Agents

`claude/CLAUDE_OBLIGATIONS_PROJECT` holds the project's overarching rules ALL agents (TMs, subagents, independent sessions) must follow. Keep it SHORT: an index of best practices, not a big doc: one-line rules plus routing rows `work in area X -> read doc Y`; detail lives in the linked docs, read only when the work touches that area.

Read right after `claude/CLAUDE_OBLIGATIONS`. The PO owns this doc.

## Rules

One line per rule, imperative.

- Operator "read the docs" / "check the docs" = Serena memories: run `list_memories` (or the memory searches) for the topic and read the matching ones before proceeding; never README or external docs.
- Commit subjects: `<type>: <change>`; full rule in `feature/FEATURE_DEV_STANDARDS` Versioning.

## Routing

| When the work touches | Read |
| --------------------- | ---- |
