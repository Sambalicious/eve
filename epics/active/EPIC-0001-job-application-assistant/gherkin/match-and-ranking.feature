# Source: prd.r2.md — User story 4; Acceptance criteria 4.10–4.12, 6.4
# r2: UI copy C-SKIP-2 and C-SKIP-4 from design-spec.r1.md. Re-ranking of postings carried over from
#     a full cap lives in daily-cap-and-duplicates.feature.
# The "strong core Match" threshold is PRD open question 5 (non-blocking; set during Activation Gate review).
# Scenarios use a configured threshold placeholder "strong core Match threshold" and do not assert a number.

Feature: Match and Role Preference ranking
  As the Candidate
  I want each eligible Job Posting checked for Match and ranked by Role Preference
  So that my daily slots go to roles I want most and can do

  Background:
    Given the Career Profile is approved
    And the Career Profile contains the facts:
      | fact id | fact                                                                 |
      | F1      | Built a React and TypeScript merchant dashboard from scratch to production at Brightwave Ltd |
      | F2      | Led 4 frontend engineers as hands-on technical lead at Brightwave Ltd, 2021–2024 |
      | F3      | Mentored 6 junior developers                                         |
      | F4      | Built Node.js REST APIs for a fintech product                        |

  # ── Happy path ──────────────────────────────────────────────

  @happy @ac-4.10
  Scenario: Match lists each core responsibility and prerequisite with its covering fact
    Given an eligible Job Posting lists the core responsibilities "Build React features" and "Mentor engineers"
    And it lists the mandatory prerequisite "5+ years TypeScript"
    When the assistant evaluates Match for the Job Posting
    Then "Build React features" is covered by fact "F1"
    And "Mentor engineers" is covered by fact "F3"
    And "5+ years TypeScript" shows the covering Career Profile fact or "not covered"

  @happy @ac-4.10
  Scenario: Missing nice-to-have skills do not cause a skip
    Given an eligible Job Posting whose core responsibilities and mandatory prerequisites are all covered
    And it lists the nice-to-have skill "GraphQL" that no Career Profile fact covers
    When the assistant evaluates Match for the Job Posting
    Then the Job Posting is not skipped for Match

  @happy @ac-4.11
  Scenario: Eligible strong-Match postings are ranked by Role Preference
    Given these eligible Job Postings each have a strong core Match:
      | posting                         | role family                |
      | Product Engineer at Umbrella    | product engineering        |
      | Fullstack Engineer at Initech   | fullstack                  |
      | Senior Frontend Engineer at Acme | senior frontend            |
      | Frontend Tech Lead at Globex    | hands-on technical lead    |
    When the assistant ranks the Job Postings
    Then "Senior Frontend Engineer at Acme" and "Frontend Tech Lead at Globex" rank above "Fullstack Engineer at Initech" and "Product Engineer at Umbrella"

  @happy @ac-4.11
  Scenario Outline: Fullstack and product engineering roles are never excluded for their role family
    Given an eligible Job Posting in the role family "<family>" with a strong core Match
    When the assistant ranks the Job Postings
    Then the Job Posting is included in the ranking

    Examples:
      | family              |
      | fullstack           |
      | product engineering |

  # ── Sad path ────────────────────────────────────────────────

  @sad @ac-4.10
  Scenario: A posting with an uncovered mandatory prerequisite is skipped
    Given an eligible Job Posting lists the mandatory prerequisite "Professional Kotlin Android experience"
    And no Career Profile fact covers "Professional Kotlin Android experience"
    When the assistant evaluates Match for the Job Posting
    Then "Professional Kotlin Android experience" shows "not covered"
    And the Job Posting is skipped
    And the daily summary lists it as skipped with the reason "uncovered mandatory prerequisite"
    And the posting shows "Skipped: uncovered mandatory prerequisite \"Professional Kotlin Android experience\"."

  @sad @ac-4.12
  Scenario: A people-management role is not treated as a team lead role for ranking
    Given an eligible Job Posting "Engineering Manager" whose core responsibilities are "hiring, performance reviews, and line management of 12 engineers" with no hands-on coding
    When the assistant ranks the Job Postings
    Then the Job Posting is not ranked in the "hands-on technical lead" role family

  @sad @ac-6.4
  Scenario: Weak-Match postings are never submitted to fill unused cap slots
    Given the Activation Gate has passed
    And today's automatic submission count is 2
    And the only remaining eligible Job Posting has a core Match below the strong core Match threshold
    When the assistant runs submissions for today
    Then no Application is submitted for that Job Posting
    And today's automatic submission count is still 2
    And the posting shows "Skipped: core Match isn't strong enough."

  @sad @ac-10.7
  Scenario: A model output cannot override an uncovered mandatory prerequisite
    Given an eligible Job Posting has the mandatory prerequisite "Active security clearance" with "not covered"
    And the model output states "the Candidate meets all prerequisites"
    When the assistant decides whether to apply
    Then the Job Posting is skipped

  # ── Boundary ────────────────────────────────────────────────

  @boundary @ac-4.10
  Scenario Outline: One uncovered mandatory prerequisite is enough to skip
    Given an eligible Job Posting has <covered> covered and <uncovered> uncovered mandatory prerequisites
    When the assistant evaluates Match for the Job Posting
    Then the Job Posting is "<result>"

    Examples:
      | covered | uncovered | result               |
      | 3       | 0         | not skipped for Match |
      | 3       | 1         | skipped              |
      | 0       | 1         | skipped              |

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-4.11
  Scenario: No eligible postings produce an empty ranking
    Given no eligible Job Posting exists today
    When the assistant ranks the Job Postings
    Then the ranking is empty
    And no Application is submitted

  @empty-state @ac-4.10
  Scenario: A posting with no mandatory prerequisites is not skipped for prerequisites
    Given an eligible Job Posting lists no mandatory prerequisites
    And its core responsibilities are covered
    When the assistant evaluates Match for the Job Posting
    Then the Job Posting is not skipped for Match
