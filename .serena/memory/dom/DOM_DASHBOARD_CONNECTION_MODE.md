---
name: Dashboard Connection Mode Toggle
description: SFTP/Git mode toggle on the dev card, including the inline confirm for discarding uncommitted SFTP changes.
metadata:
  type: domain
  keywords: [connection:set, env:info, connection_mode, setMode, confirmModeSwitch, requestSetMode, applyMode, dev-toggle]
obligations:
  - "NEVER use a native dialog (vscode.window.showWarningMessage) for the mode-switch confirm; confirm only in-webview via openConfirm/closeConfirm (#dev-confirm)."
  - "case 'setMode' with mode git and !msg.confirmed: call diffstat; uncommitted files -> return {type:'confirmModeSwitch', count} INSTEAD of switching."
  - "Otherwise return {type:'devInfo', mode} after setMode."
  - "requestSetMode sends confirmed:false first; on confirmModeSwitch clear the dev spinner and openConfirm('dev', {message, yesLabel:'Switch to Git'})."
  - "On Yes re-send requestSetMode(env, mode, true); on Cancel closeConfirm resolves null and no confirmed:true is sent; no *Cancelled response type."
  - "Run terminus connection:set <site>.<env> <mode> --yes in api.setMode, then waitForEnv, then re-read connectionMode before returning."
  - "Read the mode via terminus env:info JSON field connection_mode in api.connectionMode."
  - "Let waitForEnv failures/timeouts throw; panel.js:route posts {type:'error', message}; requestSetMode's catch calls fail(err) into dev-status."
  - "Render the mode toggle (#dev-toggle, data-mode sftp|git) only on the dev card; it targets the env selected in #dev-env (state.devEnv: dev or a multidev)."
  - "Render no mode toggle on test/live cards; Pantheon enforces Git-only there."
  - "applyMode sets the badge text, shows #dev-commitbox in SFTP only, toggles .active on the toggle buttons."
---

# Dashboard Connection Mode Toggle

## Rules

- NEVER use a native dialog (`vscode.window.showWarningMessage`) for the mode-switch confirm; confirm only in-webview via `openConfirm`/`closeConfirm` (`#dev-confirm`). Shared inline-confirm mechanics: `mem:dom/DOM_DASHBOARD_DEPLOYS`.
- Render the toggle only on the `dev` card (`#dev-toggle` under `card-dev`); render none on `test`/`live` (Pantheon enforces Git-only there).
- Target whichever env is selected in `#dev-env`; `state.devEnv` is `dev` or a multidev name.
- Return `{ type: 'confirmModeSwitch', count }` INSTEAD of switching when `msg.mode === 'git'`, `!msg.confirmed`, and `diffstat` shows uncommitted files (SFTP->Git would discard uncommitted server changes).
- Send `confirmed: false` on the first `requestSetMode` call; re-send with `confirmed: true` only after Yes.
- On Cancel, `closeConfirm` resolves the pending promise with `null`; `requestSetMode` returns without sending `confirmed: true`.
- Do NOT send or expect any `*Cancelled` response type for this flow.
- Let `waitForEnv` failures/timeouts throw; do NOT swallow them.

## Flow

| Step | Code location (file:function) | Notes |
| --- | --- | --- |
| Read mode | `src/api.js:PantheonApi.connectionMode` | `terminus env:info` JSON, returns `connection_mode` field |
| Set mode | `src/api.js:PantheonApi.setMode` | `terminus connection:set <site>.<env> <mode> --yes`, then `waitForEnv`, then re-reads `connectionMode` |
| Route message | `src/panel.js:DashboardViewProvider.handle` (case `'setMode'`) | Pre-check: if `msg.mode === 'git'` and `!msg.confirmed`, calls `diffstat`; if uncommitted files exist, returns `{ type: 'confirmModeSwitch', count }` INSTEAD of switching; otherwise returns `{ type: 'devInfo', mode }` |
| UI trigger | `media/main.js:switchMode` -> `requestSetMode` | Sends `{ type: 'setMode', site, env, mode, confirmed }`; first call sends `confirmed: false` |
| UI confirm handling | `media/main.js:requestSetMode` | On `res.type === 'confirmModeSwitch'`, clears the dev spinner, opens inline confirm (`#dev-confirm`) via `openConfirm('dev', { message, yesLabel: 'Switch to Git' })` with the discard-count message; on confirm, re-sends `requestSetMode(env, mode, true)` |
| Toggle buttons | `media/main.js` skeleton, `#dev-toggle` click handler | `data-mode="sftp"` / `data-mode="git"` buttons call `switchMode(mode)` |
| Apply mode to UI | `media/main.js:applyMode` | Sets badge text, toggles `#dev-commitbox` visibility (SFTP only), toggles `.active` class on toggle buttons |

## Workflow Wait / Error Surfacing

- `setMode` polls via `waitForEnv` (shared helper, see `mem:dom/DOM_DASHBOARD_WORKFLOW_POLLING`) before returning the new mode.
- Any workflow failure or timeout throws from `waitForEnv`; `src/panel.js:route` catches and posts `{ type: 'error', message }`; `media/main.js` request bridge rejects; `requestSetMode`'s catch calls `fail(err)` into `dev-status`.

## Related

- `mem:feature/FEATURE_DASHBOARD`
- `mem:dom/DOM_DASHBOARD_WORKFLOW_POLLING`
- `mem:spec/SPEC_DASHBOARD_CONNECTION_MODE`
