# r1: blocked runs quote the first failed sentence; gaps G1 to G12 closed
# r3: per-sentence 400 limit in budget scenarios, C-OM-53 for the quote label
# Source: EPIC-0014 prd.r1.md, user stories 1, 2, 3, 10; AC 2.9, AC 3 (Greeting, Ask sentence, Sign-off rows as they
#         shape a Kind), AC 4.1 to 4.6, AC 7.10, AC 2.2 (prompt states the body budget is AC 4.2 here). (r1) A blocked
#         Run stores no text but stores its first failed sentence; an over_budget Run stores no sentence (AC 4.4).
#         How the sentence is shown and cleared is in outreach-blocked-quote.feature.
#
# Kinds and budgets:
#   | Kind             | Greeting                  | Total budget | Body budget | Ask sentence |
#   | Referral request | yes                       | 600          | 550         | yes, asks for a referral or to pass details on |
#   | Introduction     | yes                       | 800          | 750         | yes, asks for a short conversation or the right person |
#   | Application note | only if a name is typed   | 500          | 450         | none |
#   The body budget is 50 less than the total. It applies whether or not a greeting is shown (AC 4.2: the prompt
#   states it and the code measures the body after every other check).
#
# Glossary (applies to every step):
# - "the next <Kind> reply holds the sentences": the fake model reply. Each row has a label (statement or ask),
#   the sentence, and the fact ids it cites ("none" when it cites nothing).
# - "the usual reply" for a Kind:
#     Referral request: statement "I built a React and TypeScript merchant dashboard from scratch to production
#       at Brightwave Ltd." citing F1; statement "I mentored 6 junior developers." citing F3; ask "Would you be
#       open to referring me for {role_phrase} at {company_phrase}, with no pressure at all if the answer is
#       no?" (r7: the tokens are filled in the Ready text, as "the Senior Frontend Engineer role at Northwind Labs")
#     Introduction: the F1 statement above; statement "I cut our release cycle from 2 weeks to 3 days." citing
#       F4; ask "Could we have a short conversation, or could you point me to the right person?"
#     Application note: the F1 statement and the F3 statement above. No ask.
# - "a statement of N characters", "an ask of N characters": a fake sentence of exactly that length that cites a
#   fact of the approved version and passes every claim rule. Body length = the sentence lengths plus one space
#   between neighbouring sentences. N is at most 400, the write schema's per-sentence limit (architecture.r1.md D13).
#   A longer sentence ends "invalid_output" and is only used in the scenario that says so. A body longer than 400 is
#   built from several sentences.
# - "the body": the text without its greeting and the blank line after it.
# - "the character count": the figure beside the text. It is the same figure a test measures on the copied text.
#   It is informational only (decision G9); no step here expects a warning about a third party's limit.
# - "block": the panel of one Kind in the Outreach section. The section is a tablist (decision G2); a step that names
#   a block reads it with that Kind's tab selected.
# - "the first failed sentence": the first sentence of the reply, in the model's order, that failed a rule. An Ask
#   sentence counts; a sentence removed only for length never does (AC 7.10).
#
# Not asserted, by design: "2 to 4 sentences", "3 to 5 sentences" and "an easy way to say no" are prompt
# guidance. Code enforces no sentence count and no minimum length (AC 4.5), and cannot judge an easy way to say no.

