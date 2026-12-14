---
name: Dashboard Pending Commits (test/live)
description: Pending-commit list for test/live read from local git (tags, first-parent ranges, Pantheon remote match, shared fetch).
metadata:
  type: domain
  keywords: [pendingCommits, pantheonRemote, fetchPantheon, latestDeployTag, logCommits, renderPending, refreshPending, first-parent]
obligations:
  - "NEVER call Terminus for test/live pending commits; read local git only (code-log truncates to 50 chars); no fallback, errors show in the card."
  - "Match the Pantheon remote by URL (ssh://[<user>@]codeserver.dev.<site-id>.drush.in:2222/~/repository.git) in pantheonRemote, never by name; no match throws."
  - "Throw 'No pantheon_<env>_* deploy tag in this repository' when latestDeployTag finds no tag."
  - "Sort deploy tags with git tag -l pantheon_<env>_* --sort=-v:refname and take the first line (numeric; lexical puts 999 above 1000)."
  - "Pending ranges: test = <testTag>..<remote>/master, live = <liveTag>..<testTag>; both pass ['--first-parent'] to logCommits."
  - "Share one in-flight this.pantheonFetch in fetchPantheon (git fetch <remote> master --tags) so concurrent Test/Live refreshes run one fetch; clear on settle."
  - "Keep unpushedCommits on full history: logCommits extra args empty, NO --first-parent (only pendingCommits passes it)."
  - "case 'pending' -> {type:'pending', env, commits}; renderPending sets pendingCounts[env], badge 'N pending', empty 'Up to date with {source}'."
  - "Call refreshPending(env) for test and live independently on refreshAll."
  - "Deploy flow lives in mem:dom/DOM_DASHBOARD_DEPLOYS; do not duplicate it here."
---

# Dashboard Pending Commits (test/live)

Hub: `mem:dom/DOM_DASHBOARD_COMMITS`.

## Pending Commits (test/live envs — read from local git, deploy source)

- Read from local git only. No Terminus call, no fallback; errors reject and show in the card.
- Reason: Terminus 4.1.1 `env:code-log --format=json` truncates every commit message to 50 chars; local git subjects are complete.

| Behaviour | Code location (file:function) | Notes |
| --- | --- | --- |
| List pending | `src/api.js:PantheonApi.pendingCommits(site, env)` (`:187-200`) | `site` unused. test = `<testTag>..<remote>/master`; live = `<liveTag>..<testTag>` (tags = latest `pantheon_test` / `pantheon_live`). Both call `logCommits(range, ['--first-parent'])` — first-parent history only (merge commits listed, merged-in branch commits omitted). Full commit subjects. Returns `{hash, author, datetime, message}[]` |
| Find Pantheon remote | `src/api.js:PantheonApi.pantheonRemote` | Parses `git remote -v`; first remote whose URL matches `ssh://[<user>@]codeserver.dev.<site-id>.drush.in:2222/~/repository.git`. Matches by URL, never by name. No match -> Error "No Pantheon git remote (ssh://codeserver.dev.<site-id>@codeserver.dev.<site-id>.drush.in:2222/~/repository.git) in this workspace" |
| Fetch | `src/api.js:PantheonApi.fetchPantheon` | `git fetch <remote> master --tags`; in-flight promise `this.pantheonFetch` shared so concurrent Test and Live refreshes run one fetch; cleared on settle |
| Latest deploy tag | `src/api.js:PantheonApi.latestDeployTag(env)` | `git tag -l pantheon_<env>_* --sort=-v:refname`, first line (numeric order; lexical would put 999 above 1000). No tag -> Error "No pantheon_<env>_* deploy tag in this repository" |
| Git log | `src/api.js:PantheonApi.logCommits(range, extra = [])` (`:119`) | `git log <range> --date=iso-strict --format=%H%x1f%an%x1f%ad%x1f%s ...extra` -> `{hash, author, datetime, message}`; shared with `unpushedCommits` (extra empty — unpushed keeps FULL history, NO `--first-parent`); `pendingCommits` passes `['--first-parent']` |
| Route | `src/panel.js:handle` case `'pending'` | Returns `{ type: 'pending', env, commits }` |
| Deploy | `src/api.js:PantheonApi.deploy` | See `mem:dom/DOM_DASHBOARD_DEPLOYS` for full deploy + inline-confirm flow |
| Render | `media/main.js:renderPending` | Sets `pendingCounts[env]`, updates `${env}-badge` text to `"N pending"`, empty-state "Up to date with {source}" |
| UI fetch | `media/main.js:refreshPending(env)` | Called for `test` and `live` independently on `refreshAll` |
