---
name: Dashboard Workflow Polling Watch
description: Background workflow watch (any origin) in the dashboard webview: activeWorkflows poll, watch spinners, deploy blocking, and settle detection via finished ids.
metadata:
  type: domain
  keywords: [activeWorkflows, pollWorkflows, scheduleWorkflowPoll, watching, lastFinished, baselined, cardEnv, syncButtons, loadSite, LOCK_POLL_MS]
obligations:
  - "loadSite() (init and site change, NOT Refresh): drop watches, reset the finished baseline, await pollWorkflows() once, THEN refreshAll()."
  - "refreshDev/refreshPending/refreshLock return early for a watched card so setBusy(false) never un-busies it."
  - "NEVER take over a card busy with its OWN operation; its own waitForEnv drives its spinner."
  - "waitForEnv ALWAYS calls workflowList directly, NEVER joins an older in-flight call, so its data never predates the mutation."
  - "workflowList(site) is single-flight (workflowListInflight {site, promise}, cleared in .finally); activeWorkflows reuses it only for the same site."
  - "activeWorkflows(site): one workflow:list -> {active: {<env>: [names]}, finished: {<env>: newest id}}, non-BACKGROUND; read-only, no waitForEnv."
  - "Settle detection: keep lastFinished + baselined, update after every successful poll; the first poll only records the baseline, NO refresh."
  - "Later polls: idle unwatched card, no active workflow, finished[cardEnv(key)] changed -> reload(key) incl. refreshDownstream; skip keys whose watch just ended."
  - "On poll error call fail(err) on every idle, unwatched card; leave the baseline unchanged."
  - "syncButtons() disables test/live deploy while activeByEnv[UPSTREAM[env]] is non-empty; run it after every successful poll."
  - "pollWorkflows skips a tick while a poll is in flight, document.hidden, or no state.site."
  - "scheduleWorkflowPoll (one setTimeout): WORKFLOW_POLL_MS 5000 when a workflow is active or a card watched/busy, else WORKFLOW_IDLE_POLL_MS 15000."
  - "On visibilitychange to visible: clear the timer, poll immediately, reschedule."
  - "cardEnv(key): dev card -> state.devEnv (dev or selected multidev); test/live -> key."
  - "Watch start: idle card with active[env] -> watching[key] = env, setBusy(key, true), spinner '<names> running on <env>…'."
  - "Watch end (no active workflow on the watched env, or dev env changed): clear watch, setBusy(false), clear status, syncButtons(), reload(key)."
  - "Settle detection covers runs that start+finish between polls, ran while hidden, or failed; one redundant refresh after a card's own op is accepted."
  - "reload(key) = refreshDev/refreshPending, refreshDownstream(key), refreshLock(key); every LOCK_POLL_MS (60 s) a poll refreshes idle cards' locks."
---

# DOM_DASHBOARD_WORKFLOW_POLLING_WATCH

Child of the hub `mem:dom/DOM_DASHBOARD_WORKFLOW_POLLING` (waitForEnv contract, callers, downstream refresh).

## Background Workflow Watch (any origin)

