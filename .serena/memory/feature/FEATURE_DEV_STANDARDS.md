---
name: Development Standards
description: Project overview, per-language conventions, and build/format/git commands. Index of DEV_* standards.
paths:
  - src/**/*.py
obligations:
  - "NEVER store secrets, tokens, .env or site identifiers (site names, orgs, ticket prefixes) in code, docs, memories or git history; auth lives in ~/.terminus."
  - "NEVER bump the patch version by hand; .githooks/pre-commit bumps package.json patch on every commit (installed via core.hooksPath by npm install / npm test)."
  - "NEVER use fallbacks that mask failures, silent failures or empty catch blocks; fail fast and surface command stderr in the card UI."
  - "NEVER use string interpolation in src/shell.js; execFile with arg arrays only."
  - "NEVER let the webview run commands; new Terminus calls go in src/api.js, VS Code API stays in src/panel.js / extension.js."
  - "NEVER hardcode colors in media/main.css; VS Code theme variables only."
  - "Commit subject `<type>: <imperative summary>`, lowercase type, no trailing period, <=72 chars; NO (vX.Y.Z) suffix or 'Bump version to' subject."
  - "Pick <type> by the change: feat, fix, style (visual only), refactor (no behavior change), docs, test, chore (tooling/deps/release bumps)."
  - "Plain JavaScript only: no build step, no TypeScript, no bundler."
  - "Prettier: 2 spaces, single quotes, semicolons, no trailing commas; match the existing file's naming/casing."
  - "Every mutation in src/api.js polls workflow:list until workflows started since the operation are terminal."
  - "media/main.js spinners settle only when the host resolves; the request/response bridge is keyed by requestId."
  - "Bump major (npm version major --no-git-tag-version) for a possibly breaking change, minor (npm version minor --no-git-tag-version) at a milestone."
  - "Stage a manual major/minor bump in the same commit as the change; the hook skips a staged manual bump and git commit --amend."
  - "Add tests for new functional code following tests/ patterns; runner and patterns in FEATURE_TESTS."
metadata:
  type: feature
---

# FEATURE_DEV_STANDARDS - Development Standards Index

Project: vscode-pantheon-dashboard. Primary language: JavaScript (plain, no build step, no TypeScript).

## Hard Stops

- NEVER store secrets, tokens, `.env` files, or site-specific identifiers (site names, orgs, ticket prefixes) in code, docs, memories, or git history (PUBLIC REPO).
- Keep auth in the user's `~/.terminus` session only.
- NEVER bump the patch version by hand.
- NEVER use fallbacks that mask failures; NEVER write silent failures or empty catch blocks.
- NEVER use string interpolation in `src/shell.js`; use `execFile` arg arrays only.
- NEVER let the webview run commands.
- NEVER hardcode colors in `media/main.css`; use VS Code theme variables only.
- NEVER write a `(vX.Y.Z)` suffix or a "Bump version to …" subject on a commit.

## Code Style

- Prettier: 2 spaces, single quotes, semicolons, no trailing commas.
- No build step — plain JavaScript only, no TypeScript, no bundler.
- Match the existing file's naming/casing convention.

## Standards by Language

| Language   | Memory | Status                                   |
| ---------- | ------ | ----------------------------------------- |
| JavaScript | —      | Covered inline here; no separate DEV_* memory needed |

## File Organization

| File           | Role                                                                 |
| -------------- | --------------------------------------------------------------------- |
| `extension.js` | Activation (auto-detects `pantheon.yml`/`pantheon.upstream.yml`), status bar |
| `src/shell.js` | Login-shell `execFile` runner — arg arrays only, never string interpolation |
| `src/api.js`   | `PantheonApi`: all terminus/git calls; every mutation polls `workflow:list` until workflows started since the operation are terminal |
| `src/panel.js` | Webview panel, message router                                        |
| `media/main.js`| Webview UI: request/response bridge keyed by `requestId`; spinners settle only when the host resolves |
| `media/main.css` | VS Code theme variables only — no hardcoded colors                  |

- Put new Terminus calls in `src/api.js`; keep VS Code API in `src/panel.js` / `extension.js`.

## Error Handling

- Fail fast: surface command stderr in the card UI.

## Testing

- Read `FEATURE_TESTS` for test runner and patterns.
- Add tests for new functional code; follow existing test patterns in `tests/`.

## Versioning

- Patch: `.githooks/pre-commit` bumps `package.json` patch version on every commit. Installed by `npm install` / `npm test` (`prepare` script sets `core.hooksPath .githooks`).
- Major: bump manually (`npm version major --no-git-tag-version`) when a change may break existing behavior.
- Minor: bump manually (`npm version minor --no-git-tag-version`) when work reaches a suitable milestone.
- Stage a manual major/minor bump in the same commit as the change.
- Hook skips the commit when the staged version already differs from HEAD (manual bump) and on `git commit --amend`.

## Commit Subject

- Format: `<type>: <imperative summary of the change>` on every commit, amend and history rewrite; lowercase type, no trailing period, ≤72 chars where practical, detail in the body.
- `<type>` names the CHANGE, not the version bump:

| Type | Use |
| ---- | --- |
| `feat` | new user-visible capability |
| `fix` | bug fix |
| `style` | visual/CSS with no behavior change |
| `refactor` | restructure with no behavior change |
| `docs` | README/CLAUDE.md/memories |
| `test` | tests only |
| `chore` | tooling, deps, release-only bumps |
