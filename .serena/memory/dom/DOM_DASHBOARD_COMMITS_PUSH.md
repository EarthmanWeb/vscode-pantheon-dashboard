---
name: Dashboard Unpushed Commits, Push, and Git Remote Selection
description: Dev/multidev Git-mode unpushed-commit list, inline-confirm push flow, and per-site git remote selection.
metadata:
  type: domain
  keywords: [unpushedCommits, push, assertRemote, remotes, setRemote, pantheonDashboard.remote, loadRemotes, selectRemote, pollUnpushed, syncDev]
obligations:
  - "NEVER add a server-side confirm to src/panel.js case 'push' (no vscode.window.showWarningMessage); the confirm is inline in the webview."
  - "NEVER fall back from a missing selected remote: assertRemote throws 'Git remote \"<r>\" does not exist in this workspace...' before fetch/log/push."
  - "Call assertRemote first in unpushedCommits and push."
  - "NEVER add --first-parent to unpushedCommits; keep full history (logCommits extra args empty)."
  - "Keep one remote per site for dev and every multidev (PO D16); persist host-side only in workspaceState key pantheonDashboard.remote.<site> (default origin)."
  - "Route 'remotes' -> {type:'remotes', remotes, remote} (saved name returned as-is even if missing); 'setRemote' -> workspaceState.update, {type:'remote', remote}."
  - "Show #dev-remote only in Git mode, disabled while busy; loadRemotes runs before every Git-mode unpushed check; a missing saved remote shows as '<r> (missing)'."
  - "selectRemote closes the dev confirm, sends setRemote, sets state.remote, then refreshDev() (refetch and re-check unpushed against the new remote)."
  - "Unpushed log: assertRemote, optional git fetch <remote> <branch>, then git log <remote>/<branch>..<branch> --format=%H%x1f%an%x1f%ad%x1f%s."
  - "Map the unpushed branch in panel.js case 'unpushed': env === 'dev' ? 'master' : env; multidevs use their own branch name."
  - "Pass msg.remote and msg.fetch straight through to unpushedCommits; pollUnpushed sends state.remote and fetch:false (no network call)."
  - "Poll pollUnpushed every LOCAL_POLL_MS (5000ms) only in Git mode, idle, visible; re-render only when the signature changed and the remote is current."
  - "Gate push in syncDev via openConfirm('dev') ('Push ${count} commit(s) to ${state.remote}/${branch}? This deploys to ${env}.'); Cancel sends nothing."
  - "panel.js case 'push': api.push(site, env, msg.remote, branch) unconditionally, then cloneContent if msg.sync else clearCache if msg.cc; return unpushed."
  - "api.push: assertRemote, git push <remote> <branch>, then waitForEnv."
  - "Post push as {type:'push', site, env, remote, branch, count, cc, sync}; sync = {from, db, files} when Database or Files checked, else null."
  - "After a push succeeds re-render unpushed and call refreshDownstream('dev')."
  - "renderUnpushed sets state.unpushedCount and state.unpushedSig (hash-joined) and shows the 'Sync to {label}' button when commits exist."
---

# Dashboard Unpushed Commits, Push, and Git Remote Selection

Hub: `mem:dom/DOM_DASHBOARD_COMMITS`.

## Git Remote Selection (Git mode, dev + every multidev)

- Keep one remote per site, shared by dev and all multidevs (PO D16).
- Persist host-side only; the webview holds the current value for its requests.

