# r1: blocked runs quote the first failed sentence; gaps G1 to G12 closed
# r2: quote cap 400, paused-write notice, cause line without a quote
# r3: per-sentence 400 limit in budget scenarios, C-OM-53 for the quote label
# Source: EPIC-0014 prd.r1.md, user stories 7 and 9; AC 7.2 (a Run stopped by a pause), AC 7.4 (a pause is not stored as
#         a failure), AC 7.10, AC 10.1, AC 10.3 to 10.6, C-OM-31 and C-OM-32, and the orchestrator decisions G5 (no
#         resume control inside the section), that the global pause line wins when both pauses are on, and that a Run
#         whose spend plus estimate exactly equals the ceiling starts. Approval and the missing key (AC 10.2) are in
#         outreach-availability.feature. Saving a name and Copy while paused are in outreach-reader-name.feature
#         (AC 5.5) and outreach-copy-and-email.feature (AC 6.7); their "no model call, no cost" assertions are there
#         too, so this file adds only the read.
#
# Glossary (applies to every step):
# - "the global pause": the existing control that stops all automation. "resume": the existing resume control, which
#   lives in the shell's paused banner. The Outreach section has no pause or resume control of its own (decision G5).
# - "block": the panel of one Kind in the Outreach section. The section is a tablist (decision G2); a step that names
#   a block reads it with that Kind's tab selected.
# - "the cost pause": paid automation is paused for the month's cost ceiling (Operating ceiling USD 50 a month).
# - "the ceiling": the monthly cost ceiling, USD 50.00 unless a scenario raises it (a raise is at most USD 100.00
#   and lasts for the current month only).
# - "the previous Ready text T1": the Referral request in the Background, with Reader name "Amara Okafor", from
#   Career Profile version 1, written on 2026-11-01.
# - "unchanged byte for byte": the stored text, its profile version, its written date and the Reader name are
#   identical to the values before the Run.
# - "no failure stored": no last-run cause is stored for the Kind, and none shows after a reload.
# - "the metering record": the existing per-Candidate ai_call and spend records of the model gateway.
# - <copy:C-OM-n>: the Copywriter's final string for that copy ID.

