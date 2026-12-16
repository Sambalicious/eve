# B1 map (2026-10-28): four @slice-B1 scenarios added: Settings save states (B-PREF-3) and removal of the
#   old eligibility settings write (architecture.r4.md row B, "API fields").
# Revision r6 (2026-10-23): prd.r6.md D20. From slice B2 the record also holds minimum core Match, Frameworks
#   and Technologies, saved with the rest (one version, baseVersion, 409 preferences_stale); the save limit is
#   10 a minute per session from B1. Those scenarios are in job-criteria-in-preferences.feature; scenarios
#   changed here are tagged @r6.
# Revision r4 (2026-10-21)
# Revision r3 (2026-10-21)
# Revision r2 (2026-10-21)
# Source: EPIC-0002 prd.r4.md — User story 7; Acceptance criteria 4.1–4.23 (with 5.1, 5.10, 5.14 and 5.22 where a
#   preference change reaches Eligibility, 6.1 for isolation and 7.3 for the console)
# AC IDs are <section>.<position> in prd.r4.md's acceptance criteria (4.10 = tenth bullet of section 4).
#   r2 retagged every scenario to prd.r2 positions, r3 to prd.r3; section 4 content is unchanged from r1.
# Personas:
#   Operator  Ada Okafor    sub "google-sub-ada-0001"     email "ada.okafor@gmail.com"
#   Candidate Kofi Mensah   sub "google-sub-kofi-0101"    email "kofi.mensah@gmail.com"
#   Candidate Wanjiru Kamau sub "google-sub-wanjiru-0201" email "wanjiru.kamau@gmail.com"
# r1: prd.r1.md AC 4 (E3, P1-pref..P5-pref, E4), architecture.r1.md "Preferences versioning" and P3 cap rule
#   (one time-zone change per 24 hours, 409 timezone_change_rate_limited; stale save 409 preferences_stale),
#   design-spec.r1.md F4 and copy C-PREF-*, C-VAL-PREF-*.
# "Refused with a message naming the <field>" means the inline error for that field in design-spec.r1.md
#   (C-PREF-1..15 error column; r4: the saved keyword skip rule (D15) and excluded families are specified in
#   job-postings-per-candidate.feature, prd.r4.md AC 4.12 to 4.16), plus the form's error summary "Fix {n} field(s) before saving:". Scenarios
#   quote exact copy where r1 added or changed it.
# Settings and onboarding step 3 edit the same record with the same rules.
# Pay currencies are exactly those in the exchange-rate table (apps/api/src/discovery/fx-rates.ts, ECB rates
#   dated 2026-10-16): USD, EUR, GBP, CAD, AUD, CHF, SEK, NOK, DKK, PLN, CZK, INR, SGD, NZD, ZAR, JPY, BRL, MXN,
#   ILS, TRY. NGN, KES, GHS, EGP, AED and SAR have no rate and cannot be chosen.
# Every save sends baseVersion; each evaluation run reads one preferences version; every Eligibility result,
#   ranking and Application records the version it used.
# Re-check of queued postings (AC 4.23) is a Submission concern; those scenarios carry @slice-E
#   (submission per Candidate, converted from the built EPIC-0001 slice 5). Re-evaluation uses already-extracted posting facts and adds no extraction call.
# Times are UTC unless a time zone is named.

