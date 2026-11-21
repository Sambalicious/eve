# r0: first spec
# Source: EPIC-0017 prd.r1.md, user stories 2, 3; AC 2.1, 2.3, 2.5, 2.6 and AC 3.1 to 3.3 (OD-2, OD-9, OD-13).
#         Free entry and the blocked-alert entry (AC 2.2, 2.4, 2.7) are in added-skills-entry-points.feature.
#         The glossary of added-skills-tick.feature applies here.

Feature: A one-liner fact says what the Candidate did, under a role, and only real experience
  As a Candidate
  I want to add one sentence about what I did and pick the role it belongs to
  So that it can appear as an experience bullet under that role, and Eve never writes about skills I only hope to learn

  Background:
    Given the Candidate "sam@example.com" is signed in
    And Career Profile version 1 is approved
    And Career Profile version 1 has the roles "Senior Frontend Engineer at Brightwave Ltd" and "Frontend Engineer at Acme Ltd"
    And Anthropic is approved and the server's API key is configured
    And the Candidate has the Application "Senior Frontend Engineer" at "Northwind Labs" in state "documents_ready"
    And that Application's documents carry an ATS result with the gap terms "Figma", "design systems", "CI/CD pipelines" and "frontend testing"

  # ══════════════════════════════════════════════════════════════
  Rule: A one-liner has trimmed text of 1 to 300 characters and one Career Profile role (AC 2.1)
  # ══════════════════════════════════════════════════════════════

  @happy @ac-2.1
  Scenario: A one-liner with text and a role is stored
    When the Candidate adds the one-liner "Set up GitHub Actions CI/CD pipelines at Acme" with the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then the Application has one one-liner fact with that text and that role
    And the fact is listed under "Added for this job" without the label "skill only"

  @happy @ac-2.1
  Scenario: The role dropdown lists the roles of the Career Profile version the Application uses
    Given Career Profile version 2 is approved and adds the role "Lead Engineer at Northwind Labs"
    And the Application uses Career Profile version 1
    When the Candidate opens the role dropdown
    Then it lists "Senior Frontend Engineer at Brightwave Ltd" and "Frontend Engineer at Acme Ltd"
    And it does not list "Lead Engineer at Northwind Labs"

  @validation @ac-2.1
  Scenario: A one-liner without a role is refused
    When the Candidate adds the one-liner "Set up GitHub Actions CI/CD pipelines at Acme" with no role and the Affirmation
    Then the page shows a message on the role field
    And no added fact is stored

  @validation @ac-2.1
  Scenario: A one-liner with a role that is not in the Application's Career Profile version is refused
    When a request adds the one-liner "Set up GitHub Actions CI/CD pipelines at Acme" with the role "Staff Engineer at Contoso Ltd" and the Affirmation
    Then the request is refused
    And no added fact is stored

  @validation @ac-2.1
  Scenario: A skill-only fact has no role and none is asked for
    When the Candidate ticks "Figma" and saves
    Then no role field is shown for "Figma"
    And the stored fact has no role

  @boundary @ac-2.1 @ac-1.7
  Scenario Outline: The text length limits are 1 and 300 characters after trimming
    When the Candidate adds a one-liner of <length> characters with the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then the one-liner is <outcome>

    Examples:
      | length | outcome                                                   |
      | 0      | refused with a message on the text field, nothing stored  |
      | 1      | stored                                                    |
      | 299    | stored                                                    |
      | 300    | stored                                                    |
      | 301    | refused with a message on the text field, nothing stored  |

  @boundary @ac-2.1
  Scenario: Spaces around the text are not counted in the 300 characters
    When the Candidate adds a one-liner that is 300 characters of text with 5 spaces before and 5 after, with the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then the one-liner is stored
    And the stored text has no leading or trailing space

  @validation @ac-2.1
  Scenario: Text of only spaces is refused as empty
    When the Candidate adds a one-liner of 12 spaces with the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then the page shows a message on the text field
    And no added fact is stored

  @boundary @ac-2.1
  Scenario: The 300 characters count what the Candidate sees, not bytes
    When the Candidate adds a one-liner of 300 characters that include 20 accented letters and 5 emoji, with the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then the one-liner is stored

  # ══════════════════════════════════════════════════════════════
  Rule: A one-liner tied to a gap term must name that term (AC 2.3, OD-13)
  # ══════════════════════════════════════════════════════════════

  @happy @ac-2.3
  Scenario: A sentence that names its term is accepted
    When the Candidate saves "Set up GitHub Actions CI/CD pipelines at Acme" for the gap term "CI/CD pipelines" with the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then the one-liner is stored

  @validation @ac-2.3
  Scenario: A sentence that does not name its term is refused with the fixed message
    When the Candidate saves "Set up the release workflow at Acme" for the gap term "CI/CD pipelines" with the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then the page shows "Say what you did with CI/CD pipelines."
    And no one-liner is stored and the term stays as it was

  @happy @ac-2.3
  Scenario Outline: The term is matched with the same stem matching the gap check uses
    When the Candidate saves "<sentence>" for the gap term "<term>" with the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then the one-liner is stored

    Examples:
      | term             | sentence                                              |
      | frontend testing | Wrote frontend tests with Jest and Testing Library at Acme |
      | design systems   | Maintained a design system of 40 components at Acme   |
      | Figma            | Handed off Figma designs to 3 engineers at Acme       |

  @sad @ac-2.3
  Scenario: The sentence names a different gap term than the one it was written for
    When the Candidate saves "Maintained a design system of 40 components at Acme" for the gap term "Figma" with the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then the page shows "Say what you did with Figma."
    And no one-liner is stored

  @happy @ac-2.3
  Scenario: A sentence may also name other gap terms and they count as covered
    When the Candidate saves "Built a design system in Figma at Acme" for the gap term "design systems" with the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then the one-liner is stored
    And the page recomputes the gap list and "Figma" is no longer in the "Not in your profile" items

  @validation @ac-2.3
  Scenario: A sentence that only names its term as a plan is refused for the plan, not as a missing term
    When the Candidate saves "Plan to set up CI/CD pipelines at Acme" for the gap term "CI/CD pipelines" with the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then the page shows "Write only what you have done."
    And no one-liner is stored

  @validation @ac-2.3 @ac-1.8
  Scenario: The API enforces the naming rule for a request that bypasses the form
    When a request saves "Set up the release workflow at Acme" for the gap term "CI/CD pipelines" with the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then the request is refused with the message "Say what you did with CI/CD pipelines."

  @boundary @ac-2.3
  Scenario: A free-entry one-liner with no gap term is not subject to the naming rule
    When the Candidate adds the free-entry one-liner "Mentored 3 interns on code review at Acme" with the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then the one-liner is stored

  # ══════════════════════════════════════════════════════════════
  Rule: Text with an email, phone number or URL is refused, and so is empty, long or duplicate text (AC 2.5)
  # ══════════════════════════════════════════════════════════════

  @validation @ac-2.5
  Scenario Outline: A contact detail in a one-liner is refused with a field message
    When the Candidate adds the one-liner "<text>" with the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then the page shows a message on the text field
    And no added fact is stored

    Examples:
      | text                                                            |
      | Set up CI/CD at Acme, write to ada@example.com                  |
      | Set up CI/CD at Acme, call +234 801 234 5678                    |
      | Set up CI/CD at Acme, see https://github.com/acme/pipelines     |
      | Set up CI/CD at Acme, see www.acme.dev                          |
      | Set up CI/CD at Acme, see acme.dev/pipelines                    |

  @boundary @ac-2.5
  Scenario: A technology name such as "Node.js" is not treated as a domain
    When the Candidate adds the one-liner "Built a Node.js build pipeline at Acme" with the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then the one-liner is stored

  @validation @ac-2.5
  Scenario: The contact detail check uses the same detector as the Career Profile
    When the Candidate adds a one-liner that the Career Profile contact detector refuses, with the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then the one-liner is refused with a message on the text field

  @duplicate @ac-2.5
  Scenario: A one-liner that duplicates another added fact's text is refused
    Given the one-liner "Set up GitHub Actions CI/CD at Acme" with the role "Frontend Engineer at Acme Ltd" exists on that Application
    When the Candidate adds the one-liner "Set up GitHub Actions CI/CD at Acme" with the role "Senior Frontend Engineer at Brightwave Ltd" and the Affirmation
    Then the request is refused as already added
    And the Application has exactly one added fact

  @duplicate @ac-2.5
  Scenario Outline: The duplicate check ignores case and surrounding spaces
    Given the one-liner "Set up GitHub Actions CI/CD at Acme" with the role "Frontend Engineer at Acme Ltd" exists on that Application
    When the Candidate adds the one-liner "<text>" with the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then the request is refused as already added

    Examples:
      | text                                   |
      | set up github actions ci/cd at acme    |
      | SET UP GITHUB ACTIONS CI/CD AT ACME    |
      |   Set up GitHub Actions CI/CD at Acme  |

  @duplicate @ac-2.5
  Scenario: A one-liner whose text equals a skill-only fact's text is refused as already added
    Given the added fact "Figma" exists on that Application as skill-only
    When the Candidate adds the free-entry one-liner "Figma" with the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then the request is refused as already added

  @validation @ac-2.5
  Scenario: A refused one-liner stores nothing and keeps what the Candidate typed
    When the Candidate adds the one-liner "Set up CI/CD at Acme, write to ada@example.com" with the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then no added fact is stored
    And the form still holds the typed text and the chosen role

  # ══════════════════════════════════════════════════════════════
  Rule: The form tells the Candidate what to write, with one example (AC 2.6)
  # ══════════════════════════════════════════════════════════════

  @happy @ac-2.6
  Scenario: The helper text states what to write and gives one example
    When the Candidate opens the one-liner form
    Then the helper text says to write what they did and, if they can, with what and where
    And the helper text gives exactly one example, "Set up GitHub Actions CI/CD at Acme"

  @empty @ac-2.6
  Scenario: The helper text is shown on an empty form and is not the field's value
    When the Candidate opens the one-liner form
    Then the text field is empty
    And the example is not inserted as the text

  # ══════════════════════════════════════════════════════════════
  Rule: Every added fact needs the Affirmation, and the API refuses one without it (AC 3.1, 3.2)
  # ══════════════════════════════════════════════════════════════

  @happy @ac-3.1
  Scenario: For a ticked gap term the tick row carries the Affirmation
    When the Candidate opens the Application page
    Then each gap term row shows the Affirmation next to its tick
    And no second checkbox is asked for on a tick

  @happy @ac-3.1
  Scenario: For a one-liner the Affirmation is a required checkbox, unticked by default
    When the Candidate opens the one-liner form
    Then the Affirmation checkbox is shown unticked

  @validation @ac-3.1
  Scenario: A one-liner saved with the Affirmation unticked is refused
    When the Candidate adds the one-liner "Set up GitHub Actions CI/CD at Acme" with the role "Frontend Engineer at Acme Ltd" and without the Affirmation
    Then the page shows a message on the Affirmation
    And no added fact is stored

  @validation @ac-3.2 @ac-1.8
  Scenario Outline: The API refuses an added fact whose request does not carry the Affirmation
    When a request stores a <kind> fact without the Affirmation
    Then the request is refused
    And no added fact is stored

    Examples:
      | kind                  |
      | skill-only            |
      | one-liner             |
      | free-entry one-liner  |

  @validation @ac-3.2
  Scenario: An Affirmation sent as false is refused like a missing one
    When a request stores a one-liner with the Affirmation set to false
    Then the request is refused
    And no added fact is stored

  @happy @ac-3.2
  Scenario: The Affirmation state and its time are stored with the fact
    When the Candidate adds the one-liner "Set up GitHub Actions CI/CD at Acme" with the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then the stored fact holds the Affirmation state "given" and the time it was given

  @happy @ac-3.2 @ac-4.1
  Scenario: The Affirmation of an edited one-liner shows as already given
    Given the one-liner "Set up GitHub Actions CI/CD at Acme" with the role "Frontend Engineer at Acme Ltd" exists on that Application
    When the Candidate opens the edit form for it
    Then the Affirmation is shown as already given
    And saving the edit does not ask for it again

  @sad @ac-3.2 @ac-4.1
  Scenario: An edit that changes only the text keeps the original Affirmation time
    Given the one-liner "Set up GitHub Actions CI/CD at Acme" with the role "Frontend Engineer at Acme Ltd" was affirmed at 2026-11-21 10:00
    When the Candidate edits its text to "Set up GitHub Actions CI/CD pipelines at Acme"
    Then the stored Affirmation time is still 2026-11-21 10:00

  # ══════════════════════════════════════════════════════════════
  Rule: Eve rejects a one-liner that states a plan or aspiration (AC 3.3)
  # ══════════════════════════════════════════════════════════════

  @validation @ac-3.3
  Scenario Outline: A one-liner with an aspiration phrase is refused with the fixed message
    When the Candidate adds the one-liner "<text>" with the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then the page shows "Write only what you have done."
    And no added fact is stored

    Examples:
      | phrase           | text                                                    |
      | learning         | Learning Terraform at Acme                              |
      | want to learn    | I want to learn Storybook for the Acme design system    |
      | plan to          | I plan to set up CI/CD pipelines at Acme                |
      | will learn       | I will learn Figma for the Acme redesign                |
      | familiar with    | Familiar with CI/CD pipelines from my time at Acme      |
      | exposure to      | Had exposure to Storybook at Acme                       |

  @validation @ac-3.3
  Scenario Outline: The phrase check ignores case and works inside a longer sentence
    When the Candidate adds the one-liner "<text>" with the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then the page shows "Write only what you have done."

    Examples:
      | text                                                         |
      | LEARNING Terraform at Acme                                   |
      | Shipped the checkout at Acme while Learning Storybook        |
      | Set up CI at Acme and Plan To add end-to-end tests           |

  @validation @ac-3.3 @ac-1.8
  Scenario: The API runs the phrase check for a request that bypasses the form
    When a request stores the one-liner "I want to learn Storybook for the Acme design system" with the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then the request is refused with the message "Write only what you have done."

  @boundary @ac-3.3
  Scenario: A real-experience sentence that merely contains a similar word is not refused
    When the Candidate adds the one-liner "Built a learning platform with React at Acme" with the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then [assumption] the one-liner is stored or refused as the Architect's phrase list decides
    # GAP: the PRD lists the phrase "learning" without saying whether "learning platform" matches. The Architect owns the list
    # (AC 3.3). QA fixes this scenario's outcome once the list exists. See the README, BLOCKER[architect] note.

  @happy @ac-3.3
  Scenario: The phrase check does not run on a skill-only fact
    Given that Application's documents carry an ATS result with the gap term "e-learning"
    When the Candidate ticks "e-learning" and saves
    Then one skill-only fact "e-learning" is stored
    And no "Write only what you have done." message is shown

  @validation @ac-3.3
  Scenario: The phrase check runs again on an edited one-liner
    Given the one-liner "Set up GitHub Actions CI/CD at Acme" with the role "Frontend Engineer at Acme Ltd" exists on that Application
    When the Candidate edits its text to "Familiar with GitHub Actions CI/CD at Acme"
    Then the page shows "Write only what you have done."
    And the stored text is still "Set up GitHub Actions CI/CD at Acme"

  # ══════════════════════════════════════════════════════════════
  Rule: A one-liner is untrusted free text and is stored as the Candidate wrote it (AC 2.5, AC 9.4)
  # ══════════════════════════════════════════════════════════════

  @validation @ac-2.5 @ac-9.4
  Scenario: Markup in a one-liner is stored as plain text and shown escaped
    When the Candidate adds the one-liner "Built <b>bold</b> CI/CD pipelines at Acme" with the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then the stored text is exactly "Built <b>bold</b> CI/CD pipelines at Acme"
    And the page shows the characters "<b>bold</b>" as text and renders no bold

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1 (6 Rules)
# Source ACs:        2.1, 2.3, 2.5, 2.6, 3.1, 3.2, 3.3 (AC 9.4 touched)
# Gaps:              AC 3.3 phrase list is the Architect's: the "learning platform" scenario has an open outcome.
# ─────────────────────────────────────────────────────────────────────
