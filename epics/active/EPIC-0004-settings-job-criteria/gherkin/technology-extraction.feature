# Revised r10: AC 4.12 per-evaluation technology check allowance (O5, G8, prd.r4.md)
# Revised r9: SEC-011 / CR-02, the posting detail page ignores a malformed stored technology entry (prd.r3.md AC 4.4, 5.11)
# Revised r8: AC 4.11 quote verification bounds, 64-occurrence boundary (QA-10, prd.r3.md r3b)
# Revised r7: D2 drops the failed-check retry row (QA-08; no retry path exists); D3 adds AC 4.10 bidi quote drop (SEC-005) (prd.r3.md)
# Revised r6: re-pasting a known link triggers no fetch or evaluation (EPIC-0001); AC 4.6 outline rows are a cost-pause release and a failed-check retry (prd.r2.md r2b)
# Revised r5: QA-01, pre-submission check is not an evaluation; no model call, no technology data (prd.r2.md AC 4.6)
# Revised r1 against prd.r1.md
# Source: EPIC-0004 prd.r4.md — User story 3; Acceptance criteria 4.1–4.12 (with 3.5 for the shared alias table)
# AC 4.8: an omitted or non-array `technologies` field never fails the evaluation; it records "no technology data"
#   (not checked). Only a valid array is technology data; a valid empty array, or one whose items are all dropped,
#   means zero technologies. AC 4.9: items are checked in model order and dropped individually; the first 40 that
#   pass are kept and the rest discarded; dropped items never affect other verdicts.
# The existing single model call per posting also returns `technologies`: up to 40 items, each a name (1 to 60
#   characters) and a verbatim quote. A quote not found in the posting text (same normalised substring check as
#   other extracted quotes) drops the item. A name must be one the posting uses, or its canonical form through
#   the AC 3.5 alias table. Any other name is dropped.
# "Technology data" exists only for postings evaluated after this epic. "No technology data" (evaluated before
#   this epic) differs from "zero verified technologies" (evaluated after, none found).
# The extraction quality bar (Open question 3: recall >= 90%, precision >= 95% on 30 hand-labelled postings) is a
#   QA sign-off check, written here as @manual.

