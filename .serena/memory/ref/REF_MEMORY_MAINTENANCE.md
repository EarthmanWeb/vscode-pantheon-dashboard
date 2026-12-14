---
name: Memory Maintenance
description: How memories should be created and maintained in this project — discovery model, style, add/update threshold, maintenance actions
metadata:
  type: reference
obligations:
  - Use a mem: prefix inside backticks for every memory cross-reference (e.g. `mem:ref/REF_X`)
  - Add or update a memory only for stable, non-obvious conventions — never quick-read facts, generic language knowledge, or one-off task notes
---

# Memory Maintenance

## Add/Update Threshold

| Case | Action |
| ---- | ------ |
| Stable, non-obvious project convention that avoids complex rediscovery | Add or update the memory |
| Quick-read fact; generic language/framework knowledge; one-off task note; volatile line-level detail; behavior likely to change soon | Do NOT add |

## Style

| Rule | Detail |
| ---- | ------ |
| Form | Dense agent notes, not prose docs; invariants and terse bullets |
| Cut | Obvious context, rationale and examples, unless they prevent a likely mistake |
| Scope | Durable and generalizable guidance, not task-local |

## Discovery Model

Build a graph of memories: progressive discovery through references. Agents start with the list of all memory names only.

| Rule | Detail |
| ---- | ------ |
| Entry point | Read `mem:core` first (graph root) |
| Root content | `mem:core` references the memories covering major project domains |
| Depth | Each referenced memory references more specific memories; set depth by project complexity |
| Grouping | Group related memories in topics/folders; folders mirror project structure (e.g. frontend/backend modules) or topics (e.g. debugging, architecture) |
| Reference syntax | Write every memory reference with a `mem:` prefix inside backticks, e.g. `mem:frontend/core` |
| Reference text | State when to read the memory and which content to expect; give more precise guidance than the memory name alone |
| Bad reference | Do NOT write "frontend debugging: `mem:frontend/debugging`"; state which aspects of frontend debugging are covered |
| Read-when info | Do NOT put "when to read me" information in a memory itself; the referring memory owns it |

## Maintenance Actions

| Action | How |
| ------ | --- |
| Rename memories | Use Serena's memory rename tool; it updates references automatically |
| Check for stale memories (e.g. after deletion) | Call `serena memories check` for a report |
