---
name: Dashboard Clear Caches (per-env icon button)
description: Clear-cache icon button flow including the inline confirm panel and status text.
metadata:
  type: domain
  keywords: [clearCache, cacheCleared, env:clear-cache, openConfirm, state.devEnv]
obligations:
  - "Gate clearCache behind the inline confirm in media/main.js:clearCache (openConfirm, 'Clear all caches on ${env}?'); Cancel resolves null and sends no request."
  - "Send the clearCache request only after the confirm resolves non-null; no clearCacheCancelled response type exists."
  - "Keep src/panel.js case 'clearCache' free of pre-checks: call api.clearCache(site, env) unconditionally, showInformationMessage, return {type:'cacheCleared'}."
  - "Render the clear-cache iconButton (data-clear, codicon clear-all) on every card (dev, test, live); do not restrict it by SYNC_KEYS."
  - "Resolve target env in clearCache(key): key 'dev' maps to state.devEnv; test/live use key directly."
  - "Wire clicks via document.querySelectorAll('[data-clear]') -> clearCache(btn.dataset.clear) in skeleton()."
  - "Run env:clear-cache in PantheonApi.clearCache, then waitForEnv(site, env, since) with default WAIT_TIMEOUT_MS."
  - "Show spinner text 'Clearing caches on ${env}…' (no 'waiting for Pantheon' wording); setBusy(key, false) on success and on caught error."
  - "On res.type 'cacheCleared' show status 'Caches cleared on ${env}.'; do not call refreshDownstream after a bare cache clear."
  - "Call api.clearCache from case 'push' only when msg.cc is set and no msg.sync; case 'deploy' never calls clearCache, it passes cc to api.deploy() --cc."
---

# Dashboard Clear Caches

## Rules

- Gate the request behind the inline confirm (`openConfirm`) in `media/main.js:clearCache` BEFORE sending; confirm is client-side, not a server round-trip.
- Send the request only after the confirm resolves non-null; Cancel never sends it.
- Do NOT add a `clearCacheCancelled` response type; none exists on either side.
- Keep `src/panel.js` `case 'clearCache'` free of pre-checks: call `api.clearCache` unconditionally.
- Do NOT call `refreshDownstream` after a bare cache clear (`clearCache` in `media/main.js` does not).
- Call `api.clearCache` from `src/panel.js` `case 'push'` only when `msg.cc` is set and no `msg.sync`.
- Never call `clearCache` from `case 'deploy'`; pass `cc` through to `api.deploy()`'s own `--cc` flag (see `mem:dom/DOM_DASHBOARD_DEPLOYS`).
- Render the icon on every card (`dev`, `test`, `live`); do NOT restrict it by `SYNC_KEYS` (unlike sync).

## Flow

| Step | Code location (file:function) | Notes |
| ---- | ------------------------------ | ----- |
| Icon button rendered | `media/main.js:skeleton()` -> `actions(key)` | `iconButton` with `data-clear="${key}"`, codicon `clear-all`, present on every card (`dev`, `test`, `live`) — unlike sync, not restricted by `SYNC_KEYS` |
| Click handler | `media/main.js:skeleton()` wiring | `document.querySelectorAll('[data-clear]')` -> `clearCache(btn.dataset.clear)` |
| Target env resolution | `media/main.js:clearCache(key)` | `key === 'dev'` maps to `state.devEnv` (selected dev/multidev env); otherwise `key` is the env name directly (`test`/`live`) |
| Inline confirm opens | `media/main.js:clearCache` -> `openConfirm(key, {...})` | Message: `Clear all caches on ${env}?`; `yesLabel: 'Yes'`; no sync/cc fields |
| Request sent | `media/main.js:clearCache` -> `request({ type: 'clearCache', site, env })` | Only sent after the confirm resolves non-null; spinner text: `Clearing caches on ${env}…` (no "waiting for Pantheon" wording) |
| Message routed | `src/panel.js:DashboardViewProvider/route` | Dispatches to `handle()` |
| Message handled | `src/panel.js:DashboardViewProvider/handle` (`case 'clearCache'`) | Calls `this.api.clearCache(site, env)` unconditionally; fires `vscode.window.showInformationMessage`; returns `{type:'cacheCleared'}` |
| Terminus call + wait | `src/api.js:PantheonApi/clearCache` | Runs `env:clear-cache`; then `waitForEnv(site, env, since)` with default `WAIT_TIMEOUT_MS` |
| UI settle | `media/main.js:clearCache` | On `res.type === 'cacheCleared'`, shows `Caches cleared on ${env}.` status block; spinner clears via `setBusy(key, false)` in all cases (success or caught error) |

## Related

- `mem:feature/FEATURE_DASHBOARD`
- `mem:dom/DOM_DASHBOARD_WORKFLOW_POLLING`
- `mem:spec/SPEC_DASHBOARD_CLEAR_CACHES`
