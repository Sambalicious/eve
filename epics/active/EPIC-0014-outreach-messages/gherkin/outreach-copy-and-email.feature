# r1: blocked runs quote the first failed sentence; gaps G1 to G12 closed
# Source: EPIC-0014 prd.r1.md, user stories 5, 6, 10; AC 1.5 (plain text in the clipboard and mailto body; r1: never
#         the first failed sentence), AC 5.2, AC 5.4, AC 6.1 to 6.7, AC 11.4, AC 11.5, Edge cases "Clipboard blocked or
#         insecure context", "No email app installed", Open question 7 (copies are not recorded), Risk R5, and the
#         orchestrator decisions G2 (tabs) and G3 (Copy and Open in email wait while the Reader's name is unsaved).
#
# Glossary (applies to every step):
# - "block": the panel of one Kind in the Outreach section. The section is a tablist (decision G2); a step that names
#   a block reads it with that Kind's tab selected.
# - "the name is unsaved": the text in a block's Reader name field differs from the name saved for that Kind (decision
#   G3). While it is, Copy and Open in email wait: they are shown but cannot be used, a line next to them says why
#   (<copy:outreach.name.unsaved>), and the Ready text is still shown. Save name is available. The wait is per Kind.
# - "the first failed sentence": the one sentence a blocked Run stores beside its cause (AC 7.10). It is not part of
#   any Ready text.
# - "the referral text": the Ready text of the Referral request in the Background:
#       Hi Amara Okafor,
#
#       I built a React and TypeScript merchant dashboard from scratch to production at Brightwave Ltd. I mentored 6 junior developers. Would you be open to referring me for the Senior Frontend Engineer role at Northwind Labs, with no pressure at all if the answer is no?
#   (the first line, one empty line, then the body on one line).
# - "the clipboard text": what the browser's clipboard holds after the Candidate uses Copy.
# - "the mailto link": the link behind Open in email. "its body" and "its subject" are its decoded body and subject.
#   Line breaks are compared after normalising a line break to one line break (a mailto body may encode it as CRLF).
# - "the subject template": the Kind's subject template (the Copywriter's slot) filled by Eve's code from the
#   Application's role title and company. No model call writes a subject.
# - "no request": no fetch, no XHR and no beacon leaves the web app to the api or any other host.
# - <copy:C-OM-n>: the Copywriter's final string for that copy ID.
# - Safe length: the limit the Architect sets for the whole mailto link after encoding. The PRD's starting point is
#   2,000 characters; scenarios below use 2,000 and must follow the Architect's final figure.