- Single-flight list (`src/api.js:202-211` `workflowList(site)`): records `this.workflowListInflight = { site, promise }`, cleared in `.finally` when still the same entry. `activeWorkflows` (`:217-221`) reuses that in-flight promise when `inflight.site === site`, else calls `workflowList`. `waitForEnv` (`:293`) ALWAYS calls `workflowList` directly — NEVER joins an older call, so its data NEVER predates the mutation it waits on.
- Host: `src/api.js:PantheonApi.activeWorkflows(site)` — ONE (possibly shared in-flight) `workflow:list <site>` call, returns `{ active, finished }`. `active` = `{ <env>: [<workflow name>, ...] }` for non-terminal workflows not matching `BACKGROUND_WORKFLOWS`; `{}` when none. `finished` = `{ <env>: <id> }` — id of the newest (largest `finished_at`) terminal (succeeded/failed/aborted) non-`BACKGROUND_WORKFLOWS` workflow on that env; env absent when none. Read-only, NEVER calls `waitForEnv`. Routed by `src/panel.js` `case 'workflows'` → `{ type: 'workflows', active, finished }`.
- Load order: `media/main.js:loadSite()` (called by `init()` and the site-select change; NOT the Refresh button) drops the old site's watches, resets the finished baseline, `await pollWorkflows()` once, THEN `refreshAll()` — deploy blocking (`activeByEnv`/`UPSTREAM` in `syncButtons`) and watch spinners apply before any card data loads. `refreshDev`/`refreshPending`/`refreshLock` return early for a watched card (its watch-end `reload` refreshes it), so a refresh's `setBusy(false)` never un-busies a watched card. A load-time poll error is overwritten by the following `refreshAll` statuses.
- Deploy blocking: `syncButtons()` disables `test`/`live` deploy while `activeByEnv[UPSTREAM[env]]` is non-empty (`UPSTREAM`: test <- dev, live <- test); `activeByEnv` = latest poll's `active`, `syncButtons()` runs after every successful poll.
- Lock refresh: `reload(key)` also calls `refreshLock(key)`; every `LOCK_POLL_MS` (60s) a successful poll refreshes lock status of idle cards (see `mem:dom/DOM_DASHBOARD_SITE_LOCK`).
- Webview: `media/main.js:pollWorkflows`, scheduled by `startWorkflowPolling` after `loadSite`; skips a tick while a poll is in flight, `document.hidden`, or no `state.site`.
- Cadence: self-scheduling `setTimeout` chain (`scheduleWorkflowPoll`, single timer) — `WORKFLOW_POLL_MS` = 5000ms while any workflow is active (`anyActive`), any card is watched, or any card has class `busy`; `WORKFLOW_IDLE_POLL_MS` = 15000ms otherwise (`workflowPollDelay`; constants `media/main.js:638-639`). First tick 5000ms after start. `visibilitychange` to visible → clear timer, poll immediately, reschedule (`:726-731`).
- Card env: `cardEnv(key)` — dev card → `state.devEnv` (dev or selected multidev), test/live → key.
- Watch start: card idle (not busy, not watched) and `active[env]` non-empty → `watching[key] = env`, `setBusy(key, true)`, spinner `<names> running on <env>…`.
- Watch end: first poll with no active workflow on the watched env, or dev-card env changed → clear watch, `setBusy(false)`, clear status, `syncButtons()`, reload via the local `reload(key)` helper (`refreshDev` / `refreshPending`, then `refreshDownstream(key)`).
- A card busy with its OWN operation is never taken over — its own `waitForEnv` already drives its spinner.
- Poll error → `fail(err)` on every idle, unwatched card.

### Settle detection (finished id)

- Response carries `finished` = `{ <env>: <id of newest terminal workflow by finished_at> }` (`src/api.js:226-239`). Webview keeps `lastFinished` (env→id) + `baselined`; both updated at the end of every successful poll (`media/main.js:696-697`).
- First successful poll only records the baseline — NO refresh.
- Later polls (`media/main.js:686-692`): `baselined`, card idle (not watching, not busy), no active workflow on its env, and `finished[cardEnv(key)] !== lastFinished[cardEnv(key)]` → `reload(key)` (card reload + `refreshDownstream`). A changed id fires even when the workflow started and ended between two polls (never seen as active).
- Skip a key whose watch ended this poll (no double refresh).
- Covers: workflows that start+finish between two polls (5s busy / 15s idle); workflows that ran while `document.hidden` (baseline survives hidden ticks; first visible poll catches it); failed/aborted runs.
- Poll error leaves the baseline unchanged.
- A card busy with its own op is NOT refreshed by this path.
- Accepted: one redundant refresh possible after a card's own op when no poll fell between workflow end and op settle.
