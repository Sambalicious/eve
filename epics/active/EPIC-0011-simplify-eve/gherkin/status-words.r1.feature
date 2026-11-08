# Source: EPIC-0011 prd.r1.md — R4 (AC-4.1 to AC-4.7), posting and application status maps, [API-C1].
# r1: aligned to api-contract.md v1.28.0 (list-row fields only on GET /v1/applications; no Outcome delete; Operator-only blocked path) and copy-deck.md labels.
# Shared fixtures: see navigation.feature header ("tolu@example.com" Operator; "bisi@example.com" invited non-Operator with a profile in use;
#   Advanced = per-user flag [API-C2]). Copy not fixed by the PRD is PENDING-COPY(<meaning>); QA asserts the copy-deck text.
# Backend enums are unchanged (AC-4.4): the mapping is web copy only.

Feature: Plain status words for postings and applications
  As a user
  I want status words I understand without a glossary
  So that I know where each job and application stands

  # ── Posting words ───────────────────────────────────────────

  @happy @AC-4.1
  Scenario Outline: Each posting state maps to exactly one posting word
    Given a posting whose backend state is <state>
    When the user views it in <place>
    Then it shows exactly one status word "<word>" as an icon plus text

    Examples:
      | state                                              | word          | place        |
      | evaluation in progress                             | Checking      | a list       |
      | waiting: queued                                    | Checking      | detail       |
      | waiting: cost pause                                | Checking      | Home         |
      | waiting: checks not turned on                      | Checking      | Find jobs    |
      | eligible with a strong core Match                  | Good match    | a list       |
      | skipped by rules                                   | Not a match   | detail       |
      | skipped by weak Match                              | Not a match   | a list       |
      | skipped by keyword                                 | Not a match   | a list       |
      | skipped by technology                              | Not a match   | a list       |
      | excluded by rule                                   | Not a match   | detail       |
      | excluded by role family                            | Not a match   | a list       |
      | evaluation_failure                                 | Couldn't check | detail      |
      | not checked yet while hidden                       | Hidden        | a list       |
      | hidden by job criteria                             | Hidden        | a list       |

  @happy @AC-4.1
  Scenario: A waiting posting shows a reason line
    Given a posting waiting for the cost pause
    Then it shows "Checking" and a reason line PENDING-COPY(why it is waiting)

  @happy @AC-4.1
  Scenario: Only the five posting words exist
    When the copy audit collects posting words
    Then the set is exactly "Checking", "Good match", "Not a match", "Couldn't check", "Hidden"

  @happy @AC-4.1
  Scenario: Couldn't check offers Check again
    Given a posting in evaluation_failure
    Then it shows "Couldn't check" and the action "Check again"

  @happy @AC-4.1
  Scenario: The reason line keeps today's detail in the new terms
    Given a posting skipped by weak Match
    Then the reason line keeps the weak-Match detail
    And the words "Skipped" and "Excluded" do not appear

  @happy @AC-4.1
  Scenario: A Manual Application badge on a posting is removed
    Given a posting whose Application System is unsupported
    Then no "Manual Application" badge is shown
    And the detail line says "You'll apply on the employer's site"

  @boundary @AC-4.1
  Scenario: Rule result labels are unchanged
    Given a posting with a rule result "Unverified"
    Then "Unverified" is still shown as a rule result and not as a status

  # ── Application words ───────────────────────────────────────

  @happy @AC-4.2
  Scenario Outline: Each application maps to exactly one board column word
    Given an Application with <source>
    And Advanced is <advanced>
    Then it shows exactly one status word "<word>"

    Examples:
      | source                                         | advanced | word        |
      | ApplicationState prepared, no submission       | off      | Draft       |
      | ApplicationState generating                    | off      | Draft       |
      | ApplicationState document blocked              | off      | Draft       |
      | ApplicationState not generated                 | off      | Draft       |
      | submissionState manual                         | off      | Applied     |
      | submissionState confirmed                      | off      | Applied     |
      | Outcome confirmation                           | off      | Applied     |
      | Outcome interview_invitation                   | off      | Interview   |
      | Outcome offer                                  | off      | Offer       |
      | Outcome rejection                              | off      | Closed      |
      | submissionState declined                       | off      | Closed      |
      | submissionState not_submitted                  | off      | Closed      |
      | submissionState queued                         | on       | Sending     |
      | submissionState submit_claimed                 | on       | Sending     |
      | submissionState submitting                     | on       | Sending     |
      | submissionState blocked                        | on       | Needs you   |
      | blocked for same-company review                | on       | Needs you   |
      | submissionState uncertain                      | on       | Needs you   |
      | sampleState awaiting_review                    | on       | Needs you   |
      | Outcome request_for_action after confirmation  | off      | Applied     |

  @happy @AC-4.2
  Scenario Outline: Sub-states appear only in the reason line
    Given a Draft Application that is <substate>
    Then the card shows "Draft" and the reason line <line>
    And no second status badge is shown

    Examples:
      | substate             | line                                          |
      | generating documents | "Writing documents…"                          |
      | document generation failed | "Couldn't make documents: " plus the cause |

  @happy @AC-4.2
  Scenario Outline: Flags are lines, never statuses
    Given an Application flagged <flag> and Advanced is on
    Then it shows no badge for "<flag>"
    And its reason or detail line mentions it

    Examples:
      | flag            |
      | Doesn't count   |
      | Sample          |
      | Override        |

  @happy @AC-4.2
  Scenario: Override line is hidden with Advanced off
    Given an Application with an Override and Advanced is off
    Then no Override line is shown

  @happy @AC-4.2
  Scenario: Employer asked for something stays in its column
    Given an Application with Outcome interview_invitation and a later Outcome request_for_action
    Then it stays in "Interview" with the line PENDING-COPY(Employer asked for something)

  @happy @AC-4.2
  Scenario: The newest Outcome decides the word
    Given an Application with Outcome interview_invitation followed by rejection
    Then it shows "Closed"

  @happy @AC-4.3
  Scenario Outline: With Advanced off an Application never shows Sending or Needs you
    Given Advanced is off for "bisi@example.com"
    And an Application is <kind>
    When she opens Applications
    Then no card is labelled "Sending"
    And the card is labelled "Needs you" only under the safety rule: <safety>

    Examples:
      | kind      | safety                         |
      | queued    | not shown                      |
      | submitting | not shown                     |
      | blocked   | shown through the Needs you entry |
      | uncertain | shown through the Needs you entry |

  @happy @AC-4.4
  Scenario: No API enum, field or filter is renamed
    When the contract package is compared with main
    Then no enum value, response field or filter parameter is renamed or removed

  @happy @AC-4.4 @API-C1
  Scenario: The only enum change is the additive offer Outcome
    When outcomeTypeSchema is compared with main
    Then its only difference is the added value "offer"

  # ── Job Postings tabs ───────────────────────────────────────

  @happy @AC-4.5
  Scenario: Tabs are renamed to match the words
    When "tolu@example.com" opens Jobs
    Then the tabs are "Good matches", "Not a match" and "All"

  @happy @AC-4.5
  Scenario: Not a match shows skipped and excluded together, each with its reason
    Given 2 skipped and 3 excluded postings
    When he opens the "Not a match" tab
    Then 5 rows are shown, each with its own reason line

  @happy @AC-4.5
  Scenario: The hidden-count line stays
    Given 4 postings are hidden by job criteria
    When he opens Jobs
    Then the hidden-count line shows 4

  @boundary @AC-4.5
  Scenario: Paging works across the merged tab
    Given 60 skipped and excluded postings in total and a page size of 25
    When he pages through "Not a match"
    Then every posting appears exactly once and none is repeated or skipped

  @boundary @AC-4.5
  Scenario: The merged tab reuses existing list queries or the need is flagged
    Then either the Not a match tab is served by existing list queries
    And or the Architect has flagged an [API-C*] contract change in the handoff, with no silent new endpoint

  @empty @AC-4.5
  Scenario: Empty Not a match tab says what will appear
    Given no skipped or excluded postings
    When he opens "Not a match"
    Then the empty state says PENDING-COPY(jobs Eve rules out appear here, with the reason)

  # ── Email and audit ─────────────────────────────────────────

  @happy @AC-4.6
  Scenario: The daily summary email uses the new posting words
    Given 2 skipped and 1 excluded posting today
    When the daily summary email is built
    Then it describes them as "Not a match"
    And the words "Skipped" and "Excluded" do not appear for postings

  @boundary @AC-4.6
  Scenario: Email application wording is unchanged
    When any other notification email is built
    Then its wording is unchanged

  @happy @AC-4.7
  Scenario: The copy audit lists every status string
    When the audit scans apps/web/src
    Then each status string is either mapped to a new word or listed as a reason line, detail or Advanced-only label
    And no status string is unlisted

  @happy @AC-4.7
  Scenario: Distinct word counts meet the metrics
    When the copy audit counts words
    Then posting words are at most 5
    And application words are at most 5 with Advanced off and at most 7 with Advanced on
