# Revision r4 (2026-10-21)
# Source: EPIC-0002 prd.r4.md — User story 4; Acceptance criteria 1.13 and 1.15 (with 1.11, 5.14, 5.17, 5.19,
#   11.5), conflicts C29, C42. architecture.r4.md "Slice A0: golden capture (r4)", items 1 to 8, and
#   "Work-authorization and sponsorship answers" (A0 label regression set).
# AC IDs are <section>.<position> in prd.r4.md's acceptance criteria.
# A0 changes no runtime behaviour. It records, against the code on main (4ab4dc1 or later, with EPIC-0003 if it
#   has merged), the outputs EPIC-0002 promises not to change, so that A1, A2, B, D, E and F can each prove
#   byte-equality. Every scenario in this file is @slice-A0 except the last section, which names the later
#   slices that rerun the snapshots.
# D15: the migrated Operator has no saved keyword, so the keyword skip rule adds nothing to the A0 snapshots.
# File paths are the architecture's. Field names inside the snapshots are the Backend Engineer's; scenarios
#   assert what each snapshot records, not its JSON shape.
# The A0 work-question regression scenarios written in r2 stay in migration-and-operator-bootstrap.feature
#   (AC 1.15 regression set); this file adds the r4 files, guard and suite items.

Feature: Slice A0 golden capture
  As the Operator
  I want the outputs EPIC-0002 must not change recorded against main before any tenancy code lands
  So that every later slice can prove my verdicts, ranks, pages, answers and spend controls are unchanged

  # ── Item 1: the posting fixtures ────────────────────────────

  @boundary @ac-1.15 @slice-A0 @r4
  Scenario: The posting fixture file holds at least 40 postings
    Given the A0 fixture file "apps/api/src/discovery/rules/__golden__/owner-postings.json"
    When the fixtures are counted
    Then there are at least 40 fixture postings

  @boundary @ac-1.15 @slice-A0 @r4
  Scenario Outline: The posting fixtures cover every Eligibility rule outcome
    Given the A0 fixture file "owner-postings.json"
    When the fixtures are grouped by the "<rule>" rule result
    Then at least one fixture has each result in "<results>"

    Examples:
      | rule            | results                                          |
      | location        | met, violated, Unverified                        |
      | relocation      | met, violated, Unverified                        |
      | sponsorship     | met, violated, Unverified, not applicable        |
      | pay             | met, violated, Unverified                        |
      | hours           | met, violated, Unverified                        |
      | industry        | met, violated, Unverified                        |
      | employment type | met, violated, Unverified                        |

  @boundary @ac-1.15 @slice-A0 @r4
  Scenario: At least 30 fixtures cover the EPIC-0001 AC 4 Eligibility outcomes
    Given the A0 fixture file "owner-postings.json"
    When the fixtures tagged for Eligibility coverage are counted
    Then there are at least 30
    And one of them publishes pay in a currency with no exchange rate

  @boundary @ac-1.15 @slice-A0 @r4
  Scenario Outline: The posting fixtures hold at least 2 titles for each role family
    Given the A0 fixture file "owner-postings.json"
    When the fixtures whose recorded role family is "<family>" are counted
    Then there are at least 2

    Examples:
      | family              |
      | senior_frontend     |
      | tech_lead           |
      | fullstack           |
      | product_engineering |
      | backend             |
      | mobile              |
      | devops_platform     |
      | people_management   |
      | other               |

  @boundary @ac-1.15 @slice-A0 @r4
  Scenario Outline: The posting fixtures cover the slice 8 classifier precedence cases
    Given the A0 fixture file "owner-postings.json"
    When the fixtures are searched for "<case>"
    Then at least one fixture covers it

    Examples:
      | case                                                                         |
      | a people management title that is not hands-on technical lead                |
      | a hands-on technical lead title that is not people management                |
      | a React Native title classified as senior_frontend                           |

  @boundary @ac-1.15 @ac-5.17 @slice-A0 @r4
  Scenario Outline: The posting fixtures hold at least 8 pre-filter titles
    Given the A0 fixture file "owner-postings.json"
    When the pre-filter fixtures are searched for "<title form>"
    Then at least one fixture has that form

    Examples:
      | title form                                  |
      | a title that passes the pre-filter          |
      | a non-software title                        |
      | a sales engineer title                      |
      | a support engineer title                    |
      | a customer engineer title                   |
      | a solutions engineer title                  |
      | a field engineer title                      |
      | an HR title without "engineer"              |
      | an HR title with "engineer"                 |

  @happy @ac-1.15 @slice-A0 @r4
  Scenario: Every posting fixture carries stored facts and a Match result so no AI call runs
    Given the A0 fixture file "owner-postings.json"
    When "owner-regression.spec.ts" runs with the AI provider unreachable
    Then the spec passes
    And zero outbound AI provider requests are made

  # ── Item 2: the posting snapshot ────────────────────────────

  @happy @ac-1.15 @slice-A0 @r4
  Scenario Outline: The posting snapshot records each listed output for every fixture
    Given "owner-regression.spec.ts" has written "owner-regression.snap.json"
    When the snapshot entry for any fixture is read
    Then it records the "<output>"

    Examples:
      | output                                        |
      | pre-filter result                             |
      | role family classification                    |
      | folded title                                  |
      | posting verdict status                        |
      | skip reason and skip detail                   |
      | Unverified labels                             |
      | Match coverage                                |

  @happy @ac-1.15 @ac-5.14 @slice-A0 @r4
  Scenario: The posting snapshot records the full ranked order of the ranked fixtures
    Given "owner-regression.snap.json" has been written
    When its ranked order is read
    Then it lists every ranked fixture once in rankPostings order under the owner's tiers

  @happy @ac-1.15 @ac-5.14 @slice-A0 @r4
  Scenario Outline: The ranked fixtures include each tie-break the built order uses
    Given the ranked fixtures in "owner-postings.json"
    When the pairs that share tier and Match coverage are listed
    Then at least one pair is ordered by "<tie-break>"

    Examples:
      | tie-break                                                     |
      | employer board before remote board or pasted link             |
      | earlier discovery time                                        |
      | lower ID                                                      |

  @happy @ac-1.15 @slice-A0 @r4
  Scenario: The posting snapshot is stable across reruns on the same commit
    Given "owner-regression.snap.json" was written on commit "4ab4dc1"
    When "owner-regression.spec.ts" runs again on the same commit
    Then the snapshot it produces is byte-equal to the committed snapshot

  @happy @ac-1.15 @slice-A0 @r4
  Scenario: Each snapshot header records the base commit it was captured on
    Given the A0 snapshots were captured on main at commit "4ab4dc1"
    When the header of each A0 snapshot file is read
    Then each header names commit "4ab4dc1"

  @happy @ac-1.15 @slice-A0 @r4
  Scenario: A comment at the title fold states the backfill rule (CR8-03)
    Given slice A0 has been committed
    When the source of the title fold function is read
    Then a comment beside it states that changing the fold requires a backfill of every stored folded title and a re-fold of saved keywords

  @sad @ac-1.15 @slice-A0 @r4
  Scenario: A change to the title fold fails the posting snapshot
    Given "owner-regression.snap.json" is committed
    And the title fold is changed so that "Réact Engineer" folds differently
    When "owner-regression.spec.ts" runs
    Then the spec fails on the folded title of every affected fixture

  @sad @ac-1.15 @slice-A0 @r4
  Scenario: A change to the role family classifier fails the posting snapshot
    Given "owner-regression.snap.json" is committed
    And the classifier is changed so that "Platform Engineer" is no longer "devops_platform"
    When "owner-regression.spec.ts" runs
    Then the spec fails on that fixture's role family

  # ── Item 3: the work-question snapshot ──────────────────────

  @happy @ac-1.15 @ac-5.19 @slice-A0 @r4
  Scenario: The work-question label file and snapshot exist with the r2 scope unchanged
    Given slice A0 has been committed
    When the files "apps/api/src/submission/__golden__/work-labels.json" and "work-question-regression.snap.json" are read
    Then both exist
    And every label of the r2 definition is present
    And the snapshot records the classifier result for each of the five accepted owner texts per label

  # ── Item 4: the Job Postings page snapshot ──────────────────

  @happy @ac-1.13 @slice-A0 @r4
  Scenario Outline: The page snapshot records each tab and filter of the fixed set
    Given the A0 fixtures are seeded into a test database at the current schema
    When the page spec requests the Job Postings list as the single Candidate with tab "<tab>", families "<families>", keyword "<keyword>" and limit 5
    Then "job-postings-page.snap.json" holds an entry for that tab and filter

    Examples:
      | tab     | families            | keyword  |
      | ranked  | (none)              | (none)   |
      | skipped | (none)              | (none)   |
      | all     | (none)              | (none)   |
      | ranked  | senior_frontend     | (none)   |
      | ranked  | tech_lead           | (none)   |
      | ranked  | fullstack           | (none)   |
      | ranked  | product_engineering | (none)   |
      | ranked  | backend             | (none)   |
      | ranked  | mobile              | (none)   |
      | ranked  | devops_platform     | (none)   |
      | ranked  | people_management   | (none)   |
      | ranked  | other               | (none)   |
      | all     | backend,mobile      | (none)   |
      | all     | (none)              | react    |
      | all     | (none)              | Réact    |
      | all     | (none)              | engineer |
      | all     | backend             | engineer |

  @happy @ac-1.13 @slice-A0 @r4
  Scenario: The family-alone and keyword entries are captured for every tab
    Given the A0 page spec has run
    When the entries of "job-postings-page.snap.json" are listed
    Then each family alone, "backend,mobile" and each keyword of the fixed set has an entry for tabs "ranked", "skipped" and "all"

  @happy @ac-1.13 @slice-A0 @r4
  Scenario Outline: Each page snapshot entry records the listed values
    Given "job-postings-page.snap.json" has been written
    When any entry is read
    Then it records the "<value>"

    Examples:
      | value                                              |
      | totalCount                                         |
      | waitingToBeCheckedCount                            |
      | IDs in order of the first page                     |
      | IDs in order of the second page                    |
      | rank of every posting on the first two pages       |
      | whether nextCursor is null on each page            |

  @happy @ac-1.13 @slice-A0 @r4
  Scenario: The page snapshot records no cursor value
    Given "job-postings-page.snap.json" has been written
    When the snapshot is searched for a cursor string
    Then no cursor value is present

  # ── Item 5: the controls snapshot ───────────────────────────

  @happy @ac-1.11 @ac-11.5 @slice-A0 @r4
  Scenario: The controls snapshot records the Operator's controls body and E4 render for a seeded month
    Given a test database seeded with October 2026 spend, a ceiling raise and a cost pause
    When the A0 controls spec runs
    Then "apps/api/test/__golden__/controls.snap.json" holds the Operator's controls response body for that month
    And it holds the E4 cost-pause email render for that month

  # ── Item 6: the snapshot-change guard ───────────────────────

  @sad @ac-1.15 @slice-A0 @r4
  Scenario Outline: A snapshot file changed without its spec running fails the build
    Given the committed snapshot "<snapshot>"
    And the snapshot file is edited by hand without running "<spec>"
    When the build's tests run
    Then the build fails naming "<snapshot>"

    Examples:
      | snapshot                           | spec                                |
      | owner-regression.snap.json         | owner-regression.spec.ts            |
      | work-question-regression.snap.json | work-question-regression.spec.ts    |
      | job-postings-page.snap.json        | the Job Postings page spec          |
      | controls.snap.json                 | the controls spec                   |

  @sad @ac-1.15 @slice-A0 @r4
  Scenario: A snapshot change bundled with other changes is refused
    Given a commit changes "owner-regression.snap.json" and also "apps/api/src/discovery/rules/pay.ts"
    When the snapshot-change check runs on that commit
    Then the check fails stating that a snapshot change needs its own commit

  @sad @ac-1.15 @slice-A0 @r4
  Scenario: A snapshot change in a commit with no reason is refused
    Given a commit changes only "job-postings-page.snap.json" and its message gives no reason
    When the snapshot-change check runs on that commit
    Then the check fails stating that the commit message must give the reason

  @happy @ac-1.15 @slice-A0 @r4
  Scenario: A snapshot change in its own commit with a reason is accepted
    Given a commit changes only "owner-regression.snap.json" after its spec ran
    And its message is "Re-capture owner snapshot: fixture P-41 Match coverage corrected from 0.69 to 0.71"
    When the snapshot-change check runs on that commit
    Then the check passes

  @duplicate @ac-1.15 @slice-A0 @r4
  Scenario: Rerunning every A0 spec with no code change leaves every snapshot unchanged
    Given every A0 snapshot is committed
    When every A0 spec runs twice
    Then no snapshot file differs from its committed content

  # ── Item 7: extraction and seed scripts ─────────────────────

  @happy @ac-1.15 @slice-A0 @r4
  Scenario Outline: Each A0 input has a checked-in script that regenerates it
    Given slice A0 has been committed
    When the script beside "<input>" runs
    Then it regenerates "<input>" byte-equal to the committed file

    Examples:
      | input                              |
      | owner-postings.json                |
      | work-labels.json                   |
      | the Job Postings page seed         |
      | the controls seed                  |

  # ── Item 8: the full suite ──────────────────────────────────

  @happy @ac-1.15 @slice-A0 @r4
  Scenario Outline: The full suite passes on the A0 commit
    Given slice A0 has been committed on main
    When the "<suite>" test suite runs
    Then it passes

    Examples:
      | suite                                      |
      | EPIC-0001 slice 5 unit and integration     |
      | EPIC-0001 slice 6 unit and integration     |
      | EPIC-0001 slice 7 unit and integration     |
      | EPIC-0001 slice 8 unit and integration     |
      | api, worker, web and contracts full suite  |

  @happy @ac-1.15 @slice-A0 @r4
  Scenario: With EPIC-0003 merged its suite also passes on the A0 commit
    Given EPIC-0003 has merged into main before slice A0
    When the EPIC-0003 test suite runs on the A0 commit
    Then it passes
    And every A0 snapshot is byte-equal to one captured on main without EPIC-0003

  @happy @ac-1.15 @slice-A0 @r4
  Scenario: Slice A0 changes no runtime behaviour
    Given the A0 commit and its parent on main
    When the diff between them is read
    Then it changes only test files, fixtures, snapshots, their scripts and the comment at the title fold

  # ── Who reruns the snapshots ────────────────────────────────

  @sad @ac-1.13 @ac-1.15 @r4
  Scenario Outline: A later slice fails when an A0 snapshot it reruns differs
    Given the A0 snapshots are committed
    And slice "<slice>" changes the code so that "<snapshot>" would differ for the Operator
    When the exit tests of slice "<slice>" run
    Then the slice fails on "<snapshot>"

    @slice-A1
    Examples: A1 reruns items 2 to 5 against the migrated owner
      | slice | snapshot                            |
      | A1    | owner-regression.snap.json          |
      | A1    | work-question-regression.snap.json  |
      | A1    | job-postings-page.snap.json         |
      | A1    | controls.snap.json                  |

    @slice-A2
    Examples: A2
      | slice | snapshot                            |
      | A2    | job-postings-page.snap.json         |

    @slice-B
    Examples: B reruns items 2 and 3 under the owner's preferences, item 4 through the per-Candidate query, and item 5 for the Operator
      | slice | snapshot                            |
      | B     | owner-regression.snap.json          |
      | B     | work-question-regression.snap.json  |
      | B     | job-postings-page.snap.json         |
      | B     | controls.snap.json                  |

    @slice-E
    Examples: E reruns items 2 to 4
      | slice | snapshot                            |
      | E     | owner-regression.snap.json          |
      | E     | work-question-regression.snap.json  |
      | E     | job-postings-page.snap.json         |

    @slice-F
    Examples: F reruns items 2 to 4
      | slice | snapshot                            |
      | F     | owner-regression.snap.json          |
      | F     | work-question-regression.snap.json  |
      | F     | job-postings-page.snap.json         |

  @happy @ac-1.11 @ac-11.5 @slice-D @r4
  Scenario: Slice D's controls snapshot may differ only in the UTC month-end time
    Given the A0 controls snapshot is committed
    When slice D reruns the controls spec for the Operator
    Then the only difference from the snapshot is the month-end time shown in UTC with its WAT equivalent

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   see SUMMARY.md (all tagged @r4, 0 @manual)
# Path coverage:     happy, sad, boundary, duplicate (validation, permission, empty-state and concurrent:
#                    not applicable to a test-only slice)
# Gaps:              None for the A0 definition items 1 to 8.
# ─────────────────────────────────────────────────────────────────────
