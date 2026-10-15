@dashboard
Feature: Site lock
  Every card has a lock icon, left of Clear Caches, showing whether its
  environment is password-protected with HTTP basic auth. Locking asks for a
  username and password inline; unlocking asks for an inline confirm.

  Scenario Outline: The lock icon shows the environment's lock status
    Given <env> is <status>
    When the dashboard loads
    Then the <card> card shows the <icon> icon left of the Clear Caches icon
    And its tooltip reads "<tooltip>"

    Examples:
      | card | env  | status   | icon   | tooltip |
      | dev  | dev  | locked   | lock   | Locked  |
      | test | test | unlocked | unlock | Public  |
      | live | live | locked   | lock   | Locked  |

  Scenario: The tooltip never reveals the credentials
    Given live is locked with username "admin"
    When the dashboard loads
    Then the live lock icon's tooltip reads "Locked"
    And the webview never receives the username or password

  Scenario: The dev card follows the selected multidev
    Given dev is unlocked and multidev "themes" is locked
    When the user selects multidev "themes" on the dev card
    Then the dev card shows the lock icon

  Scenario: Lock status refreshes with the other refreshes
    When the user clicks Refresh, changes the site, or a workflow on an env settles
    Then the lock status of the affected cards is fetched again

  Scenario: Lock status refreshes periodically
    Given the dashboard has been idle for 60 seconds
    When the next workflow poll succeeds
    Then the lock status of every idle card is fetched again
    And no spinner is shown

  Scenario: Locking asks for basic auth credentials inline
    Given test is unlocked
    When the user clicks the lock icon on the test card
    Then an inline form slides down reading "Lock test with a username and password"
    And it has a username field and a password field
    And the "Lock" button is disabled

  Scenario: Lock needs both a username and a password
    Given the lock form is open on the test card
    When the user enters only a username
    Then the "Lock" button is disabled
    When the user also enters a password
    Then the "Lock" button is enabled

  Scenario: Confirming the lock form locks the environment
    Given the lock form is open on the test card
    When the user enters username "admin" and password "secret" and clicks "Lock"
    Then the form closes
    And the status shows a spinner with "Locking test…"
    And the host locks test with "admin" / "secret" and waits for its workflows
    And the test card shows the lock icon
    And the status reads "test locked."

  Scenario: Unlocking asks for an inline confirm
    Given live is locked
    When the user clicks the lock icon on the live card
    Then an inline confirm slides down reading "Remove the password lock from live? It will be public."

  Scenario: Confirming unlock unlocks the environment
    Given the unlock confirm is open on the live card
    When the user clicks "Unlock"
    Then the confirm closes
    And the status shows a spinner with "Unlocking live…"
    And the host unlocks live and waits for its workflows
    And the live card shows the unlock icon
    And the status reads "live unlocked."

  Scenario: Cancelling leaves the lock unchanged
    Given the lock form is open on the test card
    When the user clicks "Cancel"
    Then the form closes
    And no lock request is sent

  Scenario: Clicking the lock icon again closes its open form
    Given the lock form is open on the test card
    When the user clicks the lock icon on the test card
    Then the form closes

  Scenario: Lock failure is shown
    Given locking fails with "denied"
    When the user confirms the lock form on test
    Then the test card shows the error "denied"

  Scenario: Lock status failure is shown
    Given reading the lock status of test fails with "denied"
    When the dashboard loads
    Then the test card shows the error "denied"
