# Source: EPIC-0007 prd.md — User stories 2, 5; Acceptance criteria 1.1-1.4 (plus 3.7 entry, 6.5 tenancy, D3)
# Ship order (owner decision D3): Phase 2, then Phase 1, then Phase 3. The view frame (AC 1.1-1.3)
#   ships with whichever phase lands first, so frame scenarios carry both @phase1 and @phase2.
# r1: displayed copy follows ../copy-deck.md. Steps name the deck key and quote the deck text where
#   the deck fixes it. Section names "Hiring search links", "Check this job", "Hiring Alert feeds" and
#   "Hiring posts" are the deck's fixed strings. Scenarios changed in r1 carry @r1.
# r3 (QA-P1-R-03): the current build has Phases 1 and 2 shipped. "Phase 2 shipped alone" can no longer be
#   reached, so its rows and its scenario are removed, not kept as historical: HV:97 row "Phase 2", the
#   scenario "With Phase 2 shipped alone the Hiring view shows the solo help text and no links section", and
#   the two "Phase 2" rows of the help-text rule Outline. The rule stays: C-HP-CHECK-HELP while C-HP-HINT is
#   rendered, C-HP-CHECK-HELP-SOLO otherwise. (D10) A "Check this job" paste shows the success toast only for a
#   posting visible for the Candidate; a hidden one shows the EPIC-0006 B7 line (check-this-job.feature).
#   Scenarios changed in r3 carry @r3.
# r4 (D14, design-spec.r2.md H6b): the permitted-use save is a Hiring view write; it joins the CSRF and
#   success-toast Outlines (Phase 3 rows only). Changed scenarios carry @r4.
# r5 (QA-P3-T-01): the current build has Phases 1, 2 and 3 shipped. "Phases 2 and 1 shipped, Phase 3 not"
#   can no longer be reached, so its specs are removed, as r3 removed Phase 2 alone: the Outline "A phase that
#   has not shipped shows nothing, not a placeholder" (its no-placeholder check moves into the four-sections
#   scenario) and the two "Phases 2 and 1" rows of the help-text rule Outline. Givens that say "Phases 1 and 2
#   have shipped" without "only" still hold and are unchanged. Changed scenarios carry @r5.
# Candidates: "ada@example.com" is the Operator; "bola@example.com" is an invited Candidate who
#   finished Onboarding. Each has their own Job criteria, target Role families and Job Preferences.

