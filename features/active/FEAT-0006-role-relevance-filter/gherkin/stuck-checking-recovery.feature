# Source: EPIC-0006 prd.r4.md — Revision r4 (owner decision 2026-10-29 17:29Z, threshold 15 minutes); Acceptance
#   criteria AC-7.3 (widened), AC-7.10 (stuck row), AC-7.11 to AC-7.17; PROPOSAL P18, P19, P20 applied as defaults.
#   New in r4.
# Stuck (AC-7.11): a Candidate's posting is stuck when ALL hold:
#   - its status for that Candidate is "checking";
#   - it entered "checking" MORE than 15 minutes ago (exactly 15 minutes 0 seconds is not stuck);
#   - no evaluation of that (Candidate, posting) pair is running now, meaning the per-pair evaluation lock is not held.
#     A queued evaluation job that has not started holds no lock (PRD assumption r4).
#   Stuck is derived when read. It is not a new status: the posting keeps "checking" and its stored failure kind.
# Timer (AC-7.12): the 15 minutes run from the LAST move into "checking": first store as "checking", a backfill claim
#   (paste or discovery), a "Check again" claim, a stuck re-queue, or the evaluator's own move into "checking". Every
#   such move restarts the 15 minutes.
# PRD Open question 22 (BLOCKING for the Architect and Backend, not for these scenarios): no stored value records when a
#   row entered "checking" today. These scenarios describe behaviour only ("entered checking at <time>"); they name no
#   column, write point or backfilled value. A Given "entered checking at <time>" means whatever the Architect's
#   mechanism records for that move.
# AC-7.10 (r4): a stuck posting counts toward "Check again" ("recheckableCount") and not toward
#   "waitingToBeCheckedCount". A "checking" posting that is not stuck counts in neither.
# Personas match per-candidate-tenancy.feature: Ada Okafor is the Operator; Kofi is an invited Candidate who completed
#   onboarding. Until EPIC-0002 slice C the scheduled discovery run is Ada's; until slice D only Ada's postings are
#   evaluated (D13): Kofi's claimed postings move to "waiting_to_be_checked" with no job, model call or spend.
# Scheduled discovery run (AC-7.14): "discovery.daily", 08:00 WAT. The every-minute spend tick is not a discovery run
#   and recovers nothing (PRD assumption r4).
# Copy (AC-7.17, P20): no copy changes. Panel postings.checkAgain.panel.text ("{n} postings on your board haven't been
#   checked."); detail page C-ERR-4 jobPostingCopy.pollTimedOut ("This is taking longer than usual. Refresh later to
#   see the result."). A stuck posting shows the same "Checking" state as any checking posting.
# All model calls go to the model gateway fake (AC-7.8). No live Anthropic call; no real spend.
# WAT = Africa/Lagos, UTC+1. Unless stated: today in WAT is 2026-10-29 and the current time is 10:00:00 WAT; every
#   posting is dated 2026-10-20 with basis "published", titled with a target family and no entry-level marker, so it is
#   visible; Ada's and Kofi's Job criteria are the EPIC-0006 defaults; the Career Profile is approved; the provider is
#   approved and the model gateway fake has a configured key; the global and cost pauses are off; the installation
#   ceiling is USD 50.00 with room for every check; no evaluation lock is held.

