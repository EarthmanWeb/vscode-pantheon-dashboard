---
name: Dashboard Message Protocol
description: Webview-to-host message contract for the Pantheon dashboard — every message type, the PantheonApi methods it calls, its response type, and error propagation.
metadata:
  type: domain
  keywords: [postMessage, requestId, route, handle, remotes, setRemote, confirmModeSwitch, loggedOut, pollWorkflows]
obligations:
  - `route()` catches any `handle()` error and posts `{type:'error', requestId, message}`; the bridge rejects the request; callers render it with `fail()`.
  - Gate syncContent, clearCache, push, unlock, deploy and setMode discard behind the webview inline confirm BEFORE sending; panel.js has no server confirm.
  - Return `confirmModeSwitch` for `setMode` dev->git with non-empty diffstat and `!msg.confirmed`; resend with `confirmed: true` after the inline confirm.
  - Handle `reload` before `handle()`; it bypasses try/catch and sends no response.
  - Route auth-failure errors in `init` to `loggedOut`.
  - NEVER send lock credentials back to the webview; `lockInfo` returns only `{ locked }`.
  - Pass `msg.remote` (selected remote) to `unpushed` and `push`; a missing remote throws.
  - Save the remote per site in workspaceState (`pantheonDashboard.remote.<site>`, default origin); return a saved name missing from `remotes` as-is.
  - push: cloneContent when msg.sync, else clearCache when msg.cc; deploy: pass `cc: msg.cc && !msg.sync`, cc rides the trailing cloneContent when msg.sync.
---

# DOM_DASHBOARD_MESSAGE_PROTOCOL - Dashboard Message Protocol

Hub: `mem:feature/FEATURE_DASHBOARD`. Transport: `postMessage({ type, requestId, ...payload })`; responses carry the same `requestId`.

## Message Protocol

| webview `type` | `PantheonApi` method(s) called | Response `type` | Notes |
| --- | --- | --- | --- |
| `reload` | none | (no response — triggers window reload) | Handled before `handle()`, bypasses try/catch |
| `init` | `whoami`, `listSites`, `matchSite` (via `resolveSite`) | `loggedOut` or `init` (email, site, sites) | Auth-failure regex routes to `loggedOut` |
| `multidevs` | `listMultidevs` | `multidevs` (envs) | |
| `devInfo` | `connectionMode` | `devInfo` (mode) | |
| `setMode` | `diffstat` (git-mode guard) + `setMode` + `connectionMode` | `confirmModeSwitch` (count) or `devInfo` (mode) | Returns `confirmModeSwitch` when switching dev to git with non-empty diffstat and `!msg.confirmed`; webview opens its inline confirm and resends with `confirmed: true` |
| `diffstat` | `diffstat` | `diffstat` (files) | |
| `commit` | `commit` + `diffstat` | `diffstat` (files) | |
| `remotes` | `remotes` + `workspaceState.get` | `remotes` (remotes, remote) | `remote` = saved per-site selection (`pantheonDashboard.remote.<site>`), default `origin`; a saved name missing from `remotes` is returned unchanged |
| `setRemote` | none (`workspaceState.update`) | `remote` (remote) | Saves the selection per site; webview then re-runs the unpushed check |
| `unpushed` | `unpushedCommits(remote, branch, {fetch})` | `unpushed` (branch, commits) | `msg.remote` = selected remote; missing remote throws (see `mem:dom/DOM_DASHBOARD_COMMITS`) |
| `syncContent` | `cloneContent` | `contentSynced` | Webview gates this behind its own inline confirm BEFORE sending; `src/panel.js` has no server-side confirm or target-env restriction (see `mem:dom/DOM_DASHBOARD_CONTENT_SYNC`) |
| `clearCache` | `clearCache` | `cacheCleared` | Webview gates this behind its own inline confirm BEFORE sending |
| `push` | `push(site, env, remote, branch)` + (`cloneContent` or `clearCache`, optional) + `unpushedCommits` | `unpushed` (branch, commits) | `msg.remote` = selected remote; webview gates this behind its own inline confirm BEFORE sending; `cloneContent` runs when `msg.sync` set, else `clearCache` when `msg.cc` set |
| `pending` | `pendingCommits` | `pending` (env, commits) | |
| `workflows` | `activeWorkflows` | `workflows` (active: `{env: [names]}`, finished: `{env: id}`) | Adaptive background poll from `pollWorkflows` (5s busy/active, 15s idle, immediate on panel visible); drives card spinners for workflows of any origin (see `mem:dom/DOM_DASHBOARD_WORKFLOW_POLLING`) |
| `lockInfo` | `lockInfo` | `lockInfo` (env, locked) | Only `{ locked }` reaches the webview — credentials never leave the host (see `mem:dom/DOM_DASHBOARD_SITE_LOCK`) |
| `lock` | `lock` + `lockInfo` | `lockInfo` (env, locked) | Webview collects username/password in its inline lock form BEFORE sending |
| `unlock` | `unlock` + `lockInfo` | `lockInfo` (env, locked) | Webview gates this behind its own inline confirm BEFORE sending |
| `deploy` | `deploy` + (`cloneContent`, optional) + `pendingCommits` | `pending` (env, commits) | Webview gates this behind its own inline confirm BEFORE sending; `cc: msg.cc && !msg.sync` passed to `deploy()`; `cc` rides the trailing `cloneContent` call instead when `msg.sync` is set |

## Error Propagation

- `route()` catches any error thrown in `handle()` and posts `{ type: 'error', requestId, message: err.message }`.
- The webview bridge rejects the pending request promise; callers render it with `fail()` into the card's status area.
