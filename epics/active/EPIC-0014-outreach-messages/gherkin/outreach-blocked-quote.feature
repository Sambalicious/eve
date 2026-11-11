# r1: blocked runs quote the first failed sentence; gaps G1 to G12 closed
# r2: quote cap 400, paused-write notice, cause line without a quote
# r3: per-sentence 400 limit in budget scenarios, C-OM-53 for the quote label
# r4: AC 11.2 announcement, em dash, Sr
# Source: EPIC-0014 prd.r1.md, architecture.r1.md D13 (the 400 code point cap), copy-deck.md (C-OM-26), user story 10 (and 4, 7); AC 1.4, 1.5, 2.2, 2.3, 2.4, 2.9, 2.11, 3.1, 4.4, 5.8, 6.6, 7.1
#         to 7.4, 7.10, 11.1 to 11.6, 12.5, Edge cases (new in r1), Risk R11. New in r1: this file holds everything
#         about the first failed sentence of a blocked Run that is not specified where its neighbours live. Neighbours:
#           - deleted with the details, and at expiry: outreach-retention-and-ownership.feature (AC 12.1, 12.2, 12.3);
#           - never exposed to another Candidate: outreach-availability.feature (AC 12.4);
#           - never on the clipboard or in a mailto body: outreach-copy-and-email.feature (AC 1.5, 11.4);
#           - the read's own field and the unchanged summary and detail: outreach-section.feature (AC 1.5, 13.2);
#           - stored and shown for each blocked shape of reply: outreach-kinds-and-budgets.feature (AC 2.9);
#           - a pause stores no sentence: outreach-pause-and-cost.feature (AC 7.2, 10.3).
#
# Glossary (applies to every step):
# - "the first failed sentence": the first sentence of the model's reply, in the order the model returned them, that
#   failed a claim rule or a row of the AC 3 table. An Ask sentence counts. A sentence removed only for length never
#   counts. It is stored only when the Run ends "blocked", in its own field of the Outreach row, as plain text,
#   exactly as the model wrote it apart from trimmed surrounding whitespace.
# - "the quote": the first failed sentence as the block shows it, under its label. The label is the copy key
#   outreach.cause.blockedQuoteLabel, C-OM-53. The label is absent, with no empty label, whenever there is no quote.
# - "the cause line": notice <copy:C-OM-26>, key outreach.cause.blocked, with {kind} "referral request",
#   "introduction" or "application note". It stands on its own and is true with a quote and without one (copy-deck.md),
#   so no step says where the quote sits relative to it and none says a quote always follows a blocked Run.
# - "the sentence field": the nullable plain-text field of the outreach read response that carries the first failed
#   sentence (the Architect names it). It is non-null only when the cause is "blocked".
# - "the storage cap": 400 code points (architecture.r1.md D13), equal to the write schema's per-sentence limit. The
#   write schema refuses any reply sentence over 400 UTF-16 units, so such a reply ends "invalid_output" and no
#   sentence is stored; a stored quote is therefore never cut. (The design's 750 layout bound can never bind.) The
#   code-level cut at a whole word with an ellipsis is defence in depth and is not reachable from a model reply, so no
#   scenario here drives it.
# - "the Run ends X": as in outreach-write-again.feature.
# - "the blocked reply" for the Referral request: the statement "I built the merchant dashboard in Angular." citing
#   F1 (fails: a skill in no cited fact), the statement "I mentored 12 junior developers." citing F3 (fails: a number
#   in no cited fact) and the ask "Would you be open to referring me for {role_phrase} at {company_phrase}, with
#   no pressure at all if the answer is no?" (passes; r7: an Ask names the target through the tokens only). No Statement is left, so the Run ends
#   "blocked". Its first failed sentence is "I built the merchant dashboard in Angular."
# - "the usual reply" for a Kind: as in outreach-write-again.feature.
# - "the previous Ready text T1": the Referral request in the Background of outreach-write-again.feature, Reader name
#   "Amara Okafor", from Career Profile version 1, written on 2026-11-01.
# - "unchanged byte for byte": the stored text, its profile version, its written date and the Reader name are
#   identical to the values before the Run.
# - "block": the panel of one Kind in the Outreach section. The section is a tablist (decision G2); a step that names
#   a block reads it with that Kind's tab selected.
# - "a log line", "a notification email payload", "a daily-summary payload", "an analytics event", "a ledger row",
#   "a metering row", "an error report": everything Eve writes or sends other than the Outreach row itself.

