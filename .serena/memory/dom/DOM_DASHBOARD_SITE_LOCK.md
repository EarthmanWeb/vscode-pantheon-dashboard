---
name: Dashboard Site Lock
description: Per-environment HTTP basic-auth lock icon on each card — lockInfo/lock/unlock protocol, credential-hiding rule, inline lock form and unlock confirm, refresh cadence.
metadata:
  type: domain
  keywords: [lock, unlock, basic auth, lock:info, lock:enable, lock:disable, lockInfo, LOCK_POLL_MS, refreshLock]
obligations:
  - NEVER send the lock username or password from host to webview; lockInfo returns only `{ locked }`, tooltip says only "Locked"/"Public".
  - Refresh lock status after the card's own refresh resolves, so a lock error is the last status write.
---

[new-memory-justified: new site-lock capability; no existing dom/DOM_DASHBOARD_* memory covers basic-auth lock behavior]

# DOM_DASHBOARD_SITE_LOCK

## Host (`src/api.js`, `src/panel.js`)

| Method / case | Behavior |
| ------------- | -------- |
| `PantheonApi.lockInfo(site, env)` | `terminusJson(['lock:info', '<site>.<env>'])` → returns ONLY `{ locked: Boolean }` — username/password dropped on the host |
| `PantheonApi.lock(site, env, username, password)` | capture `since`, `lock:enable <site>.<env> <username> <password>` (arg array), `waitForEnv` |
| `PantheonApi.unlock(site, env)` | capture `since`, `lock:disable <site>.<env>`, `waitForEnv` |
| `case 'lockInfo'` | → `{ type: 'lockInfo', env, locked }` |
| `case 'lock'` | `api.lock` → info message `Locked <env>.` → `api.lockInfo` → `lockInfo` response |
| `case 'unlock'` | `api.unlock` → info message `Unlocked <env>.` → `api.lockInfo` → `lockInfo` response |

## Webview (`media/main.js`)

- Icon: `actions(key)` renders `[data-lock="<key>"]` LEFT of Clear Caches on every card (order: sync, lock, clear). Initial state codicon `lock`, title `Checking lock…`.
- `setLockIcon(key, locked)`: codicon `lock`/`unlock`, title + aria-label `Locked`/`Public` ONLY, class `locked` (tinted `--vscode-editorWarning-foreground` in `media/main.css`).
- Target env: dev card → `state.devEnv` (dev or selected multidev); test/live → key.
- `toggleLock(key)`: open lock/unlock confirm (`opts.lockConfirm`) on that card → close it; else `locked` class → `unlockEnv`, otherwise `lockEnv`.
- `lockEnv`: `openConfirm` with username text + password (`type="password"`) fields, message `Lock <env> with a username and password`, yes `Lock` disabled until both non-empty → spinner `Locking <env>…` → `{type:'lock', site, env, username, password}` → icon from response, status `<env> locked.`.
- `unlockEnv`: confirm `Remove the password lock from <env>? It will be public.`, yes `Unlock` → spinner `Unlocking <env>…` → `{type:'unlock'}` → status `<env> unlocked.`.
- Cancel sends nothing; `closeConfirm` clears the fields (password never kept).

## Refresh Cadence

- `refreshLock(key)`: no spinner; success writes nothing to status; error → `fail(err)`; skipped for a watched card; stale reply ignored when the dev env changed mid-flight.
- Chained AFTER the card refresh: `refreshAll` and dev-env change run `refreshDev().then(() => refreshLock('dev'))`, `refreshPending(env).then(() => refreshLock(env))`.
- `pollWorkflows` `reload(key)` (watch end / finished-id change) calls `refreshLock(key)`.
- Periodic: `LOCK_POLL_MS` = 60000; after a successful workflow poll, when `Date.now() - lastLockPoll >= LOCK_POLL_MS`, refresh every idle card (not busy, not watched, no open confirm). `refreshAll` resets `lastLockPoll`. Reason: the workflow poll (5s/15s) is too frequent for 3 `lock:info` calls.

## Related

- `mem:feature/FEATURE_DASHBOARD`
- `mem:dom/DOM_DASHBOARD_WORKFLOW_POLLING`
- `mem:spec/SPEC_DASHBOARD_SITE_LOCK`
