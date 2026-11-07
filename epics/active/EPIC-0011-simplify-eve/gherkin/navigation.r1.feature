# Source: EPIC-0011 prd.r1.md — Before/after map: navigation; OQ-8; AC-3.2, AC-3.2a, AC-3.3, AC-3.7, AC-3.8, AC-6.8.
# r1: aligned to api-contract.md v1.28.0 (list-row fields only on GET /v1/applications; no Outcome delete; Operator-only blocked path) and copy-deck.md labels.
# Shared fixtures (all EPIC-0011 feature files):
#   - "tolu@example.com" is the Operator (role operator). The installation's AI provider is approved.
#   - "bisi@example.com" is an invited non-Operator Candidate with a Career Profile in use.
#   - "new.invitee@example.com" is an invited non-Operator Candidate with no Career Profile.
#   - "Advanced" means the per-user "Advanced: automatic applying" visibility flag [API-C2].
#   - "automatic submission" means the existing `automaticEnabled` control.
# Copy: names fixed by the PRD are quoted exactly. Labels the Designer and Copywriter still choose are
#   written as PENDING-COPY(<meaning>); QA asserts the copy-deck text for them.
#   r1: the "Automatic applying" group items use the copy-deck labels "Check first sends", "Blocked", "Unsure sends",
#   "Form answers" and "Pause and cost" (copy-deck keys nav.item.gate, .blocked, .uncertain, .formAnswers, .pauseCost).
#   "Form answers" and "Pause and cost" are EXACT. The other three are still PENDING-COPY until the owner reviews copy;
#   the page titles match the labels.

