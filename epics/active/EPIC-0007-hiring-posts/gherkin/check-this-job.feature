# Source: EPIC-0007 prd.md — User stories 6, 9, 10; Acceptance criteria 5.1-5.7, 8.1-8.2 (Phase 2, and Phase 3 row form)
# Owner decision D3: Phase 2 ships first. D7: a linkedin.com URL gets a client-side warning and can be sent anyway.
# The "Check this job" field sends the same request the existing paste form sends (pasted-link flow,
#   origin pasted_link). "The existing paste form" below means the EPIC-0001 paste form on the Job
#   Postings page. Its messages are reused verbatim; steps name them by error code or existing copy.
# Existing error codes: job_link_empty, job_link_invalid (field errors); a known URL returns created false.
# r1: copy follows ../copy-deck.md (C-HP-CHECK-HELP, C-HP-CHECK-HELP-SOLO, C-HP-LI-WARN, C-HP-LI-WARN-SEND,
#   C-HP-CHECK-CREATED, C-HP-CHECK-VIEW, C-HP-ROW-HELP, C-HP-NOTCHECKED). Scenarios changed in r1 carry @r1.
# r2: the over-long link (2049 characters) asserts today's behaviour on origin/main: the existing
#   pasteJobLinkRequestSchema max(2048) gives a plain 400 bad_request; usePasteJobLink shows the
#   C-ERR-2 toast via toastActionFailed("check the link"), no field error, input kept. No API change
#   (D3, prd.r1.md) and no browser-side length check. Scenarios changed in r2 carry @r2.
# r4 (EPIC-0011, owner decision 2026-11-09): the section keeps its heading, one help line and one
#   "Check this job" button; the form (URL field, submit, description panel) now opens in a dialog.
#   Result lines render inside that dialog. Scenarios changed in r4 carry @r4.
# r3 (owner decisions D10, D11; QA gate QA-P1-R-01 to R-03). Scenarios changed or added in r3 carry @r3.
#   - Build: Phases 2 and 1 have shipped (the current build). Phase 2 alone is unreachable and no longer
#     specified (R-03). Help text: C-HP-CHECK-HELP while the C-HP-HINT note is rendered, C-HP-CHECK-HELP-SOLO
#     otherwise (hiring-view.feature HV:297 rule, copy-deck SA-2).
#   - D10: a link pasted through "Check this job" follows EPIC-0006's hiding rules (EPIC-0006 prd.r3 AC-3.1,
#     AC-3.4, AC-5.5, AC-5.7; proposal P2 kept at its default, no exemption). A hidden result shows the
#     EPIC-0006 B7 line (EPIC-0006 copy-deck.r1.md "Add a job link, hidden result") instead of
#     "Job Posting saved." and instead of the success toast:
#       new and hidden:   "Saved, but hidden: {reason}." (addJobLink.hidden.created)
#       known and hidden: "You already have this Job Posting. It's hidden: {reason}." (addJobLink.hidden.existing)
#       both followed by the link "View it" (addJobLink.hidden.view) to the posting's detail page.
#     {reason} is the first hidden reason in AC-3.4 order: "off-target role", "entry-level role",
#     "no posted date", "posted more than 60 days ago" (addJobLink.hidden.reason.*).
#   - A "visible posting" below means one that is not hidden for the session Candidate: it has a valid posted
#     date no more than 60 days before today (WAT), its title is in one of her target Role families, and it is
#     not below her seniority setting. Default fixture: titled "Senior Frontend Engineer", posted date
#     2026-10-20T10:00:00Z; she targets Frontend with the default seniority setting; today in WAT is 2026-10-24.
#     A host Eve does not fetch (any host other than Greenhouse, Lever, Ashby, including linkedin.com) gives an
#     undated posting, so it is always hidden with "no posted date".
#   - D11 (EPIC-0002 D13): before EPIC-0002 slice D only the Operator's postings are evaluated; an invitee's
#     posting is stored with status "waiting_to_be_checked". Each Candidate has their own row for a URL.
# Candidates: "ada@example.com" (Operator), "bola@example.com" (invited, finished Onboarding).

