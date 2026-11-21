# r0: first spec
# Source: EPIC-0017 prd.r1.md, user story 4; AC 2.2, 2.4, 2.7 (OD-10 blocked-alert entry, OD-14 free entry).
#         The glossary of added-skills-tick.feature applies here.
# Blocked alert failure kinds (FEAT-0009): unsupported_terms, contact_detail, names_target, no_fact, unknown_fact.

Feature: The Candidate can add a fact that is not on the gap list, or from a blocked-document alert
  As a Candidate
  I want to add a real fact for this job from free entry or from a blocked alert
  So that any real gap can be fixed from the Application page

  Background:
    Given the Candidate "sam@example.com" is signed in
    And Career Profile version 1 is approved
    And Career Profile version 1 has the roles "Senior Frontend Engineer at Brightwave Ltd" and "Frontend Engineer at Acme Ltd"
    And Anthropic is approved and the server's API key is configured
    And the Candidate has the Application "Senior Frontend Engineer" at "Northwind Labs" in state "documents_ready"

  # ══════════════════════════════════════════════════════════════
  Rule: Free entry adds a one-liner not tied to a gap term, on any Editable Application (AC 2.2)
  # ══════════════════════════════════════════════════════════════

  @happy @ac-2.2
  Scenario: "Add a fact" stores a one-liner with no gap term
    When the Candidate uses "Add a fact" with the text "Mentored 3 interns on code review at Acme", the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then the Application has one one-liner fact with that text and that role
    And the fact has no gap term

  @happy @ac-2.2
  Scenario: The free-entry form asks for text, role, Affirmation and the save-to-profile checkbox
    When the Candidate opens "Add a fact"
    Then the form shows a text field, a role dropdown, the Affirmation unticked and the unticked "Also add to my Career Profile (needs your approval)" checkbox

  @happy @ac-2.2
  Scenario Outline: Free entry works in every state where the Application is Editable, with or without an ATS result
    Given that Application is in state "<state>" with <ats>
    When the Candidate adds the free-entry one-liner "Mentored 3 interns on code review at Acme" with the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then the one-liner is stored

    Examples:
      | state             | ats               |
      | prepared          | no ATS result     |
      | documents_ready   | an ATS result     |
      | documents_blocked | an ATS result     |
      | documents_failed  | no ATS result     |

  @sad @ac-2.2 @ac-4.4
  Scenario Outline: Free entry is refused while documents are generating or submitting
    Given that Application is in <situation>
    When a request adds a free-entry one-liner with the Affirmation
    Then the request is refused
    And the page says to wait

    Examples:
      | situation                                |
      | state "generating"                       |
      | submission state "submit_claimed"        |
      | submission state "submitting"            |

  @sad @ac-2.2 @ac-4.2
  Scenario Outline: Free entry is refused on a Frozen Application
    Given that Application is in submission state "<submission state>"
    When a request adds a free-entry one-liner with the Affirmation
    Then the request is refused with a clear status
    And the page shows no "Add a fact" action

    Examples:
      | submission state |
      | confirmed        |
      | uncertain        |
      | manual           |

  @validation @ac-2.2
  Scenario: A free-entry one-liner without text, role or Affirmation is refused field by field
    When the Candidate submits "Add a fact" with an empty text, no role and the Affirmation unticked
    Then the page shows a message on the text field, on the role field and on the Affirmation
    And no added fact is stored

  @boundary @ac-2.2
  Scenario: A free-entry fact whose text names a gap term does not close that gap by itself being tied to it
    Given that Application's documents carry an ATS result with the gap term "Figma"
    When the Candidate adds the free-entry one-liner "Handed off Figma designs to 3 engineers at Acme" with the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then the one-liner is stored with no gap term
    And the page recomputes the gap list and "Figma" is no longer in the "Not in your profile" items

  @duplicate @ac-2.2
  Scenario: A double-tapped "Add a fact" stores one fact
    When the Candidate taps save twice on "Add a fact" with the text "Mentored 3 interns on code review at Acme", the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then the Application has exactly one added fact

  # ══════════════════════════════════════════════════════════════
  Rule: With no experience role in the Career Profile, one-liners are unavailable, ticks are not (AC 2.4)
  # ══════════════════════════════════════════════════════════════

  @empty @ac-2.4
  Scenario: The one-liner form says a role is needed first and links to the Career Profile
    Given the Career Profile version the Application uses has no experience role
    When the Candidate opens "Add a fact"
    Then the form says a role is needed in the Career Profile first
    And the form links to the Career Profile
    And no text field can be saved

  @empty @ac-2.4
  Scenario: The "Add a sentence" action on a ticked term is unavailable with no role
    Given the Career Profile version the Application uses has no experience role
    And that Application's documents carry an ATS result with the gap term "Figma"
    And the added fact "Figma" exists on that Application as skill-only
    When the Candidate expands "Add a sentence" on "Figma"
    Then the form says a role is needed in the Career Profile first

  @happy @ac-2.4
  Scenario: Skill-only ticks stay available with no experience role
    Given the Career Profile version the Application uses has no experience role
    And that Application's documents carry an ATS result with the gap term "Figma"
    When the Candidate ticks "Figma" and saves
    Then one skill-only fact "Figma" is stored

  @validation @ac-2.4 @ac-1.8
  Scenario: The API refuses a one-liner when the version has no role, whatever role the request names
    Given the Career Profile version the Application uses has no experience role
    When a request adds a free-entry one-liner naming the role "Frontend Engineer at Acme Ltd" with the Affirmation
    Then the request is refused
    And no added fact is stored

  @sad @ac-2.4
  Scenario: A role added to the draft but not yet approved does not enable one-liners
    Given the Career Profile version the Application uses has no experience role
    And Career Profile version 2 is an unapproved draft with the role "Frontend Engineer at Acme Ltd"
    When the Candidate opens "Add a fact"
    Then the form says a role is needed in the Career Profile first

  # ══════════════════════════════════════════════════════════════
  Rule: A blocked alert for unsupported terms offers "Add a fact about {term}" (AC 2.7)
  # ══════════════════════════════════════════════════════════════

  @happy @ac-2.7
  Scenario: The alert for unsupported terms offers the action naming the term
    Given that Application is in state "documents_blocked" with the alert failure kind "unsupported_terms" for the term "Storybook"
    When the Candidate opens the Application page
    Then the alert offers "Add a fact about Storybook"

  @happy @ac-2.7
  Scenario: The action opens free entry with empty text and a helper line naming the term
    Given that Application is in state "documents_blocked" with the alert failure kind "unsupported_terms" for the term "Storybook"
    When the Candidate chooses "Add a fact about Storybook"
    Then the free-entry form opens with the text field empty
    And the helper line says "The documents mentioned Storybook. If you have done this, say what you did."

  @validation @ac-2.7 @ac-9.4
  Scenario: The term is never inserted as the fact text
    Given that Application is in state "documents_blocked" with the alert failure kind "unsupported_terms" for the term "Storybook"
    When the Candidate chooses "Add a fact about Storybook" and saves without typing
    Then the page shows a message on the text field
    And no added fact is stored

  @sad @ac-2.7
  Scenario: The fact written from the alert is a normal one-liner with no gap term and is not required to name the term
    Given that Application is in state "documents_blocked" with the alert failure kind "unsupported_terms" for the term "Storybook"
    When the Candidate adds a free-entry one-liner "Documented our component library at Acme" with the role "Frontend Engineer at Acme Ltd" and the Affirmation from the alert
    Then the one-liner is stored with no gap term

  @sad @ac-2.7 @ac-5.6 @ac-5.7
  Scenario: Adding from the alert does not regenerate and the page shows the stale notice
    Given that Application is in state "documents_blocked" with the alert failure kind "unsupported_terms" for the term "Storybook"
    When the Candidate adds a free-entry one-liner "Documented our component library at Acme" with the role "Frontend Engineer at Acme Ltd" and the Affirmation from the alert
    Then no request is sent to Anthropic
    And the page shows "Your added facts changed after these documents were written. Regenerate to use them."
    And the Application is still in state "documents_blocked"

  @permission @ac-2.7
  Scenario Outline: The action is hidden for every other failure kind
    Given that Application is in state "documents_blocked" with the alert failure kind "<kind>"
    When the Candidate opens the Application page
    Then the alert offers no "Add a fact about" action

    Examples:
      | kind           |
      | contact_detail |
      | names_target   |
      | no_fact        |
      | unknown_fact   |

  @permission @ac-2.7 @ac-4.2
  Scenario: The action is hidden for a Frozen Application
    Given that Application is in state "documents_blocked" with the alert failure kind "unsupported_terms" for the term "Storybook"
    And that Application is marked manually completed
    When the Candidate opens the Application page
    Then the alert offers no "Add a fact about" action

  @sad @ac-2.7 @ac-5.12
  Scenario: A blocked alert keeps the facts already added and they do not unblock anything
    Given the added fact "Documented our component library at Acme" exists on that Application as a one-liner with the role "Frontend Engineer at Acme Ltd"
    And that Application is in state "documents_blocked" with the alert failure kind "unsupported_terms" for the term "Storybook"
    When the Candidate opens the Application page
    Then "Added for this job" still lists "Documented our component library at Acme"
    And the Application is still in state "documents_blocked"

  @sad @ac-2.7
  Scenario: The alert still names the term after a fact is added until the Candidate regenerates
    Given that Application is in state "documents_blocked" with the alert failure kind "unsupported_terms" for the term "Storybook"
    And the Candidate has added a free-entry one-liner "Documented our component library at Acme" with the role "Frontend Engineer at Acme Ltd"
    When the Candidate opens the Application page
    Then the alert is still shown
    And the stale notice is shown

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1 (3 Rules)
# Source ACs:        2.2, 2.4, 2.7
# ─────────────────────────────────────────────────────────────────────
