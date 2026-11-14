# Source: EPIC-0009 prd.md, user stories 4, 5; acceptance criteria AC-9 to AC-12, AC-17. Owner decision on PRD Q3
#   (Designer): one view-level line directly under the tabs. Layout and link behaviour: design-spec.md S3.
#
# Copy slot keys (design-spec.md):
#   C-EH-HIRING-LINE            Always-visible lead line under the tabs, in every links-section state.
#   C-EH-HIRING-WHY-TRIGGER-SR  Accessible name of the view's one (i) trigger; starts with "Why".
#   C-EH-HIRING-WHY-TITLE       Title that labels the popover.
#   C-EH-HIRING-WHY-REASON      Why: LinkedIn's terms restrict automated access, so Eve makes no request to linkedin.com.
#   C-EH-HIRING-WHY-WAYS        Lead-in for the three ways.
#   C-EH-HIRING-WHY-LINKS       Item 1: search links open in your own browser.      Link C-EH-HIRING-WHY-LINKS-GO -> "Hiring search links".
#   C-EH-HIRING-WHY-CHECK       Item 2: paste the employer's application link.      Link C-EH-HIRING-WHY-CHECK-GO -> "Check this job".
#   C-EH-HIRING-WHY-FEEDS       Item 3: Google Alerts snippets, read four times a day after you record permitted use,
#                               incomplete and not vetted.                          Link C-EH-HIRING-WHY-FEEDS-GO -> "Hiring Alert feeds".
#   C-EH-POPOVER-CLOSE          Accessible name of the popover's close button.
# Existing strings unchanged byte for byte: every C-HP-* string in hiring-copy.ts and every stackPostsCopy string.
#
# Links-section states (EPIC-0007 useHiringSearchLinks): loading (Job criteria or hint terms still loading),
#   error (Job criteria or hint terms failed), no Role family (her only target Role family is Other), ready.
# Candidate: "ada@example.com" (Operator), signed in, targets Frontend and Backend unless a scenario says otherwise.

