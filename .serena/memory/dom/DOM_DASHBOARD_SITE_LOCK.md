---
name: Dashboard Site Lock
description: Per-environment HTTP basic-auth lock icon on each card — lockInfo/lock/unlock protocol, credential-hiding rule, inline lock form and unlock confirm, refresh cadence.
metadata:
  type: domain
  keywords: [lock, unlock, basic auth, lock:info, lock:enable, lock:disable, lockInfo, LOCK_POLL_MS, refreshLock]
obligations:
  - "NEVER send lock credentials to the webview: lockInfo runs terminusJson(['lock:info', '<site>.<env>']) and returns ONLY {locked: Boolean}."
  - "NEVER keep the password: Cancel sends nothing and closeConfirm clears the fields."
  - "Pass lock:enable <site>.<env> <username> <password> and lock:disable <site>.<env> as arg arrays; capture since first, then waitForEnv."
  - "panel.js case 'lock'/'unlock': api call -> info 'Locked <env>.'/'Unlocked <env>.' -> api.lockInfo -> {type:'lockInfo', env, locked}; case 'lockInfo' same reply."
  - "Render [data-lock=<key>] left of Clear Caches on every card (order sync, lock, clear); initial codicon lock, title 'Checking lock…'."
  - "setLockIcon(key, locked): codicon lock/unlock, title and aria-label ONLY 'Locked'/'Public', class locked tinted --vscode-editorWarning-foreground."
  - "Lock target env: dev card -> state.devEnv (dev or selected multidev); test/live -> key."
  - "toggleLock(key): close an open lock/unlock confirm (opts.lockConfirm) on the card; else class locked -> unlockEnv, otherwise lockEnv."
  - "lockEnv: username + password fields, 'Lock' disabled until both set; spinner 'Locking <env>…'; send {type:'lock', site, env, username, password}."
  - "unlockEnv: confirm 'Remove the password lock from <env>? It will be public.' (yes 'Unlock'); send {type:'unlock'}; status '<env> unlocked.'."
  - "refreshLock(key): no spinner, no status on success, fail(err) on error; skip a watched card; ignore a stale reply when the dev env changed mid-flight."
  - "Chain refreshLock AFTER refreshDev()/refreshPending(env) in refreshAll and on dev-env change, so a lock error is the last status write."
  - "pollWorkflows reload(key) (watch end / finished-id change) calls refreshLock(key)."
  - "LOCK_POLL_MS = 60000: a successful poll past it refreshes every idle card (not busy/watched, no open confirm); refreshAll resets lastLockPoll."
---

# DOM_DASHBOARD_SITE_LOCK

## Rules

- NEVER send lock credentials to the webview: `lockInfo` returns ONLY `{ locked: Boolean }`; username/password are dropped on the host.
- NEVER keep the password: Cancel sends nothing; `closeConfirm` clears the fields.
- Pass terminus args as arg arrays; capture `since` first, then `waitForEnv`.
- Set icon title + aria-label to `Locked`/`Public` ONLY.
- Chain `refreshLock` AFTER the card refresh so a lock error is the last status write.
- Write nothing to status on `refreshLock` success; call `fail(err)` on error.
- Skip `refreshLock` for a watched card; ignore a stale reply when the dev env changed mid-flight.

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

## Refresh Cadence

- `refreshLock(key)`: no spinner; success writes nothing to status; error → `fail(err)`; skipped for a watched card; stale reply ignored when the dev env changed mid-flight.
- Chained AFTER the card refresh: `refreshAll` and dev-env change run `refreshDev().then(() => refreshLock('dev'))`, `refreshPending(env).then(() => refreshLock(env))`.
- `pollWorkflows` `reload(key)` (watch end / finished-id change) calls `refreshLock(key)`.
- Periodic: `LOCK_POLL_MS` = 60000; after a successful workflow poll, when `Date.now() - lastLockPoll >= LOCK_POLL_MS`, refresh every idle card (not busy, not watched, no open confirm). `refreshAll` resets `lastLockPoll`. Reason: the workflow poll (5s/15s) is too frequent for 3 `lock:info` calls.

## Related

- `mem:feature/FEATURE_DASHBOARD`
- `mem:dom/DOM_DASHBOARD_WORKFLOW_POLLING`
- `mem:spec/SPEC_DASHBOARD_SITE_LOCK`
