# r0: first spec
# Source: EPIC-0017 prd.r1.md, user stories 5, 10; AC 4.1 to 4.6, AC 9.1, 9.2, 9.3, 9.4 (storage and privacy parts), 8.1, 8.2.
#         The glossary of added-skills-tick.feature applies here.
# Freezing: an Application is Frozen at the first of: submitted (automatic, Activation Gate sample approval, or any state
# where the submit step ran), or marked manually completed. An Uncertain Submission is Frozen. Marking an Uncertain
# Submission "not submitted" makes the Application Editable again.

Feature: Added facts can be edited until the Application is sent, then they are frozen, and they go with the Application's details
  As a Candidate
  I want to fix or remove a fact before I send, and a true record of what I sent afterwards
  So that nothing untrue goes out and my data stays under my control

  Background:
    Given the Candidate "sam@example.com" is signed in
    And Career Profile version 1 is approved
    And Career Profile version 1 has the roles "Senior Frontend Engineer at Brightwave Ltd" and "Frontend Engineer at Acme Ltd"
    And Anthropic is approved and the server's API key is configured
    And the Candidate has the Application "Senior Frontend Engineer" at "Northwind Labs" in state "documents_ready"
    And that Application has the added facts:
      | kind       | text                                          | role                         |
      | skill-only | Figma                                         |                              |
      | one-liner  | Set up GitHub Actions CI/CD at Acme           | Frontend Engineer at Acme Ltd |

  # ══════════════════════════════════════════════════════════════
  Rule: On an Editable Application the Candidate can remove any added fact in one tap (AC 4.1)
  # ══════════════════════════════════════════════════════════════

  @happy @ac-4.1
  Scenario Outline: Removing a fact takes one tap and no confirmation
    When the Candidate removes the <kind> fact "<text>"
    Then the fact is no longer listed under "Added for this job"
    And no confirmation was asked

    Examples:
      | kind       | text                                |
      | skill-only | Figma                               |
      | one-liner  | Set up GitHub Actions CI/CD at Acme |

  @happy @ac-4.1
  Scenario: A removed fact is undone only by adding it again
    Given the Candidate removed the one-liner "Set up GitHub Actions CI/CD at Acme"
    Then the page offers no undo
    And the Candidate can add the same sentence again as a new fact

  @duplicate @ac-4.1
  Scenario: Removing an already removed fact is harmless
    Given the Candidate removed the one-liner "Set up GitHub Actions CI/CD at Acme"
    When a request removes that fact again
    Then the request is answered as already removed
    And the other added fact "Figma" is unchanged

  @sad @ac-4.1
  Scenario: A removed gap-term fact returns its term to the gap list
    Given that Application's documents carry an ATS result whose gap terms had included "Figma"
    When the Candidate removes the skill-only fact "Figma"
    Then "Figma" is back in the "Not in your profile" items

  # ══════════════════════════════════════════════════════════════
  Rule: A one-liner's text and role can be edited under the rules of section 2, with the Affirmation already given (AC 4.1)
  # ══════════════════════════════════════════════════════════════

  @happy @ac-4.1
  Scenario: Editing text and role stores both
    When the Candidate edits the one-liner "Set up GitHub Actions CI/CD at Acme" to "Set up GitHub Actions CI/CD pipelines at Brightwave" with the role "Senior Frontend Engineer at Brightwave Ltd"
    Then the fact holds the new text and the new role
    And the Application still has exactly two added facts

  @validation @ac-4.1
  Scenario Outline: An edit follows the same rules as adding
    When the Candidate edits the one-liner "Set up GitHub Actions CI/CD at Acme" to "<text>"
    Then the edit is refused with a message on the text field
    And the stored text is still "Set up GitHub Actions CI/CD at Acme"

    Examples:
      | text                                            |
      |                                                 |
      | Set up CI/CD at Acme, write to ada@example.com  |
      | Plan to set up CI/CD at Acme                    |

  @validation @ac-4.1 @ac-2.3
  Scenario: An edited one-liner tied to a gap term must still name the term
    Given the one-liner "Set up GitHub Actions CI/CD pipelines at Acme" answers the gap term "CI/CD pipelines"
    When the Candidate edits its text to "Set up the release workflow at Acme"
    Then the page shows "Say what you did with CI/CD pipelines."
    And the stored text is unchanged

  @validation @ac-4.1 @ac-2.5
  Scenario: Editing a one-liner into the text of another added fact is refused as already added
    When the Candidate edits the one-liner "Set up GitHub Actions CI/CD at Acme" to "Figma"
    Then the edit is refused as already added

  @boundary @ac-4.1
  Scenario: Saving an edit that changes nothing is accepted and is not a change of the added-fact set
    Given documents were generated with the current added-fact set
    When the Candidate saves the one-liner "Set up GitHub Actions CI/CD at Acme" with no change
    Then the documents are not stale

  @sad @ac-4.1
  Scenario: Editing a skill-only fact's text is not offered
    When the Candidate opens the actions of the skill-only fact "Figma"
    Then the actions are "Add a sentence" and "Remove"
    And there is no action to change the text "Figma"

  @validation @ac-4.1 @ac-1.4
  Scenario: A one-liner is never turned back into a skill-only fact
    When a request changes the one-liner "Set up GitHub Actions CI/CD at Acme" to a skill-only fact
    Then the request is refused
    And the fact is still a one-liner

  @happy @ac-4.1
  Scenario: To go back to a tick the Candidate removes the one-liner and ticks the term again
    Given the one-liner "Set up GitHub Actions CI/CD pipelines at Acme" answers the gap term "CI/CD pipelines"
    When the Candidate removes it and ticks "CI/CD pipelines" and saves
    Then the Application has the skill-only fact "CI/CD pipelines"

  # ══════════════════════════════════════════════════════════════
  Rule: A Frozen Application refuses every change and shows the facts read-only (AC 4.2)
  # ══════════════════════════════════════════════════════════════

  @sad @ac-4.2
  Scenario Outline: Add, edit, tick, un-tick and remove are refused on a Frozen Application
    Given that Application is in submission state "confirmed"
    When a request <action>
    Then the request is refused with a clear status
    And the added facts are unchanged

    Examples:
      | action                                             |
      | adds a free-entry one-liner with the Affirmation   |
      | edits the one-liner "Set up GitHub Actions CI/CD at Acme" |
      | ticks the gap term "frontend testing"              |
      | un-ticks "Figma"                                   |
      | removes the one-liner "Set up GitHub Actions CI/CD at Acme" |
      | adds a sentence to the skill-only fact "Figma"     |

  @happy @ac-4.2
  Scenario: The page shows the facts read-only with a line saying the Application was sent
    Given that Application is in submission state "confirmed"
    When the Candidate opens the Application page
    Then "Added for this job" lists "Figma" and "Set up GitHub Actions CI/CD at Acme"
    And the block shows no edit, remove, tick or "Add a fact" control
    And a line says the Application was sent

  @sad @ac-4.2 @ac-6.1
  Scenario: The "also save to Career Profile" choice cannot be changed on a Frozen Application
    Given that Application is in submission state "confirmed"
    When a request changes the "Also add to my Career Profile" choice of "Figma"
    Then the request is refused with a clear status

  # ══════════════════════════════════════════════════════════════
  Rule: An Application is Frozen at submission, at manual completion, or when Uncertain, and unfrozen by "not submitted" (AC 4.3)
  # ══════════════════════════════════════════════════════════════

  @happy @ac-4.3
  Scenario Outline: Each way an Application is sent or closed freezes its facts
    Given that Application <becomes>
    When the Candidate opens the Application page
    Then its added facts are read-only

    Examples:
      | becomes                                                          |
      | is submitted automatically and reaches submission state "confirmed" |
      | is approved as an Activation Gate sample and reaches "confirmed"    |
      | is marked manually completed                                     |
      | reaches submission state "uncertain"                             |
      | reaches submission state "blocked" after the submit step ran      |

  @boundary @ac-4.3
  Scenario: An Application queued but not yet submitted is still Editable
    Given that Application is in submission state "queued"
    When the Candidate removes the skill-only fact "Figma"
    Then the fact is removed
    And the Application stays queued only if its documents are not stale (see added-skills-match-and-queue.feature)

  @sad @ac-4.3
  Scenario: Marking an Uncertain Submission "not submitted" makes the Application Editable again
    Given that Application is in submission state "uncertain"
    When the Candidate marks it "not submitted"
    Then its added facts can be added, edited, ticked, un-ticked and removed again

  @sad @ac-4.3 @ac-5.6
  Scenario: After "not submitted" the earlier sent documents stay recorded and a change makes the documents stale
    Given that Application is in submission state "uncertain" and was sent with the documents recorded against the current added-fact set
    And the Candidate marks it "not submitted"
    When the Candidate removes the skill-only fact "Figma"
    Then the earlier sent documents are still recorded and listed
    And the page shows "Your added facts changed after these documents were written. Regenerate to use them."

  @sad @ac-4.3
  Scenario: Marking "not submitted" returns the Application to the automatic queue only under the existing rule
    Given that Application is in submission state "uncertain"
    When the Candidate marks it "not submitted"
    Then the Application returns to the automatic queue only if its documents are not stale

  @sad @ac-4.3
  Scenario: A Confirmed Submission is never unfrozen
    Given that Application is in submission state "confirmed"
    Then no action makes its added facts editable

  @sad @ac-4.3
  Scenario: Un-marking manual completion is not an unfreeze path
    Given that Application is marked manually completed
    Then its added facts are read-only
    And the page offers no way to edit them

  # ══════════════════════════════════════════════════════════════
  Rule: Changes are refused while documents are generating or submitting (AC 4.4)
  # ══════════════════════════════════════════════════════════════

  @sad @ac-4.4
  Scenario Outline: A change while the Application is busy is refused and the page says to wait
    Given that Application is in <situation>
    When a request <action>
    Then the request is refused
    And the page says to wait

    Examples:
      | situation                         | action                                              |
      | state "generating"                | adds a free-entry one-liner with the Affirmation    |
      | state "generating"                | removes the skill-only fact "Figma"                 |
      | state "generating"                | edits the one-liner "Set up GitHub Actions CI/CD at Acme" |
      | state "generating"                | ticks the gap term "frontend testing"               |
      | submission state "submit_claimed" | removes the skill-only fact "Figma"                 |
      | submission state "submitting"     | removes the skill-only fact "Figma"                 |

  @sad @ac-4.4
  Scenario: Facts are editable again as soon as generation ends
    Given that Application was in state "generating" and generation finishes with state "documents_ready"
    When the Candidate removes the skill-only fact "Figma"
    Then the fact is removed

  @sad @ac-4.4
  Scenario: Generation does not start while a change is being saved
    Given a request to remove the skill-only fact "Figma" is being saved
    When the Candidate requests generation for that Application
    Then the generation uses the added-fact set after the removal or is refused with a conflict message

  # ══════════════════════════════════════════════════════════════
  Rule: Two simultaneous changes cannot exceed the limits or leave a stale list (AC 4.5)
  # ══════════════════════════════════════════════════════════════

  @concurrent @ac-4.5 @ac-1.7
  Scenario: Two requests that would both add the tenth one-liner store only one
    Given that Application has 9 one-liner facts
    When two requests add different one-liners at the same time
    Then exactly one request succeeds
    And the other fails with a conflict message
    And the Application has exactly 10 one-liner facts

  @concurrent @ac-4.5 @ac-1.7
  Scenario: Two simultaneous multi-tick saves cannot pass the skill-only ceiling
    Given that Application has 39 skill-only facts
    When two requests each tick one different gap term at the same time
    Then exactly one request succeeds
    And the Application has exactly 40 skill-only facts

  @concurrent @ac-4.5
  Scenario: A remove and an edit of the same fact at the same time leave one consistent result
    When one request removes the one-liner "Set up GitHub Actions CI/CD at Acme" while another edits its text at the same time
    Then the Application either has no such fact or has the edited fact, never both
    And the request that lost fails with a conflict message

  @concurrent @ac-4.5
  Scenario: The page reloads the list after a conflict
    Given the Candidate has the page open in two tabs
    And the Candidate removes the skill-only fact "Figma" in the first tab
    When the Candidate edits the same fact in the second tab
    Then the second tab shows a conflict message
    And the second tab reloads the list without "Figma"

  @concurrent @ac-4.5 @ac-4.3
  Scenario: A change that races the submit step either lands before the freeze or is refused
    When one request removes the skill-only fact "Figma" while the submit step starts for that Application at the same time
    Then either the fact was removed and the submission uses the documents of the set it was confirmed for, or the request is refused
    And no Application is sent with documents whose added-fact set differs from the Application's set at the moment of sending

  # ══════════════════════════════════════════════════════════════
  Rule: Added facts of one Application are never visible to or usable by another Application or Candidate (AC 4.6)
  # ══════════════════════════════════════════════════════════════

  @permission @ac-4.6
  Scenario: Another Application of the same Candidate does not list them
    Given the Candidate has a second Application "Staff Engineer" at "Contoso Ltd" in state "documents_ready"
    When the Candidate opens the second Application page
    Then "Added for this job" lists no fact of the first Application

  @permission @ac-4.6
  Scenario: Another Application of the same posting does not list or use them
    Given the Candidate has a second Application for the same posting
    When the Candidate opens the second Application page
    Then "Added for this job" lists no fact of the first Application

  @permission @ac-4.6
  Scenario: Another Candidate cannot read or change them
    Given another Candidate "other@example.com" is signed in
    When their client requests the added facts of the first Application
    Then the request is answered as not found
    And their client's change request for it is refused as not found

  @permission @ac-4.6
  Scenario: An unauthenticated request cannot read or change them
    When a request with no session reads or changes the added facts of the first Application
    Then the request is refused as unauthenticated

  @permission @ac-4.6
  Scenario: A fact id of one Application sent against another Application is refused
    Given the Candidate has a second Application "Staff Engineer" at "Contoso Ltd" in state "documents_ready"
    When a request removes the first Application's one-liner using the second Application's address
    Then the request is answered as not found
    And the first Application's facts are unchanged

  @permission @ac-4.6 @ac-5.2
  Scenario: Generating for a second Application never gives the model the first Application's facts
    Given the Candidate has a second Application "Staff Engineer" at "Contoso Ltd" in state "prepared"
    When the Candidate generates documents for the second Application
    Then the generation prompt holds none of the first Application's added facts

  # ══════════════════════════════════════════════════════════════
  Rule: Outreach Messages do not use added facts, and the page says so (AC 8.1, 8.2)
  # ══════════════════════════════════════════════════════════════

  @happy @ac-8.1
  Scenario: The prompt of an Outreach Message holds Career Profile facts only
    Given the Outreach section is available for that Application
    When the Candidate writes the "Referral request"
    Then the generation prompt holds the facts of Career Profile version 1
    And the generation prompt holds neither "Figma" nor "Set up GitHub Actions CI/CD at Acme"

  @sad @ac-8.1
  Scenario: An Outreach statement that cites an added fact id is removed
    Given the next Referral request reply is the usual reply plus the statement "I set up GitHub Actions CI/CD at Acme." citing an added fact id of that Application
    When the Candidate writes the "Referral request"
    Then the offending sentence is removed
    And the sentence is removed from every FEAT-0017 surface (stored Outreach records are FEAT-0014 scope)

  @happy @ac-8.1
  Scenario: A fact saved to the Career Profile and then approved is usable by new messages
    Given the added fact "Set up GitHub Actions CI/CD at Acme" was saved to the Career Profile draft and Career Profile version 2 is approved with it
    When the Candidate writes the "Introduction"
    Then the generation prompt holds that fact as a Career Profile fact of version 2

  @happy @ac-8.2
  Scenario: The note shows beside the Added facts block when it has facts and the Outreach block is shown
    When the Candidate opens the Application page
    Then a note beside "Added for this job" says "Texts you copy to send are written from your Career Profile only."

  @empty @ac-8.2
  Scenario Outline: The note is not shown unless both conditions hold
    Given <situation>
    When the Candidate opens the Application page
    Then the note "Texts you copy to send are written from your Career Profile only." is not shown

    Examples:
      | situation                                                          |
      | that Application has no added facts                                |
      | the Outreach block is not shown for that Application               |

  # ══════════════════════════════════════════════════════════════
  Rule: Added facts are detailed records and are deleted with them (AC 9.1, 9.2)
  # ══════════════════════════════════════════════════════════════

  @happy @ac-9.1
  Scenario: Deleting an Application's detailed records deletes its added facts, Application Match and confirmation
    Given that Application has a stored Application Match and a recorded one-tap confirmation
    When the Candidate deletes that Application's detailed records
    Then its added facts, its stored Application Match and its confirmation no longer exist
    And the minimal requisition record stays

  @happy @ac-9.1
  Scenario Outline: Every deletion path removes the facts
    Given the Candidate has two Applications each with added facts
    When <path>
    Then the added facts of the deleted Application are gone
    And the minimal requisition record of each deleted Application stays

    Examples:
      | path                                                              |
      | the Candidate deletes the detailed records of one Application     |
      | the Candidate deletes the detailed records of all Applications in bulk |
      | the 12-month expiry runs for an Application older than 12 months  |

  @sad @ac-9.1
  Scenario: Deletion leaves the Career Profile draft and versions untouched
    Given the added fact "Figma" was also saved to the Career Profile draft
    When the Candidate deletes that Application's detailed records
    Then the Career Profile draft still holds "Figma"
    And Career Profile version 1 is unchanged

  @boundary @ac-9.1
  Scenario: The 12-month expiry does not delete a record one day short of 12 months
    Given that Application is 12 months minus 1 day old
    When the 12-month expiry runs
    Then its added facts are still stored

  @sad @ac-9.1
  Scenario: Deleted records cannot be read back through the API
    Given the Candidate deleted that Application's detailed records
    When a request reads the added facts of that Application
    Then the request is answered as unavailable or not found

  @happy @ac-9.2
  Scenario: The documents' record of cited added facts is deleted with the documents
    Given that Application's documents record the added facts that were available and the ones they cited
    When the Candidate deletes that Application's detailed records
    Then the record of available and cited added facts no longer exists

  @sad @ac-9.1 @ac-9.2
  Scenario: A failed deletion leaves no half-deleted state
    Given deleting that Application's detailed records fails after the documents were removed
    When the Candidate opens the Application page
    Then the added facts and the documents' record are either both present or both gone

  # ══════════════════════════════════════════════════════════════
  Rule: Added-fact text goes only to the approved AI provider, only for that Application, and is not logged (AC 9.3)
  # ══════════════════════════════════════════════════════════════

  @sad @ac-9.3
  Scenario: Without the provider approval no added-fact text is sent
    Given Anthropic is not approved
    When the Candidate generates documents for that Application
    Then no request is sent to Anthropic
    And no added-fact text appears in any outgoing request

  @happy @ac-9.3
  Scenario: Adding, editing or removing a fact sends nothing to the AI provider
    When the Candidate adds, edits and removes an added fact
    Then no request is sent to Anthropic

  @validation @ac-9.3
  Scenario Outline: Added-fact text is not logged or sent in email text or the daily summary
    Given that Application has the one-liner "Set up GitHub Actions CI/CD at Acme"
    When <event> happens
    Then no application log line holds "GitHub Actions"
    And the daily summary and any email text other than the Confirmed Submission email's added-fact line hold none of the added-fact text

    Examples:
      | event                                      |
      | the Candidate adds the fact                |
      | documents are generated                    |
      | generation is blocked by the truth guard   |
      | the daily summary is sent                  |

  @validation @ac-9.3
  Scenario: A refused fact's text is not logged
    When the Candidate adds the one-liner "Set up CI/CD at Acme, write to ada@example.com" with the role "Frontend Engineer at Acme Ltd" and the Affirmation
    Then no application log line holds "ada@example.com"

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1 (9 Rules)
# Source ACs:        4.1 to 4.6, 8.1, 8.2, 9.1, 9.2, 9.3
# ─────────────────────────────────────────────────────────────────────
