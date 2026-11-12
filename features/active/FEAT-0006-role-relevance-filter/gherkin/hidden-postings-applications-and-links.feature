# Source: EPIC-0006 prd.r2.md — User stories 3, 6; Acceptance criteria AC-3.8, AC-3.9, AC-3.10 (D9)
# r2 tenancy (prd.r2): "the Candidate" is the session Candidate, the Operator Ada unless a scenario names another.
#   Posting facts (title, role family, seniority marker, posted date) are shared; Job criteria, status and counts
#   belong to each Candidate. Cross-Candidate cases live in per-candidate-tenancy.feature. Copy: copy-deck.md keys.
# r1 (AC-3.8, P15): the detail-page notice links to Settings > Job criteria only for the off-target and
#   below-seniority-floor reasons. For undated and older-than-60-days it has no link, because no setting changes them.
# Hidden-reason notice examples come from the PRD: "Hidden from your board: posted more than 60 days ago." r2: final
#   text is copy-deck.md B6 (postingDetail.hidden.reason.<reason>); each title starts with "Hidden from your board: "
#   and the reason phrase asserted below. Link text "Change job criteria" (postingDetail.hidden.link).
# r2 (AC-3.8, AC-3.9): hidden means hidden for the session Candidate. AC-3.10: the daily summary is the Operator's.
# First-reason order: off-target, below seniority floor, undated, older than 60 days (AC-3.4).
# Unless a scenario says otherwise: today in WAT is 2026-10-24 and the Job criteria are the EPIC-0006 defaults.
# r3 (api-contract.md v1.18.0): creating an Application, including a Manual Application, or a sample from a posting
#   hidden for the session Candidate is 409 "posting_hidden". Nothing is created or changed. r4 (api-contract.r1.md,
#   copy-deck.r1.md): the message is api.error.posting_hidden, "This Job Posting is hidden from your board. Eve won't
#   start a new Application or sample from it. Reload the page to see why."
# "Dropped before submission" is the existing EPIC-0001 AC 6.2 / EPIC-0004 AC 5.8 check for postings no longer ranked.