@r4
Feature: A posting stuck in "checking" is recovered by "Check again" and the daily discovery run
  As a Candidate, the Operator or an invitee
  I want a posting whose check died part-way to stop showing "Checking" forever
  So that every posting on my board eventually gets a verdict without me pasting it again

  Background:
    Given Ada is the Operator
    And Kofi is an active Candidate who has completed onboarding
    And today in WAT is 2026-10-29
    And the model gateway fake records every call and every spend reservation
    And every evaluation job queued is recorded

  # ── Happy path: what counts as stuck (AC-7.11, AC-7.10) ─────

  @happy @AC-7.11 @AC-7.10 @AC-7.3
  Scenario: A posting checking for more than 15 minutes with no evaluation running counts toward "Check again"
    Given Ada's Job Posting "Senior Frontend Engineer at Globex" has status "checking"
    And it entered "checking" at 09:44:00 WAT
    And no evaluation of it is running
    And Ada has no other failed, not-checked or checking posting
    When Ada's Job Postings list is requested at 10:00:00 WAT
    Then "recheckableCount" is 1
    And "waitingToBeCheckedCount" is 0
    And the posting's status in the response is "checking"

  @happy @AC-7.11
  Scenario: A posting whose evaluation job has been queued but not started for 20 minutes is stuck
    Given Ada's Job Posting "Senior Backend Engineer at Hooli" has status "checking"
    And it entered "checking" at 09:40:00 WAT
    And its evaluation job is still waiting in the queue and has not started
    When Ada's Job Postings list is requested at 10:00:00 WAT
    Then "recheckableCount" is 1

  @happy @AC-7.11
  Scenario: Stuck is not a status: the posting keeps "checking" and its stored failure kind
    Given Ada's Job Posting "Fullstack Engineer at Initech" has status "checking" and stored failure kind "timed_out"
    And it entered "checking" at 09:00:00 WAT
    And no evaluation of it is running
    When Ada's Job Postings list is requested at 10:00:00 WAT
    Then the posting's status in the response is "checking"
    And its stored status is "checking" with failure kind "timed_out"
    And the set of posting statuses in the contract is unchanged from before r4

  # ── Boundary: the 15-minute threshold (AC-7.11) ─────────────

  @boundary @AC-7.11
  Scenario Outline: Only a posting checking for more than exactly 15 minutes is stuck
    Given Ada's only Job Posting is "Senior Frontend Engineer at Globex" with status "checking"
    And it entered "checking" at 09:45:00 WAT
    And no evaluation of it is running
    When Ada's Job Postings list is requested at <read time>
    Then "recheckableCount" is <count>

    Examples:
      | read time      | elapsed               | count |
      | 09:45:00 WAT   | 0 seconds             | 0     |
      | 09:59:59 WAT   | 14 minutes 59 seconds | 0     |
      | 10:00:00 WAT   | exactly 15 minutes    | 0     |
      | 10:00:01 WAT   | 15 minutes 1 second   | 1     |
      | 11:45:00 WAT   | 2 hours               | 1     |

  @boundary @AC-7.11
  Scenario Outline: A posting whose evaluation holds the lock is never stuck, however long it has run
    Given Ada's only Job Posting is "Senior Frontend Engineer at Globex" with status "checking"
    And it entered "checking" at <entered>
    And its evaluation has been running since <entered> and holds the evaluation lock
    When Ada's Job Postings list is requested at 10:00:00 WAT
    Then "recheckableCount" is 0

    Examples:
      | entered        |
      | 09:50:00 WAT   |
      | 09:44:00 WAT   |
      | 09:00:00 WAT   |

  @sad @AC-7.11
  Scenario Outline: A posting in any status other than "checking" is never stuck
    Given Ada's only Job Posting is "Senior Frontend Engineer at Globex" with status "<status>"
    And its status last changed at 08:00:00 WAT
    When Ada's Job Postings list is requested at 10:00:00 WAT
    Then "recheckableCount" is <count>
    And "waitingToBeCheckedCount" is <waiting>

    Examples:
      | status                | count | waiting |
      | waiting_to_be_checked | 0     | 1       |
      | ranked                | 0     | 0       |
      | skipped               | 0     | 0       |
      | not_checked           | 1     | 0       |
      | evaluation_failed     | 1     | 0       |

  # ── Timer restarts on every move into "checking" (AC-7.12) ──

  @boundary @AC-7.12
  Scenario Outline: Each move into "checking" restarts the 15 minutes
    Given Ada's Job Posting "Senior Frontend Engineer at Globex" first entered "checking" at 07:00:00 WAT
    And it later left "checking"
    And it moved into "checking" again at 09:50:00 WAT through <move>
    And no evaluation of it is running
    When Ada's Job Postings list is requested at 10:00:00 WAT
    Then "recheckableCount" is 0
    And when Ada's Job Postings list is requested at 10:05:01 WAT, "recheckableCount" is 1

    Examples:
      | move                                                         |
      | a discovery backfill claim of a not-checked row              |
      | a paste backfill claim of a not-checked row (AC-5.8)         |
      | a "Check again" claim of a failed row                        |
      | a "Check again" claim of a stuck row                         |
      | a stuck re-queue by the scheduled discovery run              |
      | the evaluator's own move into "checking" at a cost-pause release |

  @happy @AC-7.12
  Scenario: A newly stored posting's 15 minutes start when it is first stored as "checking"
    Given a discovery run stored the new Job Posting "Senior Frontend Engineer at Globex" for Ada as "checking" at 09:50:00 WAT
    And its evaluation job never started
    When Ada's Job Postings list is requested at 10:05:00 WAT
    Then "recheckableCount" is 0
    And when Ada's Job Postings list is requested at 10:05:01 WAT, "recheckableCount" is 1

  @boundary @AC-7.12 @AC-7.13
  Scenario: A stuck posting re-queued by "Check again" whose new job also dies is stuck again 15 minutes after the re-queue
    Given Ada's Job Posting "Senior Frontend Engineer at Globex" has status "checking" and entered "checking" at 08:00:00 WAT
    And no evaluation of it is running
    And Ada confirms "Check again" at 10:00:00 WAT
    And the evaluation job that press queued is lost before it starts
    When Ada's Job Postings list is requested at 10:15:00 WAT
    Then "recheckableCount" is 0
    And when Ada's Job Postings list is requested at 10:15:01 WAT, "recheckableCount" is 1

  # ── Rows already "checking" when stuck recovery ships (AC-7.12) ──
  # Assumption: "no later than 15 minutes after it ships" is asserted at 15 minutes 1 second, the first moment the
  # strict "more than 15 minutes" rule (AC-7.11) can hold if the Architect records the ship time. An earlier moment
  # also satisfies the PRD; the Architect chooses the backfilled value (Open question 22).

  @happy @AC-7.12
  Scenario: A posting already "checking" when the change ships becomes stuck within 15 minutes of shipping
    Given Ada's Job Posting "Senior Frontend Engineer at Globex" has been "checking" since 2026-10-20 with no evaluation running
    And the stuck recovery change ships to that database at 10:00:00 WAT on 2026-10-29
    When Ada's Job Postings list is requested at 10:15:01 WAT
    Then "recheckableCount" is 1
    And the posting's status is still "checking"

  @sad @AC-7.12 @AC-7.11
  Scenario: A posting already "checking" at ship whose evaluation holds the lock does not become stuck
    Given Ada's Job Posting "Senior Backend Engineer at Hooli" has status "checking" since 2026-10-20
    And the stuck recovery change ships to that database at 10:00:00 WAT on 2026-10-29
    And its evaluation holds the evaluation lock from 10:00:00 WAT to 10:30:00 WAT
    When Ada's Job Postings list is requested at 10:20:00 WAT
    Then "recheckableCount" is 0

  @sad @AC-7.12
  Scenario: Shipping the change moves no existing row out of "checking" and makes no model call
    Given Ada has 3 Job Postings with status "checking" since 2026-10-20 and Kofi has 2
    When the stuck recovery change ships to that database
    Then all 5 postings still have status "checking"
    And no evaluation job is queued
    And the model gateway fake recorded no call and no spend reservation

  # ── "Check again" claims stuck postings (AC-7.13, AC-7.3) ───

  @happy @AC-7.13 @AC-7.3
  Scenario: Ada's "Check again" counts and claims stuck postings with failed and not-checked ones, but not checking ones that are not stuck
    Given Ada's Job Postings are:
      | posting                              | status            | failure kind   | entered checking | evaluation running |
      | Senior Frontend Engineer at Globex   | evaluation_failed | not_configured |                  |                    |
      | Senior Software Engineer at Lumon    | not_checked       |                |                  |                    |
      | Senior Backend Engineer at Hooli     | checking          |                | 09:30:00 WAT     | no                 |
      | Senior iOS Engineer at Pied Piper    | checking          |                | 09:55:00 WAT     | no                 |
      | Lead Engineer at Vandelay            | checking          |                | 09:00:00 WAT     | yes (lock held)    |
    When Ada presses "Check again" at 10:00:00 WAT and confirms
    Then the response reports "queued" 3 and "movedTo" "checking"
    And "Senior Frontend Engineer at Globex", "Senior Software Engineer at Lumon" and "Senior Backend Engineer at Hooli" each have exactly one evaluation job queued by that press
    And no evaluation job was queued for "Senior iOS Engineer at Pied Piper" or "Lead Engineer at Vandelay"

  @happy @AC-7.13 @AC-7.17
  Scenario: The panel count includes stuck postings and its text is unchanged
    Given Ada has 1 visible "evaluation_failed" posting and 2 visible postings stuck in "checking"
    When Ada opens the Job Postings page at 10:00:00 WAT
    Then the "Check again" panel reads "3 postings on your board haven't been checked." (postings.checkAgain.panel.text)
    And the confirmation title reads "Check 3 postings again?" (postings.checkAgain.dialog.title)

  @happy @AC-7.13 @AC-7.3
  Scenario: The "Check again" action shows when stuck postings are the only ones it counts
    Given Ada's only counted postings are 2 visible postings stuck in "checking"
    When Ada opens the Job Postings page at 10:00:00 WAT
    Then the "Check again" action shows the single count 2

  @happy @AC-7.13
  Scenario: A stuck posting "Check again" claims is evaluated through the normal path and ranked
    Given Ada's Job Posting "Senior Backend Engineer at Hooli" is stuck in "checking" with stored failure kind "provider_error"
    And the model gateway fake returns a ranked verdict for it
    When Ada confirms "Check again" and the queued evaluation runs
    Then the model gateway fake recorded exactly one call for it, preceded by one spend reservation against the USD 50.00 ceiling
    And its status is "ranked"

  @happy @AC-7.13 @AC-7.4
  Scenario: Kofi's "Check again" moves his stuck postings to waiting with no evaluation before EPIC-0002 slice D
    Given Kofi has 1 visible "not_checked" posting and 2 visible postings stuck in "checking"
    When Kofi presses "Check again" and confirms
    Then the response reports "queued" 3 and "movedTo" "waiting_to_be_checked"
    And all 3 postings have status "waiting_to_be_checked" for Kofi
    And no evaluation job was queued for any of them
    And the model gateway fake recorded no call and no spend reservation for them

  @sad @AC-7.13
  Scenario: "Check again" pressed when the only checking posting is not yet stuck queues nothing for it
    Given Ada's only posting not ranked or skipped is "Senior Frontend Engineer at Globex", "checking" since 09:50:00 WAT with no evaluation running
    When Ada sends a signed-in "Check again" request with a valid CSRF token at 10:00:00 WAT
    Then the response reports "queued" 0
    And no evaluation job was queued for "Senior Frontend Engineer at Globex"

  @sad @AC-7.15 @AC-7.13
  Scenario: "Check again" ignores a hidden stuck posting
    Given Ada's Job Posting "Senior Data Engineer at Globex" with role family "data_ml" is stuck in "checking"
    And "data_ml" is not one of Ada's target Role families
    When Ada sends a signed-in "Check again" request with a valid CSRF token
    Then "recheckableCount" did not include it
    And the response reports "queued" 0
    And its status is still "checking"
    And no evaluation job was queued for it

  # ── Permission (AC-7.13) ────────────────────────────────────

  @permission @AC-7.13
  Scenario: Ada's "Check again" claims none of Kofi's stuck postings
    Given Ada has 1 posting stuck in "checking"
    And Kofi has 2 postings stuck in "checking", one of them the same Job Posting as Ada's
    When Ada presses "Check again" and confirms
    Then the response reports "queued" 1
    And Kofi's 2 postings still have status "checking" for Kofi
    And no evaluation job was queued for Kofi

  @permission @AC-7.13
  Scenario Outline: A refused "Check again" request claims no stuck posting
    Given Ada has 2 postings stuck in "checking"
    When <request> presses "Check again"
    Then the request is refused with the existing EPIC-0001 <refusal> error
    And both postings still have status "checking"
    And no evaluation job is queued

    Examples:
      | request                                          | refusal          |
      | a signed-in request with no CSRF token            | CSRF             |
      | a signed-in request with a wrong CSRF token       | CSRF             |
      | a visitor with no session                         | authentication   |

  # ── Scheduled discovery run re-queues stuck postings (AC-7.14) ──

  @happy @AC-7.14
  Scenario: The 08:00 WAT discovery run re-queues the Operator's visible stuck postings and logs the count
    Given Ada has 3 visible postings stuck in "checking"
    And Ada has 1 visible posting "checking" since 07:55:00 WAT with no evaluation running
    When the scheduled discovery run starts at 08:00:00 WAT
    Then each of the 3 stuck postings has exactly one evaluation job queued by that run
    And no evaluation job was queued by that run for the posting checking since 07:55:00 WAT
    And the run logs that it re-queued 3 stuck postings

  @happy @AC-7.14
  Scenario: A stuck posting the scheduled run re-queues is evaluated through the normal path
    Given Ada's Job Posting "Senior Backend Engineer at Hooli" is stuck in "checking"
    And the model gateway fake returns a ranked verdict for it
    When the scheduled discovery run starts at 08:00:00 WAT and the queued evaluation runs
    Then the model gateway fake recorded exactly one call for it, preceded by one spend reservation against the USD 50.00 ceiling
    And its status is "ranked"

  @happy @AC-7.14
  Scenario Outline: The scheduled run re-queues stuck postings even when it reads no source (P18)
    Given Ada has 2 visible postings stuck in "checking"
    And <condition>
    When the scheduled discovery run starts at 08:00:00 WAT
    Then no source is read
    And each of the 2 stuck postings has exactly one evaluation job queued by that run
    And the run logs that it re-queued 2 stuck postings

    Examples:
      | condition                                     |
      | the employer list is not approved             |
      | the global pause is on                        |

  @happy @AC-7.14 @AC-7.9
  Scenario: During the global pause a re-queued stuck posting is evaluated, and only submission waits
    Given Ada's Job Posting "Senior Backend Engineer at Hooli" is stuck in "checking"
    And the global pause is on
    And the model gateway fake returns a ranked verdict for it
    When the scheduled discovery run starts at 08:00:00 WAT and the queued evaluation runs
    Then its status is "ranked"
    And no automatic Application is submitted for it while the global pause is on

  @empty @AC-7.14
  Scenario: A scheduled run with no stuck posting re-queues nothing and logs zero
    Given Ada has no posting stuck in "checking"
    When the scheduled discovery run starts at 08:00:00 WAT
    Then the run queues no stuck re-queue job
    And the run logs that it re-queued 0 stuck postings

  @sad @AC-7.14
  Scenario: The scheduled run does not re-queue a stuck posting whose evaluation holds the lock
    Given Ada's Job Posting "Lead Engineer at Vandelay" has been "checking" since 06:00:00 WAT
    And its evaluation holds the evaluation lock when the run starts
    When the scheduled discovery run starts at 08:00:00 WAT
    Then the run queues no evaluation job for it
    And the run logs that it re-queued 0 stuck postings

  @permission @AC-7.14
  Scenario: The scheduled run re-queues no invitee's stuck postings
    Given Kofi has 2 visible postings stuck in "checking"
    And Ada has 1 visible posting stuck in "checking"
    When the scheduled discovery run starts at 08:00:00 WAT
    Then the run logs that it re-queued 1 stuck posting
    And Kofi's 2 postings still have status "checking" for Kofi
    And no evaluation job was queued for Kofi
    And Kofi's "recheckableCount" still includes both postings

  @sad @AC-7.14
  Scenario: The every-minute spend tick recovers no stuck posting
    Given Ada's Job Posting "Senior Backend Engineer at Hooli" is stuck in "checking" since 10:00:00 WAT
    When the spend tick runs every minute from 10:16:00 WAT to 10:45:00 WAT
    Then no evaluation job was queued for it
    And its status is still "checking"

  # ── Hidden stuck postings (AC-7.15, P19) ────────────────────

  @happy @AC-7.15
  Scenario Outline: The scheduled run returns a hidden stuck posting to the state AC-7.1 names, with no model call
    Given Ada's Job Posting "<posting>" is stuck in "checking" with stored failure kind <failure kind>
    And it is hidden for Ada as <hidden reason>
    When the scheduled discovery run starts at 08:00:00 WAT
    Then its status for Ada is "<result status>"<result kind>
    And no evaluation job was queued for it
    And the model gateway fake recorded no call and no spend reservation for it
    And the run's re-queued count does not include it

    Examples:
      | posting                             | failure kind     | hidden reason             | result status     | result kind                        |
      | Senior Data Engineer at Globex      | "provider_error" | off-target                | evaluation_failed | with failure kind "provider_error" |
      | Senior Data Engineer at Globex      | none             | off-target                | not_checked       |                                    |
      | Junior Frontend Developer at Hooli  | "timed_out"      | below the seniority floor | evaluation_failed | with failure kind "timed_out"      |
      | Senior Frontend Engineer at Initech | none             | undated                   | not_checked       |                                    |
      | Senior Frontend Engineer at Lumon   | "not_configured" | older than 60 days        | evaluation_failed | with failure kind "not_configured" |
      | Senior Frontend Engineer at Lumon   | none             | older than 60 days        | not_checked       |                                    |

  @happy @AC-7.15 @AC-7.3
  Scenario: A hidden stuck posting returned to not checked counts toward "Check again" once a save makes it visible
    Given Ada's Job Posting "Senior Data Engineer at Globex" with role family "data_ml" was stuck in "checking" while hidden as off-target
    And the scheduled discovery run returned it to "not_checked"
    When Ada checks "Data and ML" and saves the Job criteria section
    Then "recheckableCount" includes "Senior Data Engineer at Globex"
    And no model call was made for it

  @sad @AC-7.15
  Scenario: A posting hidden for Ada but stuck only for Kofi is left alone by the scheduled run
    Given the Job Posting "Senior Frontend Engineer at Globex" is stuck in "checking" for Kofi
    And it is visible for Kofi
    And Ada does not hold that posting
    When the scheduled discovery run starts at 08:00:00 WAT
    Then its status for Kofi is still "checking"
    And no evaluation job was queued for it

  # ── Cost pause and spend ceiling unchanged (AC-7.16) ────────

  @sad @AC-7.16 @AC-7.4
  Scenario Outline: During the cost pause a re-queued stuck posting waits with no model call and no spend
    Given Ada has 2 visible postings stuck in "checking"
    And paid automation is paused for the cost ceiling
    When <re-queue> and evaluation reaches the postings
    Then both postings have status "waiting_to_be_checked"
    And the model gateway fake recorded no call and no spend reservation
    And "waitingToBeCheckedCount" is 2 and "recheckableCount" is 0

    Examples:
      | re-queue                                                 |
      | Ada confirms "Check again"                               |
      | the scheduled discovery run starts at 08:00:00 WAT       |

  @boundary @AC-7.16
  Scenario: The installation ceiling stops a stuck re-queue mid-queue and the rest wait
    Given Ada has 3 visible postings stuck in "checking"
    And this month's recorded spend leaves room for exactly 1 check under the USD 50.00 ceiling
    When the scheduled discovery run starts at 08:00:00 WAT and evaluation reaches all 3 postings
    Then the model gateway fake recorded exactly 1 call
    And 2 postings have status "waiting_to_be_checked"
    And paid automation is paused for the cost ceiling

  @happy @AC-7.16
  Scenario: Stuck recovery adds no budget, cap or price
    Given the cost settings, ceiling and per-call prices before r4 are recorded
    When the r4 stuck recovery change is applied
    Then the installation-wide monthly ceiling is still the only spend limit
    And no new budget, cap, price or setting exists

  # ── Duplicate / idempotency (AC-7.16) ───────────────────────

  @duplicate @AC-7.16
  Scenario Outline: A stuck posting re-queued twice is evaluated exactly once
    Given Ada's Job Posting "Senior Backend Engineer at Hooli" is stuck in "checking"
    When <first re-queue> and <second re-queue>, <timing>
    And every queued evaluation job for it runs
    Then the model gateway fake recorded exactly one call for it
    And exactly one spend reservation was made for it
    And it has exactly one verdict

    Examples:
      | first re-queue                       | second re-queue                         | timing                                   |
      | Ada confirms "Check again"           | Ada confirms "Check again"              | one after the other                      |
      | Ada confirms "Check again"           | Ada confirms "Check again"              | at the same moment                       |
      | Ada confirms "Check again"           | the scheduled discovery run starts      | one after the other                      |
      | the scheduled discovery run starts   | Ada confirms "Check again"              | at the same moment                       |
      | the scheduled discovery run starts   | the scheduled discovery run starts      | one after the other                      |

  @duplicate @AC-7.16
  Scenario: A second job that finds the evaluation running does nothing
    Given Ada's Job Posting "Senior Backend Engineer at Hooli" was re-queued by "Check again"
    And its first evaluation job is running and holds the evaluation lock
    When a second evaluation job for it, queued by the scheduled discovery run, starts
    Then the second job makes no model call and no spend reservation
    And the second job changes no status

  @duplicate @AC-7.16
  Scenario: A second job that finds the evaluation finished does nothing
    Given Ada's Job Posting "Senior Backend Engineer at Hooli" was re-queued twice
    And its first evaluation job has finished and set its status to "ranked"
    When the second evaluation job for it starts
    Then the second job makes no model call and no spend reservation
    And its status is still "ranked"

  @duplicate @AC-7.16
  Scenario: A re-queue that races an evaluation already holding the lock claims nothing
    Given Ada's Job Posting "Senior Backend Engineer at Hooli" is stuck in "checking" when Ada opens the Job Postings page
    And the "Check again" action shows the count 1
    And an evaluation of it starts and takes the evaluation lock before Ada confirms
    When Ada confirms "Check again"
    Then the response reports "queued" 0
    And the model gateway fake recorded exactly one call for it

  @duplicate @AC-7.16 @AC-5.8
  Scenario: A re-paste racing a "Check again" press on a stuck posting starts one evaluation
    # A paste claims only a visible not-checked row (AC-5.8), so the re-paste claims nothing; "Check again" claims it.
    Given Ada's Job Posting "Senior Frontend Engineer at Acme" with requisition "GH-4012345" is stuck in "checking"
    When Ada confirms "Check again" and, at the same moment, Ada pastes the link "https://boards.greenhouse.io/embed/job_app?for=acme&token=4012345"
    And every evaluation started for it runs
    Then the model gateway fake recorded exactly one call for it
    And exactly one spend reservation was made for it

  # ── No copy change (AC-7.17, P20) ───────────────────────────

  @happy @AC-7.17
  Scenario: A stuck posting shows the same "Checking" state as any checking posting
    Given Ada's Job Posting "Senior Backend Engineer at Hooli" is stuck in "checking"
    And Ada's Job Posting "Senior iOS Engineer at Pied Piper" is "checking" since 09:55:00 WAT
    When Ada opens the Job Postings page at 10:00:00 WAT
    Then both postings show the same status label and state
    And no posting shows a separate stuck label

  @happy @AC-7.17
  Scenario: The detail page's polling message is unchanged for a stuck posting
    Given Ada's Job Posting "Senior Backend Engineer at Hooli" has status "checking" and no evaluation running
    When Ada keeps its detail page open for more than 10 minutes and it stays "checking"
    Then the page reads "This is taking longer than usual. Refresh later to see the result." (jobPostingCopy.pollTimedOut)
    And the page offers no stuck-specific message or action

  @happy @AC-7.17
  Scenario: Stuck recovery adds or changes no copy string
    Given the web copy catalogue before r4 is recorded
    When the r4 stuck recovery change is applied
    Then every copy key and its text equals the recorded catalogue

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   43  (43 automated, 0 @manual) — 9 Scenario Outlines
# Path coverage:     happy, sad, boundary, permission, duplicate, empty-state, concurrent (as @duplicate, automatable
#                    with concurrent requests and an injected lock holder)
# Gaps:              None for AC-7.3, 7.10, 7.11–7.17. Assumptions: (1) Open question 22 is unresolved; scenarios say
#                    "entered checking at" and name no column. (2) AC-7.12's "no later than 15 minutes after it
#                    ships" is asserted at 15 min 1 s. (3) The run log is asserted by the re-queued number, not by a
#                    log format. (4) Kofi's hidden stuck posting stays "checking" (no run recovers invitees and
#                    "Check again" ignores hidden postings); the PRD accepts this until slice C.
# ─────────────────────────────────────────────────────────────────────
