# B1 map (2026-10-28): one @slice-B1 scenario added for the shared-versus-Candidate spend entry split
#   (architecture.r4.md slice plan row B, r3 text).
# Revision r6 (2026-10-23): prd.r6.md R6-AC1, R6-AC8 supersede prd.r4 AC 5.20's shared 70% threshold. The
#   minimum core Match is a per-Candidate Job Preferences field (slice B2); until B2 it is the per-Candidate
#   Job criteria record (r5). The two "shared setting" scenarios are replaced; changed scenarios are tagged @r6.
# Revision r4 (2026-10-21)
# Revision r3 (2026-10-21)
# Revision r2 (2026-10-21)
# Source: EPIC-0002 prd.r4.md — User stories 7, 8; Acceptance criteria 5.1–5.22 (with 4.23 for preference changes)
# AC IDs are <section>.<position> in prd.r4.md's acceptance criteria (5.4 = fourth bullet of section 5).
# r2: form work questions convert the built slice 5 classifier (classifyWorkQuestion in
#   apps/api/src/submission/answer-assignment.ts), which today answers "Yes" to any sponsorship-only
#   question, answers authorization only for Nigeria and blocks as "unclear" whenever the work
#   authorization setting names anything else. After slice B it reads the Candidate's home country,
#   work-authorized countries and sponsorship need. Its SEC-509 to SEC-515 limits stay for everyone.
# r2 alignment (architecture.r2.md "Work-authorization and sponsorship answers"): only a whole label naming
#   one authorized country by its formal name is answered "Yes"; a city ("Accra") blocks as unclear, as
#   "Lagos" does today. The "other places" list is today's list minus authorized countries, so a country
#   missing from it (for a Ghana Candidate, "Nigeria") blocks as unclear rather than answering "No".
# Slice tags: @slice-E for behaviour reached only through per-Candidate submission. Classifier results
#   without a submission are slice B and untagged.
# r3 (R3-3, AC 6.7): postings are evaluated for the Operator only until slice D. Untagged scenarios that
#   evaluate a non-Operator Candidate's postings hold end to end from slice D; at slice B they run as rule
#   and repository tests with that Candidate's Job Preferences, without the paid evaluation call.
# Personas:
#   Operator:    Ada Okafor,    Google sub "google-sub-ada-0001"     — migrated Job Preferences (see migration feature)
#   Candidate:   Kofi Mensah,   Google sub "google-sub-kofi-0101"    — home country Ghana
#   Candidate:   Wanjiru Kamau, Google sub "google-sub-wanjiru-0102" — home country Kenya
# Rule result vocabulary follows EPIC-0001 eligibility.feature: "met", "Unverified", "violated", "Not applicable".
# Pay conversion: annual / 12; hourly x 40 h x 52 weeks / 12; conversion goes through USD using the dated
# exchange-rate table. Rates used below: 1 EUR = 1.25 USD, 1 GBP = 1.30 USD, 1 KES = 0.0077 USD on 2026-10-20.
# Hours: Africa/Accra = UTC+0, Africa/Lagos = UTC+1, Africa/Nairobi = UTC+3, no DST.

