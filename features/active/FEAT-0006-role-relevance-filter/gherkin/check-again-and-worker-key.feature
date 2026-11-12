# Source: EPIC-0006 prd.r3.md — User story 8; Acceptance criteria AC-7.2 to AC-7.6, AC-7.8, AC-7.9, AC-7.10 (D11, D12)
# r2 tenancy (prd.r2): "the Candidate" is the session Candidate, the Operator Ada unless a scenario names another.
#   Posting facts (title, role family, seniority marker, posted date) are shared; Job criteria, status and counts
#   belong to each Candidate. Cross-Candidate cases live in per-candidate-tenancy.feature. Copy: copy-deck.md keys.
# "Check again" re-queues every VISIBLE posting with status "evaluation_failed" (any failure kind), every visible
#   posting with status "not_checked" (AC-4.3) and (r4, AC-7.3) every visible stuck "checking" posting (AC-7.11). It is a
#   CSRF-protected dashboard write. Each posting is queued at most once.
# r1 placement (AC-7.3, P13): the action sits at page level, above the tabs. It is the same on every tab and under
#   every Posting filter, because it ignores both. It shows whenever its count is above zero; the page does not try to
#   detect whether the worker has the key.
# r1 count (AC-7.3, P14): one combined count of visible failed and visible not-checked postings.
# r1 status and counts (AC-7.10, P11). Each visible posting is in exactly one row:
#   | status                | "Check again" count | waitingToBeCheckedCount |
#   | not_checked           | yes                 | no                      |
#   | checking, not stuck   | no                  | no                      |
#   | checking, stuck (r4)  | yes                 | no                      |
#   | waiting_to_be_checked | no                  | yes                     |
#   | evaluation_failed     | yes                 | no                      |
#   | skipped (any reason)  | no                  | no                      |
#   r4 (prd.r4 AC-7.10, AC-7.11): a "checking" posting is stuck when it entered "checking" more than 15 minutes ago and
#   no evaluation of it holds the per-pair evaluation lock. One that entered "checking" 15 minutes ago or less, or whose
#   evaluation holds the lock however long it has run, is not stuck. In this file a "checking" posting without a stated
#   entered-checking time entered "checking" at the request moment, so it is not stuck. Stuck behaviour (boundaries,
#   claims, scheduled re-queue) is specified in stuck-checking-recovery.feature.
#   r5 (prd.r3, PROPOSAL P16): "not_checked" applies only to a posting that would otherwise start as "checking". A
#   pre-filter skip keeps "skipped" / "not_software_role" (always off-target, so never visible); a posting with no
#   supported application system, including an undated remote-board posting not resolved through an ATS, keeps
#   "skipped" / "unsupported_application_system" and is never counted toward "Check again".
#   Pressing "Check again" moves counted postings to "checking"; a posting the cost pause then stops moves to
#   "waiting_to_be_checked". Hidden postings count in none of these.
# r1 global pause (AC-7.9, P10): during the global pause "Check again" is accepted and its postings are evaluated, as
#   for a pasted link; a posting it ranks feeds an automatic Application only after resume. During the cost pause the
#   AC-7.4 rule applies instead: queued, no model call, wait.
# r2 copy (copy-deck B5): panel postings.checkAgain.panel.text ("{n} postings on your board haven't been checked."),
#   button "Check again", dialog title postings.checkAgain.dialog.title ("Check {n} postings again?"), body
#   postings.checkAgain.dialog.body ("Each check uses AI spend and counts toward this month's cost ceiling. ..."), confirm
#   postings.checkAgain.dialog.confirm ("Check {n} postings"), toasts postings.checkAgain.toast.queued
#   ("{k} postings queued for a check.") and postings.checkAgain.toast.nothingNew.
# r2 tenancy (AC-7.3 to AC-7.5): "Check again" acts for the session Candidate only. Until EPIC-0002 slice D only the
#   Operator's postings are evaluated (EPIC-0002 D13): a non-Operator's counted postings move to
#   "waiting_to_be_checked", no model call, no spend; the response's "queued" is the number moved. The spend ceiling
#   stays installation-wide. Non-Operator and isolation scenarios are in per-candidate-tenancy.feature.
# Each queued posting goes through the normal evaluation path: one metered model call each, reserved against the
#   existing monthly ceiling (slice 7). No new budget, cap or price.
# All model calls go to the model gateway fake (AC-7.8, D12). No live Anthropic call; no real spend.
# Auth/CSRF copy is the existing EPIC-0001 api-contract.md text.
# r3 (api-contract.md v1.18.0): the "Check again" count is the list response's "recheckableCount". The request body is
#   absent or exactly {}; any field, or a body that is not an object, is 400 "bad_request" with no field-level errors,
#   and nothing is claimed or queued. The response reports "queued" (newly claimed rows) and "movedTo" ("checking" for
#   the Operator, "waiting_to_be_checked" for every non-Operator until EPIC-0002 slice D). A response that does not match
#   that shape shows postings.checkAgain.dialog.errorNet. The non-Operator waiting toast is in per-candidate-tenancy.feature.
# Unless stated: today in WAT is 2026-10-24; Job criteria are the EPIC-0006 defaults; every posting is dated
#   2026-10-20 and titled with a target family; the Career Profile is approved; the provider is approved and the
#   model gateway fake has a configured key; the global and cost pauses are off; the ceiling is USD 50.00.