Feature: Copy an Outreach Message, or open it in an email app, with nothing sent by Eve
  As a Candidate
  I want to copy a text or open it in my email app
  So that I stay in control of who receives it and when

  Background:
    Given the Candidate "sam@example.com" is signed in
    And Career Profile version 1 is approved
    And the Candidate has the Application "Senior Frontend Engineer" at "Northwind Labs" in state "documents_ready"
    And the "Referral request" has the Reader name "Amara Okafor" and the Ready text "the referral text", written from Career Profile version 1 on 2026-11-09

  # ══════════════════════════════════════════════════════════════
  Rule: Copy puts exactly the Ready text on the clipboard
  # ══════════════════════════════════════════════════════════════

  @happy @ac-6.1
  Scenario: Copy puts the greeting, the blank line and the body on the clipboard, with line breaks
    When the Candidate uses Copy on the "Referral request"
    Then the clipboard text is exactly the referral text
    And the clipboard text holds no footer, no tracking text and no mention of Eve

  @happy @ac-6.1
  Scenario: Copy of an Application note with no greeting holds only the body
    Given the "Application note" has no Reader name and the Ready text "I built a React and TypeScript merchant dashboard from scratch to production at Brightwave Ltd. I mentored 6 junior developers."
    When the Candidate uses Copy on the "Application note"
    Then the clipboard text is exactly "I built a React and TypeScript merchant dashboard from scratch to production at Brightwave Ltd. I mentored 6 junior developers."

  @boundary @ac-6.1 @ac-1.5
  Scenario: Copy keeps non-ASCII characters exactly
    Given the "Introduction" has no Reader name and the Ready text "Hello,\n\nI mentored 6 junior developers at Brightwave Ltd in Ìbàdàn. Could we have a short conversation, or could you point me to the right person?"
    When the Candidate uses Copy on the "Introduction"
    Then the clipboard text is exactly that Ready text

  # ── Feedback (AC 6.2) ───────────────────────────────────────

  @happy @ac-6.2
  Scenario Outline: After a copy the block shows a Copied state and announces it
    Given the "<kind>" has a Ready text
    When the Candidate uses Copy on the "<kind>"
    Then the "<kind>" block shows its Copied state <copy:C-OM-35> with {Kind} "<Kind label>"
    And the same text is announced to assistive technology through a live region

    Examples:
      | kind             | Kind label       |
      | Referral request | Referral request |
      | Introduction     | Introduction     |
      | Application note | Application note |

  @sad @ac-6.2
  Scenario Outline: When the clipboard is unavailable or refuses, the block says so and selects the text
    Given <situation>
    When the Candidate uses Copy on the "Referral request"
    Then the block shows <copy:C-OM-34>
    And the Ready text is selected so the Candidate can copy it by hand
    And the block does not show its Copied state

    Examples:
      | situation                                                          |
      | the browser refuses clipboard access                               |
      | the page is in an insecure context with no clipboard               |

  # ══════════════════════════════════════════════════════════════
  Rule: Open in email is an ordinary mailto link with no recipient
  # ══════════════════════════════════════════════════════════════

  @happy @ac-6.3
  Scenario: The mailto link has no recipient, the Ready text as its body and the filled subject
    When the Candidate looks at Open in email on the "Referral request"
    Then the mailto link has no recipient
    And its body is exactly the referral text
    And its subject is the Referral request subject template filled with "Senior Frontend Engineer" and "Northwind Labs"

  @happy @ac-6.3
  Scenario Outline: Each Kind has its own subject template
    Given the "<kind>" has a Ready text
    When the Candidate looks at Open in email on the "<kind>"
    Then its subject is the <kind> subject template filled with "Senior Frontend Engineer" and "Northwind Labs"
    And its subject is at most 120 characters

    Examples:
      | kind             |
      | Referral request |
      | Introduction     |
      | Application note |

  @sad @ac-6.3 @ac-9.6
  Scenario Outline: A missing role or company uses the subject's fallback form
    Given the Application's <field> is null
    When the Candidate looks at Open in email on the "Referral request"
    Then its subject is the Referral request <form> subject filled with <value>
    And its subject holds no "null", no "undefined" and no empty slot

    Examples:
      | field    | form         | value                          |
      | role     | no-role      | "Northwind Labs"               |
      | company  | no-company   | "Senior Frontend Engineer"     |

  # [assumption] Both slots missing: the Copywriter supplies a subject with no slot; the PRD names only a no-role and a no-company form.
  @sad @ac-6.3 @ac-9.6
  Scenario: A subject with both role and company missing has no empty slot
    Given the Application's role and company are both null
    When the Candidate looks at Open in email on the "Referral request"
    Then its subject is not empty, holds no "null" and no "undefined", and is at most 120 characters

  # [assumption] A role title over 120 characters is treated as no role in the subject, as in the text (AC 3).
  @boundary @ac-6.3
  Scenario: A role title over 120 characters never overflows the subject
    Given the Application's role title is a 130-character title
    When the Candidate looks at Open in email on the "Referral request"
    Then its subject is the Referral request no-role subject filled with "Northwind Labs"
    And its subject is at most 120 characters

  @happy @ac-6.3
  Scenario: Open in email is a plain link, and Eve's code does not open a window or change the page
    When the Candidate follows Open in email on the "Referral request"
    Then the link's destination is the mailto link
    And no script opens a window and no script changes the page location
    And the Candidate stays on the Application detail page

  # ── Too long for a mailto link (AC 6.4) ─────────────────────

  @happy @ac-6.4
  Scenario: An ordinary Introduction at its budget gets a mailto link
    Given the "Introduction" has an ASCII Ready text of exactly 800 characters
    When the Candidate looks at the "Introduction" block
    Then Open in email is offered
    And <copy:C-OM-36> is not shown

  @sad @ac-6.4
  Scenario: A non-ASCII Introduction at its budget is too long for a mailto link
    Given the "Introduction" has a Ready text of exactly 800 characters, nearly all non-ASCII letters, whose mailto link would measure more than 2,000 characters after encoding
    When the Candidate looks at the "Introduction" block
    Then Open in email is not offered
    And <copy:C-OM-36> is shown beside Copy
    And Copy still puts the whole Ready text on the clipboard

  @boundary @ac-6.4
  Scenario Outline: A link exactly at the safe length is offered and one character over is not
    Given the "Introduction" has a Ready text whose mailto link measures <length> characters after encoding
    When the Candidate looks at the "Introduction" block
    Then <result>

    Examples:
      | length | result                                                                |
      | 2000   | Open in email is offered and <copy:C-OM-36> is not shown              |
      | 2001   | Open in email is not offered and <copy:C-OM-36> is shown beside Copy  |

  # [manual] Behaviour depends on the Candidate's machine; Copy sits beside the link in every case.
  @manual @boundary @ac-6.3
  Scenario: With no email app installed, following the link does nothing visible and Copy is still beside it
    Given the Candidate's computer has no application registered for mailto links
    When the Candidate follows Open in email on the "Referral request"
    Then nothing visible happens
    And Copy is shown beside Open in email on the "Referral request" block

  # ══════════════════════════════════════════════════════════════
  Rule: Copy and Open in email wait while the Reader's name is unsaved
  # ══════════════════════════════════════════════════════════════
  # Decision G3: the greeting is built from the saved name, so a name typed but not saved would copy a greeting the
  # Candidate does not expect. The Ready text stays visible. Write still works (outreach-reader-name.feature).

  @sad @decision-g3
  Scenario Outline: With the field set to <typed> and "Amara Okafor" saved, Copy and Open in email wait
    Given the "Referral request" has the saved Reader name "Amara Okafor"
    When the Candidate sets the Reader name field of the "Referral request" to <typed> and does not save it
    Then the "Referral request" block shows <copy:outreach.name.unsaved>
    And Copy and Open in email are shown but cannot be used
    And using Copy puts nothing on the clipboard
    And the Ready text is still shown

    Examples:
      | typed                   |
      | "Dana Whitfield"        |
      | "Amara"                 |
      | "" (an empty field)     |

  @happy @ac-5.4 @decision-g3
  Scenario: Saving the name ends the wait and the copied greeting uses the saved name
    Given the "Referral request" has the saved Reader name "Amara Okafor"
    And the Candidate typed "Dana Whitfield" in the Reader name field of the "Referral request" and did not save it
    When the Candidate saves the Reader name "Dana Whitfield" for the "Referral request"
    Then <copy:outreach.name.unsaved> is not shown
    And Copy and Open in email can be used
    And the clipboard text after Copy starts with the line "Hi Dana Whitfield,"
    And the mailto body starts with the line "Hi Dana Whitfield,"

  @boundary @decision-g3
  Scenario: Typing the saved name back ends the wait without a save
    Given the "Referral request" has the saved Reader name "Amara Okafor"
    And the Candidate typed "Dana Whitfield" in the Reader name field of the "Referral request" and did not save it
    When the Candidate types "Amara Okafor" in the Reader name field of the "Referral request"
    Then <copy:outreach.name.unsaved> is not shown
    And Copy and Open in email can be used
    And the clipboard text after Copy is exactly the referral text

  @sad @ac-5.2 @decision-g3
  Scenario: A name that is refused is not saved, so Copy and Open in email keep waiting
    Given the "Referral request" has the saved Reader name "Amara Okafor"
    When the Candidate types "Amara2" in the Reader name field of the "Referral request" and uses Save name
    Then the field error <copy:C-OM-37> is shown beside the Reader name field
    And Copy and Open in email are shown but cannot be used
    And the stored Reader name is still "Amara Okafor"

  @boundary @decision-g3 @decision-g2
  Scenario: The wait belongs to one Kind and survives switching tabs
    Given the "Referral request" has the saved Reader name "Amara Okafor"
    And the "Introduction" has a Ready text and no Reader name
    And the Candidate typed "Dana Whitfield" in the Reader name field of the "Referral request" and did not save it
    When the Candidate selects the "Introduction" tab
    Then Copy and Open in email can be used on the "Introduction"
    And when the Candidate selects the "Referral request" tab again the field still holds "Dana Whitfield" and Copy and Open in email still wait

  # ══════════════════════════════════════════════════════════════
  Rule: The first failed sentence of a blocked Run is never copied or put in an email
  # ══════════════════════════════════════════════════════════════

  @sad @ac-1.5 @ac-6.1 @ac-6.3 @ac-11.4
  Scenario: With an earlier Ready text and a blocked Run, Copy and Open in email carry the text only
    Given the "Referral request" has a Run that ended "blocked" with the first failed sentence "I built the merchant dashboard in Angular."
    When the Candidate uses Copy on the "Referral request"
    And the Candidate looks at Open in email on the "Referral request"
    Then the clipboard text is exactly the referral text
    And the mailto link's body is exactly the referral text
    And neither the clipboard text, nor the mailto body, nor the mailto subject holds "Angular"

  @sad @ac-11.4 @ac-11.5
  Scenario: With no Ready text and a blocked Run, nothing in the block can be copied or opened in email
    Given the "Application note" has no Ready text and a Run that ended "blocked" with the first failed sentence "I built the merchant dashboard in Angular."
    When the Candidate selects the "Application note" tab
    Then the block shows the quoted sentence "I built the merchant dashboard in Angular."
    And the block offers no Copy action and no Open in email link
    And no action of the block puts the quoted sentence on the clipboard or in a mailto link

  # ══════════════════════════════════════════════════════════════
  Rule: Copy and Open in email send nothing and call nothing
  # ══════════════════════════════════════════════════════════════

  @happy @ac-6.5 @ac-10.6
  Scenario Outline: <action> causes no request from the web app and no model call
    Given a spy records every fetch, XHR and beacon from the web app
    When the Candidate uses <action> on the "Referral request"
    Then the spy recorded no request to the api or any other host
    And there was no model call

    Examples:
      | action                                  |
      | Copy                                    |
      | Open in email (following the link)      |

  @happy @ac-6.6
  Scenario: Eve sends no message and adds no outbound request apart from the model gateway
    Given the Candidate writes the "Referral request", copies it and follows its Open in email link
    When the day's notification emails and the daily summary are built
    Then Eve sent no email and no LinkedIn message
    And no notification email and no daily summary holds an Outreach Message or a mention that one exists
    And the only outbound HTTP requests the api made for the Run were the model gateway's generation call and at most one meaning-check call

  @happy @ac-6.7
  Scenario Outline: Copy and Open in email work with the Ready text while <situation>
    Given <situation>
    When the Candidate uses Copy on the "Referral request"
    And the Candidate looks at Open in email on the "Referral request"
    Then the clipboard text is exactly the referral text
    And the mailto link's body is exactly the referral text

    Examples:
      | situation                                                    |
      | a Run is in flight for the "Referral request"                |
      | the global pause is on                                       |
      | the cost-ceiling pause is on                                 |

  @happy @ac-6.5 @ac-9.4
  Scenario: Copying records nothing
    Given the stored outreach record of the "Referral request" is recorded
    When the Candidate uses Copy on the "Referral request" and follows its Open in email link
    Then the stored outreach record is unchanged
    And no copy count, no copied date and no sent mark exists for the "Referral request"

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1 (5 Rules)
# Total scenarios:   26  (outlines counted once; 25 automated, 1 @manual)
# Path coverage:     happy, sad, boundary
# Gaps:              None for AC 6.1 to 6.7 and decision G3. Whether an invalid name typed in the field also waits is
#                    asserted (the name is unsaved); the PRD is silent on it (see the TL;DR of this folder).
# ─────────────────────────────────────────────────────────────────────
