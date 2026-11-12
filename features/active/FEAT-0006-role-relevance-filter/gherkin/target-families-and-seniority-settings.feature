# Source: EPIC-0006 prd.r2.md — User stories 1, 2, 4; Acceptance criteria AC-1.5, AC-1.6, AC-1.9, AC-2.1, AC-4.2
# r2 tenancy (prd.r2): "the Candidate" is the session Candidate, the Operator Ada unless a scenario names another.
#   Posting facts (title, role family, seniority marker, posted date) are shared; Job criteria, status and counts
#   belong to each Candidate. Cross-Candidate cases live in per-candidate-tenancy.feature. Copy: copy-deck.md keys.
# Field labels are fixed in copy-deck.md: "Role families" (jobCriteria.families.legend) and "Seniority"
#   (jobCriteria.seniority.legend). Seniority options: "Show all levels" (jobCriteria.seniority.option.all) and
#   "Hide intern, junior, graduate and entry-level roles" (jobCriteria.seniority.option.hideEntry).
# r2: the empty-selection message is final: "Choose at least one role family." (jobCriteria.families.errorNone).
# r2: architecture.r1 makes targetRoleFamilies and seniorityFloor required in the PUT, so an absent field is refused.
# r2 (AC-1.5, AC-1.9, AC-2.1): families and floor are saved on the session Candidate's own Job criteria row.
# API refusals are 400 `bad_request` with a field-level error naming the target families (or seniority floor) field;
#   the error code and field are asserted, not a human string (EPIC-0004 convention).
# The save action is EPIC-0004's single "Save changes" for the Job criteria section; toast "Saved." (EPIC-0004 AC 1.1).
# Auth and CSRF copy is the existing EPIC-0001 api-contract.md text.
# r3 (api-contract.md v1.18.0): the save body is strict. Every field-level error names a field and a problem from the
#   contract's fieldErrors table ("too_few_entries", "too_many_entries", "unknown_entry", "invalid", "duplicate_entry").
#   An unknown top-level field (including one naming a Candidate, "baseVersion" or "version") is 400 "bad_request" with
#   no field-level error and nothing stored. Values in the address of a save are not read; the save is the session
#   Candidate's.
# Effects on stored postings (hide/unhide, no AI call) live in settings-apply-to-stored-postings.feature.

# B1 copy (EPIC-0002 slice B1, copy-deck.r6.md "B1 interim", Copywriter 05a2881; design-spec.r6.md "B1 interim Settings",
#   Designer 498caad). In steps below, the Job criteria strings read as B1 renames them; each changed step carries a
#   "was" note. Legend "Role families" is "Families on your board" (settings.jc.b1.families.legend); legend "Seniority"
#   is "Entry-level roles on your board" (settings.jc.b1.seniority.legend); button "Save changes" is "Save job criteria"
#   (settings.jc.b1.save); toast "Saved." is "Job criteria saved." (settings.jc.b1.saved). Behaviour is unchanged.
#   B2 removes the Job criteria section (EPIC-0002 design-spec.r6.md F23); these scenarios are then superseded again.
#   Scenarios B1 contradicts in behaviour carry @superseded-by-B1 and are not renamed.

