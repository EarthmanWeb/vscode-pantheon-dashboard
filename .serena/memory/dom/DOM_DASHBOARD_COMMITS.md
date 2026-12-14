---
name: Dashboard Commits, Push, and Pending Deploys
description: SFTP diffstat/commit (dev), cross-env refresh and command shapes; hub routing to unpushed/push/remote and pending-commit children.
metadata:
  type: domain
  keywords: [env:diffstat, env:commit, unpushedCommits, pendingCommits, pantheonRemote, fetchPantheon, latestDeployTag, remotes, assertRemote, pantheonDashboard.remote, refreshDownstream]
obligations:
  - "Read test/live pending commits from local git only: no Terminus call, no fallback; errors reject and show in the card (env:code-log truncates to 50 chars)."
  - "Match the Pantheon remote by URL in pantheonRemote, never by name; never fall back from a missing selected remote (assertRemote throws)."
  - "NEVER add --first-parent to unpushedCommits; NEVER add a server-side confirm to panel.js case 'push' (confirm is inline in the webview)."
  - "Call assertRemote first in unpushedCommits and push; keep one remote per site for dev and all multidevs (PO D16), persisted host-side only."
  - "Call refreshDownstream(key) after commitDev, syncDev and deployEnv settle (success or failure); DOWNSTREAM = {dev: [test, live], test: [live], live: []}."
  - "Skip refreshDownstream when key === 'dev' and state.devEnv !== 'dev' (a multidev has no downstream)."
  - "Run terminus env:commit <site>.<env> --message=<msg> then waitForEnv in api.commit; return nothing so the caller re-fetches diffstat."
  - "Normalize env:diffstat JSON into {file, status, additions, deletions}[] in api.diffstat; case 'diffstat' and case 'commit' both return {type:'diffstat', files}."
  - "commitDev: read #dev-message, post 'commit', show 'Committing on ${env}…', clear the textarea, re-render diffstat, call refreshDownstream('dev')."
  - "renderDiffstat: empty-state message when no files, else a table with +additions/-deletions per file."
  - "Open mem:dom/DOM_DASHBOARD_COMMITS_PUSH for unpushed list, push flow, inline confirm, remote selection (remotes/setRemote/assertRemote)."
  - "Open mem:dom/DOM_DASHBOARD_COMMITS_PENDING for test/live pending commits, deploy tags, Pantheon remote match, shared fetch."
---

# Dashboard Commits, Push, and Pending Deploys

## Rules

- NEVER call Terminus for test/live pending commits; read local git only. Reason: Terminus 4.1.1 `env:code-log --format=json` truncates every commit message to 50 chars; local git subjects are complete.
- NEVER add a fallback for pending-commit errors; reject and show them in the card.
- NEVER match the Pantheon remote by name; match by URL in `pantheonRemote`.
- NEVER fall back to another remote when the selected remote is missing; `assertRemote` throws.
- NEVER add `--first-parent` to `unpushedCommits`; keep full history (`logCommits` extra args empty).
- NEVER add a server-side confirm to `src/panel.js` case `'push'` (no `vscode.window.showWarningMessage`); the confirm is inline in the webview.
- Call `refreshDownstream(key)` after `commitDev`, `syncDev` and `deployEnv` settle (success or failure).
- Skip `refreshDownstream` when `key === 'dev'` and `state.devEnv !== 'dev'`.
- Call `assertRemote` first in `unpushedCommits` and `push`.
- Keep one remote per site, shared by dev and all multidevs (PO D16); persist host-side only.

## Routing

| When | Read |
| --- | --- |
| Unpushed list, push flow, inline push confirm, git remote selection (dev + multidev, Git mode) | `mem:dom/DOM_DASHBOARD_COMMITS_PUSH` |
| Test/live pending commits, deploy tags, Pantheon remote match, shared fetch, `logCommits` | `mem:dom/DOM_DASHBOARD_COMMITS_PENDING` |

## SFTP Diffstat + Commit (dev env only, SFTP mode)

| Behaviour | Code location (file:function) | Notes |
| --- | --- | --- |
| List uncommitted server files | `src/api.js:PantheonApi.diffstat` | `terminus env:diffstat <site>.<env>` JSON; normalizes object-shaped response into `{file, status, additions, deletions}[]` |
| Commit server changes | `src/api.js:PantheonApi.commit` | `terminus env:commit <site>.<env> --message=<msg>`, then `waitForEnv`; returns nothing — caller re-fetches diffstat |
| Route `'diffstat'` | `src/panel.js:handle` case `'diffstat'` | Returns `{ type: 'diffstat', files }` |
| Route `'commit'` | `src/panel.js:handle` case `'commit'` | Calls `api.commit` then `api.diffstat`, returns `{ type: 'diffstat', files }` (reuses diffstat shape) |
| Render | `media/main.js:renderDiffstat` | Empty-state message when no files; else table with +additions/-deletions per file |
| Commit UI | `media/main.js:commitDev` | Reads `#dev-message`, posts `'commit'`, status text `Committing on ${env}…` (no "waiting for Pantheon" wording), clears textarea, re-renders diffstat, calls `refreshDownstream('dev')` |

## Cross-Env Refresh After Workflows Settle

| Behaviour | Code location (file:function) | Notes |
| --- | --- | --- |
| Downstream map | `media/main.js` constant `DOWNSTREAM` | `{ dev: ['test','live'], test: ['live'], live: [] }` |
| Trigger | `media/main.js:refreshDownstream(key)` | Called after `commitDev`, `syncDev` (push), and `deployEnv` settle (success or failure) — re-runs `refreshPending` for every downstream env |
| Dev-only guard | `media/main.js:refreshDownstream` | Skips downstream refresh when `key === 'dev'` and `state.devEnv !== 'dev'` (a multidev commit has no downstream test/live) |

## Terminus/Git Command Shapes (generic, no values)

- `terminus env:diffstat <site>.<env>` — JSON
- `terminus env:commit <site>.<env> --message=<msg>`
- `git remote -v`
- `git fetch <pantheon-remote> master --tags`
- `git tag -l pantheon_<env>_* --sort=-v:refname`
- `git log <testTag>..<remote>/master --date=iso-strict --format=... --first-parent`
- `git log <liveTag>..<testTag> --date=iso-strict --format=... --first-parent`
- `git remote`
- `git fetch <remote> <branch>` (selected remote, default `origin`)
- `git log <remote>/<branch>..<branch> --date=iso-strict --format=%H%x1f%an%x1f%ad%x1f%s`
- `git push <remote> <branch>`

## Related

- `mem:feature/FEATURE_DASHBOARD`
- `mem:dom/DOM_DASHBOARD_WORKFLOW_POLLING`
- `mem:dom/DOM_DASHBOARD_DEPLOYS`
- `mem:spec/SPEC_DASHBOARD_LOCAL_COMMITS`
