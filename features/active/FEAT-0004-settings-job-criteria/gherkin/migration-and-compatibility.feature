# Revised r2: real UI labels (Designer), architecture.md decisions (Architect)
# Revised r1 against prd.r1.md
# Source: EPIC-0004 prd.r1.md — Goals (no Candidate-visible change until Job criteria are edited); Acceptance
#   criteria 7.1–7.4 (with 1.2, 2.4, 4.5, 5.3, 5.4)
# AC 7.4: a stored threshold that is not a whole percent is multiplied by 100, rounded half up, clamped to 1–100;
#   no stored value gives 70. The log records the original and the stored result. Affected postings are re-decided
#   from stored evidence with no AI call, the count of changed postings is logged, and the migration and that
#   re-decision succeed or fail together.
# The migration copies evaluation_setting.match_threshold (stored as 0.700) to the Candidate's Job criteria as 70,
#   with empty lists. Immediately after, every posting's status and skip reason is identical to before, checked by a
#   test over a snapshot of production statuses.
# AC 7.2 (architecture.md): evaluation_setting.match_threshold stays in the database for rollback safety but is
#   removed from the Kysely EvaluationSettingTable type. Only migration 0011 reads it, in raw SQL. The job_criteria
#   table is the only source of the minimum core Match after the migration.
#
# ── EPIC-0001 / EPIC-0002 scenarios superseded by EPIC-0004 (do not edit those files here) ──────────────
# EPIC-0001 gherkin/match-and-ranking.feature
#   - Header note r5, lines 4–9: "The threshold is a backend setting that changes without a code change; the MVP
#     has no dashboard control for it."  SUPERSEDED: the threshold is the Candidate's minimum core Match in
#     Settings (job-criteria-settings.feature; criteria-decision.feature @ac-2.4).
#   - Line 159 "The threshold is a backend setting that changes without a code change" (@ac-4.11 @r5).
#     SUPERSEDED by AC 2.4: criteria-decision.feature "The saved minimum core Match is the threshold for a new
#     evaluation" and re-decision-on-save.feature "Lowering the minimum core Match moves a weak-Match posting
#     to Ranked".
#   - Line 167 "The dashboard offers no control for the Match threshold" (@permission @ac-4.11 @r5).
#     REVERSED: replaced by job-criteria-settings.feature (AC 1, AC 2).
#   - Line 173 "A model output cannot lower the Match threshold" (@ac-4.11 @ac-10.8 @r5).
#     KEPT, Given step now reads the Candidate's minimum core Match: restated as criteria-decision.feature
#     "A model output cannot lower the Candidate's minimum core Match".
#   - Line 132 "A posting below the threshold is skipped with the weak Match reason": reason line
#     "Skipped: core Match isn't strong enough." SUPERSEDED for weak_core_match by AC 2.6
#     ("Skipped: core Match 66% is below your 70%." for 2 of 3). Its daily summary short form is not restated.
#   - Line 84 "Weak-Match postings are never submitted to fill unused cap slots": final step's reason line
#     "Skipped: core Match isn't strong enough." SUPERSEDED by the AC 2.6 line; the rest of the scenario holds.
#   - Line 115 Scenario Outline "A strong core Match needs at least 70% of core responsibilities covered" and the
#     Given "the strong core Match threshold is the default 70%" in lines 116, 133, 142, 174: STILL VALID with
#     the meaning "the Candidate's minimum core Match is 70 (default)".
#   - Line 150 "A posting with no identifiable core responsibilities is a weak Match": KEPT; C-SKIP-4 stays for
#     no_core_responsibilities.
# EPIC-0002 gherkin/eligibility-under-job-preferences.feature (planned, not built)
#   - Line 33 Background "the Match threshold backend setting is 70%", line 676 "The 70% threshold is one shared
#     backend setting", line 688 "A Candidate has no setting to change the Match threshold".
#     SUPERSEDED per PRD Supersessions (EPIC-0002 prd.r2.md line 313): the minimum core Match and the technology
#     lists become per-Candidate Job Preferences fields when EPIC-0002 slice B is built.
# ────────────────────────────────────────────────────────────────────────────────────────────────────────