Feature: Technology extraction from Job Postings
  As the Candidate
  I want Eve to recognise a posting's frameworks and technologies from its text, with proof
  So that the technology rule acts on what the employer actually wrote

  Background:
    Given the Career Profile is approved
    And the Anthropic provider is approved

  # ── Happy path ──────────────────────────────────────────────

  @happy @ac-4.1
  Scenario: Technologies come from the existing single model call
    Given a new Job Posting whose text contains "You will build features in React and TypeScript on a Node.js backend."
    When the assistant evaluates the Job Posting
    Then exactly one model call is made for the Job Posting
    And the verified technologies are "React", "TypeScript" and "Node.js"
    And each verified technology has the quote "You will build features in React and TypeScript on a Node.js backend."

  @happy @ac-4.2
  Scenario: The model may return the canonical name when the alias table maps it
    Given a new Job Posting whose text contains "Our frontend is ReactJS with a Golang API."
    And the model returns the technologies "React" quoting "Our frontend is ReactJS" and "Go" quoting "a Golang API"
    When the assistant evaluates the Job Posting
    Then the verified technologies are "React" and "Go"

  @happy @ac-4.2
  Scenario: A name the posting uses verbatim is kept
    Given a new Job Posting whose text contains "Experience with Elixir and Phoenix is a plus."
    And the model returns the technology "Phoenix" quoting "Experience with Elixir and Phoenix is a plus."
    When the assistant evaluates the Job Posting
    Then the verified technologies include "Phoenix"

  @happy @ac-4.2
  Scenario: A quote is matched with the same normalisation as other extracted quotes
    Given a new Job Posting whose text contains "Strong   experience with\nKubernetes  and Terraform."
    And the model returns the technology "Kubernetes" quoting "Strong experience with Kubernetes and Terraform."
    When the assistant evaluates the Job Posting
    Then the verified technologies include "Kubernetes"

  @happy @ac-4.4
  Scenario: The posting detail page lists verified technologies with their quotes
    Given a Job Posting evaluated after this epic has the verified technologies:
      | name       | quote                                           |
      | React      | You will build features in React and TypeScript |
      | TypeScript | You will build features in React and TypeScript |
      | AWS        | deployed on AWS with Terraform                  |
    When the Candidate opens the posting detail page
    Then the section "Technologies mentioned" lists "React", "TypeScript" and "AWS"
    And each listed technology shows its quote styled like the other posting quotes

  @happy @ac-4.4
  Scenario: A technology that matches the Candidate's criteria is marked
    Given the Candidate's frameworks are "React.js"
    And the Candidate's technologies are empty
    And a Job Posting evaluated after this epic has the verified technologies "React" and "AWS"
    When the Candidate opens the posting detail page
    Then "React" under "Technologies mentioned" is marked "In your criteria"
    And "AWS" under "Technologies mentioned" carries no "In your criteria" mark

  @happy @ac-4.6
  Scenario Outline: A posting evaluated again later gets technology data through the normal single call
    Given a Job Posting was evaluated before this epic and has no technology data
    And its text contains "We use Vue and Laravel."
    When the posting is evaluated again through <path>
    Then exactly one model call is made for that evaluation
    And the posting has the verified technologies "Vue" and "Laravel"
    And the posting no longer shows "Technologies not checked"

    Examples:
      | path                                                 |
      | a pasted link released after a cost pause            |
    # Revised r7: row "a pasted link retried after a failed check" removed (D2, QA-08)

  @sad @ac-4.6
  Scenario: Re-pasting a known link adds no technology data
    Given a Job Posting from a pasted link was evaluated before this epic and has no technology data
    When the Candidate pastes the same link again
    Then the link is recognised as already known
    And the link is not fetched
    And no model call is made for the Job Posting
    And the posting still has no technology data

  # r-AA: AC 4.6/5.8 amended by EPIC-0001 prd-apply-anyway.md: no-override case (technology_mismatch is never overridable, D7); the drop returns the Application to documents ready (AA-2.5, D8)
  @sad @ac-4.6 @ac-5.8
  Scenario: A criteria save moves a queued Application's posting out of Ranked and the Application is dropped at submission with no model call
    Given the Activation Gate has passed
    And both of the Candidate's lists are empty
    And a queued automatic Application exists for the ranked Job Posting "Frontend Engineer at Initech" with core Match 8 of 10
    And the Application has no Candidate override
    And that posting was evaluated after this epic with the verified technologies "Vue" and "Laravel"
    When the Candidate saves frameworks "React"
    Then "Frontend Engineer at Initech" is skipped with skip reason "technology_mismatch"
    When the assistant reaches that Application in the submission run
    Then the Application is not submitted
    And it is dropped by the existing pre-submission check
    And the Application returns to documents ready, not queued, with its documents kept
    And no model call is made for "Frontend Engineer at Initech"
    And its verified technologies are still "Vue" and "Laravel"

  # ── Sad path ────────────────────────────────────────────────

  @sad @ac-4.2
  Scenario: A technology whose quote is not in the posting is dropped
    Given a new Job Posting whose text contains "We build in Vue."
    And the model returns the technology "React" quoting "We build in React."
    When the assistant evaluates the Job Posting
    Then the verified technologies do not include "React"

  @sad @ac-4.2
  Scenario Outline: A name the posting does not use, and that is not its alias, is dropped
    Given a new Job Posting whose text contains "<text>"
    And the model returns the technology "<returned name>" quoting "<text>"
    When the assistant evaluates the Job Posting
    Then the verified technologies do not include "<returned name>"

    Examples:
      | text                                    | returned name |
      | Our UI is built with Preact.            | React         |
      | Legacy AngularJS app to maintain.       | Angular       |
      | Scripts in JavaScript run in browsers.  | Java          |
      | We deploy to Heroku.                    | AWS           |
      | Mobile app written in React Native.     | React         |
      | Our stack is modern and fast.           | TypeScript    |

  @sad @ac-4.3
  Scenario: The Candidate's lists are never sent to the model
    Given the Candidate's frameworks are "React" and "Next.js"
    And the Candidate's technologies are "TypeScript"
    When the assistant evaluates a new Job Posting
    Then the model request contains none of the Candidate's framework or technology entries
    And the model request contains no instruction about the Candidate's Job criteria

  @sad @ac-4.3
  Scenario: The extraction for a posting is the same whatever the Candidate's lists
    Given the same posting text is evaluated once with frameworks "React" and once with frameworks "Vue"
    And the model returns the same response both times
    When both evaluations finish
    Then both store the same verified technologies

  @sad @ac-4.7
  Scenario: A posting that failed evaluation and has no stored text is not changed by this epic
    Given a Job Posting has the status "evaluation failed" and no stored text
    When the EPIC-0004 migration runs and the Candidate saves new Job criteria
    Then the Job Posting still has the status "evaluation failed"
    And no model call is made for it

  @sad @ac-4.8 @ac-4.1
  Scenario Outline: An omitted or non-array technologies field records "not checked" and the evaluation succeeds
    Given the Candidate's minimum core Match is 70
    And the Candidate's frameworks are "React"
    And a new Job Posting "Frontend Engineer at Initech" has core Match 8 of 10
    And the model response is otherwise valid and <technologies field>
    When the assistant evaluates the Job Posting
    Then exactly one model call is made for the Job Posting
    And "Frontend Engineer at Initech" is ranked
    And the posting has no technology data
    And its row or detail page shows "Technologies not checked"

    Examples:
      | technologies field                                   |
      | omits the technologies field                         |
      | sets technologies to null                            |
      | sets technologies to the string "React, TypeScript"  |
      | sets technologies to the object {"name":"React"}     |
      | sets technologies to the number 3                    |

  @sad @ac-4.8 @ac-5.1
  Scenario: A malformed technologies field does not hide a failing Match verdict
    Given the Candidate's minimum core Match is 70
    And the Candidate's frameworks are "React"
    And a new Job Posting has core Match 5 of 10
    And the model response is otherwise valid and sets technologies to null
    When the assistant evaluates the Job Posting
    Then the Job Posting is skipped with skip reason "weak_core_match"

  @sad @ac-4.8 @ac-3.6
  Scenario: A malformed technologies field with the criterion off shows no "Technologies not checked" label
    Given the Candidate's frameworks and technologies are both empty
    And a new Job Posting has core Match 8 of 10
    And the model response is otherwise valid and omits the technologies field
    When the assistant evaluates the Job Posting
    Then the Job Posting is ranked
    And the label "Technologies not checked" is absent from its row and from its detail page

  @sad @ac-4.8 @ac-4.5
  Scenario: A valid empty technologies array is technology data with zero technologies
    Given the Candidate's frameworks are "React"
    And a new Job Posting has core Match 8 of 10
    And the model response sets technologies to an empty array
    When the assistant evaluates the Job Posting
    Then the posting has technology data with zero verified technologies
    And the Job Posting is skipped with skip reason "technology_mismatch"

  @sad @ac-4.8 @ac-4.9
  Scenario: A valid array whose items are all dropped means zero technologies
    Given the Candidate's frameworks are "React"
    And a new Job Posting whose text contains "We build in Vue." has core Match 8 of 10
    And the model returns the technologies "React" quoting "We build in React." and "" quoting "We build in Vue."
    When the assistant evaluates the Job Posting
    Then the posting has technology data with zero verified technologies
    And the Job Posting is skipped with skip reason "technology_mismatch"

  # ── Validation / Boundary ───────────────────────────────────

  @boundary @ac-4.1 @ac-4.9
  Scenario Outline: The first 40 passing items are kept and the rest discarded
    Given a new Job Posting names <named> distinct technologies, each with a verifiable quote
    And the model returns <returned> technology items that all pass verification
    When the assistant evaluates the Job Posting
    Then the evaluation succeeds
    And <stored> verified technologies are stored
    And they are the first <stored> items in the order the model returned them

    Examples:
      | named | returned | stored |
      | 1     | 1        | 1      |
      | 39    | 39       | 39     |
      | 40    | 40       | 40     |
      | 45    | 41       | 40     |
      | 60    | 60       | 40     |

  @boundary @ac-4.9
  Scenario: Dropped items do not count toward the 40 kept
    Given a new Job Posting names 45 distinct technologies, each with a verifiable quote
    And the model returns 45 items in which items 3 and 10 quote text that is not in the posting
    When the assistant evaluates the Job Posting
    Then 40 verified technologies are stored
    And they are items 1, 2, 4 to 9 and 11 to 42 in the order the model returned them

  @boundary @ac-4.9
  Scenario: A matching technology beyond the 40th passing item is discarded
    Given the Candidate's frameworks are "Elixir"
    And a new Job Posting with core Match 8 of 10 names 41 distinct technologies, each with a verifiable quote
    And the model returns 41 passing items with "Elixir" as the 41st
    When the assistant evaluates the Job Posting
    Then the verified technologies do not include "Elixir"
    And the Job Posting is skipped with skip reason "technology_mismatch"

  @boundary @ac-4.1 @ac-4.9
  Scenario Outline: A technology name must be 1 to 60 characters; an over-length item is dropped alone
    Given a new Job Posting whose text contains the technology name "<name>" and the technology name "Vue" verbatim
    And the model returns "<name>" and "Vue", each with a verbatim quote
    When the assistant evaluates the Job Posting
    Then the evaluation succeeds
    And "<name>" is <result>
    And the verified technologies include "Vue"

    Examples:
      | name                                                          | result  |
      | R                                                             | kept    |
      | Amazon Web Services Elastic Container Service for Kubernetes  | kept    |
      | Amazon Web Services Elastic Container Service for Kubernetes2 | dropped |
    # The second row is exactly 60 characters; the third is 61.

  @validation @ac-4.9
  Scenario Outline: A malformed item is dropped individually and the evaluation succeeds
    Given a new Job Posting whose text contains "We use React and Vue."
    And the model returns the item <bad item> followed by "Vue" quoting "We use React and Vue."
    When the assistant evaluates the Job Posting
    Then the evaluation succeeds
    And the verified technologies are exactly "Vue"

    Examples:
      | bad item                                         |
      | with the name "" quoting "We use React and Vue." |
      | with no name quoting "We use React and Vue."     |
      | with the name "React" and no quote               |
      | with the name 42 quoting "We use React and Vue." |
      | with the name "React" and the quote ["We use"]   |
      | with the name null quoting "We use React and Vue." |
      | that is the string "React"                       |

  @sad @ac-4.4 @ac-5.11
  Scenario: The posting detail page ignores a malformed stored technology entry and still loads
    # Revised r9: SEC-011 / CR-02. AC 5.11 names re-decision only; this applies its rule to the detail read.
    Given the Candidate's frameworks are "React"
    And the Job Posting "Frontend Engineer at Initech" has core Match 8 of 10 and these stored technology entries:
      | entry                                    |
      | a name that is the number 42             |
      | a quote but no name                      |
      | null                                     |
      | the string "React"                       |
      | the name "Vue" with a quote that is 7    |
      | the name "React" quoting "We use React." |
    When the Candidate opens the posting detail page
    Then the posting detail page loads
    And the section "Technologies mentioned" lists exactly "React" with the quote "We use React."
    And "React" under "Technologies mentioned" is marked "In your criteria"

  @sad @ac-4.9
  Scenario: Dropped items have no effect on the posting's other verdicts
    Given the Candidate's minimum core Match is 70 and both lists are empty
    And a new Job Posting has core Match 8 of 10 and passes every Eligibility rule
    And the model returns 5 technology items that all fail quote verification
    When the assistant evaluates the Job Posting
    Then the Job Posting is ranked
    And its stored Match evidence records core Match 8 of 10

  @sad @ac-4.10 @ac-4.9
  Scenario Outline: An item whose quote contains a bidi control character is dropped alone
    # Revised r7
    Given the Candidate's frameworks are "React"
    And a new Job Posting with core Match 8 of 10 whose text contains "We use React and Vue."
    And the model returns "React" with a quote that is "We use React and Vue." with <character> inserted after "We use "
    And the model returns "Vue" quoting "We use React and Vue."
    When the assistant evaluates the Job Posting
    Then the evaluation succeeds
    And the verified technologies are exactly "Vue"
    And no stored quote contains a bidi control character
    And the Job Posting is skipped with skip reason "technology_mismatch"

    Examples:
      | character                              |
      | U+202E RIGHT-TO-LEFT OVERRIDE          |
      | U+202A LEFT-TO-RIGHT EMBEDDING         |
      | U+2066 LEFT-TO-RIGHT ISOLATE           |
      | U+2069 POP DIRECTIONAL ISOLATE         |
      | U+200F RIGHT-TO-LEFT MARK              |
      | U+061C ARABIC LETTER MARK              |

  @boundary @ac-4.10 @ac-4.9
  Scenario: Bidi-dropped items do not count toward the 40 kept
    # Revised r7
    Given a new Job Posting names 42 distinct technologies, each with a verifiable quote
    And the model returns 42 passing items except that item 5's quote contains U+202E
    When the assistant evaluates the Job Posting
    Then 40 verified technologies are stored
    And they are items 1 to 4 and 6 to 41 in the order the model returned them

  @boundary @ac-4.11 @ac-4.9
  Scenario Outline: A technology quote is verified through at most its first 64 occurrences
    # Revised r8
    Given the Candidate's frameworks are "React"
    And a new Job Posting with core Match 8 of 10 whose text contains "React Native" <masked> times before its only standalone mention "We use React."
    And the model returns "React" quoting "React"
    When the assistant evaluates the Job Posting
    Then the evaluation succeeds
    And the verified technologies <result> "React"
    And the Job Posting is <status>

    Examples:
      | masked | result         | status                                         |
      | 63     | include        | ranked                                         |
      | 64     | do not include | skipped with skip reason "technology_mismatch" |

  @boundary @ac-4.12 @ac-4.9
  Scenario Outline: Items left when the technology check allowance runs out are dropped and the evaluation succeeds
    # Revised r10
    Given the Candidate's frameworks are "React"
    And a new Job Posting with core Match 8 of 10 whose text contains "We use React." and 14,000 repetitions of "a "
    And the model returns "React" quoting "We use React." <position> 40 items whose quotes are 600 characters of "a " repeated
    When the assistant evaluates the Job Posting
    Then the evaluation succeeds
    And the verified technologies <result> "React"
    And the Job Posting is <status>
    And the evaluation log records more than zero items dropped by the check allowance
    And no log line contains the posting text or a quote

    Examples:
      | position | result         | status                                         |
      | before   | are exactly    | ranked                                         |
      | after    | do not include | skipped with skip reason "technology_mismatch" |

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-4.5
  Scenario: A posting evaluated after this epic with no technologies stores an empty list, not missing data
    Given a new Job Posting whose text names no framework or technology
    When the assistant evaluates the Job Posting
    Then the posting has technology data with zero verified technologies
    And the posting detail page shows no "Technologies not checked" label

  @empty-state @ac-4.5
  Scenario: A posting evaluated before this epic has no technology data
    Given the Candidate's frameworks are "React"
    And a Job Posting was evaluated before this epic
    When the Candidate opens the posting detail page
    Then the posting detail page shows "Technologies not checked"

  @empty-state @ac-4.5 @ac-6.4
  Scenario: Technology criterion on: a posting with no technology data is not skipped for technology
    Given the Candidate's minimum core Match is 70
    And the Candidate's frameworks are "React"
    And a Job Posting evaluated before this epic has no technology data and core Match 8 of 10
    When the Candidate saves the Job criteria
    Then the Job Posting is ranked
    And its row or detail page shows "Technologies not checked"

  @sad @ac-4.5
  Scenario: A posting with no technology data keeps its other verdicts
    Given the Candidate's minimum core Match is 90
    And the Candidate's frameworks are "React"
    And a Job Posting evaluated before this epic has no technology data and core Match 8 of 10
    When the Candidate saves the Job criteria
    Then the Job Posting is skipped with skip reason "weak_core_match"

  # ── Cost ────────────────────────────────────────────────────

  @happy @manual @ac-4.1
  Scenario: AI cost per posting stays within 15% of today's average
    Given 20 real Job Postings measured before this epic with their AI cost per posting
    When the same 20 postings are evaluated with technology extraction
    Then the average AI cost per posting is at most 115% of the earlier average

  @happy @manual @ac-4.2
  Scenario: Extraction meets the quality bar on a labelled sample
    Given 30 real Job Postings hand-labelled with the technologies they mention
    When the assistant evaluates the 30 postings
    Then technology recall is at least 90% for names in the Candidate's lists
    And technology precision is at least 95% for names in the Candidate's lists

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   36  (34 automated, 2 @manual) — 9 are Scenario Outlines
# Path coverage:     happy, sad, validation, boundary, empty-state
# Gaps:              None.
# Revised r7:        AC 4.6 outline down to one row (cost-pause release); +2 scenarios for AC 4.10.
# Revised r8:        +1 scenario for AC 4.11 (64-occurrence bound).
# Revised r9:        +1 scenario for SEC-011 (malformed stored entry on the detail read).
# Revised r10:       +1 scenario for AC 4.12 (check allowance; the skip shows the usual reason line).
# ─────────────────────────────────────────────────────────────────────
