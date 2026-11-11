# r1: blocked runs quote the first failed sentence; gaps G1 to G12 closed
# r5: notice is not an alert
# Source: EPIC-0014 prd.r1.md, user story 7 (and 4); AC 2.10, AC 7.1 to 7.9, the AC 8 states Writing, Ready with
#         notice, Not written with notice and Stale, AC 11.1 to 11.3 (the C-OM-14 and C-OM-20 to C-OM-38 failure
#         copy), and the orchestrator decisions G2 (tabs) and G8 (no confirmation before Write again). Pause and
#         cost-pause endings are in outreach-pause-and-cost.feature. The three causes that need no
#         model call (not_approved, not_configured, no_career_profile) are also in outreach-availability.feature,
#         with the proof that no request leaves the server. (r1) The "blocked" ending, with its first failed
#         sentence, is in outreach-blocked-quote.feature; the outlines below carry every other ending.
#
# Glossary (applies to every step):
# - "Run": one Write or Write again action for one Kind. "the Run ends X": the Run's recorded end is X, one of
#   ready, blocked, over_budget, invalid_output, timed_out, provider_error, interrupted, not_approved,
#   not_configured, no_career_profile.
# - "the previous Ready text T1": the Referral request in the Background: Reader name "Amara Okafor", Ready text
#   "Hi Amara Okafor,\n\nI built a React and TypeScript merchant dashboard from scratch to production at Brightwave
#   Ltd. Would you be open to referring me for the Senior Frontend Engineer role at Northwind Labs, with no
#   pressure at all if the answer is no?", from Career Profile version 1, written on 2026-11-01.
# - "unchanged byte for byte": the stored text, its profile version, its written date and the Reader name are
#   identical to the values before the Run.
# - "the usual reply" for the Referral request: the F1 statement, the F3 statement and the ask "Would you be open
#   to referring me for {role_phrase} at {company_phrase}, with no pressure at all if the answer is no?" (r7: the
#   tokens are filled in the Ready text, as in T1 above)
# - "notice <C-OM-n>": the cause notice for that copy ID, shown beside the block as a static notice with no alert role (design-spec.r1.md section 12). The section's
#   single polite live region speaks its cause line when a Run ends during the visit; a notice already stored when
#   the page opens is not announced. "plus C-OM-30" means "Your earlier {kind} is unchanged" is appended to it.
# - <copy:C-OM-n> and "the writing line": the Copywriter's final string. "the Run's own action" is the action
#   column of PRD section 11 for that notice.
# - "block": the panel of one Kind in the Outreach section. The section is a tablist (decision G2); a step that names
#   a block reads it with that Kind's tab selected.
# - "the first failed sentence": the one sentence a blocked Run keeps beside its cause (AC 7.10). Every other ending
#   stores and shows no sentence.