Feature: Simplified navigation
  As a user
  I want a short nav that shows the core loop
  So that I can find my way without learning automation concepts

  # ── Happy path ──────────────────────────────────────────────

  @happy @AC-3.2 @OQ-8
  Scenario: With Advanced off the nav shows exactly six items in order
    Given "bisi@example.com" is signed in
    And Advanced is off for her
    And she has no Blocked, unsure-send, same-company or awaiting-review sample Application
    When she opens Home
    Then the nav lists exactly "Home", "Jobs", "Find jobs", "Applications", "Profile", "Settings" in that order
    And the nav shows no group headings

  @happy @AC-3.2a @OQ-8
  Scenario: With Advanced on the nav keeps the six items and adds the "Automatic applying" group
    Given "tolu@example.com" is signed in
    And Advanced is on for him
    When he opens Home
    Then the nav lists "Home", "Jobs", "Find jobs", "Applications", "Profile", "Settings"
    And the nav shows a group "Automatic applying" with items PENDING-COPY("Check first sends"), PENDING-COPY("Blocked"), PENDING-COPY("Unsure sends"), "Form answers" and "Pause and cost"
    And the "Automatic applying" group holds at most 5 items

  @happy @AC-3.2a
  Scenario Outline: Each "Automatic applying" item opens its existing page
    Given "tolu@example.com" is signed in with Advanced on
    When he follows the nav item <item>
    Then the page at "<route>" opens

    Examples:
      | item                          | route       |
      | PENDING-COPY("Check first sends") | /activation |
      | PENDING-COPY("Blocked")           | /blocked    |
      | PENDING-COPY("Unsure sends")      | /uncertain  |
      | "Form answers"                    | /answers    |

  @happy @AC-3.2a @PENDING-COPY
  Scenario: "Pause and cost" opens the Monthly cost and global pause controls
    Given "tolu@example.com" is signed in with Advanced on
    When he follows the nav item "Pause and cost"
    Then the page shows the Monthly cost section and the global pause control
    And both controls show the same values as before the upgrade

  @happy @AC-5.7 @OQ-8
  Scenario Outline: Each default nav item opens its page
    Given "bisi@example.com" is signed in with Advanced off
    When she follows the nav item "<item>"
    Then the page at "<route>" opens

    Examples:
      | item         | route         |
      | Home         | /dashboard    |
      | Jobs         | /postings     |
      | Find jobs    | the Find jobs screen |
      | Applications | /applications |
      | Profile      | /profile      |
      | Settings     | /settings     |

  @happy @AC-6.8 @OQ-8
  Scenario Outline: Documents, Job Sources, Stack posts and Existing applications leave the nav in both modes
    Given "tolu@example.com" is signed in
    And Advanced is <advanced> for him
    When he opens Home
    Then the nav has no item for "Documents", "Job Sources", "Stack posts", "Approved Answers" or "Existing applications"

    Examples:
      | advanced |
      | off      |
      | on       |

  @happy @OQ-8
  Scenario: Data and privacy is reachable from the account menu and from Settings
    Given "bisi@example.com" is signed in with Advanced off
    When she opens the account menu
    Then the account menu offers "Data and privacy" linking to "/privacy"
    And Settings also links to "/privacy"

  # ── Safety rule (Needs you) ─────────────────────────────────

  @happy @AC-3.7
  Scenario Outline: "Needs you" shows in the nav with Advanced off when an automation item needs the user
    Given "tolu@example.com" is signed in
    And Advanced is off for him
    And he has <count> Application(s) that are <kind>
    When he opens Home
    Then the nav shows "Needs you" with the count "<count>"
    And "Needs you" links to "<route>"

    Examples:
      | kind                                | count | route      |
      | Blocked                             | 2     | /blocked   |
      | unsure (Uncertain state)            | 1     | /uncertain |
      | held for same-company review        | 1     | /blocked   |
      | samples awaiting review             | 3     | /activation |

  @boundary @AC-3.7
  Scenario: "Needs you" counts every kind together and links to each page
    Given "tolu@example.com" is signed in with Advanced off
    And he has 1 Blocked, 1 unsure-send and 1 sample awaiting review
    When he opens Home
    Then the nav shows "Needs you" with the count "3"
    And the "Needs you" entry reaches "/blocked", "/uncertain" and "/activation"

  @empty @AC-3.7
  Scenario: "Needs you" is absent when nothing needs the user
    Given "tolu@example.com" is signed in with Advanced off
    And he has no Blocked, unsure-send, same-company or awaiting-review sample Application
    When he opens Home
    Then the nav lists exactly the six default items

  @boundary @AC-3.7
  Scenario: "Needs you" disappears once the last item is resolved
    Given "tolu@example.com" is signed in with Advanced off
    And he has exactly 1 Application in the Uncertain state
    When he marks it confirmed on "/uncertain"
    And he opens Home
    Then the nav no longer shows "Needs you"

  # ── First paint and read failure (AC-3.8) ───────────────────

  @happy @AC-3.8
  Scenario: Hidden items never appear before the Advanced flag is read
    Given "bisi@example.com" is signed in with Advanced off
    And the Advanced flag read is delayed by 2 seconds
    When she opens Home
    Then at no point during loading does the nav show the "Automatic applying" group
    And after loading the nav lists exactly the six default items

  @happy @AC-3.8
  Scenario: The nav for an Advanced-on user renders the group once the flag is read, without a flash of the other state
    Given "tolu@example.com" is signed in with Advanced on
    And the Advanced flag read is delayed by 2 seconds
    When he opens Home
    Then the nav shows no item list until the flag is read
    And then shows the six items and the "Automatic applying" group

  @sad @AC-3.8
  Scenario: A failed Advanced flag read falls back to the safe view with Needs you still shown
    Given "tolu@example.com" is signed in
    And Advanced is on for him on the server
    And he has 1 Blocked Application
    And the Advanced flag read fails with a server error
    When he opens Home
    Then the nav lists the six default items
    And the nav shows "Needs you" with the count "1"
    And the nav does not show the "Automatic applying" group

  # ── Permission ──────────────────────────────────────────────

  @permission @AC-3.8
  Scenario: A signed-out visitor sees no app nav
    Given no one is signed in
    When the visitor opens "/dashboard"
    Then the visitor is sent to sign in
    And no nav item is shown

  # ── r1: Needs you opens the real page (owner decision, overnight-decisions.md) ──

  @happy @AC-3.7 @AC-3.6
  Scenario: With Advanced off the Needs you entry opens the real automation page
    Given "tolu@example.com" is signed in with Advanced off
    And he has 1 Blocked Application
    When he follows the "Needs you" entry to "/blocked"
    Then the Blocked page opens with its items visible
    And the nav still lists exactly the six default items and "Needs you"
    And Advanced stays off