Feature: The Hiring view explains that Eve can't read LinkedIn and how to find hiring posts anyway
  As a Candidate
  I want the Hiring view to explain why Eve doesn't show LinkedIn posts and what I can do instead
  So that I know why matching posts don't appear automatically and can still find them

  Background:
    Given "ada@example.com" is signed in

  # ── Happy path ──────────────────────────────────────────────

  @happy @ac-9
  Scenario Outline: The lead line shows in every state of the Hiring search links section
    Given the Hiring search links section will be in the <state> state
    When she opens "/stack-posts?view=hiring"
    Then the text of C-EH-HIRING-LINE is shown directly under the view tabs, before the "Hiring search links" section
    And the text of C-EH-HIRING-LINE appears exactly once on the page
    And the Hiring search links section shows its <state> state

    Examples:
      | state          |
      | loading        |
      | error          |
      | no Role family |
      | ready          |

  @happy @ac-9
  Scenario: The lead line stays when the links section moves from error to ready after Retry
    Given Job criteria will fail to load once and then succeed
    And she has opened "/stack-posts?view=hiring" and the links section shows its error state
    When she activates the links section's retry action
    Then the links section shows its ready state
    And the text of C-EH-HIRING-LINE is still shown exactly once under the tabs

  @happy @ac-9 @ac-12
  Scenario: The C-HP-HINT note still renders only in the ready state, unchanged
    Given the Hiring search links section will be in the ready state
    When she opens "/stack-posts?view=hiring"
    Then the C-HP-HINT note shows "Search hints for LinkedIn and Google. Results will include posts that don't fit. Eve can't check pay, hours or sponsorship from a search or post."
    And the text of C-EH-HIRING-LINE is shown outside that note

  @happy @ac-10
  Scenario: The Hiring view has exactly one (i) trigger for the explanation
    When she opens "/stack-posts?view=hiring"
    Then the Hiring view contains exactly one button whose name is the text of C-EH-HIRING-WHY-TRIGGER-SR
    And that name starts with "Why"
    And the button follows the text of C-EH-HIRING-LINE in reading order
    And the button reports that it is collapsed

  @happy @ac-10
  Scenario: The popover covers the reason and all three ways
    Given she is on "/stack-posts?view=hiring"
    When she activates the button named by C-EH-HIRING-WHY-TRIGGER-SR
    Then content labelled by the text of C-EH-HIRING-WHY-TITLE opens
    And it shows C-EH-HIRING-WHY-REASON, then C-EH-HIRING-WHY-WAYS
    And it then lists, in order, C-EH-HIRING-WHY-LINKS, C-EH-HIRING-WHY-CHECK and C-EH-HIRING-WHY-FEEDS
    And the button reports that it is expanded

  @happy @ac-10
  Scenario: The Hiring Alert feeds point names the permitted-use record
    Given she has opened the popover labelled by C-EH-HIRING-WHY-TITLE
    Then the C-EH-HIRING-WHY-FEEDS item says that Eve reads the feeds only after she records permitted use
    And it says the snippets are incomplete and not vetted by Eve

  @happy @ac-11
  Scenario Outline: Each "Go to" link closes the popover and moves focus to its section heading
    Given she is on "/stack-posts?view=hiring&family=backend"
    And she has opened the popover labelled by C-EH-HIRING-WHY-TITLE
    When she activates the link named by <link key>
    Then the popover is closed
    And focus is on the "<heading>" section heading
    And the "<heading>" section is scrolled into view
    And the page URL is still "/stack-posts?view=hiring&family=backend"

    Examples:
      | link key                  | heading             |
      | C-EH-HIRING-WHY-LINKS-GO  | Hiring search links |
      | C-EH-HIRING-WHY-CHECK-GO  | Check this job      |
      | C-EH-HIRING-WHY-FEEDS-GO  | Hiring Alert feeds  |

  @happy @ac-11
  Scenario: A "Go to" link works by keyboard
    Given she is on "/stack-posts?view=hiring"
    And she has opened the popover with Enter on the button named by C-EH-HIRING-WHY-TRIGGER-SR
    When she presses Tab until the link named by C-EH-HIRING-WHY-CHECK-GO has focus
    And she presses Enter
    Then the popover is closed
    And focus is on the "Check this job" section heading
    And the page URL still contains "view=hiring"

  @happy @ac-11
  Scenario: A "Go to" link works when the links section is loading
    Given the Hiring search links section will be in the loading state
    And she is on "/stack-posts?view=hiring"
    And she has opened the popover labelled by C-EH-HIRING-WHY-TITLE
    When she activates the link named by C-EH-HIRING-WHY-CHECK-GO
    Then focus is on the "Check this job" section heading

  @happy @ac-12
  Scenario: The Stack posts view renders no new help
    When she opens "/stack-posts"
    Then the Stack posts view is shown
    And the text of C-EH-HIRING-LINE is not shown
    And no button named by C-EH-HIRING-WHY-TRIGGER-SR is shown

  @happy @ac-12
  Scenario: Switching from Hiring back to Stack posts removes the lead line and closes the popover
    Given she is on "/stack-posts?view=hiring"
    And she has opened the popover labelled by C-EH-HIRING-WHY-TITLE
    When she chooses the "Stack posts" view
    Then the popover is closed
    And the text of C-EH-HIRING-LINE is not shown

  # ── Sad path ────────────────────────────────────────────────

  @sad @ac-17
  Scenario: Opening the popover and following its links makes no request to linkedin.com or google.com
    Given every browser request is recorded
    And she is on "/stack-posts?view=hiring"
    When she opens the popover labelled by C-EH-HIRING-WHY-TITLE
    And she activates the link named by C-EH-HIRING-WHY-LINKS-GO
    Then zero browser requests went to a linkedin.com host
    And zero browser requests went to a google.com host

  @sad @ac-17
  Scenario: Opening and closing the popover makes no network request at all
    Given she is on "/stack-posts?view=hiring" and every query on the page has settled
    And every browser request from now on is recorded
    When she opens the popover labelled by C-EH-HIRING-WHY-TITLE
    And she closes it with the button named by C-EH-POPOVER-CLOSE
    Then zero browser requests were made
    And the api made zero outbound requests

  @sad @ac-17
  Scenario: The popover's in-page links do not leave the page
    Given she has opened the popover labelled by C-EH-HIRING-WHY-TITLE
    Then each of the links named by C-EH-HIRING-WHY-LINKS-GO, C-EH-HIRING-WHY-CHECK-GO and C-EH-HIRING-WHY-FEEDS-GO points to a section on the same page
    And the popover contains no link to an external host

  # ── Validation ──────────────────────────────────────────────

  @validation @ac-12
  Scenario: Existing Hiring view strings are byte-for-byte unchanged
    Given the candidate's hiring-copy.ts and the Stack posts copy file
    When every C-HP-* string and every stackPostsCopy string is compared with origin/main 91109b4
    Then each compared string is identical byte for byte
    And the new strings are present only under C-EH-HIRING-* and C-EH-POPOVER-CLOSE keys

  # ── Boundary ────────────────────────────────────────────────

  @boundary @ac-11
  Scenario: The family in the URL is kept after following a "Go to" link
    Given she targets Frontend and Backend
    And she is on "/stack-posts?view=hiring&family=frontend"
    And she has opened the popover labelled by C-EH-HIRING-WHY-TITLE
    When she activates the link named by C-EH-HIRING-WHY-FEEDS-GO
    Then the page URL is still "/stack-posts?view=hiring&family=frontend"
    And the Role family control still shows Frontend

  @boundary @ac-11
  Scenario: Following a "Go to" link adds no history entry
    Given she opened "/stack-posts?view=hiring" from the dashboard
    And she has followed the link named by C-EH-HIRING-WHY-CHECK-GO
    When she uses the browser back control
    Then she is on the dashboard

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-10
  Scenario: Opening the popover twice shows one popover
    Given she is on "/stack-posts?view=hiring"
    When she activates the button named by C-EH-HIRING-WHY-TRIGGER-SR, closes the popover and activates the button again
    Then exactly one popover labelled by C-EH-HIRING-WHY-TITLE is present
    And the button reports that it is expanded

  # ── Empty state ─────────────────────────────────────────────

  @empty @ac-9
  Scenario: A Candidate with no Hiring Alert feeds and no recorded permitted use still sees the explanation
    Given she has not recorded permitted use for Hiring Alert feeds
    And she has no Hiring Alert feeds
    When she opens "/stack-posts?view=hiring"
    Then the text of C-EH-HIRING-LINE is shown
    And the existing Hiring posts empty state "Hiring posts start after you record permitted use" is shown unchanged

  # ── Permission ──────────────────────────────────────────────

  @permission @ac-9
  Scenario: An invited Candidate sees the same explanation
    Given "bola@example.com" (invited, finished Onboarding) is signed in instead
    When she opens "/stack-posts?view=hiring"
    Then the text of C-EH-HIRING-LINE is shown
    And exactly one button named by C-EH-HIRING-WHY-TRIGGER-SR is shown

  # ── Concurrent / race ───────────────────────────────────────
  # Not applicable: the explanation is static text and needs no data.

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   20  (20 automated, 0 @manual)
# Path coverage:     happy, sad, validation, boundary, duplicate, empty-state, permission; concurrent noted
# Gaps:              None for AC-9 to AC-12, AC-17
# ─────────────────────────────────────────────────────────────────────
