# Source: EPIC-0006 prd.r2.md — Acceptance criteria AC-8.1 to AC-8.6 (D5, D8), AC-9.1
# r3 (api-contract.md v1.18.0): the posted date "basis" in step text is the response field "postedDateKind"
#   ("published" or "updated"); postedAt, postedOn, postedDateKind and ageDays are all null or all set.
# r2: the migration is "0020-role-relevance". It runs after EPIC-0002 "0016" to "0019" (forced RLS, per-Candidate
#   candidate_posting). Target families and floor default on EVERY Candidate's Job criteria row. The lead/management
#   rule reads only the Operator's core responsibilities (only the Operator has evaluations before EPIC-0002 slice D).
#   Hidden counts are logged per Candidate. "not_checked" is a per-Candidate status value.
# r2 AC-8.6: this run applies no migration to the live database "eve-postgres-1" (at "0015-retention"); every
#   scenario here runs on a test database.
# r2 tenancy (prd.r2): "the Candidate" is the session Candidate, the Operator Ada unless a scenario names another.
#   Posting facts (title, role family, seniority marker, posted date) are shared; Job criteria, status and counts
#   belong to each Candidate. Cross-Candidate cases live in per-candidate-tenancy.feature. Copy: copy-deck.md keys.
# The migration adds: posted date and basis (null for every existing row), the "not_checked" status value (r1, AC-7.10;
#   no existing row is moved to it), the stored seniority marker, the target-family
#   set and the seniority floor (defaults AC-1.6, AC-2.1). It recomputes the Role family of every titled posting with the
#   AC-1.3 classifier (using stored core responsibilities for the technical lead / people management rule where
#   evaluated), writes the seniority marker for every titled posting, keeps null family for not_software_role skips, and
#   logs counts per family before and after plus the count hidden per reason. It deletes no row and clears no column.
# "Live distribution shape" (AC-8.5): not_software_role skips, unsupported_application_system skips, and
#   evaluation_failed/not_configured rows titled "Solutions Architect" and "TAM Architect".
# Performance targets: slice 8 p95 for a Job Postings page with 5,000 rows (EPIC-0001 slice 8); EPIC-0004 AC 5.5's
#   5 seconds for a Job criteria save.
# The migration makes no AI call and no network fetch (D5, D12).

