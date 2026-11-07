# Revised r9: decision O3 (prd.r3.md AC 3.1, 3.2; api-contract.r2.md): an entry with no letter or digit left after normalisation is refused; +5 rows in the disallowed-characters outline, +1 API outline
# Revised r4: save-failure routing per design-spec.r1.md J2 step 4 (server message verbatim only for 4xx; 500 and network failures show C-JC-SAVE-ERR-NET)
# Revised r3: list-entry error steps quote copy-deck.md (C-JC-ERR-CHARS, -EMPTY, -LONG, -FULL)
# Revised r2: real UI labels (Designer), architecture.md decisions (Architect)
# Revised r1 against prd.r1.md
# Source: EPIC-0004 prd.r1.md — User stories 1, 2; Acceptance criteria 1.1–1.5, 2.1–2.3, 2.7, 3.1–3.3, 3.7
# AC IDs are the numbered criteria in prd.r1.md (2.2 = section 2, second bullet).
# API refusals (AC 2.3, 2.7, 3.7) are 400 `bad_request` with a field-level error; the error code and field are
#   asserted, not a human-readable string (the PRD fixes none for the API body).
# The save action is labelled "Save changes", the label every existing Settings form uses.
# Copy quoted exactly where the PRD fixes it: "Saved." (1.1), "Enter a whole number from 1 to 100." (2.2),
#   "Already in your list." (3.3, copy-deck C-JC-ERR-DUP). The AC 3.2 list-entry errors quote copy-deck.md:
#   C-JC-ERR-CHARS, C-JC-ERR-EMPTY, C-JC-ERR-LONG, C-JC-ERR-FULL. C-JC-ERR-DUP-SERVER is UI-only fallback copy;
#   API scenarios assert the error code and field, not that string.
# Auth and CSRF copy is the existing EPIC-0001 api-contract.md text (unauthenticated, session_expired,
#   csrf_invalid).
# Decision O3 (.runs/epic-0004/DECISIONS.md, confirmed; api-contract.r2.md): an entry must keep at least one letter or
#   digit after AC 3.5 normalisation. "." "-" "_" " - " "./-" use only allowed characters but normalise to nothing, so
#   the UI refuses them with C-JC-ERR-CHARS and the API with the field-level problem "entry_disallowed_characters".
#   Entry cells in those outlines carry their own quotes, because Gherkin trims spaces in a bare cell (" - ").
# Normalisation for duplicates is AC 3.5; the matching consequences live in criteria-decision.feature.
# Re-decision of postings after a save lives in re-decision-on-save.feature.

# B1 copy (EPIC-0002 slice B1, copy-deck.r6.md "B1 interim", Copywriter 05a2881; design-spec.r6.md "B1 interim Settings",
#   Designer 498caad). In steps below, the Job criteria strings read as B1 renames them; each changed step carries a
#   "was" note. Legend "Role families" is "Families on your board" (settings.jc.b1.families.legend); legend "Seniority"
#   is "Entry-level roles on your board" (settings.jc.b1.seniority.legend); button "Save changes" is "Save job criteria"
#   (settings.jc.b1.save); toast "Saved." is "Job criteria saved." (settings.jc.b1.saved). Behaviour is unchanged.
#   B2 removes the Job criteria section (EPIC-0002 design-spec.r6.md F23); these scenarios are then superseded again.
#   Scenarios B1 contradicts in behaviour carry @superseded-by-B1 and are not renamed.

