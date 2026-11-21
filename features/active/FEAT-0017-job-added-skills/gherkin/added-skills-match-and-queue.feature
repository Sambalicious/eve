# r0: first spec
# Source: EPIC-0017 prd.r1.md, user story 8; AC 7.1 to 7.12 (OD-3, OD-7, OD-8, OD-12).
#         The glossary of added-skills-tick.feature applies here.
# Extra glossary:
# - "Posting Match": the Match stored for the Job Posting from the approved Career Profile (match_evidence).
#   "Application Match": the Match recomputed for one Application from the Career Profile in use plus its added facts.
#   Both are shown as "{n}/{m}" core responsibilities backed.
# - "strong": at least the Candidate's minimum core Match (default 70%) of core responsibilities backed, and no unmet
#   mandatory requirement.
# - "the posting": core responsibilities CR1 "Build design systems with React", CR2 "Own the CI/CD pipelines",
#   CR3 "Own the design process end to end", CR4 "Mentor junior engineers", CR5 "Ship weekly with TypeScript",
#   CR6 "Review pull requests", CR7 "Write frontend tests", CR8 "Work with product", CR9 "Maintain a component library",
#   CR10 "Run releases"; mandatory requirement MR1 "Experience with React" (met by F1).
# - "Career Profile facts" for the scenarios: F1 backs CR1, CR5 and MR1; F3 backs CR4; nothing else backs CR2, CR3, CR6 to CR10.
#   So the Posting Match is 3/10 (30%), weak.
# - "the one-tap confirmation": the "Submit with your added skills" action (OD-7).
# - "the review screen": the Activation Gate sample review screen.
# - "the automatic queue", "the daily cap", "global pause" and "cost pause": the existing meanings (CONTEXT.md).
# - Application Match, the confirmation and the queue are server behaviour; no AI call is made to compute Match.

