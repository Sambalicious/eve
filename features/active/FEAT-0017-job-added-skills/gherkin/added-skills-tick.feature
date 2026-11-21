# r0: first spec
# Source: EPIC-0017 prd.r1.md, user stories 1, 2, 6; AC 1.1 to 1.9 and OD-5, OD-11 (limits), OD-14 (gap list exists only
#         after first generation). The one-liner rules (AC 2.x), the Affirmation (AC 3.1 to 3.3) and entry points
#         (AC 2.2, 2.4, 2.7) are in added-skills-one-liners.feature and added-skills-entry-points.feature.
#
# Glossary (applies to every step, in every file of this folder):
# - "gap term": a keyword in the ATS score card's "Not in your profile" list (ats.gaps) of an Application's documents.
# - "added fact": a fact the Candidate states for one Application. "skill-only": made by ticking a gap term, text is
#   the gap term as the posting words it, no role. "one-liner": a sentence of 1 to 300 characters tied to one Career
#   Profile role.
# - "Added for this job": the block on the Application page that lists the added facts. A skill-only fact carries
#   the label "skill only".
# - "the Affirmation": the control "I have done this in real work, a project or study. It is not something I plan to
#   learn." (meaning fixed, wording the Copywriter's). On a tick row, the tick is the Affirmation.
# - "Editable Application": not submitted, not marked manually completed, and not generating or submitting.
#   "Frozen Application": the opposite.
# - "the added-fact set": the Application's added facts (ids, kinds, texts, roles) at one moment.
# - "stale": documents whose recorded added-fact set differs from the Application's current set.
# - "roles of version 1": R1 "Senior Frontend Engineer at Brightwave Ltd" and R2 "Frontend Engineer at Acme Ltd".
# - Wherever a step says "the page recomputes", no AI call is made.
# - Message wording: only strings the PRD quotes are fixed ("Say what you did with {term}.", "Write only what you have
#   done.", "Saved to this job only: your Career Profile draft is full.", the stale notice, and the Match labels).
#   Every other quoted message in this folder is a placeholder for the Copywriter's string; the scenario asserts its
#   meaning and the Copywriter's final key replaces the text.
# - Fixtures F1 to F5 and the Applications named in a scenario are added only by the scenario that names them.

