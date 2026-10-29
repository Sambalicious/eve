# Source: EPIC-0006 prd.r4.md — User stories 5, 6; Acceptance criteria AC-5.1 to AC-5.8 (D6, D7, D8), AC-7.10
# r4 (prd.r4, owner decision 2026-10-29, FU-4, merged PR #60): AC-5.6 corrected and AC-5.8 extended to the paste path.
#   Re-pasting the EXACT stored link still fetches nothing and backfills nothing. Pasting a DIFFERENT link that resolves
#   through an ATS lookup to the same requisition reads its posted date and backfills it (AC-5.6). When that backfill
#   makes the Operator's "not_checked" row visible, the paste claims it to "checking" and evaluates it right away, like
#   a new paste: response "created" false with status "checking", evaluation in the api after the response, no worker
#   job. Cost pause: the row then waits, no call, no spend. Global pause: evaluation runs; only submission waits. Repeated
#   or concurrent re-pastes start exactly one evaluation. A re-paste that claims nothing starts no evaluation. An
#   invitee's (Kofi's) claimed row moves to "waiting_to_be_checked" with no evaluation until EPIC-0002 slice D (D13).
#   r4 fixtures (from apps/api/test/paste-evaluation-allowed.int-spec.ts): requisition "GH-4012345" stored from
#   "https://boards.greenhouse.io/acme/jobs/4012345"; the different link is the embed link
#   "https://boards.greenhouse.io/embed/job_app?for=acme&token=4012345". Ada Okafor is the Operator; Kofi is an invitee.
#   New and changed r4 scenarios are tagged @r4.
# r3 (api-contract.md v1.18.0): the posted date "basis" in step text is the response field "postedDateKind"
#   ("published" or "updated"); postedAt, postedOn, postedDateKind and ageDays are all null or all set.
# r2 tenancy (prd.r2): "the Candidate" is the session Candidate, the Operator Ada unless a scenario names another.
#   Posting facts (title, role family, seniority marker, posted date) are shared; Job criteria, status and counts
#   belong to each Candidate. Cross-Candidate cases live in per-candidate-tenancy.feature. Copy: copy-deck.md keys.
# r1: source fields and formats are the ones observed in live responses on 2026-10-24 (PRD AC-5.2, PROPOSAL P12;
#   architecture.md "Verified source fields"):
#   Greenhouse first_published / updated_at   ISO-8601 with offset; updated_at is the fallback (basis "updated")
#   Lever createdAt                           number, epoch MILLISECONDS; no fallback
#   Ashby publishedAt                         ISO-8601 with milliseconds and offset; no updatedAt key, so no fallback
#   Himalayas pubDate                         number, epoch SECONDS; expiryDate is ignored; no fallback
#   Remote OK date, else epoch                ISO-8601 with offset; epoch is a number, epoch SECONDS; no fallback
#   Remotive publication_date                 ISO-8601 date-time with NO offset, read as UTC; no fallback
#   We Work Remotely RSS pubDate              RFC 822 with offset; no fallback
#   A source with no date field leaves its postings undated (covered below).
# WAT = Africa/Lagos, UTC+1, no daylight saving.
# AC-5.4 reading rules:
#   - A date-only value means 00:00 WAT on that calendar date.
#   - A date-time with no offset is read as UTC (any source).
#   - Invalid (posting stays undated): not a real date or instant; before 2000-01-01; more than 24 hours after the
#     read moment. A value up to 24 hours ahead is stored as the read moment.
#   - The 2000-01-01 lower bound compares calendar dates. These scenarios read the calendar date in WAT, the only
#     reading that agrees with the PRD example (date-only "2000-01-01" is valid and stored as 1999-12-31T23:00Z) and
#     with AC-6.1. So the earliest valid instant is 1999-12-31T23:00:00Z.
# Status (AC-4.3, AC-7.10, P11): a posting hidden when stored is not evaluated and gets status "not_checked".
#   A visible new or backfilled posting is queued (status "checking"); stopped by the cost pause it is
#   "waiting_to_be_checked".
# r5 (prd.r3, PROPOSAL P16): "not_checked" applies only to a posting that would otherwise start as "checking". A
#   pre-filter skip keeps "skipped" / "not_software_role"; a posting with no supported application system, including
#   an undated remote-board posting not resolved through an ATS, keeps "skipped" / "unsupported_application_system".
#   Both stay hidden while undated or off-target.
# PROPOSAL P2 (default): pasted links are NOT exempt from the undated or off-target rules.
# PROPOSAL P4 (default): an updated-only date is stored with basis "updated".
# r2 paste result text is copy-deck.md B7: a new hidden link shows "Saved, but hidden: {reason}."
#   (addJobLink.hidden.created); a known hidden link shows "You already have this Job Posting. It's hidden: {reason}."
#   (addJobLink.hidden.existing); both are followed by the link "View it" (addJobLink.hidden.view). {reason} is
#   addJobLink.hidden.reason.<reason>: "off-target role", "entry-level role", "no posted date",
#   "posted more than 60 days ago".
# r2 tenancy (AC-5.1, AC-5.6, AC-5.8): the posted date is a shared posting fact. A backfill applies to every Candidate
#   who holds the posting, whichever Candidate's run read it. Discovery runs as the Operator until EPIC-0002 slice C, so
#   a backfill queues evaluation only for the Operator's row (cross-Candidate cases in per-candidate-tenancy.feature).
# Epoch fixtures: 1792497600 s = 2026-10-20T12:00:00Z; 1792828800 s = 2026-10-24T08:00:00Z;
#   1792915200 s = 2026-10-25T08:00:00Z; 1792314000 s = 2026-10-18T09:00:00Z; 1791795600 s = 2026-10-12T09:00:00Z;
#   946681199 s = 1999-12-31T22:59:59Z; 946681200 s = 1999-12-31T23:00:00Z.
# Unless stated: the read moment is 2026-10-24T09:00:00+01:00 (08:00Z), today in WAT is 2026-10-24, and the Job criteria are
#   the EPIC-0006 defaults; fixture postings are titled "Senior Frontend Engineer" (a target family, not entry level).

