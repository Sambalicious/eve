# r1: blocked runs quote the first failed sentence; gaps G1 to G12 closed
# Source: EPIC-0014 prd.r1.md, user stories 1, 2, 3, 8; AC 1.1 to 1.5, AC 4.1, the AC 8 state table (Not written,
#         Ready, Unavailable), AC 13.1, AC 13.2, and the orchestrator decisions G2 (tabs), G9 (the count is
#         informational) and G10 (no phone jump link). The other AC 8 states live where their behaviour is specified:
#           Writing (AC 7.5), Ready with notice (AC 7.3), Not written with notice (AC 7.3, AC 10.2) and
#           Stale (AC 7.8) are in outreach-write-again.feature and outreach-availability.feature.
#           Unavailable (details deleted) is in outreach-availability.feature (AC 1.2).
#           The first failed sentence of a blocked Run is in outreach-blocked-quote.feature.
#
# Glossary (applies to every step):
# - "Kind": referral_request, introduction or application_note. Display names: "Referral request",
#   "Introduction", "Application note". Total budgets: 600, 800, 500 characters.
# - "the Outreach section": the labelled region on the Application detail page. It is a tablist of three tabs, one
#   per Kind (decision G2: tabs, not three stacked panels). "block": the panel of one Kind. Only the selected tab's
#   block is shown. A step that names a block reads it with that Kind's tab selected. When the page opens, the
#   "Referral request" tab is selected.
# - "Ready text": the stored text for one Kind on one Application that passed every check.
# - <copy:C-OM-n>: the Copywriter's final string for that copy ID (PRD section 11). No wording is asserted here.
# - "the character count": the figure beside the text, "{n} of {max} characters" in the Copywriter's format.
# - "Application detail snapshot": every field the Application detail page and the Applications board show
#   for one Application, compared before and after.
# - "the sentence field": the nullable plain-text field of the outreach read that carries the first failed sentence
#   of a blocked Run (the Architect names it).

