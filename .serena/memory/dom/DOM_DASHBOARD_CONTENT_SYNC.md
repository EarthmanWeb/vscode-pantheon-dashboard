---
name: Dashboard Content Sync (database/files between envs)
description: Sync Content flow (inline confirm, direction guards) including the server-side live-target enforcement fact.
metadata:
  type: domain
  keywords: [cloneContent, syncContent, contentSynced, env:clone-content, confirmFieldsHtml, toggleSyncConfirm]
obligations:
  - "Treat the live-target restriction as UI-only: panel.js case 'syncContent' and api.cloneContent do not validate the target env; keep the guard in SYNC_KEYS."
  - "Exclude live from sync targets: SYNC_KEYS = ['dev', 'test'], so no sync button renders on the live card."
  - "Allow live as a sync source; the from select lists ['dev','test','live', ...state.multidevs] minus the target itself."
  - "Gate syncContent behind the inline confirm (openConfirm, never native showWarningMessage); Cancel resolves null and sends no request."
  - "Open the confirm with 'Sync content into ${to}', sync, cc, yesLabel 'Sync', requireContent:true (Sync disabled until Database or Files checked)."
  - "Clicking the sync icon while that card's Sync confirm is open closes it via toggleSyncConfirm instead of reopening."
  - "case 'syncContent' has no pre-check: api.cloneContent(site, from, to, {db, files, cc}), showInformationMessage, return {type:'contentSynced'}."
  - "api.cloneContent throws when neither db nor files is set; runs env:clone-content --yes with --db-only when !files, --files-only when !db, optional --cc."
  - "Wait with waitForEnv(site, to, since, CLONE_TIMEOUT_MS), CLONE_TIMEOUT_MS = 1 hour (DB clones exceed the default 10-minute wait)."
  - "Resolve the target via syncTarget(key): 'dev' -> state.devEnv, else the key itself (test)."
  - "confirmFieldsHtml renders Database/Files checkboxes unchecked by default plus a Clear-caches-afterwards checkbox."
  - "Send request({type:'syncContent', site, from, to, db, files, cc}) only after the confirm resolves non-null; on 'contentSynced' show 'Synced ${from} -> ${to}.'."
  - "Offer deploy+sync only on the test-deploy confirm (sync: env === 'test'); the combined path reuses cloneContent in case 'deploy'/'push'."
---

# Dashboard Content Sync

## Rules

- Treat the live-target restriction as UI-ONLY. Do NOT assume server-side enforcement: `src/panel.js:handle` (`case 'syncContent'`) and `src/api.js:cloneContent` validate neither `to` nor `env` against an allowed-target list.
- Why: a hand-crafted `syncContent` message with `to: 'live'` (modified webview or direct `postMessage` from a compromised script context) would still run `env:clone-content` against live with no guard.
- Keep the guard in `SYNC_KEYS = ['dev', 'test']`; `live` is excluded, so no sync button/panel renders on the live card.
- Allow `live` as a sync SOURCE: the `from` select lists `['dev','test','live', ...state.multidevs]` minus the target itself.
- Gate `syncContent` behind the shared inline confirm (`openConfirm`); NEVER use native `vscode.window.showWarningMessage`. Cancel resolves `null` and sends no request.
- Why: the confirm is client-side only and protects against accidental clicks, not against a malformed message bypassing the UI.
- Keep `case 'syncContent'` free of pre-checks, confirm, and target-env restriction.
- Throw in `api.cloneContent` when neither `db` nor `files` is set.
- Use `CLONE_TIMEOUT_MS` = 1 hour (large-site DB clones run past the default 10-minute wait).
- Close the sync confirm when the sync icon is clicked while that card's Sync confirm is open (`toggleSyncConfirm`, yesLabel `'Sync'`); do not reopen.
- Offer combined deploy+sync only on the test-deploy confirm (`sync: env === 'test'` in `media/main.js:deployEnv`); live-deploy confirm has no sync fields. The path reuses `cloneContent` from `src/panel.js` `case 'deploy'` / `case 'push'` (`msg.sync`); see `mem:dom/DOM_DASHBOARD_DEPLOYS`.
- Note: combined deploy+sync into live is unreachable from the deploy UI but still not blocked at the `syncContent` message layer.

## Flow

| Step | Code location (file:function) | Notes |
| ---- | ------------------------------ | ----- |
| Sync icon button | `media/main.js:skeleton()` -> `actions(key)` | Only rendered when `SYNC_KEYS.includes(key)`; `SYNC_KEYS = ['dev', 'test']` — `live` excluded |
| Click handler | `media/main.js:skeleton()` wiring | `document.querySelectorAll('[data-sync]')` -> `toggleSyncConfirm(key)`; clicking the icon again while that card's sync confirm is open (yesLabel `'Sync'`) closes it instead of reopening |
| Inline confirm opens | `media/main.js:syncContent(key)` -> `openConfirm(key, {...})` | Message: `Sync content into ${to}`; `sync: true`, `cc: true`, `yesLabel: 'Sync'`, `requireContent: true` (Sync button disabled until Database or Files is checked) |
| Confirm fields | `media/main.js:confirmFieldsHtml` | Sync-from `<select>` populated from `['dev','test','live', ...state.multidevs]` filtered to exclude the target itself; Database/Files checkboxes unchecked by default; Clear-caches-afterwards checkbox |
| Target resolution | `media/main.js:syncTarget(key)` | `key === 'dev'` -> `state.devEnv`, else `key` itself (`test`) |
| Request sent | `media/main.js:syncContent(key)` -> `request({type:'syncContent', site, from, to, db, files, cc})` | Only sent after the confirm resolves non-null |
| Message routed | `src/panel.js:DashboardViewProvider/route` | Dispatches to `handle()` |
| Message handled | `src/panel.js:DashboardViewProvider/handle` (`case 'syncContent'`) | Calls `this.api.cloneContent(site, from, to, {db, files, cc})` unconditionally — no pre-check, no confirm, no target-env restriction; fires `vscode.window.showInformationMessage` naming what was synced; returns `{type:'contentSynced'}` |
| Terminus call + wait | `src/api.js:PantheonApi/cloneContent` | Runs `env:clone-content --yes`; throws if neither `db` nor `files` set; `--db-only` when `!files`, `--files-only` when `!db`; optional `--cc`; waits via `waitForEnv(site, to, since, CLONE_TIMEOUT_MS)` — long timeout (`CLONE_TIMEOUT_MS` = 1 hour: large-site DB clones run past the default 10-minute wait) |
| UI settle | `media/main.js:syncContent` | On `res.type === 'contentSynced'`: closes the panel implicitly (confirm already closed on Yes), shows `Synced ${from} -> ${to}.` status block |

## Related

- `mem:feature/FEATURE_DASHBOARD`
- `mem:dom/DOM_DASHBOARD_WORKFLOW_POLLING`
- `mem:spec/SPEC_DASHBOARD_CONTENT_SYNC`