Feature: Check this job from the Hiring view
  As a Candidate
  I want to paste the application link from a hiring post into the Hiring view
  So that Eve checks that job with my normal rules and handles it like any other pasted link

  Background:
    Given Phases 2 and 1 have shipped
    And "ada@example.com" is signed in
    And she targets Frontend with the default seniority setting
    And today in WAT is 2026-10-24

  # ── Happy path (AC 5.1, 5.2, 5.3) ───────────────────────────

  @happy @phase1 @phase2 @ac-5.1 @ac-1.4 @r1 @r3 @r4
  Scenario Outline: The "Check this job" section has one button that opens the form, and the help text the hint rule picks
    Given her target Role families are <families>
    When she opens the Hiring view
    Then the "Check this job" section shows one button "Check this job" and no URL field
    And choosing that button opens a dialog titled "Check this job"
    And the dialog shows exactly one URL field named "Application link" and one submit button "Check link"
    And the C-HP-HINT note is <hint>
    And the "Check this job" section shows the help text <help text> (<help key>)
    And the text of <other key> is not shown

    Examples:
      | families      | hint         | help key             | other key            | help text                                                                                                                                                   |
      | Frontend only | rendered     | C-HP-CHECK-HELP      | C-HP-CHECK-HELP-SOLO | "Paste the employer's application link from the post, not the LinkedIn post link. Eve checks that job with your usual rules."                                 |
      | Other only    | not rendered | C-HP-CHECK-HELP-SOLO | C-HP-CHECK-HELP      | "Eve can't check pay, hours or sponsorship in a LinkedIn post. Paste the employer's application link from the post, not the post link. Eve checks that job with your usual rules." |

  @happy @phase2 @ac-5.2 @r3
  Scenario: Submitting a Greenhouse link uses the existing pasted-link flow and stores origin pasted_link
    Given no posting with URL "https://boards.greenhouse.io/acme/jobs/4012345" is stored for her
    And the Greenhouse public API stub returns the job "Senior Frontend Engineer" at "Acme" with first_published "2026-10-20T10:00:00Z"
    When she submits "https://boards.greenhouse.io/acme/jobs/4012345" in "Check this job"
    Then the client sends the existing paste request with body field "url" only and a CSRF header
    And one Job Posting is stored for her with origin "pasted_link"
    And the posting is resolved through the Greenhouse public API exactly as the existing paste form does

  @happy @phase2 @ac-5.2
  Scenario: The request carries no new field
    When she submits "https://jobs.lever.co/acme/7f3c2a10-1111-2222-3333-444455556666" in "Check this job"
    Then the request body has exactly one field "url"
    And the request goes to the same endpoint the existing paste form uses

  @happy @phase2 @ac-5.3 @r1 @r3
  Scenario: A new visible posting is shown with its current status and a link to its detail page
    Given the Ashby public API stub returns the job "Senior Frontend Engineer" at "Beta" with publishedAt "2026-10-20T12:00:00.000+00:00"
    And that posting is visible for her: dated, in her target family Frontend and not below her seniority setting
    When she submits "https://jobs.ashbyhq.com/beta/0a1b2c3d-0000-1111-2222-333344445555" in "Check this job"
    Then the section shows "Job Posting saved." (C-HP-CHECK-CREATED) with the posting's current status badge
    And a "View it" link (C-HP-CHECK-VIEW) goes to that posting's detail page
    And the URL field is cleared
    And a success toast is shown
    And no "Saved, but hidden" line is shown

  # ── Hidden result (EPIC-0006 AC-5.5, AC-5.7; owner decision D10) ─

  @happy @phase2 @ac-5.3 @r3
  Scenario Outline: A new link that is hidden for her shows the EPIC-0006 hidden line with the first hidden reason
    Given no posting with URL "<link>" is stored for her
    And the lookup for "<link>" returns a posting titled "<title>" with posted date <posted>
    When she submits "<link>" in "Check this job"
    Then one Job Posting is stored for her with origin "pasted_link" and status "not_checked"
    And the section shows "Saved, but hidden: <reason>." (addJobLink.hidden.created) followed by the link "View it" (addJobLink.hidden.view) to that posting's detail page
    And "Job Posting saved." (C-HP-CHECK-CREATED) is not shown
    And no success toast is shown
    And the URL field is cleared
    And no AI call is made for it

    Examples:
      | link                                                              | title                     | posted               | reason                       |
      | https://jobs.lever.co/acme/fe-undated-1                           | Senior Frontend Engineer  | (none)               | no posted date               |
      | https://boards.greenhouse.io/acme/jobs/4019001                    | Senior Data Engineer      | 2026-10-20T10:00:00Z | off-target role              |
      | https://jobs.ashbyhq.com/beta/0a1b2c3d-0000-1111-2222-333344440001 | Junior Frontend Developer | 2026-10-20T10:00:00Z | entry-level role             |
      | https://jobs.lever.co/acme/fe-old-1                               | Senior Frontend Engineer  | 2026-08-01T10:00:00Z | posted more than 60 days ago |
      | https://jobs.lever.co/acme/data-undated-1                         | Senior Data Engineer      | (none)               | off-target role              |

  @happy @phase2 @ac-5.3 @duplicate @r3
  Scenario: A known link that is hidden for her shows the EPIC-0006 existing hidden line
    Given she already has a posting with URL "https://jobs.lever.co/acme/fe-undated-1" stored with no posted date
    When she submits "https://jobs.lever.co/acme/fe-undated-1" in "Check this job"
    Then the response says created false
    And the section shows "You already have this Job Posting. It's hidden: no posted date." (addJobLink.hidden.existing) followed by the link "View it" (addJobLink.hidden.view) to that posting's detail page
    And no success toast is shown
    And exactly one Job Posting with that URL is stored for her
    And no request is made to the Lever API

  @happy @phase2 @ac-5.3 @duplicate @r3
  Scenario: A link already stored and visible is shown as an already-stored posting
    Given she already has a posting with URL "https://boards.greenhouse.io/acme/jobs/4012345"
    And that posting is visible for her: dated, in her target family Frontend and not below her seniority setting
    When she submits "https://boards.greenhouse.io/acme/jobs/4012345" in "Check this job"
    Then the response says created false
    And the section shows the existing already-stored message
    And it links to the existing posting's detail page
    And no second posting is stored
    And no request is made to the Greenhouse API

  @duplicate @phase2 @ac-5.3 @r3
  Scenario: Double-submitting the same link stores one posting
    Given no posting with URL "https://boards.greenhouse.io/acme/jobs/4012345" is stored for her
    And the Greenhouse stub returns a visible posting "Senior Frontend Engineer" at "Acme" with first_published "2026-10-20T10:00:00Z"
    When she activates submit twice in quick succession with that URL
    Then exactly one posting with that URL is stored for her
    And the section shows "Job Posting saved." (C-HP-CHECK-CREATED) or the existing already-stored message, never an error and never a "Saved, but hidden" line

  # ── Validation (AC 5.3) ─────────────────────────────────────

  @validation @phase2 @ac-5.3
  Scenario Outline: Empty and invalid links show the existing field errors and keep the input
    When she submits <input> in "Check this job"
    Then the field shows the existing error for code <code>
    And the field still holds <input>
    And no posting is stored

    Examples:
      | input                     | code             |
      | ""                        | job_link_empty   |
      | "   "                     | job_link_empty   |
      | "not a link"              | job_link_invalid |
      | "ftp://acme.com/job/1"    | job_link_invalid |
      | "javascript:alert(1)"     | job_link_invalid |

  @boundary @phase2 @ac-5.2 @ac-5.3 @r2 @r3
  Scenario: A 2,048-character link is accepted by the existing paste flow
    When she submits a valid https URL of 2048 characters on host "careers.example.org" in "Check this job"
    Then the client sends the existing paste request with that URL
    And the paste flow accepts it and stores one posting with origin "pasted_link"
    And the section shows "Saved, but hidden: no posted date." (addJobLink.hidden.created) followed by the link "View it", because Eve does not fetch that host

  @boundary @phase2 @ac-5.2 @ac-5.3 @r2
  Scenario: A 2,049-character link gets the existing plain 400 and the existing failure toast, with the input kept
    When she submits a valid https URL of 2049 characters in "Check this job"
    Then the client sends the existing paste request with that URL, with no browser-side length check
    And the response is 400 with error code "bad_request" and no field error code
    And an error toast "Couldn't check the link. Nothing changed. Try again." (C-ERR-2) is shown
    And the field shows no field error and is not marked invalid
    And the field still holds the 2049-character URL
    And no posting is stored

  @boundary @phase2 @ac-5.3
  Scenario: Spaces around a pasted link are trimmed as the existing form trims them
    When she submits "  https://boards.greenhouse.io/acme/jobs/4012345  " in "Check this job"
    Then the stored posting URL is "https://boards.greenhouse.io/acme/jobs/4012345"

  # ── Unsupported hosts (AC 5.4) ──────────────────────────────

  @sad @phase2 @ac-5.4 @r3
  Scenario: A host that is not Greenhouse, Lever or Ashby is stored with no fetch, skipped as unsupported and hidden as undated
    When she submits "https://careers.example.org/jobs/123" in "Check this job"
    Then one posting is stored with origin "pasted_link" and no posted date
    And no request is made to "careers.example.org"
    And the pre-filter skips it with reason "unsupported_application_system"
    And the section shows "Saved, but hidden: no posted date." (addJobLink.hidden.created) followed by the link "View it" (addJobLink.hidden.view) to that posting's detail page
    And no success toast is shown
    And the posting's detail page shows the hidden notice "Hidden from your board: no posted date." (postingDetail.hidden.reason.undated)

  # ── linkedin.com warning (AC 5.5, 5.7, D7) ──────────────────

  @sad @phase2 @ac-5.5 @r1
  Scenario Outline: A linkedin.com URL shows a warning before anything is sent
    When she enters <url> in "Check this job" and activates submit
    Then the warning "Eve can't read LinkedIn, so this link will be saved as not supported. Paste the employer's application link if the post has one." (C-HP-LI-WARN) is shown with a "Save it anyway" button (C-HP-LI-WARN-SEND)
    And no request has been sent to the Eve API

    Examples:
      | url                                                                              |
      | "https://www.linkedin.com/posts/acme_hiring-activity-7250000000000000000-abcd"   |
      | "https://linkedin.com/jobs/view/3999999999"                                      |
      | "https://ng.linkedin.com/posts/acme_hiring-activity-7250000000000000001-wxyz"    |
      | "  https://WWW.LinkedIn.com/feed/update/urn:li:activity:7250000000000000002  "   |
      | "http://www.linkedin.com/posts/acme_x-activity-7250000000000000003-aaaa"         |

  @happy @phase2 @ac-5.5 @ac-5.4 @r1 @r3
  Scenario: The Candidate can send a linkedin.com URL anyway and gets today's server result, hidden as undated
    Given she entered "https://www.linkedin.com/jobs/view/3999999999" and the warning is shown
    When she activates "Save it anyway"
    Then one posting is stored with origin "pasted_link" and no posted date
    And it is skipped as "unsupported_application_system"
    And the section shows "Saved, but hidden: no posted date." (addJobLink.hidden.created) followed by the link "View it" (addJobLink.hidden.view)
    And no success toast is shown

  @duplicate @phase2 @ac-5.5 @r3
  Scenario: Sending a stored linkedin.com URL again shows the existing hidden line
    Given she already has a posting with URL "https://www.linkedin.com/jobs/view/3999999999" stored with no posted date
    And she entered that URL and the warning is shown
    When she activates "Save it anyway"
    Then the section shows "You already have this Job Posting. It's hidden: no posted date." (addJobLink.hidden.existing) followed by the link "View it"
    And exactly one Job Posting with that URL is stored for her

  @happy @phase2 @ac-5.5 @r1
  Scenario: The Candidate can go back and replace the link instead of sending
    Given she entered "https://www.linkedin.com/posts/acme_hiring-activity-7250000000000000000-abcd" and the warning is shown
    When she edits the field instead of activating "Save it anyway"
    Then nothing is sent
    And the field still holds the LinkedIn URL with focus on the field

  @validation @phase2 @ac-5.5
  Scenario Outline: Hosts that only look like LinkedIn get no warning
    When she enters <url> in "Check this job" and activates submit
    Then no LinkedIn warning is shown
    And the paste request is sent

    Examples:
      | url                                                 |
      | "https://notlinkedin.com/jobs/1"                    |
      | "https://linkedin.com.evil.example/jobs/1"          |
      | "https://boards.greenhouse.io/linkedin/jobs/4012345"|
      | "https://careers.example.org/?ref=linkedin.com"     |

  @happy @phase2 @ac-5.5
  Scenario: The warning is client-side only and the API treats a linkedin.com URL as today
    Given a client sends the paste request directly with url "https://www.linkedin.com/jobs/view/3999999999" and a valid CSRF token
    Then the API stores one posting with origin "pasted_link" skipped as "unsupported_application_system"
    And the API response is the same as for a posting pasted from the existing paste form

  @happy @phase2 @ac-5.7 @ac-10.3
  Scenario: A pasted linkedin.com URL causes no request to any linkedin.com host
    Given outbound requests are recorded
    When she sends "https://www.linkedin.com/posts/acme_hiring-activity-7250000000000000000-abcd" anyway from "Check this job"
    And the posting's pre-filter, evaluation and any scheduled job for it complete
    Then no outbound request went to "linkedin.com" or any subdomain of it

  # ── Same behaviour as the existing paste form (AC 5.6) ──────

  @happy @phase2 @ac-5.6 @r3
  Scenario: The same URL pasted through both forms by the same Candidate gives the same stored result
    Given the Greenhouse stub returns a visible posting "Senior Frontend Engineer" at "Acme" with first_published "2026-10-20T10:00:00Z"
    And "ada@example.com" pastes "https://boards.greenhouse.io/acme/jobs/4012345" through the existing paste form and the result is recorded
    And that posting and all its evaluation records are then removed for her
    When she pastes the same URL through "Check this job"
    Then the stored posting has the same origin, status, Eligibility results, Match, Role family, technology checks, skip reason, hidden state and Activation Gate effect as the recorded result
    And both pastes showed the same result line

  @happy @phase2 @ac-5.6 @ac-1.3 @r3
  Scenario: Before EPIC-0002 slice D the Operator's pasted posting is evaluated and an invitee's waits, each in their own row
    Given EPIC-0002 slice D has not shipped
    And "ada@example.com" (Operator) and "bola@example.com" (invitee) have identical Job criteria, target Role families, seniority setting and approved Career Profiles
    And the Greenhouse stub returns a visible posting "Senior Frontend Engineer" at "Acme" with first_published "2026-10-20T10:00:00Z"
    When "ada@example.com" pastes "https://boards.greenhouse.io/acme/jobs/4012345" through the existing paste form
    And "bola@example.com" pastes the same URL through "Check this job"
    Then each Candidate has their own stored row for that URL with origin "pasted_link"
    And both rows have equal Role family, technology checks, skip reason and hidden state
    And "ada@example.com"'s row is evaluated, with Eligibility results and a Match
    And "bola@example.com"'s row has status "waiting_to_be_checked" with no Eligibility results and no Match
    And no model call is made for "bola@example.com"'s row
    And "bola@example.com" sees "Job Posting saved." (C-HP-CHECK-CREATED) with the "Waiting to be checked" status badge
    And neither Candidate's response, row or detail page shows the other Candidate's status, Eligibility results, Match or result line

  @permission @phase2 @ac-5.6 @ac-1.3 @r3
  Scenario: An invitee's waiting row does not change when the Operator's row for the same URL is evaluated
    Given EPIC-0002 slice D has not shipped
    And "bola@example.com" has a row for "https://boards.greenhouse.io/acme/jobs/4012345" with status "waiting_to_be_checked"
    When "ada@example.com" pastes the same URL through "Check this job" and her row is evaluated
    Then "bola@example.com"'s row still has status "waiting_to_be_checked" with no Eligibility results and no Match
    And "ada@example.com"'s result does not report that "bola@example.com" has that posting

  @happy @phase2 @ac-5.6 @r3
  Scenario Outline: Pasting from the Hiring view follows the existing rule for each guard
    Given the Greenhouse stub returns a visible posting "Senior Frontend Engineer" at "Acme" with first_published "2026-10-20T10:00:00Z"
    And <state>
    When she pastes "https://boards.greenhouse.io/acme/jobs/4012345" in "Check this job"
    Then <outcome>, exactly as the existing paste form gives for the same state

    Examples:
      | state                                                         | outcome                                                              |
      | the global pause is on                                        | the posting is evaluated and queued, then submitted after resume     |
      | the cost ceiling has paused paid work                         | the posting is saved but not evaluated until the cost pause ends     |
      | she already has an Application at "Acme" in review            | the existing same-company review applies                             |
      | the daily cap is reached today                                | the existing daily cap behaviour applies                             |
      | the Activation Gate is not yet passed with 2 of 5 samples     | the posting is handled under the Activation Gate as a sample would be |
      | the spend ceiling is reached                                  | the existing spend ceiling behaviour applies                         |
      | an identical posting with another URL already exists          | the existing duplicate prevention applies                            |

  @happy @phase2 @ac-5.6
  Scenario: A per-Candidate paste guard on main applies to the Hiring view too
    Given "bola@example.com" is a non-Operator Candidate subject to the paste wait on main at build time
    When she pastes "https://boards.greenhouse.io/acme/jobs/4012345" in "Check this job"
    Then the same paste wait applies as through the existing paste form

  @happy @phase2 @ac-5.6 @ac-10.2 @r3
  Scenario: A paste from the Hiring view spends only what the existing evaluation spends
    Given the Greenhouse stub returns a visible posting "Senior Frontend Engineer" at "Acme" with first_published "2026-10-20T10:00:00Z"
    And the Anthropic stub prices the existing pasted-link evaluation at a recorded spend S
    When she pastes "https://boards.greenhouse.io/acme/jobs/4012345" in "Check this job"
    Then the recorded spend for that posting is S
    And the spend counts against the existing ceilings

  # ── Permission and tenancy ──────────────────────────────────

  @permission @phase2 @ac-5.2 @ac-1.3
  Scenario: A paste from the Hiring view is stored for the session Candidate only
    Given "bola@example.com" is signed in
    When she pastes "https://boards.greenhouse.io/acme/jobs/4012345" in "Check this job"
    Then the posting belongs to "bola@example.com"
    And "ada@example.com" sees no new posting

  @permission @phase2 @ac-5.3
  Scenario: Another Candidate's stored URL is not reported as already stored
    Given "ada@example.com" already has a posting with URL "https://boards.greenhouse.io/acme/jobs/4012345"
    And "bola@example.com" is signed in
    When she pastes the same URL in "Check this job"
    Then a new posting is stored for "bola@example.com"
    And the response does not reveal that "ada@example.com" has that posting

  # ── Check this job from a Hiring post row (AC 8.1, 8.2) ─────

  @happy @phase3 @ac-8.1 @r1 @r4
  Scenario: A Hiring post row's "Check this job" control opens an empty URL field for that row
    Given Phase 3 has shipped and "ada@example.com" has her own permitted-use record
    And she has a Hiring post "We're hiring a frontend engineer" with canonical URL "https://www.linkedin.com/posts/acme_hiring-activity-7250000000000000000-abcd"
    When she activates "Check this job" on that row
    Then a URL field named "Application link for We're hiring a frontend engineer" (C-HP-ROW-URL-LABEL) opens for that row
    And the field is empty
    And the helper "Paste the employer's application link from this post. Eve doesn't open the post." (C-HP-ROW-HELP) is shown
    And focus moves to the field

  @happy @phase3 @ac-8.1 @ac-10.3
  Scenario: Opening the row field never fetches the LinkedIn post
    Given Phase 3 has shipped and she has a Hiring post with a LinkedIn canonical URL
    And outbound requests are recorded
    When she activates "Check this job" on that row
    Then no outbound request is made
    And the field holds no URL from the post

  @happy @phase3 @ac-8.2 @r1 @r3
  Scenario: Submitting from a row follows the same pasted-link flow
    Given Phase 3 has shipped and she has a Hiring post
    And the Greenhouse stub returns a visible posting "Senior Frontend Engineer" at "Acme" with first_published "2026-10-20T10:00:00Z"
    When she submits "https://boards.greenhouse.io/acme/jobs/4012345" from that row's field
    Then the client sends the existing paste request with only "url" and a CSRF header
    And one posting is stored with origin "pasted_link"
    And the row shows "Job Posting saved." (C-HP-CHECK-CREATED) with a "View it" link to the posting's detail page

  @happy @phase3 @ac-8.2 @r3
  Scenario: Submitting a hidden link from a row shows the EPIC-0006 hidden line in that row
    Given Phase 3 has shipped and she has a Hiring post
    When she submits "https://careers.example.org/jobs/123" from that row's field
    Then one posting is stored with origin "pasted_link"
    And the row shows "Saved, but hidden: no posted date." (addJobLink.hidden.created) followed by the link "View it" (addJobLink.hidden.view)
    And no success toast is shown

  @sad @phase3 @ac-8.2 @ac-5.5 @r1
  Scenario: A row field shows the LinkedIn warning for a linkedin.com URL
    Given Phase 3 has shipped and she has a Hiring post
    When she enters "https://www.linkedin.com/posts/acme_hiring-activity-7250000000000000000-abcd" in that row's field and activates submit
    Then the warning "Eve can't read LinkedIn, so this link will be saved as not supported. Paste the employer's application link if the post has one." (C-HP-LI-WARN) is shown in that row
    And nothing is sent until she activates "Save it anyway"

  @validation @phase3 @ac-8.2 @ac-5.3
  Scenario: A row field shows the existing empty-link error
    Given Phase 3 has shipped and she has a Hiring post
    When she submits an empty row field
    Then the row field shows the existing error for code "job_link_empty"

  @happy @phase3 @ac-8.2 @r1
  Scenario: Submitting from a row changes nothing about the Hiring post and stores no link between them
    Given Phase 3 has shipped and she has a Hiring post with title "We're hiring" and matched technologies "React"
    When she submits "https://boards.greenhouse.io/acme/jobs/4012345" from that row's field
    Then the Hiring post's stored fields are unchanged
    And no stored record links the Hiring post to the new posting
    And the row still shows the "Not vetted" label (C-HP-NOTCHECKED)

  @happy @phase3 @ac-8.1
  Scenario: Opening one row's field leaves the other rows' fields closed
    Given Phase 3 has shipped and she has 3 Hiring posts
    When she activates "Check this job" on the second row
    Then only the second row shows a URL field

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   36  (36 automated, 0 @manual) — 6 are Scenario Outlines
#                    r2: 30 (4 Outlines). r3: +6 (hidden new-link Outline, known hidden link, known hidden
#                    linkedin.com link, invitee-waits split of the AC 5.6 cross-Candidate case (+2), hidden row
#                    result); the help-text scenario became an Outline.
# Path coverage:     happy, sad, validation, boundary, permission, duplicate
# Gaps:              The PRD does not say whether the paste result for a row replaces its field or appears
#                    beside it; the Designer decides. Whether "http://" linkedin URLs are accepted by the
#                    existing schema is not stated; the warning scenario only asserts the warning.
# ─────────────────────────────────────────────────────────────────────