Feature: Migration to Job criteria and compatibility
  As the Candidate
  I want the move to Job criteria to change nothing I can see until I edit them
  So that my current Ranked and Skipped postings stay exactly as they are

  # ── Happy path ──────────────────────────────────────────────

  @happy @ac-7.1 @ac-1.2
  Scenario: The migration copies the stored threshold as 70 with empty lists
    Given evaluation_setting.match_threshold is stored as 0.700
    When the EPIC-0004 migration runs
    Then the Candidate's minimum core Match is 70
    And the Candidate's frameworks are empty
    And the Candidate's technologies are empty

  @happy @ac-7.1
  Scenario: Every posting's status and skip reason is identical immediately after migration
    Given a snapshot of production Job Posting statuses and skip reasons taken before the migration
    And the snapshot holds postings that are ranked, skipped as "weak_core_match", skipped as "uncovered_mandatory_prerequisite", skipped as "no_core_responsibilities", excluded, evaluation failed, checking and waiting to be checked
    When the EPIC-0004 migration runs on that snapshot
    Then every posting's status equals its status in the snapshot
    And every posting's skip reason equals its skip reason in the snapshot

  @happy @ac-7.1
  Scenario: A weak-Match posting's reason line uses the new copy but keeps its verdict after migration
    Given the Job Posting "Frontend Engineer at Initech" is skipped as "weak_core_match" with stored core Match 6 of 10 before the migration
    When the EPIC-0004 migration runs
    Then "Frontend Engineer at Initech" is still skipped as "weak_core_match"
    And it shows "Skipped: core Match 60% is below your 70%."

  @happy @ac-7.1 @ac-4.5
  Scenario: Postings evaluated before the migration have no technology data and are not skipped for technology
    Given the Job Posting "Frontend Tech Lead at Globex" is ranked before the migration
    When the EPIC-0004 migration runs
    Then "Frontend Tech Lead at Globex" has no technology data
    And "Frontend Tech Lead at Globex" is still ranked

  @happy @ac-7.1
  Scenario: The migration makes no AI call and no network fetch
    Given 200 Job Postings are stored
    When the EPIC-0004 migration runs
    Then no model call is made
    And no Job Posting page is fetched

  @happy @ac-7.1
  Scenario: The migration is idempotent
    Given the EPIC-0004 migration has run
    And the Candidate has saved minimum core Match 80 with frameworks "React"
    When the EPIC-0004 migration runs again
    Then the Candidate's minimum core Match is still 80
    And the Candidate's frameworks are still "React"

  # ── Boundary ────────────────────────────────────────────────

  @boundary @ac-7.1
  Scenario Outline: A whole-percent stored threshold migrates to the same whole percent
    Given evaluation_setting.match_threshold is stored as <stored>
    When the EPIC-0004 migration runs
    Then the Candidate's minimum core Match is <migrated>

    Examples:
      | stored | migrated |
      | 0.700  | 70       |
      | 0.600  | 60       |
      | 1.000  | 100      |
      | 0.010  | 1        |

  @boundary @ac-7.4
  Scenario Outline: A stored threshold that is not a whole percent is rounded half up and clamped to 1 to 100
    Given evaluation_setting.match_threshold is stored as <stored>
    When the EPIC-0004 migration runs
    Then the Candidate's minimum core Match is <migrated>
    And the migration log records the original value <stored> and the stored result <migrated>

    Examples:
      | stored | migrated |
      | 0.655  | 66       |
      | 0.7049 | 70       |
      | 0.705  | 71       |
      | 0.6949 | 69       |
      | 0.695  | 70       |
      | 0.004  | 1        |
      | 0.005  | 1        |
      | 0.000  | 1        |
      | 0.9951 | 100      |
      | 1.250  | 100      |
      | -0.100 | 1        |
    # 0.005 × 100 = 0.5, rounded half up to 1. 0.004 rounds to 0 and clamps to 1. 1.250 gives 125 and clamps to 100.

  @boundary @ac-7.4
  Scenario: With no stored threshold the migration uses 70
    Given evaluation_setting.match_threshold has no stored value
    When the EPIC-0004 migration runs
    Then the Candidate's minimum core Match is 70
    And the Candidate's frameworks and technologies are both empty

  @happy @ac-7.4 @ac-5.3
  Scenario: A rounded threshold re-decides affected postings from stored evidence and logs the change count
    Given evaluation_setting.match_threshold is stored as 0.655
    And the Job Posting "Frontend Engineer at Initech" is ranked with stored core Match 21 of 32
    And the Job Posting "Frontend Tech Lead at Globex" is ranked with stored core Match 7 of 10
    And the Job Posting "Platform Engineer at Hooli" is skipped as "weak_core_match" with stored core Match 6 of 10
    When the EPIC-0004 migration runs
    Then "Frontend Engineer at Initech" is skipped with skip reason "weak_core_match"
    And it shows "Skipped: core Match 65% is below your 66%."
    And "Frontend Tech Lead at Globex" is still ranked
    And "Platform Engineer at Hooli" is still skipped as "weak_core_match"
    And the migration log records 1 posting whose status or skip reason changed
    # 21 of 32 is 65.625%: it met the old 0.655 line and fails the migrated 66%. Display floors it to 65%.

  @happy @ac-7.4 @ac-5.4
  Scenario: The migration's re-decision leaves postings outside step 4 unchanged
    Given evaluation_setting.match_threshold is stored as 0.655
    And the Job Posting "Data Engineer at Pied Piper" is excluded with skip reason "violated_rule" and stored core Match 13 of 20
    And the Job Posting "Mobile Engineer at Hooli" is skipped as "uncovered_mandatory_prerequisite" with stored core Match 13 of 20
    When the EPIC-0004 migration runs
    Then "Data Engineer at Pied Piper" is still excluded with skip reason "violated_rule"
    And "Mobile Engineer at Hooli" is still skipped as "uncovered_mandatory_prerequisite"

  @happy @ac-7.4
  Scenario: The migration's re-decision makes no AI call
    Given evaluation_setting.match_threshold is stored as 0.655
    And 200 Job Postings are ranked or skipped with stored Match evidence
    When the EPIC-0004 migration runs
    Then no model call is made
    And no Job Posting page is fetched
    And no AI spend is recorded

  @happy @ac-7.1 @ac-7.4
  Scenario: A whole-percent threshold logs zero changed postings
    Given evaluation_setting.match_threshold is stored as 0.700
    And 200 Job Postings are ranked or skipped with stored Match evidence
    When the EPIC-0004 migration runs
    Then the migration log records 0 postings whose status or skip reason changed

  @sad @ac-7.4
  Scenario: A failure during the migration's re-decision rolls back the whole migration
    Given evaluation_setting.match_threshold is stored as 0.655
    And the Job Posting "Frontend Engineer at Initech" is ranked with stored core Match 21 of 32
    And re-decision will fail partway through the migration
    When the EPIC-0004 migration runs
    Then the migration reports failure
    And no Job criteria are stored for the Candidate
    And "Frontend Engineer at Initech" is still ranked
    And evaluation_setting.match_threshold is still 0.655

  # ── Sad path ────────────────────────────────────────────────

  @sad @ac-7.2
  Scenario: The old backend setting no longer moves the Match line
    Given the EPIC-0004 migration has run
    And the Candidate's minimum core Match is 70
    And evaluation_setting.match_threshold is changed directly to 0.500
    And a Job Posting has core Match 6 of 10 and both lists are empty
    When the assistant evaluates the Job Posting
    Then the Job Posting is skipped with skip reason "weak_core_match"
    And the posting's stored decision records threshold 70
    And the Candidate's minimum core Match is still 70

  @sad @ac-7.2
  Scenario: Only migration 0011 reads evaluation_setting.match_threshold
    Given the EPIC-0004 migration has run
    When the codebase is searched for reads of evaluation_setting.match_threshold
    Then the only read is the raw SQL in migration 0011
    And the Kysely type for evaluation_setting has no match_threshold field
    And the evaluation_setting table still has the match_threshold column

  # ── Compatibility with EPIC-0002 ────────────────────────────

  @happy @ac-7.3
  Scenario: The UI calls them Job criteria and never Filters
    When the Candidate opens Settings and the Postings page
    Then the Settings section is titled "Job criteria"
    And no label, heading, link or message on either page contains the word "Filters"

  @happy @ac-7.3 @manual
  Scenario: Job criteria are stored where EPIC-0002 can move them without a change in meaning
    Given the architecture describes where Job criteria are stored
    When the Architect and the EPIC-0002 Product Manager review it against EPIC-0002 Job Preferences
    Then they confirm the minimum core Match and both lists can become per-Candidate Job Preferences fields with the same meaning

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   18  (17 automated, 1 @manual) — 2 are Scenario Outlines
# Path coverage:     happy, sad, boundary, duplicate (idempotent migration)
# Gaps:              None.
# ─────────────────────────────────────────────────────────────────────
