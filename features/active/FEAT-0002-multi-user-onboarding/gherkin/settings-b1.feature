# B1 interim Settings (2026-10-28). Slice B1 only: B2 removes the Job criteria section, its save and every
#   settings.jc.b1.* and prefs.families.b1.* string, so B2 retires every scenario in this file.
# Sources: design-spec.r6.md "B1 interim Settings" (Designer 498caad): order, two family controls, work
#   authorization owner, three saves. Copy: copy-deck.r6.md "B1 interim" (Copywriter 05a2881), as listed in
#   .runs/epic-0002-b1/reports/copy-b1.md keys 112 to 121 and 51 (Settings variant).
# Quoted copy:
#   "Families on your board" (settings.jc.b1.families.legend), "Go to Job preferences" (settings.jc.b1.families.prefsLink),
#   "Entry-level roles on your board" (settings.jc.b1.seniority.legend),
#   "This saves Job criteria only. Job preferences has its own save." (settings.jc.b1.saveScope),
#   "Save job criteria" (settings.jc.b1.save), "Job criteria saved." (settings.jc.b1.saved),
#   "Hidden" (prefs.families.b1.hiddenTag), prefs.families.b1.hiddenNote (plural, quoted for 1 and 4),
#   "Go to Job criteria" (prefs.families.b1.criteriaLink), "Save preferences" (prefs.save.primary.settings),
#   "Preferences saved." (C-PREF-SAVED), "Job preferences" (prefs.settings.title).
#   Built and unchanged: "Job criteria" (C-JC-SEC-TITLE), "Contact details", "Monthly cost", Contact's "Save changes".
# Family labels are the built EPIC-0006 labels (copy-b1.md keys 29 to 37, deck 6ea340d).
# Supersedes in B1 (each old scenario carries @superseded-by-B1 and a note pointing here):
#   EPIC-0004 job-criteria-settings.feature:35 (order) and :41 (one "Save changes"); EPIC-0001 career-profile.feature
#   :176 and :182 (free-text work authorization); EPIC-0006 target-families-and-seniority-settings.feature (legends,
#   one "Save changes", "Saved."). Board families visibility rules themselves (EPIC-0006 AC-1.7) are unchanged.
# The work-question answers from Job Preferences are in eligibility-under-job-preferences.feature (@slice-B1).

