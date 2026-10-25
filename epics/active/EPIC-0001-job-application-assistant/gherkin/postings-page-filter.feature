# Source: prd-slice-08-postings-paging-filter.md (slice 8 addendum to prd.r4.md,
#     sha256 b0b6918da857fc7c8b8e25ab268a136eebe4f4cfe77769fad59694f919da85df).
#     User stories 1, 2, 3, 7, 8. Acceptance criteria 8W.1 to 8W.15, with 8K.1 and 8R.7 on screen.
#     Decisions D8-16 to D8-19.
# Copy: design-spec-slice-08-postings-paging-filter.md (sha256
#     b80607888c75ab1fb6e955ed27b10d32579d6177624532d1755000f1e7ef60cf), copy IDs C-FILTER-1..10,
#     C-PAGE-1..11, C-EMPTY-9, C-FAMILY-1. Strings in Then steps are exact.
# r2 (run epic-0001-slice-08b, finding DR8-01, Candidate decision D13): the role family control is a
#     non-modal popover panel with a visible title "Role family", a "Close" button and a divider under
#     its header, not a menu. Source: design-spec-slice-08-postings-paging-filter.r2.md (sha256
#     3d080cae95a17b6377288ea9b0c514aab743990ad983bce252d19697c04110d5), "Required Gherkin changes".
#     WEB-01, 02, 04, 11, 18, 40, 41, 42 reworded ("menu" to "panel"/"checkbox"); WEB-46 added at the end
#     so no existing scenario position changes.
# Existing copy reused unchanged: C-EMPTY-2 "No Job Postings yet", the Ranked zero state "Nothing eligible
#     right now", C-LINK-11 (design-spec.r4.md).
# URL parameter names follow the API (8W.3). They are the PRD's proposed names until the contract fixes them.
# Every scenario is independent: it states its own session and data.
# r3 (run epic-0001-slice-08d): prd-slice-08d-postings-follow-ups.md (sha256
#     56613cc6340fdf1f9d15c9058c97ceaa79447dafecc974fce3e46adda7cffda8), ACs 8d.12, 8d.15, 8d.22 to 8d.25,
#     and design-spec-slice-08-postings-paging-filter.r3.md "Required Gherkin changes (r3)". No quoted string
#     changes. WEB-16 gains 4 Examples rows (8d.15). WEB-39 gains the role "status" step (8d.24). WEB-47 to
#     WEB-51 added after WEB-46 so no ID shifts; each is tagged @slice-8d. WEB-50 (8d.23, Close size) and
#     WEB-51 (8d.25; optional in r3, required since r4) go beyond the design's list so that every slice 8d AC has a scenario; the
#     design states 8d.23 is no behaviour change, so WEB-50 confirms today's sizes.
# Slice 8d notation: "%E2%80%8B" is U+200B (zero-width space), "%C2%AD" U+00AD (soft hyphen), "%CC%81"
#     U+0301 (combining acute accent) and "%E2%81%A0" U+2060 (word joiner), percent-encoded in the URL.
#     "fine pointer" and "coarse pointer" are the CSS pointer media features.
# r4 (repair wave 1, run epic-0001-slice-08d-b): PRD addendum r1 (sha256
#     44f6807d95630e145a9b17c25a598941a881505fba01afed1f75a21955c59593) makes 8d.25 required (N4, CR8D-04):
#     WEB-51 drops @optional and is tagged @happy. No step, id or quoted string changed.