Feature: Added facts count toward an Application's Match, and a posting lifted by them needs one tap before it is sent
  As a Candidate
  I want a role I am qualified for not to be skipped for a resume gap, and nothing to go out on facts I did not re-check
  So that Match is honest and I stay in control

  Background:
    Given the Candidate "sam@example.com" is signed in
    And Career Profile version 1 is approved with the facts F1, F3 and the roles "Senior Frontend Engineer at Brightwave Ltd" and "Frontend Engineer at Acme Ltd"
    And the Candidate's minimum core Match is 70%
    And Anthropic is approved and the server's API key is configured
    And automation is running and the Activation Gate has passed
    And the Candidate has the Application "Senior Frontend Engineer" at "Northwind Labs" for the posting, skipped for a weak Match, in state "documents_ready"
    And the posting is eligible for the Candidate (location, sponsorship, pay and hours all pass)
    And the Posting Match of the posting is 3/10

  # ══════════════════════════════════════════════════════════════
  Rule: The Posting Match is never changed by an added fact; the Application Match is separate and computed on the server (AC 7.1, 7.12)
  # ══════════════════════════════════════════════════════════════

  @happy @ac-7.1
  Scenario: Adding a fact leaves the Posting Match unchanged
    When the Candidate adds the one-liner "Owned the CI/CD pipelines at Acme" with the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then the Posting Match of the posting is still 3/10
    And the Application has a separate Application Match

  @happy @ac-7.1
  Scenario: The Application Match is computed with no AI call
    When the Candidate adds the one-liner "Owned the CI/CD pipelines at Acme" with the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then no request is sent to Anthropic
    And the Application Match is stored

  @empty @ac-7.1
  Scenario: With no added facts the Application Match equals the Posting Match
    When the Candidate opens the Application page
    Then the Application Match is 3/10

  @happy @ac-7.12
  Scenario: Discovery, ranking and the Postings page keep using the Posting Match
    Given the Application has one-liners that lift its Application Match to 8/10
    When the Candidate opens the Postings page and the daily discovery ranks the posting
    Then the Postings page and the rank use 3/10

  @validation @ac-7.1
  Scenario: The same covering rule decides what is backed
    Given the one-liner "Owned the CI/CD pipelines at Acme" is added
    Then CR2 is backed by it under the covering rule the Posting Match uses for a Career Profile fact

  @sad @ac-7.1
  Scenario: The Application Match uses the Career Profile in use, not a newer draft
    Given Career Profile version 2 is an unapproved draft with a fact that backs CR3
    When the Candidate adds the one-liner "Owned the CI/CD pipelines at Acme" with the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then CR3 is not backed in the Application Match

  # ══════════════════════════════════════════════════════════════
  Rule: A one-liner backs a requirement like a profile fact; a skill-only fact backs only a requirement that names the skill; a fact that matches nothing changes nothing (AC 7.2, OD-12)
  # ══════════════════════════════════════════════════════════════

  @happy @ac-7.2
  Scenario: A one-liner backs a core responsibility when the covering rule says it does
    When the Candidate adds the one-liner "Owned the CI/CD pipelines at Acme" with the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then CR2 is backed
    And the Application Match is 4/10

  @happy @ac-7.2
  Scenario: A skill-only fact backs a responsibility whose own text names the skill
    Given that the requirement CR2 reads "Own the CI/CD pipelines"
    When the Candidate ticks "CI/CD pipelines" and saves
    Then CR2 is backed by the skill-only fact
    And the Application Match is 4/10

  @validation @ac-7.2
  Scenario: A skill-only fact never backs a responsibility that does not name it
    When the Candidate ticks "Figma" and saves
    Then CR3 "Own the design process end to end" is not backed
    And the Application Match is still 3/10

  @validation @ac-7.2
  Scenario Outline: A skill-only fact backs a mandatory requirement only when the requirement names the skill
    Given the posting has the mandatory requirement "<requirement>" that no Career Profile fact meets
    When the Candidate ticks "<term>" and saves
    Then the mandatory requirement is <result>

    Examples:
      | requirement                       | term            | result  |
      | Experience with Figma             | Figma           | met     |
      | Experience designing interfaces   | Figma           | unmet   |
      | Production CI/CD pipeline work    | CI/CD pipelines | met     |

  @happy @ac-7.2
  Scenario: A skill-only fact counts toward ATS keyword coverage always
    Given the ATS keyword coverage is 4 of 9
    When the Candidate ticks "Figma" and saves
    Then the ATS keyword coverage is 5 of 9
    And the Application Match is still 3/10

  @empty @ac-7.2
  Scenario: A fact that matches nothing changes nothing
    When the Candidate adds the one-liner "Mentored 3 interns at Acme in a hackathon" with the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then the Application Match is 3/10
    And the ATS keyword coverage is unchanged

  @boundary @ac-7.2
  Scenario: The stem matching is the one the gap check uses
    Given that the requirement CR7 reads "Write frontend tests"
    When the Candidate ticks "frontend testing" and saves
    Then CR7 is backed by the skill-only fact

  @validation @ac-7.2
  Scenario: A skill-only fact that names a term as part of a longer word does not back an unrelated requirement
    Given that the requirement CR9 reads "Maintain a component library"
    When the Candidate ticks "library" as a gap term and saves
    Then [assumption] CR9 is backed because CR9 names the term "library"
    # GAP: the PRD says "same stem matching as the gap check" without saying whether a one-word term backs a multi-word requirement. Treated as backed because the text names it; the Architect confirms.

  @boundary @ac-7.2
  Scenario: A responsibility backed by both a profile fact and an added fact is counted once
    When the Candidate adds the one-liner "Built a React design system at Acme" with the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then CR1 is backed once
    And the Application Match counts CR1 once

  # ══════════════════════════════════════════════════════════════
  Rule: The Application Match is recomputed on every change and stored with its version and fact set (AC 7.3)
  # ══════════════════════════════════════════════════════════════

  @happy @ac-7.3
  Scenario Outline: Any change to the added facts recomputes the Application Match
    Given the Application has the one-liner "Owned the CI/CD pipelines at Acme" with the role "Frontend Engineer at Acme Ltd" and an Application Match of 4/10
    When the Candidate <change>
    Then the Application Match is <result>

    Examples:
      | change                                                                                   | result |
      | adds the one-liner "Maintained a component library at Acme" with the role "Frontend Engineer at Acme Ltd" | 5/10   |
      | removes the one-liner "Owned the CI/CD pipelines at Acme"                                | 3/10   |
      | edits the one-liner to "Mentored 3 interns at Acme"                                      | 3/10   |
      | ticks "CI/CD pipelines" while that one-liner exists                                      | 4/10   |

  @happy @ac-7.3
  Scenario: The stored Application Match records the Career Profile version and the added-fact set it used
    When the Candidate adds the one-liner "Owned the CI/CD pipelines at Acme" with the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then the stored Application Match records Career Profile version 1 and that one-liner as the added-fact set

  @concurrent @ac-7.3
  Scenario: Two simultaneous changes leave an Application Match that equals the final set
    When two requests add different one-liners at the same time
    Then the stored Application Match equals the match of the stored added-fact set

  @sad @ac-7.3
  Scenario: A failed change leaves the earlier Application Match
    Given the Application Match is 4/10
    When a request adds a one-liner that is refused
    Then the Application Match is still 4/10

  # ══════════════════════════════════════════════════════════════
  Rule: The page shows both numbers and which added fact covers which responsibility (AC 7.4)
  # ══════════════════════════════════════════════════════════════

  @happy @ac-7.4
  Scenario: Both numbers and the coverage are shown
    Given the Application has the one-liner "Owned the CI/CD pipelines at Acme" and the skill-only fact "CI/CD pipelines" naming CR2, and the skill-only fact "Figma"
    When the Candidate opens the Application page
    Then the page shows "Match with your Career Profile: 3/10" and "With the facts you added: 4/10"
    And it shows that the one-liner "Owned the CI/CD pipelines at Acme" covers "Own the CI/CD pipelines"
    And it shows "Figma" as covering nothing

  @happy @ac-7.4
  Scenario: Skill-only coverage is marked as such
    Given the Application has the skill-only fact "CI/CD pipelines" that backs CR2
    When the Candidate opens the Application page
    Then the coverage line for CR2 is marked "skill only"

  @empty @ac-7.4
  Scenario: With no added facts the second number is not shown as different
    When the Candidate opens the Application page
    Then the page shows "Match with your Career Profile: 3/10"
    And it shows no "With the facts you added" line, or shows it equal to the first

  # ══════════════════════════════════════════════════════════════
  Rule: Eligibility is unchanged; added facts lift an Application only where Match was the sole reason for the skip (AC 7.5)
  # ══════════════════════════════════════════════════════════════

  @sad @ac-7.5
  Scenario Outline: A posting excluded by Eligibility stays excluded whatever the added facts say
    Given the posting is excluded for <reason>
    And the Application has one-liners that lift its Application Match to 9/10
    When the Candidate opens the Application page
    Then the Application is not offered "Submit with your added skills"
    And the Application is not in the automatic queue

    Examples:
      | reason      |
      | location    |
      | sponsorship |
      | pay         |
      | hours       |

  @sad @ac-7.5
  Scenario: A posting excluded for Match and for another reason is not lifted
    Given the posting is skipped for a weak Match and excluded for location
    And the Application has one-liners that lift its Application Match to 9/10
    Then the Application is not offered "Submit with your added skills"

  @happy @ac-7.5
  Scenario: A posting skipped only for Match can be lifted
    Given the Application has one-liners that lift its Application Match to 8/10
    Then the Application is offered "Submit with your added skills"

  # ══════════════════════════════════════════════════════════════
  Rule: A weak-Match posting lifted to strong by added facts needs one tap before the automatic queue (AC 7.6, OD-7)
  # ══════════════════════════════════════════════════════════════

  @happy @ac-7.6
  Scenario: The page shows what lifted it and the action
    Given the Application has one-liners that lift its Application Match to 8/10
    When the Candidate opens the Application page
    Then the page shows which added facts covered which responsibilities
    And the page shows the action "Submit with your added skills"

  @happy @ac-7.6
  Scenario: Until the tap the Application is not queued
    Given the Application has one-liners that lift its Application Match to 8/10 and its documents are not stale
    When the automatic submission picks its next Application
    Then that Application is not queued and not submitted

  @happy @ac-7.6
  Scenario: After the tap and a non-stale document set it joins the queue under the usual rules
    Given the Application has one-liners that lift its Application Match to 8/10 and its documents are not stale
    When the Candidate taps "Submit with your added skills"
    Then the Application joins the automatic queue
    And it is submitted only after the Activation Gate passed, within the daily cap and outside global and cost pause

  @boundary @ac-7.6
  Scenario Outline: The action appears only when the Application Match reaches the strong threshold
    Given the minimum core Match is 70%
    And the Application Match is <backed>/10 with <mandatory>
    Then the action "Submit with your added skills" is <shown>

    Examples:
      | backed | mandatory                     | shown     |
      | 7      | no unmet mandatory requirement | offered   |
      | 6      | no unmet mandatory requirement | not offered |
      | 8      | an unmet mandatory requirement | not offered |

  @sad @ac-7.6
  Scenario: The tap does not queue an Application whose documents are stale
    Given the Application has one-liners that lift its Application Match to 8/10 and its documents are stale
    When the Candidate taps "Submit with your added skills"
    Then the Application is not queued
    And the page shows the stale notice

  @sad @ac-7.6
  Scenario Outline: The tap does not bypass pauses or the daily cap
    Given the Application has one-liners that lift its Application Match to 8/10 and its documents are not stale
    And <situation>
    When the Candidate taps "Submit with your added skills"
    Then the Application is confirmed for queueing but is not submitted

    Examples:
      | situation                                |
      | global pause is on                        |
      | the cost pause is on                      |
      | the daily cap of 5 is reached today       |
      | the Activation Gate has not passed        |

  @duplicate @ac-7.6
  Scenario: Tapping twice records one confirmation
    Given the Application has one-liners that lift its Application Match to 8/10 and its documents are not stale
    When the Candidate taps "Submit with your added skills" twice
    Then exactly one confirmation is recorded

  @permission @ac-7.6
  Scenario: A request that bypasses the page cannot queue without the confirmation
    Given the Application has one-liners that lift its Application Match to 8/10
    When a request asks to queue the Application for automatic submission without the confirmation
    Then the request is refused

  @permission @ac-7.6
  Scenario: Another Candidate cannot confirm
    Given another Candidate "other@example.com" is signed in
    When their client asks to confirm the Application
    Then the request is answered as not found

  @sad @ac-7.6
  Scenario: An Application whose Application Match is below threshold cannot be confirmed
    Given the Application Match is 6/10
    When a request confirms the Application
    Then the request is refused

  @sad @ac-7.6
  Scenario: A Frozen Application cannot be confirmed
    Given the Application is in submission state "confirmed"
    When a request confirms the Application
    Then the request is refused with a clear status

  # ══════════════════════════════════════════════════════════════
  Rule: The confirmation is recorded with its fact set and Match, any change voids it, and the queue sends only the confirmed set (AC 7.7)
  # ══════════════════════════════════════════════════════════════

  @happy @ac-7.7
  Scenario: The confirmation records the added-fact set and the Application Match it covers
    Given the Application has one-liners that lift its Application Match to 8/10 and its documents are not stale
    When the Candidate taps "Submit with your added skills"
    Then the confirmation records the added-fact set and the Application Match 8/10

  @validation @ac-7.7
  Scenario Outline: Any change to the added-fact set voids the confirmation
    Given the Candidate confirmed the Application with its added facts and the Application is in the automatic queue
    When the Candidate <change>
    Then the confirmation is voided
    And the Application returns to "documents ready, not queued"
    And the page shows "Your added facts changed after these documents were written. Regenerate to use them."

    Examples:
      | change                                              |
      | removes an added fact                               |
      | edits an added one-liner                            |
      | adds another one-liner                              |
      | ticks another gap term                              |
      | adds a sentence to a skill-only fact                |

  @happy @ac-7.7
  Scenario: The Candidate regenerates and confirms again
    Given the confirmation was voided by a change
    When the Candidate regenerates the documents and taps "Submit with your added skills"
    Then a new confirmation is recorded for the new set
    And the Application joins the automatic queue

  @sad @ac-7.7
  Scenario: The queue never sends documents from a different set than the one confirmed
    Given the Candidate confirmed the Application and then the documents were regenerated for a different set without a new confirmation
    When the automatic submission considers that Application
    Then it is not sent

  @concurrent @ac-7.7
  Scenario: A change races the submit step
    When one request removes an added fact while the submit step picks that Application at the same time
    Then either the Application is not sent or it is sent with documents of the confirmed set
    And it is never sent with documents of another set

  @empty @ac-7.7 @ac-7.12
  Scenario: An Application strong on the Career Profile alone needs no confirmation
    Given the Posting Match of a second posting is 8/10 and its Application has added facts
    When the automatic submission picks its next Application
    Then the second Application follows the automatic path with no confirmation

  @sad @ac-7.7
  Scenario: A weak Match made weaker by a later change loses its confirmation and is not queued
    Given the Candidate confirmed the Application at 7/10 and the Application is in the automatic queue
    When the Candidate removes the added fact that backed a responsibility
    Then the Application Match is 6/10
    And the confirmation is voided
    And the Application leaves the automatic queue

  # ══════════════════════════════════════════════════════════════
  Rule: An Override is unaffected, and its validity follows the posting's decision as today (AC 7.8)
  # ══════════════════════════════════════════════════════════════

  @happy @ac-7.8
  Scenario: An Override's stored decision is not rewritten when added facts make the Match strong
    Given the Application has an Override that stored the decision "weak Match 3/10"
    When the Candidate adds one-liners that lift its Application Match to 8/10
    Then the Override still stores "weak Match 3/10"
    And the page shows both the Override and the Application Match

  @sad @ac-7.8
  Scenario: An Override sent only on the earlier decision is invalidated when the posting's decision changes, as today
    Given the Application has an Override on the posting's decision "weak Match 3/10"
    When the posting's decision changes
    Then the Override is invalidated
    And the Application leaves the automatic queue

  @sad @ac-7.8
  Scenario: Weakening the Application Match later does not rewrite the Override's decision
    Given the Application has an Override and an Application Match of 8/10 from added facts
    When the Candidate removes the added facts so the Application Match is 3/10
    Then the Override's stored decision is unchanged
    And the Override remains valid only while the posting's decision is unchanged

  @sad @ac-7.8
  Scenario: A confirmation and an Override on one Application are two records
    Given the Application has an Override and the Candidate has confirmed it with added facts
    When the Candidate voids the confirmation by removing a fact
    Then the Override is still recorded

  # ══════════════════════════════════════════════════════════════
  Rule: An Application whose strong Match depends on added facts may be an Activation Gate sample, marked on the review screen (AC 7.9, OD-8)
  # ══════════════════════════════════════════════════════════════

  @happy @ac-7.9
  Scenario: The review screen marks it and lists the facts
    Given the Activation Gate has not passed
    And the Application is confirmed with added facts and is chosen as an Activation Gate sample
    When the Candidate opens the review screen
    Then the sample is marked "Strong only with added facts"
    And the screen lists its added facts
    And the screen shows its documents as usual

  @happy @ac-7.9
  Scenario: A sample strong on the Career Profile alone is not marked
    Given the Activation Gate has not passed
    And a sample's Posting Match is 8/10 and it has added facts
    When the Candidate opens the review screen
    Then that sample is not marked "Strong only with added facts"

  @permission @ac-7.9
  Scenario: An Override is still never an Activation Gate sample
    Given the Activation Gate has not passed
    And the Application has an Override and added facts that lift its Application Match to 8/10
    When the Activation Gate chooses its samples
    Then that Application is not chosen as a sample

  @sad @ac-7.9
  Scenario: A sample that depends on added facts is not chosen before the Candidate confirms it
    Given the Activation Gate has not passed
    And the Application's strong Match depends on added facts and is not confirmed
    When the Activation Gate chooses its samples
    Then that Application is not chosen as a sample

  @sad @ac-7.9 @ac-7.7
  Scenario: A change to the facts of a chosen sample voids its confirmation and the sample must be reviewed again
    Given the Application is a chosen sample whose strong Match depends on added facts
    When the Candidate removes an added fact
    Then the sample is no longer ready for review
    And the review screen shows no stale documents as approvable

  @happy @ac-7.9
  Scenario: Approving a marked sample submits it immediately as any sample
    Given the Application is a marked sample ready for review
    When the Candidate approves the sample
    Then it is submitted immediately
    And it does not use the automatic daily cap

  # ══════════════════════════════════════════════════════════════
  Rule: The daily cap counts such an Application as any other automatic submission (AC 7.10)
  # ══════════════════════════════════════════════════════════════

  @happy @ac-7.10
  Scenario: The Application counts toward the daily cap once sent
    Given 4 automatic submissions were Confirmed today and the Application is confirmed with added facts and in the queue
    When it is submitted and reaches "confirmed"
    Then the daily automatic count is 5

  @boundary @ac-7.10
  Scenario: At the cap it waits for the next day
    Given 5 automatic submissions were Confirmed today and the Application is confirmed with added facts and in the queue
    When the automatic submission picks its next Application
    Then it is not submitted today

  @sad @ac-7.10
  Scenario: An Uncertain Submission does not count toward the cap, as for any Application
    Given the Application is confirmed with added facts and reaches submission state "uncertain"
    Then it does not count toward the daily cap

  # ══════════════════════════════════════════════════════════════
  Rule: Added facts never raise the Match of another Application, and same-company review is unchanged (AC 7.11)
  # ══════════════════════════════════════════════════════════════

  @permission @ac-7.11
  Scenario: A second Application of the same posting keeps its own Match
    Given the Candidate has a second Application for the same posting
    When the Candidate adds one-liners to the first Application
    Then the second Application's Application Match is still 3/10

  @permission @ac-7.11
  Scenario: Another Application at the same company keeps its own Match
    Given the Candidate has a second Application "Staff Engineer" at "Northwind Labs"
    When the Candidate adds one-liners to the first Application
    Then the second Application's Application Match is unchanged

  @sad @ac-7.11
  Scenario: A same-company review is unchanged by added facts
    Given a same-company review applies to the first Application
    When the Candidate adds one-liners that lift its Application Match to 8/10
    Then the same-company review still applies to the first Application

  # ══════════════════════════════════════════════════════════════
  Rule: Match recompute is limited to the Application (AC 7.12)
  # ══════════════════════════════════════════════════════════════

  @happy @ac-7.12
  Scenario: An Application strong on the Career Profile alone follows the existing path with no confirmation
    Given the Posting Match of a second posting is 8/10 and its Application has an added fact that backs nothing
    When the automatic submission picks its next Application
    Then the second Application is submitted under the existing rules

  @sad @ac-7.12
  Scenario: The Application Match of a deleted Application is not read by discovery
    Given the Candidate deleted that Application's detailed records
    When the daily discovery runs
    Then it uses only the Posting Match

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1 (13 Rules)
# Source ACs:        7.1 to 7.12
# Gaps:              AC 7.2 one-word term vs a multi-word requirement has an open scenario outcome (Architect).
# ─────────────────────────────────────────────────────────────────────
