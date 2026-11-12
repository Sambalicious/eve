# r1: blocked runs quote the first failed sentence; gaps G1 to G12 closed
# Source: EPIC-0014 prd.r1.md, user story 8 (and 9); AC 1.2, AC 8 state "Unavailable", AC 9.1 to 9.6, AC 10.2,
#         AC 12.4, AC 12.6, Open question 1, Edge cases "Posting row or text unavailable", "Details deleted while the
#         page is open", and the orchestrator decisions G2 (tabs) and that a details-deleted Application answers 404
#         on all three outreach routes. Deleting details and expiry themselves are in
#         outreach-retention-and-ownership.feature. (r1) Another Candidate's Application never exposes a first failed
#         sentence (AC 12.4).
#
# Glossary (applies to every step):
# - "has an approved Career Profile": Career Profile version 1 is approved and holds the facts "F1" "Built a React
#   and TypeScript merchant dashboard from scratch to production at Brightwave Ltd", "F2" "Senior Frontend Engineer
#   at Brightwave Ltd, 2021 to 2024", "F3" "Mentored 6 junior developers", "F4" "Cut release cycle from 2 weeks to
#   3 days". The Background does not approve a profile because some scenarios need none.
# - "the usual reply" for a Kind: the F1 statement, the F3 statement and, for a Referral request or Introduction,
#   an Ask sentence that passes every check. The Application note has no ask.
# - Application states are the five states of an Application: prepared, generating, documents_ready,
#   documents_blocked, documents_failed. Submission states are queued, submit_claimed, submitting, confirmed,
#   uncertain, blocked, manual, not_submitted, declined. The brief's "submitted" is read as confirmed and uncertain
#   (see the TL;DR of this folder).
# - "Application detail snapshot": every field the Application detail page and the Applications board show for one
#   Application, including state, submission state, queue position, Override, Outcomes, the manual completion mark,
#   updatedAt, the daily automatic count for today and the Activation Gate sample counts.
# - "the minimal record view": what the Application detail page shows after its details are deleted.
# - "the same not-found": the response the api gives for an Application id that does not exist: status 404.
# - "the Outreach section holds three tabs": the section is a tablist of three tabs in that order (decision G2:
#   tabs, not three stacked panels). "block": the panel of one Kind, shown when its tab is selected.

