# Revision r4 (2026-10-21)
# Revision r3 (2026-10-21)
# Revision r2 (2026-10-21)
# Source: EPIC-0002 prd.r4.md — Goals 1–3; User stories 5–9; Acceptance criteria 13.1–13.3 (with 2.6, 3.1, 3.4, 3.6,
#   3.10, 3.11, 4.x, 5.x, 10.3–10.7, 11.6)
# AC IDs are <section>.<position> in prd.r4.md's acceptance criteria (13.2 = second bullet of section 13).
# Test installation: Ada migrated as Operator with her EPIC-0002 AC 1.3 Job Preferences.
# Invitee Kofi Mensah, Google sub "google-sub-kofi-0101", verified email "kofi.mensah@gmail.com", with the
# AC 13.1 example preferences, recorded once in the Background table below.
# Shared fixture postings used across scenarios (extracted once, shared per AC 5.12):
#   P-01 "Senior Backend Engineer" at "Savanna Logistics", remote, open to Kenya, EUR 5,500 per month, direct
#   P-02 "Senior Frontend Engineer" at "Acme Payments", remote, open to Nigeria and Kenya, USD 6,000 per month, direct
#   P-03 "Backend Engineer" at "Fjord Systems", relocation to Norway with sponsorship, NOK 70,000 per month, direct
#   P-04 "Backend Engineer" at "Lagos Ledger", remote, Nigeria only, USD 3,000 per month, direct
#   P-05 "Backend Engineer" at "Rift Data", remote, open to Kenya, EUR 3,200 per month, direct
# Each scenario sets up its own state; none depends on another scenario's run (gherkin.md rule 6).
# r2 (D7 to D9, replacing D1): EPIC-0001 slices 5 and 6 are built single-Candidate and slice 7 is not. EPIC-0002
#     builds A0, A, B, C, then D (slice 7, per Candidate), E (slice 5 converted), F (slice 6 converted), and G
#     (this end-to-end check). Steps after Job Sources carry the slice that makes them work for the invitee:
#     @slice-D spend and pauses, @slice-E submission and the Activation Gate, @slice-F notification emails.
#     For slices 5 and 6, "every EPIC-0001 criterion holds for the invitee" means the converted code; for
#     slice 7 it means slice D. Invitee email content follows AC 11, not EPIC-0001 AC 7.1.
# r3 (D10): slice 7 is built single-Candidate too and merges first; slice D converts it rather than building
#     it. For slices 5, 6 and 7 "every EPIC-0001 criterion holds for the invitee" means the converted code
#     (E, F and D). Outcomes and deleting detailed records serve the invitee from slice C (AC 6.7).
# r1: Submissions use next_submission(): round-robin by last_served_at (never-served
#     first, ties by Candidate ID), one at a time; a Candidate at cap sits out keeping their place.
#     The @manual catch-all is replaced by an automated EPIC-0001 checklist Outline (PRD r1 AC 13.1).

