---
name: Dashboard Site Lock Spec Coverage
description: Coverage map for the per-card site lock (HTTP basic auth) icon, lock form and unlock confirm (tests/specs/dashboard-site-lock.feature).
metadata:
  type: spec
---

[new-memory-justified: one spec/SPEC_DASHBOARD_<SLUG> coverage map per feature file; tracks scenario → test coverage, distinct from dom/DOM_DASHBOARD_SITE_LOCK behavior]

# SPEC_DASHBOARD_SITE_LOCK

## Spec File

| Property    | Value                                    |
| ----------- | ----------------------------------------- |
| File        | `tests/specs/dashboard-site-lock.feature` |
| Feature Key | DASHBOARD                                |
| Created     | 2026-10-15                               |
| Status      | implemented                              |

## Coverage Map

| Scenario | Tested in |
| -------- | --------- |
| The lock icon shows the environment's lock status (outline dev/test/live) | `tests/webview.test.js` |
| The tooltip never reveals the credentials | `tests/api.test.js`, `tests/panel.test.js`, `tests/webview.test.js` |
| The dev card follows the selected multidev | `tests/webview.test.js` |
| Lock status refreshes with the other refreshes | `tests/webview.test.js` |
| Lock status refreshes periodically | `tests/webview.test.js` |
| Locking asks for basic auth credentials inline | `tests/webview.test.js` |
| Lock needs both a username and a password | `tests/webview.test.js` |
| Confirming the lock form locks the environment | `tests/api.test.js`, `tests/panel.test.js`, `tests/webview.test.js` |
| Unlocking asks for an inline confirm | `tests/webview.test.js` |
| Confirming unlock unlocks the environment | `tests/api.test.js`, `tests/panel.test.js`, `tests/webview.test.js` |
| Cancelling leaves the lock unchanged | `tests/webview.test.js` |
| Clicking the lock icon again closes its open form | `tests/webview.test.js` |
| Lock failure is shown | `tests/api.test.js`, `tests/panel.test.js`, `tests/webview.test.js` |
| Lock status failure is shown | `tests/webview.test.js` (incl. `A lock status error is not wiped by the card refresh`) |

Test names prefixed `site-lock › <Scenario title>`.

## Linked Artifacts

- `src/api.js` (`lockInfo`, `lock`, `unlock`), `src/panel.js` (`lockInfo`/`lock`/`unlock` cases)
- `media/main.js` (`setLockIcon`, `refreshLock`, `toggleLock`, `lockEnv`, `unlockEnv`)
- `mem:dom/DOM_DASHBOARD_SITE_LOCK`
