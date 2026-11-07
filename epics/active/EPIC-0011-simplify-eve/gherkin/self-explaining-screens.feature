# Source: EPIC-0011 prd.r1.md — R8 (AC-8.1 to AC-8.4), audience decision (strangers, no prior explanation).
# Shared fixtures: see navigation.feature header. "bisi@example.com" is a non-Operator with a profile in use.
# Copy not fixed by the PRD is PENDING-COPY(<meaning>); QA asserts the copy-deck text.

Feature: Self-explaining screens
  As a stranger who signs up
  I want every screen to say what it is for
  So that I need no glossary or call

  @happy @AC-8.1
  Scenario Outline: Each default-path screen opens with a one-sentence description
    Given "bisi@example.com" with Advanced off
    When she opens <screen>
    Then the first text under the heading is one plain sentence PENDING-COPY(what <screen> is for)
    And it is on the screen itself, not in a tooltip or help page

    Examples:
      | screen       |
      | Upload       |
      | Home         |
      | Jobs         |
      | Find jobs    |
      | Applications |
      | Profile      |
      | Settings     |

  @boundary @AC-8.1
  Scenario: The description is exactly one sentence
    When the copy deck for default-path screen descriptions is checked
    Then each description is one sentence

  @happy @AC-8.2
  Scenario Outline: Every empty state says what will appear and gives the one action
    Given <empty state>
    Then the screen says PENDING-COPY(what will appear)
    And exactly one action fills it: <action>

    Examples:
      | empty state                          | action                       |
      | Home with no applications            | paste a job                  |
      | Jobs with no postings                | paste a job or find jobs     |
      | Find jobs with no Hiring posts       | set up job alerts            |
      | Applications with no applications    | prepare resume and cover letter |
      | the Not a match tab with nothing     | none, it explains            |
      | Profile with no profile in use       | upload your resume           |

  @happy @AC-8.3
  Scenario Outline: A domain term appears only with its explanation
    When the copy audit scans default-path screens
    Then <term> appears only where it is explained in the same or the next sentence

    Examples:
      | term           |
      | Career Profile |
      | Match          |
      | Eligibility    |
      | Override       |
      | Job Source     |
      | Alert feed     |

  @happy @AC-8.3
  Scenario: The Copywriter's audit lists every exception
    Then every default-path use of a domain term not explained nearby is listed as an exception in the copy audit

  @happy @AC-8.3
  Scenario: Words come from the R4 vocabulary and the nav names
    When the copy audit scans default-path screens
    Then status words are only those in the R4 vocabulary
    And nav names are only the six fixed names

  @happy @AC-8.4
  Scenario Outline: No default-path screen needs an automation concept
    Given "bisi@example.com" with Advanced off completes the main task of <screen>
    Then the words <concepts> do not appear

    Examples:
      | screen       | concepts                           |
      | Upload       | gate, cap, pause, ceiling, sample  |
      | Home         | gate, cap, pause, ceiling, sample  |
      | Jobs         | gate, cap, pause, ceiling, sample  |
      | Applications | gate, cap, pause, ceiling, sample  |

  @boundary @AC-8.4
  Scenario: A pause banner is the allowed exception and explains itself
    Given a global pause is active
    When "bisi@example.com" opens Home
    Then the banner explains the delay in plain words and needs no automation concept to understand