@slice-8 @web
Feature: Job Postings page filter, result count and Load more
  As the Candidate
  I want to narrow any Job Postings tab by role family and title, see how many match, and load more on demand
  So that I can find the postings I care about and share the exact view as a link

  # ── Happy path: controls ────────────────────────────────────

  @happy @ac-8W.1 @ac-8R.7
  Scenario Outline: Every tab shows the family multi-select and the title search above the list
    Given the Candidate is signed in to the dashboard with their Google account
    And 3 Job Postings exist on each tab
    When the Candidate opens "/postings?tab=<tab>"
    Then the search landmark "Filter Job Postings" is shown above the list
    And it holds the title search field "Search job titles" and the "Role family" button

    Examples:
      | tab     |
      | ranked  |
      | skipped |
      | all     |

  @happy @ac-8W.1 @ac-8R.7
  Scenario: The family multi-select lists every family label in Role Preference order
    Given the Candidate is signed in to the dashboard with their Google account
    And 3 Job Postings exist
    When the Candidate opens the "Role family" panel on "/postings"
    Then the panel shows the title "Role family" and a "Close" button in its header, above a divider
    And the panel's group "Show these role families" lists these checkboxes, in this order:
      | label                   |
      | Senior frontend         |
      | Hands-on technical lead |
      | Fullstack               |
      | Product engineering     |
      | Backend                 |
      | Mobile                  |
      | DevOps and platform     |
      | People management       |
      | Other                   |

  @happy @ac-8R.7
  Scenario Outline: The posting list and detail page show the label of each new role family
    Given the Candidate is signed in to the dashboard with their Google account
    And a ranked Job Posting "<title>" with role family "<family>" exists
    When the Candidate opens "<page>"
    Then the posting shows the role family "<label>"

    Examples:
      | title                     | family          | label               | page                         |
      | Senior Backend Engineer   | backend         | Backend             | /postings?tab=ranked         |
      | iOS Engineer              | mobile          | Mobile              | /postings?tab=ranked         |
      | Site Reliability Engineer | devops_platform | DevOps and platform | /postings?tab=ranked         |
      | Senior Backend Engineer   | backend         | Backend             | the posting's detail page    |
      | iOS Engineer              | mobile          | Mobile              | the posting's detail page    |
      | Site Reliability Engineer | devops_platform | DevOps and platform | the posting's detail page    |

  @happy @ac-8W.1 @ac-8W.3
  Scenario: Selecting families narrows the list and writes them to the URL
    Given the Candidate is signed in to the dashboard with their Google account
    And ranked Job Postings "Senior Backend Engineer", "Flutter Developer" and "Senior Frontend Engineer" exist
    And the Candidate is on "/postings?tab=ranked"
    When the Candidate checks "Backend" and "Mobile" in the "Role family" panel
    Then the list shows "Senior Backend Engineer" and "Flutter Developer" only
    And the URL is "/postings?tab=ranked&families=backend,mobile"
    And the "Role family" button's accessible name is "Role family 2 selected"
    And the "Role family" panel is still open
    And the "Clear filters" button is shown

  # ── Debounced title search (8W.2) ───────────────────────────

  @happy @ac-8W.2
  Scenario: The title search requests the list 300 ms after typing stops
    Given the Candidate is signed in to the dashboard with their Google account
    And ranked Job Postings "Senior React Engineer" and "Senior Backend Engineer" exist
    And the Candidate is on "/postings?tab=ranked"
    When the Candidate types "react" in the title search, one character every 100 ms
    Then no filtered list request is sent while the Candidate is typing
    And exactly one list request with keyword "react" is sent 300 ms after the last character
    And the list shows "Senior React Engineer" only
    And the URL is "/postings?tab=ranked&keyword=react"

  @boundary @ac-8W.2
  Scenario Outline: The search waits the full 300 ms of quiet before requesting
    Given the Candidate is signed in to the dashboard with their Google account
    And the Candidate is on "/postings?tab=ranked"
    When the Candidate types "react" in the title search and waits <wait> ms
    Then <requests> list request with keyword "react" has been sent

    Examples:
      | wait | requests |
      | 299  | no       |
      | 300  | one      |

  @happy @ac-8W.2 @ac-8W.3
  Scenario: Typing a keyword adds no browser history entry per keystroke
    Given the Candidate is signed in to the dashboard with their Google account
    And the Candidate opened "/postings?tab=ranked" from Home
    When the Candidate types "react" in the title search and waits 300 ms
    And the Candidate presses the browser back button once
    Then the Candidate is on Home

  @happy @ac-8W.2
  Scenario: Enter applies the keyword at once without waiting or reloading
    Given the Candidate is signed in to the dashboard with their Google account
    And the Candidate is on "/postings?tab=ranked"
    When the Candidate types "react" in the title search and presses Enter within 100 ms
    Then one list request with keyword "react" is sent immediately
    And the page does not reload

  @happy @ac-8W.2 @ac-8W.3
  Scenario: Escape or the clear button empties the search and removes the keyword at once
    Given the Candidate is signed in to the dashboard with their Google account
    And the Candidate is on "/postings?tab=ranked&keyword=react"
    When the Candidate presses Escape in the title search
    Then the title search is empty
    And the URL is "/postings?tab=ranked"
    And focus stays in the title search

  @boundary @ac-8W.2
  Scenario: The title search accepts at most 100 characters
    Given the Candidate is signed in to the dashboard with their Google account
    And the Candidate is on "/postings?tab=all"
    When the Candidate types 101 characters "a" in the title search
    Then the field holds 100 characters "a"
    And the list request carries a keyword of 100 characters

  # ── URL state (8W.3, 8W.5, 8W.6) ────────────────────────────

  @happy @ac-8W.3
  Scenario: Opening a filtered link shows the same view
    Given the Candidate is signed in to the dashboard with their Google account
    And these ranked Job Postings exist:
      | title                    | role family     |
      | Senior iOS Engineer      | mobile          |
      | Senior Backend Engineer  | backend         |
      | Backend Developer        | backend         |
      | Senior Frontend Engineer | senior_frontend |
    When the Candidate opens "/postings?tab=ranked&families=backend,mobile&keyword=senior"
    Then the Ranked tab is selected
    And "Backend" and "Mobile" are checked in the "Role family" panel
    And the title search holds "senior"
    And the list shows "Senior iOS Engineer" and "Senior Backend Engineer" only

  @happy @ac-8W.3
  Scenario: Refreshing the page keeps the view and starts from the first page
    Given the Candidate is signed in to the dashboard with their Google account
    And 60 ranked "backend" Job Postings exist
    And the Candidate is on "/postings?tab=ranked&families=backend" and has pressed "Load more" once
    When the Candidate refreshes the page
    Then the URL is "/postings?tab=ranked&families=backend"
    And the list shows the first 25 postings only

  @happy @ac-8W.3
  Scenario: Loaded pages and the cursor never appear in the URL
    Given the Candidate is signed in to the dashboard with their Google account
    And 60 Job Postings exist
    And the Candidate is on "/postings?tab=all"
    When the Candidate presses "Load more" twice
    Then the URL is "/postings?tab=all"

  @happy @ac-8W.5 @ac-8W.12
  Scenario: Opening /postings with no parameters shows the Ranked tab with no filter
    Given the Candidate is signed in to the dashboard with their Google account
    And the Candidate earlier filtered the Ranked tab by "Backend" and "react" in another visit
    When the Candidate opens "/postings"
    Then the Ranked tab is selected
    And no role family is checked
    And the title search is empty

  @happy @ac-8W.5
  Scenario: The Posting filter is not saved on the server or in local storage
    Given the Candidate is signed in to the dashboard with their Google account
    And the Candidate is on "/postings?tab=ranked"
    When the Candidate checks "Backend" and searches "react"
    Then no request other than the Job Postings list request is sent
    And local storage and session storage hold no family or keyword value

  @validation @ac-8W.6 @ac-8d.15
  Scenario Outline: An invalid URL value is dropped and the valid remainder is shown
    Given the Candidate is signed in to the dashboard with their Google account
    And ranked Job Postings exist in the "backend" and "mobile" families
    When the Candidate opens "<url>"
    Then no error page is shown
    And the view shows <view>
    And the URL is rewritten to "<rewritten>" without adding a history entry

    Examples:
      | url                                                | view                                                | rewritten                                   |
      | /postings?tab=ranked&families=robotics             | the Ranked tab with no family filter                | /postings?tab=ranked                        |
      | /postings?tab=ranked&families=backend,frontend     | the Ranked tab filtered by "Backend" only           | /postings?tab=ranked&families=backend       |
      | /postings?tab=ranked&families=Backend              | the Ranked tab with no family filter                | /postings?tab=ranked                        |
      | /postings?tab=ranked&families=backend,             | the Ranked tab filtered by "Backend" only           | /postings?tab=ranked&families=backend       |
      | /postings?tab=ranked&keyword=a×101                 | the Ranked tab with no keyword                      | /postings?tab=ranked                        |
      | /postings?tab=ranked&families=mobile&keyword=a×101 | the Ranked tab filtered by "Mobile" with no keyword | /postings?tab=ranked&families=mobile        |
      | /postings?tab=ranked&keyword=%20%20                | the Ranked tab with no keyword                      | /postings?tab=ranked                        |
      | /postings?tab=ranked&families=mobile,backend       | the Ranked tab filtered by "Backend" and "Mobile"   | /postings?tab=ranked&families=backend,mobile |
      | /postings?tab=ranked&keyword=%E2%80%8B             | the Ranked tab with no keyword                      | /postings?tab=ranked                        |
      | /postings?tab=ranked&keyword=%C2%AD                | the Ranked tab with no keyword                      | /postings?tab=ranked                        |
      | /postings?tab=ranked&keyword=%CC%81                | the Ranked tab with no keyword                      | /postings?tab=ranked                        |
      | /postings?tab=ranked&families=mobile&keyword=%E2%81%A0%E2%80%8B | the Ranked tab filtered by "Mobile" with no keyword | /postings?tab=ranked&families=mobile |

  # ── Tab changes and restarts (8W.4) ─────────────────────────

  @happy @ac-8W.4
  Scenario: Changing the tab keeps the families and keyword
    Given the Candidate is signed in to the dashboard with their Google account
    And the Candidate is on "/postings?tab=ranked&families=backend&keyword=senior"
    When the Candidate selects the "Skipped and excluded" tab
    Then the URL is "/postings?tab=skipped&families=backend&keyword=senior"
    And "Backend" is still checked and the title search still holds "senior"
    And pressing the browser back button returns to "/postings?tab=ranked&families=backend&keyword=senior"

  @happy @ac-8W.4
  Scenario Outline: Changing the tab, the families or the keyword restarts the list from the first page
    Given the Candidate is signed in to the dashboard with their Google account
    And 80 Job Postings exist on every tab, in every family, all titled with "Engineer"
    And the Candidate is on "/postings?tab=ranked" and has pressed "Load more" once
    When the Candidate <change>
    Then the list request is sent without a cursor
    And the list shows at most 25 postings

    Examples:
      | change                                   |
      | selects the "All" tab                    |
      | checks "Backend" in the "Role family" panel |
      | searches "engineer" and waits 300 ms     |

  # ── Result count (8W.7) ─────────────────────────────────────

  @happy @ac-8W.7
  Scenario: The page shows the result count for the current tab and filter
    Given the Candidate is signed in to the dashboard with their Google account
    And 1,204 Job Postings exist, 312 of them ranked "backend" postings
    When the Candidate opens "/postings?tab=ranked&families=backend"
    Then the count line reads "Showing 25 of 312 matching postings"

  @happy @ac-8W.7
  Scenario Outline: The count line wording follows the filter and whether more pages remain
    Given the Candidate is signed in to the dashboard with their Google account
    And <total> Job Postings exist and all match "<url>"
    When the Candidate opens "<url>"
    Then the count line reads "<count>"

    Examples:
      | total | url                                  | count                                 |
      | 1     | /postings?tab=all                    | 1 posting                             |
      | 12    | /postings?tab=all                    | 12 postings                           |
      | 1204  | /postings?tab=all                    | Showing 25 of 1,204 postings          |
      | 1     | /postings?tab=all&keyword=engineer   | 1 matching posting                    |
      | 12    | /postings?tab=all&families=backend   | 12 matching postings                  |
      | 26    | /postings?tab=all&families=backend   | Showing 25 of 26 matching postings    |

  @happy @ac-8W.7 @ac-8W.8
  Scenario: The result count stays the total after Load more
    Given the Candidate is signed in to the dashboard with their Google account
    And 60 Job Postings exist
    And the Candidate is on "/postings?tab=all"
    When the Candidate presses "Load more"
    Then the count line reads "Showing 50 of 60 postings"

  # ── Load more (8W.8) ────────────────────────────────────────

  @happy @ac-8W.8
  Scenario: Load more appends the next page below the loaded rows
    Given the Candidate is signed in to the dashboard with their Google account
    And 60 Job Postings exist
    And the Candidate is on "/postings?tab=all" with 25 rows shown
    When the Candidate presses "Load more"
    Then 50 rows are shown
    And the first 25 rows are unchanged and in the same order

  @happy @ac-8W.8
  Scenario: Load more is gone on the last page
    Given the Candidate is signed in to the dashboard with their Google account
    And 60 Job Postings exist
    And the Candidate is on "/postings?tab=all"
    When the Candidate presses "Load more" twice
    Then 60 rows are shown
    And the count line reads "60 postings"
    And the "Load more" action is unavailable

  @boundary @ac-8W.8
  Scenario Outline: Load more shows only when more postings match
    Given the Candidate is signed in to the dashboard with their Google account
    And <count> Job Postings exist
    When the Candidate opens "/postings?tab=all"
    Then the "Load more" action is <state>

    Examples:
      | count | state       |
      | 24    | unavailable |
      | 25    | unavailable |
      | 26    | available   |

  @duplicate @ac-8W.8
  Scenario: Load more cannot be pressed twice while a page loads
    Given the Candidate is signed in to the dashboard with their Google account
    And 60 Job Postings exist
    And the next page takes 2 seconds to load
    And the Candidate is on "/postings?tab=all"
    When the Candidate presses "Load more" twice within 1 second
    Then the button reads "Loading…" and is marked busy while the page loads
    And exactly one next-page request is sent
    And 50 rows are shown afterwards

  @sad @ac-8W.8
  Scenario: A failed Load more keeps the loaded rows and offers a retry
    Given the Candidate is signed in to the dashboard with their Google account
    And 60 Job Postings exist
    And the Candidate is on "/postings?tab=all" with 25 rows shown
    And the next-page request fails with "internal_error"
    When the Candidate presses "Load more"
    Then the 25 loaded rows are still shown
    And the line "Couldn't load more postings. The ones above are still here." is shown above the button
    And the button reads "Try again" and keeps focus
    And when the Candidate presses "Try again" and the API is back, 50 rows are shown

  @sad @ac-8W.8 @ac-8P.9
  Scenario: A cursor rejected as bad_request keeps the loaded rows, and Try again restarts from page 1
    Given the Candidate is signed in to the dashboard with their Google account
    And 60 Job Postings exist
    And the Candidate is on "/postings?tab=all" with 25 rows shown
    And the next-page request answers 400 "bad_request"
    When the Candidate presses "Load more"
    Then the 25 loaded rows are still shown
    And the line "Couldn't load more postings. The ones above are still here." is shown
    And when the Candidate presses "Try again", the first page is requested without a cursor

  # ── Client dedupe (8W.9) ────────────────────────────────────

  @duplicate @ac-8W.9
  Scenario: A posting id repeated on a later page is shown once
    Given the Candidate is signed in to the dashboard with their Google account
    And the first page returns postings "P01" to "P25"
    And the next page returns "P25" and "P26" to "P49"
    And the Candidate is on "/postings?tab=all"
    When the Candidate presses "Load more"
    Then "P25" is shown once, in its first position
    And 49 rows are shown
    And the status region announces "24 more postings loaded. All 49 are shown."

  @duplicate @ac-8W.9
  Scenario: A later page made only of repeats adds no rows and says so
    Given the Candidate is signed in to the dashboard with their Google account
    And the first page returns postings "P01" to "P25" with a next cursor
    And the next page returns "P24" and "P25" only, with a next cursor
    And the Candidate is on "/postings?tab=all"
    When the Candidate presses "Load more"
    Then 25 rows are shown
    And the status region announces "No new postings on that page. Load more to keep going."
    And focus stays on "Load more"

  # ── Global rank on screen (8W.10) ───────────────────────────

  @happy @ac-8W.10 @ac-8K.1
  Scenario: The filtered Ranked tab shows each posting's global rank, gaps included
    Given the Candidate is signed in to the dashboard with their Google account
    And ranked Job Postings exist with ranks 1 to 10, where only ranks 1, 4 and 9 have "react" in the title
    When the Candidate opens "/postings?tab=ranked&keyword=react"
    Then the rows show ranks 1, 4 and 9 in that order
    And the hint "Ranks are positions in the full Ranked list, so they can skip numbers here." is shown under the count line

  # ── Filter empty state (8W.11) ──────────────────────────────

  @empty-state @ac-8W.11
  Scenario: A filter matching nothing shows the filter empty state with clear-filters
    Given the Candidate is signed in to the dashboard with their Google account
    And 30 ranked "senior_frontend" Job Postings exist
    When the Candidate opens "/postings?tab=ranked&families=mobile&keyword=flutter"
    Then the page shows the title "No postings match these filters" and the text "Try fewer words in the title search or more role families."
    And it offers the action "Clear filters"
    And no count line and no "Load more" action are shown

  @happy @ac-8W.11
  Scenario: Clearing filters removes families and keyword and keeps the tab
    Given the Candidate is signed in to the dashboard with their Google account
    And 30 skipped "senior_frontend" Job Postings exist
    And the Candidate is on "/postings?tab=skipped&families=mobile&keyword=flutter"
    When the Candidate selects "Clear filters"
    Then the URL is "/postings?tab=skipped"
    And no role family is checked and the title search is empty
    And focus is on the title search field
    And the list shows the first 25 skipped postings

  @empty-state @ac-8W.11 @ac-8W.12
  Scenario: With no postings at all, an active filter shows the filter empty state, not first-run
    Given the Candidate is signed in to the dashboard with their Google account
    And no Job Posting exists
    When the Candidate opens "/postings?tab=ranked&keyword=react"
    Then the page shows "No postings match these filters"
    And "No Job Postings yet" is not the shown state

  @empty-state @ac-8W.11 @ac-8W.12
  Scenario: Clearing the filter on an empty installation shows the first-run state
    Given the Candidate is signed in to the dashboard with their Google account
    And no Job Posting exists
    And the Candidate is on "/postings?tab=ranked&keyword=react"
    When the Candidate selects "Clear filters"
    Then the page shows "No Job Postings yet" with the action "Choose Job Sources"

  @empty-state @ac-8W.11
  Scenario: With only skipped postings, an active filter on Ranked shows the filter empty state, not "Nothing eligible"
    Given the Candidate is signed in to the dashboard with their Google account
    And 4 skipped Job Postings exist and none is ranked
    When the Candidate opens "/postings?tab=ranked&families=backend"
    Then the page shows "No postings match these filters"
    And "Nothing eligible right now" is not the shown state

  # ── Unfiltered empty states unchanged (8W.12) ───────────────

  @empty-state @ac-8W.12
  Scenario: With no filter and no postings, the Ranked tab shows the first-run state
    Given the Candidate is signed in to the dashboard with their Google account
    And no Job Posting exists
    When the Candidate opens "/postings"
    Then the page shows "No Job Postings yet" with the action "Choose Job Sources"

  @empty-state @ac-8W.12
  Scenario: With no filter and only skipped postings, the Ranked tab shows "Nothing eligible right now"
    Given the Candidate is signed in to the dashboard with their Google account
    And 4 skipped Job Postings exist and none is ranked
    When the Candidate opens "/postings?tab=ranked"
    Then the page shows "Nothing eligible right now"

  @empty-state @ac-8W.12
  Scenario: The first-run state needs no posting on any tab
    Given the Candidate is signed in to the dashboard with their Google account
    And 1 Job Posting exists with status "checking"
    When the Candidate opens "/postings?tab=ranked"
    Then the page shows "Nothing eligible right now"
    And "No Job Postings yet" is not the shown state

  # ── Waiting notice unchanged (8W.13) ────────────────────────

  @happy @ac-8W.13 @ac-8P.11 @ac-8d.24
  Scenario: The waiting-to-be-checked notice ignores the filter
    Given the Candidate is signed in to the dashboard with their Google account
    And 2 links were pasted and saved unevaluated during the cost pause
    And 5 ranked "senior_frontend" Job Postings exist
    When the Candidate opens "/postings?tab=ranked&families=mobile&keyword=flutter"
    # Notice text superseded by EPIC-0006 (copy-deck.r1.md postings.waitingNotice.text); was "2 saved link(s) aren't checked yet. ..."
    Then the notice "2 postings are waiting to be checked. Eve checks them when the cost pause ends, then ranks them with the rest." (postings.waitingNotice.text) is shown with the link "See them"
    And the notice is a status message (role "status"), not an alert

  # ── Accessibility and viewport (8W.14) ──────────────────────

  @happy @ac-8W.14
  Scenario Outline: The filter, count, list and Load more fit the viewport without horizontal scrolling
    Given the Candidate is signed in to the dashboard with their Google account
    And 60 Job Postings exist, one titled "Senior Staff Frontend Platform Engineer, Developer Experience and Design Systems (Remote, EMEA)"
    And the viewport is <width> px wide
    When the Candidate opens "/postings?tab=all&families=senior_frontend,technical_lead,fullstack,product_engineering,backend,mobile,devops_platform&keyword=engineer"
    Then the page has no horizontal scroll
    And the "Role family" button, the title search, the count line, the list and "Load more" are visible within the viewport width

    Examples:
      | width |
      | 360   |
      | 1280  |

  @happy @ac-8W.14
  Scenario: Every filter and paging control works by keyboard and has an accessible name
    Given the Candidate is signed in to the dashboard with their Google account
    And 60 Job Postings exist
    And the Candidate is on "/postings?tab=ranked"
    When the Candidate uses only the keyboard to select "Backend", type "engineer", press "Load more" and select "Clear filters"
    Then each action takes effect
    And the title search is named "Search job titles", its clear button "Clear title search", the button "Role family" when no family is checked, and the buttons "Load more" and "Clear filters"
    And while the panel is open it is named by its title "Role family", its close button is named "Close", and each checkbox is named by its family label

  @happy @ac-8W.14
  Scenario: A change in the result count is announced to screen readers
    Given the Candidate is signed in to the dashboard with their Google account
    And 60 Job Postings exist, 12 of them "backend"
    And the Candidate is on "/postings?tab=all"
    When the Candidate checks "Backend" in the "Role family" panel
    Then the status region announces "12 matching postings"

  @happy @ac-8W.14
  Scenario: Newly loaded rows are announced to screen readers
    Given the Candidate is signed in to the dashboard with their Google account
    And 60 Job Postings exist
    And the Candidate is on "/postings?tab=all"
    When the Candidate presses "Load more"
    Then the status region announces "25 more postings loaded. Showing 50 of 60."
    And focus is on the title link of the 26th row

  # ── Architecture (8W.15) ────────────────────────────────────

  @happy @ac-8W.15
  Scenario: FSD layer boundaries hold for the filter and list
    Given the web source after slice 8
    When the FSD boundary check runs
    Then the postings page composes the filter and the list
    And no module below the pages layer imports from "pages"

  # ── Permission ──────────────────────────────────────────────

  @permission @ac-8W.3
  Scenario: Opening a filtered link without a session asks for sign-in and returns to the same view
    Given the Candidate has no dashboard session
    When the Candidate opens "/postings?tab=ranked&families=backend&keyword=react"
    And the Candidate signs in with Google as "ada.okafor@gmail.com"
    Then the Candidate is on "/postings?tab=ranked&families=backend&keyword=react"

  # ── Role family panel (r2, D13) ─────────────────────────────

  @happy @ac-8W.14
  Scenario: The Role family panel has a title and Close, and Escape or Close return focus to its button
    Given the Candidate is signed in to the dashboard with their Google account
    And 3 Job Postings exist
    And the Candidate is on "/postings?tab=ranked"
    When the Candidate moves focus to the "Role family" button and presses Enter
    Then the panel is a dialog named "Role family" with a "Close" button in its header and a divider below it
    And focus is on the "Senior frontend" checkbox
    When the Candidate presses Space
    Then "Senior frontend" is checked, the URL is "/postings?tab=ranked&families=senior_frontend" and the panel stays open
    When the Candidate presses Escape
    Then the panel is closed and focus is on the "Role family" button
    When the Candidate opens the "Role family" panel again and selects "Close"
    Then the panel is closed, focus is on the "Role family" button, and "Senior frontend" is still checked

  # ══ Slice 8d (r3) ═══════════════════════════════════════════

  # ── Invisible-character keyword on the page (8d.15) ─────────

  @slice-8d @validation @ac-8d.15
  Scenario: A keyword of only invisible characters is no keyword
    Given the Candidate is signed in to the dashboard with their Google account
    And ranked Job Postings exist in the "backend" and "mobile" families
    When the Candidate opens "/postings?tab=ranked&keyword=%E2%80%8B"
    Then the view shows the Ranked tab unfiltered
    And the count line does not say "matching"
    And the rank hint is not shown
    And "Clear filters" is not shown
    And the list request carries no keyword
    When the Candidate types a zero-width space (U+200B) into "Search job titles" and presses Enter
    Then the URL is still "/postings?tab=ranked"
    And the list is not requested again

  # ── Role family panel: Shift+Tab from Close (8d.22) ─────────

  @slice-8d @happy @ac-8d.22 @ac-8W.14
  Scenario Outline: Shift+Tab from Close closes the Role family panel on the first press
    Given the Candidate is signed in to the dashboard with their Google account
    And 3 Job Postings exist
    And the browser window is <width> px wide
    And the Candidate is on "/postings?tab=ranked"
    When the Candidate opens the "Role family" panel with the keyboard
    And presses Shift+Tab once, moving focus to "Close"
    And presses Shift+Tab once more
    Then the panel is closed
    And focus is on the "Role family" button

    Examples:
      | width |
      | 375   |
      | 1280  |

  # ── Cancelled list request (8d.12) ──────────────────────────

  @slice-8d @sad @ac-8d.12 @ac-8d.24
  Scenario: A list request the server cancels shows the existing load error
    Given the Candidate is signed in to the dashboard with their Google account
    And every Job Postings list request returns 500 "internal_error" because the api cancelled the query
    When the Candidate opens "/postings?tab=ranked"
    Then after the automatic retries the alert "Couldn't load this page." is shown with the button "Try again"
    And the filter bar is still usable
    And the load error keeps role "alert"

  # ── Close size confirmed (8d.23, D8d-8) ─────────────────────

  @slice-8d @happy @ac-8d.23
  Scenario Outline: The panel's Close button keeps its specified size for each pointer type
    Given the Candidate is signed in to the dashboard with their Google account
    And 3 Job Postings exist
    And the browser window is <width> px wide with a <pointer> pointer
    When the Candidate opens the "Role family" panel on "/postings?tab=ranked"
    Then the "Close" button's target is <size> CSS px

    Examples:
      | width | pointer | size    |
      | 1280  | fine    | 28 × 28 |
      | 375   | coarse  | 40 × 40 |

  # ── Load error action inside its border (8d.25) ─────────────
  # r4: required since PRD addendum r1 (Candidate decision N4, CR8D-04); @optional dropped.

  @slice-8d @happy @ac-8d.25
  Scenario Outline: The load error's "Try again" sits inside the alert's border
    Given the Candidate is signed in to the dashboard with their Google account
    And the browser window is <width> px wide with a <pointer> pointer
    And the first Job Postings list request fails every time
    When the Candidate opens "/postings?tab=ranked" and the alert "Couldn't load this page." is shown
    Then the "Try again" button lies fully inside the alert's border
    And the page has no horizontal scroll

    Examples:
      | width | pointer |
      | 375   | coarse  |
      | 1280  | fine    |

# ── TL;DR ────────────────────────────────────────────────────────────
# Slice 8 coverage table (AC to scenario) and totals: see the SUMMARY at the end of
# postings-paging-and-filter.feature.
# Scenarios in this file: 51 (46 slice 8, 5 slice 8d: WEB-47 to WEB-51; WEB-16 and WEB-39 extended).
# Gaps: none for its ACs.
# ─────────────────────────────────────────────────────────────────────