Feature: The Candidate ticks the posting gap terms they have really used
  As a Candidate
  I want to tick the terms in "Not in your profile" that I have used, from the ATS score card
  So that the documents for this job may list them without me editing my whole Career Profile

  Background:
    Given the Candidate "sam@example.com" is signed in
    And Career Profile version 1 is approved
    And Career Profile version 1 has the roles "Senior Frontend Engineer at Brightwave Ltd" and "Frontend Engineer at Acme Ltd"
    And Career Profile version 1 contains the facts:
      | fact id | fact                                                                                         |
      | F1      | Built a React and TypeScript merchant dashboard from scratch to production at Brightwave Ltd |
      | F2      | Senior Frontend Engineer at Brightwave Ltd, 2021 to 2024                                     |
      | F3      | Mentored 6 junior developers                                                                 |
    And Anthropic is approved and the server's API key is configured
    And the Candidate has the Application "Senior Frontend Engineer" at "Northwind Labs" in state "documents_ready"
    And that Application's documents carry an ATS result with the gap terms "Figma", "design systems", "CI/CD pipelines" and "frontend testing"

  # ══════════════════════════════════════════════════════════════
  Rule: Each gap term is a tickable item with its Affirmation (AC 1.1)
  # ══════════════════════════════════════════════════════════════

  @happy @ac-1.1
  Scenario: The "Not in your profile" line lists each gap term as its own tickable item
    When the Candidate opens the Application page
    Then the ATS score card lists "Figma", "design systems", "CI/CD pipelines" and "frontend testing" as four separate tickable items
    And each item carries the Affirmation
    And the plain comma-separated list is not shown

  @happy @ac-1.1
  Scenario: The link to the Career Profile may remain as a secondary line
    When the Candidate opens the Application page
    Then the "add it to your Career Profile" link, if shown, appears below the tickable items and not in place of them

  @empty @ac-1.1
  Scenario: An Application whose documents have no gap terms shows no tickable items
    Given that Application's documents carry an ATS result with no gap terms
    When the Candidate opens the Application page
    Then the ATS score card shows no "Not in your profile" items
    And the "Add a fact" action is still available

  @sad @ac-1.1 @ac-4.2
  Scenario: A Frozen Application shows its gap terms but no tick controls
    Given that Application is in submission state "confirmed"
    When the Candidate opens the Application page
    Then the ATS score card shows the gap terms as read-only text
    And no tick control and no Affirmation is shown

  # ══════════════════════════════════════════════════════════════
  Rule: Ticking and saving stores one skill-only fact per term, with no sentence (AC 1.2)
  # ══════════════════════════════════════════════════════════════

  @happy @ac-1.2 @ac-3.1
  Scenario: Ticking one term stores one skill-only fact with the term as its text
    When the Candidate ticks "Figma" and saves
    Then the Application has exactly one added fact
    And that fact is skill-only with the text "Figma", the gap term "Figma", the creation time and "also save to Career Profile" off
    And the fact has no role and no sentence

  @happy @ac-1.2
  Scenario: Several terms ticked and saved in one action each become their own fact
    When the Candidate ticks "Figma", "design systems" and "CI/CD pipelines" and saves
    Then the Application has exactly three added facts, one per term
    And all three are skill-only

  @happy @ac-1.2 @ac-1.3
  Scenario: The fact text is the gap term as the posting words it, not as the Candidate would type it
    Given that Application's gap term is "CI/CD pipelines" in the posting
    When the Candidate ticks "CI/CD pipelines" and saves
    Then the stored fact text is exactly "CI/CD pipelines"

  @validation @ac-1.2
  Scenario: Saving with nothing ticked stores nothing
    When the Candidate saves with no term ticked
    Then no added fact is stored
    And the page shows the message "Tick at least one term."

  @validation @ac-1.2
  Scenario: A term that is not a gap term of this Application cannot be ticked
    When a request ticks the term "Kubernetes" as a skill-only fact for that Application
    Then the request is refused with the message "That term is not in this job's list. The list is refreshed."
    And no added fact is stored

  @validation @ac-1.2
  Scenario: A skill-only fact whose text differs from the gap term it answers is refused
    When a request stores a skill-only fact with the text "Figma and Sketch" answering the gap term "Figma"
    Then the request is refused
    And no added fact is stored

  @validation @ac-1.2
  Scenario: A skill-only fact that carries a sentence or a role is refused
    When a request stores a skill-only fact for "Figma" that also carries the role "Senior Frontend Engineer at Brightwave Ltd"
    Then the request is refused
    And no added fact is stored

  @sad @ac-1.2
  Scenario: A multi-tick save in which one term is refused stores none of them
    Given the added fact "Figma" already exists on that Application
    When the Candidate ticks "Figma" and "design systems" in one action and saves
    Then the page shows "Figma" is already added
    And no new added fact is stored

  # ══════════════════════════════════════════════════════════════
  Rule: A saved term leaves the gap list at once and the page recomputes without an AI call (AC 1.3)
  # ══════════════════════════════════════════════════════════════

  @happy @ac-1.3
  Scenario: A saved term moves from "Not in your profile" to "Added for this job"
    When the Candidate ticks "Figma" and saves
    Then "Figma" is no longer in the "Not in your profile" items
    And "Figma" appears under "Added for this job" with the label "skill only"

  @happy @ac-1.3
  Scenario: The ATS keyword coverage counts the ticked term and no AI call is made
    Given the ATS keyword coverage of that Application is 4 of 9 keywords
    When the Candidate ticks "Figma" and saves
    Then the ATS keyword coverage is 5 of 9 keywords
    And no request is sent to Anthropic

  @happy @ac-1.3 @ac-5.6
  Scenario: The ATS score of the existing documents is shown as stale until regenerated
    When the Candidate ticks "Figma" and saves
    Then the ATS score card shows the score of the existing documents as stale
    And the stored documents are unchanged

  @boundary @ac-1.3
  Scenario: Ticking every gap term leaves an empty "Not in your profile" list
    When the Candidate ticks "Figma", "design systems", "CI/CD pipelines" and "frontend testing" and saves
    Then the "Not in your profile" items are empty
    And "Added for this job" lists four skill-only facts

  @sad @ac-1.3
  Scenario: The recompute is from the Career Profile in use plus added facts, not from a newer draft
    Given Career Profile version 2 is an unapproved draft that holds a fact stating "Figma"
    When the Candidate ticks "design systems" and saves
    Then the gap list is recomputed from Career Profile version 1 plus the added facts
    And "Figma" is still in the "Not in your profile" items

  @sad @ac-1.3
  Scenario: A gap term the approved Career Profile already states is not listed after the recompute
    Given Career Profile version 1 also contains the fact "F6" "Ran frontend testing with Jest at Brightwave Ltd"
    When the Candidate ticks "Figma" and saves
    Then "frontend testing" is not in the "Not in your profile" items
    And "Added for this job" lists only "Figma"

  # ══════════════════════════════════════════════════════════════
  Rule: A ticked term may be upgraded to a one-liner, and stays one fact (AC 1.4)
  # ══════════════════════════════════════════════════════════════

  @happy @ac-1.4
  Scenario: Adding a sentence and a role to a ticked term changes its kind and keeps one fact
    Given the added fact "CI/CD pipelines" exists on that Application as skill-only
    When the Candidate expands "Add a sentence" on "CI/CD pipelines" and saves "Set up GitHub Actions CI/CD pipelines at Acme" with the role "Frontend Engineer at Acme Ltd"
    Then the Application has exactly one added fact for "CI/CD pipelines"
    And that fact is a one-liner with the text "Set up GitHub Actions CI/CD pipelines at Acme" and the role "Frontend Engineer at Acme Ltd"
    And the label "skill only" is no longer shown on it

  @happy @ac-1.4
  Scenario: The upgraded fact keeps its gap term and its creation time
    Given the added fact "CI/CD pipelines" exists on that Application as skill-only, created at 2026-11-21 10:00
    When the Candidate saves "Set up GitHub Actions CI/CD pipelines at Acme" with the role "Frontend Engineer at Acme Ltd" on it
    Then the fact still answers the gap term "CI/CD pipelines"
    And the fact's creation time is 2026-11-21 10:00

  @validation @ac-1.4 @ac-2.1
  Scenario: Saving a sentence without a role on a ticked term is refused and the fact stays skill-only
    Given the added fact "CI/CD pipelines" exists on that Application as skill-only
    When the Candidate saves "Set up GitHub Actions CI/CD pipelines at Acme" on it with no role
    Then the page shows a message on the role field
    And the fact is still skill-only

  @sad @ac-1.4 @ac-4.2
  Scenario: A sentence cannot be added to a skill-only fact of a Frozen Application
    Given the added fact "CI/CD pipelines" exists on that Application as skill-only
    And that Application is in submission state "confirmed"
    When the Candidate saves "Set up GitHub Actions CI/CD pipelines at Acme" with the role "Frontend Engineer at Acme Ltd" on it
    Then the request is refused
    And the fact is still skill-only

  # ══════════════════════════════════════════════════════════════
  Rule: With no gap list the Candidate uses free entry (AC 1.5, OD-14)
  # ══════════════════════════════════════════════════════════════

  @empty @ac-1.5
  Scenario: An Application with no documents yet has no gap list and offers free entry
    Given the Candidate has the Application "Platform Engineer" at "Contoso Ltd" in state "prepared" with no documents
    When the Candidate opens that Application page
    Then the ATS score card shows no "Not in your profile" items
    And the "Add a fact" action is available

  @empty @ac-1.5
  Scenario: A pasted posting whose keywords are not known has no gap list
    Given the Candidate has the pasted-posting Application "Platform Engineer" at "Contoso Ltd" with no posting keywords
    When the Candidate opens that Application page
    Then the ATS score card shows no "Not in your profile" items
    And the "Add a fact" action is available

  @sad @ac-1.5
  Scenario: The gap list is read from the Application's current ATS result
    Given the Candidate regenerates the documents and the new ATS result has the gap terms "Figma" and "Storybook"
    When the Candidate opens the Application page
    Then the ATS score card lists "Figma" and "Storybook" as tickable items
    And "design systems" is not listed

  @sad @ac-1.5
  Scenario: A tick request on an Application with no ATS result is refused
    Given the Candidate has the Application "Platform Engineer" at "Contoso Ltd" in state "prepared" with no documents
    When a request ticks the term "Figma" as a skill-only fact for that Application
    Then the request is refused with the message "That term is not in this job's list. The list is refreshed."
    And no added fact is stored

  # ══════════════════════════════════════════════════════════════
  Rule: Un-ticking a saved term of an Editable Application removes its fact (AC 1.6)
  # ══════════════════════════════════════════════════════════════

  @happy @ac-1.6 @ac-4.1
  Scenario: Un-ticking a saved skill-only term removes its fact and returns it to the gap list
    Given the added fact "Figma" exists on that Application as skill-only
    When the Candidate un-ticks "Figma"
    Then the Application has no added fact for "Figma"
    And "Figma" is back in the "Not in your profile" items

  @sad @ac-1.6 @ac-4.2
  Scenario: Un-ticking is refused on a Frozen Application
    Given the added fact "Figma" exists on that Application as skill-only
    And that Application is in submission state "confirmed"
    When a request un-ticks "Figma"
    Then the request is refused with a clear status
    And the added fact "Figma" is still stored

  @sad @ac-1.6 @ac-4.4
  Scenario: Un-ticking is refused while documents are generating
    Given the added fact "Figma" exists on that Application as skill-only
    And that Application is in state "generating"
    When a request un-ticks "Figma"
    Then the request is refused
    And the page says to wait

  @duplicate @ac-1.6
  Scenario: Un-ticking a term that is already gone does nothing harmful
    Given the added fact "Figma" exists on that Application as skill-only
    And the Candidate un-ticks "Figma"
    When the Candidate un-ticks "Figma" again
    Then no added fact exists for "Figma"
    And the page shows the current list

  @boundary @ac-1.6
  Scenario: Un-ticking a term whose fact was upgraded to a one-liner removes the one-liner
    Given the added fact "CI/CD pipelines" exists on that Application as a one-liner "Set up GitHub Actions CI/CD pipelines at Acme" with the role "Frontend Engineer at Acme Ltd"
    When the Candidate un-ticks "CI/CD pipelines"
    Then the Application has no added fact for "CI/CD pipelines"
    And "CI/CD pipelines" is back in the "Not in your profile" items

  # ══════════════════════════════════════════════════════════════
  Rule: Limits: 10 one-liner facts, a 40 skill-only ceiling, no limit that blocks a 12-term list (AC 1.7, OD-11)
  # ══════════════════════════════════════════════════════════════

  @happy @ac-1.7
  Scenario: A twelve-term gap list can be ticked in full
    Given that Application's documents carry an ATS result with twelve gap terms
    When the Candidate ticks all twelve terms and saves
    Then the Application has twelve skill-only facts
    And no limit message is shown

  @boundary @ac-1.7
  Scenario: The tenth one-liner fact is accepted
    Given that Application has 9 one-liner facts
    When the Candidate adds a tenth one-liner "Built a Storybook library at Acme" with the role "Frontend Engineer at Acme Ltd"
    Then the Application has 10 one-liner facts

  @boundary @ac-1.7
  Scenario: The eleventh one-liner fact is refused with a message naming the limit
    Given that Application has 10 one-liner facts
    When the Candidate adds an eleventh one-liner "Built a Storybook library at Acme" with the role "Frontend Engineer at Acme Ltd"
    Then the request is refused with the message "You can add up to 10 sentences for one job."
    And the Application still has 10 one-liner facts

  @boundary @ac-1.7
  Scenario: Skill-only facts do not count toward the 10 one-liner limit
    Given that Application has 10 one-liner facts
    When the Candidate ticks "Figma" and saves
    Then the Application has 10 one-liner facts and 1 skill-only fact

  @boundary @ac-1.7
  Scenario: Upgrading a skill-only fact to a one-liner counts as the tenth, not the eleventh
    Given that Application has 9 one-liner facts and the skill-only fact "Figma"
    When the Candidate saves "Designed 12 Figma prototypes for the checkout at Acme" with the role "Frontend Engineer at Acme Ltd" on "Figma"
    Then the Application has 10 one-liner facts and no skill-only fact "Figma"

  @boundary @ac-1.7
  Scenario: Upgrading a skill-only fact is refused when it would be the eleventh one-liner
    Given that Application has 10 one-liner facts and the skill-only fact "Figma"
    When the Candidate saves "Designed 12 Figma prototypes for the checkout at Acme" with the role "Frontend Engineer at Acme Ltd" on "Figma"
    Then the request is refused with the message "You can add up to 10 sentences for one job."
    And "Figma" is still skill-only

  @boundary @ac-1.7
  Scenario: The fortieth skill-only fact is accepted
    Given that Application has 39 skill-only facts
    When a request ticks one more gap term
    Then the Application has 40 skill-only facts

  @boundary @ac-1.7
  Scenario: The forty-first skill-only fact is refused by the safety ceiling
    Given that Application has 40 skill-only facts
    When a request ticks one more gap term
    Then the request is refused with a message naming the limit
    And the Application still has 40 skill-only facts

  @boundary @ac-1.7
  Scenario: A multi-tick save that would pass the ceiling stores none of its terms
    Given that Application has 39 skill-only facts
    When a request ticks two more gap terms in one action
    Then the request is refused with a message naming the limit
    And the Application still has 39 skill-only facts

  # ══════════════════════════════════════════════════════════════
  Rule: The API enforces every limit and rule, whatever the web page did (AC 1.8)
  # ══════════════════════════════════════════════════════════════

  @validation @ac-1.8 @ac-1.7
  Scenario: A request that bypasses the web form cannot pass the one-liner limit
    Given that Application has 10 one-liner facts
    When a request adds an eleventh one-liner directly to the API
    Then the request is refused
    And the Application still has 10 one-liner facts

  @validation @ac-1.8 @ac-3.2
  Scenario: A request that bypasses the web form cannot skip the Affirmation
    When a request ticks "Figma" without the Affirmation directly to the API
    Then the request is refused
    And no added fact is stored

  @validation @ac-1.8 @ac-2.1
  Scenario: A request that bypasses the web form cannot add a one-liner without a role
    When a request adds the one-liner "Set up GitHub Actions CI/CD pipelines at Acme" with the Affirmation and no role directly to the API
    Then the request is refused
    And no added fact is stored

  @happy @ac-1.8
  Scenario Outline: The same controls work on mobile and desktop
    Given the Candidate uses a <device> viewport
    When the Candidate ticks "Figma" and saves
    Then the Application has one skill-only fact "Figma"
    And the ticked term, the "Add a sentence" action and the role choice are all reachable without horizontal scrolling

    Examples:
      | device  |
      | mobile  |
      | desktop |

  # ══════════════════════════════════════════════════════════════
  Rule: A term ticked twice is refused as already added (AC 1.9)
  # ══════════════════════════════════════════════════════════════

  @duplicate @ac-1.9
  Scenario: Ticking a term that is already added is refused
    Given the added fact "Figma" exists on that Application as skill-only
    When a request ticks "Figma" again
    Then the request is refused with the message "Figma is already added."
    And the Application has exactly one fact for "Figma"

  @duplicate @ac-1.9
  Scenario Outline: The duplicate check ignores case and surrounding spaces
    Given the added fact "Figma" exists on that Application as skill-only
    When a request ticks the term "<variant>"
    Then the request is refused as already added
    And the Application has exactly one fact for "Figma"

    Examples:
      | variant   |
      | figma     |
      | FIGMA     |
      |  Figma    |
      | Figma     |

  @duplicate @ac-1.9
  Scenario: A double-tapped save stores one fact
    When the Candidate taps the save action twice for the tick of "Figma"
    Then the Application has exactly one added fact "Figma"

  @concurrent @ac-1.9 @ac-4.5
  Scenario: Two simultaneous ticks of the same term store one fact
    When two requests tick "Figma" for that Application at the same time
    Then exactly one request succeeds
    And the other fails with a conflict or already-added message

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1 (7 Rules)
# Source ACs:        1.1 to 1.9
# Path coverage:     happy, sad, validation, boundary, empty, duplicate, concurrent
# ─────────────────────────────────────────────────────────────────────