Feature: Job criteria section in Settings
  As the Candidate
  I want to set my minimum core Match and the frameworks and technologies I work with in Settings
  So that I control which eligible Job Postings Eve ranks without a backend change

  Background:
    Given the Candidate is signed in to the dashboard with their Google account

  # ── Happy path ──────────────────────────────────────────────

  # SUPERSEDED from EPIC-0002 slice B1 (design-spec.r6.md "B1 interim Settings" decision 1): Settings has no
  #   "Location and work authorization" section; the order is Job preferences, Job criteria, Contact details,
  #   Monthly cost. Replaced by EPIC-0002 gherkin/settings-b1.feature "Settings shows Job preferences, Job criteria,
  #   Contact details and Monthly cost in that order". Kept unedited as the pre-B1 record.
  @happy @ac-1.1 @superseded-by-B1
  Scenario: Settings shows the Job criteria section between Work authorization and Contact
    When the Candidate opens Settings
    Then the section "Job criteria" is shown after the section "Work authorization"
    And the section "Job criteria" is shown before the section "Contact"

  @happy @ac-1.1
  # B1 copy (05a2881): was Scenario: The Job criteria section holds three fields and one "Save changes" action
  Scenario: The Job criteria section holds three fields and one "Save job criteria" action
    When the Candidate opens the Job criteria section in Settings
    Then the section holds the fields "Minimum core Match", "Frameworks" and "Technologies"
    # B1 copy (05a2881): was And the section has exactly one "Save changes" action
    And the section has exactly one "Save job criteria" action

  @happy @ac-1.1 @ac-1.2
  Scenario: The Candidate saves new Job criteria
    Given the Candidate's Job criteria are minimum core Match 70, no frameworks and no technologies
    When the Candidate sets "Minimum core Match" to "80"
    And adds "React" and "Next.js" to "Frameworks"
    And adds "TypeScript" to "Technologies"
    And saves the Job criteria section
    # B1 copy (05a2881): was Then the toast "Saved." is shown
    Then the toast "Job criteria saved." is shown
    And after reloading Settings the section shows minimum core Match 80, frameworks "React" and "Next.js", and technology "TypeScript"

  @happy @ac-1.1
  Scenario: Saving Job criteria does not save or reset another section
    Given the stored contact name is "Ada Obi"
    And the Candidate has typed "Ada O. Obi" into the Contact name field without saving
    When the Candidate sets "Minimum core Match" to "75" and saves the Job criteria section
    # B1 copy (05a2881): was Then the toast "Saved." is shown
    Then the toast "Job criteria saved." is shown
    And the Contact name field still shows the unsaved text "Ada O. Obi"
    And the stored contact name is still "Ada Obi"

  @happy @ac-1.1
  Scenario: The save is sent with the session's CSRF token
    When the Candidate sets "Minimum core Match" to "75" and saves the Job criteria section
    Then the save request carries the session's CSRF token
    And the stored minimum core Match is 75

  @happy @ac-1.2
  Scenario: A migrated installation shows the default Job criteria
    Given the EPIC-0004 migration has run on an installation whose Candidate never edited Job criteria
    When the Candidate opens the Job criteria section in Settings
    Then "Minimum core Match" shows 70
    And "Frameworks" holds no entries
    And "Technologies" holds no entries

  @happy @ac-1.2
  Scenario: The section loads the stored values
    Given the stored Job criteria are minimum core Match 65, frameworks "Vue" and "Nuxt", and technologies "Go" and "PostgreSQL"
    When the Candidate opens the Job criteria section in Settings
    Then "Minimum core Match" shows 65
    And "Frameworks" holds "Vue" and "Nuxt"
    And "Technologies" holds "Go" and "PostgreSQL"

  @happy @ac-3.1
  Scenario: The Candidate removes an entry from a list and saves
    Given the stored frameworks are "React" and "Vue"
    When the Candidate removes "Vue" from "Frameworks" and saves the Job criteria section
    # B1 copy (05a2881): was Then the toast "Saved." is shown
    Then the toast "Job criteria saved." is shown
    And the stored frameworks are "React"

  # ── Sad path ────────────────────────────────────────────────

  @sad @ac-1.3
  Scenario: A failed save shows the API error and keeps the unsaved input
    Given the stored Job criteria are minimum core Match 70, no frameworks and no technologies
    And the server will refuse the next Job criteria save with a 4xx status other than 401 or 409
    And the refusal carries an error message that maps to no field
    When the Candidate sets "Minimum core Match" to "85"
    And adds "Svelte" to "Frameworks"
    And saves the Job criteria section
    Then the error message returned by the server is shown verbatim in the Job criteria section
    And "Minimum core Match" still shows the unsaved value 85
    And "Frameworks" still holds the unsaved entry "Svelte"

  @sad @ac-1.3
  Scenario: A save that fails with a server error shows the retry line, not the server message
    Given the stored Job criteria are minimum core Match 70, no frameworks and no technologies
    And the server will fail the next Job criteria save with status 500 and the error message "Something went wrong."
    When the Candidate sets "Minimum core Match" to "85"
    And adds "Svelte" to "Frameworks"
    And saves the Job criteria section
    Then the Job criteria section shows "Couldn't save your job criteria. Nothing changed. Try again."
    And "Something went wrong." is not shown
    And "Minimum core Match" still shows the unsaved value 85
    And "Frameworks" still holds the unsaved entry "Svelte"

  @sad @ac-1.3
  Scenario: A save that never reaches the server shows the retry line
    Given the stored Job criteria are minimum core Match 70, no frameworks and no technologies
    And the network will fail the next Job criteria save before any response arrives
    When the Candidate sets "Minimum core Match" to "85"
    And adds "Svelte" to "Frameworks"
    And saves the Job criteria section
    Then the Job criteria section shows "Couldn't save your job criteria. Nothing changed. Try again."
    And "Minimum core Match" still shows the unsaved value 85
    And "Frameworks" still holds the unsaved entry "Svelte"

  @sad @ac-1.3
  Scenario: A failed save changes no stored value and no posting status
    Given the stored Job criteria are minimum core Match 70, no frameworks and no technologies
    And the Job Posting "Frontend Tech Lead at Globex" is ranked with core Match 7 of 10
    And the server will fail the next Job criteria save and return an error message
    When the Candidate sets "Minimum core Match" to "85" and saves the Job criteria section
    Then the stored minimum core Match is still 70
    And "Frontend Tech Lead at Globex" is still ranked

  # ── Validation ──────────────────────────────────────────────

  @validation @ac-2.2
  Scenario Outline: The minimum core Match field refuses anything but a whole number from 1 to 100
    Given the stored minimum core Match is 70
    When the Candidate enters "<input>" in "Minimum core Match" and saves the Job criteria section
    Then the "Minimum core Match" field shows "Enter a whole number from 1 to 100."
    And the stored minimum core Match is still 70

    Examples:
      | input   |
      |         |
      | 70.5    |
      | 0.7     |
      | 0       |
      | -5      |
      | 101     |
      | 250     |
      | seventy |
      | 7O      |
      | 70%     |
      | +70     |
      | 70.0    |
      | 7 0     |
      | 1e2     |
      | 000     |

  @validation @ac-2.2
  Scenario: A minimum core Match of only spaces is empty after trimming and is refused
    Given the stored minimum core Match is 70
    When the Candidate enters "   " in "Minimum core Match" and saves the Job criteria section
    Then the "Minimum core Match" field shows "Enter a whole number from 1 to 100."
    And the stored minimum core Match is still 70

  @validation @ac-2.3 @ac-2.7
  Scenario Outline: The API refuses a minimum core Match that is not a JSON number with a whole value from 1 to 100
    Given the stored Job criteria are minimum core Match 70, framework "React" and no technologies
    And the Job Posting "Frontend Tech Lead at Globex" is ranked with core Match 7 of 10
    When a signed-in request with a valid CSRF token saves Job criteria with the minimum core Match <JSON value> and framework "Vue"
    Then the request is refused as "bad_request" with a field-level error on the minimum core Match field
    And the stored Job criteria are still minimum core Match 70, framework "React" and no technologies
    And "Frontend Tech Lead at Globex" is still ranked

    Examples:
      | JSON value              |
      | the string "70"         |
      | the string "seventy"    |
      | the number 70.5         |
      | the number 0            |
      | the number 101          |
      | the number -1           |
      | null                    |
      | the boolean true        |
      | the array [70]          |
      | the object {"value":70} |
      | an omitted field        |

  @happy @ac-2.7
  Scenario Outline: The API accepts a JSON number with a whole value from 1 to 100 whatever its written form
    Given the stored minimum core Match is 70
    When a signed-in request with a valid CSRF token saves Job criteria with the minimum core Match written as <JSON text>
    Then the save succeeds
    And the stored minimum core Match is <stored>

    Examples:
      | JSON text | stored |
      | 70        | 70     |
      | 70.0      | 70     |
      | 1         | 1      |
      | 100       | 100    |
      | 100.0     | 100    |

  @validation @ac-3.1 @ac-3.2
  Scenario Outline: List entries with disallowed characters are refused
    # Revised r9: cells quoted; rows "." to "./-" added (decision O3)
    When the Candidate adds <entry> to "<list>"
    Then the "<list>" field shows "Use only letters, digits, spaces and these symbols: . + # - / _"
    And <entry> is not added to "<list>"

    Examples:
      | entry            | list         |
      | "Rust!"          | Frameworks   |
      | "Vue@3"          | Frameworks   |
      | "React<script>"  | Frameworks   |
      | "Go;"            | Technologies |
      | "Python (3)"     | Technologies |
      | "Elixir*"        | Technologies |
      | "."              | Technologies |
      | "-"              | Technologies |
      | " - "            | Technologies |
      | "_"              | Technologies |
      | "./-"            | Technologies |

  @validation @ac-3.1 @ac-3.2
  Scenario Outline: The API refuses an entry with no letter or digit left after normalisation
    # Revised r9: decision O3, api-contract.r2.md fieldErrors table
    Given the stored Job criteria are minimum core Match 70, no frameworks and no technologies
    When a signed-in request with a valid CSRF token saves Job criteria with the <list> entry <entry>
    Then the request is refused as "bad_request" with the field-level problem "entry_disallowed_characters" on <list> position 1
    And the stored Job criteria are unchanged

    Examples:
      | entry  | list         |
      | "."    | technologies |
      | "-"    | frameworks   |
      | " - "  | frameworks   |
      | "_"    | technologies |
      | "./-"  | technologies |

  @validation @ac-3.2
  Scenario Outline: An empty list entry is refused
    When the Candidate adds <entry> to "<list>"
    Then the "<list>" field shows "Enter a name to add."
    And "<list>" holds no new entry

    Examples:
      | entry                        | list         |
      | an entry with no characters  | Frameworks   |
      | an entry with no characters  | Technologies |
      | an entry of three spaces     | Frameworks   |
      | an entry of one tab          | Technologies |

  @validation @ac-3.2
  Scenario Outline: The API enforces the list limits whatever the client sends
    Given the stored Job criteria are minimum core Match 70, no frameworks and no technologies
    When a signed-in request with a valid CSRF token saves Job criteria with <case>
    Then the request is refused as "bad_request" with a field-level error on the list that holds the invalid entry
    And the stored Job criteria are unchanged

    Examples:
      | case                                                              |
      | 21 entries in frameworks                                          |
      | 21 entries in technologies                                        |
      | the framework entry ""                                            |
      | the technology entry "   "                                        |
      | the technology entry "Amazon Web Services Elastic Beanstalk v23"  |
      | the framework entry "Rust!"                                       |

  @validation @ac-1.4
  Scenario: The API accepts no version precondition on a save
    Given the stored Job criteria are minimum core Match 70, no frameworks and no technologies
    When a signed-in request with a valid CSRF token saves Job criteria with minimum core Match 80 and the extra field "baseVersion" set to 1
    Then the request is refused as "bad_request" with no field-level error
    And the stored Job criteria are unchanged

  # ── Boundary ────────────────────────────────────────────────

  @boundary @ac-2.1
  Scenario Outline: The minimum core Match accepts whole numbers at and inside the range
    When the Candidate enters "<input>" in "Minimum core Match" and saves the Job criteria section
    # B1 copy (05a2881): was Then the toast "Saved." is shown
    Then the toast "Job criteria saved." is shown
    And the stored minimum core Match is <stored>

    Examples:
      | input | stored |
      | 1     | 1      |
      | 2     | 2      |
      | 70    | 70     |
      | 99    | 99     |
      | 100   | 100    |

  @boundary @ac-2.2
  Scenario Outline: The minimum core Match field trims surrounding whitespace before validating
    Given the stored minimum core Match is 70
    When the Candidate enters <quoted input> in "Minimum core Match" and saves the Job criteria section
    # B1 copy (05a2881): was Then the toast "Saved." is shown
    Then the toast "Job criteria saved." is shown
    And the stored minimum core Match is <stored>

    Examples:
      | quoted input | stored |
      | " 70 "       | 70     |
      | "85 "        | 85     |
      | "  1"        | 1      |
      | "100  "      | 100    |
      | "070"        | 70     |
    # The quotes are part of the cell so the leading and trailing spaces survive table parsing; the step
    #   strips only the outer quotes. "070" is digits only and equals 70, so AC 2.2 accepts it.

  @boundary @ac-2.1 @ac-2.2
  Scenario Outline: The minimum core Match refuses the values just outside the range
    Given the stored minimum core Match is 70
    When the Candidate enters "<input>" in "Minimum core Match" and saves the Job criteria section
    Then the "Minimum core Match" field shows "Enter a whole number from 1 to 100."
    And the stored minimum core Match is still 70

    Examples:
      | input |
      | 0     |
      | 101   |

  @boundary @ac-3.1
  Scenario Outline: Entries using every allowed character class are accepted
    When the Candidate adds "<entry>" to "<list>" and saves the Job criteria section
    # B1 copy (05a2881): was Then the toast "Saved." is shown
    Then the toast "Job criteria saved." is shown
    And the stored <list> include "<entry>"

    Examples:
      | entry          | list         |
      | C#             | Technologies |
      | C++            | Technologies |
      | Node.js        | Technologies |
      | CI/CD          | Technologies |
      | Objective-C    | Technologies |
      | Ruby_on_Rails  | Frameworks   |
      | Next.js 14     | Frameworks   |
      | C              | Technologies |

  @boundary @ac-3.1 @ac-3.2
  Scenario: An entry of exactly 40 characters is accepted
    When the Candidate adds "Amazon Web Services Elastic Beanstalk v2" to "Technologies"
    Then "Technologies" holds "Amazon Web Services Elastic Beanstalk v2"

  @boundary @ac-3.1 @ac-3.2
  Scenario: An entry of 41 characters is refused
    When the Candidate adds "Amazon Web Services Elastic Beanstalk v23" to "Technologies"
    Then the "Technologies" field shows "Use 40 characters or fewer for each entry."
    And "Technologies" holds no new entry

  @boundary @ac-3.1
  Scenario: An entry is measured after trimming
    When the Candidate adds "   Amazon Web Services Elastic Beanstalk v2   " to "Technologies" and saves the Job criteria section
    # B1 copy (05a2881): was Then the toast "Saved." is shown
    Then the toast "Job criteria saved." is shown
    And the stored technologies include "Amazon Web Services Elastic Beanstalk v2"

  @boundary @ac-3.1
  Scenario Outline: A list holds up to 20 entries
    Given "<list>" holds 19 entries
    When the Candidate adds a 20th entry "Elixir" to "<list>" and saves the Job criteria section
    # B1 copy (05a2881): was Then the toast "Saved." is shown
    Then the toast "Job criteria saved." is shown
    And the stored <list> hold 20 entries

    Examples:
      | list         |
      | Frameworks   |
      | Technologies |

  @boundary @ac-3.2
  Scenario Outline: A 21st entry is refused
    Given "<list>" holds 20 entries
    When the Candidate adds "Elixir" to "<list>"
    Then the "<list>" field shows "This list is full at 20 entries. Remove one to add another."
    And "<list>" still holds 20 entries

    Examples:
      | list         |
      | Frameworks   |
      | Technologies |

  @boundary @ac-3.1
  Scenario: Each list has its own 20-entry limit
    Given "Frameworks" holds 20 entries
    And "Technologies" holds 19 entries
    When the Candidate adds "Elixir" to "Technologies" and saves the Job criteria section
    # B1 copy (05a2881): was Then the toast "Saved." is shown
    Then the toast "Job criteria saved." is shown
    And the stored frameworks hold 20 entries and the stored technologies hold 20 entries

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-3.3 @ac-3.5
  Scenario Outline: An entry equal to an existing entry in either list after normalisation is refused
    Given "<existing list>" holds "<existing>"
    When the Candidate adds "<new>" to "<new list>"
    Then the "<new list>" field shows "Already in your list."
    And "<new>" is not added to "<new list>"

    Examples:
      | existing list | existing             | new list     | new                   |
      | Frameworks    | React                | Technologies | React.js              |
      | Frameworks    | React                | Frameworks   | react                 |
      | Frameworks    | React                | Frameworks   | ReactJS               |
      | Frameworks    | Vue                  | Frameworks   | VueJS                 |
      | Frameworks    | Next.js              | Frameworks   | NextJS                |
      | Frameworks    | Next.js              | Technologies | Next                  |
      | Frameworks    | Nuxt                 | Frameworks   | Nuxt.js               |
      | Technologies  | Node.js              | Frameworks   | Node                  |
      | Frameworks    | Express              | Frameworks   | Express.js            |
      | Technologies  | TypeScript           | Frameworks   | TS                    |
      | Technologies  | JavaScript           | Technologies | ECMAScript            |
      | Technologies  | Go                   | Technologies | Golang                |
      | Technologies  | Postgres             | Technologies | PostgreSQL            |
      | Technologies  | Kubernetes           | Technologies | K8s                   |
      | Frameworks    | Tailwind CSS         | Frameworks   | TailwindCSS           |
      | Frameworks    | React Native         | Technologies | RN                    |
      | Technologies  | GraphQL              | Technologies | GQL                   |
      | Technologies  | AWS                  | Technologies | Amazon Web Services   |
      | Technologies  | GCP                  | Technologies | Google Cloud Platform |
      | Technologies  | Ruby on Rails        | Frameworks   | Ruby-on-Rails         |
      | Technologies  | TypeScript           | Technologies | TYPESCRIPT            |

  @happy @ac-3.3 @ac-3.5
  Scenario Outline: Names that only look alike are not duplicates
    Given "<existing list>" holds "<existing>"
    When the Candidate adds "<new>" to "<new list>" and saves the Job criteria section
    # B1 copy (05a2881): was Then the toast "Saved." is shown
    Then the toast "Job criteria saved." is shown
    And the stored <new list> include "<new>"

    Examples:
      | existing list | existing   | new list     | new          |
      | Frameworks    | Angular    | Frameworks   | AngularJS    |
      | Technologies  | Java       | Technologies | JavaScript   |
      | Frameworks    | React      | Frameworks   | React Native |
      | Technologies  | C          | Technologies | C#           |
      | Technologies  | C          | Technologies | C++          |
      | Technologies  | C#         | Technologies | C++          |

  @duplicate @ac-3.7 @ac-3.5
  Scenario Outline: The API refuses lists holding two entries with equal normalised forms
    Given the stored Job criteria are minimum core Match 70, framework "Vue" and no technologies
    And the Job Posting "Backend Engineer at Umbrella" is ranked with core Match 8 of 10 and verified technology "Vue"
    When a signed-in request with a valid CSRF token saves Job criteria with frameworks <frameworks> and technologies <technologies>
    Then the request is refused as "bad_request" with a field-level error identifying <list> position <position>
    And the stored Job criteria are still minimum core Match 70, framework "Vue" and no technologies
    And "Backend Engineer at Umbrella" is still ranked and was not re-decided

    Examples:
      | frameworks                    | technologies               | list         | position |
      | ["React", "react"]            | []                         | frameworks   | 2        |
      | ["React", "ReactJS"]          | []                         | frameworks   | 2        |
      | ["React"]                     | ["React.js"]               | technologies | 1        |
      | []                            | ["Go", "TypeScript", "Golang"] | technologies | 3        |
      | ["Next.js", "Vue", "NextJS"]  | []                             | frameworks   | 3        |
      | ["Ruby on Rails"]             | ["TS", "Ruby-on-Rails"]        | technologies | 2        |
      | ["Tailwind CSS"]              | ["  tailwindcss  "]            | technologies | 1        |
    # Position is 1-based. "The later duplicate" across lists is the entry in technologies, because frameworks
    #   precede technologies in the request (AC 3.7).

  @duplicate @ac-3.7
  Scenario: The API never removes a duplicate silently
    Given the stored Job criteria are minimum core Match 70, no frameworks and no technologies
    When a signed-in request with a valid CSRF token saves Job criteria with frameworks "React" and "react"
    Then the request is refused as "bad_request"
    And the stored frameworks are still empty

  @happy @ac-3.7 @ac-3.5
  Scenario: The API accepts entries that only look alike
    Given the stored Job criteria are minimum core Match 70, no frameworks and no technologies
    When a signed-in request with a valid CSRF token saves Job criteria with frameworks "Angular", "AngularJS" and "React Native" and technologies "React", "Java", "JavaScript", "C", "C#" and "C++"
    Then the save succeeds
    And the stored frameworks are "Angular", "AngularJS" and "React Native"
    And the stored technologies are "React", "Java", "JavaScript", "C", "C#" and "C++"

  @duplicate @ac-1.1
  Scenario: Saving the same Job criteria twice gives the same result
    Given the stored Job criteria are minimum core Match 75, framework "React" and no technologies
    And the Job Posting "Frontend Tech Lead at Globex" is ranked
    When the Candidate saves the Job criteria section without changing any field
    And saves the Job criteria section again
    # B1 copy (05a2881): was Then the toast "Saved." is shown after each save
    Then the toast "Job criteria saved." is shown after each save
    And the stored Job criteria are still minimum core Match 75, framework "React" and no technologies
    And "Frontend Tech Lead at Globex" is still ranked

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-3.1 @ac-3.6
  Scenario: Both lists can be saved empty
    Given the stored frameworks are "React" and the stored technologies are "TypeScript"
    When the Candidate removes every entry from "Frameworks" and "Technologies" and saves the Job criteria section
    # B1 copy (05a2881): was Then the toast "Saved." is shown
    Then the toast "Job criteria saved." is shown
    And the stored frameworks and technologies are both empty

  # ── Permission ──────────────────────────────────────────────

  @permission @ac-1.1
  Scenario: A visitor who is not signed in cannot open the Job criteria section
    Given the browser has no dashboard session
    When the visitor opens the Job criteria section in Settings
    Then the sign-in page is shown
    And no Job criteria values are returned

  @permission @ac-1.1
  Scenario: Reading Job criteria without a session is refused
    Given the browser has no dashboard session
    When the visitor requests the stored Job criteria
    Then the request is refused with "Sign in to continue."
    And no Job criteria values are returned

  @permission @ac-1.1
  Scenario: Saving Job criteria without a session is refused
    Given the stored minimum core Match is 70
    And the browser has no dashboard session
    When the visitor sends a Job criteria save with minimum core Match 50
    Then the request is refused with "Sign in to continue."
    And the stored minimum core Match is still 70

  @permission @ac-1.1
  Scenario Outline: Saving Job criteria without a valid CSRF token is refused
    Given the stored minimum core Match is 70
    When a signed-in request with <token> saves Job criteria with minimum core Match 50
    Then the request is refused with "The request is missing a valid CSRF token."
    And the stored minimum core Match is still 70
    And no posting status changes

    Examples:
      | token                                  |
      | no CSRF token                          |
      | a CSRF token from a different session  |
      | an altered CSRF token                  |

  @permission @ac-1.1
  Scenario: A save after the session ended is refused and the Candidate is asked to sign in again
    Given the stored minimum core Match is 70
    And the Candidate's session has passed its 14-day idle expiry while the Job criteria section is open
    When the Candidate sets "Minimum core Match" to "60" and saves the Job criteria section
    Then the sign-in page shows "Your session ended. Sign in with Google again to continue where you left off."
    And the stored minimum core Match is still 70

  # ── Accessibility ───────────────────────────────────────────

  @happy @ac-1.5
  Scenario: Every Job criteria field is labelled and keyboard operable
    When the Candidate moves through the Job criteria section with the keyboard only
    # B1 copy (05a2881): was Then "Minimum core Match", "Frameworks", "Technologies" and "Save changes" each receive focus in that order
    Then "Minimum core Match", "Frameworks", "Technologies" and "Save job criteria" each receive focus in that order
    And each field has an accessible name equal to its visible label
    And the Candidate can add an entry to each list and save using only the keyboard

  @happy @ac-1.5
  Scenario: A list entry can be removed with the keyboard
    Given "Frameworks" holds "React" and "Vue"
    When the Candidate focuses the remove action for "Vue" and activates it with the keyboard
    Then "Frameworks" holds "React"
    And focus moves to an element inside the "Frameworks" field

  @validation @ac-1.5
  Scenario: A validation error is linked to its field
    When the Candidate enters "101" in "Minimum core Match" and saves the Job criteria section
    Then the error "Enter a whole number from 1 to 100." is programmatically linked to the "Minimum core Match" field
    And the "Minimum core Match" field is marked invalid

  @validation @ac-1.5 @manual
  Scenario: A validation error is announced by a screen reader
    Given a screen reader is running
    When the Candidate adds "Rust!" to "Frameworks"
    Then the screen reader announces "Use only letters, digits, spaces and these symbols: . + # - / _" for the "Frameworks" field

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @ac-1.4
  Scenario: With two open tabs, the last successful save wins without a version check
    Given the stored minimum core Match is 70
    And the Candidate opened the Job criteria section in tab A and in tab B while it showed 70
    When the Candidate saves minimum core Match 80 in tab A
    And then saves minimum core Match 60 in tab B
    # B1 copy (05a2881): was Then both saves show the toast "Saved."
    Then both saves show the toast "Job criteria saved."
    And neither save is refused as a conflict
    And the stored minimum core Match is 60

  @concurrent @ac-1.4 @manual
  Scenario: Two saves sent at the same moment leave one complete set of Job criteria
    Given the stored Job criteria are minimum core Match 70, no frameworks and no technologies
    When save X with minimum core Match 80 and framework "React" and save Y with minimum core Match 60 and framework "Vue" reach the server at the same moment
    Then the stored Job criteria equal exactly the values of the save that completed last
    And every ranked and skipped posting's status matches those stored Job criteria

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   49  (47 automated, 2 @manual) — 17 are Scenario Outlines
# Path coverage:     happy, sad, validation, boundary, permission,
#                    duplicate, empty-state, concurrent
# Gaps:              None.
# Revised r9:        +5 O3 rows in the disallowed-characters outline; +1 API outline for O3.
# ─────────────────────────────────────────────────────────────────────
