---
name: Pantheon Dashboard
description: Feature overview for the VS Code Pantheon Terminus dashboard — architecture layers, activation, message protocol, key files.
metadata:
  type: feature
  keywords: [PantheonApi, DashboardViewProvider, pantheonDashboard.site, pantheonDashboard.view, pantheonDashboard.remote, requestId, pantheon.yml, matchSite]
obligations:
  - New Terminus calls go in `src/api.js`; VS Code API stays in `src/panel.js` / `extension.js`; the webview NEVER runs commands.
  - Every `PantheonApi` mutation MUST poll `workflow:list` via `waitForEnv` until workflows started since the operation are terminal before resolving.
  - Read `mem:dom/DOM_DASHBOARD_MESSAGE_PROTOCOL` before adding or changing a webview message type, its `PantheonApi` call, response type, or error propagation.
---

# FEATURE_DASHBOARD - Pantheon Dashboard

## Rules

- Put new Terminus calls in `src/api.js`; keep VS Code API in `src/panel.js` / `extension.js`; NEVER run commands from the webview; build shell calls with arg arrays only (`src/shell.js`).
  Poll `workflow:list` via `waitForEnv` in every `PantheonApi` mutation until workflows started since the operation are terminal, before resolving.
- NEVER add native confirm dialogs (`vscode.window.showWarningMessage`) or `*Cancelled` response types to `src/panel.js`; gate destructive actions (mode-switch discard, clear-cache, content sync, push, deploy) with the inline webview confirm (`media/main.js:openConfirm`/`closeConfirm`, one `#<key>-confirm` slide-down panel per card); Cancel never sends the request.

## Feature Overview

| Property      | Value                       |
| ------------- | ---------------------------- |
| **Name**      | Pantheon Dashboard           |
| **Key**       | DASHBOARD                   |
| **Type**      | vscode_extension             |
| **Language**  | javascript (plain, no build step, no TypeScript) |
| **Framework** | VS Code extension API (webview view provider)    |

## Scope Definition / Primary Directories

| Path            | Purpose                                                        |
| ---------------- | --------------------------------------------------------------- |
| `extension.js`   | Activation entry point, status bar item                       |
| `src/`           | Extension-host logic: shell runner, Terminus/git API, webview panel/router |
| `media/`         | Webview UI assets served into the panel (JS, CSS, icons)       |
| `tests/`         | node:test unit tests + Gherkin specs (`tests/specs/`)          |
| `package.json`   | Manifest: activation events, contributed view/command/config    |

## Architecture Layers

```
media/main.js (webview)
   | postMessage({ type, requestId, ...payload })
   v
src/panel.js  DashboardViewProvider.route/handle  (message router)
   | calls PantheonApi methods
   v
src/api.js    PantheonApi  (terminus/git command builders, waitForEnv polling)
   | this.run(bin, args, cwd)
   v
src/shell.js  run(bin, args, cwd)  (login-shell execFile, arg arrays only)
   | execFile($SHELL, ['-lc', 'exec "$0" "$@"', bin, ...args])
   v
terminus / git CLIs
```

- Responses flow host -> webview tagged with the same `requestId`; errors become `{ type: 'error', requestId, message }`.

## Activation

- `extension.js` `isPantheonWorkspace()`: true if any workspace folder root contains `pantheon.yml` or `pantheon.upstream.yml`.
- `activationEvents` in `package.json`: `workspaceContains:pantheon.yml`, `workspaceContains:pantheon.upstream.yml` (zero-config gating; unloaded elsewhere).
- Sets context key `pantheonDashboard.enabled` via `setContext`; the contributed view's `when` clause gates on it.
- Registers `DashboardViewProvider` for view id `pantheonDashboard.view` (container `pantheonDashboard`, Activity Bar icon `media/icon.svg`).
- Registers command `pantheonDashboard.open` -> focuses the view.
- Creates a left-aligned status bar item (`$(cloud) Pantheon`) that runs `pantheonDashboard.open`.
- Setting KEY `pantheonDashboard.site` (string, default empty): explicit site machine name; empty means resolve by matching the workspace folder name against `terminus site:list` (`matchSite` in `src/api.js`). Resolution happens in `DashboardViewProvider.resolveSite()`.

