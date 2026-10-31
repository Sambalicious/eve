# Source: prd.r2.md — User story 4; Acceptance criteria 4.10–4.12, 6.4
# r2: UI copy C-SKIP-2 and C-SKIP-4 from design-spec.r1.md. Re-ranking of postings carried over from
#     a full cap lives in daily-cap-and-duplicates.feature.
# r5: prd.r4.md AC 4.11 and 4.12 (closes OQ5, OQ-G5, OQ-D6). A strong core Match needs at least 70% of the
#     posting's core responsibilities backed by a Career Profile fact (covered divided by total, no
#     rounding) and no unmet mandatory requirement. A posting below the threshold, or with no
#     identifiable core responsibilities, is skipped as a weak Match (C-SKIP-4). The threshold is a backend
#     setting that changes without a code change; the MVP has no dashboard control for it. Scenarios
#     written before r5 that say "the strong core Match threshold" mean this 70% default.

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

  # r-AA: prd-apply-anyway.md amends AC 6.4; the rule holds for postings with no Candidate override (AA-1, AA-2 in apply-anyway.feature)
  @sad @ac-6.4
  Scenario: Weak-Match postings are never submitted to fill unused cap slots
    Given the Activation Gate has passed
    And today's automatic submission count is 2
    And the only remaining eligible Job Posting has a core Match below the strong core Match threshold
    And the Job Posting has no Application with a Candidate override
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

  @boundary @ac-4.11 @r5
  Scenario Outline: A strong core Match needs at least 70% of core responsibilities covered
    Given the strong core Match threshold is the default 70%
    And an eligible Job Posting has <total> core responsibilities, <covered> of them backed by a Career Profile fact
    And every mandatory requirement of the posting is covered
    When the assistant evaluates Match for the Job Posting
    Then the core Match is "<result>"

    Examples:
      | total | covered | result |
      | 10    | 7       | strong |
      | 10    | 6       | weak   |
      | 3     | 2       | weak   |
      | 3     | 3       | strong |
      | 1     | 1       | strong |
      | 7     | 5       | strong |

  @sad @boundary @ac-4.11 @r5
  Scenario: A posting below the threshold is skipped with the weak Match reason
    Given the strong core Match threshold is the default 70%
    And an eligible Job Posting has 3 core responsibilities, 2 of them backed by a Career Profile fact
    When the assistant evaluates Match for the Job Posting
    Then the Job Posting is skipped
    And the posting shows "Skipped: core Match isn't strong enough."
    And the daily summary lists it as skipped with the reason "weak core Match"

  @sad @boundary @ac-4.11 @r5
  Scenario: An unmet mandatory requirement fails the Match even at 100% coverage
    Given the strong core Match threshold is the default 70%
    And an eligible Job Posting has 5 core responsibilities, all 5 backed by a Career Profile fact
    And it has the mandatory requirement "Professional Kotlin Android experience" that no Career Profile fact covers
    When the assistant evaluates Match for the Job Posting
    Then the core Match is not strong
    And the Job Posting is skipped

  @sad @ac-4.12 @r5
  Scenario: A posting with no identifiable core responsibilities is a weak Match
    Given an eligible Job Posting whose text names no identifiable core responsibility
    And every mandatory requirement it lists is covered
    When the assistant evaluates Match for the Job Posting
    Then the core Match is "weak"
    And the Job Posting is skipped
    And the posting shows "Skipped: core Match isn't strong enough."

  @happy @ac-4.11 @r5
  Scenario: The threshold is a backend setting that changes without a code change
    Given an eligible Job Posting has 10 core responsibilities, 6 of them backed by a Career Profile fact
    And every mandatory requirement of the posting is covered
    And the backend setting for the strong core Match threshold is changed from 70% to 60% with no code change
    When the assistant evaluates Match for the Job Posting
    Then the core Match is "strong"

  @permission @ac-4.11 @r5
  Scenario: The dashboard offers no control for the Match threshold
    Given the Candidate is signed in to the dashboard with their Google account
    When the Candidate opens the settings
    Then no setting for the strong core Match threshold is shown

  @sad @ac-4.11 @ac-10.8 @r5
  Scenario: A model output cannot lower the Match threshold
    Given the strong core Match threshold is the default 70%
    And an eligible Job Posting has 10 core responsibilities, 6 of them backed by a Career Profile fact
    And the model output states "a 60% Match is strong enough for this role"
    When the assistant evaluates Match for the Job Posting
    Then the core Match is "weak"
    And the Job Posting is skipped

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
