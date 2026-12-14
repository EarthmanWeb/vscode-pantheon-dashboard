---
name: Dashboard Deploys (dev -> test -> live)
description: Deploy flow for test/live cards including the inline confirm panel and optional combined sync.
metadata:
  type: domain
  keywords: [env:deploy, deployEnv, pendingCommits, renderPending, refreshPending, openConfirm]
obligations:
  - "NEVER overwrite a user-edited note: renderPending prefills ${env}-note only when empty or equal to notePrefill[env] (pending subjects, newline-joined)."
  - "Pass cc to api.deploy only when no sync is requested (cc: msg.cc && !msg.sync); with msg.sync call cloneContent(site, sync.from, env, {db, files, cc}) after."
  - "Live deploy confirm offers cc only (sync: env === 'test'); the test confirm offers Sync-from, Database, Files, Clear-caches, all unchecked by default."
  - "Enable deploy only when note non-empty AND pendingCounts[env] > 0 AND no upstream workflow active (test <- dev, live <- test); syncButtons() after every poll."
  - "Render the deploy button only on test and live (deployCard() in skeleton); labels fix direction: Deploy Dev -> Test, Deploy Test -> Live."
  - "On Cancel send nothing (no deployCancelled type); deployEnv returns; never use native showWarningMessage for deploy."
  - "deployEnv adds env to deploying before the confirm, removes it on Cancel or settle; syncButtons disables note, note-clear, deploy while deploying/busy."
  - "Confirm 'Deploy ${count} commit(s) to ${ENV}?' (yes 'Deploy', cc); send {type:'deploy', site, env, note, count, cc, sync} with sync {from, db, files} or null."
  - "Route via panel.js case 'deploy'; reply by requestId with result or {type:'error'}; on success showInformationMessage and return {type:'pending', env, commits}."
  - "api.deploy runs env:deploy --note= [--cc], then waitForEnv (poll workflow:list every POLL_MS, exclude BACKGROUND_WORKFLOWS, timeout WAIT_TIMEOUT_MS)."
  - "On settle deployEnv clears the note, renderPending(env, commits), clears the spinner, then refreshDownstream(env) on success or failure."
  - "#${env}-note-clear (codicon close, .clearable, top-right) empties the note, calls syncButtons(), focuses the textarea."
  - "confirmFieldsHtml: opts.sync renders Sync-from + Database/Files (unchecked); opts.cc always renders Clear-caches-afterwards."
  - "Inline confirm ids per card: #${key}-confirm (.slide, inert when closed), -msg, -fields, -yes, -cancel; sync adds -from, -db, -files; cc adds -cc."
  - "openConfirm(key, opts) resolves null (Cancel) or {from, db, files, cc} (Yes); opening a new confirm resolves the old one null via closeConfirm."
---

# Dashboard Deploys

## Rules