Feature: Role families and Seniority in Settings > Job criteria
  As the Candidate
  I want to choose which Role families Eve targets and whether entry-level roles are hidden
  So that only roles I would apply for reach my board

  Background:
    Given the Candidate is signed in to the dashboard with their Google account

  # ── Happy path ──────────────────────────────────────────────

  @happy @AC-1.5
  # B1 copy (05a2881): was Scenario: The Job criteria section shows a "Role families" field with one checkbox per family in catalog order
  Scenario: The Job criteria section shows a "Families on your board" field with one checkbox per family in catalog order
    When the Candidate opens the Job criteria section in Settings
    # B1 copy (05a2881): was Then the field "Role families" lists these checkboxes, in this order:
    Then the field "Families on your board" lists these checkboxes, in this order:
      | label                              |
      | Frontend                           |
      | Hands-on technical lead            |
      | Fullstack                          |
      | Product engineering                |
      | Software engineering               |
      | Backend                            |
      | Mobile                             |
      | Platform engineering               |
      | DevOps and SRE                     |
      | Engineering management             |
      | Data and ML                        |
      | Solutions and customer engineering |
      | Other                              |

  @happy @AC-2.1
  # B1 copy (05a2881): was Scenario: The Job criteria section shows a "Seniority" field with exactly two options
  Scenario: The Job criteria section shows a "Entry-level roles on your board" field with exactly two options
    When the Candidate opens the Job criteria section in Settings
    # B1 copy (05a2881): was Then the field "Seniority" offers exactly the options "Show all levels" and "Hide intern, junior, graduate and entry-level roles"
    Then the field "Entry-level roles on your board" offers exactly the options "Show all levels" and "Hide intern, junior, graduate and entry-level roles"
    And exactly one option is selected

  @happy @AC-1.5 @AC-2.1
  # B1 copy (05a2881): was Scenario: The section still has exactly one "Save changes" action
  Scenario: The section still has exactly one "Save job criteria" action
    When the Candidate opens the Job criteria section in Settings
    # B1 copy (05a2881): was Then the section holds the fields "Minimum core Match", "Frameworks", "Technologies", "Role families" and "Seniority"
    Then the section holds the fields "Minimum core Match", "Frameworks", "Technologies", "Families on your board" and "Entry-level roles on your board"
    # B1 copy (05a2881): was And the section has exactly one "Save changes" action
    And the section has exactly one "Save job criteria" action

  @happy @AC-1.6 @AC-2.1
  Scenario: A Candidate who never edited Job criteria sees the default target families and seniority floor
    Given the Candidate has never edited Job criteria
    When the Candidate opens the Job criteria section in Settings
    # B1 copy (05a2881): was Then exactly these "Role families" are checked: "Frontend", "Hands-on technical lead", "Fullstack", "Product engineering", "Software engineering", "Backend", "Mobile", "Platform engineering" and "Engineering management"
    Then exactly these "Families on your board" are checked: "Frontend", "Hands-on technical lead", "Fullstack", "Product engineering", "Software engineering", "Backend", "Mobile", "Platform engineering" and "Engineering management"
    And "DevOps and SRE", "Data and ML", "Solutions and customer engineering" and "Other" are unchecked
    # B1 copy (05a2881): was And "Seniority" shows "Hide intern, junior, graduate and entry-level roles" selected
    And "Entry-level roles on your board" shows "Hide intern, junior, graduate and entry-level roles" selected

  @happy @AC-1.6 @AC-2.1 @AC-8.1
  Scenario: After migration 0020 the Operator sees the default target families and seniority floor
    Given migration "0020-role-relevance" has run on an installation whose Operator Job criteria are minimum core Match 80 and frameworks "React"
    When the Candidate opens the Job criteria section in Settings
    # B1 copy (05a2881): was Then exactly the nine default "Role families" are checked
    Then exactly the nine default "Families on your board" are checked
    # B1 copy (05a2881): was And "Seniority" shows "Hide intern, junior, graduate and entry-level roles" selected
    And "Entry-level roles on your board" shows "Hide intern, junior, graduate and entry-level roles" selected
    And "Minimum core Match" still shows 80
    And "Frameworks" still holds "React"

  @happy @AC-1.5
  Scenario: The Candidate adds a family and saves
    Given the Candidate's target Role families are the defaults
    When the Candidate checks "Data and ML" and saves the Job criteria section
    # B1 copy (05a2881): was Then the toast "Saved." is shown
    Then the toast "Job criteria saved." is shown
    And after reloading Settings "Data and ML" is checked
    And the other nine default families are still checked

  @happy @AC-1.5
  Scenario: The Candidate removes a family and saves
    Given the Candidate's target Role families are the defaults
    When the Candidate unchecks "Engineering management" and saves the Job criteria section
    # B1 copy (05a2881): was Then the toast "Saved." is shown
    Then the toast "Job criteria saved." is shown
    And after reloading Settings "Engineering management" is unchecked

  @happy @AC-2.1
  Scenario: The Candidate chooses "Show all levels" and saves
    Given the Candidate's seniority floor hides entry levels
    # B1 copy (05a2881): was When the Candidate selects "Show all levels" under "Seniority" and saves the Job criteria section
    When the Candidate selects "Show all levels" under "Entry-level roles on your board" and saves the Job criteria section
    # B1 copy (05a2881): was Then the toast "Saved." is shown
    Then the toast "Job criteria saved." is shown
    # B1 copy (05a2881): was And after reloading Settings "Seniority" shows "Show all levels" selected
    And after reloading Settings "Entry-level roles on your board" shows "Show all levels" selected

  @happy @AC-1.5 @AC-2.1 @AC-4.2
  Scenario: One save stores families, seniority and the EPIC-0004 fields together
    Given the stored Job criteria are minimum core Match 70, no frameworks, no technologies, the default families and the entry-level floor
    When the Candidate sets "Minimum core Match" to "75"
    And checks "DevOps and SRE"
    # B1 copy (05a2881): was And selects "Show all levels" under "Seniority"
    And selects "Show all levels" under "Entry-level roles on your board"
    And saves the Job criteria section
    # B1 copy (05a2881): was Then the toast "Saved." is shown
    Then the toast "Job criteria saved." is shown
    And the stored Job criteria are minimum core Match 75, the default families plus "devops_platform", and the floor "show all levels"

  @happy @AC-1.5
  Scenario: Exactly one checked family is accepted
    Given the Candidate's target Role families are the defaults
    When the Candidate unchecks every family except "Frontend" and saves the Job criteria section
    # B1 copy (05a2881): was Then the toast "Saved." is shown
    Then the toast "Job criteria saved." is shown
    And the stored target Role families are exactly "senior_frontend"

  @happy @AC-1.5
  Scenario: All thirteen families can be checked
    # B1 copy (05a2881): was When the Candidate checks every family under "Role families" and saves the Job criteria section
    When the Candidate checks every family under "Families on your board" and saves the Job criteria section
    # B1 copy (05a2881): was Then the toast "Saved." is shown
    Then the toast "Job criteria saved." is shown
    And the stored target Role families are all thirteen keys

  @happy @AC-1.5 @AC-4.2
  Scenario: The family and seniority save is sent with the session's CSRF token
    When the Candidate checks "Data and ML" and saves the Job criteria section
    Then the save request carries the session's CSRF token

  # ── Validation: UI (AC-1.5) ─────────────────────────────────

  @validation @AC-1.5
  Scenario: Saving with no family checked is refused in the UI and nothing changes
    Given the stored target Role families are the defaults
    # B1 copy (05a2881): was When the Candidate unchecks every family under "Role families"
    When the Candidate unchecks every family under "Families on your board"
    And saves the Job criteria section
    Then the Role families field shows "Choose at least one role family." (jobCriteria.families.errorNone)
    # B1 copy (05a2881): was And the message is linked to the "Role families" field for assistive technology
    And the message is linked to the "Families on your board" field for assistive technology
    And no save request is sent
    And the stored target Role families are still the defaults

  @validation @AC-1.5
  Scenario: Checking a family again clears the at-least-one-family message
    Given the Role families field shows "Choose at least one role family." (jobCriteria.families.errorNone)
    When the Candidate checks "Fullstack"
    And saves the Job criteria section
    # B1 copy (05a2881): was Then the toast "Saved." is shown
    Then the toast "Job criteria saved." is shown
    And the stored target Role families are exactly "fullstack"

  @validation @AC-1.5
  Scenario: A refused empty selection keeps the other unsaved input
    Given the stored minimum core Match is 70
    When the Candidate sets "Minimum core Match" to "85"
    # B1 copy (05a2881): was And unchecks every family under "Role families"
    And unchecks every family under "Families on your board"
    And saves the Job criteria section
    Then "Minimum core Match" still shows the unsaved value 85
    And the stored minimum core Match is still 70

  # ── Validation: API (AC-1.5, AC-1.9) ────────────────────────

  @validation @AC-1.5 @AC-1.9
  Scenario Outline: The API refuses an invalid target family set and changes nothing
    Given the stored target Role families are the defaults
    And the stored minimum core Match is 70
    When a signed-in request with a valid CSRF token saves Job criteria with minimum core Match 60 and target families <families>
    Then the response is 400 "bad_request" with a field-level error on the target families field at position <position> with problem "<problem>"
    And the stored target Role families are still the defaults
    And the stored minimum core Match is still 70
    And the criteria version is unchanged

    Examples:
      | families                                   | position | problem         |
      | []                                         | none     | too_few_entries |
      | ["robotics"]                               | 1        | unknown_entry   |
      | ["senior_frontend", "robotics"]            | 2        | unknown_entry   |
      | ["Senior_Frontend"]                        | 1        | unknown_entry   |
      | ["senior-frontend"]                        | 1        | unknown_entry   |
      | ["frontend"]                               | 1        | unknown_entry   |
      | [""]                                       | 1        | unknown_entry   |
      | [null]                                     | 1        | invalid         |
      | [1]                                        | 1        | invalid         |
      | ["backend", "backend"]                     | 2        | duplicate_entry |
      | ["backend", "mobile", "backend"]           | 3        | duplicate_entry |
      | "backend"                                  | none     | invalid         |
      | null                                       | none     | invalid         |
      | {"backend": true}                          | none     | invalid         |

  @boundary @AC-1.9
  Scenario: The API refuses more than thirteen target family entries with one whole-field error
    Given the stored target Role families are the defaults
    When a signed-in request with a valid CSRF token saves Job criteria with the thirteen family keys plus "backend" again
    Then the response is 400 "bad_request" with exactly one field-level error, on the target families field at position none with problem "too_many_entries"
    And the stored target Role families are still the defaults

  @validation @AC-1.9
  Scenario Outline: The API refuses a save that omits the target families or seniority floor field
    # r2: architecture.r1 "Job criteria request and response": both fields are required in the PUT.
    Given the stored target Role families are the defaults
    And the stored seniority floor hides entry levels
    When a signed-in request with a valid CSRF token saves Job criteria without the <field> field
    Then the response is 400 "bad_request" with a field-level error on the <field> field at position none with problem "invalid"
    And the stored target Role families are still the defaults
    And the stored seniority floor still hides entry levels

    Examples:
      | field           |
      | target families |
      | seniority floor |

  @validation @AC-2.1
  Scenario Outline: The API refuses an unknown seniority floor value and changes nothing
    Given the stored seniority floor hides entry levels
    When a signed-in request with a valid CSRF token saves Job criteria with seniority floor <value>
    Then the response is 400 "bad_request" with a field-level error on the seniority floor field at position none with problem "invalid"
    And the stored seniority floor still hides entry levels

    Examples:
      | value          |
      | "senior_only"  |
      | ""             |
      | null           |
      | true           |
      | 1              |

  @validation @AC-1.9
  Scenario Outline: The API refuses a save body with an unknown field and changes nothing
    Given the stored target Role families are the defaults
    And the stored seniority floor hides entry levels
    And the criteria version is 4
    When a signed-in request with a valid CSRF token saves Job criteria with all five fields, target families ["data_ml"], and the extra field <extra>
    Then the response is 400 "bad_request" with no field-level errors
    And the stored target Role families are still the defaults
    And the stored seniority floor still hides entry levels
    And the criteria version is still 4

    Examples:
      | extra             |
      | "version": 4      |
      | "baseVersion": 4  |
      | "notes": "x"      |

  @validation @AC-1.9
  Scenario: The API accepts every known family key once, in any order
    When a signed-in request with a valid CSRF token saves Job criteria with target families ["other", "data_ml", "senior_frontend"]
    Then the save succeeds
    And the stored target Role families are exactly "senior_frontend", "data_ml" and "other"

  # ── Sad path (AC-4.2, EPIC-0004 AC 1.3) ─────────────────────

  @sad @AC-4.2
  Scenario: A save that fails with a server error keeps the unsaved family and seniority input
    Given the stored target Role families are the defaults
    And the server will fail the next Job criteria save with status 500
    When the Candidate checks "Data and ML"
    # B1 copy (05a2881): was And selects "Show all levels" under "Seniority"
    And selects "Show all levels" under "Entry-level roles on your board"
    And saves the Job criteria section
    Then the Job criteria section shows "Couldn't save your job criteria. Nothing changed. Try again."
    And "Data and ML" is still checked
    # B1 copy (05a2881): was And "Seniority" still shows "Show all levels" selected
    And "Entry-level roles on your board" still shows "Show all levels" selected
    And the stored target Role families are still the defaults

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @AC-1.5 @AC-4.2
  Scenario: Saving the same families and floor twice gives the same result
    Given the Candidate checked "Data and ML" and saved the Job criteria section
    When the Candidate saves the Job criteria section again without changes
    # B1 copy (05a2881): was Then the toast "Saved." is shown
    Then the toast "Job criteria saved." is shown
    And the stored target Role families are the defaults plus "data_ml"
    And no posting's status, skip reason or Match evidence changes

  # ── Permission ──────────────────────────────────────────────

  @permission @AC-1.5
  Scenario: Saving target families without a session is refused
    Given the stored target Role families are the defaults
    And the browser has no dashboard session
    When the visitor sends a Job criteria save with target families ["data_ml"]
    Then the request is refused with "Sign in to continue."
    And the stored target Role families are still the defaults

  @permission @AC-1.5 @AC-4.2
  Scenario Outline: Saving target families or the floor without a valid CSRF token is refused
    Given the stored target Role families are the defaults
    And the stored seniority floor hides entry levels
    When a signed-in request with <token> saves Job criteria with target families ["data_ml"] and floor "show all levels"
    Then the request is refused with "The request is missing a valid CSRF token."
    And the stored target Role families are still the defaults
    And the stored seniority floor still hides entry levels

    Examples:
      | token                                 |
      | no CSRF token                         |
      | a CSRF token from a different session |
      | an altered CSRF token                 |

  @permission @AC-1.5 @AC-1.9
  Scenario: A save body naming another Candidate's id is refused and neither Candidate's Job criteria change
    # r3 (api-contract.md "Extra-fields policy"): the body is strict, so a Candidate id field is an unknown field.
    Given the Operator's target Role families are the defaults and the Operator's criteria version is 3
    And Kofi is an active Candidate whose target Role families are the defaults and whose criteria version is 1
    When the Operator sends a signed-in Job criteria save with a valid CSRF token, all five fields, target families ["data_ml"], and a field naming Kofi's Candidate id
    Then the response is 400 "bad_request" with no field-level errors
    And the Operator's target Role families are still the defaults and the Operator's criteria version is still 3
    And Kofi's target Role families are still the defaults and Kofi's criteria version is still 1

  @permission @AC-1.5 @AC-1.9
  Scenario: A Candidate id in the address of a save is ignored and the save applies to the session Candidate
    Given the Operator's target Role families are the defaults
    And Kofi is an active Candidate whose target Role families are the defaults
    When the Operator sends a signed-in Job criteria save with a valid CSRF token and target families ["data_ml"], with Kofi's Candidate id in the request address
    Then the save succeeds
    And the Operator's stored target Role families are exactly "data_ml"
    And Kofi's target Role families are still the defaults

  @permission @AC-1.5
  Scenario: Reading Job criteria without a session returns no target families
    Given the browser has no dashboard session
    When the visitor requests the Job criteria
    Then the request is refused with "Sign in to continue."
    And no target families or seniority floor are returned

  # ── Accessibility ───────────────────────────────────────────

  @happy @AC-1.5 @AC-2.1
  Scenario: The Role families checkboxes and Seniority options are labelled and keyboard operable
    When the Candidate opens the Job criteria section in Settings using only the keyboard
    # B1 copy (05a2881): was Then the Candidate can reach and toggle each "Role families" checkbox with Tab and Space
    Then the Candidate can reach and toggle each "Families on your board" checkbox with Tab and Space
    # B1 copy (05a2881): was And can choose each "Seniority" option with the keyboard
    And can choose each "Entry-level roles on your board" option with the keyboard
    And each control has an accessible name equal to its visible label
    # B1 copy (05a2881): was And the checkboxes are grouped under the accessible name "Role families"
    And the checkboxes are grouped under the accessible name "Families on your board"

  # ── Concurrent / race (EPIC-0004 AC 1.4) ────────────────────

  @AC-4.2
  Scenario: With two open tabs, the last successful family save wins without a version check
    Given the Candidate has Settings open in two tabs with the default families
    When the Candidate checks "Data and ML" in the first tab and saves
    And checks "DevOps and SRE" in the second tab and saves
    Then the stored target Role families are the defaults plus "devops_platform"
    And "data_ml" is not in the stored target Role families

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   30  (30 automated, 0 @manual) — 5 Scenario Outlines
# Path coverage:     happy, sad, validation, boundary (one and thirteen families), permission, duplicate, concurrent
# Gaps:              None. r2: message text from copy-deck; absent fields refused (architecture.r1); per-Candidate
#                    isolation of saves in per-candidate-tenancy.feature. r3: fieldErrors problems, strict body
#                    (unknown field and Candidate id → 400, nothing changes) and ignored address id per api-contract.md.
# ─────────────────────────────────────────────────────────────────────