Feature: The three kinds of Outreach Message, their budgets and what happens on overshoot
  As a Candidate
  I want a Referral request, an Introduction and an Application note, each short enough to send
  So that a text fits a LinkedIn message, an email or a form field and never ends mid-sentence

  Background:
    Given the Candidate "sam@example.com" is signed in
    And Career Profile version 1 is approved
    And Career Profile version 1 contains the facts:
      | fact id | fact                                                                                         |
      | F1      | Built a React and TypeScript merchant dashboard from scratch to production at Brightwave Ltd |
      | F2      | Senior Frontend Engineer at Brightwave Ltd, 2021 to 2024                                     |
      | F3      | Mentored 6 junior developers                                                                 |
      | F4      | Cut release cycle from 2 weeks to 3 days                                                     |
    And Anthropic is approved and the server's API key is configured
    And automation is running
    And the Candidate has the Application "Senior Frontend Engineer" at "Northwind Labs" in state "documents_ready"

  # ══════════════════════════════════════════════════════════════
  Rule: The shape of each kind
  # ══════════════════════════════════════════════════════════════

  @happy @ac-3 @ac-4.5
  Scenario: A Referral request holds a greeting, statements, then an Ask sentence
    Given the Candidate saved the Reader name "Amara Okafor" for the "Referral request"
    And the next Referral request reply is the usual reply
    When the Candidate writes the "Referral request"
    Then the Ready text starts with the line "Hi Amara Okafor," followed by one blank line
    And after the blank line the Ready text holds the F1 statement, the F3 statement and the ask, in that order
    And the Ready text ends with the ask and holds no sign-off

  @happy @ac-3 @ac-4.5
  Scenario: An Introduction holds a greeting, statements, then an Ask sentence
    Given the Candidate saved the Reader name "Dana Whitfield" for the "Introduction"
    And the next Introduction reply is the usual reply
    When the Candidate writes the "Introduction"
    Then the Ready text starts with the line "Hi Dana Whitfield," followed by one blank line
    And after the blank line the Ready text holds the F1 statement, the F4 statement and the ask, in that order
    And the Ready text ends with the ask and holds no sign-off

  @happy @ac-3 @ac-4.5
  Scenario: An Application note holds statements only
    Given the next Application note reply is the usual reply
    When the Candidate writes the "Application note"
    Then the Ready text holds the F1 statement then the F3 statement
    And the Ready text holds no Ask sentence and no sign-off

  @validation @ac-3
  Scenario: An Ask sentence in an Application note is removed
    Given the next Application note reply holds the sentences:
      | label     | sentence                                                                                    | cites |
      | statement | I built a React and TypeScript merchant dashboard from scratch to production at Brightwave Ltd. | F1    |
      | ask       | Would you be open to a short conversation?                                                  | none  |
    When the Candidate writes the "Application note"
    Then the Ready text holds the F1 statement and no question

  @boundary @ac-4.5
  Scenario Outline: A short text is kept, because there is no minimum length
    Given the next <kind> reply holds the sentences:
      | label     | sentence                                                                                        | cites |
      | statement | I built a React and TypeScript merchant dashboard from scratch to production at Brightwave Ltd. | F1    |
      | ask       | <ask>                                                                                           | none  |
    When the Candidate writes the "<kind>"
    Then the Run ends "ready"
    And the Ready text holds exactly one statement and the ask

    Examples:
      | kind             | ask                                                                              |
      | Referral request | Would you be open to referring me for the Senior Frontend Engineer role?         |
      | Introduction     | Could we have a short conversation, or could you point me to the right person?   |

  # ── Nothing left to keep (AC 2.9, AC 4.5) ───────────────────

  @sad @ac-2.9 @ac-7.10
  Scenario Outline: A reply whose statements all fail ends blocked, stores no text and keeps its first failed sentence
    Given the next <kind> reply holds the sentences:
      | label     | sentence                                    | cites |
      | statement | I built the merchant dashboard in Angular.  | F1    |
      | statement | I mentored 12 junior developers.            | F3    |
      | ask       | <ask>                                       | none  |
    When the Candidate writes the "<kind>"
    Then the Run ends "blocked"
    And no Ready text is stored for the "<kind>"
    And the stored first failed sentence is "I built the merchant dashboard in Angular."
    And the block shows <copy:C-OM-26> and the quoted sentence "I built the merchant dashboard in Angular."

    Examples:
      | kind             | ask                                                                                |
      | Referral request | Would you be open to referring me for the Senior Frontend Engineer role?           |
      | Introduction     | Could we have a short conversation, or could you point me to the right person?     |

  @sad @ac-2.9 @ac-7.10
  Scenario: An Application note whose statements all fail ends blocked, stores no text and keeps its first failed sentence
    Given the next Application note reply holds the sentences:
      | label     | sentence                                    | cites |
      | statement | I built the merchant dashboard in Angular.  | F1    |
      | statement | I enjoy solving hard problems.              | none  |
    When the Candidate writes the "Application note"
    Then the Run ends "blocked"
    And no Ready text is stored for the "Application note"
    And the stored first failed sentence is "I built the merchant dashboard in Angular."
    And the block shows <copy:C-OM-26> and the quoted sentence "I built the merchant dashboard in Angular."

  @sad @ac-2.9 @ac-7.10
  Scenario Outline: A Referral request or Introduction with statements but no Ask sentence left ends blocked and quotes the failed ask
    Given the next <kind> reply holds the sentences:
      | label     | sentence                                                                                        | cites |
      | statement | I built a React and TypeScript merchant dashboard from scratch to production at Brightwave Ltd. | F1    |
      | ask       | <failing ask>                                                                                   | none  |
    When the Candidate writes the "<kind>"
    Then the Run ends "blocked"
    And no Ready text is stored for the "<kind>"
    And the stored first failed sentence is "<failing ask>"

    Examples:
      | kind             | failing ask                                                         |
      | Referral request | Would you refer me after my 8 years of React work?                   |
      | Introduction     | Could we speak for 15 minutes about the Platform team?               |

  @happy @ac-2.9
  Scenario: An Application note needs no Ask sentence to be kept
    Given the next Application note reply holds the sentences:
      | label     | sentence                                                                                        | cites |
      | statement | I built a React and TypeScript merchant dashboard from scratch to production at Brightwave Ltd. | F1    |
    When the Candidate writes the "Application note"
    Then the Run ends "ready"

  # ══════════════════════════════════════════════════════════════
  Rule: What the prompt tells the model about length
  # ══════════════════════════════════════════════════════════════

  @happy @ac-4.2
  Scenario Outline: The prompt states the body budget for the Kind
    When the Candidate writes the "<kind>"
    Then the generation prompt states a body budget of <body budget> characters

    Examples:
      | kind             | body budget |
      | Referral request | 550         |
      | Introduction     | 750         |
      | Application note | 450         |

  # ══════════════════════════════════════════════════════════════
  Rule: A body inside its budget is kept whole
  # ══════════════════════════════════════════════════════════════

  # Lengths: Referral 200 + 248 + 100 + 2 spaces = 550. Introduction 300 + 328 + 120 + 2 = 750.
  # Application note 200 + 249 + 1 space = 450.
  @boundary @ac-4.1 @ac-4.2
  Scenario Outline: A body exactly at its budget is kept with every sentence
    Given the next <kind> reply holds a first statement of <first> characters, a last statement of <last> characters and an ask of <ask> characters, where "none" means the reply has no ask
    When the Candidate writes the "<kind>"
    Then the Run ends "ready"
    And the body measures <body> characters and holds every sentence of the reply
    And the character count shows at most <total> characters

    Examples:
      | kind             | first | last | ask  | body | total |
      | Referral request | 200   | 248  | 100  | 550  | 600   |
      | Introduction     | 300   | 328  | 120  | 750  | 800   |
      | Application note | 200   | 249  | none | 450  | 500   |

  @boundary @ac-4.1
  Scenario Outline: The longest allowed Reader name never pushes the text over its total budget
    Given the Candidate saved the 40-character Reader name "Alexandria Wilhelmina Montgomery-Smithes" for the "<kind>"
    And the next <kind> reply fills the body to exactly <body> characters with sentences of at most 400 characters each
    When the Candidate writes the "<kind>"
    Then the Run ends "ready"
    And the character count is no more than <total> characters
    And the character count equals the length of the text as copied

    Examples:
      | kind             | body | total |
      | Referral request | 550  | 600   |
      | Introduction     | 750  | 800   |
      | Application note | 450  | 500   |

  @happy @ac-4.1
  Scenario: The character count is the same figure a test measures
    Given the next Referral request reply is the usual reply
    And the Candidate saved the Reader name "Amara Okafor" for the "Referral request"
    When the Candidate writes the "Referral request"
    Then the character count equals the number of characters the Candidate copies, counting each line break as one character

  # ══════════════════════════════════════════════════════════════
  Rule: A body over its budget loses whole statements from the end
  # ══════════════════════════════════════════════════════════════

  # Lengths: Referral 200 + 249 + 100 + 2 = 551, then 200 + 100 + 1 = 301. Introduction 300 + 329 + 120 + 2 = 751,
  # then 421. Application note 200 + 250 + 1 = 451, then 200.
  @sad @ac-4.3
  Scenario Outline: One character over budget removes the last statement, whole
    Given the next <kind> reply holds a first statement of <first> characters, a last statement of <last> characters and an ask of <ask> characters, where "none" means the reply has no ask
    When the Candidate writes the "<kind>"
    Then the Run ends "ready"
    And the last statement is absent from the Ready text
    And the first statement and every other sentence are present and unchanged
    And the body measures <kept> characters

    Examples:
      | kind             | first | last | ask  | kept |
      | Referral request | 200   | 249  | 100  | 301  |
      | Introduction     | 300   | 329  | 120  | 421  |
      | Application note | 200   | 250  | none | 200  |

  # Lengths: statements 300, 150, 120, ask 100. Body = 673. Without the last: 552. Without the last two: 401.
  @sad @ac-4.3
  Scenario: Statements are removed one at a time from the end until the body fits
    Given the next Referral request reply holds statements of 300, 150 and 120 characters and an ask of 100 characters
    When the Candidate writes the "Referral request"
    Then the Ready text holds the 300-character statement and the ask
    And the 150-character statement and the 120-character statement are absent
    And the body measures 401 characters

  @sad @ac-4.3
  Scenario: A middle statement is kept while a later statement is removed
    Given the next Introduction reply holds statements of 300, 200 and 150 characters and an ask of 120 characters
    When the Candidate writes the "Introduction"
    Then the Ready text holds the 300-character statement, the 200-character statement and the ask, in that order
    And the 150-character statement is absent

  # Lengths: Referral 100 + 100 + 400 + 2 = 602, then 100 + 400 + 1 = 501. Introduction 300 + 300 + 400 + 2 = 1002, then
  # 300 + 400 + 1 = 701. Every sentence is within the 400-character write limit.
  @sad @ac-4.3
  Scenario Outline: The Ask sentence is never removed to fit, even when it is the longest sentence
    Given the next <kind> reply holds statements of <first> and <second> characters and an ask of <ask> characters
    When the Candidate writes the "<kind>"
    Then the Ready text holds the <first>-character first statement and the ask
    And the <second>-character second statement is absent
    And the body measures <kept> characters

    Examples:
      | kind             | first | second | ask | kept |
      | Referral request | 100   | 100    | 400 | 501  |
      | Introduction     | 300   | 300    | 400 | 701  |

  @sad @ac-4.3
  Scenario: A removal never cuts a sentence short, never abbreviates and never touches the greeting
    Given the Candidate saved the Reader name "Amara Okafor" for the "Referral request"
    And the next Referral request reply holds a first statement of 200 characters, a last statement of 249 characters and an ask of 100 characters
    When the Candidate writes the "Referral request"
    Then every sentence in the Ready text is a complete sentence of the reply, unchanged character for character
    And the Ready text starts with the line "Hi Amara Okafor,"

  # ── Over budget with nothing left to remove (AC 4.4) ────────

  # Lengths: first statement 400 + ask 160 + 1 = 561 > 550.
  @sad @ac-4.4
  Scenario: The first statement and the Ask sentence alone are still too long
    Given the next Referral request reply holds a first statement of 400 characters, a second statement of 100 characters and an ask of 160 characters
    When the Candidate writes the "Referral request"
    Then the Run ends "over_budget"
    And no Ready text is stored for the "Referral request"
    And no first failed sentence is stored, because a sentence removed for length did not fail a claim rule
    And the block shows <copy:C-OM-27> with {max} 550 and no quoted sentence

  # The write schema refuses any reply sentence over 400 UTF-16 units (architecture.r1.md D13), so a reply holding
  # one ends "invalid_output" before any budget is measured. A single sentence can therefore never exceed an
  # Application note's 450-character body, and an Application note can never end "over_budget".
  @sad @ac-7.2 @ac-11.1
  Scenario Outline: A reply holding a sentence over 400 characters ends invalid_output, not over_budget
    Given the next <kind> reply is the usual reply except that its <sentence> is <length> characters long
    When the Candidate writes the "<kind>"
    Then the Run ends "invalid_output"
    And no Ready text is stored for the "<kind>"
    And no first failed sentence is stored
    And the block shows <copy:C-OM-24> and no quoted sentence

    Examples:
      | kind             | sentence        | length |
      | Application note | first statement | 460    |
      | Referral request | first statement | 401    |
      | Introduction     | ask             | 401    |

  # Lengths: first statement 400 + ask 400 + 1 = 801 > 750 once the 120-character role title and "Northwind Labs"
  # (14) are filled in. The model's own text is 400 + 300 + 1 = 701, which would fit.
  @sad @ac-4.4 @ac-4.6
  Scenario: A role title and company named in the text count toward the budget
    Given the Application's role title is a 120-character title and its company is "Northwind Labs"
    And the next Introduction reply holds a first statement of 400 characters and an ask whose own text is 300 characters and which writes the {role_phrase} and {company_phrase} tokens, so that the ask measures 400 characters once they are filled in
    When the Candidate writes the "Introduction"
    Then the Run ends "over_budget"
    And no Ready text is stored for the "Introduction"
    And no first failed sentence is stored

  # Lengths: statements 200 + 251 + 1 = 452 > 450. The greeting "Hi Amara Okafor," and its blank line add 19, so the
  # whole text would be 471, inside the 500 total. The body budget decides, so the last statement goes.
  @boundary @ac-4.2 @ac-4.3
  Scenario: The body budget applies even when the whole text would still fit the total budget
    Given the Candidate saved the Reader name "Amara Okafor" for the "Application note"
    And the next Application note reply holds a first statement of 200 characters and a last statement of 251 characters
    When the Candidate writes the "Application note"
    Then the Run ends "ready"
    And the last statement is absent from the Ready text
    And the body measures 200 characters

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1 (4 Rules)
# Total scenarios:   22  (outlines counted once; 22 automated, 0 @manual)
# Path coverage:     happy, sad, validation, boundary
# Gaps:              None for AC 2.9, 3 (shape rows), 4.1 to 4.6. The missing-Ask case (no sentence to quote) is in
#                    outreach-blocked-quote.feature (AC 7.10). An Application note cannot end over_budget: its
#                    longest sentence (400) is under its 450 body budget, so AC 4.4 is exercised on the Referral
#                    request and the Introduction only.
# ─────────────────────────────────────────────────────────────────────