Feature: Outreach Runs follow the existing approval, pause, cost ceiling and metering
  As a Candidate
  I want writing a text to obey the same pauses and cost limits as the rest of Eve
  So that no text is written, and no money spent, when I have stopped Eve or reached the ceiling

  Background:
    Given the Candidate "sam@example.com" is signed in
    And Career Profile version 1 is approved
    And Career Profile version 1 contains the facts:
      | fact id | fact                                                                                         |
      | F1      | Built a React and TypeScript merchant dashboard from scratch to production at Brightwave Ltd |
      | F3      | Mentored 6 junior developers                                                                 |
    And Anthropic is approved and the server's API key is configured
    And the Candidate has the Application "Senior Frontend Engineer" at "Northwind Labs" in state "documents_ready"
    And the "Referral request" has the Reader name "Amara Okafor" and the previous Ready text T1

  # ══════════════════════════════════════════════════════════════
  Rule: A Run goes through the model gateway and is metered
  # ══════════════════════════════════════════════════════════════

  @happy @ac-10.1
  Scenario: A Run reserves its estimated cost first, records its metering and settles the actual cost
    Given automation is running
    And the next Referral request reply is the usual reply
    When the Candidate writes the "Referral request" again
    Then the estimated cost is reserved before the provider is called
    And a metering record for the Candidate "sam@example.com" is written for the Run
    And the actual cost is settled against the reservation

  @happy @ac-10.1
  Scenario: Every provider request of a Run has its own metering record
    Given automation is running
    And the next Referral request reply is the usual reply
    When the Candidate writes the "Referral request" again
    Then each provider request the Run made, the generation call and any meaning-check call, has one metering record
    And no provider request was made outside the model gateway

  @happy @ac-10.5
  Scenario: Outreach spend shows in the Settings monthly cost breakdown, apart from document generation
    Given automation is running
    And this month's metering holds document generation spend of USD 0.20
    And two outreach Runs have settled at USD 0.04 and USD 0.03
    When the Candidate opens Settings and reads the monthly cost breakdown
    Then the breakdown includes outreach spend of USD 0.07
    And the breakdown shows document generation spend of USD 0.20 separately
    And the outreach records carry a ledger purpose that is not the document-generation purpose

  # ══════════════════════════════════════════════════════════════
  Rule: While the global pause is on, no Run starts and a running one stops
  # ══════════════════════════════════════════════════════════════

  @sad @ac-10.3 @ac-7.2
  Scenario: A Run does not start while paused, and the previous text is untouched
    Given the global pause is on
    When the Candidate writes the "Referral request" again
    Then no model call is made and no cost is reserved
    And the "Referral request" block shows notice <copy:C-OM-31> with {kind} "referral request", plus T1 with Copy and Open in email
    And the Outreach section holds no resume control and no pause control
    And the Ready text, its profile version, its written date and the Reader name are unchanged byte for byte
    And no failure is stored

  @sad @ac-10.3 @decision-g5
  Scenario: With no previous text the pause notice is shown alone, and resume stays with the shell's banner
    Given the "Referral request" has no Ready text
    And the global pause is on
    When the Candidate writes the "Referral request"
    Then the block shows <copy:C-OM-31>
    And the Outreach section holds no resume control and no pause control
    And the shell's paused banner is the only place on the page that offers resume
    And the block shows no text, no Copy and no Open in email
    And no failure is stored

  @sad @ac-10.3 @ac-7.2
  Scenario: A pause that starts mid-Run stops the call within the existing pause poll
    Given automation is running
    And a Run for the "Referral request" is in flight
    When the global pause is turned on
    Then the provider call is stopped within the existing pause poll
    And the Ready text, its profile version, its written date and the Reader name are unchanged byte for byte
    And no failure is stored
    And the stopped call is charged the way the model gateway charges any aborted call

  @sad @ac-10.3 @ac-7.2 @ac-7.10
  Scenario: A pause that stops a Run stores no first failed sentence, and the old one went when the Run started
    Given automation is running
    And a Run for the "Referral request" ended "blocked" with the first failed sentence "I built the merchant dashboard in Angular."
    And the Candidate writes the "Referral request" again and the Run is in flight
    When the global pause is turned on
    Then the provider call is stopped within the existing pause poll
    And the block shows T1 and no cause line, no label <copy:C-OM-53> and no quoted sentence
    And no last-run cause and no first failed sentence is stored for the "Referral request"

  # architecture.r1.md D13: only a Run that claims the row clears the sentence. A Write refused by a pause claims
  # nothing, so the earlier blocked cause and its quote stay and are shown beside the pause line.
  @sad @ac-10.3 @ac-7.4 @ac-7.10
  Scenario: A Write refused by a pause keeps the blocked cause and its quote, and a Run that begins clears them
    Given automation is running
    And a Run for the "Referral request" ended "blocked" with the first failed sentence "I built the merchant dashboard in Angular."
    And the global pause is on
    When the Candidate writes the "Referral request" again
    Then no Run starts, no model call is made and no cost is reserved
    And the block shows notice <copy:C-OM-31> with {kind} "referral request"
    And the block still shows the cause line <copy:C-OM-26>, the label <copy:C-OM-53> and the sentence "I built the merchant dashboard in Angular."
    And the stored last-run cause is still "blocked" and the stored first failed sentence is unchanged
    And the Ready text, its profile version, its written date and the Reader name are unchanged byte for byte
    When the Candidate resumes automation from the shell's paused banner
    And the next Referral request reply is the usual reply
    And the Candidate writes the "Referral request" again and the Run is in flight
    Then the block shows the writing line <copy:C-OM-14>
    And the cause line, the label <copy:C-OM-53> and the sentence are not shown
    And no cause and no first failed sentence is stored for the "Referral request"

  @happy @ac-10.3 @ac-7.4
  Scenario: After resume the pause notice is gone and Write works again
    Given the global pause is on
    And the Candidate wrote the "Referral request" again and saw <copy:C-OM-31>
    And the next Referral request reply is the usual reply
    When the Candidate resumes automation from the shell's paused banner
    And the Candidate reloads the Application detail page
    Then notice <copy:C-OM-31> is not shown
    And the Write action works and the next Run ends "ready"

  # ══════════════════════════════════════════════════════════════
  Rule: While the cost pause is on, or the estimate would cross the ceiling, no Run starts
  # ══════════════════════════════════════════════════════════════

  @sad @ac-10.4 @ac-7.2
  Scenario: A Run does not start during the cost pause, and the block links to Settings
    Given automation is running
    And the cost pause is on
    When the Candidate writes the "Referral request" again
    Then no model call is made and no cost is reserved
    And the block shows notice <copy:C-OM-32> with {kind} "referral request", plus T1 with Copy and Open in email
    And the notice links to the Settings cost section
    And the Ready text, its profile version, its written date and the Reader name are unchanged byte for byte
    And no failure is stored

  @boundary @ac-10.4
  Scenario Outline: A Run whose estimate would cross the ceiling does not start
    Given automation is running
    And the ceiling is USD 50.00 and this month's spend is USD <spend>
    And the Run's estimated cost is USD <estimate>
    When the Candidate writes the "Referral request" again
    Then <result>

    Examples:
      | spend | estimate | result                                                                                                        |
      | 49.96 | 0.05     | no model call is made and the block shows <copy:C-OM-32> and T1                                               |
      | 10.00 | 0.05     | the Run starts and the estimate is reserved                                                                    |

  # Decision (CURRENT.md): a Run whose spend plus estimate exactly equals the ceiling has not crossed it, so it starts.
  @boundary @ac-10.4 @decision-ceiling
  Scenario: A Run whose estimate brings spend exactly to the ceiling is allowed
    Given automation is running
    And the ceiling is USD 50.00 and this month's spend is USD 49.95
    And the Run's estimated cost is USD 0.05
    When the Candidate writes the "Referral request" again
    Then the Run starts and the estimate is reserved

  @happy @ac-10.4
  Scenario: Raising this month's ceiling lets the Candidate write again
    Given the cost pause is on
    And the Candidate wrote the "Referral request" again and saw <copy:C-OM-32>
    And the next Referral request reply is the usual reply
    When the Candidate raises this month's ceiling to USD 60.00 in Settings
    And the Candidate writes the "Referral request" again
    Then the Run ends "ready"

  @happy @ac-10.4 @ac-7.4
  Scenario: The cost-pause notice is not stored as a failure
    Given the cost pause is on
    And the Candidate wrote the "Referral request" again and saw <copy:C-OM-32>
    When the Candidate reloads the Application detail page
    Then notice <copy:C-OM-32> is not shown
    And no failure is stored

  # Decision (CURRENT.md): when both pauses are on, the global pause line wins, because resume is the first thing to do.
  @boundary @ac-10.3 @ac-10.4 @decision-pause-order
  Scenario: With both pauses on the global pause line is shown and the cost pause line is not
    Given the global pause is on
    And the cost pause is on
    When the Candidate writes the "Referral request" again
    Then no model call is made and no cost is reserved
    And the block shows <copy:C-OM-31> and not <copy:C-OM-32>
    And the block shows no link to the Settings cost section
    And the block shows T1 with Copy and Open in email

  # ══════════════════════════════════════════════════════════════
  Rule: Reading a text costs nothing
  # ══════════════════════════════════════════════════════════════

  @happy @ac-10.6
  Scenario: Opening the page and reading the Ready texts makes no model call and spends nothing
    Given automation is running
    When the Candidate opens the Application detail page and reloads it twice
    Then there was no model call
    And no cost was reserved and no metering record was written

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1 (4 Rules)
# Total scenarios:   16  (outlines counted once; 16 automated, 0 @manual)
# Path coverage:     happy, sad, boundary
# Gaps:              None for AC 10.1, 10.3 to 10.6 and decisions G5, pause order and ceiling equality. AC 10.2 is in
#                    outreach-availability.feature. A Write refused by a pause before any Run starts keeps an earlier
#                    blocked cause and its quote until a Run begins (architecture.r1.md D13). The cost pause refuses
#                    a Write the same way; only the global pause is asserted here.
# ─────────────────────────────────────────────────────────────────────