Feature: A blocked Run quotes the first sentence that had no fact behind it
  As a Candidate whose text was blocked
  I want to see the first sentence that had no fact behind it
  So that I know what to add to my Career Profile or what Eve got wrong, instead of guessing

  Background:
    Given the Candidate "sam@example.com" is signed in
    And Career Profile version 1 is approved
    And Career Profile version 1 contains the facts:
      | fact id | fact                                                                                         |
      | F1      | Built a React and TypeScript merchant dashboard from scratch to production at Brightwave Ltd |
      | F2      | Senior Frontend Engineer at Brightwave Ltd, 2021 to 2024                                     |
      | F3      | Mentored 6 junior developers                                                                 |
      | F4      | Cut release cycle from 2 weeks to 3 days                                                     |
    And Anthropic is approved and the server's API key is configured
    And automation is running
    And the Candidate has the Application "Senior Frontend Engineer" at "Northwind Labs" in state "documents_ready"

  # ══════════════════════════════════════════════════════════════
  Rule: A blocked Run shows the cause line, the quoted sentence and Write again
  # ══════════════════════════════════════════════════════════════

  @sad @ac-7.10 @ac-11.4 @ac-11.5 @ac-1.4
  Scenario: With nothing backed and no earlier text, the block shows the cause line, the quote and Write again
    Given the "Referral request" has no Ready text
    And the next Referral request reply is the blocked reply
    When the Candidate writes the "Referral request"
    Then the Run ends "blocked"
    And the "Referral request" block shows the cause line, the label <copy:C-OM-53>, the sentence "I built the merchant dashboard in Angular." and the action "Write again"
    And the block shows no text, no character count, no profile version, no Copy and no Open in email
    And <copy:C-OM-30> is not shown

  @sad @ac-7.2 @ac-7.3 @ac-7.10 @ac-11.5
  Scenario: With an earlier Ready text, the text stays copyable and the quote appears beside it
    Given the "Referral request" has the previous Ready text T1
    And the next Referral request reply is the blocked reply
    When the Candidate writes the "Referral request" again
    Then the Run ends "blocked"
    And the "Referral request" block shows T1 with Copy and Open in email
    And the block shows the cause line, the label <copy:C-OM-53>, the sentence "I built the merchant dashboard in Angular.", <copy:C-OM-30> and the action "Write again"
    And the Ready text, its profile version, its written date and the Reader name are unchanged byte for byte

  @sad @ac-11.1 @ac-7.10
  Scenario: The block shows the first failed sentence verbatim and nothing else about the removal
    Given the next Referral request reply is the blocked reply
    When the Candidate writes the "Referral request"
    Then the block shows the sentence "I built the merchant dashboard in Angular." exactly as the model wrote it
    And the block shows no other sentence of the reply, no count of removed sentences, no rule name, no failed term listed apart from the sentence, no per-sentence reason, no fact id and no fact text
    And the stored outreach row holds that sentence only in its first-failed-sentence field
    And the stored outreach row holds no other sentence of the reply, no count, no rule name, no fact id, no greeting and no part of the prompt

  @sad @ac-11.2 @ac-11.4
  # This follows design-spec.r1.md section 12 and gap G13: the section live region speaks the cause line only. The quote
  # is never announced on its own; it is read in place, once, when the reader moves to it, in DOM order after the
  # cause line and the label.
  Scenario: The cause line is announced, the quote is not, and the quote is readable in place after the label
    Given the "Referral request" has no Ready text
    And the next Referral request reply is the blocked reply
    When the Candidate writes the "Referral request" and the Run ends "blocked"
    Then the cause line is announced
    And the announcement does not include the label <copy:C-OM-53> and does not include the sentence "I built the merchant dashboard in Angular."
    And the quote is not announced separately: no live region and no alert speaks the sentence
    And the quote is present and readable immediately after the label <copy:C-OM-53>, and a reader reaches the sentence once, by moving to it
    And the cause line is shown beside the "Referral request" block and not as a toast

  @sad @ac-11.4
  Scenario: The quote is set apart from the cause line, carries its meaning without colour and offers no action
    Given the next Referral request reply is the blocked reply
    When the Candidate writes the "Referral request"
    Then the sentence sits under the label <copy:C-OM-53>, in its own quoted block set apart from the cause line
    And its meaning does not depend on colour: the label is text and the quotation is marked by layout
    And the quotation marks around the sentence are layout and are not part of the stored sentence
    And no Copy action, no Open in email action, no link and no other action applies to the quoted sentence

  @happy @ac-7.4 @ac-7.10 @ac-11.2
  Scenario: The cause line and the quote are still there after a reload
    Given the "Referral request" has the previous Ready text T1
    And a Run for the "Referral request" ended "blocked" with the first failed sentence "I built the merchant dashboard in Angular."
    When the Candidate reloads the Application detail page
    Then the "Referral request" block shows T1, the cause line, the label <copy:C-OM-53>, the sentence "I built the merchant dashboard in Angular." and <copy:C-OM-30>

  # ══════════════════════════════════════════════════════════════
  Rule: The quote lives and ends with the cause
  # ══════════════════════════════════════════════════════════════

  @sad @ac-7.10
  Scenario: The next blocked Run replaces the quote
    Given a Run for the "Referral request" ended "blocked" with the first failed sentence "I built the merchant dashboard in Angular."
    And the next Referral request reply holds the sentences:
      | label     | sentence                                    | cites |
      | statement | I led the Zorvex billing migration.         | F1    |
      | statement | I mentored 12 junior developers.            | F3    |
      | ask       | Would you be open to referring me?          | none  |
    When the Candidate writes the "Referral request" again
    Then the Run ends "blocked"
    And the block shows the sentence "I led the Zorvex billing migration."
    And "Angular" is found nowhere in the block and in no stored row for the Application

  @happy @ac-7.4 @ac-7.10
  Scenario: Starting the next Run hides and clears the quote
    Given a Run for the "Referral request" ended "blocked" with the first failed sentence "I built the merchant dashboard in Angular."
    When the Candidate writes the "Referral request" again and the Run is in flight
    Then the block shows the writing line <copy:C-OM-14> with {kind} "referral request"
    And the cause line, the label <copy:C-OM-53> and the sentence are not shown
    And no cause and no first failed sentence is stored for the "Referral request"

  @happy @ac-7.1 @ac-7.4 @ac-7.10
  Scenario: A successful Run clears the quote in the same write as the new text
    Given the "Referral request" has the previous Ready text T1
    And a Run for the "Referral request" ended "blocked" with the first failed sentence "I built the merchant dashboard in Angular."
    And the next Referral request reply is the usual reply
    When the Candidate writes the "Referral request" again while reads of the outreach record are issued continuously
    Then the Run ends "ready"
    And every read returns either T1 with the cause "blocked" and its first failed sentence, or the new text with no cause and a null sentence field
    And no read returns the new text with the old sentence, or the old text with a null sentence field and the cause "blocked"
    And the block shows no cause line, no label <copy:C-OM-53> and no quote

  @sad @ac-7.2 @ac-7.4 @ac-7.10 @ac-4.4
  Scenario Outline: Any other ending replaces the cause, stores no sentence and clears the old quote
    Given a Run for the "Referral request" ended "blocked" with the first failed sentence "I built the merchant dashboard in Angular."
    And <situation>
    When the Candidate writes the "Referral request" again
    Then the Run ends "<cause>"
    And the block shows notice <notice>
    And the label <copy:C-OM-53> and the sentence "I built the merchant dashboard in Angular." are not shown
    And no first failed sentence is stored for the "Referral request"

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

  @sad @ac-11.3
  Scenario Outline: A sentence is shown only with the cause "blocked"
    Given the api returns the last-run cause "<cause>" and the sentence "I built the merchant dashboard in Angular." in the sentence field for the "Referral request"
    When the Candidate opens the Northwind Labs Application detail page
    Then the "Referral request" block shows notice <notice>
    And the label <copy:C-OM-53> and the sentence "I built the merchant dashboard in Angular." are not shown

    Examples:
      | cause          | notice   |
      | provider_error | C-OM-22  |
      | over_budget    | C-OM-27  |
      | gremlins       | C-OM-29  |

  # ══════════════════════════════════════════════════════════════
  Rule: The quote is the first failing sentence in the reply's order
  # ══════════════════════════════════════════════════════════════

  @sad @ac-3.1 @ac-7.10
  Scenario Outline: Whichever row of the AC 3 table fails first is the sentence that is stored and shown
    Given the next Referral request reply holds the sentences:
      | label     | sentence                                        | cites  |
      | statement | <sentence>                                      | <cites> |
      | statement | I mentored 12 junior developers.                | F3     |
      | ask       | Would you be open to referring me?              | none   |
    When the Candidate writes the "Referral request"
    Then the Run ends "blocked"
    And the stored first failed sentence is "<sentence>"
    And the block shows the sentence "<sentence>" and no other sentence of the reply

    Examples:
      | row                    | sentence                                                                          | cites |
      | Greeting               | Hi Priya,                                                                         | none  |
      | Application status     | I have already applied for the Senior Frontend Engineer role.                     | F2    |
      | Sign-off               | Best,                                                                             | none  |
      | Links                  | I was a Senior Frontend Engineer at Brightwave Ltd, see https://sambalicious.dev. | F2    |
      | Contact details        | I was a Senior Frontend Engineer at Brightwave Ltd, write to sam@example.com.     | F2    |
      | Pay and availability   | My salary expectation is USD 5,000 per month.                                     | F2    |
      | Eligibility topics     | I am willing to relocate.                                                         | F2    |
      | Relationship           | As discussed, I was a Senior Frontend Engineer at Brightwave Ltd.                 | F2    |
      | The Reader and company | Northwind Labs has a great culture.                                               | F2    |
      | Role and company       | I was a Senior Frontend Engineer at Brightwave Ltd and I like Northwind.          | F2    |
      | Other                  | I was a Senior Frontend Engineer at Brightwave Ltd 🚀                             | F2    |

  @sad @ac-7.10 @ac-2.5
  Scenario Outline: An Ask sentence that fails counts as the first failed sentence
    Given the next <kind> reply holds the sentences:
      | label     | sentence                                                                                        | cites |
      | statement | I built a React and TypeScript merchant dashboard from scratch to production at Brightwave Ltd. | F1    |
      | ask       | <failing ask>                                                                                   | none  |
    When the Candidate writes the "<kind>"
    Then the Run ends "blocked"
    And the stored first failed sentence is "<failing ask>"
    And the "<kind>" block shows the sentence "<failing ask>"

    Examples:
      | kind             | failing ask                                                         |
      | Referral request | Would you refer me after my 8 years of React work?                   |
      | Introduction     | Could we speak for 15 minutes about the Platform team?               |

  # copy-deck.md: C-OM-26 (key outreach.cause.blocked) is written to be true with or without a quote, so the same
  # cause line is shown here. The scenario asserts the key and the absence of the label and the quote, not a phrase.
  @sad @ac-7.10 @ac-2.9
  Scenario Outline: A Referral request or Introduction blocked only for want of an Ask sentence stores and shows no sentence
    Given the next <kind> reply holds the sentences:
      | label     | sentence                                                                                        | cites |
      | statement | I built a React and TypeScript merchant dashboard from scratch to production at Brightwave Ltd. | F1    |
      | statement | I mentored 6 junior developers.                                                                 | F3    |
    When the Candidate writes the "<kind>"
    Then the Run ends "blocked"
    And no first failed sentence is stored for the "<kind>" and the sentence field is null
    And the "<kind>" block shows <copy:outreach.cause.blocked> and the action "Write again"
    And the label <copy:C-OM-53> and any quote are not shown

    Examples:
      | kind             |
      | Referral request |
      | Introduction     |

  @sad @ac-2.2 @ac-11.5
  Scenario: Write again does not send the stored sentence back to the model
    Given a Run for the "Referral request" ended "blocked" with the first failed sentence "I led the Zorvex billing migration."
    And the next Referral request reply is the usual reply
    When the Candidate writes the "Referral request" again
    Then the generation prompt does not hold "Zorvex"
    And the meaning-check request does not hold "Zorvex"
    And the Run ends "ready"

  # ══════════════════════════════════════════════════════════════
  Rule: The quote is plain text, is never cut, and never carries the Reader's name
  # ══════════════════════════════════════════════════════════════

  @sad @ac-11.4 @ac-1.5
  Scenario: Quotation marks, an ampersand, angle brackets and a non-Latin script are shown as the same characters that were stored
    Given the next Referral request reply holds the sentences:
      | label     | sentence                                                                              | cites |
      | statement | I said "ship it" & built <b>Q&A</b> tools in 日本語 at Brightwave Ltd.                  | F1    |
      | statement | I mentored 12 junior developers.                                                      | F3    |
      | ask       | Would you be open to referring me?                                                    | none  |
    When the Candidate writes the "Referral request"
    Then the Run ends "blocked"
    And the sentence shown equals the sentence stored and the sentence in the sentence field
    And the page shows it as text, with no bold element and no markup made from it
    And it is returned as a plain string with no markup and no Markdown

  @sad @ac-11.4
  Scenario Outline: A sentence that looks like a link, an email address or a phone number is shown as inert text
    Given the next Referral request reply holds the sentences:
      | label     | sentence                                          | cites |
      | statement | <sentence>                                        | F1    |
      | statement | I mentored 12 junior developers.                  | F3    |
      | ask       | Would you be open to referring me?                | none  |
    When the Candidate writes the "Referral request"
    Then the block shows the sentence "<sentence>" as text
    And no link is made from any part of it
    And no "mailto:" and no "tel:" is made from it

    Examples:
      | what          | sentence                                                                                  |
      | a URL         | I built a React dashboard at Brightwave Ltd, see https://apply.northwind.example/ref.     |
      | an email      | I built a React dashboard at Brightwave Ltd, write to recruiter@northwind.example.        |
      | a phone       | I built a React dashboard at Brightwave Ltd, call +1 415 555 0100.                        |
      | a domain      | I built a React dashboard at Brightwave Ltd, see sambalicious.dev.                        |

  @boundary @ac-11.4 @ac-7.10
  Scenario: A first failing sentence of exactly 400 characters is accepted, stored and shown whole
    Given the next Referral request reply holds a first failing statement of exactly 400 characters made of whole words, a second failing statement and a passing ask
    When the Candidate writes the "Referral request"
    Then the Run ends "blocked"
    And the stored first failed sentence equals the model's sentence, all 400 characters
    And the shown sentence equals the stored sentence, with no ellipsis and no cut

  # architecture.r1.md D13: the write schema refuses a reply sentence over 400 UTF-16 units, so the reply fails as a
  # whole, the Run ends "invalid_output" and nothing is stored. No cut sentence is ever stored.
  @boundary @ac-11.4 @ac-7.10 @ac-7.2
  Scenario: A reply holding a sentence of 401 characters ends invalid_output and stores no sentence
    Given the "Referral request" has the previous Ready text T1
    And the next Referral request reply holds a first failing statement of exactly 401 characters made of whole words, a second failing statement and a passing ask
    When the Candidate writes the "Referral request" again
    Then the Run ends "invalid_output"
    And the block shows notice <copy:C-OM-24> and <copy:C-OM-30>
    And no first failed sentence is stored for the "Referral request", cut or whole, and the sentence field is null
    And the label <copy:C-OM-53> and any quote are not shown
    And the Ready text, its profile version, its written date and the Reader name are unchanged byte for byte

  @boundary @ac-11.4
  Scenario: At 375px a long sentence with an unbroken token wraps in full and is never clipped
    Given the next Referral request reply holds a first failing statement of exactly 400 characters that includes one unbroken token of 70 characters
    And the viewport is 375px wide
    When the Candidate writes the "Referral request"
    Then the whole shown sentence is readable, wrapped inside the block
    And the page does not scroll sideways
    And the sentence is not clipped by a line limit

  @sad @ac-7.10 @ac-5.8
  Scenario: The quote never holds the Reader's name and no greeting is put before it
    Given the Candidate saved the Reader name "Zephyrine Quillfeather" for the "Referral request"
    And the next Referral request reply is the blocked reply
    When the Candidate writes the "Referral request"
    Then the Run ends "blocked"
    And the shown sentence, the stored first failed sentence and the sentence field hold neither "Zephyrine" nor "Quillfeather"
    And no greeting line and no name is shown or stored before or after the sentence
    And the generation prompt does not hold "Zephyrine" or "Quillfeather"

  # ══════════════════════════════════════════════════════════════
  Rule: A Run that drops sentences but still writes a text stores and shows nothing about them
  # ══════════════════════════════════════════════════════════════

  @sad @ac-2.11 @ac-2.4
  Scenario: One failing sentence among passing ones leaves no trace anywhere
    Given the next Referral request reply is the usual reply plus the statement "I built the merchant dashboard in Angular." citing "F1"
    When the Candidate writes the "Referral request"
    Then the Run ends "ready"
    And the block shows the Ready text and no cause line, no label <copy:C-OM-53>, no quote, no count of dropped sentences and no note that anything was dropped
    And the stored outreach row holds no last-run cause and no first failed sentence
    And the sentence field of the outreach read is null and the response holds no trace of "Angular"
    And the clipboard text after Copy and the mailto body hold no trace of "Angular"

  @sad @ac-2.11 @ac-7.1
  Scenario: A text written after a blocked Run clears the old quote and shows nothing about the sentences it dropped
    Given a Run for the "Referral request" ended "blocked" with the first failed sentence "I led the Zorvex billing migration."
    And the next Referral request reply is the usual reply plus the statement "I built the merchant dashboard in Angular." citing "F1"
    When the Candidate writes the "Referral request" again
    Then the Run ends "ready"
    And the block shows neither "Zorvex" nor "Angular", no cause line and no label <copy:C-OM-53>
    And the stored outreach row holds no last-run cause and no first failed sentence

  # ══════════════════════════════════════════════════════════════
  Rule: The sentence is kept in the Outreach row and nowhere else
  # ══════════════════════════════════════════════════════════════

  @sad @ac-11.6 @ac-12.5 @ac-6.6
  Scenario: A blocked Run with a distinctive sentence leaves it in no log, message, event or ledger row
    Given the next Referral request reply holds the sentences:
      | label     | sentence                                                | cites |
      | statement | I led the Zorvex billing migration in Quillfeather.     | F1    |
      | statement | I mentored 12 junior developers.                        | F3    |
      | ask       | Would you be open to referring me?                      | none  |
    When the Candidate writes the "Referral request"
    And the day's notification emails and the daily summary are built
    Then the Run ends "blocked"
    And no log line holds "Zorvex" or "Quillfeather"
    And no notification email payload and no daily-summary payload holds "Zorvex" or "Quillfeather" or mentions that a first failed sentence exists
    And no analytics event holds "Zorvex" or "Quillfeather"
    And no ledger row and no metering row holds "Zorvex" or "Quillfeather"
    And no error report holds "Zorvex" or "Quillfeather"
    And the Run's log lines hold the Kind, the cause "blocked" and counts only

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1 (6 Rules)
# Total scenarios:   24  (outlines counted once; 24 automated, 0 @manual)
# Path coverage:     happy, sad, boundary (the 400 cap: 400 accepted, 401 invalid_output; a 375px wrap)
# Gaps:              None for AC 7.10, 11.4, 11.5, 11.6, 2.11 and 3.1. The missing-Ask case uses the same cause
#                    line key as every blocked run (copy-deck.md). The quote label is C-OM-53 throughout.
# ─────────────────────────────────────────────────────────────────────