- NEVER overwrite a user-edited note: `renderPending(env, commits)` sets `${env}-note` to pending commit messages joined by `\n` (full git subjects, not Terminus' 50-char code-log text) ONLY when the note is empty or equals the last prefill (`notePrefill[env]`); a pending-list reload never overwrites an edit.
- NEVER use a native dialog (`vscode.window.showWarningMessage`) for deploy; none exists in `src/panel.js`.
- On Cancel send nothing: closing the inline confirm resolves `null` and `deployEnv` returns. No `deployCancelled` response type exists on either side.
- Pass `cc` to `api.deploy` ONLY when no sync is requested: `{ cc: msg.cc && !msg.sync }`; with `msg.sync`, call `api.cloneContent(site, msg.sync.from, msg.env, {db, files, cc: msg.cc})` afterwards (cc rides on the trailing clone).
- Expose the deploy button only on `test` and `live` cards (`deployCard()` in `media/main.js:skeleton`).
- Fix direction by label, not configuration: `test` card = "Deploy Dev -> Test"; `live` card = "Deploy Test -> Live".
- Offer `cc` only in the live deploy confirm: `sync: env === 'test'` in `media/main.js:deployEnv` is `false` for live.
- Offer Sync-from/Database/Files/Clear-caches in the test deploy confirm, all unchecked by default.
- Enable deploy only when the note is non-empty AND `pendingCounts[env]` > 0 AND no active workflow on the upstream env.
- Re-run `syncButtons()` after every successful poll.
- Add `env` to the `deploying` Set on click, BEFORE the confirm opens; remove on Cancel or after the deploy request settles.
- Disable `${env}-note`, `${env}-note-clear`, `${env}-deploy` in `syncButtons()` while `deploying.has(env)` or the card is `busy`.
- Run `refreshDownstream(env)` on success AND failure.
- Resolve a new `openConfirm` on a card that already has one open by resolving the old one `null` first (`closeConfirm`).

## Flow

| Step | Code location (file:function) | Notes |
| ---- | ------------------------------ | ----- |
| User clicks deploy button | `media/main.js:deployEnv(env)` | `env` is `'test'` or `'live'`; note textarea value read from `${env}-note` |
| Inline confirm opens | `media/main.js:deployEnv` -> `openConfirm(env, {...})` | Message: `Deploy ${count} commit(s) to ${ENV}?`; `sync: env === 'test'` (live never offers sync fields, only `cc`); `cc: true`; `yesLabel: 'Deploy'` |
| Confirm fields | `media/main.js:confirmFieldsHtml` | When `opts.sync`: renders Sync-from select + Database/Files checkboxes (all unchecked by default); always renders Clear-caches-afterwards checkbox when `opts.cc` |
| Button enablement | `media/main.js:skeleton()` (disabled logic), `media/main.js:syncButtons()` | Deploy button disabled unless note non-empty AND `pendingCounts[env]` > 0 AND no active workflow on the upstream env (`UPSTREAM`: test <- dev, live <- test; `activeByEnv` = latest `pollWorkflows` `active` map, `syncButtons()` re-run after every successful poll) |
| Request sent | `media/main.js:deployEnv` -> `request({ type: 'deploy', site, env, note, count, cc, sync })` | `sync` is `{from, db, files}` or `null`; `cc` is the confirm's cc checkbox value |
| Message routed | `src/panel.js:DashboardViewProvider/route` | Dispatches to `handle()`, posts result or `{type:'error'}` back by `requestId` |
| Message handled | `src/panel.js:DashboardViewProvider/handle` (`case 'deploy'`) | Calls `this.api.deploy(site, env, note, { cc: msg.cc && !msg.sync })` — cc goes on the deploy call ONLY when no sync is requested; if `msg.sync`, also calls `this.api.cloneContent(site, msg.sync.from, msg.env, {db, files, cc: msg.cc})` afterwards — cc rides on the trailing clone instead |
| Terminus call + wait | `src/api.js:PantheonApi/deploy` | Runs `env:deploy` with `--note=`; optional `--cc`; then calls `waitForEnv` |
| Workflow settle wait | `src/api.js:PantheonApi/waitForEnv` | Polls `workflow:list` every `POLL_MS` until workflows started since the call are terminal; `BACKGROUND_WORKFLOWS` regex excludes housekeeping flows; default timeout `WAIT_TIMEOUT_MS` |
| Success feedback | `src/panel.js` (`case 'deploy'`) | `vscode.window.showInformationMessage` fires; returns `{type:'pending', env, commits}` |
| UI settle | `media/main.js:deployEnv` | Clears note field, calls `renderPending(env, commits)`, clears spinner |
| Downstream refresh | `media/main.js:deployEnv` -> `refreshDownstream(env)` | `DOWNSTREAM` map: `dev` -> `['test','live']`, `test` -> `['live']`, `live` -> `[]`; re-fetches pending-commit counts for every downstream env, success or failure |

## Note Clear Button

- `#${env}-note-clear` (codicon `close`, `.clearable` wrapper, absolutely positioned top-right in `media/main.css`) empties the note, calls `syncButtons()`, focuses the textarea.

## Shared Inline Confirm Mechanics (`media/main.js`)

- One inline confirm per card: `#${key}-confirm` (`.slide`, `inert` when closed), plus `-msg`, `-fields`, `-yes`, `-cancel` child ids; sync-specific fields add `-from`, `-db`, `-files`; cc adds `-cc`.
- `openConfirm(key, { message, sync, cc, yesLabel, requireContent })` renders the panel and resolves `null` (Cancel) or `{ from, db, files, cc }` (Yes); only the fields requested via `opts` are populated.

## Related

- `mem:feature/FEATURE_DASHBOARD`
- `mem:dom/DOM_DASHBOARD_WORKFLOW_POLLING`
- `mem:spec/SPEC_DASHBOARD_DEPLOY`
