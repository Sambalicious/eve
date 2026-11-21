# r0: first spec
# Source: EPIC-0017 prd.r1.md, user story 7; AC 6.1 to 6.8 (OD-1, OD-6).
#         The glossary of added-skills-tick.feature applies here.
# Extra glossary:
# - "the checkbox": "Also add to my Career Profile (needs your approval)", unticked by default, one per added fact.
# - "the draft": the Candidate's draft Career Profile version (the existing draft path).
# - A skill-only fact goes into a skills-kind section of the draft; a one-liner goes into a section named
#   "Added from applications" of kind other. Both with sourceQuote null (Candidate-written).
# - CAREER_PROFILE_LIMITS: the existing limits of a Career Profile version.

Feature: An added fact can also be saved to the Career Profile as a draft that still needs approval
  As a Candidate
  I want a fact that is true in general to go through the normal approval path without retyping
  So that future Applications can use it, and nothing bypasses my approval

  Background:
    Given the Candidate "sam@example.com" is signed in
    And Career Profile version 1 is approved
    And Career Profile version 1 has the roles "Senior Frontend Engineer at Brightwave Ltd" and "Frontend Engineer at Acme Ltd"
    And Anthropic is approved and the server's API key is configured
    And the Candidate has the Application "Senior Frontend Engineer" at "Northwind Labs" in state "documents_ready"
    And that Application's documents carry an ATS result with the gap terms "Figma", "design systems" and "CI/CD pipelines"

  # ══════════════════════════════════════════════════════════════
  Rule: Each added fact has its own unticked checkbox (AC 6.1)
  # ══════════════════════════════════════════════════════════════

  @happy @ac-6.1
  Scenario: The checkbox is shown unticked on a ticked term, a one-liner and free entry
    When the Candidate opens the Application page and "Add a fact"
    Then each gap term row, the one-liner form and the free-entry form show the unticked checkbox "Also add to my Career Profile (needs your approval)"

  @happy @ac-6.1
  Scenario: In a multi-tick save each ticked term has its own checkbox
    When the Candidate ticks "Figma" and "design systems" and ticks the checkbox of "Figma" only and saves
    Then the Application has two added facts
    And only "Figma" was also saved to the Career Profile draft

  @validation @ac-6.1
  Scenario: A fact saved without the checkbox leaves the draft unchanged
    When the Candidate ticks "Figma" and saves
    Then no Career Profile draft is created or changed
    And the stored fact records "also save to Career Profile" as off

  # ══════════════════════════════════════════════════════════════
  Rule: With the checkbox ticked, the same request stores the fact and drafts it into the Career Profile (AC 6.2)
  # ══════════════════════════════════════════════════════════════

  @happy @ac-6.2
  Scenario: A skill-only fact goes into a skills-kind section of the draft with no source quote
    When the Candidate ticks "Figma", ticks its checkbox and saves
    Then a draft Career Profile version exists with a fact "Figma" in a section of kind skills
    And that fact has sourceQuote null

  @happy @ac-6.2
  Scenario: A one-liner goes into the section "Added from applications" of kind other
    When the Candidate adds the one-liner "Set up GitHub Actions CI/CD at Acme" with the role "Frontend Engineer at Acme Ltd", the Affirmation and the checkbox
    Then a draft Career Profile version exists with the fact "Set up GitHub Actions CI/CD at Acme" in the section "Added from applications" of kind other
    And that fact has sourceQuote null

  @happy @ac-6.2
  Scenario: Nothing is approved and the Career Profile in use does not change
    When the Candidate ticks "Figma", ticks its checkbox and saves
    Then Career Profile version 1 is still the approved version in use
    And no other Application and no Job Posting changes

  @sad @ac-6.2
  Scenario: A skill fact in the draft still cannot be cited by a bullet once approved
    Given the added skill-only fact "Figma" was saved to the draft and the draft is approved as version 2
    When the validator checks a new Application's experience bullet "Worked with Figma at Brightwave Ltd" citing the fact "Figma" of version 2
    Then the line is blocked by the existing rules for facts in a skills-kind section

  @validation @ac-6.2
  Scenario: The draft copy is stored in the same request as the added fact
    When the Candidate ticks "Figma", ticks its checkbox and saves
    Then the added fact and the draft fact both exist after the one request
    And a request that fails leaves neither

  @sad @ac-6.2
  Scenario: A failure creating the draft leaves nothing half-written
    Given the draft cannot be written
    When the Candidate ticks "Figma", ticks its checkbox and saves
    Then the Application has no added fact "Figma"
    And no draft fact is written
    And the page shows an error

  # ══════════════════════════════════════════════════════════════
  Rule: An existing draft is extended without touching the Candidate's other edits, and limits give a partial success (AC 6.3)
  # ══════════════════════════════════════════════════════════════

  @happy @ac-6.3
  Scenario: The fact is added to an existing draft and the other draft edits are kept
    Given a draft Career Profile version 2 exists with the Candidate's edited fact "Mentored 8 junior developers"
    When the Candidate ticks "Figma", ticks its checkbox and saves
    Then draft version 2 holds "Figma" and still holds "Mentored 8 junior developers"
    And no new draft version is created

  @boundary @ac-6.3
  Scenario: The draft is full and the fact is stored on the Application only
    Given the draft Career Profile is at a CAREER_PROFILE_LIMITS limit that adding "Figma" would break
    When the Candidate ticks "Figma", ticks its checkbox and saves
    Then the Application has the added fact "Figma"
    And the draft is unchanged
    And the page shows "Saved to this job only: your Career Profile draft is full."

  @boundary @ac-6.3
  Scenario Outline: Each limit that the draft can hit gives the partial success
    Given the draft Career Profile is at its <limit>
    When the Candidate adds the one-liner "Set up GitHub Actions CI/CD at Acme" with the role "Frontend Engineer at Acme Ltd", the Affirmation and the checkbox
    Then the Application has the one-liner
    And the page shows "Saved to this job only: your Career Profile draft is full."

    Examples:
      | limit                          |
      | maximum number of facts        |
      | maximum number of sections     |
      | maximum facts in one section   |

  @boundary @ac-6.3
  Scenario: One more fact than the draft can hold in a multi-tick save stores all on the Application and drafts those that fit
    Given the draft Career Profile has room for exactly one more fact
    When the Candidate ticks "Figma" and "design systems", ticks both checkboxes and saves
    Then the Application has two added facts
    And exactly one of them is in the draft
    And the page says which one was saved to this job only

  @concurrent @ac-6.3
  Scenario: A save to the draft races a Candidate edit of the draft
    When the Candidate saves "Figma" with the checkbox while another request edits the same draft
    Then the draft holds both changes
    And neither change is lost

  # ══════════════════════════════════════════════════════════════
  Rule: A duplicate of the draft or approved text creates no copy and the Candidate is told (AC 6.4)
  # ══════════════════════════════════════════════════════════════

  @duplicate @ac-6.4
  Scenario: The same text is already in the draft
    Given a draft Career Profile exists holding the skill "Figma"
    When the Candidate ticks "Figma", ticks its checkbox and saves
    Then the draft holds exactly one "Figma"
    And the page says "Figma" is already in the Career Profile
    And the Application has the added fact "Figma"

  @duplicate @ac-6.4
  Scenario: The same text is already in the approved Career Profile
    Given Career Profile version 1 contains the fact "F7" "Set up GitHub Actions CI/CD at Acme"
    When the Candidate adds the one-liner "Set up GitHub Actions CI/CD at Acme" with the role "Frontend Engineer at Acme Ltd", the Affirmation and the checkbox
    Then no draft fact is created
    And the page says it is already in the Career Profile

  @duplicate @ac-6.4
  Scenario Outline: The text match ignores case and surrounding spaces
    Given a draft Career Profile exists holding the skill "Figma"
    When the Candidate ticks the term "<variant>", ticks its checkbox and saves
    Then the draft holds exactly one "Figma"

    Examples:
      | variant   |
      | figma     |
      | FIGMA     |
      |  Figma    |

  @duplicate @ac-6.4
  Scenario: Two Applications saving the same fact create one draft fact
    Given the Candidate has a second Application with the gap term "Figma"
    And the Candidate saved "Figma" with the checkbox on the first Application
    When the Candidate ticks "Figma", ticks its checkbox and saves on the second Application
    Then the draft holds exactly one "Figma"

  # ══════════════════════════════════════════════════════════════
  Rule: The Application keeps its own copy for its whole life (AC 6.5)
  # ══════════════════════════════════════════════════════════════

  @sad @ac-6.5
  Scenario Outline: Changing the draft fact never changes the Application's added fact, documents or Match
    Given the added fact "Figma" was saved to the draft and the Application has stored documents and an Application Match
    When the Candidate <change> the draft fact
    Then the Application's added fact "Figma" is unchanged
    And its documents and its Application Match are unchanged

    Examples:
      | change    |
      | approves  |
      | edits     |
      | deletes   |

  @happy @ac-6.5
  Scenario: After approval new Applications use the profile fact and this one lists its own with a note
    Given the added fact "Figma" was saved to the draft and the draft is approved as version 2
    When the Candidate opens this Application page
    Then "Added for this job" still lists "Figma"
    And the fact is marked "also in Career Profile version 2" as a note and not a link
    And a new Application's gap list no longer holds "Figma"

  @empty @ac-6.5
  Scenario: Before approval the note is not shown
    Given the added fact "Figma" was saved to the draft and the draft is not approved
    When the Candidate opens this Application page
    Then the fact is not marked "also in Career Profile version"

  @sad @ac-6.5
  Scenario: The approved profile fact is not used by this Application unless it regenerates under a new version
    Given the added fact "Figma" was saved to the draft and the draft is approved as version 2
    And this Application uses Career Profile version 1
    When the Candidate regenerates this Application's documents
    Then the documents use Career Profile version 1 and the Application's added fact "Figma"

  # ══════════════════════════════════════════════════════════════
  Rule: Removing an added fact never removes it from the Career Profile (AC 6.6)
  # ══════════════════════════════════════════════════════════════

  @sad @ac-6.6
  Scenario Outline: Un-ticking or removing leaves the draft and later versions alone
    Given the added fact "Figma" was saved to the draft
    When the Candidate <action> "Figma"
    Then the draft still holds "Figma"

    Examples:
      | action     |
      | un-ticks   |
      | removes    |

  @sad @ac-6.6
  Scenario: A later approved version keeps the fact after the Application removes it
    Given the added fact "Figma" was saved to the draft and the draft is approved as version 2
    When the Candidate removes "Figma" from the Application
    Then Career Profile version 2 still holds "Figma"

  @happy @ac-6.6
  Scenario: The page says so beside the remove action when the checkbox was ticked
    Given the added fact "Figma" was saved to the draft
    When the Candidate opens the actions of "Figma"
    Then a line beside "Remove" says it stays in the Career Profile draft

  @empty @ac-6.6
  Scenario: The line is not shown when the checkbox was not ticked
    Given the added fact "Figma" was stored without the checkbox
    When the Candidate opens the actions of "Figma"
    Then no line about the Career Profile is shown beside "Remove"

  # ══════════════════════════════════════════════════════════════
  Rule: The draft goes through the existing review and approval; the checkbox does not bypass it (AC 6.7)
  # ══════════════════════════════════════════════════════════════

  @happy @ac-6.7
  Scenario: The drafted fact shows as Candidate-written in the review
    Given the added fact "Figma" was saved to the draft
    When the Candidate opens the Career Profile review
    Then "Figma" is shown as Candidate-written with no source quote

  @sad @ac-6.7
  Scenario: The drafted fact is not citable by any document until approved
    Given the added fact "Figma" was saved to the draft and the draft is not approved
    When the Candidate generates documents for a second Application
    Then the generation prompt for the second Application does not hold "Figma"

  @permission @ac-6.7
  Scenario: A request cannot approve the draft through the added-fact request
    When a request stores "Figma" with the checkbox and also asks to approve the draft
    Then the draft is not approved
    And the approved Career Profile is unchanged

  # ══════════════════════════════════════════════════════════════
  Rule: With no approved Career Profile the draft is still created, and generation waits for approval (AC 6.8)
  # ══════════════════════════════════════════════════════════════

  @empty @ac-6.8
  Scenario: A draft is created when there is no approved version
    Given the Candidate has no approved Career Profile version
    When the Candidate ticks "Figma", ticks its checkbox and saves
    Then a draft Career Profile version exists holding "Figma"
    And the Application cannot generate until a version is approved

  @sad @ac-6.8
  Scenario: Generation stays unavailable after the fact is added until a version is approved
    Given the Candidate has no approved Career Profile version
    And the Candidate added "Figma" with the checkbox
    When the Candidate requests generation for that Application
    Then no request is sent to Anthropic
    And the page says a Career Profile version needs approval first

  @empty @ac-6.8 @ac-2.4
  Scenario: With no approved version no role exists for a one-liner
    Given the Candidate has no approved Career Profile version
    When the Candidate opens "Add a fact"
    Then the form says a role is needed in the Career Profile first

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1 (8 Rules)
# Source ACs:        6.1 to 6.8
# ─────────────────────────────────────────────────────────────────────