Feature: Migration re-filters existing postings without losing any
  As the product owner
  I want existing postings reclassified and re-filtered by the new rules in one migration
  So that the board reflects the new rules at once and no data is lost

  # ── Happy path: schema and defaults (AC-8.1) ────────────────

  @happy @AC-8.1
  Scenario: The migration adds posted date and basis as null for every existing row
    Given a database seeded with 300 Job Postings in every status
    When the EPIC-0006 migration runs
    Then every Job Posting has no posted date and no posted date basis
    And the row count is still 300

  @happy @AC-8.1 @AC-7.10
  Scenario: The migration adds the not_checked status and moves no existing row to it
    Given a database seeded with Candidate postings in every status that exists before this epic, for the Operator and for Kofi
    And every Candidate posting's status is recorded
    When the EPIC-0006 migration runs
    Then a Candidate posting can be stored with status "not_checked"
    And no existing Candidate posting has status "not_checked"
    And every Candidate posting's status equals the recorded value

  @happy @AC-8.1 @AC-1.6 @AC-2.1
  Scenario: The migration stores the default target families and seniority floor
    Given a database whose Operator Job criteria are minimum core Match 75, frameworks "React" and technologies "TypeScript"
    When the EPIC-0006 migration runs
    Then the Operator's stored target Role families are exactly "senior_frontend", "technical_lead", "fullstack", "product_engineering", "software_engineering", "backend", "mobile", "platform_engineering" and "people_management"
    And the stored seniority floor hides entry levels
    And the minimum core Match is still 75, frameworks "React" and technologies "TypeScript"

  @happy @AC-8.1 @AC-1.6 @AC-2.1
  Scenario: The migration gives every Candidate's Job criteria the default target families and seniority floor
    Given a database at "0019-candidate-posting" with the Operator Ada and the Candidates Kofi and Wanjiru, each with their own Job criteria row
    And Kofi's minimum core Match is 60
    When migration "0020-role-relevance" runs
    Then Ada, Kofi and Wanjiru each have exactly the nine default target Role families
    And each has the seniority floor that hides entry levels
    And Kofi's minimum core Match is still 60
    And no Job criteria row was added or deleted

  @sad @AC-8.1
  Scenario: Migration 0020 refuses to run before EPIC-0002 migrations 0016 to 0019
    Given a test database at "0015-retention"
    When only migration "0020-role-relevance" is applied
    Then it is not applied
    And the database is still at "0015-retention"

  @happy @AC-8.1
  Scenario: Migration 0020 runs after 0019 and records its schema marker
    Given a test database at "0015-retention"
    When the migrate step runs every pending migration
    Then "0016" to "0019" are applied before "0020-role-relevance"
    And the schema marker "0020-role-relevance" is recorded
    And the api and the worker refuse to start against a database without that marker

  @happy @AC-8.1
  Scenario: The migration deletes no row and clears no column
    Given a database seeded with Job Postings, Match evidence, Applications, Manual Applications and Activation Gate samples
    And every row and every non-null column value is recorded
    When the EPIC-0006 migration runs
    Then every recorded row still exists
    And every recorded non-null column value except role family is unchanged

  # ── Happy path: reclassification (AC-8.2) ───────────────────

  @happy @AC-8.2
  Scenario: The migration recomputes every titled posting's family with the new classifier
    Given these stored Job Postings:
      | label | title                     | status            | stored role family | stored core responsibilities                        |
      | P1    | Solutions Architect       | evaluation_failed | other              | (none)                                              |
      | P2    | TAM Architect             | evaluation_failed | other              | (none)                                              |
      | P3    | Senior Data Engineer      | ranked            | other              | Build pipelines                                     |
      | P4    | Senior Platform Engineer  | ranked            | devops_platform    | Run the platform                                    |
      | P5    | Site Reliability Engineer | skipped           | devops_platform    | Own on-call                                         |
      | P6    | Senior Software Engineer  | ranked            | other              | Build services                                      |
      | P7    | Data Engineering Lead     | ranked            | technical_lead     | Write Python and ship pipelines hands-on            |
      | P8    | Senior Frontend Engineer  | ranked            | senior_frontend    | Build React UIs                                     |
    When the EPIC-0006 migration runs
    Then the stored role families are:
      | label | role family          |
      | P1    | solutions_customer   |
      | P2    | solutions_customer   |
      | P3    | data_ml              |
      | P4    | platform_engineering |
      | P5    | devops_platform      |
      | P6    | software_engineering |
      | P7    | data_ml              |
      | P8    | senior_frontend      |

  @happy @AC-8.2
  Scenario: The migration applies the core-responsibility rule to evaluated lead and management titles
    Given the stored Job Posting "Engineering Lead" with role family "technical_lead", evaluated for the Operator with core responsibilities "Hiring, performance reviews and line management of 12 engineers"
    And the stored unevaluated Job Posting "Engineering Lead" with no core responsibilities
    When the EPIC-0006 migration runs
    Then the evaluated posting's role family is "people_management"
    And the unevaluated posting's role family is "technical_lead"

  @sad @AC-8.2
  Scenario: The migration reads only the Operator's core responsibilities for the lead and management rule
    Given the stored Job Posting "Engineering Lead" with role family "technical_lead" is held by the Operator and by Kofi
    And Kofi's row holds core responsibilities "Hiring, performance reviews and line management of 12 engineers"
    And the Operator's row has no core responsibilities
    When the EPIC-0006 migration runs
    Then the posting's role family is "technical_lead"

  @happy @AC-8.2
  Scenario: The migration writes a seniority marker for every titled posting
    Given stored Job Postings titled "Junior Frontend Developer", "Senior Frontend Engineer", "Software Engineer" and "Senior/Junior Developer"
    When the EPIC-0006 migration runs
    Then each titled posting has a stored seniority marker
    And with the default floor only "Junior Frontend Developer" is below the seniority floor

  @sad @AC-8.2
  Scenario: Postings skipped as not_software_role keep a null family
    Given 6 stored Job Postings were skipped by the pre-filter as "not_software_role" with no role family
    When the EPIC-0006 migration runs
    Then each of those 6 postings still has no role family
    And each is still skipped as "not_software_role"

  @sad @AC-8.2
  Scenario: Untitled postings keep their family and get no seniority marker
    Given a stored untitled Job Posting from a pasted link with role family "other"
    When the EPIC-0006 migration runs
    Then its role family is still "other"
    And it has no seniority marker

  @happy @AC-8.2
  Scenario: The migration logs counts per family before and after, and the count hidden per reason per Candidate
    Given the seeded live distribution shape held by the Operator
    And Kofi holds 10 of those postings
    When the EPIC-0006 migration runs
    Then the migration log holds the count of postings per role family before the migration
    And the count per role family after the migration
    And for the Operator and for Kofi, the count of their hidden postings for each of off-target, below seniority floor, undated and older than 60 days
    And Kofi's logged hidden total is 10

  @happy @AC-8.2
  Scenario: The migration makes no AI call and reads no network
    Given 500 stored Job Postings
    And the AI provider and all outbound network access fail every request
    When the EPIC-0006 migration runs
    Then it completes successfully
    And no AI call and no outbound network request was made

  # ── Status unchanged (AC-8.3) ───────────────────────────────

  @happy @AC-8.3
  Scenario: The migration changes no posting's status, skip reason, Match evidence or technologies
    Given the seeded live distribution shape plus ranked, excluded and weak_core_match postings
    And every posting's status, skip reason, skip detail, evaluation failure, Match evidence and technologies are recorded
    When the EPIC-0006 migration runs
    Then every posting's status, skip reason, skip detail, evaluation failure, Match evidence and technologies equal the recorded values

  @happy @AC-8.3
  Scenario: The migration runs no EPIC-0004 re-decision and changes no criteria version
    Given the criteria version is 4
    When the EPIC-0006 migration runs
    Then the criteria version is still 4
    And no posting records a new decision

  # ── Expected live effect (AC-8.4, P5) ───────────────────────

  @happy @AC-8.4
  Scenario: After the migration every existing posting is undated and hidden, and the board explains it
    Given a test database seeded with 2,222 Operator Job Postings in the live distribution: 1,135 skipped "not_software_role", 158 skipped "unsupported_application_system" and 929 "evaluation_failed" with failure kind "not_configured"
    When the EPIC-0006 migration runs
    And the Candidate signs in and opens the Ranked tab
    Then no posting is listed on any tab
    And the board shows one hidden-count line reading "2,222 postings hidden: 2,222 with no posted date."
    And the all-hidden empty state shows "Every posting Eve found is hidden" (postings.allHidden.title) with body postings.allHidden.bodyUndated and the link "Change job criteria"
    And the hidden-count line has no link, so the page has exactly one link to Job criteria

  @happy @AC-8.4 @AC-3.4
  Scenario: After the migration hidden counts use the first reason, so not_software_role skips count as off-target
    Given the same seeded 2,222 postings
    When the EPIC-0006 migration runs
    And the Job Postings list is requested with tab "all"
    Then the off-target hidden count includes all 1,135 "not_software_role" postings and every off-target family posting
    And the undated count holds every remaining posting
    And the hidden total is 2,222

  # ── Live distribution test (AC-8.5) ─────────────────────────

  @happy @AC-8.5
  Scenario: The live distribution shape is re-filtered as the PRD requires
    Given a database seeded with:
      | title                            | status            | skip reason                    | failure kind   | role family |
      | Hotline Paralegal                | skipped           | not_software_role              |                | (null)      |
      | Marketing Operations Specialist  | skipped           | not_software_role              |                | (null)      |
      | Senior Frontend Engineer         | skipped           | unsupported_application_system |                | senior_frontend |
      | Solutions Architect              | evaluation_failed |                                | not_configured | other       |
      | TAM Architect                    | evaluation_failed |                                | not_configured | other       |
      | Senior Software Engineer         | evaluation_failed |                                | not_configured | other       |
    When the EPIC-0006 migration runs
    And each seeded posting is given a posted date of 2026-10-20
    And today in WAT is 2026-10-24
    Then "Hotline Paralegal" and "Marketing Operations Specialist" are hidden as off-target
    And "Solutions Architect" and "TAM Architect" have role family "solutions_customer" and are hidden as off-target
    And "Senior Software Engineer" has role family "software_engineering" and is visible
    And "Senior Frontend Engineer" is visible on the "Skipped and excluded" tab with its unsupported Application System reason
    And every seeded posting keeps its status, skip reason and failure kind

  @happy @AC-8.5 @AC-3.1
  Scenario: The live distribution test checks that a second Candidate's hidden counts follow their own settings
    Given the seeded live distribution above is held by the Operator and by Kofi
    And each seeded posting is given a posted date of 2026-10-20
    And today in WAT is 2026-10-24
    And after the migration Kofi's Job criteria target every family and show all levels
    When the Operator and Kofi each request the Job Postings list with tab "all"
    Then the Operator's off-target hidden count is 4
    And Kofi's off-target hidden count is 2, the two "not_software_role" postings
    And "Solutions Architect" and "TAM Architect" are visible to Kofi and hidden for the Operator

  # ── Idempotency ─────────────────────────────────────────────

  @duplicate @AC-8.1
  Scenario: An installation that already applied the migration does not run it again
    Given the EPIC-0006 migration has run and the Operator then checked "Data and ML" and saved
    When the migrate step runs again
    Then the EPIC-0006 migration is not applied a second time
    And the stored target Role families still include "data_ml"

  @empty-state @AC-8.1
  Scenario: The migration on an installation with no postings succeeds
    Given no Job Posting is stored
    When the EPIC-0006 migration runs
    Then it completes successfully
    And the default target families and seniority floor are stored

  @sad @AC-8.1
  Scenario: A failure during the migration rolls back the whole migration
    Given 300 stored Job Postings
    And the migration will fail while writing role families
    When the EPIC-0006 migration runs
    Then it fails
    And no posting's role family, posted date column or seniority marker was written
    And no target families or seniority floor are stored on any Candidate's Job criteria

  # ── Live database not migrated in this run (AC-8.6) ─────────

  @manual @AC-8.6
  Scenario: This run applies no migration to the live database
    # @manual: checked by reading the run's command log and the live database's applied-migration list.
    Given the live database "eve-postgres-1" is at "0015-retention" when the run starts
    When the EPIC-0006 run finishes
    Then "eve-postgres-1" is still at "0015-retention"
    And no "migrate" command in the run targeted "eve-postgres-1"
    And every migration and verification step ran against a test database

  @manual @AC-8.6
  Scenario: Applying 0020 to the live database waits for the owner's EPIC-0002 cutover
    # @manual: an operational precondition, documented in architecture.r1 "Operational notes for DevOps".
    Given the product owner has not approved the EPIC-0002 owner cutover
    When the run's DevOps output lists the steps to apply "0020-role-relevance" to "eve-postgres-1"
    Then the steps require a verified backup, the worker stopped and "CANDIDATE_GOOGLE_SUB" set for "migrate" only and unset afterwards
    And they run "0016" to "0020" in one "migrate" run only after the owner approves

  # ── Performance (AC-9.1) ────────────────────────────────────

  @boundary @AC-9.1
  Scenario Outline: A Job Postings page with hidden counts stays within the slice 8 p95 at 5,000 postings
    Given the Operator holds 5,000 Job Postings, of which 2,000 are hidden across all four reasons
    And Kofi holds 5,000 other Job Postings
    When the Job Postings list is requested 100 times with tab "<tab>" and families "<families>"
    Then the 95th percentile response time, including hidden counts, is within the slice 8 p95 target

    Examples:
      | tab     | families        |
      | ranked  | (none)          |
      | skipped | (none)          |
      | all     | (none)          |
      | all     | senior_frontend |

  @boundary @AC-9.1
  Scenario: A Job criteria save that changes families or the floor finishes within 5 seconds at 5,000 postings
    Given 5,000 Job Postings are stored
    When the Candidate checks "Data and ML", selects "Show all levels" and saves the Job criteria section 20 times, alternating back
    Then the 95th percentile save time is under 5 seconds

  @manual @AC-9.1
  Scenario: The p95 holds on the production VPS
    # @manual: needs the production VPS with a 5,000-row copy; CI runs the automated scenarios above.
    Given the production VPS holds 5,000 Job Postings
    When the Job Postings page is loaded 100 times
    Then the 95th percentile is within the slice 8 target

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   29  (26 automated, 3 @manual) — 1 Scenario Outlines
# Path coverage:     happy, sad, boundary, duplicate, empty-state
# Gaps:              None. The AC-8.5 seed adds posted dates after migration to observe off-target hiding apart from
#                    the undated rule. AC-8.6 is operational and @manual.
# ─────────────────────────────────────────────────────────────────────