Feature: Write again and keep the last good text
  As a Candidate
  I want to write a text again and keep my last good text if the new run fails
  So that a bad run costs me nothing

  Background:
    Given the Candidate "sam@example.com" is signed in
    And Career Profile version 1 is approved
    And Career Profile version 1 contains the facts:
      | fact id | fact                                                                                         |
      | F1      | Built a React and TypeScript merchant dashboard from scratch to production at Brightwave Ltd |
      | F3      | Mentored 6 junior developers                                                                 |
    And Anthropic is approved and the server's API key is configured
    And automation is running
    And the Candidate has the Application "Senior Frontend Engineer" at "Northwind Labs" in state "documents_ready"

  # ══════════════════════════════════════════════════════════════
  Rule: A successful Run stores the text, its version and its date in one write
  # ══════════════════════════════════════════════════════════════

  @happy @ac-7.1 @ac-2.1
  Scenario: The first Write stores a Ready text with its profile version and date
    Given the next Referral request reply is the usual reply
    When the Candidate writes the "Referral request" on 2026-11-10
    Then the Run ends "ready"
    And the "Referral request" block shows the Ready text, "Profile version 1" and the written date 2026-11-10
    And the block offers "Write again", "Copy" and "Open in email"

  @happy @ac-7.1
  Scenario: Write again replaces the Ready text, the version and the date, and clears the last-run notice
    Given the "Referral request" has the previous Ready text T1 and a stored last-run cause "provider_error"
    And Career Profile version 2 is approved
    And the next Referral request reply is the usual reply
    When the Candidate writes the "Referral request" again on 2026-11-10
    Then the stored Ready text is the new text with profile version 2 and the written date 2026-11-10
    And the previous text T1 is stored nowhere
    And no last-run cause is stored for the "Referral request"

  @boundary @ac-7.1
  Scenario: A read during the replacement sees a whole old record or a whole new record
    Given the "Referral request" has the previous Ready text T1 and a stored last-run cause "provider_error"
    And the next Referral request reply is the usual reply
    When the Candidate writes the "Referral request" again while reads of the outreach record are issued continuously
    Then every read returns either T1 with its profile version, date and cause, or the new text with its profile version, date and no cause
    And no read returns a text with another record's version or date

  # ══════════════════════════════════════════════════════════════
  Rule: A Run that ends without a new text leaves the previous text untouched
  # ══════════════════════════════════════════════════════════════

  @sad @ac-7.2 @ac-7.3 @ac-11.1 @ac-11.2
  Scenario Outline: The previous Ready text stays, with its Copy and Open in email, beside a cause notice
    Given the "Referral request" has the previous Ready text T1
    And <situation>
    When the Candidate writes the "Referral request" again
    Then the Run ends "<cause>"
    And the Ready text, its profile version, its written date and the Reader name are unchanged byte for byte
    And the block shows T1 with Copy and Open in email, plus notice <notice> and C-OM-30
    And no quoted sentence is shown and no first failed sentence is stored

    Examples:
      | situation                                                                         | cause              | notice   |
      | the next reply is too long even with its first statement and its ask alone        | over_budget        | C-OM-27  |
      | the next reply is not in the shape the api expects                                | invalid_output     | C-OM-24  |
      | the provider does not answer within the time limit                                | timed_out          | C-OM-23  |
      | the provider answers with an error                                                | provider_error     | C-OM-22  |
      | the api restarts while the next Run is in flight                                  | interrupted        | C-OM-28  |
      | Anthropic is not approved                                                         | not_approved       | C-OM-20  |
      | the API key is missing on the server                                              | not_configured     | C-OM-21  |
      | no approved Career Profile version exists                                         | no_career_profile  | C-OM-25  |

  # [assumption] The no_career_profile row cannot arise by approvals alone when a Ready text exists, so it is tested
  # at the service level with a stored Ready text and no approved version (see the TL;DR of this folder).

  @sad @ac-7.3 @ac-11.2
  Scenario Outline: With no previous text the block shows the cause notice alone
    Given the "Referral request" has no Ready text
    And <situation>
    When the Candidate writes the "Referral request"
    Then the Run ends "<cause>"
    And the "Referral request" block shows notice <notice> without C-OM-30
    And the block shows no text, no character count, no profile version, no Copy and no Open in email
    And the block offers a way to start a new Run
    And no quoted sentence is shown and no first failed sentence is stored

    Examples:
      | situation                                                                         | cause              | notice   |
      | the next reply is too long even with its first statement and its ask alone        | over_budget        | C-OM-27  |
      | the next reply is not in the shape the api expects                                | invalid_output     | C-OM-24  |
      | the provider does not answer within the time limit                                | timed_out          | C-OM-23  |
      | the provider answers with an error                                                | provider_error     | C-OM-22  |
      | the api restarts while the next Run is in flight                                  | interrupted        | C-OM-28  |

  @sad @ac-11.3
  Scenario: An unknown cause from the api shows the generic notice instead of breaking the page
    Given the api returns the last-run cause "gremlins" for the "Referral request"
    When the Candidate opens the Northwind Labs Application detail page
    Then the "Referral request" block shows notice C-OM-29
    And the rest of the page renders as usual

  # The "blocked" ending, with the previous text kept and the first failed sentence quoted beside the cause, is in
  # outreach-blocked-quote.feature (AC 7.2, 7.3, 7.10, 11.1, 11.4, 11.5). Its v1 scenario "a blocked run never shows the
  # removed sentence" is gone: r1 shows the first failed sentence.

  # ══════════════════════════════════════════════════════════════
  Rule: The last-run cause is stored until the next Run starts or succeeds
  # ══════════════════════════════════════════════════════════════

  @happy @ac-7.4 @ac-11.2
  Scenario: The cause notice is still there after a reload
    Given the "Referral request" has the previous Ready text T1 and a Run that ended "provider_error"
    When the Candidate reloads the Application detail page
    Then the "Referral request" block shows T1 with notice C-OM-22 and C-OM-30

  @happy @ac-7.4
  Scenario: Starting the next Run hides the old notice
    Given the "Referral request" has the previous Ready text T1 and a Run that ended "provider_error"
    When the Candidate writes the "Referral request" again and the Run is in flight
    Then the block shows the writing line and T1
    And notice C-OM-22 is not shown

  @happy @ac-7.4 @ac-11.2
  Scenario: A successful Run dismisses the notice
    Given the "Referral request" has the previous Ready text T1 and a Run that ended "provider_error"
    And the next Referral request reply is the usual reply
    When the Candidate writes the "Referral request" again
    Then the Run ends "ready"
    And no notice is shown on the "Referral request" block
    And no last-run cause is stored

  @sad @ac-7.4
  Scenario: A new failure replaces the old cause
    Given the "Referral request" has the previous Ready text T1 and a Run that ended "provider_error"
    And the provider does not answer within the time limit
    When the Candidate writes the "Referral request" again
    Then the block shows notice C-OM-23 and C-OM-30
    And notice C-OM-22 is not shown

  @happy @ac-11.2
  # r5: this follows design-spec.r1.md section 12. The notice is a static panel with its role removed, so it is not an
  # alert and is not announced a second time. The section's single polite live region (role=status, aria-live=polite)
  # speaks the cause line once, when the Run ends during the visit.
  Scenario: A cause notice is a static notice beside the block and its cause line is announced by the section live region
    Given the "Referral request" has no Ready text
    And the next Referral request reply is not in the shape the api expects
    When the Candidate writes the "Referral request" and the Run ends "invalid_output"
    Then the section live region announces notice C-OM-24 once
    And the notice has no alert role and no live role of its own
    And no page-level alert is raised for the notice
    And it is shown beside the "Referral request" block and not as a toast

  @happy @ac-11.2 @ac-7.4
  Scenario: A cause notice already stored when the page opens is shown but not announced
    Given the "Referral request" has no Ready text and a Run that ended "invalid_output"
    When the Candidate opens the Northwind Labs Application detail page
    Then the "Referral request" block shows notice C-OM-24 beside the block
    And the section live region announces nothing about it
    And the notice has no alert role

  # ══════════════════════════════════════════════════════════════
  Rule: While a Run is in flight the block says so and the old text stays usable
  # ══════════════════════════════════════════════════════════════

  @happy @ac-7.5
  Scenario: The writing state keeps the previous text visible and copyable and disables Write
    Given the "Referral request" has the previous Ready text T1
    When the Candidate writes the "Referral request" again and the Run is in flight
    Then the block shows the writing line <copy:C-OM-14> with {kind} "referral request"
    And T1 stays visible with Copy and Open in email working
    And the Write action is disabled for the "Referral request"

  @happy @ac-7.5
  Scenario: With no previous text the writing state shows the writing line alone
    Given the "Referral request" has no Ready text
    When the Candidate writes the "Referral request" and the Run is in flight
    Then the block shows the writing line <copy:C-OM-14> with {kind} "referral request"
    And the Write action is disabled for the "Referral request"
    And the block shows no text, no Copy and no Open in email

  @happy @ac-7.5 @decision-g8
  Scenario: Write again starts at once, with no confirmation dialog, and the earlier text stays visible
    Given the "Referral request" has the previous Ready text T1
    When the Candidate uses "Write again" on the "Referral request"
    Then no confirmation dialog, prompt or extra step is shown before the Run starts
    And the Run is in flight at once
    And the block shows the writing line <copy:C-OM-14> and T1, with Copy and Open in email working

  @happy @ac-7.5 @ac-7.7 @decision-g2
  Scenario: Switching to another tab does not stop a Run, and the tab of a running Kind shows it
    Given the Candidate has the "Referral request" tab selected
    And a Run for the "Referral request" is in flight
    When the Candidate selects the "Introduction" tab
    Then the "Referral request" Run keeps running
    And the "Referral request" tab shows that it is writing
    And the "Introduction" block shows its own state, unchanged by the Run
    And when the Run completes the "Referral request" block shows its new Ready text

  @sad @ac-7.6 @ac-11.2
  Scenario Outline: A second request for a Kind already running starts nothing new
    Given a Run for the "Referral request" is in flight
    When the Candidate sends a second request to write the "Referral request" from <source>
    Then no second model call starts
    And no second cost is reserved
    And the in-flight state is returned
    And no error is shown, only the writing line <copy:C-OM-38>

    Examples:
      | source                    |
      | a double click            |
      | a second browser tab      |

  @happy @ac-7.7
  Scenario: Different Kinds run at the same time, each with its own result
    Given the next Referral request reply is the usual reply
    And the next Introduction reply holds the sentences:
      | label     | sentence                                    | cites |
      | statement | I led the Zorvex billing migration.         | F1    |
      | ask       | Would you be open to a short conversation?  | none  |
    When the Candidate writes the "Referral request" and the "Introduction" together
    Then the "Referral request" Run ends "ready" with its own Ready text
    And the "Introduction" Run ends "blocked" and its block shows notice C-OM-26 with the sentence "I led the Zorvex billing migration."
    And the "Referral request" block shows no quoted sentence

  # ══════════════════════════════════════════════════════════════
  Rule: A text written from an older approved profile stays, and says so
  # ══════════════════════════════════════════════════════════════

  @happy @ac-7.8
  Scenario: A newer approved version keeps the text copyable and shows the stale line
    Given the "Referral request" has the previous Ready text T1 written from Career Profile version 1
    When Career Profile version 2 is approved
    Then the "Referral request" block still shows T1 with Copy and Open in email
    And the block shows <copy:C-OM-33> with {n} 1 and {m} 2

  @happy @ac-7.8
  Scenario: Writing again from the newer version removes the stale line
    Given the "Referral request" has the previous Ready text T1 written from Career Profile version 1
    And Career Profile version 2 is approved
    And the next Referral request reply is the usual reply
    When the Candidate writes the "Referral request" again
    Then the block shows "Profile version 2"
    And <copy:C-OM-33> is not shown

  @boundary @ac-7.8
  Scenario: An unapproved draft version is not newer for this purpose
    Given the "Referral request" has the previous Ready text T1 written from Career Profile version 1
    When Career Profile version 2 is saved as a draft and not approved
    Then <copy:C-OM-33> is not shown

  @boundary @ac-7.8
  Scenario: A version approved while a Run is in flight makes the new text stale
    Given a Run for the "Referral request" is in flight and started on Career Profile version 1
    When Career Profile version 2 is approved
    And the Run completes
    Then the block shows "Profile version 1" and <copy:C-OM-33> with {n} 1 and {m} 2

  # ══════════════════════════════════════════════════════════════
  Rule: An api restart ends a running Run as interrupted
  # ══════════════════════════════════════════════════════════════

  @sad @ac-7.9
  Scenario: Recovery after a restart marks the Run interrupted, keeps the text and lets the Candidate write again
    Given the "Referral request" has the previous Ready text T1
    And a Run for the "Referral request" is in flight
    When the api restarts and recovery completes
    Then the Run ends "interrupted"
    And the Ready text, its profile version, its written date and the Reader name are unchanged byte for byte
    And the Write action is enabled for the "Referral request"

  # ══════════════════════════════════════════════════════════════
  Rule: A Run makes one generation call and at most one meaning-check call
  # ══════════════════════════════════════════════════════════════

  @happy @ac-2.10
  Scenario: A successful Run makes one generation call and at most one meaning-check call
    Given the next Referral request reply is the usual reply
    When the Candidate writes the "Referral request"
    Then the Run made exactly one generation call
    And the Run made at most one meaning-check call

  @sad @ac-2.10
  Scenario Outline: A Run that ends <cause> makes no retry and no automatic regeneration
    Given <situation>
    When the Candidate writes the "Referral request"
    Then the Run ends "<cause>"
    And the Run made exactly one generation call and at most one meaning-check call
    And no further Run starts by itself

    Examples:
      | situation                                                                         | cause           |
      | the next reply is not in the shape the api expects                                | invalid_output  |
      | every sentence of the next reply fails the claim rules                            | blocked         |
      | the next reply is too long even with its first statement and its ask alone        | over_budget     |
      | the provider answers with an error                                                | provider_error  |

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1 (7 Rules)
# Total scenarios:   25  (outlines counted once; 25 automated, 0 @manual)
# Path coverage:     happy, sad, boundary, duplicate (double click, second tab) and concurrent (two Kinds), both tagged @sad or @happy
# Gaps:              None for AC 2.10, 7.1 to 7.9, 11.2, 11.3 and decisions G2, G8. Pause endings (AC 7.2, 10.3) are in
#                    outreach-pause-and-cost.feature. The blocked ending and AC 11.1 are in
#                    outreach-blocked-quote.feature.
# ─────────────────────────────────────────────────────────────────────