| Behaviour | Code location (file:function) | Notes |
| --- | --- | --- |
| List remotes | `src/api.js:PantheonApi.remotes` | `git remote`, one name per line, git order |
| Missing-remote guard | `src/api.js:PantheonApi.assertRemote(remote)` | Runs `git remote`; throws `Git remote "<r>" does not exist in this workspace. Select another remote.` — called first by `unpushedCommits` and `push`, so nothing is fetched, logged or pushed. No fallback to another remote |
| Route `'remotes'` | `src/panel.js:handle` case `'remotes'` | Returns `{ type: 'remotes', remotes, remote }`; `remote = workspaceState.get('pantheonDashboard.remote.<site>', 'origin')` — a saved name missing from `remotes` is returned as-is |
| Route `'setRemote'` | `src/panel.js:handle` case `'setRemote'` | `workspaceState.update('pantheonDashboard.remote.<site>', msg.remote)`; returns `{ type: 'remote', remote }` |
| Key | `src/panel.js:DashboardViewProvider.remoteKey(site)` | `pantheonDashboard.remote.<site>` — sites never collide |
| Selector | `media/main.js` skeleton `#dev-remotebox` / `#dev-remote` | On the dev card title row, right of `#dev-env` (`.h2-selects`); no visible label (`title`/`aria-label` "Git remote"). Shown only in Git mode (`applyMode`); disabled with the card while busy (`setBusy`). `media/main.css`: `#dev-env` is content width minus 30px, both selects floor at 56px (`calc-size`, Chromium 129+; older keeps content width) |
| Load | `media/main.js:loadRemotes` | Called by `refreshDev` in Git mode before every unpushed check; sets `state.remotes`/`state.remote`; a saved remote missing from the list is kept selected as `<r> (missing)` so the host's guard error shows in `#dev-status` |
| Change | `media/main.js:selectRemote` | Closes the dev confirm, sends `setRemote`, sets `state.remote`, then `refreshDev()` (re-reads remotes, fetches and re-checks unpushed against the new remote) |

## Unpushed Local Commits (dev env only, Git mode)

| Behaviour | Code location (file:function) | Notes |
| --- | --- | --- |
| List unpushed | `src/api.js:PantheonApi.unpushedCommits(remote, branch, {fetch})` | `assertRemote(remote)`, optional `git fetch <remote> <branch>`, then `git log <remote>/<branch>..<branch> --format=%H%x1f%an%x1f%ad%x1f%s` (unit-separator-delimited: hash/author/datetime/message); the log runs through `logCommits` |
| Branch mapping | `src/panel.js:handle` case `'unpushed'` | `branch = env === 'dev' ? 'master' : env` — dev maps to `master`, multidevs use their own branch name |
| Route | `src/panel.js:handle` case `'unpushed'` | Returns `{ type: 'unpushed', branch, commits }`; `msg.remote` and `msg.fetch` passed straight through to `unpushedCommits` |
| Render | `media/main.js:renderUnpushed` | Sets `state.unpushedCount`/`state.unpushedSig` (hash-joined signature); shows "Sync to {label}" button when commits exist |
| Background poll | `media/main.js:pollUnpushed` | Every `LOCAL_POLL_MS` (5000ms) when dev card is in Git mode, idle, and tab visible; sends `unpushed` with `state.remote` and `fetch: false` (no network call) — only re-renders if signature changed and the remote is still the selected one |
| Push | `src/api.js:PantheonApi.push(site, env, remote, branch)` | `assertRemote(remote)`, `git push <remote> <branch>`, then `waitForEnv` |
| Inline confirm before push | `media/main.js:syncDev` -> `openConfirm('dev', {...})` | Message: `Push ${count} commit(s) to ${state.remote}/${branch}? This deploys to ${env}.`; `sync: true`, `cc: true`, `yesLabel: 'Push'` — gates the request client-side; Cancel resolves `null`, no request sent |
| Push route | `src/panel.js:handle` case `'push'` | NO server-side confirm (no `vscode.window.showWarningMessage`); calls `api.push(site, env, msg.remote, branch)` unconditionally, then: if `msg.sync` set, calls `api.cloneContent(site, msg.sync.from, msg.env, {db, files, cc: msg.cc})`; else if `msg.cc` set, calls `api.clearCache(site, msg.env)`; returns `{ type: 'unpushed', branch, commits: await api.unpushedCommits(msg.remote, branch) }` |
| Push UI | `media/main.js:syncDev` | Posts `{type:'push', site, env, remote, branch, count, cc, sync}` after confirm resolves; `sync` is `{from, db, files}` when Database or Files checked, else `null`; on success re-renders unpushed list, calls `refreshDownstream('dev')` |