Feature: End-to-end flow for an invitee
  As an invitee
  I want to go from an Operator's invite to automatic submissions and notifications under my own Job Preferences
  So that Eve does for me what it does for the Operator, without changing the Operator's results or exposing either of us

  Background:
    Given a test installation where the multi-Candidate migration has run and Ada is the Operator
    And the regression results for Ada's 30 fixture postings are recorded
    And the shared Job Source catalog is Ada's approved employer list plus the verified remote boards
    And the Operator has recorded the Anthropic terms record version "2026-10-20"
    And the global pause is off and the month's total spend is USD 6.20 against the USD 50.00 global ceiling
    And Kofi's intended Job Preferences are:
      | field                          | value                                                    |
      | home country                   | Kenya                                                    |
      | time zone                      | Africa/Nairobi                                           |
      | latest work hour               | 22:00                                                    |
      | work authorization             | Kenya                                                    |
      | work arrangement               | remote only                                              |
      | sponsorship need               | yes                                                      |
      | excluded relocation countries  | none                                                     |
      | excluded industries            | gambling; betting                                        |
      | pay floor                      | EUR 4,000.00 per month gross                             |
      | preferred pay                  | EUR 5,500.00 per month net                               |
      | role families tier 1           | backend                                                  |
      | role families tier 2           | fullstack                                                |
      | role families tier 3           | frontend, product engineering, other                     |
      | role families excluded         | hands-on technical lead, mobile, people management       |
      | seniority levels               | mid, senior                                              |
      | employment types               | direct, contract                                         |
      | daily cap                      | 3                                                        |
      | document emphasis themes       | none                                                     |

  # ── Happy path: invite and sign-in ──────────────────────────

  @happy @ac-2.6 @ac-13.1
  Scenario: The invitee accepts the invite with their first Google sign-in
    Given Ada has created an invite for "kofi.mensah@gmail.com" on "2026-11-01"
    When a Google account with sub "google-sub-kofi-0101" and verified email "kofi.mensah@gmail.com" signs in on "2026-11-02"
    Then a Candidate is created for Kofi bound to Google sub "google-sub-kofi-0101"
    And the invite is consumed
    And Kofi lands on onboarding step 1 "Welcome and consent"

  # ── Happy path: onboarding across sittings ──────────────────

  @happy @ac-3.2 @ac-13.1
  Scenario: The invitee accepts consent before entering any data
    Given Kofi has signed in for the first time
    When Kofi reads onboarding step 1 and accepts
    Then Kofi's acceptance is stored with a timestamp and the consent text version
    And Kofi moves to step 2 "AI provider approval"

  @happy @ac-3.4 @ac-13.1
  Scenario: The invitee leaves mid-onboarding and resumes at the first incomplete step
    Given Kofi has completed onboarding steps 1 and 2
    And Kofi entered half of his Job Preferences on step 3 without completing it
    When Kofi signs out and signs in again the next day
    Then Kofi lands on onboarding step 3 "Job Preferences"
    And steps 1 and 2 are shown as complete

  @happy @ac-4.1 @ac-13.1
  Scenario: The invitee saves their Job Preferences in onboarding
    Given Kofi is on onboarding step 3 with steps 1 and 2 complete
    When Kofi enters his intended Job Preferences and completes the step
    Then Kofi's Job Preferences equal his intended Job Preferences
    And Ada's Job Preferences are unchanged

  # ── Happy path: resume, Career Profile and answers ──────────

  @happy @ac-3.6 @ac-13.1
  Scenario: The invitee uploads a resume and approves the first Career Profile draft
    Given Kofi has completed onboarding steps 1 to 3 and approved terms record "2026-10-20"
    When Kofi uploads "kofi-mensah-resume.pdf" with 3 pages and 9,400 characters
    And Kofi approves the Career Profile draft as drafted
    Then Kofi's Career Profile version 1 is approved
    And the drafting AI call contains only Kofi's data

  @happy @ac-3.10 @ac-13.1
  Scenario: The invitee completes contact details, salary policy and Approved Answers
    Given Kofi has completed onboarding steps 1 to 4
    When Kofi saves contact details, a salary policy and the Approved Answers "notice period" = "Four weeks" and "profile links" = "https://github.com/kofi-mensah"
    And Kofi completes step 5
    Then Kofi has 2 Approved Answers
    And Kofi moves to step 6 "Existing applications"

  @happy @ac-3.9 @ac-3.10 @ac-13.1
  Scenario: The invitee records existing applications and marks them complete
    Given Kofi has completed onboarding steps 1 to 5
    When Kofi records an existing application to "Savanna Logistics" for requisition "SL-310" and marks existing applications complete
    Then Kofi's existing applications are marked complete
    And Kofi moves to step 7 "Job Sources"

  @happy @ac-13.1 @ac-13.3
  Scenario: The invitee selects Job Sources and the wizard ends on the dashboard
    Given Kofi has completed onboarding steps 1 to 6
    And every catalog board and verified remote board is enabled for Kofi by default
    When Kofi disables the catalog board "Lagos Ledger" and completes step 7
    Then Kofi lands on the dashboard
    And the Activation Gate status shows 0 of 5 approved samples
    And the board "Lagos Ledger" remains enabled for Ada

  # ── Happy path: discovery, Eligibility, Match, ranking ──────

  @happy @ac-5.2 @ac-5.7 @ac-5.14 @ac-13.1
  Scenario Outline: Discovery evaluates shared postings under the invitee's Job Preferences
    Given Kofi has finished onboarding with Career Profile version 1 approved
    When the shared discovery fetch runs at 07:00 UTC and evaluates posting "<posting>" for Kofi
    Then Kofi's verdict for "<posting>" is "<verdict>"
    And the reason is "<reason>"

    Examples:
      | posting | verdict  | reason                                          |
      | P-01    | eligible | location met; pay met (EUR 5,500 ≥ EUR 4,000)   |
      | P-02    | eligible | location met; role family tier 3                |
      | P-03    | violated | relocation posting while remote only            |
      | P-04    | violated | remote posting excludes home country Kenya      |
      | P-05    | violated | pay below floor (EUR 3,200 < EUR 4,000)         |

  @happy @ac-5.14 @ac-5.18 @ac-13.1
  Scenario: The invitee's eligible postings are ranked by their own tiers
    Given Kofi's Match results for P-01 and P-02 are both met
    When Kofi's postings are ranked
    Then P-01 "Senior Backend Engineer" ranks above P-02 "Senior Frontend Engineer"

  @happy @ac-5.22 @ac-13.2
  Scenario: The same postings keep the Operator's verdicts and ranking
    Given P-01 to P-05 have been evaluated for Kofi
    When the same postings are evaluated for Ada
    Then Ada's verdict for P-04 is "eligible"
    And Ada's verdict for P-03 is not "violated" for relocation while remote only
    And P-02 "Senior Frontend Engineer" ranks above P-01 "Senior Backend Engineer" for Ada

  # ── Happy path: Tailored Documents ──────────────────────────

  @happy @ac-5.20 @ac-13.1
  Scenario: Tailored Documents for the invitee use only the invitee's Career Profile
    Given Kofi has finished onboarding with Career Profile version 1 approved
    And P-01 is eligible for Kofi with Match met
    When Tailored Documents are generated for Kofi's Application to P-01
    Then the resume and cover letter cite only facts from Kofi's Career Profile version 1
    And the document generation AI call contains no fact, answer or preference of Ada's

  @happy @ac-4.20 @ac-13.1
  Scenario: The invitee's documents pass the claim check with no emphasis themes set
    Given Kofi has finished onboarding with no document emphasis themes
    And P-01 is eligible for Kofi with Match met
    When Tailored Documents are generated for Kofi's Application to P-01
    Then every claim in the documents passes the claim check against Kofi's Career Profile
    And none of Ada's themes "building projects from scratch to production", "accelerating team delivery" or "mentoring developers" steer Kofi's documents

  # ── Happy path: Activation Gate ─────────────────────────────

  @happy @ac-10.5 @ac-13.1 @slice-E
  Scenario: The invitee passes their own Activation Gate with five approved samples
    Given Kofi has finished onboarding with Career Profile version 1 approved and existing applications marked complete
    And Kofi has approved 4 sample Applications
    When Kofi approves a fifth sample Application
    Then Kofi's Activation Gate is passed
    And automatic submission is enabled for Kofi

  @happy @ac-10.5 @ac-13.1 @slice-E
  Scenario: Before the gate passes, nothing is submitted automatically for the invitee
    Given Kofi has finished onboarding and approved 4 sample Applications
    And P-01 is eligible for Kofi with Match met and documents ready
    When the submission queue runs
    Then no automatic submission is made for Kofi
    And the Activation Gate status shows 4 of 5 approved samples

  @happy @ac-10.5 @ac-13.2 @slice-E
  Scenario: The invitee passing the gate does not change the Operator's gate
    Given Ada's Activation Gate is pending with 3 samples counted
    When Kofi's Activation Gate passes
    Then Ada's Activation Gate is still pending with 3 samples counted

  # ── Happy path: submission within the invitee's cap ─────────

  @happy @ac-10.4 @ac-13.1 @slice-E
  Scenario: Automatic submissions stop at the invitee's daily cap of 3
    Given Kofi's Activation Gate is passed
    And 5 postings are eligible for Kofi with Match met and documents ready on Africa/Nairobi day "2026-11-05"
    When the submission queue runs for "2026-11-05"
    Then exactly 3 automatic submissions are made for Kofi on "2026-11-05"
    And the other 2 postings are queued for "2026-11-06"

  @happy @ac-10.4 @ac-13.1 @slice-E
  Scenario: The invitee's cap day follows Africa/Nairobi, not WAT or UTC
    Given Kofi's Activation Gate is passed
    And Kofi made 3 automatic submissions between "2026-11-05T06:00:00+03:00" and "2026-11-05T20:00:00+03:00"
    When an eligible posting is ready at "2026-11-06T00:05:00+03:00"
    Then it is submitted automatically for Kofi on Africa/Nairobi day "2026-11-06"

  @happy @ac-5.18 @ac-13.1 @slice-E
  Scenario: Form questions are answered from the invitee's Job Preferences
    Given Kofi's Activation Gate is passed
    And the P-01 form asks "Which country do you live in?" and "Will you require visa sponsorship to work remotely from your location?"
    When Kofi's Application to P-01 is filled
    Then the location answer is "Kenya"
    And the sponsorship answer is "No"

  @happy @ac-13.1 @slice-E
  Scenario: A Confirmed Submission is recorded for the invitee only
    Given Kofi's Activation Gate is passed
    When Kofi's Application to P-01 reaches a confirmation page with application ID "SL-99012"
    Then Kofi's Application to P-01 is a Confirmed Submission
    And Ada has no Application to P-01

  # ── Happy path: notification ────────────────────────────────

  @happy @ac-11.7 @ac-13.1 @slice-E @slice-F
  Scenario: The invitee receives a minimal success email
    Given Kofi's Activation Gate is passed
    When Kofi's Application to P-01 becomes a Confirmed Submission
    Then exactly one success email is sent to "kofi.mensah@gmail.com" through the Operator's Gmail account
    And it states "1 Confirmed Submission" and that it was sent through the Operator's Gmail account
    And it does not contain "Savanna Logistics" or "Senior Backend Engineer"

  @happy @ac-10.6 @ac-13.1 @slice-F
  Scenario: The invitee's daily summary is sent once at 21:00 Nairobi time
    Given "NOTIFY_DAILY_SUMMARY_ENABLED" is "1"
    When it is 21:00 on "2026-11-05" in "Africa/Nairobi"
    Then exactly one daily summary for "2026-11-05" is sent to "kofi.mensah@gmail.com"
    And it gives counts by reason only

  @happy @ac-9.7 @ac-13.1 @slice-D
  Scenario: The invitee's Candidate Spend Ceiling pauses only the invitee
    Given Kofi's month-to-date spend is USD 4.98 against his USD 5.00 ceiling
    And Ada's paid automation is running
    When a paid action for Kofi estimated at USD 0.05 is about to start
    Then Kofi's paid automation pauses
    And Ada's paid automation continues

  @happy @ac-10.3 @ac-13.1 @slice-D
  Scenario: The invitee's own pause stops only the invitee's automation
    Given Kofi's Activation Gate is passed and his submission queue holds 2 postings
    When Kofi turns on his pause at "2026-11-05T09:00:00Z"
    Then no evaluation, document generation or submission runs for Kofi after "2026-11-05T09:01:00Z"
    And Ada's automation continues

  # ── Happy path: owner unchanged and isolation ───────────────

  @happy @ac-1.15 @ac-13.2
  Scenario: The Operator's regression results are unchanged after the invitee's full run
    Given Kofi has completed the whole flow through a Confirmed Submission and its notification
    When Ada's 30 regression fixture postings are evaluated
    Then Ada's verdicts, Unverified labels, Match results and ranking order equal the recorded results

  @happy @ac-6.2 @ac-13.2
  Scenario Outline: Neither Candidate's dashboard, API or emails contain the other's data
    Given Kofi has completed the whole flow through a Confirmed Submission and its notification
    And Ada has a Confirmed Submission for requisition "R-1042" at "Acme Payments"
    When <viewer>'s <surface> is collected
    Then it contains none of <other>'s Career Profile facts, Approved Answers, Job Preferences, Applications, documents or file names

    Examples:
      | viewer | surface                         | other |
      | Kofi   | dashboard pages                 | Ada   |
      | Kofi   | API responses                   | Ada   |
      | Kofi   | received emails                 | Ada   |
      | Ada    | dashboard pages                 | Kofi  |
      | Ada    | API responses                   | Kofi  |
      | Ada    | received emails                 | Kofi  |
      | Ada    | Operator console API responses  | Kofi  |

  # ── Sad path ────────────────────────────────────────────────

  @sad @ac-3.11 @ac-13.1
  Scenario: A pasted link before the wizard ends is refused
    Given Kofi has completed onboarding steps 1 to 5
    When Kofi pastes the posting link for P-01
    Then the link is refused with a message pointing to the onboarding wizard
    And no posting is evaluated for Kofi

  @sad @ac-3.6 @ac-13.1
  Scenario: Resume upload is unavailable until AI provider approval is complete
    Given Kofi has completed onboarding step 1 only
    When Kofi tries to open onboarding step 4
    Then step 4 is unavailable
    And no AI call is made with Kofi's data

  @sad @ac-4.23 @ac-13.1 @slice-E
  Scenario: A preference change re-checks the invitee's queued postings before submission
    Given Kofi's Activation Gate is passed
    And P-01 is queued for Kofi's next submission
    When Kofi raises his pay floor to EUR 6,000.00 per month gross
    Then P-01 is re-checked before its next submission attempt
    And P-01 is not submitted because pay is below the floor

  @sad @ac-13.1 @slice-E @slice-F
  Scenario: A missing Approved Answer blocks the invitee's Application and sends a minimal blocked email
    Given Kofi's Activation Gate is passed
    And the P-01 form asks a required question with no matching Approved Answer of Kofi's
    When Kofi's Application to P-01 is filled
    Then it becomes a Blocked Application with the reason "Missing Approved Answer"
    And exactly one blocked email to "kofi.mensah@gmail.com" states "1 Blocked Application: missing Approved Answer"

  # ── Permission ──────────────────────────────────────────────

  @permission @ac-2.6 @ac-13.1
  Scenario: A sign-in whose email does not match the invite is refused
    Given Ada has created an invite for "kofi.mensah@gmail.com"
    When a Google account with verified email "kofi.m@gmail.com" signs in for the first time
    Then the sign-in is refused
    And the invite for "kofi.mensah@gmail.com" stays pending

  @permission @ac-6.2 @ac-13.2
  Scenario: The invitee requesting the Operator's Application by ID gets 404
    Given Kofi has completed the whole flow through a Confirmed Submission
    And Ada has an Application for requisition "R-1042"
    When Kofi requests Ada's Application by its ID
    Then the response is "404"
    And the response reveals nothing about whether the Application exists

  @permission @ac-13.3
  Scenario: The invitee cannot add or remove a catalog board
    Given Kofi has finished onboarding
    When a request from Kofi's session asks to add the board "kenya-fintech.example" to the shared catalog
    Then the response is "404"
    And the shared catalog is unchanged

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-6.5 @ac-13.1 @slice-E
  Scenario: The invitee and the Operator may each apply once to the same requisition
    Given Kofi's and Ada's Activation Gates are passed
    And P-02 "Senior Frontend Engineer" at "Acme Payments" with requisition "AP-204" is eligible for both
    When the submission queue runs
    Then Kofi has exactly one Application for requisition "AP-204"
    And Ada has exactly one Application for requisition "AP-204"

  @duplicate @ac-13.1 @slice-E
  Scenario: The invitee's existing application prevents a duplicate submission
    Given Kofi recorded an existing application to "Savanna Logistics" for requisition "SL-310"
    And Kofi's Activation Gate is passed
    When a posting for requisition "SL-310" is eligible for Kofi
    Then no automatic submission is made for Kofi to requisition "SL-310"

  @duplicate @ac-3.4 @ac-13.1
  Scenario: Completing an onboarding step twice does not duplicate saved data
    Given Kofi has completed onboarding step 5 with 2 Approved Answers
    When Kofi revisits step 5 and completes it again without changes
    Then Kofi still has 2 Approved Answers

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-13.1 @ac-13.3
  Scenario: An invitee who disables every board gets no discovery results
    Given Kofi has finished onboarding with every catalog board and verified remote board disabled
    When the shared discovery fetch runs at 07:00 UTC
    Then no posting is evaluated for Kofi
    And Ada's evaluation runs as before

  @empty-state @ac-5.14 @ac-13.1
  Scenario: A day where no posting is eligible for the invitee leaves the queue empty
    Given Kofi has finished onboarding
    And every posting in today's fetch is violated or skipped for Kofi
    When Kofi's evaluation finishes
    Then Kofi's submission queue is empty
    And Kofi's dashboard shows no eligible postings for today

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @ac-10.7 @ac-10.8 @ac-13.2 @slice-E @r1
  Scenario: Queued submissions from the invitee and the Operator alternate round-robin
    Given Kofi's and Ada's Activation Gates are passed and no pause applies to either
    And Ada was last served at "2026-11-05T06:00:00Z" and Kofi has never been served
    And Kofi has 3 and Ada has 5 postings queued for submission
    When next_submission dispatches all 8 submissions one at a time
    Then the submission order by Candidate is "Kofi, Ada, Kofi, Ada, Kofi, Ada, Ada, Ada"
    And no two submissions run at the same time

  @concurrent @ac-10.7 @ac-10.8 @ac-13.2 @slice-E @r1
  Scenario: A Candidate at their cap sits out and rejoins first in line on their next day
    Given Kofi has made 3 automatic submissions on Africa/Nairobi day "2026-11-05" and has 2 more queued
    And Ada has 4 postings queued and was last served after Kofi
    When next_submission dispatches until the end of Kofi's day "2026-11-05"
    Then only Ada's postings are submitted
    And Kofi's first queued posting is the first submission dispatched after "2026-11-06T00:00:00+03:00"

  @happy @ac-13.1 @ac-13.2 @r1
  Scenario Outline: Every EPIC-0001 feature passes for the invitee as the Candidate
    Given the EPIC-0001 feature "<epic-0001 feature>" is run with "the Candidate" bound to Kofi
    And every hardcoded Operator value in it is read from Kofi's Job Preferences
    And each EPIC-0001 step that EPIC-0002 changes for invitees is replaced by the EPIC-0002 rule: minimal email content, the Operator owning the global pause and ceilings, and Kofi's own pause
    When every scenario in "<epic-0001 feature>" runs on the test installation alongside Ada's daily run
    Then every scenario passes for Kofi
    And the same feature run for Ada gives her recorded results

    Examples: Slices 1 to 4
      | epic-0001 feature         |
      | career-profile.feature    |
      | data-retention-and-privacy.feature |
      | dashboard.feature         |
      | discovery.feature         |
      | eligibility.feature       |
      | match-and-ranking.feature |
      | tailored-documents.feature |
      | untrusted-content.feature |
      | outcome-tracking.feature  |

    @slice-B @r4
    Examples: EPIC-0001 slice 8, per Candidate from A1 and B (the invitee's own counts, ranks and cursors)
      | epic-0001 feature                   |
      | postings-paging-and-filter.feature  |
      | postings-page-filter.feature        |
      | role-family-classification.feature  |
      | pre-filter-titles.feature           |

    @slice-D
    Examples: EPIC-0001 slice 7, converted in slice D
      | epic-0001 feature    |
      | cost-ceiling.feature |
      | global-pause.feature |

    @slice-E
    Examples: EPIC-0001 slice 5, converted in slice E
      | epic-0001 feature                |
      | submission.feature               |
      | activation-gate.feature          |
      | daily-cap-and-duplicates.feature |
      | blocked-and-manual.feature       |

    @slice-F
    Examples: EPIC-0001 slice 6, converted in slice F
      | epic-0001 feature     |
      | notifications.feature |

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   41  (41 automated, 0 @manual; 0 tagged @r3 in r3). Earlier: 41  (41 automated, 0 @manual; 3 tagged @r1); Outline rows not counted separately
# Path coverage:     happy, sad, validation (delegated to job-preferences and onboarding files),
#                    boundary (cap 3 and Nairobi day edge), permission, duplicate, empty-state, concurrent
# Gaps:              None open in this file.
# Assumptions:       The PRD r1 AC 13.1 example still leaves Kofi's latest work hour, seniority, employment
#                    types, excluded industries and tiers unstated; the Background table sets them as
#                    test data, not product rules.
# r1 resolved:       EPIC-0001 checklist Outline replaces the @manual catch-all (AC 13.1 accepted);
#                    remote-from-home sponsorship answered "No" (CONTEXT r1: sponsorship does not apply
#                    to remote-from-home-country postings); fairness asserted as next_submission
#                    round-robin by last_served_at with cap sit-out.
# ─────────────────────────────────────────────────────────────────────
