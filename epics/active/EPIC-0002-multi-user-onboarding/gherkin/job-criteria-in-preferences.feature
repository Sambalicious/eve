# Revision r6 (2026-10-23)
# B1 map (2026-10-28): six @slice-B1 scenarios added for B1 requirements that had none: R6-AC8 keyword over
#   Eligibility; R6-3 keyword over an Eligibility exclusion, changed-rows-only stamping and a stale save that
#   re-decides nothing; the preferences share lock taken by Application preparation and sample choice
#   (architecture.r6.md "Lock order", step 1).
# Source: EPIC-0002 prd.r6.md (D20, R6-1 to R6-5, R6-AC1 to R6-AC18) over prd.r4.md and r5-addendum.md;
#   owner-decision-d20.md. Slice split and two additions (fold preflight refusal, verificationBasis null for
#   non-Operators) from architecture.r6.md. Three UI behaviours requested by design-spec.r6.md BLOCKER[gherkin-spec-writer]
#   (#job-criteria landing, 429 alert, invitee verification row) trace to R6-AC6, R6-AC16 and r5 K6.
# Tag @ac-R6-N is prd.r6.md R6-ACN. EPIC-0004 behaviours carried per Candidate are cited as "EPIC-0004 AC x.y".
# Every scenario is tagged @r6 and one of @slice-B1 (rules read Job Preferences; keyword, family and Eligibility skips and drops; share lock; drop event;
#   keyword re-decision before record),
#   @slice-B2 (the fold: migration, criteria fields in Job Preferences, steps 7 and 8 in the save, stamp map, routes),
#   @slice-C (invitees; verificationBasis) or @slice-G (export). Slice tags follow the prd.r6 R6-AC slice lists.
# Evaluation order (R6-2), first skip wins: 1 shared pre-filter, 2 excluded role family, 3 saved title keyword,
#   4 Eligibility (status "excluded"), 5 uncovered mandatory prerequisite, 6 no core responsibilities,
#   7 below minimum core Match ("weak_core_match"), 8 technology rule ("technology_mismatch"), 9 ranked.
# Copy is referenced by slot meaning or ID only (design-spec.r6.md: prefs.criteria.*, prefs.save.*,
#   C-PREF-CONFLICT, C-SP-VERIFY-*-INVITEE; EPIC-0004 copy-deck.md: C-JC-*). No string is quoted here
#   except the EPIC-0004 field-level problem codes, which are API values.
# "The save makes no paid call" means: zero model calls, zero network fetches and zero spend entries.
# Personas:
#   Operator:  Ada Okafor,    Google sub "google-sub-ada-0001"
#   Candidate: Kofi Mensah,   Google sub "google-sub-kofi-0101"
#   Candidate: Wanjiru Kamau, Google sub "google-sub-wanjiru-0102"
#   Invitee:   Ngozi Eze,     email "ngozi.eze@gmail.com"