Feature: Outreach section on the Application detail page
  As a Candidate
  I want one Outreach section with a tab for each kind of text
  So that I can find, read and copy a text from the page where the company, role and documents already are

  Background:
    Given the Candidate "sam@example.com" is signed in
    And Career Profile version 1 is approved
    And Anthropic is approved and the server's API key is configured
    And automation is running
    And the Candidate has the Application "Senior Frontend Engineer" at "Northwind Labs" in state "documents_ready"

  # ── Happy path: placement and order (AC 1.1, decision G2) ───

  @happy @ac-1.1
  Scenario: The detail page has one labelled Outreach section with a tablist of three tabs in a fixed order
    When the Candidate opens the Northwind Labs Application detail page
    Then exactly one region labelled <copy:outreach.section.title> is shown
    And it holds one tablist of three tabs, in this order: "Referral request", "Introduction", "Application note"
    And the "Referral request" tab is selected and only its block is shown
    And the "Introduction" and "Application note" blocks are not shown

  @boundary @ac-1.1
  Scenario: The tab order does not change once texts exist
    Given the Application has a Ready text for "Application note" only
    When the Candidate opens the Northwind Labs Application detail page
    Then the Outreach section holds three tabs, in this order: "Referral request", "Introduction", "Application note"

  @happy @ac-1.1 @ac-1.4
  Scenario Outline: Selecting a tab shows that Kind's block and hides the others
    When the Candidate opens the Northwind Labs Application detail page
    And the Candidate selects the "<kind>" tab
    Then only the "<kind>" block is shown
    And the "<kind>" block shows its one-line purpose <purpose>

    Examples:
      | kind             | purpose                               |
      | Introduction     | <copy:outreach.introduction.purpose>  |
      | Application note | <copy:outreach.note.purpose>          |

  # ── Happy path: block contents (AC 1.4, AC 8 "Not written") ─

  @happy @ac-1.4
  Scenario Outline: A block with no Ready text shows its purpose, the Reader name field and Write
    When the Candidate opens the Northwind Labs Application detail page
    And the Candidate selects the "<kind>" tab
    Then the "<kind>" block shows its one-line purpose <purpose>
    And the "<kind>" block shows a Reader name field labelled <copy:outreach.name.label>, empty
    And the "<kind>" block shows a "Write" action

    Examples:
      | kind             | purpose                               |
      | Referral request | <copy:outreach.referral.purpose>      |
      | Introduction     | <copy:outreach.introduction.purpose>  |
      | Application note | <copy:outreach.note.purpose>          |

  @happy @ac-1.4
  Scenario: A block with no Ready text offers no text, count, version, date, Copy or Open in email
    When the Candidate opens the Northwind Labs Application detail page
    Then the "Referral request" block shows no text, no character count, no profile version and no written date
    And the "Referral request" block offers no Copy action and no Open in email link
    And the "Referral request" block offers "Write" and not "Write again"

  @happy @ac-1.4
  Scenario Outline: A block with a Ready text shows everything the Candidate needs to use it
    Given the "<kind>" block has a Ready text of 420 characters written from Career Profile version 1 on 2026-11-09
    When the Candidate opens the Northwind Labs Application detail page
    And the Candidate selects the "<kind>" tab
    Then the "<kind>" block shows the Ready text as selectable plain text
    And the "<kind>" block shows "Profile version 1", the written date 2026-11-09 and the character count "420 of <budget> characters"
    And the "<kind>" block offers "Write again", "Copy", "Open in email" and the Reader name field, and does not offer "Write"

    Examples:
      | kind             | budget |
      | Referral request | 600    |
      | Introduction     | 800    |
      | Application note | 500    |

  # ── The count is informational (decision G9) ────────────────

  @happy @ac-1.4 @ac-4.1 @decision-g9
  Scenario Outline: The character count is a plain figure with no warning about LinkedIn or any form field's own limit
    Given the "<kind>" block has a Ready text of exactly <budget> characters
    When the Candidate opens the Northwind Labs Application detail page
    And the Candidate selects the "<kind>" tab
    Then the "<kind>" block shows the character count "<budget> of <budget> characters"
    And the "<kind>" block shows no warning, note or link about LinkedIn's limits, an email limit or a form field's limit
    And the "<kind>" block offers "Copy" and "Open in email" as for any other length

    Examples:
      | kind             | budget |
      | Referral request | 600    |
      | Introduction     | 800    |
      | Application note | 500    |

  # ── Plain text (AC 1.5) ─────────────────────────────────────

  @happy @ac-1.5
  Scenario: A Ready text is shown literally as plain text, not as markup
    Given the "Application note" block has the Ready text "I built Q&A tooling and R&D dashboards at Brightwave Ltd."
    When the Candidate opens the Northwind Labs Application detail page
    And the Candidate selects the "Application note" tab
    Then the "Application note" block shows exactly "I built Q&A tooling and R&D dashboards at Brightwave Ltd."
    And the text is returned by the outreach read as a plain string with no markup and no Markdown

  @happy @ac-1.5 @ac-2.4 @ac-7.10
  Scenario: A blocked Kind's first failed sentence has its own field and is never part of the text field
    Given the "Referral request" has the Ready text T1 and a Run that ended "blocked" with the first failed sentence "I built the merchant dashboard in Angular."
    And the "Introduction" has a Run that ended "provider_error" and no Ready text
    When the Candidate reads the three outreach texts
    Then the "Referral request" entry holds T1 unchanged in its text field and the sentence "I built the merchant dashboard in Angular." in its sentence field as a plain string
    And the "Introduction" entry holds a null sentence field
    And the "Application note" entry holds a null sentence field
    And no entry holds any other removed sentence

  # ── Nothing new in the product shell (AC 1.3, decision G10) ─

  @happy @ac-1.3
  Scenario: The navigation, the Applications board and Home are the same with and without texts
    Given the Application detail snapshot, the navigation items, the Applications board and Home are recorded
    When the Candidate writes a "Referral request", an "Introduction" and an "Application note" for the Application
    Then the navigation lists the same items
    And the Applications board shows the same columns, the same badges and the same card for the Application
    And Home shows the same content

  @happy @ac-1.3 @decision-g10
  Scenario: At 375px the page has no jump link to the Outreach section
    Given the viewport is 375px wide
    When the Candidate opens the Northwind Labs Application detail page
    Then the page header and the page navigation hold no link, button or anchor that jumps to the Outreach section
    And the Outreach section is reached by scrolling, after the sections above it

  @happy @ac-1.3
  Scenario: The Documents page is unchanged by Ready texts
    Given the Documents page for the Application is recorded
    When the Candidate writes an "Introduction" for the Application
    Then the Documents page shows the same documents, statuses and badges

  # ── Unchanged behaviour elsewhere (AC 13.1, AC 13.2) ────────

  @happy @ac-13.1
  Scenario: Tailored Documents still block a cover letter line that names the company
    Given the next document generation writes the cover letter line "I admire Northwind Labs" citing no fact
    When the Candidate generates Tailored Documents for the Northwind Labs Application
    Then the Application state is "documents_blocked"
    And the validator's reason for the cover letter is "names_target"

  @happy @ac-13.1
  Scenario: Writing a text does not change the Documents page, the document statuses or the blocked-claim alert
    Given the Application is in state "documents_blocked" with the blocked-claim alert shown
    When the Candidate writes a "Referral request" for the Application
    Then the blocked-claim alert shows the same title, reason, terms and claim as before
    And the document status badges are unchanged

  @happy @ac-13.2
  Scenario: The Application summary and detail responses carry no outreach field
    Given the Application has a Ready text for each of the three Kinds
    And the "Introduction" has a Run that ended "blocked" with the first failed sentence "I built the merchant dashboard in Angular."
    When the Candidate requests the Application's summary and its detail
    Then both responses hold exactly the fields they hold for an Application with no Ready texts
    And neither response holds the sentence "I built the merchant dashboard in Angular."
    And the outreach texts and the sentence are read only through the outreach read

  # ── Boundary: stale tabs after a deploy (AC 13.2) ───────────

  @sad @ac-13.2
  Scenario: An older web page keeps working against a newer api
    Given the web app was loaded before the outreach routes existed
    When the older web app requests the Application detail and the Applications list
    Then both requests succeed and show the same content as before

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   16  (outlines counted once; 16 automated, 0 @manual)
# Path coverage:     happy, sad (deploy window), boundary (tab order), empty-state (Not written)
# Gaps:              None for AC 1.1, 1.3, 1.4, 1.5, 13.1, 13.2 and decisions G2, G9, G10. AC 1.2 and the other
#                    AC 8 states are in outreach-availability.feature and outreach-write-again.feature.
# ─────────────────────────────────────────────────────────────────────