Feature: "Check again" re-queues failed postings, and the worker receives the Anthropic key
  As the product owner
  I want the worker to receive the Anthropic key from compose and one action that re-checks failed postings
  So that I can recover the 929 failures in one step within the spend ceiling

  Background:
    Given today in WAT is 2026-10-24
    And the Candidate's Job criteria are the EPIC-0006 defaults
    And the Candidate is signed in to the dashboard with their Google account
    And the model gateway fake records every call and every spend reservation

  # ── Compose: worker key (AC-7.2) ────────────────────────────

  @happy @AC-7.2
  Scenario: The worker service receives ANTHROPIC_API_KEY and ANTHROPIC_MODEL from the same sources and defaults as the api
    Given the repository's docker-compose.yml
    When the worker service's environment is read
    Then it sets "ANTHROPIC_API_KEY" to "${ANTHROPIC_API_KEY:-}"
    And it sets "ANTHROPIC_MODEL" to "${ANTHROPIC_MODEL:-claude-haiku-5-5}"
    And the api service sets both variables to the same expressions

  @happy @AC-7.2
  Scenario: With ANTHROPIC_API_KEY set in the environment, the resolved worker config holds it
    Given the shell environment sets ANTHROPIC_API_KEY to "sk-ant-test-0000" and leaves ANTHROPIC_MODEL unset
    And the required .env values are set to test values
    When "docker compose config" resolves the worker service
    Then the worker's ANTHROPIC_API_KEY is "sk-ant-test-0000"
    And the worker's ANTHROPIC_MODEL is "claude-haiku-5-5"

  @sad @AC-7.2
  Scenario: With ANTHROPIC_API_KEY unset, the worker config resolves to an empty key and compose does not fail
    Given the shell environment and .env leave ANTHROPIC_API_KEY unset
    And the required .env values are set to test values
    When "docker compose config" resolves the worker service
    Then it succeeds
    And the worker's ANTHROPIC_API_KEY is empty

  @happy @AC-7.2
  Scenario: No other worker setting changes
    Given the worker service environment before this epic is recorded
    When the worker service environment after this epic is compared with it
    Then the only added keys are "ANTHROPIC_API_KEY" and "ANTHROPIC_MODEL"
    And no other key, volume, command, network or restart setting differs

  @permission @AC-7.2
  Scenario: The key lives only in the server environment
    Given the worker has ANTHROPIC_API_KEY "sk-ant-test-0000"
    When a check runs and the dashboard, the API responses, the database and the worker logs are searched
    Then "sk-ant-test-0000" appears in none of them

  # ── Happy path: the action (AC-7.3) ─────────────────────────

  @happy @AC-7.3 @AC-7.10
  Scenario: The action shows one combined count of visible failed and not-checked postings
    Given these Job Postings are stored:
      | posting                              | role family          | status                | failure kind   | hidden because |
      | Senior Frontend Engineer at Globex   | senior_frontend      | evaluation_failed     | not_configured |                |
      | Senior Backend Engineer at Hooli     | backend              | evaluation_failed     | provider_error |                |
      | Fullstack Engineer at Initech        | fullstack            | evaluation_failed     | timed_out      |                |
      | Senior Software Engineer at Lumon    | software_engineering | not_checked           |                |                |
      | Senior iOS Engineer at Pied Piper    | mobile               | checking              |                |                |
      | Lead Engineer at Vandelay            | technical_lead       | waiting_to_be_checked |                |                |
      | Solutions Architect at Acme          | solutions_customer   | evaluation_failed     | not_configured | off-target     |
      | TAM Architect at Umbrella            | solutions_customer   | not_checked           |                | off-target     |
      | Product Engineer at Contoso          | product_engineering  | ranked                |                |                |
    When the Candidate opens the Job Postings page
    Then the "Check again" action shows the single count 4
    And it shows no separate count for failed or not-checked postings

  @happy @AC-7.10 @AC-7.11 @r4
  Scenario Outline: Each visible status counts in exactly one of the two counts, or neither
    Given the only visible Job Posting is "Senior Frontend Engineer at Globex" with status "<status>"
    And it entered its status <minutes in status> minutes before the request
    And an evaluation of it <evaluation> the evaluation lock
    When the Job Postings list is requested with tab "all"
    Then the "Check again" count is <check again count>
    And "waitingToBeCheckedCount" is <waiting count>

    # r4: the "checking" row is split. Only a stuck "checking" posting (more than 15 minutes, no lock) counts.
    Examples:
      | status                | minutes in status | evaluation    | check again count | waiting count |
      | not_checked           | 0                 | does not hold | 1                 | 0             |
      | checking              | 0                 | does not hold | 0                 | 0             |
      | checking              | 60                | holds         | 0                 | 0             |
      | checking              | 60                | does not hold | 1                 | 0             |
      | waiting_to_be_checked | 0                 | does not hold | 0                 | 1             |
      | evaluation_failed     | 0                 | does not hold | 1                 | 0             |
      | ranked                | 0                 | does not hold | 0                 | 0             |
      | skipped               | 0                 | does not hold | 0                 | 0             |
      | excluded              | 0                 | does not hold | 0                 | 0             |

  @happy @AC-7.10 @AC-4.3
  Scenario Outline: A posting skipped when stored keeps its skip reason and counts in neither count once visible
    # r5 (PROPOSAL P16): a store-time skip never becomes "not_checked".
    Given the Candidate's target Role families include every family
    And the only Job Posting is "<posting>", stored as "skipped" with skip reason "<reason>"
    And it was dated 2026-10-20 by a later backfill
    When the Job Postings list is requested with tab "all"
    Then its status is still "skipped" with skip reason "<reason>"
    And the "Check again" count is 0
    And "waitingToBeCheckedCount" is 0

    Examples:
      | posting                                     | reason                         |
      | Senior Frontend Engineer at Himalayas Co    | unsupported_application_system |
      | Senior Backend Engineer at Remotive Co      | unsupported_application_system |

  @happy @AC-7.10 @AC-1.7
  Scenario: A pre-filter skip is never visible, so it counts in neither count even when every family is targeted
    Given the Candidate's target Role families include every family
    And the only Job Posting is "Data Scientist at Initech" dated 2026-10-20, stored as "skipped" with skip reason "not_software_role" and no role family
    When the Job Postings list is requested with tab "all"
    Then the response lists no posting
    And the "Check again" count is 0
    And "waitingToBeCheckedCount" is 0

  @happy @AC-7.10 @AC-3.2
  Scenario Outline: A hidden posting counts in neither count, whatever its status
    Given the only Job Posting is "Senior Data Engineer at Initech" with role family "data_ml" and status "<status>"
    When the Job Postings list is requested with tab "all"
    Then the "Check again" count is 0
    And "waitingToBeCheckedCount" is 0

    Examples:
      | status                |
      | not_checked           |
      | waiting_to_be_checked |
      | evaluation_failed     |

  @happy @AC-7.3
  Scenario Outline: The count includes every failure kind
    Given the only failed visible Job Posting has failure kind "<kind>"
    When the Candidate opens the Job Postings page
    Then the "Check again" action shows the count 1

    Examples:
      | kind                |
      | not_configured      |
      | not_approved        |
      | no_career_profile   |
      | provider_error      |
      | invalid_output      |
      | timed_out           |
      | posting_unavailable |

  @happy @AC-7.3
  Scenario Outline: The action sits at page level, above the tabs, with the same count on every tab
    Given 2 visible Job Postings have status "evaluation_failed" and 1 visible Job Posting has status "not_checked"
    When the Candidate opens the "<tab>" tab
    Then the "Check again" action is above the tabs, outside the tab content
    And it shows the count 3

    Examples:
      | tab                  |
      | Ranked               |
      | Skipped and excluded |
      | All                  |

  @happy @AC-7.3
  Scenario Outline: The Posting filter does not change the action or its count
    Given 2 visible "senior_frontend" Job Postings titled "Senior Frontend Engineer" have status "evaluation_failed"
    And 1 visible "backend" Job Posting titled "Senior Backend Engineer" has status "not_checked"
    When the Candidate opens "<url>"
    Then the "Check again" action shows the count 3

    Examples:
      | url                                         |
      | /postings?tab=ranked                        |
      | /postings?tab=all&families=mobile           |
      | /postings?tab=all&q=zzz                     |
      | /postings?tab=skipped&families=other&q=Lead |

  @happy @AC-7.3
  Scenario: Confirming with a Posting filter on queues postings outside the filter too
    Given 2 visible "senior_frontend" Job Postings have status "evaluation_failed"
    And 1 visible "backend" Job Posting has status "evaluation_failed"
    And the Candidate is on "/postings?tab=all&families=senior_frontend"
    When the Candidate presses "Check again" and confirms
    Then the response reports 3 postings newly queued

  @happy @AC-7.3
  Scenario: The action shows whether or not the worker has the key
    Given the worker has no ANTHROPIC_API_KEY
    And 2 visible Job Postings have status "evaluation_failed" with failure kind "not_configured"
    When the Candidate opens the Job Postings page
    Then the "Check again" action shows the count 2

  @happy @AC-7.3
  Scenario: Pressing "Check again" asks for confirmation naming the count and the AI spend
    Given 929 visible Job Postings have status "evaluation_failed"
    When the Candidate presses "Check again"
    Then a confirmation titled "Check 929 postings again?" (postings.checkAgain.dialog.title) is shown
    And its body reads "Each check uses AI spend and counts toward this month's cost ceiling. If the ceiling is reached, the rest wait until the cost pause ends." (postings.checkAgain.dialog.body)
    And nothing is queued yet

  @happy @AC-7.3
  Scenario: Cancelling the confirmation queues nothing
    Given 3 visible Job Postings have status "evaluation_failed"
    When the Candidate presses "Check again" and cancels the confirmation
    Then nothing is queued
    And the model gateway fake recorded no call
    And the "Check again" action still shows the count 3

  @happy @AC-7.3 @AC-7.5 @AC-7.10
  Scenario: Confirming queues every counted posting, reports the number newly queued and moves them to checking
    Given 3 visible Job Postings have status "evaluation_failed" and 1 visible Job Posting has status "not_checked"
    And the worker is not processing the queue
    When the Candidate presses "Check again" and confirms
    Then the response reports 4 postings newly queued
    And the dashboard shows the toast "4 postings queued for a check." (postings.checkAgain.toast.queued)
    And each of the 4 postings has status "checking"
    And after reloading the page the "Check again" action is unavailable

  @sad @AC-7.3
  Scenario: A "Check again" response the dashboard cannot read shows the network error and claims no success
    Given 3 visible Job Postings have status "evaluation_failed"
    And the server will answer the next "Check again" with status 200 and a body without "queued"
    When the Candidate presses "Check again" and confirms
    Then the confirmation shows "Couldn't queue the checks. Nothing changed. Try again." (postings.checkAgain.dialog.errorNet)
    And no "Check again" toast is shown

  @happy @AC-7.10
  Scenario: Queuing keeps the failure kind until the evaluator claims the posting
    Given the visible Job Posting "Senior Frontend Engineer at Globex" has status "evaluation_failed" with failure kind "not_configured"
    And the worker is not processing the queue
    When the Candidate confirms "Check again"
    Then "Senior Frontend Engineer at Globex" has status "checking"
    And it is counted in neither the "Check again" count nor "waitingToBeCheckedCount"

  @empty-state @AC-7.3
  Scenario: The action is absent when no visible posting is failed or not checked
    Given 5 visible Job Postings are ranked or skipped
    And 2 visible Job Postings have status "waiting_to_be_checked"
    And 1 visible Job Posting has status "checking"
    And 3 hidden Job Postings have status "evaluation_failed"
    When the Candidate opens the Job Postings page
    Then the "Check again" action is unavailable

  @empty-state @AC-7.3
  Scenario: The action is absent on an installation with no postings
    Given no Job Posting is stored
    When the Candidate opens the Job Postings page
    Then the "Check again" action is unavailable

  @empty-state @AC-7.3 @AC-8.4
  Scenario: Right after the migration, when every posting is undated, the action is absent
    Given 929 Job Postings have status "evaluation_failed" and every stored posting is undated
    When the Candidate opens the Job Postings page
    Then the "Check again" action is unavailable

  @boundary @AC-7.3
  Scenario: The action shows for exactly one eligible posting
    Given exactly 1 visible Job Posting has status "evaluation_failed"
    When the Candidate opens the Job Postings page
    Then the "Check again" action shows the count 1

  # ── Normal metered path (AC-7.4) ────────────────────────────

  @happy @AC-7.4
  Scenario: Each queued posting makes one metered model call reserved against the monthly ceiling
    Given this month's recorded spend is USD 10.00
    And 3 visible Job Postings have status "evaluation_failed" with failure kind "not_configured"
    When the Candidate confirms "Check again"
    And the worker processes the queue
    Then the model gateway fake recorded exactly 3 calls, one per posting
    And each call was preceded by a spend reservation against the USD 50.00 ceiling
    And each posting's new verdict is recorded through the normal evaluation path

  @happy @AC-7.4
  Scenario: A re-checked posting that is eligible and strong-Match becomes ranked
    Given the visible Job Posting "Senior Frontend Engineer at Globex" has status "evaluation_failed" with failure kind "not_configured"
    And the model gateway fake will return an eligible verdict with core Match 8 of 10
    When the Candidate confirms "Check again"
    And the worker processes the queue
    Then "Senior Frontend Engineer at Globex" is ranked
    And it has no failure kind

  @happy @AC-7.4
  Scenario: The ceiling stops a reservation mid-queue and the rest wait for the cost pause to end
    Given this month's recorded spend leaves room for exactly 2 checks under the ceiling
    And 5 visible Job Postings have status "evaluation_failed"
    When the Candidate confirms "Check again"
    And the worker processes the queue
    Then the model gateway fake recorded exactly 2 calls
    And paid automation is paused for the cost ceiling as today
    And the other 3 postings have status "waiting_to_be_checked" and make no model call until the cost pause ends

  @happy @AC-7.4 @AC-7.10
  Scenario: Postings the cost pause stops move from the "Check again" count to waitingToBeCheckedCount
    Given this month's recorded spend leaves room for exactly 2 checks under the ceiling
    And 5 visible Job Postings have status "evaluation_failed" and no other visible posting is failed, not checked or waiting
    When the Candidate confirms "Check again"
    And the worker processes the queue
    And the Job Postings list is requested with tab "all"
    Then the "Check again" count counts none of the 3 waiting postings
    And "waitingToBeCheckedCount" is 3

  @happy @AC-7.4
  Scenario: Postings left waiting by the cost pause are evaluated when it ends
    Given "Check again" queued 3 postings that now have status "waiting_to_be_checked" because of the cost pause
    When the cost pause ends at 00:00 WAT on 2026-11-01
    And the worker processes the queue
    Then the model gateway fake recorded exactly 3 calls for those postings
    And each was reserved against the November ceiling

  @sad @AC-7.4 @AC-7.1
  Scenario: When the cost pause ends only visible waiting postings are released
    Given "Check again" queued "Senior Frontend Engineer at Globex" and "Senior Platform Engineer at Lumon", and both have status "waiting_to_be_checked" because of the cost pause
    And the Candidate then unchecked "Platform engineering" and saved the Job criteria section
    When the cost pause ends at 00:00 WAT on 2026-11-01
    And the worker processes the queue
    Then the model gateway fake recorded exactly 1 call, for "Senior Frontend Engineer at Globex"
    And "Senior Platform Engineer at Lumon" still has status "waiting_to_be_checked"

  @sad @AC-7.4 @AC-7.9 @AC-7.10
  Scenario: Confirming "Check again" during the cost pause queues the postings but makes no call
    Given paid automation is paused for the cost ceiling
    And 4 visible Job Postings have status "evaluation_failed"
    When the Candidate confirms "Check again"
    And the worker processes the queue
    Then the response reported 4 postings newly queued
    And the model gateway fake recorded no call
    And no spend was reserved
    And each of the 4 postings has status "waiting_to_be_checked"
    And "waitingToBeCheckedCount" is 4

  @happy @AC-7.9
  Scenario: "Check again" during the global pause is accepted and evaluates postings
    Given the global pause is on
    And the cost pause is off
    And the visible Job Posting "Senior Frontend Engineer at Globex" has status "evaluation_failed"
    And the model gateway fake will return an eligible verdict with core Match 8 of 10
    When the Candidate confirms "Check again"
    And the worker processes the queue
    Then the response reported 1 posting newly queued
    And the model gateway fake recorded exactly 1 call
    And "Senior Frontend Engineer at Globex" is ranked

  @happy @AC-7.9
  Scenario: A posting "Check again" ranks during the global pause feeds an automatic Application only after resume
    Given the global pause is on
    And today's automatic submissions are 0 of 5
    And the visible Job Posting "Senior Frontend Engineer at Globex" with apply mode "automatic" has status "evaluation_failed"
    And the model gateway fake will return an eligible verdict with core Match 8 of 10
    When the Candidate confirms "Check again"
    And the worker processes the queue
    Then no Application is submitted while the global pause is on
    When the global pause is turned off
    Then "Senior Frontend Engineer at Globex" can feed an automatic Application under the existing rules

  @sad @AC-7.9 @AC-7.4
  Scenario: With both the global pause and the cost pause on, the cost-pause rule applies
    Given the global pause is on
    And paid automation is paused for the cost ceiling
    And 2 visible Job Postings have status "evaluation_failed"
    When the Candidate confirms "Check again"
    And the worker processes the queue
    Then the model gateway fake recorded no call
    And each of the 2 postings has status "waiting_to_be_checked"

  @happy @AC-7.4
  Scenario: "Check again" adds no budget, cap or price
    Given the monthly ceiling is USD 50.00 and the daily submission cap is 5
    When the Candidate confirms "Check again" for 929 postings
    Then the monthly ceiling is still USD 50.00
    And the daily submission cap is still 5
    And no new spend limit exists

  @happy @AC-7.4 @AC-7.1
  Scenario: Hidden failed and not-checked postings are not queued
    Given 2 visible and 6 hidden Job Postings have status "evaluation_failed"
    And 3 hidden Job Postings have status "not_checked"
    When the Candidate confirms "Check again"
    Then the response reports 2 postings newly queued
    And the 6 hidden failed postings keep status "evaluation_failed" and their failure kind
    And the 3 hidden not-checked postings keep status "not_checked"

  # ── Duplicate / idempotency (AC-7.5) ────────────────────────

  @duplicate @AC-7.5
  Scenario: Pressing "Check again" twice queues each posting at most once
    Given 3 visible Job Postings have status "evaluation_failed"
    And the worker is not processing the queue
    When the Candidate confirms "Check again"
    And confirms "Check again" a second time
    Then the first response reports 3 postings newly queued
    And the second response reports 0 postings newly queued
    And the dashboard shows the toast "Nothing new to check. Those postings are already queued." (postings.checkAgain.toast.nothingNew)
    And each posting is in the evaluation queue once

  @duplicate @AC-7.5
  Scenario: Pressing "Check again" while earlier checks are still queued adds only new postings
    Given "Check again" queued 3 postings that have not been processed
    And 1 more visible Job Posting has since failed with failure kind "provider_error"
    When the Candidate confirms "Check again"
    Then the response reports 1 posting newly queued
    And each of the 4 postings is in the evaluation queue once

  @duplicate @AC-7.5 @AC-7.10
  Scenario: Postings waiting for the cost pause are not queued a second time
    Given 3 visible Job Postings have status "waiting_to_be_checked" because of the cost pause
    And 1 visible Job Posting has status "evaluation_failed"
    When the Candidate confirms "Check again"
    Then the response reports 1 posting newly queued
    And each of the 3 waiting postings is in the evaluation queue once

  @duplicate @AC-7.5
  Scenario: A posting already queued by discovery or a cost-pause release is not queued a second time
    Given the visible Job Posting "Senior Software Engineer at Lumon" has status "checking" because a discovery run queued it
    When the Candidate confirms "Check again"
    Then "Senior Software Engineer at Lumon" is in the evaluation queue once
    And the model gateway fake records at most one call for it

  @duplicate @AC-7.5
  Scenario: Pressing "Check again" again after the queue drains re-queues only postings that failed again
    Given "Check again" queued 3 postings and the worker processed them
    And 1 of them failed again with failure kind "timed_out" and 2 were ranked
    When the Candidate confirms "Check again"
    Then the response reports 1 posting newly queued

  @manual @AC-7.5
  Scenario: Two "Check again" requests sent at the same moment queue each posting once
    # @manual unless the harness can send two requests in parallel against one database.
    Given 50 visible Job Postings have status "evaluation_failed"
    When two signed-in requests with a valid CSRF token press "Check again" at the same moment
    Then the two responses' newly queued counts sum to 50
    And each posting is in the evaluation queue once

  # ── Permission (AC-7.5) ─────────────────────────────────────

  @permission @AC-7.5
  Scenario Outline: "Check again" without a valid CSRF token is refused and queues nothing
    Given 3 visible Job Postings have status "evaluation_failed"
    When a signed-in request with <token> presses "Check again"
    Then the request is refused with "The request is missing a valid CSRF token."
    And nothing is queued
    And the model gateway fake recorded no call

    Examples:
      | token                                 |
      | no CSRF token                         |
      | a CSRF token from a different session |
      | an altered CSRF token                 |

  @permission @AC-7.5
  Scenario: "Check again" without a session is refused and queues nothing
    Given 3 visible Job Postings have status "evaluation_failed"
    And the browser has no dashboard session
    When the visitor presses "Check again" through the API
    Then the request is refused with "Sign in to continue."
    And nothing is queued

  @permission @AC-7.5
  Scenario: "Check again" after the session ended asks the Candidate to sign in again
    Given 3 visible Job Postings have status "evaluation_failed"
    And the Candidate's session has passed its 14-day idle expiry while the Job Postings page is open
    When the Candidate presses "Check again" and confirms
    Then the sign-in page shows "Your session ended. Sign in with Google again to continue where you left off."
    And nothing is queued

  @permission @AC-7.5
  Scenario: The request cannot choose which postings are queued
    Given 2 visible and 1 hidden Job Postings have status "evaluation_failed"
    When a signed-in request with a valid CSRF token presses "Check again" and names the hidden posting's id in its body
    Then the response is 400 "bad_request" with no field-level errors
    And all 3 postings still have status "evaluation_failed" with their failure kinds
    And nothing is queued
    And the model gateway fake recorded no call

  @validation @AC-7.5
  Scenario Outline: A "Check again" body other than absent or empty is refused and queues nothing
    Given 3 visible Job Postings have status "evaluation_failed"
    When a signed-in request with a valid CSRF token presses "Check again" with the body <body>
    Then the response is 400 "bad_request" with no field-level errors
    And each of the 3 postings still has status "evaluation_failed"
    And nothing is queued

    Examples:
      | body                    |
      | {"postingIds": ["p-1"]} |
      | {"ids": []}             |
      | {"candidateId": "c-1"}  |
      | []                      |
      | null                    |
      | "x"                     |

  @happy @AC-7.5
  Scenario Outline: A "Check again" request with no body or an empty body is accepted
    Given 3 visible Job Postings have status "evaluation_failed"
    And the worker is not processing the queue
    When a signed-in request with a valid CSRF token presses "Check again" with <body>
    Then the response reports 3 postings newly queued, moved to "checking"
    And each of the 3 postings has status "checking"

    Examples:
      | body             |
      | no body          |
      | the body {}      |

  # ── Missing preconditions (AC-7.6) ──────────────────────────

  @sad @AC-7.6
  Scenario Outline: A missing precondition makes each posting fail again with the same kind and no spend
    Given <precondition>
    And 3 visible Job Postings have status "evaluation_failed" with failure kind "<kind>"
    When the Candidate confirms "Check again"
    And the worker processes the queue
    Then each posting has status "evaluation_failed" with failure kind "<kind>"
    And the model gateway fake recorded no call
    And no spend was reserved or recorded

    Examples:
      | precondition                                         | kind              |
      | the worker has no ANTHROPIC_API_KEY                  | not_configured    |
      | the Anthropic provider is not approved               | not_approved      |
      | no Career Profile is approved                        | no_career_profile |

  @sad @AC-7.6 @AC-7.7
  Scenario: After a failed retry the failure lines still say what to fix
    Given the worker has no ANTHROPIC_API_KEY
    And the visible Job Posting "Senior Frontend Engineer at Globex" has status "evaluation_failed" with failure kind "not_configured"
    When the Candidate confirms "Check again"
    And the worker processes the queue
    Then "Senior Frontend Engineer at Globex" shows "Not checked: the Anthropic API key isn't set on the server. Set it there, then use Check again." (posting.failure.not_configured)
    And the "Check again" action still shows the count 1

  @sad @AC-7.6
  Scenario: A posting that fails with a different kind on retry records the new kind
    Given the visible Job Posting "Senior Frontend Engineer at Globex" has status "evaluation_failed" with failure kind "not_configured"
    And the worker now has a configured key
    And the model gateway fake will time out for that posting
    When the Candidate confirms "Check again"
    And the worker processes the queue
    Then the posting has status "evaluation_failed" with failure kind "timed_out"

  # ── The motivating recovery (AC-7.2 to AC-7.4, P5) ──────────

  @happy @AC-7.2 @AC-7.3 @AC-7.4 @AC-5.6
  Scenario: The morning recovery: restart with the key, backfill dates, press "Check again"
    # r2: runs on a test database. The live database is not migrated in this run (AC-8.6).
    Given migration "0020-role-relevance" has run on a test database seeded with the live distribution for the Operator
    And every stored posting is undated and hidden
    When a discovery run backfills posted dates of 2026-10-10 for 400 failed postings with target families
    And the worker is restarted with a configured key
    And the Candidate opens the Job Postings page
    Then the "Check again" action shows the count 400
    When the Candidate confirms "Check again"
    And the worker processes the queue against the model gateway fake
    Then each of the 400 postings made exactly one metered call
    And none of the "Solutions Architect" or "TAM Architect" postings was queued

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   52  (51 automated, 1 @manual) — 10 Scenario Outlines
# Path coverage:     happy, sad, boundary, permission, duplicate, empty-state, concurrent
# Gaps:              None. r1: global pause settled by AC-7.9 (P10); status and counts by AC-7.10 (P11); placement
#                    and single count by AC-7.3 (P13, P14). r2: copy keys cited; per-Candidate cases in
#                    per-candidate-tenancy.feature. r3: strict body (400, nothing queued), accepted empty
#                    bodies, unreadable response → errorNet, per api-contract.md. r5: store-time skips keep
#                    their reason and count in neither count (P16).
# ─────────────────────────────────────────────────────────────────────