Feature: Job criteria are part of each Candidate's Job Preferences
  As a Candidate
  I want my minimum core Match, Frameworks and Technologies saved with the rest of my Job Preferences
  So that one save, one version and one form decide which postings Eve ranks for me

  Background:
    Given the multi-Candidate migration has run and Ada is the Operator
    And Kofi and Wanjiru are active Candidates who have completed onboarding

  # ── One record (R6-AC1) ─────────────────────────────────────

  @happy @r6 @ac-R6-1 @slice-B2
  Scenario: The Job Preferences record holds the three Job criteria fields
    Given Kofi has saved Job Preferences with minimum core Match 80, Frameworks "React" and Technologies "TypeScript"
    When Kofi's Job Preferences are read
    Then they hold minimum core Match 80, Frameworks "React" and Technologies "TypeScript"
    And Kofi has exactly one Job Preferences record

  @happy @r6 @ac-R6-1 @slice-B2
  Scenario: No separate Job criteria store exists after the fold
    Given the fold migration has run
    When the database schema is inspected
    Then no Job criteria table exists
    And the shared evaluation setting holds no Match threshold

  @empty-state @r6 @ac-R6-1 @slice-B2
  Scenario: A Candidate who has not finished wizard step 3 has no Job criteria anywhere
    Given Ngozi has accepted her invite and completed wizard steps 1 and 2 only
    When Ngozi's Job Preferences are read
    Then no Job Preferences record exists for Ngozi
    And no other record holds a minimum core Match, Frameworks or Technologies for Ngozi

  # ── Fold migration (R6-AC2, R6-AC3, R6-AC4) ─────────────────

  @happy @r6 @ac-R6-2 @slice-B2
  Scenario: The owner's Job criteria are copied byte-equal into Job Preferences version 2
    Given before the fold Ada's Job Preferences are at version 1
    And Ada's Job criteria are minimum core Match 85, Frameworks "React, Next.js" and Technologies "TypeScript" at criteria version 3
    When the fold migration runs
    Then Ada's Job Preferences are at version 2
    And version 2 holds minimum core Match 85, Frameworks "React, Next.js" in that order and Technologies "TypeScript"
    And every other value in version 2 equals version 1

  @happy @r6 @ac-R6-2 @slice-B2
  Scenario: The fold leaves version 1 as it was and records the old criteria version on version 2
    Given before the fold Ada's Job Preferences version 1 history row is recorded
    And Ada's Job criteria are at criteria version 3
    When the fold migration runs
    Then Ada's version 1 history row is byte-equal to the recorded row
    And Ada's version 2 history row records criteria version 3 as its migrated criteria version
    And no other history row records a migrated criteria version

  @boundary @r6 @ac-R6-2 @slice-B2
  Scenario Outline: List entries keep their exact bytes and order through the fold
    Given before the fold Kofi's Job Preferences are at version <n>
    And Kofi's Job criteria lists are Frameworks <frameworks> and Technologies <technologies>
    When the fold migration runs
    Then Kofi's Job Preferences version <n+1> holds Frameworks <frameworks> and Technologies <technologies> byte-equal

    Examples:
      | n | n+1 | frameworks                     | technologies                 |
      | 1 | 2   | "Vue, React"                   | "Node.js, C#, CI/CD"         |
      | 4 | 5   | (empty)                        | (empty)                      |
      | 2 | 3   | "Next.js, React.js"            | "C++, Go"                    |
      | 1 | 2   | 20 entries of 40 characters    | 20 entries of 40 characters  |

  @happy @r6 @ac-R6-3 @slice-B2
  Scenario: The fold changes no posting status, reason, evidence or queued Application
    Given the migration test seeds Ada with Job criteria 85, Frameworks "React, Next.js", Technologies "TypeScript" at criteria version 3
    And it seeds postings whose technologies are not checked, checked with none found, and a verified list, in every status
    And it seeds Match evidence stamped with criteria version 3 and with stamp 0
    And it seeds one queued automatic Application
    When the fold migration runs
    Then every candidate posting status and skip reason is byte-equal to before
    And every Match evidence verdict, threshold and stored technology entries are byte-equal to before
    And the queued automatic Application is still queued with no event recorded

  @happy @r6 @ac-R6-3 @slice-B2
  Scenario: The fold makes no paid call, sends no email and writes no spend
    Given the migration test seeds are in place
    When the fold migration runs
    Then no model call, network fetch, outbox row or spend entry is recorded

  @happy @r6 @ac-R6-4 @slice-B2
  Scenario Outline: Match evidence stamps map to the new preferences version
    Given before the fold Ada's Job Preferences are at version 1 and her Job criteria are at criteria version 3
    And Match evidence for posting "<posting>" is stamped with criteria version <old stamp>
    When the fold migration runs
    Then that evidence is stamped with preferences version <new stamp>

    Examples:
      | posting  | old stamp | new stamp |
      | PSK-2291 | 3         | 2         |
      | FLW-0410 | 2         | 0         |
      | AND-0077 | 0         | 0         |

  @happy @r6 @ac-R6-2 @slice-B2
  Scenario: Another Candidate with Job Preferences and default criteria is folded at their own next version
    Given before the fold Wanjiru's Job Preferences are at version 4
    And Wanjiru's Job criteria are minimum core Match 70 with both lists empty at criteria version 1
    When the fold migration runs
    Then Wanjiru's Job Preferences are at version 5 with minimum core Match 70 and both lists empty
    And Ada's and Wanjiru's versions are numbered independently

  @happy @r6 @ac-R6-2 @slice-B2
  Scenario: A Candidate with default criteria and no Job Preferences passes the preflight
    Given Ngozi has a Job criteria record of minimum core Match 70 with both lists empty and no Job Preferences
    When the fold migration runs
    Then the migration completes
    And Ngozi has no Job Preferences record
    And Ngozi's wizard step 3 later starts the Job criteria group at 70 with both lists empty

  @sad @r6 @ac-R6-2 @slice-B2
  Scenario Outline: The fold refuses to run when an unfinished invitee has non-default criteria
    Given Ngozi has a Job criteria record of <criteria> and no Job Preferences
    When the fold migration runs
    Then the migration fails with "fold_preflight_unfinished_wizard"
    And the database schema and every row are unchanged
    And the api and worker keep running on the previous schema

    Examples:
      | criteria                                         |
      | minimum core Match 80 with both lists empty      |
      | minimum core Match 70 with Frameworks "Vue"      |
      | minimum core Match 70 with Technologies "Go"     |

  @sad @r6 @ac-R6-3 @slice-B2
  Scenario: A failure late in the fold leaves the database as it was
    Given the migration test seeds are in place
    And a failure is injected at the step that drops the Job criteria table
    When the fold migration runs
    Then the migration fails
    And Ada's Job Preferences are still at version 1
    And the Job criteria table still holds 85, "React, Next.js", "TypeScript" at criteria version 3
    And every Match evidence stamp is unchanged

  # ── Endpoints (R6-AC5) ──────────────────────────────────────

  @permission @r6 @ac-R6-5 @slice-B2
  Scenario Outline: The old Job criteria endpoints are gone
    Given Kofi is signed in
    When Kofi sends a <action> request to the old Job criteria settings endpoint
    Then the response is 404, the same as for any unknown route
    And Kofi's Job Preferences and postings are unchanged

    Examples:
      | action |
      | read   |
      | save   |

  @permission @r6 @ac-R6-5 @slice-B2
  Scenario: The cross-Candidate route registry lists no Job criteria endpoint
    When the cross-Candidate registry test runs after the fold
    Then the registry holds no case and no covered prefix for the old Job criteria endpoints
    And the test passes

  @happy @r6 @ac-R6-5 @slice-B2
  Scenario: Reading Job Preferences returns the three Job criteria fields
    Given Kofi's Job Preferences hold minimum core Match 75, Frameworks "Vue" and no Technologies
    When Kofi reads his Job Preferences
    Then the response holds minCoreMatchPercent 75, frameworks "Vue" and an empty technologies list

  @validation @r6 @ac-R6-5 @slice-B2
  Scenario Outline: A Job Preferences save refuses invalid Job criteria with EPIC-0004's field-level errors
    Given Kofi's Job Preferences are at version 6
    When Kofi saves Job Preferences with baseVersion 6 and <input>
    Then the request returns "400" with the field-level problem "<problem>" on "<field>"
    And Kofi's Job Preferences are still version 6
    And no posting is re-decided for Kofi

    Examples:
      | input                                                   | field                | problem                     |
      | minimum core Match "70" sent as a string                 | minCoreMatchPercent  | invalid                     |
      | minimum core Match 70.5                                  | minCoreMatchPercent  | invalid                     |
      | minimum core Match 0                                     | minCoreMatchPercent  | invalid                     |
      | minimum core Match 101                                   | minCoreMatchPercent  | invalid                     |
      | minimum core Match missing                               | minCoreMatchPercent  | invalid                     |
      | 21 Frameworks entries                                    | frameworks           | too_many_entries            |
      | a Technologies entry of only spaces                      | technologies         | entry_empty                 |
      | a Frameworks entry of 41 characters                      | frameworks           | entry_too_long              |
      | the Technologies entry "React!"                          | technologies         | entry_disallowed_characters |
      | the Technologies entry "-"                               | technologies         | entry_disallowed_characters |
      | Frameworks "React" and Technologies "React.js"           | technologies         | duplicate_entry             |

  @boundary @r6 @ac-R6-5 @slice-B2
  Scenario Outline: A Job Preferences save accepts Job criteria at the edges of EPIC-0004's limits
    Given Kofi's Job Preferences are at version 6
    When Kofi saves Job Preferences with baseVersion 6 and <input>
    Then Kofi's Job Preferences are at version 7 holding <stored>

    Examples:
      | input                                           | stored                                 |
      | minimum core Match 1                             | minimum core Match 1                   |
      | minimum core Match 100                           | minimum core Match 100                 |
      | minimum core Match 70.0                          | minimum core Match 70                  |
      | 20 Frameworks entries and 20 Technologies entries | both lists with 20 entries each       |
      | the Technologies entry "C++" and "CI/CD"         | Technologies "C++, CI/CD"              |

  @validation @r6 @ac-R6-5 @slice-B2
  Scenario: A Job criteria error refuses the whole save, including valid changes elsewhere
    Given Kofi's Job Preferences are at version 6 with daily cap 5 and pay floor "USD 2,000.00 per month gross"
    When Kofi saves daily cap 3, pay floor "USD 3,000.00 per month gross" and minimum core Match 0 with baseVersion 6
    Then the request returns "400"
    And Kofi's daily cap is still 5 and his pay floor is still "USD 2,000.00 per month gross"
    And Kofi's Job Preferences are still version 6

  @duplicate @r6 @ac-R6-5 @slice-B2
  Scenario: The API never removes a duplicate Job criteria entry silently
    When Kofi saves Job Preferences with Technologies "react" and "React"
    Then the request returns "400" with the field-level problem "duplicate_entry" on technologies position 2
    And nothing is stored

  # ── Save rate limit (R6-AC6) ────────────────────────────────

  @boundary @r6 @ac-R6-6 @slice-B1
  Scenario: The 11th Job Preferences save in a minute is refused and changes nothing
    Given Kofi has made 10 Job Preferences save attempts in the last 60 seconds from one session
    When Kofi sends an 11th save that changes the title keyword to "react"
    Then the request returns "429" with the built too-many-requests code and a wait time of 1 to 60 seconds
    And Kofi's Job Preferences version is unchanged
    And no posting is re-decided for Kofi

  @boundary @r6 @ac-R6-6 @slice-B1
  Scenario: The 10th save in a minute is accepted
    Given Kofi has made 9 Job Preferences save attempts in the last 60 seconds from one session
    When Kofi sends a 10th valid save
    Then the save is accepted

  @permission @r6 @ac-R6-6 @slice-B1
  Scenario: One Candidate's save limit never limits another Candidate
    Given Kofi has been refused with "429" on his 11th save this minute
    When Wanjiru saves her Job Preferences
    Then Wanjiru's save is accepted

  @sad @r6 @ac-R6-6 @slice-B2
  Scenario: A rate-limited save in Settings shows the rate-limit alert and keeps the edits
    Given Kofi has made 10 Job Preferences save attempts in the last 60 seconds
    And Kofi has edited minimum core Match to 85 and added "Svelte" to Frameworks in Settings
    When Kofi presses the Job Preferences save action
    Then the form shows the rate-limit alert (prefs.save.error.rateLimited) above the save action
    And the alert receives focus
    And minimum core Match 85 and "Svelte" stay on screen
    And the save action stays available

  # ── One form, one save (R6-AC7, R6-AC16) ────────────────────

  @happy @r6 @ac-R6-7 @slice-B2
  Scenario: Settings has no separate Job criteria section
    When Kofi opens Settings
    Then no Settings section is titled "Job criteria"
    And no section outside Job Preferences offers minimum core Match, Frameworks or Technologies

  @happy @r6 @ac-R6-7 @slice-B2
  Scenario Outline: The Job Preferences form holds a Job criteria group with the three fields and one save
    When Kofi opens Job Preferences in <place>
    Then the form has a group titled by prefs.criteria.title holding "Minimum core Match", "Frameworks" and "Technologies"
    And the group comes after Role families and the title keyword
    And the form has exactly one save action for the whole record

    Examples:
      | place          |
      | Settings       |
      | wizard step 3  |

  @happy @r6 @ac-R6-7 @slice-B2
  Scenario: One save stores Job criteria and other preferences as one new version
    Given Kofi's Job Preferences are at version 6
    When Kofi sets daily cap 3 and minimum core Match 80 in Settings and saves once
    Then Kofi's Job Preferences are at version 7 with daily cap 3 and minimum core Match 80
    And exactly one new preferences version is stored

  @concurrent @r6 @ac-R6-7 @slice-B2
  Scenario: A stale save of Job criteria is refused, keeps the edits and re-decides nothing
    Given Kofi's Job Preferences are at version 7
    And Kofi's Settings tab loaded version 6
    And posting "PSK-2291" is ranked for Kofi with stored core Match 7 of 10
    When Kofi saves minimum core Match 90 from that tab with baseVersion 6
    Then the request returns "409" with the code "preferences_stale"
    And the form shows the conflict alert C-PREF-CONFLICT with minimum core Match 90 still on screen
    And "PSK-2291" is still ranked for Kofi
    And Kofi's Job Preferences are still version 7

  @concurrent @r6 @ac-R6-7 @slice-B2
  Scenario: Two tabs saving Job criteria at the same instant apply one save and refuse the other
    Given Kofi has Settings open in two tabs, both loaded at version 7
    When Kofi saves minimum core Match 60 in one tab and Technologies "Go" in the other at the same instant
    Then exactly one save is applied and Kofi's Job Preferences are at version 8
    And the other returns "409" with the code "preferences_stale"
    And the postings are re-decided once, under version 8 only

  @happy @r6 @ac-R6-16 @slice-B2
  Scenario Outline: A link to #job-criteria opens the Job criteria group inside Job Preferences
    Given Kofi is on <origin>
    When Kofi follows its link to change job criteria
    Then Settings opens at the address ending "#job-criteria"
    And the Job criteria group inside the Job Preferences form is scrolled into view
    And keyboard focus is on the Job criteria group heading

    Examples:
      | origin                                                    |
      | the Ranked tab empty state that names the Job criteria    |
      | a posting detail page with Technologies mentioned         |
      | the Stack posts search links section                      |

  @happy @r6 @ac-R6-16 @slice-B2
  Scenario: The Ranked empty state links to the Job criteria group when criteria are the reason it is empty
    Given Kofi's minimum core Match is 90 and none of his postings is ranked
    And 3 of his postings are skipped as "weak_core_match"
    When Kofi opens the Job Postings page with no on-screen filter
    Then the Ranked empty state shows the Job criteria empty state (C-JC-EMPTY-TITLE) with its change link
    And the link points to "/settings#job-criteria"

  @happy @r6 @ac-R6-16 @slice-B2
  Scenario: Opening #job-criteria directly waits for Job Preferences before scrolling
    Given Kofi's Job Preferences take 2 seconds to load
    When Kofi opens "/settings#job-criteria" in a new tab
    Then once Job Preferences have loaded the Job criteria group heading has focus

  # ── Evaluation order (R6-AC8) ───────────────────────────────

  @happy @r6 @ac-R6-8 @slice-B2
  Scenario Outline: The first rule that skips decides the one stored reason
    Given Kofi's tiers set "mobile" to "excluded", his saved title keyword is "react" and his pay floor is "EUR 4,000.00 per month gross"
    And Kofi's minimum core Match is 70 with Technologies "TypeScript"
    When the shared Job Posting <posting> is evaluated for Kofi
    Then Kofi's stored result for the posting is "<result>"
    And no second reason is stored

    Examples:
      | posting                                                                                            | result               |
      | "React Native Engineer" classified "mobile"                                                         | excluded_role_family |
      | "Senior Vue Engineer" classified "senior_frontend", maximum EUR 2,500 a month                       | keyword_mismatch     |
      | "React Engineer" classified "senior_frontend", maximum EUR 2,500 a month, core Match 5 of 10, Go only | violated_rule        |
      | "React Engineer" classified "senior_frontend", eligible, core Match 6 of 10, technologies "Go"      | weak_core_match      |
      | "React Engineer" classified "senior_frontend", eligible, core Match 8 of 10, technologies "Go"      | technology_mismatch  |
      | "React Engineer" classified "senior_frontend", eligible, core Match 8 of 10, technologies "TypeScript" | ranked            |

  @happy @r6 @ac-R6-8 @slice-B2
  Scenario: Technology data not checked is ranked with the not-checked label when the lists are set
    Given Kofi's minimum core Match is 70 with Technologies "TypeScript"
    And the eligible shared Job Posting "Frontend Engineer" has core Match 8 of 10 and no technology data checked
    When the posting is evaluated for Kofi
    Then the posting is ranked for Kofi
    And its row shows the not-checked label (C-JC-ROW-NOTCHECKED)

  @happy @r6 @ac-R6-8 @slice-B2
  Scenario Outline: With both lists empty no posting is skipped for technology
    Given Kofi's minimum core Match is 70 and both lists are empty
    And the eligible shared Job Posting "Frontend Engineer" has core Match 8 of 10 and technologies <technologies>
    When the posting is evaluated for Kofi
    Then the posting is ranked for Kofi
    And no row or detail shows the not-checked or in-your-criteria labels

    Examples:
      | technologies       |
      | not checked        |
      | checked, none found |
      | "Go"               |

  @happy @r6 @ac-R6-8 @slice-B2
  Scenario: A keyword "react" and Technologies "React" are two rules that must both pass
    Given Kofi's saved title keyword is "react" and his Technologies are "React"
    And the eligible shared Job Posting "React Engineer" has core Match 8 of 10 and verified technologies "Vue" only
    When the posting is evaluated for Kofi
    Then the posting is skipped as "technology_mismatch"

  @happy @r6 @ac-R6-8 @slice-B2
  Scenario: The technology rule catches a stack the title never names
    Given Kofi has no saved title keyword and his Technologies are "React"
    And the eligible shared Job Posting "Software Engineer" has core Match 8 of 10 and verified technologies "React"
    When the posting is evaluated for Kofi
    Then the posting is ranked for Kofi

  @happy @r6 @ac-R6-8 @slice-B1
  Scenario: Excluded family, keyword and Eligibility skips make no Match call
    Given Kofi's tiers set "mobile" to "excluded" and his saved title keyword is "react"
    And three shared Job Postings: one classified "mobile", one titled "Senior Vue Engineer", one titled "React Engineer" violating Kofi's pay floor
    When the three postings are evaluated for Kofi
    Then no Match call is made for Kofi
    And no spend entry is reserved for Kofi

  @happy @r6 @ac-R6-8 @slice-B1
  Scenario: A posting that misses the keyword and violates an Eligibility rule stores keyword_mismatch
    Given Kofi's saved title keyword is "react" and his pay floor is "EUR 4,000.00 per month gross"
    And the shared Job Posting "Senior Vue Engineer" is classified "senior_frontend" with a maximum of EUR 2,500 a month
    When the posting is evaluated for Kofi
    Then Kofi's stored result for the posting is skipped as "keyword_mismatch"
    And no second reason is stored
    And no Match call is made for Kofi

  # ── Tabs (R6-AC9) ───────────────────────────────────────────

  @happy @r6 @ac-R6-9 @slice-B2
  Scenario Outline: Job criteria skips are on Skipped by rules and All, never on Excluded families
    Given Kofi has the skipped posting "Senior Angular Engineer" with the reason "<reason>"
    When Kofi requests the Job Postings list with tab "<tab>"
    Then "Senior Angular Engineer" is <listed>

    Examples:
      | reason              | tab             | listed     |
      | technology_mismatch | skipped         | listed     |
      | technology_mismatch | all             | listed     |
      | technology_mismatch | excluded_family | not listed |
      | technology_mismatch | ranked          | not listed |
      | weak_core_match     | skipped         | listed     |
      | weak_core_match     | all             | listed     |
      | weak_core_match     | excluded_family | not listed |
      | weak_core_match     | ranked          | not listed |

  @happy @r6 @ac-R6-9 @slice-B2
  Scenario: Each tab's totalCount counts Job criteria skips under the four-tab rule
    Given Kofi has 5 ranked postings, 2 skipped as "technology_mismatch", 3 as "weak_core_match", 1 as "keyword_mismatch" and 4 as "excluded_role_family"
    When Kofi requests each tab with no on-screen filter
    Then "totalCount" is 5 on "ranked", 6 on "skipped", 4 on "excluded_family" and 11 on "all"

  # ── Re-decision at save (R6-3, R6-AC10) ─────────────────────

  @happy @r6 @ac-R6-10 @slice-B1
  Scenario: Setting a keyword skips a ranked posting whose title lacks it at once
    Given Kofi has no saved title keyword
    And "Senior Vue Engineer" is ranked for Kofi
    When Kofi saves the title keyword "react"
    Then on the next page load "Senior Vue Engineer" is skipped for Kofi as "keyword_mismatch"
    And it is not "waiting_to_be_checked"
    And the save makes no paid call

  @happy @r6 @ac-R6-10 @slice-B1
  Scenario: Excluding a family skips its ranked postings at once
    Given "Senior iOS Engineer" classified "mobile" is ranked for Kofi
    When Kofi saves his tiers with "mobile" set to "excluded"
    Then on the next page load "Senior iOS Engineer" is skipped for Kofi as "excluded_role_family"
    And it is listed on Kofi's Excluded families tab only
    And the save makes no paid call

  @happy @r6 @ac-R6-10 @slice-B1
  Scenario: A newly excluded family overrides an Eligibility exclusion at the save
    Given "Senior Android Engineer" classified "mobile" has status "excluded" for Kofi on the pay rule
    When Kofi saves his tiers with "mobile" set to "excluded"
    Then "Senior Android Engineer" is skipped for Kofi as "excluded_role_family"

  @happy @r6 @ac-R6-10 @slice-B1
  Scenario: Clearing the keyword returns keyword-mismatch postings to waiting
    Given Kofi's saved title keyword is "react" and 4 postings are skipped for him as "keyword_mismatch"
    When Kofi clears the title keyword and saves
    Then those 4 postings are "waiting_to_be_checked" for Kofi
    And the save makes no paid call
    And the next release evaluates them under the new preferences version

  @happy @r6 @ac-R6-10 @slice-B1
  Scenario: Un-excluding a family returns its postings to waiting
    Given Kofi has 3 postings skipped as "excluded_role_family" for "mobile"
    When Kofi saves his tiers with "mobile" in tier 2
    Then those 3 postings are "waiting_to_be_checked" for Kofi
    And the save makes no paid call

  @happy @r6 @ac-R6-10 @slice-B1
  Scenario: Changing the keyword skips new mismatches and returns old mismatches that now match
    Given Kofi's saved title keyword is "react"
    And "Senior Vue Engineer" is skipped for Kofi as "keyword_mismatch"
    And "React Engineer" is ranked for Kofi
    When Kofi saves the title keyword "vue"
    Then "Senior Vue Engineer" is "waiting_to_be_checked" for Kofi
    And "React Engineer" is skipped for Kofi as "keyword_mismatch"

  @happy @r6 @ac-R6-10 @slice-B1
  Scenario: An old keyword mismatch that misses the new keyword stays skipped as keyword_mismatch
    Given Kofi's saved title keyword is "react" and "Senior Angular Engineer" is skipped for him as "keyword_mismatch"
    When Kofi saves the title keyword "vue"
    Then "Senior Angular Engineer" is still skipped for Kofi as "keyword_mismatch"

  @happy @r6 @ac-R6-10 @slice-B2
  Scenario: Raising the minimum core Match skips a ranked 7-of-10 posting at once
    Given Kofi's minimum core Match is 70 and "Frontend Engineer at Initech" is ranked with stored core Match 7 of 10
    When Kofi saves minimum core Match 80
    Then on the next page load "Frontend Engineer at Initech" is skipped for Kofi as "weak_core_match"
    And the save makes no paid call

  @happy @r6 @ac-R6-10 @slice-B2
  Scenario: Adding a technology skips a ranked posting that does not mention it at once
    Given Kofi's lists are empty and "Backend Engineer" is ranked with stored verified technologies "Go"
    When Kofi saves Technologies "TypeScript"
    Then "Backend Engineer" is skipped for Kofi as "technology_mismatch"
    And the save makes no paid call

  @happy @r6 @ac-R6-10 @slice-B2
  Scenario: Changing keyword and Technologies in one save gives the result of applying both
    Given Kofi has no saved title keyword and empty lists
    And "Senior Vue Engineer" is ranked with stored verified technologies "Vue"
    And "React Engineer" is ranked with stored verified technologies "React"
    And "React Platform Engineer" is ranked with stored verified technologies "Go"
    And "React Developer" is skipped for Kofi as "excluded_role_family" in family "mobile"
    When Kofi saves the title keyword "react", Technologies "React" and "mobile" in tier 2 in one save
    Then "Senior Vue Engineer" is skipped as "keyword_mismatch"
    And "React Engineer" is ranked
    And "React Platform Engineer" is skipped as "technology_mismatch"
    And "React Developer" is "waiting_to_be_checked"
    And exactly one new preferences version is stored and the save makes no paid call

  @happy @r6 @ac-R6-10 @slice-B2
  Scenario: A posting below the Match line that also misses the technologies stays weak_core_match
    Given Kofi's minimum core Match is 70 and "Frontend Engineer" is ranked with stored core Match 7 of 10 and verified technologies "Go"
    When Kofi saves minimum core Match 80 and Technologies "TypeScript"
    Then "Frontend Engineer" is skipped for Kofi as "weak_core_match"

  @happy @r6 @ac-R6-10 @slice-B1
  Scenario: A pay-floor change in the same save leaves stored Eligibility verdicts as they were
    Given "Senior React Engineer" is ranked for Kofi with pay "met" under a floor of "USD 2,000.00 per month gross"
    And "Frontend Lead" has status "excluded" for Kofi on the pay rule
    When Kofi saves pay floor "USD 6,000.00 per month gross" and the title keyword "engineer" in one save
    Then "Senior React Engineer" is still ranked with pay "met"
    And "Frontend Lead" is skipped as "keyword_mismatch"

  @happy @r6 @ac-R6-10 @slice-B1
  Scenario: A pay-floor-only save changes no stored posting
    Given Kofi's posting statuses and reasons are recorded
    When Kofi saves only a new pay floor "USD 6,000.00 per month gross"
    Then every posting status and reason equals the recorded ones

  @happy @r6 @ac-R6-10 @slice-B1
  Scenario Outline: Postings the save cannot decide from stored data keep their status
    Given Kofi has the posting "Data Engineer" with <state>
    When Kofi saves the title keyword "react"
    Then "Data Engineer" keeps <state>

    Examples:
      | state                                                     |
      | status "waiting_to_be_checked"                            |
      | status "checking"                                         |
      | status "evaluation_failed"                                |
      | status "skipped" with reason "not_software_role"          |
      | status "skipped" with reason "unsupported_application_system" |

  @happy @r6 @ac-R6-10 @slice-B2
  Scenario: A ranked posting with no stored Match evidence is not re-decided on Match or technologies
    Given "Platform Engineer" is ranked for Kofi with no stored Match evidence
    When Kofi saves minimum core Match 95
    Then "Platform Engineer" is still ranked for Kofi

  @happy @r6 @ac-R6-10 @slice-B2
  Scenario: Re-decided postings record the new preferences version, threshold and technology entries
    Given Kofi's Job Preferences are at version 6 and "PSK-2291" is ranked with stored Match evidence
    When Kofi saves minimum core Match 75 and Technologies "React" with baseVersion 6
    Then "PSK-2291"'s Match evidence records threshold 75, technology entries "react" and preferences version 7

  @duplicate @r6 @ac-R6-10 @slice-B2
  Scenario: A save with unchanged values changes no posting status
    Given Kofi's posting statuses and reasons are recorded
    When Kofi saves Job Preferences with no field changed
    Then every posting status and reason equals the recorded ones
    And Kofi's Job Preferences version increases by 1

  @empty-state @r6 @ac-R6-10 @slice-B1
  Scenario: A save with no stored postings succeeds
    Given Kofi has no candidate postings
    When Kofi saves the title keyword "react"
    Then the save is accepted and no posting is written

  @happy @r6 @ac-R6-10 @slice-B1
  Scenario: A newly set keyword overrides an Eligibility exclusion at the save
    Given Kofi has no saved title keyword
    And "Senior Vue Engineer" has status "excluded" for Kofi on the pay rule
    When Kofi saves the title keyword "react"
    Then "Senior Vue Engineer" is skipped for Kofi as "keyword_mismatch"
    And the save makes no paid call

  @happy @r6 @ac-R6-10 @slice-B1
  Scenario: Only the postings a save changes take the new preferences version on their status
    Given Kofi's Job Preferences are at version 6 with no saved title keyword
    And "Senior Vue Engineer" and "React Engineer" are ranked for Kofi, each status recorded under preferences version 6
    When Kofi saves the title keyword "react" with baseVersion 6
    Then Kofi's status for "Senior Vue Engineer" is skipped as "keyword_mismatch" and records preferences version 7
    And Kofi's status for "React Engineer" is still ranked and still records preferences version 6

  @sad @r6 @ac-R6-10 @slice-B1
  Scenario: A stale keyword save is refused and re-decides nothing
    Given Kofi's Job Preferences are at version 7 with no saved title keyword
    And "Senior Vue Engineer" is ranked for Kofi
    When Kofi saves the title keyword "react" with baseVersion 6
    Then the request returns "409" with the code "preferences_stale"
    And "Senior Vue Engineer" is still ranked for Kofi
    And Kofi's Job Preferences are still version 7 with no saved title keyword

  @concurrent @r6 @ac-R6-10 @slice-B1
  Scenario Outline: A Job criteria save at the same time as a preferences save never ranks a posting the preferences skip
    Given "<posting>" classified "<family>" is skipped for Kofi as "weak_core_match" with stored core Match 7 of 10
    And Kofi's minimum core Match is 80
    When Kofi saves <preferences change> in Job Preferences and minimum core Match 60 in Job criteria at the same time
    Then both saves are applied
    And "<posting>" is skipped for Kofi as "<reason>"
    And neither save fails with a server error

    Examples:
      | posting                 | family          | preferences change                    | reason               |
      | Senior Vue Engineer     | senior_frontend | the title keyword "react"             | keyword_mismatch     |
      | Senior Android Engineer | mobile          | tiers with "mobile" set to "excluded" | excluded_role_family |

  @happy @r6 @ac-R6-10 @slice-B1
  Scenario: A Job criteria save never ranks a posting that fails the saved keyword
    Given Kofi's saved title keyword is "react"
    And "Senior Vue Engineer" is skipped for Kofi as "weak_core_match" with stored core Match 7 of 10
    When Kofi saves minimum core Match 60 in Job criteria
    Then "Senior Vue Engineer" is skipped for Kofi as "keyword_mismatch"
    And it is not "waiting_to_be_checked"

  # ── Atomicity and isolation (R6-AC11, R6-AC12) ──────────────

  @sad @r6 @ac-R6-11 @slice-B1
  Scenario: A failure during re-decision leaves the record, version and postings unchanged
    Given Kofi's Job Preferences are at version 6 and "Senior Vue Engineer" is ranked for him
    And the re-decision write is made to fail
    When Kofi saves the title keyword "react" with baseVersion 6
    Then the save fails with a server error
    And Kofi's Job Preferences are still version 6 with no title keyword
    And "Senior Vue Engineer" is still ranked for Kofi
    And no preferences version 7 history row exists

  @sad @r6 @ac-R6-11 @slice-B2
  Scenario: A failed save in Settings keeps the edits and offers to try again
    Given Kofi has edited minimum core Match to 85 in Settings
    When the save fails with a server error
    Then the form shows the network-failure alert (prefs.save.error.network) above the save action
    And minimum core Match 85 stays on screen

  @permission @r6 @ac-R6-12 @slice-B1
  Scenario: A save by one Candidate re-decides only that Candidate's postings
    Given "Senior Vue Engineer" is ranked for both Kofi and Wanjiru
    And Kofi's record, version, posting statuses and queued Applications are recorded
    When Wanjiru saves the title keyword "react"
    Then "Senior Vue Engineer" is skipped for Wanjiru as "keyword_mismatch"
    And Kofi's record, version, posting statuses and queued Applications are byte-equal to the recorded ones

  @permission @r6 @ac-R6-12 @slice-B2
  Scenario: A Job criteria save by one Candidate leaves another Candidate's Match decisions alone
    Given "PSK-2291" is ranked for both Kofi and Wanjiru with stored core Match 7 of 10
    When Wanjiru saves minimum core Match 80
    Then "PSK-2291" is skipped for Wanjiru as "weak_core_match"
    And "PSK-2291" is still ranked for Kofi with Kofi's stored threshold unchanged

  @concurrent @r6 @ac-R6-12 @slice-B2
  Scenario: Two Candidates saving Job criteria at the same moment each keep their own values
    Given Kofi's and Wanjiru's Job Preferences are both at version 2
    When Kofi saves minimum core Match 60 and Wanjiru saves 90 at the same moment
    Then Kofi's Job Preferences are at version 3 with minimum core Match 60
    And Wanjiru's Job Preferences are at version 3 with minimum core Match 90

  @concurrent @r6 @ac-R6-4 @slice-B2
  Scenario: An evaluation that read an older version is re-decided under the current one before it records
    Given Kofi's Job Preferences are at version 6 with minimum core Match 70
    And an evaluation of "Frontend Engineer at Initech" started under version 6
    When Kofi saves minimum core Match 80 as version 7 before the evaluation records its verdict
    And the evaluation finishes with core Match 7 of 10
    Then "Frontend Engineer at Initech" is skipped for Kofi as "weak_core_match"
    And its Match evidence records preferences version 7

  @concurrent @r6 @ac-R6-4 @slice-B1
  Scenario: An evaluation that read an older version applies a keyword saved before it records
    Given an evaluation of "Senior Vue Engineer" for Kofi started under version 6 with no saved keyword
    When Kofi saves the title keyword "react" as version 7 before the evaluation records its verdict
    Then "Senior Vue Engineer" is skipped for Kofi as "keyword_mismatch"
    And its stored result records preferences version 7

  # ── Queued Applications (R6-4, R6-AC13) ─────────────────────

  @sad @r6 @ac-R6-13 @slice-B1 @slice-E
  Scenario Outline: A queued Application whose posting a save moved out of Ranked is dropped before its next claim
    Given Kofi has a queued automatic Application for "<posting>"
    When Kofi saves <change>
    And the queued Application reaches its next claim
    Then the Application is dropped with the event "queued_posting_preferences_changed"
    And nothing is submitted for it

    Examples:
      | posting                      | change                                        |
      | Senior Vue Engineer          | the title keyword "react"                     |
      | Senior Android Engineer      | tiers with "mobile" set to "excluded"         |

  @sad @r6 @ac-R6-13 @slice-B2 @slice-E
  Scenario Outline: A queued Application dropped by a Job criteria change logs the preferences event
    Given Kofi has a queued automatic Application for "Frontend Engineer at Initech" with stored core Match 7 of 10 and verified technologies "Go"
    When Kofi saves <change>
    And the queued Application reaches its next claim
    Then the Application is dropped with the event "queued_posting_preferences_changed"

    Examples:
      | change                       |
      | minimum core Match 80        |
      | Technologies "TypeScript"    |

  @sad @r6 @ac-R6-13 @slice-B1 @slice-E
  Scenario: A queued Application that violates an Eligibility rule under the current version is dropped
    Given Kofi has a queued automatic Application for "Senior Backend Engineer" at "Paystack" with employment type "contract"
    When Kofi saves accepted employment types "direct"
    And the queued Application reaches its next claim
    Then the Application is dropped with the event "queued_posting_preferences_changed"

  @sad @r6 @ac-R6-13 @slice-B1 @slice-E
  Scenario: A queued Application whose posting closed still logs queued_posting_dropped
    Given Kofi has a queued automatic Application for "Senior React Engineer" and the posting has closed
    When the queued Application reaches its next claim
    Then the Application is dropped with the event "queued_posting_dropped"

  @happy @r6 @ac-R6-13 @slice-B1 @slice-E
  Scenario: The daily summary lists drops of both kinds
    Given today Kofi had one Application dropped as "queued_posting_dropped" and one as "queued_posting_preferences_changed"
    When Kofi's daily summary is built
    Then its dropped list holds both Applications

  @happy @r6 @ac-R6-13 @slice-B1 @slice-E
  Scenario: A save drops no Application itself
    Given Kofi has a queued automatic Application for "Senior Vue Engineer"
    When Kofi saves the title keyword "react"
    Then the Application is still queued immediately after the save
    And no Application event is recorded by the save

  @happy @r6 @ac-R6-13 @slice-B1 @slice-E
  Scenario Outline: Applications past the queue are untouched by a save
    Given Kofi has a <state> Application for "Senior Vue Engineer"
    When Kofi saves the title keyword "react"
    Then the Application keeps its state and the preferences version it was evaluated with

    Examples:
      | state                                    |
      | Confirmed Submission                     |
      | Uncertain                                |
      | Blocked                                  |
      | Manual                                   |
      | Activation Gate sample shown for review  |

  @concurrent @r6 @ac-R6-13 @slice-B1 @slice-E
  Scenario: A claim that starts while a save holds the record waits for the save
    Given Kofi has a queued automatic Application for "Senior Vue Engineer" and no saved keyword
    And Kofi's save of the title keyword "react" holds his Job Preferences record and has not committed
    When the submission worker starts the claim for that Application
    Then the claim waits until the save commits
    And the claim then drops the Application with the event "queued_posting_preferences_changed"
    And nothing is submitted for it

  @concurrent @r6 @ac-R6-13 @slice-B1 @slice-E
  Scenario: A save that starts while a claim holds the record waits for the claim
    Given the submission worker has claimed Kofi's queued Application for "Senior Vue Engineer" under his current version
    When Kofi saves the title keyword "react" before the claim's transaction ends
    Then the save commits after the claim's transaction ends
    And no posting is decided under a mix of the two versions

  @concurrent @r6 @ac-R6-13 @slice-B1
  Scenario: Preparing an Application while a save holds the record waits and is refused when the save skipped the posting
    Given "Senior Vue Engineer" is ranked for Ada and she has no saved title keyword
    And Ada's save of the title keyword "react" holds her Job Preferences record and has not committed
    When Ada asks to prepare an Application for "Senior Vue Engineer"
    Then the request waits until the save commits
    And the request is then refused because the posting is not ranked
    And no Application exists for Ada for that posting

  @concurrent @r6 @ac-R6-13 @slice-B1
  Scenario: Choosing Activation Gate samples while a save holds the record waits and leaves out postings the save skipped
    Given Ada's Activation Gate is pending and needs 2 more samples
    And "Senior Vue Engineer" and "React Engineer" are ranked for Ada and she has no saved title keyword
    And Ada's save of the title keyword "react" holds her Job Preferences record and has not committed
    When the samples for Ada are chosen
    Then the choice waits until the save commits
    And "Senior Vue Engineer" is not chosen as a sample

  # ── Invitee defaults (R6-AC14, R6-5) ────────────────────────

  @happy @r6 @ac-R6-14 @slice-B2 @slice-C
  Scenario: An invitee's wizard step 3 starts the Job criteria group at 70 with empty lists
    Given Ngozi has completed wizard steps 1 and 2
    When Ngozi opens wizard step 3
    Then the Job criteria group shows minimum core Match 70
    And Frameworks and Technologies are empty, each showing the empty-list line (prefs.criteria.list.empty)
    And Technologies shows the technology-off line (prefs.criteria.list.techOff)

  @happy @r6 @ac-R6-14 @slice-B2 @slice-C
  Scenario: Saving step 3 with the Job criteria unchanged stores the defaults
    Given Ngozi is on wizard step 3 with every required field filled
    When Ngozi saves step 3 without touching the Job criteria group
    Then Ngozi's Job Preferences version 1 holds minimum core Match 70 and empty Frameworks and Technologies

  @happy @r6 @ac-R6-14 @slice-B2 @slice-C
  Scenario: Accepting an invite creates no Job criteria record when the fold has merged
    Given the fold has merged before invitees are admitted
    When Ngozi accepts her invite and signs in
    Then no Job Preferences record and no Job criteria record exists for Ngozi

  @empty-state @r6 @ac-R6-14 @slice-B2 @slice-C
  Scenario: Stack posts for a Candidate with no Job Preferences show the empty state with no search links
    Given Ngozi has not finished wizard step 3
    When Ngozi opens the Stack posts page
    Then the search links section shows its empty state for empty Job criteria
    And no search link is shown

  @happy @r6 @ac-R6-14 @slice-B2 @slice-C
  Scenario: Step 3 starts from whatever starting values Job Preferences reading returns
    Given the server returns starting values of minimum core Match 70 with both lists empty for Ngozi
    When Ngozi opens wizard step 3
    Then the Job criteria group shows those starting values

  # ── No-record versioning contract (R6-AC14; architecture.r6 "API contract", B2 changes) ──

  @happy @r6 @ac-R6-14 @slice-B2 @slice-C
  Scenario: Reading Job Preferences with no record returns version null and the step 3 defaults and writes nothing
    Given Ngozi has accepted her invite and has no Job Preferences record
    When Ngozi's Job Preferences are read
    Then the response is 200 with version null
    And it holds minimum core Match 70 with empty Frameworks and Technologies
    And no Job Preferences record exists for Ngozi after the read

  @happy @r6 @ac-R6-14 @slice-B2 @slice-C
  Scenario: The first save with baseVersion null creates version 1
    Given Ngozi has no Job Preferences record
    When Ngozi saves step 3 with baseVersion null
    Then Ngozi's Job Preferences record exists at version 1

  @sad @r6 @ac-R6-14 @slice-B2 @slice-C
  Scenario: A non-null baseVersion with no record is refused as stale
    Given Ngozi has no Job Preferences record
    When Ngozi saves Job Preferences with baseVersion 1
    Then the save is refused with 409 "preferences_stale"
    And no Job Preferences record exists for Ngozi

  @sad @r6 @ac-R6-14 @slice-B2 @slice-C
  Scenario: A null baseVersion when a record exists is refused as stale
    Given Ngozi's Job Preferences are at version 1
    When Ngozi saves Job Preferences with baseVersion null
    Then the save is refused with 409 "preferences_stale"
    And Ngozi's Job Preferences are unchanged at version 1

  @sad @r6 @ac-R6-14 @slice-B2 @slice-C
  Scenario: A save that omits baseVersion is a validation error, not a first save
    Given Ngozi has no Job Preferences record
    When Ngozi saves Job Preferences without a baseVersion field
    Then the save is refused with 400 as a validation error
    And no Job Preferences record exists for Ngozi

  @concurrent @r6 @ac-R6-14 @slice-B2 @slice-C
  Scenario: Two concurrent first saves create one version 1 and refuse the other
    Given Ngozi has no Job Preferences record
    When Ngozi submits two saves with baseVersion null at the same time
    Then exactly one save creates Ngozi's Job Preferences at version 1
    And the other save is refused with 409 "preferences_stale"
    And the stored record holds only the accepted save's values
    And no posting, evidence or Application is written by the refused save

  # ── Owner regression (R6-AC15) ──────────────────────────────

  @happy @r6 @ac-R6-15 @slice-B2
  Scenario: The owner's migrated Job criteria reproduce A0 items 2 to 4
    Given the A0 snapshots recorded against main before tenancy
    And Ada's Job Preferences version 2 holds her migrated Job criteria
    When the A0 comparison runs after the fold
    Then the posting regression, form-answer regression and Job Postings page snapshots are byte-equal

  @happy @r6 @ac-R6-15 @slice-B2
  Scenario Outline: The owner's r5 Job criteria fixtures are byte-equal after the fold
    Given Ada's Job Preferences hold <criteria>
    When the r5 Job criteria fixtures are evaluated for Ada after the fold
    Then every verdict equals the A0 snapshot for <criteria>

    Examples:
      | criteria                                                         |
      | minimum core Match 70 with both lists empty                      |
      | minimum core Match 80, Frameworks "React", Technologies "TypeScript" |

  @happy @r6 @ac-R6-15 @slice-B2
  Scenario: The Stack posts snapshot is byte-equal with lists read from Job Preferences
    Given Ada's Job Preferences hold Frameworks "React" and Technologies "TypeScript"
    When the Stack posts snapshot spec runs after the fold
    Then the parsed posts, matched technologies, search links, Alerts query strings and rendered summary section are byte-equal to A0 item 9

  @happy @r6 @ac-R6-15 @slice-B2
  Scenario: The A0 page seed reads the Job Preferences version and the snapshot is unchanged
    Given the Job Postings page seed stamps seeded evidence with Ada's Job Preferences version
    When the page snapshot spec runs after the fold
    Then the Job Postings page snapshot is byte-equal to before the fold

  @happy @r6 @ac-R6-15 @slice-B2
  Scenario: The owner's Job Preferences version reads 2 after the fold
    When Ada reads her account summary after the fold
    Then her preferences version is 2

  # ── Export (R6-AC17) ────────────────────────────────────────

  @happy @r6 @ac-R6-17 @ac-12.9 @slice-G
  Scenario: The export holds the Job criteria inside each preferences version
    Given Kofi saved version 3 with minimum core Match 70 and empty lists
    And Kofi saved version 4 with minimum core Match 85, Frameworks "Vue" and Technologies "TypeScript"
    When Kofi requests a data export
    Then the preferences versions file holds version 3 with minimum core Match 70 and empty Frameworks and Technologies
    And it holds version 4 with minimum core Match 85, Frameworks "Vue" and Technologies "TypeScript"
    And no file in the ZIP holds a separate Job criteria record

  # ── Alert feeds verification for non-Operators (slice C; r5 K6, architecture.r6) ─

  @permission @r6 @ac-R6-18 @slice-C
  Scenario: A non-Operator's Alert feeds response carries no verification basis
    Given Ada recorded the Alert feeds verification dated "2026-10-22" with basis "Read the Google terms with Tunde."
    When Kofi reads his Alert feeds
    Then the verification has date "2026-10-22" and a null basis
    And the response does not contain "Read the Google terms with Tunde."

  @happy @r6 @ac-R6-18 @slice-C
  Scenario: The Operator's Alert feeds response carries the verification basis
    Given Ada recorded the Alert feeds verification dated "2026-10-22" with basis "Read the Google terms with Tunde."
    When Ada reads her Alert feeds
    Then the verification basis is "Read the Google terms with Tunde."

  @permission @r6 @ac-6.2 @slice-C
  Scenario Outline: An invitee sees the verification row without a record action
    Given the Alert feeds verification is <state>
    When Ngozi opens the Alert feeds page
    Then the verification row shows the <badge> badge and the invitee line <line>
    And the row offers no record or update verification action
    And no verification dialog can be opened

    Examples:
      | state                       | badge                       | line                          |
      | not recorded                | not verified (C-SP-VERIFY-NONE) | C-SP-VERIFY-WHY-INVITEE   |
      | recorded on "2026-10-22"    | verified (C-SP-VERIFY-DONE) | C-SP-VERIFY-RECORD-INVITEE with the date only |

  @permission @r6 @ac-6.2 @slice-C
  Scenario: The invitee verification row names nobody
    Given the Alert feeds verification is not recorded
    When Ngozi opens the Alert feeds page
    Then the verification row shows no email address, person's name or link

  @happy @r6 @ac-6.2 @slice-C
  Scenario: The Operator still records the verification from the row
    Given the Alert feeds verification is not recorded
    When Ada opens the Alert feeds page
    Then the verification row offers the record verification action

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   see SUMMARY.md (all tagged @r6; 0 @manual)
# Path coverage:     happy, sad, validation, boundary, permission,
#                    duplicate, empty-state, concurrent
# Gaps:              None for R6-AC1 to R6-AC18. Exact strings come from the r6 copy deck.
# ─────────────────────────────────────────────────────────────────────