## Message Protocol

Messages are `{ type, requestId, ...payload }`; `route()` turns handler errors into `{ type: 'error', requestId, message }`.

## Routing

| When | Read |
| --- | --- |
| Adding/changing a webview message type, its `PantheonApi` call, response type, or error propagation | `mem:dom/DOM_DASHBOARD_MESSAGE_PROTOCOL` |

## Key Files

| File             | Purpose / key symbols                                                        |
| ---------------- | ------------------------------------------------------------------------------ |
| `extension.js`   | `activate`, `isPantheonWorkspace`                                            |
| `src/shell.js`   | `run(bin, args, cwd)` — login-shell `execFile` wrapper                       |
| `src/api.js`     | `PantheonApi` (constructor, `terminus`, `terminusJson`, `git`, `whoami`, `listSites`, `listMultidevs`, `connectionMode`, `setMode`, `diffstat`, `commit`, `remotes`, `assertRemote`, `unpushedCommits`, `pendingCommits`, `logCommits`, `deploy`, `clearCache`, `cloneContent`, `push`, `workflowList`, `activeWorkflows`, `lockInfo`, `lock`, `unlock`, `waitForEnv`); `matchSite` |
| `src/panel.js`   | `DashboardViewProvider` (`resolveWebviewView`, `route`, `handle`, `resolveSite`, `remoteKey`, `html`; `workspaceState` from the extension context), `workspaceRoot` |
| `media/main.js`  | `request`/`inflight` map (requestId bridge), `skeleton`, `refreshAll`, `refreshDev`, `loadRemotes`, `selectRemote`, `refreshEnvs`, `refreshPending`, `refreshDownstream`, `openConfirm`/`closeConfirm`/`confirmFieldsHtml` (inline confirm panel), action handlers (`switchMode`/`requestSetMode`, `clearCache`, `syncContent`/`toggleSyncConfirm`, `syncDev`, `commitDev`, `deployEnv`), `init` |
| `media/main.css` | VS Code theme-variable-only styling, no hardcoded colors                     |
| `package.json`   | `contributes` (commands, viewsContainers, views, configuration), `activationEvents` |
| `.prettierrc`    | Prettier config matching project style: `singleQuote: true`, `semi: true`, `tabWidth: 2`, `trailingComma: "none"` |

## Related Memories

- Domain: `mem:dom/DOM_DASHBOARD_WORKFLOW_POLLING` (`waitForEnv` polling, downstream refresh); `mem:dom/DOM_DASHBOARD_CONNECTION_MODE` (SFTP/git mode toggle); `mem:dom/DOM_DASHBOARD_COMMITS` (SFTP commit, git push/unpushed); `mem:dom/DOM_DASHBOARD_DEPLOYS` (pending + deploy dev->test->live); `mem:dom/DOM_DASHBOARD_CLEAR_CACHE` (inline confirm + wait); `mem:dom/DOM_DASHBOARD_CONTENT_SYNC` (`cloneContent` db/files/cc); `mem:dom/DOM_DASHBOARD_SITE_LOCK` (lock icon, lock form, unlock confirm).
- Feature: `mem:feature/FEATURE_TESTS` (runner, Gherkin conventions); `mem:feature/FEATURE_DEV_STANDARDS` (style, security, versioning, commit prefixes).
- Specs: `mem:spec/SPEC_DASHBOARD_SITE_LOCK`; `mem:spec/SPEC_DASHBOARD_SESSION` (init/login/site); `mem:spec/SPEC_DASHBOARD_CONNECTION_MODE`; `mem:spec/SPEC_DASHBOARD_LOCAL_COMMITS` (diffstat/commit/push); `mem:spec/SPEC_DASHBOARD_DEPLOY`; `mem:spec/SPEC_DASHBOARD_CLEAR_CACHES`; `mem:spec/SPEC_DASHBOARD_CONTENT_SYNC`; `mem:spec/SPEC_DASHBOARD_WORKFLOWS`.

## Testing

| Suite              | File                 | Command    | Approach                                        |
| ------------------- | -------------------- | ---------- | ------------------------------------------------ |
| API / site match    | `tests/api.test.js`  | `npm test` | node:test, stubbed `run` injected via `options.run` — no live Terminus/git calls |
