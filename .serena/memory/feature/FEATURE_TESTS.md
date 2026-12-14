---
name: Test Suite
description: Test runner, verification approach, and task-completion checklist for this project.
paths:
  - tests/**
obligations:
  - "NEVER use test.fixme() or test.skip(); 100% scenario coverage required."
  - "NEVER assert.deepEqual an object built inside media/main.js (jsdom realm) against a test-file literal; compare fields individually."
  - "NEVER mutate src/ or media/ to prove a test can fail; mutate a copy in the OS tmp dir and load that."
  - "Run project scripts from the project root: npm test (node:test, stubbed runner, no Terminus); node --check <file> for a syntax check."
  - "Read FEATURE_TESTS before running tests; swe_pre_bash_test_gate.py blocks test runners until .serena/streams/.test_feature_{session_id} exists."
  - "One .feature file per logical feature area in tests/specs/, named [feature-key]-[slug].feature; author with /swe-gherkin-spec, TDD with /swe-gherkin-dev."
  - "Cover happy path, errors, edge cases and state transitions; map each Given/When/Then step 1:1 to a test assertion."
  - "Keep a SPEC_[KEY]_[SLUG] memory per Gherkin spec tracking coverage status."
  - "Prompt specs at feature onboarding, enforce at WF_ARCH_REVIEW; at WF_VERIFY check whether existing specs need new scenarios."
  - "Name tests `<spec slug> › <Scenario title>` matching tests/specs/dashboard-*.feature; stub Terminus, no live calls."
  - "Use tests/helpers/vscode-stub.js for src/panel tests, tests/helpers/webview.js (jsdom) for media/main.js; keep the webview helper generic over types."
  - "Answer the remotes handshake in hand-written webview tests with replyRemotes; boot() accepts remote options."
  - "Keep tests in tests/*.test.js, helpers in tests/helpers/, specs in tests/specs/."
metadata:
  type: feature
---

# FEATURE_TESTS - Test Suite

## Rules

- NEVER use `test.fixme()` or `test.skip()`; 100% scenario coverage required.
- NEVER `assert.deepEqual` an object built inside `media/main.js` (jsdom realm) against a test-file literal; prototypes differ across realms and the assert fails. Compare fields individually.
- NEVER mutate `src/` or `media/` to prove a test can fail; mutate a copy in the OS tmp dir and load that.
- ALWAYS use project scripts; run all commands from the project root.
- Read FEATURE_TESTS before running tests; the test gate blocks runners until it is read.
- Stub Terminus in tests; make no live calls.
- Name tests `<spec slug> › <Scenario title>` matching `tests/specs/dashboard-*.feature`.
- Answer the remotes handshake in hand-written webview tests with `replyRemotes`; `boot()` accepts remote options.

## Feature Overview

| Property      | Value          |
| ------------- | -------------- |
| **Name**      | Test Suite     |
| **Key**       | TESTS          |
| **Type**      | infrastructure |
| **Language**  | JavaScript     |
| **Framework** | node:test (built-in) + jsdom (webview UI tests) — stubbed runner, no Terminus needed |

## Running Tests

```bash
npm test          # node:test unit tests, stubbed runner — no Terminus needed
node --check …    # syntax check for a single file
```

### Test Gate

- The test gate hook (`swe_pre_bash_test_gate.py`) **blocks** direct test runner commands until this memory has been read in the current session.

1. `swe_pre_bash_test_gate.py` intercepts Bash commands matching test patterns.
2. It checks for sentinel file: `.serena/streams/.test_feature_{session_id}`.
3. If missing -> **blocks** with instruction to read FEATURE_TESTS.
4. When FEATURE_TESTS is read, `swe_post_read_state.py` calls `create_feature_sentinel(session_id, 'test')`, which creates the sentinel.
5. Subsequent test commands pass instantly (file existence check).

## Gherkin BDD Specs

Gherkin `.feature` files define testable behavioral specifications using Given/When/Then syntax.

| Property            | Value                          |
| ------------------- | ------------------------------ |
| **Specs Directory** | `tests/specs/`                 |
| **File Pattern**    | `[feature-key]-[slug].feature` |
| **Spec Authoring**  | `/swe-gherkin-spec [KEY]`      |
| **TDD from Spec**   | `/swe-gherkin-dev [slug]`      |

### Workflow Integration

- **New features**: prompt Gherkin specs during `/swe-feature-onboard`; enforce at `WF_ARCH_REVIEW`.
- **Feature additions**: at `WF_VERIFY` check if existing specs need new scenarios for changed behavior.
- **Spec memories**: each spec creates a `SPEC_[KEY]_[SLUG]` memory tracking coverage status.

### Convention

- One `.feature` file per logical feature area.
- Scenarios cover happy path, error cases, edge cases, and state transitions.
- Each Given/When/Then step maps 1:1 to a test assertion.

## Scope Definition

### Primary Directories

| Directory       | Purpose                                              |
| --------------- | ------------------------------------------------------ |
| `tests/`        | Root of the test suite (node:test, `tests/*.test.js`) |
| `tests/helpers/`| Shared test harnesses (fake `vscode`, jsdom webview)  |
| `tests/specs/`  | Gherkin BDD specification files                       |

### Helpers

| File                              | Purpose                                                                                      |
| ------------------------------------ | ------------------------------------------------------------------------------------------- |
| `tests/helpers/vscode-stub.js`    | Fake `vscode` module (hooks `Module._load`/`_resolveFilename`) for `require('../src/panel')` in tests. Records `showWarningMessage`, `showInformationMessage`, `executeCommand`, `getConfiguration(section).get(key)`, `workspaceFolders`, `Uri.joinPath` calls. `install()`/`uninstall()`/`reset()`/`configure({ config, workspaceFolders })`/`getCalls()`. |
| `tests/helpers/webview.js`        | jsdom harness for `media/main.js`. `load()` returns `{ window, document, posted, tick, reply(msg, response), replyError(msg, message), waitFor(predicate, opts), nextRequest(type), consume(msg), setHidden(hidden), $, text, click, check, type }`. `boot(h, { email, site, sites, multidevs, devMode, diffstatFiles, unpushedBranch, unpushedCommits, remotes, remote, unpushedError, pendingTest, pendingLive })` drives the init -> multidevs -> devInfo -> diffstat or remotes+unpushed -> pending(test/live) handshake; `replyRemotes(h, remotes, remote)` answers the Git-mode `remotes` request in hand-written handshakes to a loaded dashboard. Generic over message `type`s only — does not depend on confirm DOM ids, so it survives UI rewrites. |

## Test Runner Config

| Setting       | Value                                 |
| ------------- | -------------------------------------- |
| **Framework** | `node:test` (built-in `node --test`)  |
| **Root**      | `tests/`                                |

## Test Suites

| Suite              | File                   | Focus                                                                                                   |
| ------------------ | ---------------------- | ----------------------------------------------------------------------------------------------------------- |
| API / site match   | `tests/api.test.js`    | `PantheonApi` logic — test names prefixed `<spec slug> › <Scenario title>` matching `tests/specs/dashboard-*.feature`; stubbed, no live Terminus calls |
| Harness smoke test | `tests/harness.test.js`| Boots `tests/helpers/webview.js` against current `media/main.js` and asserts dev/test/live cards render — proves the harness works, not scenario coverage |
| Message router     | `tests/panel.test.js`  | `DashboardViewProvider.handle/route/html` with a fake recording `api` and stubbed `vscode` via `tests/helpers/vscode-stub.js`; asserts no `showWarningMessage` |
| Webview UI         | `tests/webview.test.js`| Webview UI behavior (inline confirms, payloads, poll, statuses) via `tests/helpers/webview.js` (jsdom) |