Feature: Hiring view on the Stack posts page
  As a Candidate
  I want a separate Hiring view next to my Stack posts
  So that I can work on hiring announcements without mixing them into my practitioner reading list

  # ── Happy path: view selection (AC 1.1) ─────────────────────

  @happy @phase1 @phase2 @ac-1.1 @r1
  Scenario: The Stack posts page offers two views, "Stack posts" and "Hiring"
    Given "ada@example.com" is signed in
    When she opens the Stack posts page
    Then the page offers a view choice named "Stack posts views" with the labels "Stack posts" (C-HP-VIEW-STACK) and "Hiring" (C-HP-VIEW-HIRING), in that order
    And the "Stack posts" view is selected

  @happy @phase1 @phase2 @ac-1.1
  Scenario: Choosing "Hiring" puts the view in the page URL
    Given "ada@example.com" is signed in and on the Stack posts page
    When she chooses the "Hiring" view
    Then the page URL carries the view value "hiring"
    And the Hiring view is shown

  @happy @phase1 @phase2 @ac-1.1
  Scenario: Opening the page URL with the hiring view shows the Hiring view directly
    Given "ada@example.com" is signed in
    When she opens the Stack posts page URL with view "hiring"
    Then the Hiring view is shown
    And the "Hiring" view choice is marked as selected

  @happy @phase1 @phase2 @ac-1.1
  Scenario: The view choice is not saved
    Given "ada@example.com" is signed in
    And she has chosen the "Hiring" view
    When she opens the Stack posts page from the sidebar entry in a new tab
    Then the "Stack posts" view is shown
    And no setting or database row records her view choice

  @happy @phase1 @phase2 @ac-1.1
  Scenario: The browser back control returns from the Hiring view to the Stack posts view
    Given "ada@example.com" opened the Stack posts page and then chose the "Hiring" view
    When she uses the browser back control
    Then the "Stack posts" view is shown

  @happy @phase1 @phase2 @ac-1.1
  Scenario: The sidebar entry is unchanged
    Given "ada@example.com" is signed in
    When she looks at the sidebar
    Then there is one "Stack posts" entry in the same place, with the same icon, as before EPIC-0007
    And the sidebar has no separate "Hiring" entry

  @happy @phase1 @phase2 @ac-1.1
  Scenario: The "Stack posts" view is unchanged by EPIC-0007
    Given "ada@example.com" has frameworks "React" and technologies "TypeScript"
    And she has a registered Alert feed labelled "React posts"
    When she opens the Stack posts page with no view value
    Then the page shows the EPIC-0005 sections "Search links", "Alert feeds" and "Posts" in that order
    And its search links are exactly the links EPIC-0005 builds for "React" and "TypeScript"
    And no Hiring section is shown in this view

  # ── Validation: view value (AC 1.1) ─────────────────────────

  @validation @phase1 @phase2 @ac-1.1
  Scenario Outline: A missing, empty or unknown view value shows the "Stack posts" view
    Given "ada@example.com" is signed in
    When she opens the Stack posts page URL with view <value>
    Then the "Stack posts" view is shown
    And no error is shown

    Examples:
      | value                  |
      | absent                 |
      | ""                     |
      | "stack"                |
      | "jobs"                 |
      | "HIRING"               |
      | "hiring "              |
      | "<script>x</script>"   |

  # ── Sections and phase gating (AC 1.2, D3) ──────────────────

  @happy @phase1 @phase2 @phase3 @ac-1.2 @r5
  Scenario: With all three phases shipped the Hiring view shows exactly four sections in order
    Given Phases 1, 2 and 3 have shipped
    And "ada@example.com" is signed in
    When she opens the Hiring view
    Then the sections shown are exactly, in order, "Hiring search links", "Check this job", "Hiring Alert feeds" and "Hiring posts"
    And no "coming soon" or placeholder text is shown

  # ── Permission (AC 1.3) ─────────────────────────────────────

  @permission @phase1 @phase2 @ac-1.3
  Scenario: A visitor who is not signed in cannot open the Hiring view
    Given nobody is signed in
    When the visitor opens the Stack posts page URL with view "hiring"
    Then the visitor is sent to sign in
    And no Hiring view data is shown

  @permission @phase1 @phase2 @ac-1.3
  Scenario: An expired session is sent to sign in again from the Hiring view
    Given "ada@example.com" signed in and her session has expired
    When she opens the Hiring view
    Then she is sent to sign in again
    And after signing in she returns to the Stack posts page with view "hiring"

  @permission @phase1 @phase2 @ac-1.3
  Scenario: Reading Hiring view data without a session is refused
    Given nobody is signed in
    When a client requests the data the Hiring view loads
    Then the request is refused with code "unauthenticated" and message "Sign in to continue."
    And no Candidate data is returned

  @permission @phase2 @phase3 @ac-1.3 @ac-6.6 @r4
  Scenario Outline: Every write from the Hiring view without a valid CSRF token is refused and changes nothing
    Given "ada@example.com" is signed in
    When the client sends <write> from the Hiring view without a valid CSRF token
    Then the request is refused with code "csrf_invalid" and message "The request is missing a valid CSRF token."
    And no row is created, changed or deleted

    Examples:
      | write                                  |
      | a "Check this job" paste               |
      | a Hiring Alert feed registration       |
      | a Hiring Alert feed removal            |
      | a "Check this job" paste from a row    |
      | a permitted-use save                   |

  @permission @phase2 @phase3 @ac-1.3
  Scenario: A write from the Hiring view without a session is refused before the CSRF check
    Given nobody is signed in
    When a client sends a "Check this job" paste with a valid-looking CSRF token
    Then the request is refused with code "unauthenticated"
    And no posting is stored

  # ── Toasts and errors (AC 1.3) ──────────────────────────────

  @happy @phase2 @phase3 @ac-1.3 @r1 @r3 @r4
  Scenario Outline: A successful write in the Hiring view shows a success toast
    Given "ada@example.com" is signed in and on the Hiring view
    When she completes <write> successfully
    Then a success toast is shown with <copy>

    Examples:
      | write                                                                                   | copy                                              |
      | a "Check this job" paste of a new posting visible for her (dated, target family, at or above her seniority setting) | the existing paste success message |
      | a Hiring Alert feed registration       | "Hiring Alert feed added." (C-HP-FEED-ADDED)      |
      | a Hiring Alert feed removal            | "Hiring Alert feed removed." (C-HP-REMOVE-DONE)   |
      | a permitted-use save (record or update) | "Permitted use saved." (C-HP-VERIFY-SAVED)       |

  @sad @phase2 @phase3 @ac-1.3
  Scenario Outline: A refused write shows the API error and keeps the input
    Given "ada@example.com" is signed in and on the Hiring view
    And she has typed <input> into <form>
    When the API refuses the submit with a 4xx error
    Then the API's error message is shown
    And <form> still holds <input>

    Examples:
      | form                              | input                                                        |
      | the "Check this job" field        | "not a link"                                                 |
      | the Hiring Alert feed form        | "https://www.google.com/alerts/feeds/123/456" label "Hiring" |

  @sad @phase2 @phase3 @ac-1.3
  Scenario: A network failure on a Hiring view write shows a retry error and keeps the input
    Given "ada@example.com" is on the Hiring view with "https://boards.greenhouse.io/acme/jobs/4012345" in the "Check this job" field
    When the submit fails because the network is unavailable
    Then a retry error is shown
    And the field still holds "https://boards.greenhouse.io/acme/jobs/4012345"

  # ── Accessibility (AC 1.3) ──────────────────────────────────

  @happy @phase1 @phase2 @phase3 @ac-1.3
  Scenario: Every control in the Hiring view is reachable and operable by keyboard alone
    Given Phases 1, 2 and 3 have shipped
    And "ada@example.com" has one registered Hiring Alert feed and one Hiring post
    When she moves through the Hiring view with the keyboard only
    Then she can reach and operate the view choice, the Role family choice, every link, every copy button, the "Check this job" field and submit, the feed form, every remove action, every row "Check this job" control and the paging controls

  @happy @phase1 @phase2 @phase3 @ac-1.3
  Scenario: Every control in the Hiring view has an accessible name
    Given Phases 1, 2 and 3 have shipped
    And "ada@example.com" is on the Hiring view
    When an accessibility audit runs on the view
    Then every control has an accessible name
    And every input has a visible label

  @happy @phase1 @ac-1.3 @r1
  Scenario: A copy button announces success to screen readers
    Given "ada@example.com" is on the Hiring view with at least one hiring group
    When she activates the copy button of a Google Alerts query string
    Then a live region announces "Hiring query copied." (C-HP-LIVE-COPIED)

  @sad @phase1 @ac-1.3 @r1
  Scenario: A copy that the browser refuses is announced as failed, not as copied
    Given "ada@example.com" is on the Hiring view and the browser refuses clipboard access
    When she activates the copy button of a Google Alerts query string
    Then an alert announces "Couldn't copy. The query is selected, so press Ctrl+C or Cmd+C." (C-SP-COPY-ERR)
    And "Hiring query copied." is not announced

  @happy @phase2 @ac-1.3
  Scenario: A field validation error is linked to its field and announced
    Given "ada@example.com" is on the Hiring view
    When she submits an empty "Check this job" field
    Then the error is linked to the field as its description
    And the error is announced to screen readers

  # ── External links (AC 1.3) ─────────────────────────────────

  @happy @phase1 @phase3 @ac-1.3
  Scenario Outline: Every linkedin.com or google.com link in the Hiring view opens in a new tab without opener or referrer
    Given Phases 1 and 3 have shipped
    And "ada@example.com" has one hiring group and one Hiring post
    When she inspects <link>
    Then it opens in a new tab
    And it carries rel "noopener noreferrer"

    Examples:
      | link                                   |
      | the LinkedIn content-search link       |
      | the Google search link                 |
      | the "Open Google Alerts" link          |
      | the Hiring post title link             |

  # ── The search-hint statement (AC 1.4) ──────────────────────

  @happy @phase1 @ac-1.4 @r1
  Scenario: The Hiring view says these are search hints that cannot check pay, hours or sponsorship
    Given Phase 1 has shipped
    And "ada@example.com" targets Frontend and is on the Hiring view
    Then the "Hiring search links" section shows the note "Search hints for LinkedIn and Google. Results will include posts that don't fit. Eve can't check pay, hours or sponsorship from a search or post." (C-HP-HINT)

  @happy @phase1 @phase2 @ac-1.4 @r1
  Scenario: With Phase 2 shipped the statement points to "Check this job"
    Given Phases 1 and 2 have shipped
    And "ada@example.com" targets Frontend and is on the Hiring view
    Then the C-HP-HINT note ends with the link "Paste job links in Check this job" (C-HP-HINT-LINK)
    And the link moves to the "Check this job" section

  @happy @phase1 @phase2 @ac-1.4 @ac-5.1 @r1
  Scenario: With the hint note on screen, "Check this job" shows the short help text
    Given Phases 1 and 2 have shipped
    And "ada@example.com" targets Frontend and is on the Hiring view
    Then the "Check this job" section shows "Paste the employer's application link from the post, not the LinkedIn post link. Eve checks that job with your usual rules." (C-HP-CHECK-HELP)
    And the text of C-HP-CHECK-HELP-SOLO is not shown

  @boundary @phase1 @ac-1.4 @r1
  Scenario Outline: The statement is visible without scrolling past the links
    Given Phase 1 has shipped
    And "ada@example.com" has 40 Job criteria terms, so the Hiring view shows the most hiring groups
    When she opens the Hiring view at a viewport <width>px wide
    Then the C-HP-HINT note is placed before the first hiring group's links
    And she reaches it without scrolling past any hiring link

    Examples:
      | width |
      | 375   |
      | 1280  |

  @empty-state @phase1 @phase2 @ac-1.4 @ac-3.7 @r1
  Scenario: The pay, hours and sponsorship caveat is still shown when the links section shows its empty state
    Given Phases 1 and 2 have shipped
    And "ada@example.com" targets only the Role family Other
    When she opens the Hiring view
    Then the "Hiring search links" section shows its empty state "No role family to search for" (C-HP-NOFAMILY-TITLE)
    And the C-HP-HINT note is not rendered
    And the "Check this job" section shows "Eve can't check pay, hours or sponsorship in a LinkedIn post. Paste the employer's application link from the post, not the post link. Eve checks that job with your usual rules." (C-HP-CHECK-HELP-SOLO)
    And the text of C-HP-CHECK-HELP is not shown

  @boundary @phase1 @phase2 @phase3 @ac-1.4 @r1 @r3 @r5
  Scenario Outline: "Check this job" shows C-HP-CHECK-HELP-SOLO exactly when the C-HP-HINT note is not rendered
    Given Phases 1, 2 and 3 have shipped
    And "ada@example.com" targets <families>
    When she opens the Hiring view
    Then the C-HP-HINT note is <hint>
    And the "Check this job" help text is <help>

    Examples:
      | families          | hint         | help                  |
      | Frontend          | rendered     | C-HP-CHECK-HELP       |
      | Frontend, Backend | rendered     | C-HP-CHECK-HELP       |
      | Other only        | not rendered | C-HP-CHECK-HELP-SOLO  |

  # ── Tenancy ─────────────────────────────────────────────────

  @permission @phase1 @ac-1.1 @ac-2.2
  Scenario: Each Candidate's Hiring view is built from their own settings
    Given "ada@example.com" targets Frontend and has frameworks "React"
    And "bola@example.com" targets Backend and has frameworks "Django"
    When "bola@example.com" opens the Hiring view
    Then her hiring groups contain "Django" and the Backend phrases
    And no link or query string contains "React" or a Frontend phrase

  @permission @phase1 @ac-1.1
  Scenario: A family value in the URL never reveals another Candidate's settings
    Given "ada@example.com" targets Frontend and Fullstack
    And "bola@example.com" targets only Backend
    When "bola@example.com" opens the Hiring view with family "fullstack"
    Then the view uses Backend
    And nothing in the view comes from "ada@example.com"'s Job criteria or Job Preferences

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @phase1 @phase2 @ac-1.1
  Scenario: Two tabs can show different views at the same time
    Given "ada@example.com" has the Stack posts page open in tab A with no view value
    When she opens the Stack posts page with view "hiring" in tab B
    Then tab A still shows the "Stack posts" view
    And tab B shows the Hiring view

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   32  (32 automated, 0 @manual) — 7 are Scenario Outlines (r3: Phase-2-alone scenario removed, was 34;
#                    r5: phase-gating Outline merged into the four-sections scenario, was 33)
# Path coverage:     happy, validation, permission, sad, boundary, empty-state, concurrent
# Gaps:              None. r1: the no-family state shows C-HP-CHECK-HELP-SOLO (r3: Phase 2 alone is unreachable)
#                    (copy-deck SA-2). The PM confirms this satisfies AC 1.4 (copy-deck Conflicts).
# ─────────────────────────────────────────────────────────────────────