Feature: Hidden postings keep their links from Applications, samples and emails
  As the Candidate
  I want a hidden posting to stay reachable from my Applications and emails, but never start a new Application
  So that stale or off-target roles do not waste my time and I lose no history

  Background:
    Given today in WAT is 2026-10-24
    And the Candidate's Job criteria are the EPIC-0006 defaults
    And the Candidate is signed in to the dashboard with their Google account

  # ── Detail page (AC-3.8) ────────────────────────────────────

  @happy @AC-3.8
  Scenario Outline: A hidden posting's detail page opens by direct link and names its first hidden reason
    Given the Job Posting "<posting>" with role family "<family>", posted date <posted> and title "<title>" is ranked
    When the Candidate opens the posting's detail page by direct link
    Then the detail page opens
    And it shows a notice naming the hidden reason "<reason>"

    Examples:
      | posting                         | title                     | family          | posted     | reason                     |
      | Senior Data Engineer at Initech | Senior Data Engineer      | data_ml         | 2026-10-20 | off-target role            |
      | Junior Frontend Dev at Hooli    | Junior Frontend Developer | senior_frontend | 2026-10-20 | entry-level role           |
      | Senior Frontend at Contoso      | Senior Frontend Engineer  | senior_frontend | (none)     | no posted date             |
      | Staff Frontend at Umbrella      | Staff Frontend Engineer   | senior_frontend | 2026-08-01 | posted more than 60 days ago |

  @happy @AC-3.8
  Scenario Outline: The notice links to Job criteria only for setting-driven reasons
    Given the Job Posting "<posting>" with role family "<family>", posted date <posted> and title "<title>" is ranked
    When the Candidate opens the posting's detail page by direct link
    Then the notice names the hidden reason "<reason>"
    And the notice <link>

    Examples:
      | posting                         | title                     | family          | posted     | reason                       | link                                                         |
      | Senior Data Engineer at Initech | Senior Data Engineer      | data_ml         | 2026-10-20 | off-target role              | links to Settings > Job criteria with "Change job criteria"  |
      | Junior Frontend Dev at Hooli    | Junior Frontend Developer | senior_frontend | 2026-10-20 | entry-level role             | links to Settings > Job criteria with "Change job criteria"  |
      | Senior Frontend at Contoso      | Senior Frontend Engineer  | senior_frontend | (none)     | no posted date               | has no link                            |
      | Staff Frontend at Umbrella      | Staff Frontend Engineer   | senior_frontend | 2026-08-01 | posted more than 60 days ago | has no link                            |

  @happy @AC-3.8
  Scenario: The notice link follows the first reason when a setting-driven reason comes first
    Given the Job Posting "Junior Frontend Dev at Contoso" with role family "senior_frontend", title "Junior Frontend Developer" and no posted date is stored
    When the Candidate opens the posting's detail page by direct link
    Then the notice names the hidden reason "entry-level role"
    And the notice links to Settings > Job criteria

  @happy @AC-3.8
  Scenario: The notice names only the first reason when several hold
    Given the Job Posting "Junior Data Engineer at Initech" with role family "data_ml", title "Junior Data Engineer" and no posted date is stored
    When the Candidate opens the posting's detail page by direct link
    Then the notice names the hidden reason "off-target role"
    And the notice does not name "entry-level role" or "no posted date"

  @happy @AC-3.8
  Scenario: The notice for an over-60-day posting reads as the PRD example
    Given the Job Posting "Staff Frontend at Umbrella" with role family "senior_frontend" posted 2026-08-01 with basis "published" is ranked
    When the Candidate opens the posting's detail page by direct link
    Then the notice reads "Hidden from your board: posted more than 60 days ago." (postingDetail.hidden.reason.older_than_60_days)

  @happy @AC-3.8
  Scenario: A hidden posting's detail page shows no rank
    Given the Job Posting "Senior Data Engineer at Initech" with role family "data_ml" dated 2026-10-20 is ranked
    When the Candidate opens the posting's detail page by direct link
    Then the detail page shows no rank

  @happy @AC-3.8
  Scenario: A hidden posting's detail page offers no action that creates a new Application
    Given the Job Posting "Senior Data Engineer at Initech" with role family "data_ml" dated 2026-10-20 is ranked with apply mode "manual"
    When the Candidate opens the posting's detail page by direct link
    Then the create-Application and start-Manual-Application actions are unavailable

  @happy @AC-3.8
  Scenario Outline: A hidden posting's detail page opens from each linking surface
    Given the Job Posting "Staff Frontend at Umbrella" with role family "senior_frontend" posted 2026-08-01 has <link source> that links to it
    When the Candidate follows the posting link from <link source>
    Then the posting's detail page opens with its hidden notice

    Examples:
      | link source                                      |
      | a Submitted Application                          |
      | an Uncertain Application                         |
      | a Blocked Application                            |
      | a Manual Application                             |
      | an Activation Gate sample shown for review       |
      | a Confirmed Submission email                     |
      | a Blocked Application email                      |

  @sad @AC-3.8
  Scenario: A visible posting's detail page shows no hidden notice
    Given the Job Posting "Senior Frontend Engineer at Acme" with role family "senior_frontend" dated 2026-10-20 is ranked
    When the Candidate opens the posting's detail page by direct link
    Then the detail page shows no hidden notice
    And it shows the posting's rank

  @permission @AC-3.8
  Scenario: A hidden posting's detail page needs a dashboard session
    Given the Job Posting "Staff Frontend at Umbrella" posted 2026-08-01 is stored
    And the browser has no dashboard session
    When the visitor opens the posting's detail page by direct link
    Then the sign-in page is shown
    And after Google sign-in the Candidate lands on that posting's detail page

  # ── No new Application from a hidden posting (AC-3.9) ───────

  @happy @AC-3.9
  Scenario: The automatic submission queue never picks a hidden ranked posting
    Given the global pause and cost pause are off and today's automatic submissions are 0 of 5
    And the dated ranked Job Posting "Senior Data Engineer at Initech" with role family "data_ml" is first in Ranked order among all stored postings
    And the dated ranked Job Posting "Senior Frontend Engineer at Acme" with role family "senior_frontend" is the first visible ranked posting
    When the submission queue picks the next posting
    Then it picks "Senior Frontend Engineer at Acme"
    And no Application is created for "Senior Data Engineer at Initech"

  @happy @AC-3.9
  Scenario: A queued automatic Application whose posting becomes hidden is dropped before submission
    Given an automatic Application for the dated ranked Job Posting "Senior Platform Engineer at Lumon" with role family "platform_engineering" is queued
    When the Candidate unchecks "Platform engineering" and saves the Job criteria section
    And the submission worker reaches that Application
    Then the Application is dropped before submission by the not-ranked check
    And nothing is submitted to Lumon
    And no model call is made
    # r-AA: a dropped queued Application returns to documents ready (EPIC-0001 prd-apply-anyway.md AA-2.5, owner decision D8)
    And the Application returns to documents ready, not queued, with no submission state
    And its documents and form answers are kept
    And a "queued_posting_dropped" submission event is logged for it

  @happy @AC-3.9
  Scenario: A queued automatic Application whose posting ages past 60 days is dropped before submission
    Given an automatic Application for the ranked Job Posting "Senior Frontend Engineer at Acme" posted 2026-08-25 is queued
    When today in WAT becomes 2026-10-25
    And the submission worker reaches that Application
    Then the Application is dropped before submission
    And nothing is submitted to Acme
    # r-AA: a dropped queued Application returns to documents ready (EPIC-0001 prd-apply-anyway.md AA-2.5, owner decision D8)
    And the Application returns to documents ready, not queued, with no submission state
    And its documents and form answers are kept
    And a "queued_posting_dropped" submission event is logged for it

  @happy @AC-3.9
  Scenario: The Activation Gate sample queue never picks a hidden posting
    Given the Activation Gate is collecting samples
    And the dated ranked Job Posting "Senior Data Engineer at Initech" with role family "data_ml" is first in Ranked order among all stored postings
    When the sample queue picks the Ranked top 5 under its one-per-company rule
    Then "Senior Data Engineer at Initech" is not picked as a sample

  @sad @AC-3.9
  Scenario: A Manual Application cannot be created from a hidden posting through the API
    Given the Job Posting "Staff Frontend at Umbrella" posted 2026-08-01 with apply mode "manual" is stored
    When a signed-in request with a valid CSRF token asks to create a Manual Application for that posting
    Then the response is 409 "posting_hidden" with the message "This Job Posting is hidden from your board. Eve won't start a new Application or sample from it. Reload the page to see why." (api.error.posting_hidden)
    And no Manual Application exists for that posting

  @sad @AC-3.9
  Scenario: An existing Application on a hidden posting cannot start a new one through the API and stays unchanged
    Given a "prepared" Manual Application exists for the Job Posting "Staff Frontend at Umbrella" posted 2026-08-01 with apply mode "manual"
    When a signed-in request with a valid CSRF token asks to create an Application for that posting
    Then the response is 409 "posting_hidden"
    And the existing Manual Application keeps its status "prepared"
    And it is the only Application for that posting

  @sad @AC-3.9
  Scenario: A sample cannot be generated through the API for an Application whose posting is hidden
    Given an Application exists for the dated Job Posting "Senior Platform Engineer at Lumon" with role family "platform_engineering" and no sample
    And the Candidate's target Role families do not include "platform_engineering"
    When a signed-in request with a valid CSRF token asks to generate a sample for that Application
    Then the response is 409 "posting_hidden"
    And the Application has no sample
    And the model gateway fake recorded no call

  @happy @AC-3.9
  Scenario Outline: Existing Applications and samples keep their status and link when their posting becomes hidden
    Given <record> exists for the dated Job Posting "Senior Platform Engineer at Lumon" with role family "platform_engineering"
    When the Candidate unchecks "Platform engineering" and saves the Job criteria section
    Then <record> keeps its status
    And it still links to the posting's detail page

    Examples:
      | record                                       |
      | a Submitted Application                      |
      | an Uncertain Application                     |
      | a Blocked Application                        |
      | a Manual Application                         |
      | an Activation Gate sample shown for review   |

  @happy @AC-3.9
  Scenario: A posting that becomes visible again can be picked by the submission queue as before
    Given the dated ranked Job Posting "Senior Data Engineer at Initech" with role family "data_ml" has no Application
    And the global pause and cost pause are off and today's automatic submissions are 0 of 5
    When the Candidate checks "Data and ML" and saves the Job criteria section
    And the submission queue picks the next posting
    Then "Senior Data Engineer at Initech" is eligible to be picked in its Ranked place

  # ── Daily summary email (AC-3.10) ───────────────────────────

  @happy @AC-3.10
  Scenario: Hidden postings are left out of the daily summary's skipped and failure lists
    # r2: the summary goes to the Operator until EPIC-0002 sends summaries to others; "hidden" is for the Operator.
    # r6 (Q3-3, PROPOSAL P18): the failure list holds only Application document failures
    #   (documents_blocked, documents_failed). Posting evaluation failures are never listed (evaluation-failure-lines.feature).
    Given on WAT day "2026-10-24" these postings were skipped:
      | posting                                | outcome                     | hidden because |
      | Hotline Paralegal at Acme Legal        | skipped not_software_role   | off-target     |
      | Frontend Engineer at Initech           | skipped weak_core_match     |                |
    And on WAT day "2026-10-24" these Applications failed:
      | posting                                | Application state   | hidden because |
      | Solutions Architect at Globex          | documents_failed    | off-target     |
      | Senior Frontend Engineer at Hooli      | documents_blocked   |                |
    When that day's daily summary is sent
    Then the skipped list holds "Frontend Engineer at Initech" only
    And the failure list holds "Senior Frontend Engineer at Hooli" only

  @happy @AC-3.10
  Scenario: The daily summary gains no hidden-postings line
    Given on WAT day "2026-10-24" 40 postings were stored and every one is hidden
    When that day's daily summary is sent
    Then exactly one daily summary for "2026-10-24" is sent
    And it holds no line about hidden postings or hidden counts

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   21  (21 automated, 0 @manual) — 4 Scenario Outlines
# Path coverage:     happy, sad, permission
# Gaps:              None. r3: API refusals are 409 posting_hidden (api-contract.md v1.18.0).
#                    r4: posting_hidden message is api.error.posting_hidden (copy-deck.r1.md).
# ─────────────────────────────────────────────────────────────────────
