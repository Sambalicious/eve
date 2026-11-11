# r1: blocked runs quote the first failed sentence; gaps G1 to G12 closed
# Source: EPIC-0014 prd.r1.md, user story 5 (and 4, 6, 9); AC 3 (Greeting row), AC 5.1 to 5.8, AC 2.2 (the
#         distinctive-name prompt test), Edge cases "Name in a right-to-left script", "Name that is a title only", and
#         the orchestrator decisions G2 (tabs), G3 (Copy and Open in email wait for an unsaved name; their scenarios
#         are in outreach-copy-and-email.feature), G4 (Write saves a valid typed name first) and that a
#         whitespace-only name clears the saved name. The Reader's name never appears in the first failed sentence of
#         a blocked Run (AC 7.10): that scenario is in outreach-blocked-quote.feature.
#
# Glossary (applies to every step):
# - "the Reader": the person the Candidate will send the text to. Eve does not know who they are.
# - "block": the panel of one Kind in the Outreach section. The section is a tablist (decision G2); a step that names
#   a block reads it with that Kind's tab selected.
# - "types N ... and does not save it": the Reader name field holds N and the Candidate has not used Save name. The
#   name is then "unsaved" (decision G3).
# - "saves the Reader name N for the <Kind>": the Candidate types N in that block's Reader name field and uses its
#   save action. The name is stored per Application and Kind. "clears" saves a blank name.
# - Greeting forms, written by Eve's code and never by the model. Provisional literals from the PRD; their wording
#   belongs to the Copywriter, so a copy-deck change changes these literals only:
#     named name:                  "Hi {name},"
#     blank, Referral/Introduction: "Hello,"
#     blank, Application note:      no greeting line and no blank line before the body
#   A greeting is followed by one blank line.
# - "the usual reply": the fake model reply holding the F1 statement, the F3 statement and, for a Referral request
#   or Introduction, an Ask sentence. Its body is the same for every name.
# - "no model call": no request to Anthropic is made, no cost is reserved and no metering row is written.
# - "the field error": the C-OM-37 message shown beside the field, never a toast.