Feature: Outreach Messages are available on every Application, whatever its state or type
  As a Candidate
  I want these texts on every Application whose details exist, whether Eve submits it or I do
  So that I can use them when I need them

  Background:
    Given the Candidate "sam@example.com" is signed in
    And Anthropic is approved and the server's API key is configured
    And automation is running

  # ══════════════════════════════════════════════════════════════
  Rule: The section shows in every Application state
  # ══════════════════════════════════════════════════════════════

  @happy @ac-1.2
  Scenario Outline: The Outreach section shows its three tabs in state "<state>"
    Given the Candidate has an approved Career Profile
    And the Candidate has the Application "Senior Frontend Engineer" at "Northwind Labs" in state "<state>"
    When the Candidate opens the Application detail page
    Then the Outreach section holds three tabs, in this order: "Referral request", "Introduction", "Application note"

    Examples:
      | state             |
      | prepared          |
      | generating        |
      | documents_ready   |
      | documents_blocked |
      | documents_failed  |

  @happy @ac-9.2
  Scenario Outline: All three Kinds can be written and copied in state "<state>"
    Given the Candidate has an approved Career Profile
    And the Candidate has the Application "Senior Frontend Engineer" at "Northwind Labs" in state "<state>"
    And the next reply for each Kind is the usual reply
    When the Candidate writes the "Referral request", the "Introduction" and the "Application note"
    Then each of the three Runs ends "ready"
    And Copy on each block puts that block's Ready text on the clipboard

    Examples:
      | state             |
      | prepared          |
      | generating        |
      | documents_ready   |
      | documents_blocked |
      | documents_failed  |

  @happy @ac-9.2
  Scenario Outline: A Run reads no document, no blocked paragraph and no failure, and changes none
    Given the Candidate has an approved Career Profile
    And the Candidate has the Application "Senior Frontend Engineer" at "Northwind Labs" in state "<state>", with <detail>
    And the Application detail snapshot and the Documents page are recorded
    When the Candidate writes the "Referral request"
    Then the generation prompt holds no text from <detail>
    And the Application detail snapshot and the Documents page are unchanged

    Examples:
      | state             | detail                                                                                          |
      | documents_ready   | a tailored cover letter that says "I built the Zephyr billing platform"                         |
      | documents_blocked | a blocked cover letter paragraph "I built the merchant dashboard on the Zorvex platform."       |
      | documents_failed  | the failure cause "render_check_failed"                                                         |

  # ══════════════════════════════════════════════════════════════
  Rule: The section shows in every submission state
  # ══════════════════════════════════════════════════════════════

  @happy @ac-1.2 @ac-9.3
  Scenario Outline: Texts are still available in submission state "<submission state>", and say nothing about it
    Given the Candidate has an approved Career Profile
    And the Candidate has the Application "Senior Frontend Engineer" at "Northwind Labs" in state "documents_ready" with submission state "<submission state>"
    And the next Referral request reply is the usual reply
    When the Candidate opens the Application detail page
    And the Candidate writes the "Referral request"
    Then the Outreach section holds three tabs, in this order: "Referral request", "Introduction", "Application note"
    And the Run ends "ready"
    And the Ready text does not describe a submission state

    Examples:
      | submission state |
      | queued           |
      | submit_claimed   |
      | submitting       |
      | confirmed        |
      | uncertain        |
      | blocked          |
      | manual           |
      | not_submitted    |
      | declined         |

  @happy @ac-9.3
  Scenario: A Blocked Application that becomes a Manual Application keeps its texts
    Given the Candidate has an approved Career Profile
    And the Candidate has the Application "Senior Frontend Engineer" at "Northwind Labs" in submission state "blocked" with a Ready text for the "Application note"
    When the Candidate completes the Application by hand and marks it completed
    Then the "Application note" block still shows its Ready text

  # ══════════════════════════════════════════════════════════════
  Rule: Manual and automatic Applications are treated alike
  # ══════════════════════════════════════════════════════════════

  @happy @ac-9.1
  Scenario Outline: A <type> Application shows all three Kinds, in the same order, with the same purpose lines
    Given the Candidate has an approved Career Profile
    And the Candidate has a <type> Application "Senior Frontend Engineer" at "Northwind Labs"
    When the Candidate opens the Application detail page
    Then the Outreach section holds three tabs, in this order: "Referral request", "Introduction", "Application note"
    And the "Application note" block, with its tab selected, shows <copy:outreach.note.purpose>
    And no tab is hidden

    Examples:
      | type                        |
      | manual-only (pasted link)   |
      | automatic                   |

  # ══════════════════════════════════════════════════════════════
  Rule: A Run needs approval, the server key and an approved Career Profile, and says so
  # ══════════════════════════════════════════════════════════════

  @sad @ac-10.2 @ac-7.3
  Scenario Outline: With <situation>, no request leaves the server and the block says why
    Given <setup>
    And the Candidate has the Application "Senior Frontend Engineer" at "Northwind Labs" in state "documents_ready"
    When the Candidate writes the "Referral request"
    Then no request to Anthropic or any other host leaves the server
    And the Run ends "<cause>"
    And the "Referral request" block shows notice <notice> alone, with <action>

    Examples:
      | situation                         | setup                                                                       | cause             | notice   | action                                            |
      | no Career Profile at all          | the Candidate has no Career Profile                                         | no_career_profile | C-OM-25  | the link "Go to Career Profile" to /profile       |
      | only a draft Career Profile       | Career Profile version 1 is an unapproved draft                             | no_career_profile | C-OM-25  | the link "Go to Career Profile" to /profile       |
      | Anthropic not approved            | the Candidate has an approved Career Profile and Anthropic is not approved  | not_approved      | C-OM-20  | the link "Review and approve" to /privacy#ai-provider |
      | the API key missing               | the Candidate has an approved Career Profile and the API key is not set     | not_configured    | C-OM-21  | no action                                         |

  # ══════════════════════════════════════════════════════════════
  Rule: A Run changes nothing about the Application
  # ══════════════════════════════════════════════════════════════

  @happy @ac-9.4
  Scenario Outline: <action> leaves the queued Application exactly as it was
    Given the Candidate has an approved Career Profile
    And the Candidate has the Application "Senior Frontend Engineer" at "Northwind Labs" in submission state "queued" at queue position 2 with a recorded Override
    And the Application has a Ready text for the "Referral request"
    And the Application detail snapshot is recorded
    When the Candidate <action>
    Then the Application detail snapshot is unchanged

    Examples:
      | action                                                                      |
      | writes the "Referral request" again and the Run ends "ready"                |
      | writes the "Introduction" and the Run ends "blocked"                        |
      | saves the Reader name "Amara Okafor" for the "Referral request"             |
      | uses Copy on the "Referral request"                                         |
      | follows Open in email on the "Referral request"                             |

  @happy @ac-9.4
  Scenario: A Manual Application keeps its completion mark and Outcome
    Given the Candidate has an approved Career Profile
    And the Candidate has the Manual Application "Senior Frontend Engineer" at "Northwind Labs", marked completed by the Candidate, with the Outcome "Interview invitation" recorded
    And the Application detail snapshot is recorded
    When the Candidate writes the "Application note" and the Run ends "ready"
    Then the Application detail snapshot is unchanged

  @happy @ac-9.4
  Scenario: The daily cap and the Activation Gate counts do not move
    Given the Candidate has an approved Career Profile
    And 3 automatic submissions have been counted for today and 2 Activation Gate samples have reached Confirmed or Uncertain Submission
    And the Candidate has the Application "Senior Frontend Engineer" at "Northwind Labs" in submission state "queued"
    When the Candidate writes the "Referral request", the "Introduction" and the "Application note", and every Run ends "ready"
    Then today's automatic count is still 3
    And the Activation Gate sample count is still 2

  # ══════════════════════════════════════════════════════════════
  Rule: Each Application has its own three texts
  # ══════════════════════════════════════════════════════════════

  @happy @ac-9.5
  Scenario: Two Applications at the same company do not share, copy or reuse texts
    Given the Candidate has an approved Career Profile
    And the Candidate has the Application "Senior Frontend Engineer" at "Northwind Labs" in state "documents_ready" with a Ready text for the "Referral request"
    And the Candidate has a second Application "Staff Engineer" at "Northwind Labs" in state "documents_ready"
    When the Candidate opens the second Application's detail page
    Then all three Kinds of the second Application are in the Not written state, each read with its tab selected
    And writing the second Application's "Referral request" leaves the first Application's Ready text unchanged

  @boundary @ac-9.6
  Scenario: A missing posting text does not stop a Run
    Given the Candidate has an approved Career Profile
    And the Candidate has the Application "Senior Frontend Engineer" at "Northwind Labs" in state "documents_ready" whose posting row is unavailable
    And the next Referral request reply is the usual reply
    When the Candidate writes the "Referral request"
    Then the generation prompt holds the role title and the company and no posting text
    And the Run ends "ready"

  # ══════════════════════════════════════════════════════════════
  Rule: With the details deleted there is no section
  # ══════════════════════════════════════════════════════════════

  @happy @ac-1.2
  Scenario Outline: An Application whose details were deleted by <by> shows the minimal record view and no Outreach section
    Given the Candidate has the Application "Senior Frontend Engineer" at "Northwind Labs" whose details were deleted by <by>
    When the Candidate opens the Application detail page
    Then the Application detail page shows the minimal record view
    And no Outreach section is shown
    And no Write, Copy or Open in email action is shown

    Examples:
      | by                       |
      | the Candidate            |
      | automatic expiry         |

  @sad @ac-1.2
  Scenario: Details deleted while the page is open turn the next request into the minimal record view
    Given the Candidate has an approved Career Profile
    And the Candidate has the Application "Senior Frontend Engineer" at "Northwind Labs" in state "documents_ready" open on the detail page
    And the Application's details are then deleted from another tab
    When the Candidate uses Write on the "Referral request"
    Then the request returns 404, the same not-found as for an Application id that does not exist
    And the page shows the minimal record view

  # ══════════════════════════════════════════════════════════════
  Rule: Another Candidate's Application does not exist for this Candidate
  # ══════════════════════════════════════════════════════════════

  @permission @ac-12.4
  Scenario Outline: <request> on another Candidate's Application gets the same not-found as a missing Application
    Given the Candidate "ola@example.com" has the Application "Staff Engineer" at "Contoso Ltd" with a Ready text for each of the three Kinds and the Reader name "Dana Whitfield" on the "Introduction"
    And the "Application note" of that Application has the last-run cause "blocked" and the first failed sentence "I led the Zorvex billing migration."
    When the Candidate "sam@example.com" <request> for that Application
    Then the response has the same status, 404, and the same body as for an Application id that does not exist
    And the response holds no text, no Reader name, no first failed sentence and no sign that the Application exists
    And no model call was made and no cost was reserved

    Examples:
      | request                                       |
      | reads the three outreach texts                |
      | starts a Run for the "Referral request"       |
      | saves the Reader name "Amara Okafor" for the "Introduction" |

  @permission @ac-12.4
  Scenario: A request for an Application id that does not exist is not-found
    When the Candidate "sam@example.com" reads the three outreach texts for an Application id that does not exist
    Then the response is the same not-found as for any other Application route

  @permission @ac-12.4
  Scenario Outline: A signed-out request is refused as on every other Application route
    Given nobody is signed in
    When a request <request> for the Application "Senior Frontend Engineer" at "Northwind Labs"
    Then the response is the same unauthenticated refusal as for any other Application route
    And no outreach data is returned

    Examples:
      | request                                       |
      | reads the three outreach texts                |
      | starts a Run for the "Referral request"       |
      | saves a Reader name for the "Introduction"    |

  @permission @ac-12.6
  Scenario: Another Candidate's Career Profile is never read
    Given the Candidate has an approved Career Profile
    And the Candidate "ola@example.com" has an approved Career Profile with the fact "O1" "Built a Rust compiler at Contoso Ltd"
    And the Candidate has the Application "Senior Frontend Engineer" at "Northwind Labs" in state "documents_ready"
    When the Candidate "sam@example.com" writes the "Referral request"
    Then the generation prompt does not hold "O1", "Rust compiler" or "Contoso Ltd"

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1 (8 Rules)
# Total scenarios:   18  (outlines counted once; 18 automated, 0 @manual)
# Path coverage:     happy, sad, boundary, permission
# Gaps:              None for AC 1.2, 9.1 to 9.6, 10.2, 12.4, 12.6 and decision G2 (tabs), and the 404 decision.
# ─────────────────────────────────────────────────────────────────────
