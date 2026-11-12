# r1: blocked runs quote the first failed sentence; gaps G1 to G12 closed
# Source: EPIC-0014 prd.r1.md, user story 9; AC 12.1 to 12.5 (12.4 at the storage level; the route-level not-found for
#         another Candidate and AC 12.6 are in outreach-availability.feature), Risk R4, and the orchestrator decision
#         that a details-deleted Application answers 404 on all three outreach routes. CONTEXT.md "Data and cost"
#         for the retention rules this feature reuses. The Reader name in logs, emails, the daily summary and
#         analytics is in outreach-reader-name.feature (AC 5.8); the text in emails and the daily summary is in
#         outreach-copy-and-email.feature (AC 6.6); the first failed sentence in logs, messages, events and ledger
#         rows is in outreach-blocked-quote.feature (AC 11.6). This file covers the text in logs and analytics, and
#         (r1) the first failed sentence's deletion with the details and at expiry (AC 12.1, 12.2, 12.3).
#
# Glossary (applies to every step):
# - "the outreach records" of an Application: the Ready texts, the Reader names, the last-run causes, (r1) the first
#   failed sentences and any in-flight state, for all three Kinds. They are detailed records of the Application.
# - "deleting the details": the Candidate deletes an Application's details by hand, per Application or in bulk.
# - "expiry": the daily worker job retention.daily at 03:00 WAT deletes the same detailed records 12 months after
#   an Application's creation, on the WAT anniversary of its creation date. Operator switch
#   RETENTION_JOB_DISABLED is unset in every scenario that expects deletion, and the job's first run was more than
#   30 days ago.
# - "the minimal record view": what the Application detail page shows after its details are deleted. The minimal
#   requisition record stays, marked as deleted by the Candidate or by expiry.
# - "the same not-found": the response the api gives for an Application id that does not exist: status 404.
# - "the first failed sentence": the one sentence a blocked Run stores beside its cause (AC 7.10). It is a column of
#   the Outreach row, so it is one of the "outreach records".
# - "the existing busy conflict": the conflict the api already returns when details cannot be deleted because the
#   Application is busy (a document generation is running, or a browser attempt may be running).
# - "stored anywhere": any table, any file and any queue Eve writes to.
# - "shows its Ready text": the Kind's block, read with that Kind's tab selected. The Outreach section is a tablist
#   (decision G2).