Feature: Settings between slices B1 and B2
  As a Candidate
  I want each Settings section to say what it controls and save only itself
  So that I can tell which control hides a family, which ranks it, and what a save changes

  Background:
    Given the multi-Candidate migration has run and Ada is the Operator
    And Kofi is an active Candidate who has completed onboarding
    And Kofi is signed in to the dashboard

  # ── Section order (B1 decision 1) ───────────────────────────

  @happy @slice-B1
  Scenario: Settings shows Job preferences, Job criteria, Contact details and Monthly cost in that order
    When Kofi opens Settings
    Then the sections are shown in this order: "Job preferences", "Job criteria", "Contact details", "Monthly cost"
    And "Job preferences" is reachable at "/settings#preferences" and "Job criteria" at "/settings#job-criteria"

  @happy @slice-B1
  Scenario: Settings has no Location and work authorization section
    When Kofi opens Settings
    Then no section titled "Location and work authorization" is shown
    And no field labelled "Work authorization" is shown
    And the text "Sponsorship need: always answered Yes" is not shown
    And Job preferences shows Kofi's home country, the countries he can work in without sponsorship and his sponsorship need

  # ── Two family controls (B1 decision 2) ─────────────────────

  @happy @slice-B1
  Scenario: The Job criteria family and seniority groups are named for what they decide on the board
    When Kofi opens the Job criteria section in Settings
    Then the checkbox group is named "Families on your board"
    And under it Settings shows "Unselected families are hidden and get no AI check. Select one again and its postings return unchanged. Job preferences ranks or excludes visible families."
    And the link "Go to Job preferences" leads to "/settings#preferences"
    And the seniority radio group is named "Entry-level roles on your board"
    And no group in the Job criteria section is named "Role families" or "Seniority"

  @happy @slice-B1
  Scenario: Each family hidden on the board shows "Hidden" in the Job preferences tiers, with a note and a link
    Given Kofi's board families select every family except "DevOps and SRE", "Data and ML", "Solutions and customer engineering" and "Other"
    When Kofi opens the Job preferences section in Settings
    Then the tier rows for "DevOps and SRE", "Data and ML", "Solutions and customer engineering" and "Other" each show the label "Hidden" after the family name
    And no other tier row shows "Hidden"
    And the tier radio group for "Data and ML" has the accessible name "Data and ML, Hidden"
    And the tier radios of every hidden family stay enabled
    And directly under the tier list Settings shows "4 families are hidden by Job criteria, so their tier has no effect until you select them there."
    And the link "Go to Job criteria" leads to "/settings#job-criteria"

  @happy @slice-B1
  Scenario: One hidden family uses the singular note
    Given Kofi's board families select every family except "Other"
    When Kofi opens the Job preferences section in Settings
    Then the tier row for "Other" shows the label "Hidden"
    And directly under the tier list Settings shows "1 family is hidden by Job criteria, so its tier has no effect until you select it there."

  @empty-state @slice-B1
  Scenario: With every family selected on the board, no tier shows "Hidden" and no note is shown
    Given Kofi's board families select all 13 families
    When Kofi opens the Job preferences section in Settings
    Then no tier row shows the label "Hidden"
    And no note about hidden families is shown
    And no link "Go to Job criteria" is shown

  @happy @slice-B1
  Scenario: Saving the board families updates the Hidden labels without saving Job preferences
    Given Kofi's board families select every family except "Other" and his Job Preferences are at version 4
    When Kofi checks "Other" under "Families on your board" and presses "Save job criteria"
    Then the toast "Job criteria saved." is shown
    And the tier row for "Other" no longer shows "Hidden" and the note about hidden families is gone
    And Kofi's Job Preferences are still at version 4

  @happy @slice-B1
  Scenario: The Hidden labels are not part of the Job preferences form
    Given Kofi's board families select every family except "Other"
    And Kofi has not changed any Job preferences field
    When Kofi opens the Job preferences section in Settings
    Then the "Save preferences" button is disabled
    And when Kofi changes his daily cap to 3 and presses "Save preferences", the saved request carries no hidden or board family value

  # ── Combined family rule (B1, "What each control drives") ───

  @happy @slice-B1
  Scenario Outline: A family is worked on only when it is selected on the board and not Excluded
    Given Kofi's board families <board> "Mobile"
    And Kofi's Job Preferences set "Mobile" to "<tier>"
    And the shared Job Posting "Senior iOS Engineer" is classified "mobile" and is eligible on every other rule
    When the posting is evaluated for Kofi
    Then Kofi's posting is <outcome>

    Examples:
      | board        | tier     | outcome                                                                                     |
      | select       | tier 1   | ranked, and listed on Kofi's Ranked tab                                                     |
      | select       | excluded | skipped as "excluded_role_family", listed on Kofi's Excluded families tab only, with no Match call |
      | do not select | tier 1  | hidden as off-target, listed on no tab, with no Match call                                  |
      | do not select | excluded | hidden as off-target, listed on no tab, with no Match call                                 |

  # ── Three saves, each for its own section (B1 decision 4) ───

  @happy @slice-B1
  Scenario: Each save button is named by its visible label and saves only its own section
    When Kofi opens Settings
    Then Settings shows exactly these save buttons, in order: "Save preferences" in "Job preferences", "Save job criteria" in "Job criteria", "Save changes" in "Contact details"
    And each save button's accessible name equals its visible label
    And each save button is the last control of its own section
    And the Job criteria section shows "This saves Job criteria only. Job preferences has its own save." directly above "Save job criteria"
    And the Job preferences section shows "This saves Job preferences only. It re-checks the jobs Eve already found against your saved keyword and role families. It sends no applications." above "Save preferences"

  @happy @slice-B1
  Scenario: Saving Job criteria leaves unsaved Job preferences and Contact edits on screen and unsaved
    Given Kofi's Job Preferences are at version 4 with daily cap 5 and his stored contact name is "Kofi Mensah"
    And Kofi has changed his daily cap to 3 in Job preferences without saving
    And Kofi has typed "Kofi A. Mensah" into the Contact name field without saving
    When Kofi sets "Minimum core Match" to "75" and presses "Save job criteria"
    Then the toast "Job criteria saved." is shown
    And the daily cap field still shows 3 and the Contact name field still shows "Kofi A. Mensah"
    And Kofi's Job Preferences are still at version 4 with daily cap 5
    And Kofi's stored contact name is still "Kofi Mensah"

  @happy @slice-B1
  Scenario: Saving Job preferences leaves unsaved Job criteria edits on screen and unsaved
    Given Kofi's stored minimum core Match is 70 and his Job Preferences are at version 4
    And Kofi has set "Minimum core Match" to "85" in Job criteria without saving
    When Kofi changes his daily cap to 3 and presses "Save preferences"
    Then the toast "Preferences saved." is shown
    And Kofi's Job Preferences are at version 5 with daily cap 3
    And "Minimum core Match" still shows 85 and Kofi's stored minimum core Match is still 70

  @validation @slice-B1
  Scenario: A Job criteria field error does not block or appear in the Job preferences save
    Given Kofi has set "Minimum core Match" to "150" in Job criteria without saving
    When Kofi changes his daily cap to 3 and presses "Save preferences"
    Then Kofi's Job Preferences are saved with daily cap 3
    And the Job preferences error summary lists no Job criteria field
    And "Minimum core Match" still shows 150