Feature: Eligibility, Match and ranking under each Candidate's Job Preferences
  As a Candidate
  I want Eligibility, Match and ranking to use my own Job Preferences and Career Profile
  So that Eve applies only to jobs I can and want to take, without changing anyone else's results

  Background:
    Given the multi-Candidate migration has run and Ada is the Operator with her migrated Job Preferences
    And Kofi is an active Candidate who has completed onboarding with an approved Career Profile
    And Wanjiru is an active Candidate who has completed onboarding with an approved Career Profile
    And Kofi's and Wanjiru's minimum core Match is 70 with empty Frameworks and Technologies

  # ── Shared posting facts ────────────────────────────────────

  @happy @ac-5.21
  Scenario: Posting facts are extracted once and shared by every Candidate
    Given the shared daily fetch at 07:00 UTC returns the Job Posting "Senior Backend Engineer" at "Paystack"
    And Ada, Kofi and Wanjiru all have the Paystack board enabled
    When the daily evaluation runs
    Then posting fact extraction runs exactly once for the Paystack posting
    And Ada, Kofi and Wanjiru each receive their own Eligibility result for the posting from the same extracted facts

  @happy @ac-5.21
  Scenario: Extracted posting facts hold no Candidate-dependent value
    Given the Job Posting "Senior Backend Engineer" at "Paystack" says "Remote, EMEA. Contract via Deel. Paystack builds payment infrastructure for African businesses."
    When posting fact extraction runs
    Then the extracted facts record arrangement "remote", the quote "Remote, EMEA", employer business "payment infrastructure for African businesses" and employment type "employer of record"
    And the extracted facts carry no Candidate ID and no rule result

  @happy @ac-5.21 @slice-B1
  Scenario: Shared extraction reserves one shared spend entry and Match reserves one entry for the Candidate
    Given the new Job Posting "Senior Backend Engineer" at "Paystack" is relevant to Ada
    When posting facts are extracted and the posting is Matched for Ada
    Then exactly one spend entry is reserved for the extraction, and it carries no Candidate ID
    And exactly one spend entry is reserved for the Match, and it carries Ada's Candidate ID

  @happy @ac-5.22
  Scenario: One posting gets opposite verdicts for two Candidates with opposite preferences
    Given Kofi's work arrangement is "remote only" and his excluded industries include "crypto and web3"
    And Wanjiru's work arrangement is "relocation only" and her excluded industries are empty
    And a remote Job Posting "Frontend Engineer" at "Yellow Card" says "Remote, Africa. Yellow Card is a crypto exchange."
    When the posting is evaluated for Kofi and for Wanjiru
    Then Kofi's industry rule result is "violated"
    And Wanjiru's location rule result is "violated" because she accepts relocation only
    And neither Candidate's result names the other Candidate's preferences

  @happy @ac-5.22
  Scenario: The same posting is eligible for one Candidate and excluded for another
    Given Kofi's home country is "Ghana" and Wanjiru's home country is "Kenya"
    And both accept remote work
    And a remote Job Posting says "Remote, open to candidates in Ghana and Nigeria only"
    When the posting is evaluated for Kofi and for Wanjiru
    Then Kofi's location rule result is "met"
    And Wanjiru's location rule result is "violated"

  # ── No hardcoded Candidate values ───────────────────────────

  @happy @ac-5.1
  Scenario Outline: Each formerly hardcoded rule reads the evaluated Candidate's Job Preferences
    Given Kofi's Job Preferences set "<preference>" to "<kofi value>"
    And a Job Posting states "<posting text>"
    When the posting is evaluated for Kofi
    Then the "<rule>" rule result is "<kofi result>"
    And the result is unaffected by Ada's migrated value for "<preference>"

    Examples:
      | preference                    | kofi value                  | posting text                                          | rule     | kofi result |
      | home country                  | Ghana                       | Remote, we cannot hire in Nigeria                     | location | Unverified  |
      | excluded relocation countries | Germany                     | Relocation to Berlin with visa sponsorship            | location | violated    |
      | excluded relocation countries | none                        | Relocation to Istanbul with visa sponsorship          | location | met         |
      | excluded industries           | crypto and web3             | Employer business: crypto exchange                    | industry | violated    |
      | excluded industries           | none                        | Employer business: online casino                      | industry | met         |
      | pay floor                     | USD 3,000 per month gross   | USD 24,000–30,000 per year                            | pay      | violated    |
      | latest work hour              | 20:00 in Africa/Accra       | Core hours 12:00–20:30 UTC                            | hours    | violated    |

  @happy @manual @ac-5.1
  Scenario: Rule code holds no Candidate-specific value
    Given the backend Eligibility and ranking rule code
    When it is searched for the owner's former constants
    Then it contains no literal "Nigeria" outside the supported country catalog
    And it contains no list of Oman, Turkey, Jordan, Lebanon and Thailand outside the supported country catalog
    And it contains no pay floor amount, no "23:00" cutoff and no role-family tier order
    # Manual code review check; the catalogs themselves may name these countries and industries.

  # ── Location ────────────────────────────────────────────────

  @sad @ac-5.2
  Scenario Outline: A remote posting that explicitly excludes the Candidate's home country is violated
    Given Wanjiru's home country is "Kenya" and her work arrangement is "remote only"
    And a remote Job Posting says "<text>"
    When the posting is evaluated for Wanjiru
    Then the location rule result is "violated"

    Examples:
      | text                                              |
      | Remote, US only                                   |
      | Remote within Africa, excluding Kenya             |
      | Remote (we cannot hire in Kenya or Uganda)        |

  @happy @ac-5.2 @r1
  Scenario Outline: Remote location result follows home country and work authorization
    Given Wanjiru's home country is "Kenya"
    And Wanjiru's work authorization is "Kenya, South Africa"
    And Wanjiru accepts remote work
    And a remote Job Posting says "<text>"
    When the posting is evaluated for Wanjiru
    Then the location rule result is "<result>"

    Examples:
      | text                                         | result     |
      | Remote, open to candidates in Kenya          | met        |
      | Remote, EMEA                                 | met        |
      | Remote, South Africa only                    | met        |
      | Remote, Nairobi or Lagos                     | met        |
      | Remote                                       | Unverified |
      | Remote, anywhere in the world                | Unverified |
      | Remote, Nigeria only                         | violated   |
    # r1 E1: worldwide wording ("anywhere", "global", "worldwide") is not a region and leaves
    # location Unverified, matching EPIC-0001 eligibility.feature and AC 1.4.

  @sad @ac-5.2
  Scenario: Remote postings are violated when the Candidate accepts relocation only
    Given Wanjiru's work arrangement is "relocation only"
    And a remote Job Posting says "Remote, open to candidates in Kenya"
    When the posting is evaluated for Wanjiru
    Then the location rule result is "violated"

  @happy @ac-5.2
  Scenario: A city in the Candidate's home country matches the location rule
    Given Kofi's home country is "Ghana"
    And a remote Job Posting says "Remote, Accra or Kumasi time zone"
    When the posting is evaluated for Kofi
    Then the location rule result is "met"

  # ── Region table (r1 E1) ────────────────────────────────────

  @happy @ac-5.2 @ac-5.3 @ac-5.4 @r1
  Scenario Outline: A remote posting limited to a region is read through the fixed region table
    Given the Candidate's home country is "<home>" and their work authorization is "<authorized>"
    And the Candidate accepts remote work
    And a remote Job Posting says "Remote, <region> only"
    When the posting is evaluated for the Candidate
    Then the location rule result is "<result>"

    Examples:
      | home | authorized | region          | result     |
      | NG   | NG         | Africa          | met        |
      | KE   | KE         | EMEA            | met        |
      | EG   | EG         | Middle East     | met        |
      | GH   | GH         | Europe          | violated   |
      | GH   | GH, DE     | Europe          | met        |
      | GH   | GH, DE     | EU              | met        |
      | GH   | GH, GB     | EU              | violated   |
      | GH   | GH, GB     | UK              | met        |
      | ZA   | ZA         | North America   | violated   |
      | ZA   | ZA, US     | USA             | met        |
      | ZA   | ZA, MX     | LATAM           | met        |
      | ZA   | ZA, CA     | LATAM           | violated   |
      | NG   | NG, AU     | APAC            | met        |
      | NG   | NG, AU     | Asia            | violated   |

  @sad @ac-5.2 @ac-5.3 @ac-5.4 @r1
  Scenario Outline: A region name not in the table is not read as a region
    Given Kofi's home country is "GH" and his work authorization is "GH, DE"
    And a remote Job Posting says "Remote, <name> only"
    When the posting is evaluated for Kofi
    Then the location rule result is "Unverified"

    Examples:
      | name                     |
      | CET-friendly time zones  |
      | Western Europe           |
      | Sub-Saharan Africa       |

  @sad @ac-5.2 @ac-5.3 @ac-5.4 @r1
  Scenario: An explicit home-country exclusion wins over an included region
    Given Wanjiru's home country is "KE" and her work authorization is "KE"
    And a remote Job Posting says "Remote, Africa. We cannot hire in Kenya."
    When the posting is evaluated for Wanjiru
    Then the location rule result is "violated"

  @happy @ac-5.2 @ac-5.3 @ac-5.4 @r1
  Scenario: A posting naming several regions is met when any of them includes an authorized country
    Given Kofi's home country is "GH" and his work authorization is "GH"
    And a remote Job Posting says "Remote, North America or Africa"
    When the posting is evaluated for Kofi
    Then the location rule result is "met"

  # ── Excluded work-authorized country (r1 E6) ────────────────

  @happy @ac-5.2 @ac-5.5 @r1
  Scenario Outline: Excluding a work-authorized country leaves location Unverified unless an authorized country is included
    Given Wanjiru's home country is "KE" and her work authorization is "KE, ZA, GB"
    And a remote Job Posting says "<text>"
    When the posting is evaluated for Wanjiru
    Then the location rule result is "<result>"

    Examples:
      | text                                              | result     |
      | Remote. We cannot hire in South Africa.           | Unverified |
      | Remote, open to Kenya; not South Africa           | met        |
      | Remote, UK only; we cannot hire in South Africa   | met        |
      | Remote, not South Africa or the UK                | Unverified |
      | Remote, South Africa excluded; Kenya excluded     | violated   |

  # ── Relocation and sponsorship ──────────────────────────────

  @sad @ac-5.6
  Scenario: Relocation to one of the Candidate's excluded relocation countries is violated
    Given Kofi's excluded relocation countries are "Germany, Qatar"
    And Kofi accepts relocation
    And a relocation Job Posting to "Qatar" says "Visa sponsorship provided"
    When the posting is evaluated for Kofi
    Then the location rule result is "violated"

  @happy @ac-5.6 @ac-5.9
  Scenario: Relocation to a work-authorized country makes sponsorship not applicable
    Given Wanjiru's work authorization is "Kenya, South Africa"
    And Wanjiru's sponsorship need is "yes"
    And a relocation Job Posting to "South Africa" says "Relocation to Cape Town. We do not sponsor visas."
    When the posting is evaluated for Wanjiru
    Then the sponsorship rule result is "Not applicable"
    And the location rule result is not "violated"

  @happy @ac-5.6
  Scenario Outline: Relocation outside work authorization follows EPIC-0001 sponsorship rules when sponsorship is needed
    Given Wanjiru's work authorization is "Kenya"
    And Wanjiru's sponsorship need is "yes"
    And a relocation Job Posting to "Netherlands" says "<text>"
    When the posting is evaluated for Wanjiru
    Then the sponsorship rule result is "<result>"

    Examples:
      | text                                          | result     |
      | Visa sponsorship and relocation package       | met        |
      | Relocation to Amsterdam required              | Unverified |
      | We are unable to sponsor visas for this role  | violated   |

  @happy @ac-5.6
  Scenario: When sponsorship need is no, the sponsorship rule is not applicable
    Given Kofi's sponsorship need is "no"
    And a relocation Job Posting to "Netherlands" says "We are unable to sponsor visas for this role"
    When the posting is evaluated for Kofi
    Then the sponsorship rule result is "Not applicable"
    And no "Unverified: sponsorship" label is added

  @sad @ac-5.6
  Scenario: Relocation postings are violated when the Candidate accepts remote only
    Given Kofi's work arrangement is "remote only"
    And a relocation Job Posting to "Canada" says "Relocation to Toronto with visa sponsorship"
    When the posting is evaluated for Kofi
    Then the location rule result is "violated"

  @happy @ac-5.6 @ac-5.9 @r1
  Scenario Outline: Relocation to the home country or a work-authorized country makes sponsorship not applicable
    Given Wanjiru's home country is "Kenya" and her work authorization is "Kenya, South Africa"
    And Wanjiru's sponsorship need is "yes"
    And a relocation Job Posting to "<destination>" says "<text>"
    When the posting is evaluated for Wanjiru
    Then the sponsorship rule result is "Not applicable"
    And no "Unverified: sponsorship" label is added

    Examples:
      | destination  | text                                                   |
      | Kenya        | Must relocate to Nairobi office. No visa sponsorship.  |
      | Kenya        | Relocation to Mombasa required                         |
      | South Africa | Relocation to Johannesburg required                    |

  @happy @ac-5.6 @ac-5.9 @ac-5.18 @r1 @slice-E
  Scenario: The form's sponsorship question is answered "No" for relocation to the home country
    Given Wanjiru's home country is "Kenya" and her sponsorship need is "yes"
    And an Application form for a role in "Kenya" asks "Will you now or in the future require visa sponsorship?"
    When the form is filled for Wanjiru
    Then the answer given is "No"

  # ── Pay ─────────────────────────────────────────────────────

  @boundary @ac-5.7
  Scenario Outline: Pay range maximum against a EUR monthly gross floor, converted through USD
    Given Wanjiru's pay floor is "EUR 4,000.00 per month gross"
    And the exchange rate on "2026-10-20" is "1 EUR = 1.25 USD"
    And a Job Posting evaluated on "2026-10-20" publishes the pay range "<range>"
    When the posting is evaluated for Wanjiru
    Then the pay maximum in the floor's currency and period is "<converted>"
    And the pay rule result is "<result>"

    Examples:
      | range                       | converted     | result   |
      | USD 4,000–5,000 per month   | EUR 4,000.00  | met      |
      | USD 4,000–4,999 per month   | EUR 3,999.20  | violated |
      | USD 48,000–60,000 per year  | EUR 4,000.00  | met      |
      | EUR 40,000–48,000 per year  | EUR 4,000.00  | met      |
      | EUR 40,000–47,999 per year  | EUR 3,999.92  | violated |
      | USD 25.00–28.85 per hour    | EUR 4,000.53  | met      |
      | USD 25.00–28.84 per hour    | EUR 3,999.15  | violated |

  @boundary @ac-5.7
  Scenario Outline: A yearly floor compares against annualised pay
    Given Kofi's pay floor is "GBP 30,000.00 per year gross"
    And the exchange rate on "2026-10-20" is "1 GBP = 1.30 USD"
    And a Job Posting evaluated on "2026-10-20" publishes the pay range "<range>"
    When the posting is evaluated for Kofi
    Then the pay rule result is "<result>"

    Examples:
      | range                        | result   |
      | USD 3,000–3,250 per month    | met      |
      | USD 3,000–3,249 per month    | violated |
      | GBP 25,000–30,000 per year   | met      |

  @happy @ac-5.7
  Scenario: Undisclosed pay is Unverified whatever the Candidate's floor
    Given Wanjiru's pay floor is "EUR 4,000.00 per month gross"
    And a Job Posting publishes no pay information
    When the posting is evaluated for Wanjiru
    Then the pay rule result is "Unverified"

  @sad @ac-5.7 @ac-5.8 @r1
  Scenario Outline: Pay in a currency with no exchange rate is Unverified, never met or violated
    Given Wanjiru's pay floor is "EUR 4,000.00 per month gross"
    And the exchange-rate table has no rate for "<currency>" on "2026-10-20"
    And a Job Posting publishes the pay range "<range>"
    When the posting is evaluated for Wanjiru
    Then the pay rule result is "Unverified"
    And the Application shows the label "Unverified: pay (no exchange rate for <currency>)"

    Examples:
      | currency | range                               |
      | NGN      | NGN 3,000,000–4,000,000 per month   |
      | KES      | KES 50,000–60,000 per month         |
      | NGN      | NGN 100,000,000–120,000,000 per year |

  # ── Hours ───────────────────────────────────────────────────

  @boundary @ac-5.10
  Scenario Outline: Required work ending after the Candidate's latest work hour in their time zone is violated
    Given Wanjiru's time zone is "Africa/Nairobi" and her latest work hour is "21:00"
    And a Job Posting requires regular working hours "<hours>"
    When the posting is evaluated for Wanjiru
    Then the hours rule result is "<result>"

    Examples:
      | hours              | result   |
      | 10:00–18:00 UTC    | met      |
      | 10:01–18:01 UTC    | violated |
      | 09:00–17:00 UTC-5  | violated |
      | 09:00–17:00 UTC+1  | met      |

  @boundary @ac-5.10 @r1
  Scenario Outline: The latest work hour range edges, with work ending exactly at the hour passing
    Given Kofi's time zone is "Africa/Accra" and his latest work hour is "<latest>"
    And a Job Posting requires regular working hours "<hours>"
    When the posting is evaluated for Kofi
    Then the hours rule result is "<result>"

    Examples:
      | latest | hours            | result   |
      | 23:59  | 15:59–23:59 UTC  | met      |
      | 23:59  | 16:00–00:00 UTC  | violated |
      | 21:00  | 13:00–21:00 UTC  | met      |
      | 21:00  | 13:01–21:01 UTC  | violated |
    # 00:00 cannot be saved as a latest work hour (r1 E3); its refusal is covered in job-preferences.feature.

  @happy @ac-5.10
  Scenario: Unstated hours are Unverified
    Given Wanjiru's time zone is "Africa/Nairobi" and her latest work hour is "21:00"
    And a Job Posting states no working hours
    When the posting is evaluated for Wanjiru
    Then the hours rule result is "Unverified"

  # ── Industry ────────────────────────────────────────────────

  @sad @ac-5.11
  Scenario Outline: An employer in any of the Candidate's excluded industries is violated, judged by its business
    Given Kofi's excluded industries are "crypto and web3; weapons and defense; tobacco and vaping"
    And a Job Posting for "Senior Frontend Engineer" at an employer whose business is "<business>"
    When the posting is evaluated for Kofi
    Then the industry rule result is "violated"

    Examples:
      | business                              |
      | cryptocurrency exchange               |
      | defense drone manufacturer            |
      | e-cigarette and vaping retailer       |

  @happy @ac-5.11
  Scenario: An industry the Candidate has not excluded is met even if another Candidate excluded it
    Given Ada's excluded industries include "gambling"
    And Kofi's excluded industries are "crypto and web3"
    And a Job Posting at an employer whose business is "online casino"
    When the posting is evaluated for Kofi
    Then Kofi's industry rule result is "met"
    And Ada's industry rule result for the same posting is "violated"

  @happy @ac-5.11
  Scenario: A role mentioning an excluded topic at an employer outside it is met
    Given Kofi's excluded industries are "crypto and web3"
    And a Job Posting for "Frontend Engineer, Blockchain Analytics Dashboard" at an employer whose business is "accounting software for SMEs"
    When the posting is evaluated for Kofi
    Then the industry rule result is "met"

  @empty-state @ac-5.11
  Scenario: A Candidate with no excluded industries gets industry "met" for every employer business
    Given Wanjiru's excluded industries are empty
    And a Job Posting at an employer whose business is "sports betting"
    When the posting is evaluated for Wanjiru
    Then the industry rule result is "met"

  # ── Seniority ───────────────────────────────────────────────

  @happy @ac-5.12
  Scenario Outline: Seniority result follows the levels the Candidate accepts
    Given Wanjiru's accepted seniority levels are "senior, staff"
    And a Job Posting has the title "<title>"
    When the posting is evaluated for Wanjiru
    Then the seniority rule result is "<result>"

    Examples:
      | title                          | result     |
      | Senior Backend Engineer        | met        |
      | Staff Software Engineer        | met        |
      | Junior Backend Developer       | violated   |
      | Principal Engineer, Payments   | violated   |
      | Backend Engineer               | Unverified |

  @happy @ac-5.12
  Scenario: Seniority is not applicable and adds no label when all levels are accepted
    Given Kofi's accepted seniority levels are "junior, mid, senior, staff, principal"
    And a Job Posting has the title "Backend Engineer"
    When the posting is evaluated for Kofi
    Then the seniority rule result is "Not applicable"
    And no "Unverified: seniority" label is added

  @boundary @ac-5.12
  Scenario: A Candidate accepting exactly one level gets violated for every other stated level
    Given Kofi's accepted seniority levels are "mid"
    And a Job Posting has the title "Senior Frontend Engineer"
    When the posting is evaluated for Kofi
    Then the seniority rule result is "violated"

  # ── Employment type ─────────────────────────────────────────

  @happy @ac-5.13
  Scenario Outline: Employment type result follows the types the Candidate accepts
    Given Wanjiru's accepted employment types are "direct"
    And a Job Posting's extracted employment type is "<type>"
    When the posting is evaluated for Wanjiru
    Then the employment type rule result is "<result>"

    Examples:
      | type               | result     |
      | direct             | met        |
      | employer of record | violated   |
      | contract           | violated   |
      | unstated           | Unverified |

  @happy @ac-5.13
  Scenario: Employment type is not applicable and adds no label when all types are accepted
    Given Kofi's accepted employment types are "direct, employer of record, contract"
    And a Job Posting states no employment type
    When the posting is evaluated for Kofi
    Then the employment type rule result is "Not applicable"
    And no "Unverified: employment type" label is added

  # ── Role family and ranking ─────────────────────────────────

  @sad @ac-5.14
  Scenario: A posting classified into an excluded family is skipped with its reason
    Given Wanjiru's role families set "frontend" to "excluded"
    And a Job Posting has the title "Senior Frontend Engineer"
    When the posting is evaluated for Wanjiru
    Then the posting is skipped with the reason "excluded role family"
    And no Application is created for Wanjiru

  @happy @ac-5.14
  Scenario: Ranking orders eligible postings by each Candidate's own tiers
    Given Ada's tiers put "frontend" in tier 1 and "backend" in tier 3
    And Wanjiru's tiers put "backend" in tier 1 and "frontend" in tier 3
    And two eligible strong-Match Job Postings: "Senior Frontend Engineer" at "Flutterwave" and "Senior Backend Engineer" at "Paystack", both with 80% Match coverage
    When ranking runs for Ada and for Wanjiru
    Then Ada's order is "Flutterwave" then "Paystack"
    And Wanjiru's order is "Paystack" then "Flutterwave"

  @happy @ac-5.14
  Scenario: Within a tier, higher Match coverage ranks first, then earlier discovery
    Given Kofi's tiers put "backend" and "mobile" in tier 1
    And these eligible Job Postings for Kofi:
      | posting                         | family  | coverage | discovered           |
      | Backend Engineer at Paystack    | backend | 75%      | 2026-10-20 07:05 UTC |
      | Mobile Engineer at Chipper Cash | mobile  | 90%      | 2026-10-20 07:10 UTC |
      | Backend Engineer at Moniepoint  | backend | 75%      | 2026-10-20 07:01 UTC |
    When ranking runs for Kofi
    Then Kofi's order is "Chipper Cash", "Moniepoint", "Paystack"

  @happy @ac-5.14
  Scenario: Backend and mobile postings are classified into their own families
    Given Kofi's tiers put "backend" in tier 1, "mobile" in tier 2 and "other" in tier 3
    When Job Postings titled "Senior Go Backend Engineer" and "Senior iOS Engineer" are classified
    Then "Senior Go Backend Engineer" is classified as "backend"
    And "Senior iOS Engineer" is classified as "mobile"

  @sad @ac-5.14
  Scenario Outline: People management is never classified as hands-on technical lead
    Given Kofi's tiers put "hands-on technical lead" in tier 1 and "people management" to "excluded"
    And a Job Posting has the title "<title>" and says "<text>"
    When the posting is classified
    Then it is classified as "<family>"

    Examples:
      | title                         | text                                                        | family                  |
      | Engineering Manager           | Manage a team of 8 engineers; no hands-on coding expected   | people management       |
      | Head of Engineering           | Own hiring, performance reviews and budgets                 | people management       |
      | Tech Lead, Backend            | Write code daily and lead technical design for 4 engineers  | hands-on technical lead |

  @boundary @ac-5.14
  Scenario: A Candidate with only one family in a tier skips every posting in other families
    Given Wanjiru's role families put "backend" in tier 1 and every other family to "excluded"
    And Job Postings titled "Senior Backend Engineer", "Senior Frontend Engineer" and "Senior Android Engineer" are eligible on every other rule
    When the postings are evaluated for Wanjiru
    Then only "Senior Backend Engineer" is ranked
    And the other two are skipped with the reason "excluded role family"

  # ── Form answers from Job Preferences ───────────────────────

  @happy @ac-5.18 @slice-E
  Scenario Outline: Sponsorship questions are answered from the preference and the destination
    Given Wanjiru's work authorization is "Kenya, South Africa"
    And Wanjiru's sponsorship need is "<need>"
    And an Application form for a role in "<destination>" asks "Will you now or in the future require visa sponsorship?"
    When the form is filled for Wanjiru
    Then the answer given is "<answer>"

    Examples:
      | need | destination   | answer |
      | yes  | Netherlands   | Yes    |
      | yes  | South Africa  | No     |
      | yes  | Kenya         | No     |
      | no   | Netherlands   | No     |

  @happy @ac-5.18 @slice-E
  Scenario: Location and authorization questions are answered truthfully from Job Preferences
    Given Kofi's home country is "Ghana" and his work authorization is "Ghana"
    And an Application form asks "Which country do you currently live in?" and "Are you authorized to work in the United Kingdom?"
    When the form is filled for Kofi
    Then the answer to "Which country do you currently live in?" is "Ghana"
    And the answer to "Are you authorized to work in the United Kingdom?" is "No"

  @happy @ac-5.18 @r2
  Scenario Outline: The converted classifier places authorization labels against the Candidate's countries
    Given Kofi's home country is "Ghana" and his work authorization is "Ghana, United Kingdom"
    When the label "<label>" is classified for Kofi
    Then the result is "<result>"

    Examples:
      | label                                                     | result         |
      | Are you legally authorized to work in Ghana?              | authorized     |
      | Are you authorized to work in the United Kingdom?         | authorized     |
      | Are you legally authorized to work in the United States?  | not authorized |

  @happy @ac-5.18 @r2
  Scenario Outline: A sponsorship-only question is answered from the sponsorship need, not a fixed "Yes"
    Given Kofi's home country is "Ghana", his work authorization is "Ghana" and his sponsorship need is "<need>"
    When the label "Will you now or in the future require visa sponsorship?" is answered for Kofi for a role in "<destination>"
    Then the answer is "<answer>"

    Examples:
      | need | destination | answer |
      | yes  | Germany     | Yes    |
      | no   | Germany     | No     |
      | yes  | Ghana       | No     |

  @happy @ac-5.18 @r2
  Scenario: A work authorization naming more than the home country no longer blocks every authorization question
    Given Wanjiru's home country is "Kenya" and her work authorization is "Kenya, South Africa"
    When the label "Are you legally authorized to work in South Africa?" is classified for Wanjiru
    Then the result is "authorized"

  @sad @ac-5.19 @r2
  Scenario Outline: A label the converted classifier cannot place against the Candidate's countries blocks as unclear
    Given Kofi's home country is "Ghana" and his work authorization is "Ghana"
    When the label "<label>" is classified for Kofi
    Then the result is "unclear"

    Examples:
      | label                                                         |
      | Are you authorized to work in Africa?                         |
      | Are you authorized to work in Ghana and the United Kingdom?   |
      | Do you require sponsorship to work in Accra?                  |
      | Are you authorized to work in your country of residence?      |
      | Are you authorized to work in Accra without sponsorship?      |
      | Are you authorized to work in Nigeria?                        |

  @sad @ac-5.19 @r2
  Scenario Outline: The slice 5 safety limits block work questions for every Candidate
    Given <who>'s work authorization lists only their home country
    And an Application form has the work question "<label>" of kind "<kind>"
    When the form is filled for <who>
    Then the Application becomes a Blocked Application for manual completion
    And no answer is entered for that question

    Examples:
      | who  | label                                                         | kind                    |
      | Ada  | Are you not authorized to work in Nigeria?                    | negated                 |
      | Kofi | Are you not authorized to work in Ghana?                      | negated                 |
      | Kofi | Are you authorized to work in Ghana? Do you need a visa?      | two-part                |
      | Kofi | Аre you authorized to work in Ghana?                          | non-ASCII look-alike    |
      | Kofi | Are you authorized to work in Ghana?                          | tampered hidden content |

  @sad @ac-5.19 @slice-E @r2
  Scenario Outline: Unmatched work questions on Lever, Ashby and Greenhouse block for manual completion
    Given Kofi's Application is on "<system>" and its work question has no matching schema text or exact custom Approved Answer
    When the form is filled for Kofi
    Then the Application becomes a Blocked Application for manual completion

    Examples:
      | system     |
      | Lever      |
      | Ashby      |
      | Greenhouse |

  @permission @ac-5.19 @r2
  Scenario: A work answer never comes from page text
    Given Kofi's Greenhouse form shows page text "Applicants from Ghana are authorized" next to the question "Are you authorized to work in Ghana?"
    And the Greenhouse schema text for the question is "Are you authorized to work in Ghana?"
    When the form is filled for Kofi
    Then the answer comes from classifying the schema text
    And the page text is not used as an answer source

  @happy @ac-1.15 @ac-5.19 @r2
  Scenario: Every label in the Operator's classifier regression set gets the same answer after conversion
    Given the slice A0 work-question regression set and Ada's recorded answers
    When every label is classified for Ada by the converted classifier
    Then every answer equals the recorded answer

  @happy @ac-5.18 @slice-B1
  Scenario: The Operator's work answers come from her Job Preferences, not the old free-text setting
    Given Ada's Job Preferences hold home country "Nigeria", work authorization "Nigeria, United Kingdom" and sponsorship need "yes"
    And Ada's stored free-text work authorization is still "none outside Nigeria"
    And Ada's Application form for a role in "Germany" asks "Are you authorized to work in the United Kingdom?" as a Greenhouse schema question
    When the form is filled for Ada
    Then the answer to "Are you authorized to work in the United Kingdom?" is "Yes"
    And the free-text work authorization is not read

  @happy @ac-5.18 @slice-B1
  Scenario Outline: The Operator's sponsorship answer follows the role's location and her Job Preferences
    Given Ada's Job Preferences hold home country "Nigeria", work authorization "Nigeria" and sponsorship need "yes"
    And Ada's Application form for a role in "<destination>" asks "Will you now or in the future require visa sponsorship?" as a Greenhouse schema question
    When the form is filled for Ada
    Then the answer given is "<answer>"

    Examples:
      | destination | answer |
      | Germany     | Yes    |
      | Nigeria     | No     |

  @sad @ac-5.19 @slice-B1
  Scenario: A label naming a country Ada added to her work authorization plus another place still blocks
    Given Ada's Job Preferences hold home country "Nigeria" and work authorization "Nigeria, United Kingdom"
    And Ada's Application form asks "Are you authorized to work in the United Kingdom and Ireland?" as a Greenhouse schema question
    When the form is filled for Ada
    Then the Application becomes a Blocked Application for manual completion
    And no answer is entered for that question

  @concurrent @ac-5.18 @ac-6.3 @slice-E @r2
  Scenario: Forms filled for two Candidates at once use each Candidate's own countries
    Given Kofi (home Ghana) and Wanjiru (home Kenya) each have a form asking "Are you authorized to work in Kenya?"
    When both forms are filled at the same moment
    Then Kofi's answer is "No"
    And Wanjiru's answer is "Yes"

  # ── Match ───────────────────────────────────────────────────

  @happy @ac-5.20
  Scenario: Match uses only the evaluated Candidate's approved Career Profile
    Given Kofi's approved Career Profile backs 4 of 5 core responsibilities of the Job Posting "Senior Backend Engineer" at "Paystack"
    And Wanjiru's approved Career Profile backs 2 of 5 core responsibilities of the same posting
    When Match is evaluated for Kofi and for Wanjiru
    Then Kofi's Match coverage is 80% and it is a strong core Match
    And Wanjiru's Match coverage is 40% and it is not a strong core Match
    And every Match evidence fact for Kofi comes from Kofi's approved Career Profile

  @sad @ac-5.20
  Scenario: An unapproved Career Profile version is not used for Match
    Given Kofi's approved Career Profile is version 1
    And Kofi has an unapproved version 2 that adds the fact "Built Kafka event pipelines"
    When Match is evaluated for Kofi
    Then no Match evidence cites "Built Kafka event pipelines"

  @boundary @ac-5.20 @r6 @ac-R6-1 @ac-R6-8 @slice-B2
  Scenario Outline: The Match line is each Candidate's own minimum core Match
    Given Kofi's minimum core Match is <kofi> and Wanjiru's is <wanjiru>
    And both approved Career Profiles back <backed> of 10 core responsibilities with no unmet mandatory requirement
    When Match is evaluated for Kofi and for Wanjiru
    Then Kofi's posting is "<kofi result>"
    And Wanjiru's posting is "<wanjiru result>"

    Examples:
      | kofi | wanjiru | backed | kofi result     | wanjiru result  |
      | 70   | 70      | 7      | ranked          | ranked          |
      | 70   | 70      | 6      | weak_core_match | weak_core_match |
      | 70   | 80      | 7      | ranked          | weak_core_match |
      | 100  | 1       | 9      | weak_core_match | ranked          |

  @happy @ac-5.20 @r6 @ac-R6-1 @ac-R6-5 @slice-B2
  Scenario: A Candidate changes their Match line in Job Preferences and no shared setting exists
    Given Kofi is signed in and his Job Preferences are at version 4
    When Kofi saves minimum core Match 50 in Job Preferences with baseVersion 4
    Then Kofi's Job Preferences are at version 5 with minimum core Match 50
    And Wanjiru's minimum core Match is still 70
    And no shared Match threshold setting exists to read or change

  # ── Preference change re-evaluation ─────────────────────────

  @happy @ac-4.23 @ac-5.22
  Scenario: Changing one Candidate's preferences does not change another Candidate's verdicts
    Given Kofi and Wanjiru both have the Job Posting "Frontend Engineer" at "Yellow Card" evaluated with industry "met"
    When Kofi adds "crypto and web3" to his excluded industries
    And the next evaluation runs
    Then Kofi's industry result for the posting is "violated"
    And Wanjiru's stored Eligibility result for the posting is unchanged

  @happy @ac-4.23
  Scenario: A preference change applies to the next evaluation
    Given Wanjiru's pay floor is "EUR 4,000.00 per month gross"
    And a new Job Posting publishing "EUR 36,000–42,000 per year" is fetched tomorrow
    When Wanjiru changes her pay floor to "EUR 3,000.00 per month gross" today
    And tomorrow's evaluation runs
    Then the pay rule result for the new posting is "met"

  @sad @ac-4.23 @slice-E
  Scenario: A queued Application is re-checked against new preferences before its next submission attempt
    Given Kofi has a queued, unsubmitted Application for "Senior Backend Engineer" at "Paystack" with employment type "contract"
    When Kofi changes his accepted employment types to "direct"
    And the submission job reaches that Application
    Then the Application is re-evaluated before submission
    And it is not submitted because the employment type rule result is "violated"

  @happy @ac-4.23 @slice-E
  Scenario: An already submitted Application keeps the verdicts it was evaluated with
    Given Kofi has a Confirmed Submission for "Senior Frontend Engineer" at "Flutterwave" evaluated with seniority "Not applicable"
    When Kofi changes his accepted seniority levels to "staff, principal"
    Then the Flutterwave Application still shows seniority "Not applicable"
    And its stored Eligibility results are unchanged

  @happy @ac-4.23 @r1
  Scenario: Every Eligibility result and ranking records the preferences version it used
    Given Wanjiru's preferences version is 7
    When her daily evaluation runs over 12 Job Postings
    Then each of the 12 Eligibility results records preferences version 7
    And her ranking for the day records preferences version 7

  @happy @ac-4.23 @r1 @slice-E
  Scenario: An Application records the preferences version it was evaluated with
    Given Wanjiru's preferences version is 7
    When an Application is created for her from that day's ranking
    Then the Application records preferences version 7

  @sad @ac-4.23 @r1 @slice-E
  Scenario: A queued Application re-checked under a newer version records that version
    Given Kofi has a queued Application evaluated with preferences version 4
    And Kofi's current preferences version is 5
    When the submission job re-checks the Application before its attempt
    Then the re-check uses preferences version 5
    And a newly violated rule holds the Application with that rule as the reason

  @duplicate @ac-4.23
  Scenario: Saving identical preferences twice changes no verdict
    Given Wanjiru's Job Posting evaluations are recorded
    When Wanjiru saves her Job Preferences with no field changed, twice
    Then her stored Eligibility results equal the recorded results
    And no Job Posting is re-evaluated

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-5.21
  Scenario: A Candidate who has not finished onboarding receives no Eligibility results
    Given Kwame Asante is at onboarding step 4
    When the daily evaluation runs after the shared fetch
    Then no Eligibility result, Match evidence or ranking exists for Kwame
    And shared posting facts are still extracted for the other Candidates

  @empty-state @ac-5.14
  Scenario: A day with no eligible postings for a Candidate gives an empty ranking
    Given every Job Posting fetched today is violated on location for Wanjiru
    When ranking runs for Wanjiru
    Then Wanjiru's ranked list is empty
    And other Candidates' rankings are unaffected

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @ac-5.22
  Scenario: Evaluating the same posting for several Candidates at once gives each their own verdict
    Given the Job Posting "Senior Backend Engineer" at "Paystack" says "Remote, Kenya only. USD 4,000–5,000 per month."
    And Ada's home country is "Nigeria", Kofi's is "Ghana" and Wanjiru's is "Kenya", all accepting remote work
    When the posting is evaluated for Ada, Kofi and Wanjiru at the same time
    Then Ada's location rule result is "violated"
    And Kofi's location rule result is "violated"
    And Wanjiru's location rule result is "met"

  @concurrent @ac-4.23 @r1
  Scenario: A run uses the preferences version read at its start, even if preferences change mid-run
    Given Kofi's preferences version is 4 with excluded industries "none"
    And Kofi's daily evaluation starts and reads preferences version 4
    When Kofi saves version 5 adding "crypto and web3" to his excluded industries before the run finishes
    Then every Eligibility result in that run records preferences version 4
    And the Yellow Card posting evaluated later in that run has industry "met"
    And the next evaluation reads preferences version 5

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   71  (70 automated, 1 @manual; 0 tagged @r3 in r3). Earlier: 71  (70 automated, 1 @manual; 9 tagged @r2)
# Path coverage:     happy, sad, boundary, permission, duplicate, empty-state, concurrent
#                    (validation of preference input lives in the Job Preferences feature, AC 4)
# r1:                E1 region table, E2 no-rate currency, E3 01:00–23:59 with end-at-hour passing,
#                    E4 one preferences version per run, E5 home/authorized relocation, E6 resolved.
# r2:                converted slice 5 classifier (AC 5.18) and its kept safety limits (AC 5.19).
# Gaps:              None
# Blocker:           None. (Worldwide wording is not a region and stays Unverified per prd.r1 AC 5,
#                    preserving EPIC-0001 verdicts; treating it as met is in the Future backlog.)
# ─────────────────────────────────────────────────────────────────────