Feature: The Reader's name, typed by the Candidate and used only in the greeting
  As a Candidate
  I want to type the Reader's name once and have the greeting use it
  So that the text does not read as a mass message and Eve never guesses a name

  Background:
    Given the Candidate "sam@example.com" is signed in
    And Career Profile version 1 is approved
    And Career Profile version 1 contains the facts:
      | fact id | fact                                                                                         |
      | F1      | Built a React and TypeScript merchant dashboard from scratch to production at Brightwave Ltd |
      | F3      | Mentored 6 junior developers                                                                 |
    And Anthropic is approved and the server's API key is configured
    And automation is running
    And the Candidate has the Application "Senior Frontend Engineer" at "Northwind Labs" in state "documents_ready"

  # ══════════════════════════════════════════════════════════════
  Rule: The name is optional and Eve never supplies one
  # ══════════════════════════════════════════════════════════════

  @happy @ac-5.1
  Scenario: The Reader name field starts empty on every Kind
    When the Candidate opens the Northwind Labs Application detail page
    Then the Reader name field of each of the three Kinds is empty, each read with its tab selected

  @happy @ac-5.1
  Scenario: Eve never fills or suggests a name, even when the posting names a person
    Given the Application's posting text is "Questions? Write to our engineering manager Dana Whitfield at Northwind Labs."
    When the Candidate writes the "Introduction" and the Run ends "ready"
    Then the Reader name field in every block is still empty
    And the Ready text does not hold "Dana" or "Whitfield"

  @happy @ac-5.1 @ac-3
  Scenario Outline: A blank name gives the blank-name greeting for each Kind
    Given the next <kind> reply is the usual reply
    When the Candidate writes the "<kind>" with a blank Reader name
    Then the Run ends "ready"
    And the Ready text starts with <start>

    Examples:
      | kind             | start                                                           |
      | Referral request | the line "Hello," followed by one blank line, then the body     |
      | Introduction     | the line "Hello," followed by one blank line, then the body     |
      | Application note | the first sentence of the body, with no greeting line           |

  # ══════════════════════════════════════════════════════════════
  Rule: A saved name is trimmed, collapsed and checked
  # ══════════════════════════════════════════════════════════════

  @validation @ac-5.2
  Scenario Outline: A name made of letters, spaces, hyphens, apostrophes and full stops is saved
    When the Candidate saves the Reader name "<typed>" for the "Referral request"
    Then the stored Reader name is "<stored>"
    And no field error is shown

    Examples:
      | typed                                      | stored                                     |
      | Amara Okafor                               | Amara Okafor                               |
      | Jean-Luc Picard                            | Jean-Luc Picard                            |
      | Shaun O'Brien                              | Shaun O'Brien                              |
      | Shaun O’Brien                              | Shaun O’Brien                              |
      | St. John                                   | St. John                                   |
      | María José                                 | María José                                 |
      | 李伟                                       | 李伟                                       |
      | محمد علي                                   | محمد علي                                   |
      | Dr.                                        | Dr.                                        |

  @validation @ac-5.2
  Scenario: A name is trimmed and its inner whitespace collapsed before it is saved
    When the Candidate saves the Reader name "  Amara   Okafor  " for the "Referral request"
    Then the stored Reader name is "Amara Okafor"

  @boundary @ac-5.2
  Scenario Outline: A name of 1 to 40 characters is saved and one of 41 is refused
    When the Candidate saves the Reader name "<typed>" for the "Introduction"
    Then <result>

    Examples:
      | typed                                      | result                                                                              |
      | A                                          | the stored Reader name is "A"                                                       |
      | Alexandria Wilhelmina Montgomery-Smithes   | the stored Reader name is "Alexandria Wilhelmina Montgomery-Smithes"                |
      | Alexandria Wilhelmina Montgomery-Smithess  | the field error <copy:C-OM-37> is shown beside the field and nothing is saved       |

  @validation @ac-5.2
  Scenario Outline: A name that is not letters, spaces, hyphens, apostrophes and full stops is refused beside the field
    Given the "Referral request" has the saved Reader name "Amara Okafor"
    When the Candidate saves the Reader name "<typed>" for the "Referral request"
    Then the field error <copy:C-OM-37> is shown beside the Reader name field
    And no toast is shown
    And the stored Reader name is still "Amara Okafor"

    Examples:
      | typed                                  | why                              |
      | Amara2                                 | digit                            |
      | amara@northwind                        | at sign                          |
      | Amara/Okafor                           | slash                            |
      | Amara: CEO                             | colon                            |
      | Amara (CTO)                            | bracket                          |
      | Amara 🚀                               | emoji                            |
      | www.amara.dev                          | link-shaped text                 |
      | https://linkedin.com/in/amara          | link-shaped text                 |
      | -                                      | no letter                        |
      | '.                                     | no letter                        |

  @validation @ac-5.2
  Scenario: A name with a line break is refused
    Given the "Referral request" has the saved Reader name "Amara Okafor"
    When the Candidate saves a Reader name made of "Amara", a line break and "Okafor" for the "Referral request"
    Then the field error <copy:C-OM-37> is shown beside the Reader name field
    And the stored Reader name is still "Amara Okafor"

  # Decision (CURRENT.md): a name that is only whitespace trims to blank, which is allowed (the field is optional), so
  # it clears the saved name.
  @boundary @ac-5.1 @ac-5.2 @decision-whitespace
  Scenario Outline: A name of only whitespace clears the saved name
    Given the "Referral request" has the saved Reader name "Amara Okafor"
    When the Candidate saves a Reader name made of <whitespace> for the "Referral request"
    Then no Reader name is stored for the "Referral request"
    And no field error is shown
    And the Reader name field of the "Referral request" is empty

    Examples:
      | whitespace                 |
      | three spaces               |
      | a tab                      |
      | two spaces and a tab       |

  # ══════════════════════════════════════════════════════════════
  Rule: Eve uses the name exactly as typed
  # ══════════════════════════════════════════════════════════════

  @happy @ac-5.3
  Scenario Outline: The greeting repeats the saved name unchanged
    Given the next Referral request reply is the usual reply
    And the Candidate saved the Reader name "<typed>" for the "Referral request"
    When the Candidate writes the "Referral request"
    Then the Ready text starts with the line "Hi <typed>," followed by one blank line

    Examples:
      | typed               |
      | amara okafor        |
      | AMARA OKAFOR        |
      | Okafor              |
      | Amara Chidi Okafor  |
      | Dr. Amara           |

  @happy @ac-5.3
  Scenario: A right-to-left name is shown in the greeting as typed
    Given the next Introduction reply is the usual reply
    And the Candidate saved the Reader name "محمد علي" for the "Introduction"
    When the Candidate writes the "Introduction"
    Then the Ready text starts with the line "Hi محمد علي," followed by one blank line

  # ══════════════════════════════════════════════════════════════
  Rule: Changing the name changes only the greeting, for free
  # ══════════════════════════════════════════════════════════════

  @happy @ac-5.4
  Scenario: Saving a name changes the greeting on the page, the clipboard and the mailto body at once
    Given the "Referral request" has a Ready text with the blank-name greeting "Hello," and a body, written from Career Profile version 1 on 2026-11-09
    When the Candidate saves the Reader name "Amara Okafor" for the "Referral request"
    Then the Ready text shown starts with the line "Hi Amara Okafor,"
    And the text on the clipboard after Copy starts with the line "Hi Amara Okafor,"
    And the mailto body starts with the line "Hi Amara Okafor,"

  @happy @ac-5.4
  Scenario: Clearing a name restores the blank-name greeting
    Given the "Introduction" has a Ready text with the greeting "Hi Dana Whitfield," and a body
    When the Candidate clears the Reader name for the "Introduction"
    Then the Ready text shown starts with the line "Hello,"
    And the text on the clipboard after Copy starts with the line "Hello,"

  @happy @ac-5.4
  Scenario: Clearing the name of an Application note removes the greeting and its blank line
    Given the "Application note" has a Ready text with the greeting "Hi Dana Whitfield," and a body
    When the Candidate clears the Reader name for the "Application note"
    Then the Ready text shown starts with the first sentence of the body
    And the text on the clipboard after Copy starts with the first sentence of the body

  @happy @ac-5.4 @ac-10.6
  Scenario: Saving or clearing a name makes no model call, costs nothing and leaves the body, version and date alone
    Given the "Referral request" has a Ready text written from Career Profile version 1 on 2026-11-09
    When the Candidate saves the Reader name "Amara Okafor" for the "Referral request"
    And the Candidate clears the Reader name for the "Referral request"
    Then there was no model call
    And no cost was reserved and no metering row was written
    And the body, the profile version and the written date of the Ready text are unchanged

  # ══════════════════════════════════════════════════════════════
  Rule: A name can be saved while a Run is in flight or automation is paused
  # ══════════════════════════════════════════════════════════════

  @happy @ac-5.5
  Scenario Outline: Saving a name is allowed in these situations
    Given <situation>
    When the Candidate saves the Reader name "Amara Okafor" for the "Referral request"
    Then the stored Reader name is "Amara Okafor"
    And no field error is shown

    Examples:
      | situation                                                    |
      | the global pause is on                                       |
      | the cost-ceiling pause is on                                 |
      | a Run is in flight for the "Referral request"                |

  @boundary @ac-5.4 @ac-5.5
  Scenario: A name saved while a Run is in flight greets the text the Run produces
    Given a Run for the "Referral request" is in flight
    And the Candidate saves the Reader name "Amara Okafor" for the "Referral request"
    When the Run completes with a Ready text
    Then the Ready text starts with the line "Hi Amara Okafor,"

  # ══════════════════════════════════════════════════════════════
  Rule: The name is stored per Application and Kind and survives a reload and a rewrite
  # ══════════════════════════════════════════════════════════════

  @happy @ac-5.6
  Scenario: A name typed before the first Write appears in the first Ready text
    Given the next Referral request reply is the usual reply
    And the Candidate saved the Reader name "Amara Okafor" for the "Referral request"
    When the Candidate writes the "Referral request" for the first time
    Then the Ready text starts with the line "Hi Amara Okafor,"

  @happy @ac-5.7
  Scenario: The name is shown back after a reload
    Given the Candidate saved the Reader name "Amara Okafor" for the "Referral request"
    When the Candidate reloads the Application detail page
    Then the Reader name field in the "Referral request" block shows "Amara Okafor"

  @happy @ac-5.7
  Scenario: The name is kept when the Candidate writes again
    Given the "Referral request" has a Ready text and the saved Reader name "Amara Okafor"
    And the next Referral request reply is the usual reply
    When the Candidate writes the "Referral request" again
    Then the stored Reader name is still "Amara Okafor"
    And the new Ready text starts with the line "Hi Amara Okafor,"

  @happy @ac-5.7
  Scenario: A name belongs to one Kind only
    Given the Candidate saved the Reader name "Amara Okafor" for the "Referral request"
    When the Candidate opens the Northwind Labs Application detail page
    Then the Reader name field in the "Introduction" block is empty
    And the Reader name field in the "Application note" block is empty

  @happy @ac-5.7 @ac-9.5
  Scenario: A name belongs to one Application only
    Given the Candidate has a second Application "Senior Frontend Engineer" at "Northwind Labs" in state "documents_ready"
    And the Candidate saved the Reader name "Amara Okafor" for the "Referral request" of the first Application
    When the Candidate opens the second Application's detail page
    Then the Reader name field in its "Referral request" block is empty

  # ══════════════════════════════════════════════════════════════
  Rule: Write saves a valid typed name first, then starts the Run
  # ══════════════════════════════════════════════════════════════
  # Decision G4. Whether the api does it in one request or two is not asserted.

  @happy @ac-5.6 @decision-g4
  Scenario: A valid name typed and not saved is saved by Write and greets the first text
    Given the next Referral request reply is the usual reply
    And the Candidate typed "Amara Okafor" in the Reader name field of the "Referral request" and did not save it
    When the Candidate uses Write on the "Referral request"
    Then the Reader name "Amara Okafor" is stored for the "Referral request" before the Run starts
    And the Run ends "ready"
    And the Ready text starts with the line "Hi Amara Okafor," followed by one blank line

  @happy @ac-5.7 @decision-g4
  Scenario: A changed name typed and not saved is saved by Write again and greets the new text
    Given the "Referral request" has a Ready text and the saved Reader name "Amara Okafor"
    And the Candidate typed "Dana Whitfield" in the Reader name field of the "Referral request" and did not save it
    And the next Referral request reply is the usual reply
    When the Candidate uses "Write again" on the "Referral request"
    Then the stored Reader name is "Dana Whitfield"
    And the new Ready text starts with the line "Hi Dana Whitfield,"

  # [assumption] The decision covers a valid name. For a refused name, Write shows the field error and starts no Run,
  # rather than writing with a name Eve cannot save (see the TL;DR of this folder).
  @sad @ac-5.2 @decision-g4
  Scenario: A refused name typed and not saved stops Write with the field error
    Given the "Referral request" has the saved Reader name "Amara Okafor"
    And the Candidate typed "Amara2" in the Reader name field of the "Referral request" and did not save it
    When the Candidate uses Write on the "Referral request"
    Then the field error <copy:C-OM-37> is shown beside the Reader name field
    And no toast is shown
    And no Run starts, no model call is made and no cost is reserved
    And the stored Reader name is still "Amara Okafor"

  # ══════════════════════════════════════════════════════════════
  Rule: The name never leaves Eve and is never recorded elsewhere
  # ══════════════════════════════════════════════════════════════

  @happy @ac-5.8 @ac-2.2
  Scenario: A distinctive name is absent from every request to Anthropic
    Given the Candidate saved the Reader name "Zephyrine Quillfeather" for the "Referral request"
    And the next Referral request reply is the usual reply
    When the Candidate writes the "Referral request"
    Then the generation prompt does not hold "Zephyrine" or "Quillfeather"
    And the meaning-check request does not hold "Zephyrine" or "Quillfeather"

  @happy @ac-5.8
  Scenario: The name is absent from logs, emails, the daily summary and analytics
    Given the Candidate saved the Reader name "Zephyrine Quillfeather" for the "Introduction"
    And the Candidate writes the "Introduction" and the Run ends "ready"
    When the daily summary and every notification email for the day are built
    Then no log line holds "Zephyrine" or "Quillfeather"
    And no email and no daily summary holds that name or mentions that an Outreach Message exists
    And no analytics event holds that name

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1 (8 Rules)
# Total scenarios:   27  (outlines counted once; 27 automated, 0 @manual)
# Path coverage:     happy, sad, validation, boundary
# Gaps:              None for AC 5.1 to 5.8 and decisions G4 and whitespace-only. Deletion of the name with the details
#                    is in outreach-retention-and-ownership.feature. The refused-name Write case is an assumption.
# ─────────────────────────────────────────────────────────────────────