Feature: Every Job Posting stores the date its employer published it
  As the Candidate
  I want each posting to carry the date its source says it was published, and undated postings kept off my board
  So that I can prioritise fresh roles and ignore ones I cannot date

  Background:
    Given today in WAT is 2026-10-24
    And the Candidate's Job criteria are the EPIC-0006 defaults

  # ── Happy path: published field per source (AC-5.1, AC-5.2) ─

  @happy @AC-5.1 @AC-5.2
  Scenario Outline: Each source's published field becomes the posted date with basis "published"
    Given a <source> response lists a new posting titled "Senior Frontend Engineer" with <field> set to <value>
    When a discovery run reads that source at 2026-10-24T08:00:00Z
    Then the stored posting's posted date is <stored instant>
    And its posted date basis is "published"

    Examples:
      | source                       | field             | value                              | stored instant            |
      | Greenhouse board and job API | first_published   | "2026-10-20T14:30:00-04:00"        | 2026-10-20T18:30:00Z      |
      | Lever postings API           | createdAt         | 1792497600000                      | 2026-10-20T12:00:00Z      |
      | Ashby job board API          | publishedAt       | "2026-10-20T12:00:00.000+00:00"    | 2026-10-20T12:00:00Z      |
      | Himalayas                    | pubDate           | 1792497600                         | 2026-10-20T12:00:00Z      |
      | Remote OK                    | date              | "2026-10-20T12:00:00+00:00"        | 2026-10-20T12:00:00Z      |
      | Remote OK                    | epoch             | 1792497600                         | 2026-10-20T12:00:00Z      |
      | Remotive                     | publication_date  | "2026-10-20T12:00:00"              | 2026-10-20T12:00:00Z      |
      | We Work Remotely RSS         | pubDate           | "Tue, 20 Oct 2026 12:00:00 +0000"  | 2026-10-20T12:00:00Z      |

  @happy @AC-5.2
  Scenario Outline: Epoch fields are read in the unit the source uses
    Given a <source> response lists a new posting with <field> <value>
    When a discovery run reads that source at 2026-10-24T08:00:00Z
    Then the stored posting <result>

    Examples:
      | source             | field     | value           | result                                                      |
      | Himalayas          | pubDate   | 1792497600      | has the posted date 2026-10-20T12:00:00Z                    |
      | Himalayas          | pubDate   | 1792497600000   | has no posted date (read as seconds, far in the future)     |
      | Remote OK          | epoch     | 1792497600      | has the posted date 2026-10-20T12:00:00Z                    |
      | Remote OK          | epoch     | 1792497600000   | has no posted date (read as seconds, far in the future)     |
      | Lever postings API | createdAt | 1792497600000   | has the posted date 2026-10-20T12:00:00Z                    |
      | Lever postings API | createdAt | 1792497600      | has no posted date (read as milliseconds, January 1970)     |

  @happy @AC-5.2
  Scenario: The published field wins over the updated field when both are present
    Given a Greenhouse response lists a new posting with first_published "2026-09-01T10:00:00Z" and updated_at "2026-10-22T10:00:00Z"
    When a discovery run reads that source
    Then the stored posting's posted date is 2026-09-01T10:00:00Z
    And its posted date basis is "published"

  @happy @AC-5.2
  Scenario: Remote OK uses date before epoch when both are valid
    Given a Remote OK response lists a new posting with date "2026-10-20T12:00:00+00:00" and epoch 1792584000
    When a discovery run reads that source
    Then the stored posting's posted date is 2026-10-20T12:00:00Z

  @happy @AC-5.2
  Scenario: Remote OK falls back to epoch when date is invalid
    Given a Remote OK response lists a new posting with date "not a date" and epoch 1792497600
    When a discovery run reads that source
    Then the stored posting's posted date is 2026-10-20T12:00:00Z
    And its posted date basis is "published"

  @happy @AC-5.2
  Scenario: Himalayas expiryDate is ignored
    Given a Himalayas response lists a new posting with pubDate 1792497600 and expiryDate 1795089600
    When a discovery run reads that source
    Then the stored posting's posted date is 2026-10-20T12:00:00Z
    And its posted date basis is "published"

  @sad @AC-5.2
  Scenario: A Himalayas posting with only an expiryDate is undated
    Given a Himalayas response lists a new posting with no pubDate and expiryDate 1795089600
    When a discovery run reads that source
    Then the stored posting has no posted date
    And it is hidden as undated

  # ── Offset-less date-times (AC-5.2, AC-5.4, P12) ────────────

  @boundary @AC-5.2 @AC-5.4
  Scenario Outline: A date-time with no offset is read as UTC
    Given a <source> response lists a new posting with <field> <value>
    When a discovery run reads that source at 2026-10-24T08:00:00Z
    Then the stored posting's posted date is <stored instant>
    And its posted date's WAT calendar date is <WAT date>

    Examples:
      | source     | field            | value                  | stored instant        | WAT date   |
      | Remotive   | publication_date | "2026-10-17T16:04:29"  | 2026-10-17T16:04:29Z  | 2026-10-17 |
      | Remotive   | publication_date | "2026-08-24T23:30:00"  | 2026-08-24T23:30:00Z  | 2026-08-25 |
      | Remotive   | publication_date | "2026-08-24T22:59:59"  | 2026-08-24T22:59:59Z  | 2026-08-24 |
      | Greenhouse | first_published  | "2026-10-20T12:00:00"  | 2026-10-20T12:00:00Z  | 2026-10-20 |

  @boundary @AC-5.4 @AC-6.2
  Scenario Outline: An offset-less Remotive date near the 60-day boundary decides visibility by its UTC reading
    Given a Remotive response lists a new posting with publication_date <value>
    When a discovery run reads that source at 2026-10-24T08:00:00Z
    Then the posting <visibility>

    Examples:
      | value                  | visibility                          |
      | "2026-08-24T23:30:00"  | is visible (age 60)                 |
      | "2026-08-24T22:59:59"  | is hidden as older than 60 days     |

  # ── Updated-only date (AC-5.3, P4) ──────────────────────────

  @happy @AC-5.3
  Scenario: A Greenhouse posting with only an updated date stores it with basis "updated"
    Given a Greenhouse response lists a new posting with no first_published and updated_at "2026-10-22T10:00:00Z"
    When a discovery run reads that source
    Then the stored posting's posted date is 2026-10-22T10:00:00Z
    And its posted date basis is "updated"

  @happy @AC-5.3
  Scenario: An invalid published field falls back to a valid updated field
    Given a Greenhouse response lists a new posting with first_published "1999-12-31T22:00:00Z" and updated_at "2026-10-22T10:00:00Z"
    When a discovery run reads that source
    Then the stored posting's posted date is 2026-10-22T10:00:00Z
    And its posted date basis is "updated"

  @sad @AC-5.2 @AC-4.3 @AC-7.10
  Scenario Outline: An ATS source with no fallback field and no valid published field leaves the posting undated and not checked
    Given a <source> response lists a new posting titled "Senior Frontend Engineer" with no valid <published field>
    When a discovery run reads that source
    Then the stored posting has no posted date
    And it is hidden as undated
    And its status is "not_checked"

    Examples:
      | source               | published field  |
      | Lever postings API   | createdAt        |
      | Ashby job board API  | publishedAt      |

  @sad @AC-5.2 @AC-4.3 @AC-7.10
  Scenario Outline: An undated remote-board posting not resolved through an ATS stays skipped as an unsupported application system
    # r5 (PROPOSAL P16): its starting state is unchanged by this epic; it never gets "not_checked".
    Given the model gateway fake records every call
    And a <source> response lists a new posting titled "Senior Frontend Engineer" with no valid <published field> whose apply link resolves to no supported ATS
    When a discovery run reads that source
    Then the stored posting has no posted date
    And it is hidden as undated
    And its status is "skipped" with skip reason "unsupported_application_system"
    And the model gateway fake recorded no call for it

    Examples:
      | source               | published field  |
      | Himalayas            | pubDate          |
      | Remote OK            | date or epoch    |
      | Remotive             | publication_date |
      | We Work Remotely RSS | pubDate          |

  @sad @AC-5.2
  Scenario: An Ashby posting with no valid publishedAt is undated because Ashby sends no updated field
    Given an Ashby response, with no updatedAt key on any job, lists a new posting with publishedAt "garbage"
    When a discovery run reads that source
    Then the stored posting has no posted date
    And its posted date basis is none

  @sad @AC-5.2
  Scenario: A Greenhouse posting with neither field valid is undated
    Given a Greenhouse response lists a new posting with no first_published and updated_at "garbage"
    When a discovery run reads that source
    Then the stored posting has no posted date

  # ── Remote board resolved through an ATS, pasted links (AC-5.2) ─

  @happy @AC-5.2
  Scenario: A remote-board posting resolved through an ATS uses the board's published date when present
    Given a Himalayas response lists a posting with pubDate 1792314000 whose apply link resolves to a Greenhouse job with first_published "2026-10-10T09:00:00Z"
    When a discovery run reads Himalayas and resolves the posting through the ATS
    Then the stored posting's posted date is 2026-10-18T09:00:00Z
    And its posted date basis is "published"

  @happy @AC-5.2
  Scenario: A remote-board posting resolved through an ATS uses the ATS fields when the board has no date
    Given a Remotive response lists a posting with no publication_date whose apply link resolves to an Ashby job with publishedAt "2026-10-10T09:00:00.000+00:00"
    When a discovery run reads Remotive and resolves the posting through the ATS
    Then the stored posting's posted date is 2026-10-10T09:00:00Z
    And its posted date basis is "published"

  @happy @AC-5.2
  Scenario: A remote-board posting resolved through an ATS with only an updated date uses basis "updated"
    Given a We Work Remotely response lists a posting with no valid pubDate whose apply link resolves to a Greenhouse job with only updated_at "2026-10-21T09:00:00Z"
    When a discovery run reads We Work Remotely and resolves the posting through the ATS
    Then the stored posting's posted date is 2026-10-21T09:00:00Z
    And its posted date basis is "updated"

  @happy @AC-5.2
  Scenario Outline: A pasted link uses the ATS fields from its lookup
    Given the Candidate is signed in to the dashboard with their Google account
    And the <ats> lookup for the link "<link>" returns <field> <value>
    When the Candidate pastes the link "<link>"
    Then the stored posting's posted date is <stored instant>
    And its posted date basis is "<basis>"

    Examples:
      | ats        | link                                                | field           | value                             | stored instant        | basis     |
      | Greenhouse | https://boards.greenhouse.io/globex/jobs/4012345    | first_published | "2026-10-20T10:00:00Z"            | 2026-10-20T10:00:00Z  | published |
      | Greenhouse | https://boards.greenhouse.io/globex/jobs/4012346    | updated_at only | "2026-10-21T10:00:00Z"            | 2026-10-21T10:00:00Z  | updated   |
      | Lever      | https://jobs.lever.co/globex/abc-123                | createdAt       | 1792497600000                     | 2026-10-20T12:00:00Z  | published |
      | Ashby      | https://jobs.ashbyhq.com/globex/7f3e                | publishedAt     | "2026-10-20T12:00:00.000+00:00"   | 2026-10-20T12:00:00Z  | published |

  # ── Validation: invalid values (AC-5.4) ─────────────────────

  @validation @AC-5.4
  Scenario Outline: An invalid ISO-8601 published value leaves the posting undated
    Given a Greenhouse response lists a new posting with no updated_at and first_published <value>
    When a discovery run reads that source at 2026-10-24T08:00:00Z
    Then the stored posting has no posted date
    And it is hidden as undated

    Examples:
      | value                        |
      | "not a date"                 |
      | ""                           |
      | null                         |
      | "2026-02-30"                 |
      | "2026-13-01T00:00:00Z"       |
      | "1999-12-31T22:59:59Z"       |
      | "1970-01-01T00:00:00Z"       |
      | "2026-10-25T08:00:01Z"       |
      | "2027-01-01T00:00:00Z"       |
      | true                         |
      | {}                           |

  @validation @AC-5.4
  Scenario Outline: An invalid epoch-seconds value leaves the posting undated
    Given a Himalayas response lists a new posting with pubDate <value>
    When a discovery run reads that source at 2026-10-24T08:00:00Z
    Then the stored posting has no posted date

    Examples:
      | value              |
      | -1                 |
      | 0                  |
      | 946681199          |
      | 1792915201         |
      | "soon"             |
      | null               |

  @validation @AC-5.4
  Scenario Outline: An invalid epoch-milliseconds value leaves the posting undated
    Given a Lever response lists a new posting with createdAt <value>
    When a discovery run reads that source at 2026-10-24T08:00:00Z
    Then the stored posting has no posted date

    Examples:
      | value              |
      | -1                 |
      | 0                  |
      | 946681199999       |
      | 1792915200001      |
      | "soon"             |
      | 1.5e400            |

  # ── Boundary: validity edges (AC-5.4) ───────────────────────

  @boundary @AC-5.4
  Scenario Outline: The 2000-01-01 lower bound compares WAT calendar dates
    Given a Greenhouse response lists a new posting with no updated_at and first_published <value>
    When a discovery run reads that source at 2026-10-24T08:00:00Z
    Then the stored posting <result>

    Examples:
      | value                    | result                                        |
      | "1999-12-31T22:59:59Z"   | has no posted date                            |
      | "1999-12-31T23:00:00Z"   | has the posted date 1999-12-31T23:00:00Z      |
      | "1999-12-31T23:30:00"    | has the posted date 1999-12-31T23:30:00Z      |
      | "2000-01-01T00:00:00Z"   | has the posted date 2000-01-01T00:00:00Z      |
      | "1999-12-31"             | has no posted date                            |
      | "2000-01-01"             | has the posted date 1999-12-31T23:00:00Z      |

  @boundary @AC-5.4
  Scenario Outline: The lower bound applies to epoch values
    Given a <source> response lists a new posting with <field> <value>
    When a discovery run reads that source at 2026-10-24T08:00:00Z
    Then the stored posting <result>

    Examples:
      | source             | field     | value          | result                                     |
      | Himalayas          | pubDate   | 946681199      | has no posted date                         |
      | Himalayas          | pubDate   | 946681200      | has the posted date 1999-12-31T23:00:00Z   |
      | Lever postings API | createdAt | 946681199999   | has no posted date                         |
      | Lever postings API | createdAt | 946681200000   | has the posted date 1999-12-31T23:00:00Z   |

  @boundary @AC-5.4
  Scenario Outline: A value up to 24 hours after the read moment is stored as the read moment
    Given a Himalayas response lists a new posting with pubDate <value>
    When a discovery run reads that source at 2026-10-24T08:00:00Z
    Then the stored posting <result>

    Examples:
      | value        | moment it names        | result                                         |
      | 1792828800   | 2026-10-24T08:00:00Z   | has the posted date 2026-10-24T08:00:00Z       |
      | 1792828801   | 2026-10-24T08:00:01Z   | has the posted date 2026-10-24T08:00:00Z       |
      | 1792872000   | 2026-10-24T20:00:00Z   | has the posted date 2026-10-24T08:00:00Z       |
      | 1792915200   | 2026-10-25T08:00:00Z   | has the posted date 2026-10-24T08:00:00Z       |
      | 1792915201   | 2026-10-25T08:00:01Z   | has no posted date                             |

  @boundary @AC-5.4
  Scenario Outline: A date-only value means 00:00 WAT on that date
    Given a Greenhouse response lists a new posting with first_published <value>
    When a discovery run reads that source at 2026-10-24T08:00:00Z
    Then the stored posting's posted date is <stored instant>
    And its posted date's WAT calendar date is <WAT date>

    Examples:
      | value          | stored instant           | WAT date   |
      | "2026-10-20"   | 2026-10-19T23:00:00Z     | 2026-10-20 |
      | "2026-08-24"   | 2026-08-23T23:00:00Z     | 2026-08-24 |
      | "2026-10-24"   | 2026-10-23T23:00:00Z     | 2026-10-24 |
      | "2026-10-25"   | 2026-10-24T08:00:00Z     | 2026-10-24 |

  @boundary @AC-5.4
  Scenario: A date-only value for the day after tomorrow is more than 24 hours ahead and invalid
    Given a Greenhouse response lists a new posting with no updated_at and first_published "2026-10-26"
    When a discovery run reads that source at 2026-10-24T08:00:00Z
    Then the stored posting has no posted date

  # ── Undated postings (AC-5.5) ───────────────────────────────

  @happy @AC-5.5 @AC-7.10
  Scenario: An undated discovered posting is stored as not checked, hidden and never sent to the model
    Given the model gateway fake records every call
    And a Lever postings API response lists a new posting titled "Senior Frontend Engineer" with no createdAt
    When a discovery run reads that source
    Then the posting is stored with no posted date
    And it is hidden as undated
    And its status is "not_checked"
    And the model gateway fake recorded no call for it

  @happy @AC-5.5 @AC-5.7
  Scenario: A new pasted link with no posted date is saved and the result names the hidden reason
    Given the Candidate is signed in to the dashboard with their Google account
    And the Lever lookup for "https://jobs.lever.co/globex/abc-999" returns a posting titled "Senior Frontend Engineer" with no createdAt
    When the Candidate pastes the link "https://jobs.lever.co/globex/abc-999"
    Then the paste result reads "Saved, but hidden: no posted date." (addJobLink.hidden.created) followed by the link "View it"
    And the Job Posting is stored with no posted date and status "not_checked"
    And no AI call is made for it

  @happy @AC-5.7
  Scenario Outline: The paste result names the first hidden reason for a hidden new link
    Given the Candidate is signed in to the dashboard with their Google account
    And the lookup for "<link>" returns a posting titled "<title>" with posted date <posted>
    When the Candidate pastes the link "<link>"
    Then the paste result reads "Saved, but hidden: <reason>." (addJobLink.hidden.created)

    Examples:
      | link                                             | title                     | posted               | reason                       |
      | https://jobs.lever.co/globex/data-1              | Senior Data Engineer      | 2026-10-20T10:00:00Z | off-target role              |
      | https://jobs.lever.co/globex/junior-1            | Junior Frontend Developer | 2026-10-20T10:00:00Z | entry-level role             |
      | https://jobs.lever.co/globex/old-1               | Senior Frontend Engineer  | 2026-08-01T10:00:00Z | posted more than 60 days ago |
      | https://jobs.lever.co/globex/junior-data-undated | Junior Data Engineer      | (none)               | off-target role              |

  @happy @AC-5.7
  Scenario: Re-pasting a known hidden link says the Candidate already has it and names the hidden reason
    Given the Candidate is signed in to the dashboard with their Google account
    And the link "https://jobs.lever.co/globex/abc-999" is stored as an undated Job Posting
    When the Candidate pastes the link "https://jobs.lever.co/globex/abc-999" again
    Then the paste result reads "You already have this Job Posting. It's hidden: no posted date." (addJobLink.hidden.existing) followed by the link "View it"
    And exactly one Job Posting exists for that link

  @sad @AC-5.7
  Scenario: A visible pasted link shows no hidden reason
    Given the Candidate is signed in to the dashboard with their Google account
    And the Lever lookup for "https://jobs.lever.co/globex/fe-1" returns a posting titled "Senior Frontend Engineer" with createdAt 1792497600000
    When the Candidate pastes the link "https://jobs.lever.co/globex/fe-1"
    Then the paste result names no hidden reason

  # ── Backfill (AC-5.6, AC-5.8) ───────────────────────────────

  @happy @AC-5.6
  Scenario: A discovery read backfills the posted date of a stored undated posting and changes nothing else
    Given the Job Posting with requisition "GH-4012345" is stored with no posted date, status "evaluation_failed" and failure kind "not_configured"
    And every other column of that posting is recorded
    And a Greenhouse response lists requisition "GH-4012345" with first_published "2026-10-10T09:00:00Z"
    When a discovery run reads that source
    Then the stored posting's posted date is 2026-10-10T09:00:00Z with basis "published"
    And every other column of that posting equals the recorded values

  @happy @AC-5.6
  Scenario: A backfill with only an updated date writes basis "updated"
    Given the Job Posting with requisition "GH-77" is stored with no posted date
    And a Greenhouse response lists requisition "GH-77" with no first_published and updated_at "2026-10-15T09:00:00Z"
    When a discovery run reads that source
    Then the stored posting's posted date is 2026-10-15T09:00:00Z with basis "updated"

  @happy @AC-5.6
  Scenario: A backfill from Himalayas reads pubDate as epoch seconds
    Given the Job Posting with requisition "HM-54" is stored with no posted date
    And a Himalayas response lists requisition "HM-54" with pubDate 1792497600
    When a discovery run reads that source
    Then the stored posting's posted date is 2026-10-20T12:00:00Z with basis "published"

  @sad @AC-5.6
  Scenario: A stored posted date is never overwritten
    Given the Job Posting with requisition "GH-4012345" is stored with posted date 2026-10-10T09:00:00Z and basis "updated"
    And a Greenhouse response lists requisition "GH-4012345" with first_published "2026-09-01T09:00:00Z"
    When a discovery run reads that source
    Then the stored posting's posted date is still 2026-10-10T09:00:00Z with basis "updated"

  @sad @AC-5.6
  Scenario: A backfill read with no valid date leaves the posting undated
    Given the Job Posting with requisition "HM-55" is stored with no posted date
    And a Himalayas response lists requisition "HM-55" with pubDate "not a date"
    When a discovery run reads that source
    Then the stored posting still has no posted date

  @sad @AC-5.6
  Scenario: A posting its source no longer lists stays undated and hidden
    Given the Job Posting with requisition "GH-999" from Greenhouse board "globex" is stored with no posted date
    And the Greenhouse board "globex" response no longer lists requisition "GH-999"
    When a discovery run reads that source
    Then the stored posting still has no posted date
    And it is still hidden as undated

  @sad @AC-5.6 @r4
  Scenario: Re-pasting the exact stored link of an undated posting triggers no fetch and backfills nothing
    # r4: renamed from "Re-pasting a known undated link ..."; AC-5.6 now limits this rule to the exact stored link.
    Given the Candidate is signed in to the dashboard with their Google account
    And the link "https://jobs.lever.co/globex/abc-999" is stored as an undated Job Posting
    And all outbound network access fails every request
    When the Candidate pastes the link "https://jobs.lever.co/globex/abc-999" again
    Then no outbound network request was made
    And the stored posting still has no posted date

  @happy @AC-5.6 @r4
  Scenario: Pasting a different link to a stored undated requisition looks it up and backfills its posted date
    Given the Candidate is signed in to the dashboard with their Google account
    And the Job Posting with requisition "GH-4012345" is stored from "https://boards.greenhouse.io/acme/jobs/4012345" with no posted date
    And the Greenhouse lookup for requisition "GH-4012345" returns first_published "2026-10-10T09:00:00Z"
    When the Candidate pastes the link "https://boards.greenhouse.io/embed/job_app?for=acme&token=4012345"
    Then a Greenhouse lookup for requisition "GH-4012345" was made
    And the stored posting's posted date is 2026-10-10T09:00:00Z with basis "published"
    And exactly one Job Posting exists for requisition "GH-4012345"

  @sad @AC-5.6 @r4
  Scenario: A different-link re-paste never overwrites a stored posted date
    Given the Candidate is signed in to the dashboard with their Google account
    And the Job Posting with requisition "GH-4012345" is stored with posted date 2026-10-12T09:00:00Z and basis "updated"
    And the Greenhouse lookup for requisition "GH-4012345" returns first_published "2026-10-10T09:00:00Z"
    When the Candidate pastes the link "https://boards.greenhouse.io/embed/job_app?for=acme&token=4012345"
    Then the stored posting's posted date is still 2026-10-12T09:00:00Z with basis "updated"

  @happy @AC-5.8 @AC-7.10
  Scenario: A not-checked posting a backfill makes visible is queued for evaluation by that run
    # r2: the run is the Operator's; the Operator's row is the one queued (AC-5.8).
    Given the Job Posting "Senior Frontend Engineer at Globex" with requisition "GH-4012345" is stored with no posted date and status "not_checked"
    And the global pause and the cost pause are off
    And a Greenhouse response lists requisition "GH-4012345" with first_published "2026-10-10T09:00:00Z"
    When a discovery run reads that source
    Then "Senior Frontend Engineer at Globex" is queued for evaluation by that run with status "checking"
    And its evaluation reserves spend against the monthly ceiling like a newly stored posting

  @sad @AC-5.8
  Scenario: A backfilled posting that was already evaluated is not queued again
    Given the Job Posting "Senior Frontend Engineer at Globex" with requisition "GH-4012345" is stored with no posted date and status "skipped" with skip reason "weak_core_match"
    And a Greenhouse response lists requisition "GH-4012345" with first_published "2026-10-10T09:00:00Z"
    When a discovery run reads that source
    Then no model call is made for "Senior Frontend Engineer at Globex"
    And its status is still "skipped"

  @sad @AC-5.8
  Scenario: A backfilled failed posting is not queued by the run; "Check again" counts it instead
    Given the Job Posting "Senior Frontend Engineer at Globex" with requisition "GH-4012345" is stored with no posted date, status "evaluation_failed" and failure kind "not_configured"
    And a Greenhouse response lists requisition "GH-4012345" with first_published "2026-10-10T09:00:00Z"
    When a discovery run reads that source
    Then no model call is made for "Senior Frontend Engineer at Globex"
    And its status is still "evaluation_failed" with failure kind "not_configured"
    And the "Check again" count includes it

  @sad @AC-5.8 @AC-5.6
  Scenario: A posting a backfill dates but that stays hidden for another reason is not queued
    Given the Job Posting "Senior Data Engineer at Globex" with role family "data_ml" and requisition "GH-55" is stored with no posted date and status "not_checked"
    And a Greenhouse response lists requisition "GH-55" with first_published "2026-10-10T09:00:00Z"
    When a discovery run reads that source
    Then its posted date is 2026-10-10T09:00:00Z
    And no model call is made for it
    And its status is still "not_checked"

  @sad @AC-5.8 @AC-6.2
  Scenario: A posting a backfill dates older than 60 days stays hidden and is not queued
    Given the Job Posting "Senior Frontend Engineer at Globex" with requisition "GH-56" is stored with no posted date and status "not_checked"
    And a Greenhouse response lists requisition "GH-56" with first_published "2026-07-01T09:00:00Z"
    When a discovery run reads that source
    Then its posted date is 2026-07-01T09:00:00Z
    And it is hidden as older than 60 days
    And no model call is made for it
    And its status is still "not_checked"

  @sad @AC-5.8 @AC-7.10
  # r6 (Q3-1): a discovery run is a paid action and does not start during the cost
  # pause, so the run backfills and queues first, and the cost pause starts after it.
  Scenario: A posting a backfill queued waits when the cost pause starts before it is evaluated, like a newly stored posting
    Given the Job Posting "Senior Frontend Engineer at Globex" with requisition "GH-57" is stored with no posted date and status "not_checked"
    And a Greenhouse response lists requisition "GH-57" with first_published "2026-10-10T09:00:00Z"
    And a discovery run has read that source, backfilled the posted date and queued the posting for evaluation
    And paid automation has since been paused for the cost ceiling
    When evaluation reaches the queued posting
    Then no model call is made for it
    And no spend is reserved
    And its status is "waiting_to_be_checked" until the cost pause ends

  # ── r4: a re-paste that backfills is evaluated right away (AC-5.8, FU-4) ──

  @happy @AC-5.8 @AC-7.10 @r4
  Scenario: Ada's re-paste that backfills the posted date claims her not-checked row and evaluates it right away
    Given Ada is signed in to the dashboard with her Google account
    And Ada pasted "https://boards.greenhouse.io/acme/jobs/4012345" while its lookup had no posted date, so her row is "not_checked" and hidden as undated
    And the Greenhouse lookup for requisition "GH-4012345" now returns first_published "2026-10-10T09:00:00Z"
    And the model gateway fake returns a ranked verdict for it
    When Ada pastes the link "https://boards.greenhouse.io/embed/job_app?for=acme&token=4012345"
    Then the paste response reports "created" false with the same posting, status "checking" and no hidden reason
    And after the response the model gateway fake records exactly one call for it, preceded by one spend reservation
    And Ada's status for it is "ranked"
    And no evaluation job was queued for the worker

  @sad @AC-5.8 @AC-7.4 @r4
  Scenario: During the cost pause Ada's backfilling re-paste reports checking, then the row waits with no model call and no spend
    Given Ada is signed in to the dashboard with her Google account
    And Ada's row for requisition "GH-4012345" is "not_checked" and hidden as undated
    And paid automation is paused for the cost ceiling
    And the Greenhouse lookup for requisition "GH-4012345" now returns first_published "2026-10-10T09:00:00Z"
    When Ada pastes the link "https://boards.greenhouse.io/embed/job_app?for=acme&token=4012345"
    Then the paste response reports "created" false with status "checking"
    And Ada's status for it then becomes "waiting_to_be_checked"
    And the model gateway fake recorded no call and no spend reservation

  @happy @AC-5.8 @AC-7.9 @r4
  Scenario: During the global pause Ada's backfilling re-paste is still evaluated and only submission waits
    Given Ada is signed in to the dashboard with her Google account
    And Ada's row for requisition "GH-4012345" is "not_checked" and hidden as undated
    And the global pause is on
    And the Greenhouse lookup for requisition "GH-4012345" now returns first_published "2026-10-10T09:00:00Z"
    And the model gateway fake returns a ranked verdict for it
    When Ada pastes the link "https://boards.greenhouse.io/embed/job_app?for=acme&token=4012345"
    Then the model gateway fake recorded exactly one call for it
    And Ada's status for it is "ranked"
    And no automatic Application is submitted for it while the global pause is on

  @sad @AC-5.8 @r4
  Scenario Outline: A backfilling re-paste that claims nothing starts no evaluation
    Given Ada is signed in to the dashboard with her Google account
    And the Job Posting with requisition "GH-4012345" is stored with no posted date
    And Ada's status for it is "<status>"
    And the Greenhouse lookup for requisition "GH-4012345" now returns first_published "2026-10-10T09:00:00Z"
    When Ada pastes the link "https://boards.greenhouse.io/embed/job_app?for=acme&token=4012345"
    Then the paste response reports "created" false with status "<status>"
    And the stored posting's posted date is 2026-10-10T09:00:00Z
    And the model gateway fake recorded no call and no spend reservation
    And Ada's status for it is still "<status>"

    Examples:
      | status                |
      | ranked                |
      | skipped               |
      | evaluation_failed     |
      | waiting_to_be_checked |

  @sad @AC-5.8 @r4
  Scenario: Re-pasting an already-ranked dated posting through another link starts no evaluation
    Given Ada is signed in to the dashboard with her Google account
    And Ada's row for requisition "GH-4012345", dated 2026-10-10, is "ranked"
    When Ada pastes the link "https://boards.greenhouse.io/embed/job_app?for=acme&token=4012345"
    Then the paste response reports "created" false with status "ranked"
    And the model gateway fake recorded no call and no spend reservation

  @sad @AC-5.8 @AC-6.2 @r4
  Scenario Outline: A backfilling re-paste that leaves the posting hidden keeps it not checked with no model call
    Given Ada is signed in to the dashboard with her Google account
    And the Job Posting "<title>" with requisition "GH-4012345" is stored with no posted date
    And Ada's row for it is "not_checked"
    And the Greenhouse lookup for requisition "GH-4012345" now returns first_published "<published>"
    When Ada pastes the link "https://boards.greenhouse.io/embed/job_app?for=acme&token=4012345"
    Then the paste response reports "created" false with status "not_checked" and hidden reason "<hidden reason>"
    And the stored posting's posted date is <published>
    And the model gateway fake recorded no call and no spend reservation

    Examples:
      | title                    | published            | hidden reason      |
      | Senior Frontend Engineer | 2026-07-01T09:00:00Z | older_than_60_days |
      | Senior Data Engineer     | 2026-10-10T09:00:00Z | off_target         |

  @permission @AC-5.8 @r4
  Scenario: Kofi's backfilling re-paste moves his row to waiting with no evaluation before EPIC-0002 slice D
    Given Kofi is an active Candidate who has completed onboarding and is signed in to the dashboard
    And Kofi's row for requisition "GH-4012345" is "not_checked" and hidden as undated
    And the Greenhouse lookup for requisition "GH-4012345" now returns first_published "2026-10-10T09:00:00Z"
    When Kofi pastes the link "https://boards.greenhouse.io/embed/job_app?for=acme&token=4012345"
    Then the paste response reports "created" false with status "waiting_to_be_checked"
    And Kofi's status for it is "waiting_to_be_checked"
    And no evaluation job was queued and the model gateway fake recorded no call and no spend reservation

  @permission @AC-5.8 @AC-5.6 @r4
  Scenario: Kofi's backfilling re-paste dates the posting for Ada but claims and evaluates none of Ada's rows
    Given Kofi is signed in to the dashboard
    And Ada and Kofi both hold requisition "GH-4012345", each with status "not_checked", hidden as undated
    And the Greenhouse lookup for requisition "GH-4012345" now returns first_published "2026-10-10T09:00:00Z"
    When Kofi pastes the link "https://boards.greenhouse.io/embed/job_app?for=acme&token=4012345"
    Then the shared posted date is 2026-10-10T09:00:00Z for both Candidates
    And Ada's status for it is still "not_checked"
    And the model gateway fake recorded no call

  @duplicate @AC-5.8 @r4
  Scenario: Repeated and concurrent backfilling re-pastes by Ada start exactly one evaluation
    Given Ada is signed in to the dashboard with her Google account
    And Ada's row for requisition "GH-4012345" is "not_checked" and hidden as undated
    And the Greenhouse lookup for requisition "GH-4012345" now returns first_published "2026-10-10T09:00:00Z"
    And the model gateway fake returns a ranked verdict for it
    When Ada pastes "https://boards.greenhouse.io/embed/job_app?for=acme&token=4012345" three times at the same moment and then once more
    Then every paste response reports "created" false with the same posting
    And the model gateway fake recorded exactly one call and one spend reservation for it
    And Ada's status for it is "ranked"

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @AC-5.6
  Scenario: Two discovery reads of the same dated posting write its date once
    Given the Job Posting with requisition "GH-4012345" is stored with no posted date and status "not_checked"
    And a Greenhouse response lists requisition "GH-4012345" with first_published "2026-10-10T09:00:00Z"
    When two discovery runs read that source one after the other
    Then the stored posting's posted date is 2026-10-10T09:00:00Z
    And the posting was queued for evaluation at most once

  @duplicate @AC-5.6
  Scenario: The same requisition on two sources with different dates keeps the first stored date
    Given the Job Posting with requisition "GH-4012345" is stored with no posted date
    And Himalayas lists the posting resolved to requisition "GH-4012345" with pubDate 1791795600
    And Greenhouse lists requisition "GH-4012345" with first_published "2026-10-10T09:00:00Z"
    When a discovery run reads Himalayas and then Greenhouse
    Then the stored posting's posted date is 2026-10-12T09:00:00Z
    And exactly one Job Posting exists for requisition "GH-4012345"

  # ── Basis per posting (AC-5.1) ──────────────────────────────

  @happy @AC-5.1 @AC-6.4
  Scenario: Every newly stored dated posting records the basis it was parsed from
    Given a Greenhouse response lists 3 new postings: one with first_published, one with only updated_at, one with neither
    When a discovery run reads that source
    Then the postings store bases "published", "updated" and none respectively

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   59  (59 automated, 0 @manual) — 17 Scenario Outlines (r4: +11, 1 renamed)
# Path coverage:     happy, sad, validation, boundary, permission, duplicate
# Gaps:              None. Non-blocking interpretations: the 2000-01-01 calendar-date bound is read in WAT (the only
#                    reading that matches the PRD's date-only example); two sources listing the same undated
#                    requisition in one run keep the first stored date (AC-5.6 never-overwrite).
# ─────────────────────────────────────────────────────────────────────