Feature: Outreach Messages are deleted with the Application's details and at expiry
  As a Candidate
  I want texts and names to follow my Application's details
  So that nothing about a person I wrote to outlives my choice

  Background:
    Given the Candidate "sam@example.com" is signed in
    And the Candidate has the Application "Senior Frontend Engineer" at "Northwind Labs" in state "documents_ready", created on 2025-11-10
    And the Application has a Ready text for the "Referral request", the "Introduction" and the "Application note"
    And the "Referral request" has the Reader name "Amara Okafor"
    And the "Introduction" has the Reader name "Dana Whitfield" and the last-run cause "provider_error"
    And the "Application note" has the last-run cause "blocked" and the first failed sentence "I led the Zorvex billing migration."

  # ══════════════════════════════════════════════════════════════
  Rule: Deleting the details deletes the outreach records with them
  # ══════════════════════════════════════════════════════════════

  @happy @ac-12.1
  Scenario: Deleting one Application's details removes the section and shows the minimal record view
    When the Candidate deletes the details of the Application
    Then the Application detail page shows the minimal record view
    And no Outreach section is shown

  @happy @ac-12.1
  Scenario: No text, name, cause or first failed sentence survives anywhere
    When the Candidate deletes the details of the Application
    Then no Ready text, no Reader name, no last-run cause and no first failed sentence for the Application is stored anywhere
    And "Amara Okafor", "Dana Whitfield", "provider_error" and "I led the Zorvex billing migration." are found in no table for the Application

  @sad @ac-12.1
  Scenario Outline: After the details are deleted, <request> gets 404, the same not-found as a missing Application
    Given the Candidate deleted the details of the Application
    When the Candidate <request> for the Application
    Then the response status is 404 and it is the same not-found as for an Application id that does not exist
    And the response holds no text, no Reader name and no first failed sentence
    And no model call was made and no cost was reserved

    Examples:
      | request                                                       |
      | reads the three outreach texts                                |
      | starts a Run for the "Referral request"                       |
      | saves the Reader name "Amara Okafor" for the "Introduction"   |

  @happy @ac-12.1
  Scenario: Bulk deletion removes the outreach records of every selected Application and no other
    Given the Candidate has a second Application "Staff Engineer" at "Contoso Ltd" with a Ready text for the "Referral request"
    And the Candidate has a third Application "Backend Engineer" at "Fabrikam" with a Ready text for the "Application note"
    When the Candidate deletes the details of the first and second Applications in bulk
    Then the outreach records of the first and second Applications are stored nowhere
    And the third Application's "Application note" still shows its Ready text

  @happy @ac-12.1 @ac-9.5
  Scenario: Deleting one Application's details leaves another Application's texts alone
    Given the Candidate has a second Application "Staff Engineer" at "Northwind Labs" with a Ready text for the "Referral request"
    When the Candidate deletes the details of the first Application
    Then the second Application's "Referral request" still shows its Ready text

  # ══════════════════════════════════════════════════════════════
  Rule: Expiry deletes them in the same pass as the other details
  # ══════════════════════════════════════════════════════════════

  @happy @ac-12.2
  Scenario: Expiry on the 12-month anniversary deletes all three texts, the names, the causes and the first failed sentence
    When retention.daily runs at 03:00 WAT on 2026-11-10
    Then the Application's details are deleted in that pass, outreach records included
    And no Ready text, no Reader name, no last-run cause and no first failed sentence for the Application is stored anywhere
    And "I led the Zorvex billing migration." is found in no table for the Application
    And the minimal requisition record stays, marked as deleted by expiry

  @boundary @ac-12.2
  Scenario: The day before the anniversary nothing is deleted
    Given the Application was created on 2025-11-11
    When retention.daily runs at 03:00 WAT on 2026-11-10
    Then the outreach records of the Application are all still stored

  @happy @ac-12.2
  Scenario Outline: Expiry does not delete the outreach records of an Application it skips
    Given <situation>
    When retention.daily runs at 03:00 WAT on 2026-11-10
    Then the Application's details and its outreach records are all still stored

    Examples:
      | situation                                                       |
      | the Application is in submission state "uncertain"              |
      | the Application is in submission state "blocked"                |
      | the Application is in submission state "queued"                 |
      | the Application is a sample awaiting the Candidate's review     |
      | the global pause is on                                          |

  # ══════════════════════════════════════════════════════════════
  Rule: A Run in flight makes the Application busy, as a document generation does
  # ══════════════════════════════════════════════════════════════

  @sad @ac-12.3
  Scenario: Manual deletion is refused with the existing busy conflict while a Run is in flight
    Given a Run for the "Referral request" is in flight
    When the Candidate deletes the details of the Application
    Then the request is refused with the existing busy conflict
    And the Application's details and its outreach records are all still stored

  @sad @ac-12.3
  Scenario: Expiry skips an Application with a Run in flight
    Given a Run for the "Referral request" is in flight
    When retention.daily runs at 03:00 WAT on 2026-11-10
    Then the Application's details and its outreach records are all still stored

  @happy @ac-12.3
  Scenario: Deletion works again as soon as the Run has ended
    Given a Run for the "Referral request" has ended with "provider_error"
    When the Candidate deletes the details of the Application
    Then the Application's details are deleted, outreach records included

  @sad @ac-12.3 @ac-7.10
  Scenario Outline: A Run that finishes after the details were deleted writes nothing, not even a first failed sentence
    Given a Run for the "Introduction" is in flight
    And the Application's details are deleted by a path that bypassed the busy check
    When the provider's reply arrives and it is <reply>, and the Run completes
    Then the Run writes no Ready text, no last-run cause, no first failed sentence and no in-flight state
    And no outreach record for the Application is stored anywhere

    Examples:
      | reply                                                                                              |
      | the usual reply                                                                                    |
      | a reply whose only sentences fail the claim rules, the first being "I led the Zorvex billing migration." |

  # ══════════════════════════════════════════════════════════════
  Rule: Outreach rows belong to the Candidate and sit under row-level security
  # ══════════════════════════════════════════════════════════════

  @permission @ac-12.4
  Scenario: Every outreach row carries the owning Candidate's id
    When the stored outreach rows of the Application are read
    Then every outreach row of the Application carries the id of the Candidate "sam@example.com"

  @permission @ac-12.4
  Scenario: Another Candidate's database session sees none of the rows
    Given the Candidate "ola@example.com" has an Application with no outreach records
    When the storage is read as the Candidate "ola@example.com"
    Then no outreach row of the Candidate "sam@example.com" is returned
    And no Ready text, Reader name, last-run cause or first failed sentence of that Candidate is returned

  # ══════════════════════════════════════════════════════════════
  Rule: Text is kept out of logs and analytics
  # ══════════════════════════════════════════════════════════════

  @happy @ac-12.5
  Scenario: A Run's log lines hold counts and causes only
    Given Career Profile version 1 is approved and Anthropic is approved
    And the next Referral request reply is the usual reply plus one sentence that fails the claim rules
    When the Candidate writes the "Referral request" again
    Then the Run's log lines hold the Kind, the cause, and the counts of sentences kept and removed
    And no log line holds the Ready text, any sentence of the reply, or the removed sentence

  @happy @ac-12.5
  Scenario: No analytics event holds a Ready text
    Given the Candidate writes the "Introduction" again and copies it
    When the analytics events for the day are read
    Then no analytics event holds any part of a Ready text

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1 (5 Rules)
# Total scenarios:   16  (outlines counted once; 16 automated, 0 @manual)
# Path coverage:     happy, sad, boundary, permission, concurrent (Run finishing after deletion)
# Gaps:              None for AC 12.1 to 12.5, including the first failed sentence. AC 12.4 at the route level and
#                    AC 12.6 are in outreach-availability.feature.
# ─────────────────────────────────────────────────────────────────────