Feature: Job Preferences
  As a Candidate
  I want to set and edit my Job Preferences
  So that Eve applies only to jobs I can and want to take

  Background:
    Given the multi-Candidate migration has run
    And Kofi is an active Candidate bound to Google sub "google-sub-kofi-0101" who has completed onboarding steps 1 and 2
    And Kofi is signed in to the dashboard

  # ── Happy path ──────────────────────────────────────────────

  @happy @ac-4.1 @r6 @ac-R6-1 @slice-B2
  Scenario: Each Candidate has exactly one Job Preferences record
    When Kofi saves Job Preferences in onboarding step 3
    Then Kofi has exactly one Job Preferences record
    And that record holds his minimum core Match, Frameworks and Technologies

  @happy @ac-4.1
  Scenario: Kofi views and edits his Job Preferences in Settings
    Given Kofi has completed onboarding with daily cap 3
    When Kofi opens Job Preferences in Settings and sets the daily cap to 4
    Then Kofi's Job Preferences show daily cap 4

  @happy @ac-4.3
  Scenario Outline: Time zone and latest work hour default from the home country
    When Kofi chooses home country "<country>" in onboarding step 3
    Then the time zone defaults to "<time zone>"
    And the latest work hour defaults to "<hour>"

    Examples:
      | country      | time zone           | hour  |
      | Nigeria      | Africa/Lagos        | 23:00 |
      | Kenya        | Africa/Nairobi      | 23:00 |
      | Ghana        | Africa/Accra        | 23:00 |
      | South Africa | Africa/Johannesburg | 23:00 |
      | Egypt        | Africa/Cairo        | 23:00 |

  @happy @ac-4.2
  Scenario Outline: The supported country list holds the required countries
    When Kofi opens the home country choice
    Then "<country>" is offered

    Examples:
      | country      |
      | Nigeria      |
      | Ghana        |
      | Kenya        |
      | South Africa |
      | Egypt        |

  @happy @ac-4.2
  Scenario: Every country in the current relocation place list is supported
    When Kofi opens the home country choice
    Then every country in the EPIC-0001 relocation place list is offered
    And each offered country has names and major cities the location rules can match

  @happy @ac-4.4
  Scenario: The home country is always in the work authorization list
    When Kofi chooses home country "Kenya" and adds work authorization "South Africa"
    Then Kofi's work authorization list is "Kenya, South Africa"

  @happy @ac-4.7
  Scenario: Sponsorship need defaults to yes
    When Kofi opens onboarding step 3 for the first time
    Then sponsorship need is "yes"

  @happy @ac-4.17 @ac-4.18
  Scenario: Seniority levels and employment types default to all values
    When Kofi opens onboarding step 3 for the first time
    Then seniority levels "junior, mid, senior, staff, principal" are all selected
    And employment types "direct, employer of record, contract" are all selected

  @happy @ac-4.19
  Scenario: The daily cap defaults to 5
    When Kofi opens onboarding step 3 for the first time
    Then the daily cap is 5

  @happy @ac-4.10
  Scenario: Pay floor and preferred pay are stored separately
    When Kofi saves pay floor "EUR 4,000.00 per month gross" and preferred pay "EUR 5,500.00 per month net"
    Then Kofi's pay floor is "EUR 4,000.00 per month gross"
    And Kofi's preferred pay is "EUR 5,500.00 per month net"
    And no gross-salary field holds the value 5,500.00

  @happy @ac-4.11
  Scenario: Kofi ranks role families into tiers and excludes one
    When Kofi sets backend to tier 1, fullstack to tier 2, frontend and mobile to tier 3, people management to excluded, and the rest to tier 3
    Then Kofi's Role Preference holds those tiers
    And people management is excluded

  @happy @ac-4.11 @ac-5.14
  Scenario: A ranking edit changes the order of the next evaluation
    Given Kofi has backend in tier 1 and frontend in tier 3
    And two eligible strong-Match postings: "Backend Engineer" at "Paystack" and "Frontend Engineer" at "Flutterwave"
    When Kofi moves frontend to tier 1 and backend to tier 3
    And the next evaluation runs for Kofi
    Then "Frontend Engineer" at "Flutterwave" ranks above "Backend Engineer" at "Paystack"

  @happy @ac-4.20
  Scenario: Kofi saves up to 3 document emphasis themes
    When Kofi saves the themes "designing reliable payment APIs", "scaling Postgres", "mentoring developers"
    Then Kofi's document emphasis themes are those 3 phrases

  @happy @ac-4.20
  Scenario: Document emphasis themes never bypass the claim check
    Given Kofi's theme is "leading Kubernetes migrations"
    And Kofi's approved Career Profile has no fact about Kubernetes
    When a Tailored Document is generated for Kofi
    Then the document makes no Kubernetes claim
    And the claim check passes against Kofi's Career Profile

  @happy @ac-4.21
  Scenario: A preference change is stored with a timestamp and the previous values are kept
    Given Kofi's pay floor is "EUR 4,000.00 per month gross"
    When Kofi sets his pay floor to "EUR 4,500.00 per month gross" at "2026-10-23T09:00:00Z"
    Then Kofi's pay floor is "EUR 4,500.00 per month gross"
    And a preference change is stored at "2026-10-23T09:00:00Z"
    And the previous value "EUR 4,000.00 per month gross" is kept for audit

  @happy @ac-4.23
  Scenario: A change applies to the next evaluation
    Given Kofi excludes no industries
    And a posting from "Betway" was evaluated eligible for Kofi on "2026-10-22"
    When Kofi excludes "betting" on "2026-10-22T15:00:00Z"
    And the next evaluation runs at "2026-10-23T07:00:00Z"
    Then a new "Betway" posting is violated on the industry rule for Kofi

  @happy @ac-4.23 @slice-E
  Scenario: A queued posting is re-checked against new preferences before its next submission attempt
    Given a posting "Senior Backend Engineer" at "Acme Payments" with pay range "EUR 3,800–4,200 per month" is queued for Kofi
    And Kofi's pay floor is "EUR 4,000.00 per month gross"
    When Kofi sets his pay floor to "EUR 4,500.00 per month gross"
    And the next submission attempt for that posting starts
    Then the posting is re-checked and violated on the pay rule
    And the posting is not submitted

  @happy @ac-4.23 @slice-E
  Scenario: A queued posting that still passes the new preferences proceeds to submission
    Given a posting "Senior Backend Engineer" at "Acme Payments" with pay range "EUR 5,000–6,000 per month" is queued for Kofi
    When Kofi sets his pay floor to "EUR 4,500.00 per month gross"
    And the next submission attempt for that posting starts
    Then the posting is re-checked and met on the pay rule
    And the submission attempt proceeds

  @happy @ac-4.23 @slice-E
  Scenario: Submitted Applications keep the verdicts they were evaluated with
    Given Kofi's Application to "Betway" was submitted on "2026-10-21" with industry rule "met"
    When Kofi excludes "betting"
    Then the Application to "Betway" still shows industry rule "met"
    And the Application record shows the preference values it was evaluated with

  @happy @ac-4.23 @slice-E
  Scenario: Re-checking a queued posting uses its shared posting facts without a new extraction
    Given a posting from "Betway" is queued for Kofi with extracted posting facts
    When Kofi excludes "betting"
    And the next submission attempt for that posting starts
    Then no new posting fact extraction call is made for that posting

  @happy @ac-4.11 @r4
  Scenario: The role family catalog is the nine slice 8 families
    When Kofi opens the role family tiers in Job Preferences
    Then exactly these families are offered: senior_frontend, tech_lead, fullstack, product_engineering, backend, mobile, devops_platform, people_management, other
    And each offers the values tier 1, tier 2, tier 3 and excluded

  @happy @ac-4.12 @slice-B @r4
  Scenario: Kofi saves a title keyword in Job Preferences
    When Kofi saves the title keyword "react" in Settings
    Then Kofi's Job Preferences hold the title keyword "react" in a new preferences version
    And the keyword field is labelled by copy slot prefs.keyword.label

  @happy @ac-4.23 @r6 @ac-R6-10 @slice-B1
  Scenario: A save re-decides stored postings for keyword and families but not for Eligibility fields
    Given "Senior Vue Engineer" is ranked for Kofi with industry "met"
    And "Betway React Engineer" is ranked for Kofi with industry "met"
    When Kofi saves the title keyword "react" and adds "betting" to his excluded industries in one save
    Then "Senior Vue Engineer" is skipped for Kofi as "keyword_mismatch" in the same save
    And "Betway React Engineer" passes the keyword because its title contains "React"
    And "Betway React Engineer" is still ranked with industry "met" until its next evaluation or queued re-check

  # ── Sad path ────────────────────────────────────────────────

  @sad @ac-4.4
  Scenario: The home country cannot be removed from work authorization
    Given Kofi's home country is "Kenya" and his work authorization is "Kenya, South Africa"
    When Kofi attempts to remove "Kenya" from work authorization
    Then the change is refused with a message naming work authorization
    And Kofi's work authorization is still "Kenya, South Africa"

  @happy @ac-4.4 @ac-4.5 @r1
  Scenario: Changing the home country adds the new one, keeps the old one and leaves time settings alone
    Given Kofi's home country is "Kenya", his work authorization is "Kenya", his time zone is "Africa/Nairobi" and his latest work hour is "23:00"
    When Kofi changes his home country to "Ghana"
    Then Kofi's work authorization is "Ghana, Kenya" with "Ghana" locked and "Kenya" removable
    And Kofi's time zone is still "Africa/Nairobi" and his latest work hour is still "23:00"
    And the form shows "Ghana is now included in your work authorization. Kenya is still there; remove it if it no longer applies. Check your time zone and latest work hour."

  @happy @ac-4.4 @ac-4.5 @r1
  Scenario: After a home country change the old home country can be removed
    Given Kofi changed his home country from "Kenya" to "Ghana" and his work authorization is "Ghana, Kenya"
    When Kofi removes "Kenya" from work authorization
    Then Kofi's work authorization is "Ghana"

  @sad @ac-4.8
  Scenario: The home country cannot be excluded for relocation
    Given Kofi's home country is "Kenya"
    When Kofi attempts to add "Kenya" to excluded relocation countries
    Then the change is refused with a message naming excluded relocation countries

  @happy @d22
  Scenario: Countries to search are saved without changing any eligibility rule
    Given Kofi's Job Preferences have no countries to search
    When Kofi saves "Saudi Arabia, United Arab Emirates, Qatar" as the countries to search
    Then Kofi's countries to search are "Saudi Arabia, United Arab Emirates, Qatar"
    And the hiring search links name those countries and their main cities
    And Kofi's Eligibility verdicts for stored postings are unchanged

  @sad @d22
  Scenario: A country outside the catalog cannot be searched
    Given Kofi is editing his Job Preferences
    When Kofi adds an unsupported country code to the countries to search
    Then the change is refused with a message naming countries to search

  @happy @ac-4.8 @r1
  Scenario: Changing the home country to an excluded relocation country removes it from the excluded list
    Given Kofi's home country is "Kenya" and his excluded relocation countries are "South Africa, Egypt"
    When Kofi changes his home country to "South Africa"
    Then Kofi's home country is "South Africa"
    And Kofi's excluded relocation countries are "Egypt"
    And the form says that "South Africa" was removed from the countries he won't relocate to

  @sad @ac-4.21
  Scenario: A refused change leaves every other field unchanged
    Given Kofi's Job Preferences hold daily cap 3 and pay floor "EUR 4,000.00 per month gross"
    When Kofi saves daily cap 4 and pay floor "EUR 0.00 per month gross" together
    Then the change is refused with a message naming the pay floor
    And Kofi's daily cap is still 3
    And no preference change is stored

  @sad @ac-4.6
  Scenario: Remote-only preference makes relocation postings violated at the next evaluation
    Given Kofi's work arrangement is "remote only"
    When a relocation posting to "Germany" is evaluated for Kofi
    Then the relocation rule is violated for Kofi

  # ── Validation ──────────────────────────────────────────────

  @validation @ac-4.10 @ac-4.21
  Scenario Outline: Pay floor amount validation
    When Kofi saves pay floor amount "<amount>" in "EUR" per "month" gross
    Then the change is "<result>"

    Examples:
      | amount   | result                                    |
      | 4000     | accepted                                  |
      | 4000.5   | accepted                                  |
      | 4000.55  | accepted                                  |
      | 0.01     | accepted                                  |
      | 4000.555 | refused with a message naming the pay floor |
      | 0        | refused with a message naming the pay floor |
      | 0.00     | refused with a message naming the pay floor |
      | -100     | refused with a message naming the pay floor |
      |          | refused with a message naming the pay floor |
      | four     | refused with a message naming the pay floor |

  @validation @ac-4.10 @r1
  Scenario Outline: Pay floor currency is limited to currencies with an exchange rate
    When Kofi saves pay floor "4000.00" in "<currency>" per "<period>"
    Then the change is "<result>"

    Examples:
      | currency | period | result                                                   |
      | EUR      | month  | accepted                                                 |
      | USD      | year   | accepted                                                 |
      | ZAR      | month  | accepted                                                 |
      | TRY      | year   | accepted                                                 |
      | NGN      | month  | refused with the currency field showing "Choose a currency." |
      | KES      | month  | refused with the currency field showing "Choose a currency." |
      | GHS      | month  | refused with the currency field showing "Choose a currency." |
      | EGP      | month  | refused with the currency field showing "Choose a currency." |
      | AED      | month  | refused with the currency field showing "Choose a currency." |
      | XYZ      | month  | refused with the currency field showing "Choose a currency." |
      |          | month  | refused with the currency field showing "Choose a currency." |
      | EUR      | week   | refused with a message naming the period                 |
      | EUR      | hour   | refused with a message naming the period                 |

  @happy @ac-4.10 @r1
  Scenario: The currency choice lists exactly the currencies in the exchange-rate table
    Given the exchange-rate table holds USD, EUR, GBP, CAD, AUD, CHF, SEK, NOK, DKK, PLN, CZK, INR, SGD, NZD, ZAR, JPY, BRL, MXN, ILS and TRY
    When Kofi opens the pay floor currency choice
    Then the choice lists those 20 currencies with USD first, EUR second and the rest alphabetically by code
    And each option shows its code and name, such as "EUR, Euro"
    And "NGN", "KES", "GHS", "EGP", "AED" and "SAR" are not offered
    And the help line reads "Only currencies Eve has an exchange rate for can be chosen. Jobs paying in other currencies are still found and marked Unverified for pay."

  @happy @ac-4.10 @r1
  Scenario: A currency added to the exchange-rate table becomes choosable
    Given the exchange-rate table gains a dated rate for "KES"
    When Kofi opens the pay floor currency choice
    Then "KES" is offered

  @validation @ac-4.10 @r1
  Scenario Outline: Preferred pay validation
    When Kofi saves preferred pay "<amount>" in "<currency>" per "<period>" net
    Then the change is "<result>"

    Examples:
      | amount   | currency | period | result                                        |
      | 5500.00  | EUR      | month  | accepted                                      |
      | 0        | EUR      | month  | refused with a message naming preferred pay   |
      | 5500.555 | EUR      | month  | refused with a message naming preferred pay   |
      | 5500.00  | XYZ      | month  | refused with a message naming preferred pay   |
      | 5500.00  | NGN      | month  | refused with a message naming preferred pay   |

  @validation @ac-4.19
  Scenario Outline: Daily cap must be a whole number from 1 to 5
    When Kofi saves daily cap "<value>"
    Then the change is "<result>"

    Examples:
      | value | result                                     |
      | 1     | accepted                                   |
      | 3     | accepted                                   |
      | 5     | accepted                                   |
      | 0     | refused with a message naming the daily cap |
      | 6     | refused with a message naming the daily cap |
      | -1    | refused with a message naming the daily cap |
      | 2.5   | refused with a message naming the daily cap |
      |       | refused with a message naming the daily cap |

  @validation @ac-4.3 @r1
  Scenario Outline: Latest work hour must be a time from 01:00 to 23:59 in whole minutes
    When Kofi saves latest work hour "<value>"
    Then the change is "<result>"

    Examples:
      | value    | result                                                                  |
      | 01:00    | accepted                                                                |
      | 18:30    | accepted                                                                |
      | 23:59    | accepted                                                                |
      | 00:00    | refused with the field showing "Choose a time from 01:00 to 23:59."     |
      | 00:59    | refused with the field showing "Choose a time from 01:00 to 23:59."     |
      | 24:00    | refused with the field showing "Choose a time from 01:00 to 23:59."     |
      | 23:60    | refused with the field showing "Choose a time from 01:00 to 23:59."     |
      | 18:30:30 | refused with the field showing "Choose a time from 01:00 to 23:59."     |
      | 7pm      | refused with the field showing "Choose a time from 01:00 to 23:59."     |
      | 9:5      | refused with the field showing "Choose a time from 01:00 to 23:59."     |
      |          | refused with the field showing "Choose a time from 01:00 to 23:59."     |

  @validation @ac-4.3 @r1
  Scenario: A request with latest work hour 00:00 is refused by the server too
    Given Kofi's latest work hour is "23:00"
    When a request saves Kofi's latest work hour as "00:00"
    Then the request is refused with a message naming the latest work hour
    And Kofi's latest work hour is still "23:00"
    And no preferences version is created

  @validation @ac-4.3
  Scenario Outline: Time zone must be an IANA time zone
    When Kofi saves time zone "<value>"
    Then the change is "<result>"

    Examples:
      | value               | result                                     |
      | Africa/Nairobi      | accepted                                   |
      | Europe/Berlin       | accepted                                   |
      | America/Toronto     | accepted                                   |
      | UTC                 | accepted                                   |
      | WAT                 | refused with a message naming the time zone |
      | GMT+1               | refused with a message naming the time zone |
      | Africa/Wakanda      | refused with a message naming the time zone |
      | africa/nairobi      | refused with a message naming the time zone |
      |                     | refused with a message naming the time zone |

  @validation @ac-4.2 @ac-4.4 @ac-4.8
  Scenario Outline: Country fields accept only supported countries
    When Kofi saves "<field>" with "<country>"
    Then the change is refused with a message naming "<field>"

    Examples:
      | field                          | country   |
      | home country                   | Atlantis  |
      | home country                   |           |
      | work authorization             | Narnia    |
      | excluded relocation countries  | Atlantis  |

  @validation @ac-4.6
  Scenario Outline: Work arrangement requires at least one option
    When Kofi saves work arrangement "<value>"
    Then the change is "<result>"

    Examples:
      | value           | result                                            |
      | remote only     | accepted                                          |
      | relocation only | accepted                                          |
      | both            | accepted                                          |
      | none            | refused with a message naming the work arrangement |

  @validation @ac-4.7
  Scenario Outline: Sponsorship need accepts only yes or no
    When Kofi saves sponsorship need "<value>"
    Then the change is "<result>"

    Examples:
      | value | result                                            |
      | yes   | accepted                                          |
      | no    | accepted                                          |
      | maybe | refused with a message naming the sponsorship need |

  @validation @ac-4.9
  Scenario Outline: Excluded industries come only from the fixed catalog
    When Kofi saves excluded industries "<value>"
    Then the change is "<result>"

    Examples:
      | value                                     | result                                               |
      | crypto and web3                           | accepted                                             |
      | weapons and defense; tobacco and vaping   | accepted                                             |
      | adult content; gambling; betting          | accepted                                             |
      | video games and gaming platforms          | accepted                                             |
      | fast food                                 | refused with a message naming the excluded industries |
      | Crypto                                    | refused with a message naming the excluded industries |

  @validation @ac-4.9
  Scenario: Every excluded industry catalog entry has a backend keyword floor
    Given the fixed excluded-industry catalog of 7 entries
    When each entry's keyword floor is checked
    Then every entry has at least one keyword in backend code

  @validation @ac-4.11 @r4
  Scenario Outline: Role families come only from the fixed catalog and tier values
    When Kofi sets role family "<family>" to "<tier>"
    Then the change is "<result>"

    Examples:
      | family              | tier     | result                                       |
      | backend             | tier 1   | accepted                                     |
      | mobile              | excluded | accepted                                     |
      | devops_platform     | tier 2   | accepted                                     |
      | data engineering    | tier 1   | refused with a message naming role families  |
      | backend             | tier 4   | refused with a message naming role families  |
      | backend             | tier 0   | refused with a message naming role families  |

  @validation @ac-4.11 @r4
  Scenario: Excluding every role family is refused
    When Kofi sets all 9 role families to excluded
    Then the change is refused with a message naming role families

  @validation @ac-4.17 @ac-4.18
  Scenario Outline: Seniority and employment types require at least one value from their lists
    When Kofi saves "<field>" as "<value>"
    Then the change is "<result>"

    Examples:
      | field            | value                | result                                          |
      | seniority levels | senior, staff        | accepted                                        |
      | seniority levels |                      | refused with a message naming seniority levels  |
      | seniority levels | lead                 | refused with a message naming seniority levels  |
      | employment types | direct               | accepted                                        |
      | employment types |                      | refused with a message naming employment types  |
      | employment types | internship           | refused with a message naming employment types  |

  @validation @ac-4.20
  Scenario Outline: Document emphasis theme validation
    When Kofi saves document emphasis themes <themes>
    Then the change is "<result>"

    Examples:
      | themes                                                                 | result                                                  |
      | none                                                                   | accepted                                                |
      | "scaling Postgres"                                                     | accepted                                                |
      | "a", "b", "c"                                                          | accepted                                                |
      | "a", "b", "c", "d"                                                     | refused with a message naming document emphasis themes  |
      | a theme of 61 characters                                               | refused with a message naming document emphasis themes  |
      | "   "                                                                  | refused with a message naming document emphasis themes  |

  # ── Boundary ────────────────────────────────────────────────

  @boundary @ac-4.20
  Scenario: A theme of exactly 60 characters is accepted
    When Kofi saves the theme "building reliable payment APIs used by millions of customers" of 60 characters
    Then Kofi's document emphasis themes hold that phrase

  @boundary @ac-4.10
  Scenario: The smallest positive pay floor with 2 decimals is accepted
    When Kofi saves pay floor "0.01" in "USD" per "month" gross
    Then Kofi's pay floor is "USD 0.01 per month gross"

  @boundary @ac-4.11 @r4
  Scenario: Exactly one family in a tier is enough
    When Kofi sets backend to tier 1 and the other 8 role families to excluded
    Then Kofi's Role Preference is saved with backend in tier 1

  @boundary @ac-4.19 @slice-E
  Scenario: Lowering the cap below today's count stops further automatic submissions that day
    Given Kofi's daily cap is 5 and he has 3 automatic submissions today in "Africa/Nairobi"
    When Kofi sets his daily cap to 2
    Then no further automatic submission runs for Kofi today
    And the queued postings carry to Kofi's next day

  @boundary @ac-4.3 @ac-5.10 @r1
  Scenario Outline: The latest work hour boundary under the Candidate's time zone
    Given Kofi's time zone is "Africa/Nairobi" and his latest work hour is "23:00"
    When a posting requiring regular work ending at "<end>" "Africa/Nairobi" time is evaluated for Kofi
    Then the hours rule is "<result>"

    Examples:
      | end   | result   |
      | 22:59 | met      |
      | 23:00 | met      |
      | 23:01 | violated |

  @boundary @ac-4.3 @r1
  Scenario Outline: At most one time zone change per 24 hours
    Given Kofi changed his time zone from "Africa/Nairobi" to "Africa/Lagos" at "2026-10-23T09:00:00Z"
    When Kofi changes his time zone to "Europe/Berlin" at "<time>"
    Then the change is "<result>"

    Examples:
      | time                 | result                                                              |
      | 2026-10-23T09:00:01Z | refused with "You can change your time zone once a day"             |
      | 2026-10-24T08:59:59Z | refused with "You can change your time zone once a day"             |
      | 2026-10-24T09:00:00Z | accepted                                                            |
      | 2026-10-25T12:00:00Z | accepted                                                            |

  @sad @ac-4.3 @r1
  Scenario: A rate-limited time zone change refuses the whole save
    Given Kofi changed his time zone at "2026-10-23T09:00:00Z" and his preferences are at version 5
    When Kofi saves time zone "Europe/Berlin" and daily cap 2 together at "2026-10-23T15:00:00Z"
    Then the request returns "409" with the code "timezone_change_rate_limited"
    And Kofi's time zone is still "Africa/Lagos" and his daily cap is unchanged
    And Kofi's preferences are still version 5

  @happy @ac-4.3 @r1
  Scenario: Saves that keep the time zone are not limited
    Given Kofi changed his time zone at "2026-10-23T09:00:00Z"
    When Kofi saves daily cap 2 at "2026-10-23T10:00:00Z" and pay floor "EUR 4,500.00 per month gross" at "2026-10-23T11:00:00Z"
    Then both saves are applied

  # ── Permission ──────────────────────────────────────────────

  @permission @ac-4.1 @ac-6.1
  Scenario: Another Candidate cannot read Kofi's Job Preferences
    Given Wanjiru is a Candidate signed in to the dashboard
    When Wanjiru requests Kofi's Job Preferences by Kofi's Candidate ID
    Then the request returns "404"
    And the response body does not reveal that the record exists

  @permission @ac-4.1
  Scenario: Another Candidate cannot change Kofi's Job Preferences
    Given Wanjiru is a Candidate signed in to the dashboard
    When Wanjiru attempts to set Kofi's daily cap to 1 by Kofi's Candidate ID
    Then the request returns "404"
    And Kofi's daily cap is unchanged

  @permission @ac-4.1 @ac-7.3
  Scenario: The Operator cannot read Kofi's Job Preferences in the console or API
    Given Ada is signed in to the Operator console
    When Ada opens Kofi's entry in the Operator console
    Then the entry shows no Job Preferences value
    And a request by Ada for Kofi's Job Preferences returns "404"

  @permission @ac-4.21
  Scenario: Kofi can read the audit history of his own preference changes only
    Given Kofi changed his pay floor twice
    And Wanjiru changed her daily cap once
    When Kofi opens the preference change history
    Then Kofi sees 2 entries
    And no entry about Wanjiru is shown

  @permission @ac-4.1
  Scenario: An unauthenticated request cannot read Job Preferences
    Given the request is not authenticated
    When the request asks for Job Preferences
    Then the request is refused
    And no data is returned

  @permission @ac-4.1 @ac-5.22
  Scenario: Changing Kofi's preferences does not change Wanjiru's verdicts
    Given Kofi and Wanjiru both have pay floor "USD 3,000.00 per month gross"
    And a posting with pay range "USD 3,200–3,500 per month" was evaluated met on pay for both
    When Kofi sets his pay floor to "USD 4,000.00 per month gross"
    And the next evaluation runs
    Then the pay rule is violated for Kofi
    And the pay rule is met for Wanjiru

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-4.21 @ac-4.22 @r1
  Scenario: Resending the same save with an already-used baseVersion is refused as stale
    Given Kofi's preferences were at version 3
    And Kofi saved daily cap 2 with baseVersion 3, creating version 4
    When the same save with baseVersion 3 is sent again
    Then the request returns "409" with the code "preferences_stale"
    And Kofi's preferences are still version 4

  @duplicate @ac-4.1 @r1
  Scenario: Saving preferences in onboarding and then in Settings keeps one record with numbered versions
    Given Kofi saved Job Preferences in onboarding step 3, creating version 1
    When Kofi edits them in Settings with baseVersion 1
    Then Kofi has exactly one Job Preferences record
    And Kofi's preferences are at version 2
    And versions 1 and 2 are both kept for audit

  @duplicate @ac-4.4
  Scenario: Adding the home country to work authorization again stores it once
    Given Kofi's home country is "Kenya"
    When Kofi adds "Kenya" to work authorization
    Then "Kenya" appears once in Kofi's work authorization list

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-4.1
  Scenario: A Candidate who has not reached step 3 has no Job Preferences record
    Given Kofi has completed onboarding steps 1 and 2 only
    When Kofi's Job Preferences are read
    Then no Job Preferences record exists for Kofi
    And onboarding step 3 shows the defaults for an unset home country

  @empty-state @ac-4.8 @ac-4.9
  Scenario: Excluding no relocation countries and no industries is allowed
    When Kofi saves Job Preferences with no excluded relocation countries and no excluded industries
    Then Kofi's Job Preferences are saved
    And the industry rule excludes no employer for Kofi

  @empty-state @ac-4.23 @slice-E
  Scenario: A preference change with nothing queued re-checks nothing
    Given Kofi has no postings queued for submission
    When Kofi sets his daily cap to 2
    Then no re-check runs for Kofi
    And the change is stored

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @ac-4.21 @ac-4.22 @r1
  Scenario: Two simultaneous saves from two tabs apply one and refuse the other as stale
    Given Kofi has Settings open in 2 browser tabs, both loaded at preferences version 4
    When Kofi saves daily cap 2 in one tab and pay floor "EUR 4,500.00" in the other at the same instant
    Then exactly one save is applied and Kofi's preferences are at version 5
    And the other save returns "409" with the code "preferences_stale" and the current version 5
    And nothing from the refused save is merged
    And exactly one new preferences version is stored

  @sad @ac-4.21 @ac-4.22 @r1
  Scenario: A save based on an old version is refused with 409 and the edits stay on screen
    Given Kofi's preferences are at version 6
    And Kofi's Settings tab loaded version 5
    When Kofi saves daily cap 2 from that tab with baseVersion 5
    Then the request returns "409" with the code "preferences_stale"
    And the form shows "Your preferences changed in another tab. Reload to see the latest. Your edits here aren't saved." with the action "Reload preferences"
    And the edited daily cap 2 stays on screen until reload
    And Kofi's preferences are still version 6 with their previous daily cap

  @happy @ac-4.21 @ac-4.22 @r1
  Scenario: Reloading after a stale refusal lets Kofi save on the latest version
    Given Kofi's save from a tab at version 5 was refused because the current version is 6
    When Kofi chooses "Reload preferences" and saves daily cap 2 with baseVersion 6
    Then Kofi's preferences are at version 7 with daily cap 2

  @validation @ac-4.21 @ac-4.22 @r1
  Scenario: A save without a baseVersion is refused
    Given Kofi's preferences are at version 6
    When a request saves Kofi's daily cap as 2 without a baseVersion
    Then the request is refused
    And Kofi's preferences are still version 6

  # ── Save states in Settings (B1; design-spec.r6.md B-PREF-3, copy keys final in B1) ──

  @happy @r6 @ac-R6-10 @slice-B1
  Scenario: A successful save in Settings shows the two after-save lines
    Given Kofi has changed his title keyword to "react" in Settings
    When Kofi presses the save action (prefs.save.primary.settings)
    Then the save confirmation (C-PREF-SAVED) is shown
    And the line prefs.save.applies shows the save time under the save action, followed by the line prefs.save.appliesLater
    And the retired line C-PREF-APPLIES is not shown

  @sad @r6 @ac-R6-11 @slice-B1
  Scenario: A failed save in Settings keeps every edit and offers to try again
    Given Kofi has changed his title keyword to "react" and his daily cap to 2 in Settings
    When the save fails with a server error
    Then the form shows the network-failure alert (prefs.save.error.network) above the save action
    And the title keyword "react" and daily cap 2 stay on screen
    And Kofi's preferences version is unchanged

  @sad @r6 @ac-R6-6 @slice-B1
  Scenario: A rate-limited save in Settings shows the rate-limit alert and keeps the edits
    Given Kofi has made 10 Job Preferences save attempts in the last 60 seconds
    And Kofi has changed his title keyword to "react" in Settings
    When Kofi presses the save action
    Then the form shows the rate-limit alert (prefs.save.error.rateLimited) above the save action
    And the alert receives focus
    And the title keyword "react" stays on screen and the save action stays available

  # ── Retired eligibility settings (B1; architecture.r4.md "API fields", row B) ──

  @permission @ac-4.1 @slice-B1
  Scenario: The old eligibility settings write is gone and its fields change only through Job Preferences
    Given Ada is signed in as the Operator
    And Ada's Job Preferences hold latest work hour "22:30" in "Africa/Lagos"
    When Ada asks to change the old installation eligibility settings to latest work hour "18:00"
    Then the request is answered as an unknown route
    And the cross-Candidate route registry lists no route that changes the eligibility settings
    And Ada's latest work hour is still "22:30" in "Africa/Lagos"

  @concurrent @ac-4.23 @slice-E
  Scenario: A preference change during a submission attempt applies before the next attempt
    Given a submission attempt for a "Betway" posting is running for Kofi
    When Kofi excludes "betting" during that attempt
    Then the running attempt finishes with the verdicts it started with
    And any later attempt for a "Betway" posting is re-checked and violated on the industry rule

  @concurrent @ac-4.23 @r1
  Scenario: A preference change during the daily evaluation applies from the next run
    Given Kofi's evaluation for 40 postings started at "2026-10-23T07:05:00Z" reading preferences version 4
    When Kofi saves pay floor "EUR 4,500.00 per month gross" as version 5 at "2026-10-23T07:06:00Z"
    Then every Eligibility result in that run records preferences version 4
    And the next run reads preferences version 5

  @happy @ac-4.23 @r1 @slice-E
  Scenario: Eligibility results, rankings and Applications record the preferences version used
    Given Kofi's preferences are at version 4
    When a posting is evaluated, ranked and submitted for Kofi
    Then its Eligibility result, ranking entry and Application each record preferences version 4

  @manual @concurrent @ac-4.23 @r1
  Scenario: A run that spans a preference save produces results consistent with one version
    Given Kofi's evaluation for 400 postings is running and takes several minutes
    When Kofi saves preferences three times during the run
    Then a reviewer comparing the run's verdicts with each version finds every verdict matches the version recorded at the run's start

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   73 scenarios/outlines (72 automated, 1 @manual); 22 tagged @r1
# Path coverage:     happy, sad, validation, boundary, permission,
#                    duplicate, empty-state, concurrent
# Gaps:              GAP-P7 (new, r1) does the first time zone set in onboarding step 3 start the
#                      one-change-per-24-hours limit, so a Candidate who corrects it in Settings the same
#                      day is refused? No scenario written. Non-blocking; Architect to state in the contract.
# ─────────────────────────────────────────────────────────────────────
