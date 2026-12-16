# EPIC-0002 copy deck r6 addendum: Job criteria inside Job Preferences

Copywriter, revision round 6. Addendum to `copy-deck.r4.md`. Where they disagree, this file wins. Everything else in r4 stands.

Inputs: `prd.r6.md` (D20, R6-1 to R6-5), `design-spec.r6.md` ("Copy slots", the work list), `gherkin/job-criteria-in-preferences.feature`, `copy-deck.r4.md`, `design-spec.r4.md` "Exact copy", built strings on `main` (`b17e786`): `features/edit-job-criteria/model/copy.ts`, `entities/job-posting/model/copy.ts`, `entities/stack-post/model/copy.ts`. Owner decisions D24 (invitees never see the verification basis) and D25 (every string within its slot's limit; the after-save line within 25 words, split allowed).

Counting: words split on spaces; `{date}` and `{date time}` count at their longest rendering ("23 Oct 2026, 14:05 WAT" is 5 words). Chars are the longest real rendering, with a 40-character entry where a slot takes `{entry}`.

### Voice and tone

Unchanged from `copy-deck.r4.md`: plain, exact, calm. Same rules: sentence case, straight quotes and apostrophes, no exclamation marks, no em dashes, no "please", digits for numbers. An invitee never sees the Operator's name, email or verification basis (C33, D24); the role is "the person who runs your Eve".

r6 adds one rule for this group. Two rules decide what a posting must contain, and the copy always says what each one reads:
- The saved keyword reads **the job title** only ("the title doesn't contain", "checks only the job title").
- Frameworks and Technologies read **the posting** ("postings that mention", "anywhere in the posting").
Never say a list entry must be "in the title", and never say the keyword is "mentioned".

### Glossary (r6 additions)

| Term | Use | Avoid | Notes |
|---|---|---|---|
| Job criteria | "Job criteria" as the group title; "job criteria" mid-sentence | criteria section, filters, requirements | `CONTEXT.md`. From slice B2 a group inside Job Preferences, not a Settings section |
| Minimum core Match | Field label, exact | threshold, match score, cutoff | `CONTEXT.md` Match |
| Saved keyword | "your saved keyword" in sentences; "The keyword above" in the Job criteria help, because the field sits right above | title filter, keyword filter | r4 glossary; reads the job title only |
| Mention | What a posting does with a framework or technology | contain (that verb belongs to the keyword), match | Keeps the two rules apart |
| Re-check | What a save does to jobs Eve already found | re-run, re-evaluate, re-process | Same verb as built `C-JC-SEC-DESC` |
| Save preferences / Save and continue | The form's one primary | Save changes | "Save changes" retired with the old section |

### Copy deck

#### Job criteria group (B-PREF-2)

Carried strings are byte-equal to the built `C-JC-*` text unless the Notes say "changed". Frontend may keep the built constants under the new keys.

| Key (slot ID) | Screen/Component | State | Copy | Words / chars (limit) | Gherkin line quoting it | Notes |
|---|---|---|---|---|---|---|
| `prefs.criteria.title` | Section heading (h2, `#job-criteria`) | Always | Job criteria | 2 / 12 (2 words) | job-criteria-in-preferences.feature:272 "no Settings section is titled "Job criteria""; :278 by key | = C-JC-SEC-TITLE. Fixed by R6-5 |
| `prefs.criteria.help` | Section help | Always | Eve ranks an eligible posting only if it meets these. They're checked against the whole posting. The keyword above checks only the job title. | 24 / 141 (25 words) | none | Changed. Replaces C-JC-SEC-DESC sentence 1. Says what the group reads and what the keyword reads (R6-1). Save behaviour moved to `prefs.save.help` |
| `prefs.criteria.match.label` | Field label | Always | Minimum core Match | 3 / 18 (4 words) | :278 "Minimum core Match" | = C-JC-MATCH-LABEL. Also the error summary link text |
| `prefs.criteria.match.suffix` | Input addon | Always | % | 1 char (1 char) | none | = C-JC-MATCH-SUFFIX |
| `prefs.criteria.match.help` | Field help | Always | Percent of a role's core responsibilities your Career Profile must cover. The default is 70. | 15 / 92 (20 words) | none | = C-JC-MATCH-HELP |
| `prefs.criteria.match.error` | Field error | Not a whole number 1 to 100 | Enter a whole number from 1 to 100. | 8 / 35 (10 words) | none | = C-JC-MATCH-ERR |
| `prefs.criteria.frameworks.label` | List label | Always | Frameworks | 1 / 10 (1 word) | :278 "Frameworks" | = C-JC-FW-LABEL. Also `{list}` in SR and live strings |
| `prefs.criteria.frameworks.help` | List help | Always | Eve ranks postings that mention any one entry from either list anywhere in the posting, not just the title. Spellings like React.js count as React. | 25 / 147 (25 words) | none | Changed from C-JC-FW-HELP: adds where it reads (R6-1). Synonym rule kept |
| `prefs.criteria.frameworks.placeholder` | Input placeholder | Empty input | e.g. React | 2 / 10 (3 words) | none | = C-JC-FW-PLACEHOLDER |
| `prefs.criteria.technologies.label` | List label | Always | Technologies | 1 / 12 (1 word) | :278 "Technologies" | = C-JC-TECH-LABEL |
| `prefs.criteria.technologies.help` | List help | Always | Languages, platforms and tools. Same rule as Frameworks. | 8 / 56 (12 words) | none | = C-JC-TECH-HELP. "Same rule" carries the posting-text point from the Frameworks help |
| `prefs.criteria.technologies.placeholder` | Input placeholder | Empty input | e.g. TypeScript | 2 / 15 (3 words) | none | = C-JC-TECH-PLACEHOLDER |
| `prefs.criteria.list.count` | Counter beside label | Always | {n} of 20 | 8 / 8 chars at "20 of 20" (8 chars) | none | Settled. = C-JC-LIST-COUNT, built. design-spec.r6.md budgets 8 chars ("{n}/20" would read "20 slash 20" to screen readers and break the live strings), so the built text fits D25 |
| `prefs.criteria.list.add` | Outline button | Always | Add | 1 (1 word) | none | = C-JC-LIST-ADD |
| `prefs.criteria.list.addSr` | Add button accessible name | Always | Add to {list} | 3 (4 words) | none | = C-JC-LIST-ADD-SR. `{list}` is the list label |
| `prefs.criteria.list.empty` | Muted line in place of chips | List empty | None added. | 2 / 11 (3 words) | :718 by key | = C-JC-LIST-EMPTY |
| `prefs.criteria.list.techOff` | Muted line under Technologies | Both lists empty | With both lists empty, Eve doesn't skip postings for technology. | 10 / 64 (15 words) | :719 by key | = C-JC-TECH-OFF |
| `prefs.criteria.list.chipRemoveSr` | Chip remove accessible name | Always | Remove {entry} from {list} | 4 + entry / 64 (6 words + entry) | none | = C-JC-CHIP-REMOVE-SR |
| `prefs.criteria.list.liveAdded` | Polite live region | After add | Added {entry} to {list}. {n} of 20. | 6 + entry / 72 (10 words + entry) | none | = C-JC-LIVE-ADDED |
| `prefs.criteria.list.liveRemoved` | Polite live region | After remove | Removed {entry} from {list}. {n} of 20. | 6 + entry / 76 (10 words + entry) | none | = C-JC-LIVE-REMOVED |
| `prefs.criteria.error.empty` | Entry error | Add with blank input | Enter a name to add. | 5 / 20 (6 words) | none | = C-JC-ERR-EMPTY |
| `prefs.criteria.error.full` | Entry error | 21st entry | This list is full at 20 entries. Remove one to add another. | 12 / 59 (15 words) | none | = C-JC-ERR-FULL |
| `prefs.criteria.error.long` | Entry error | Over 40 characters | Use 40 characters or fewer for each entry. | 8 / 42 (10 words) | none | = C-JC-ERR-LONG |
| `prefs.criteria.error.chars` | Entry error | Disallowed character | Use only letters, digits, spaces and these symbols: . + # - / _ | 14 / 63 (15 words) | none | = C-JC-ERR-CHARS. No final full stop, on purpose: the list ends in "_" |
| `prefs.criteria.error.dup` | Entry error | Duplicate on add | Already in your list. | 4 / 21 (5 words) | none | = C-JC-ERR-DUP |
| `prefs.criteria.error.dupServer` | Chip error | Server duplicate | "{entry}" repeats another entry. Remove one to save. | 7 + entry / 84 (12 words + entry) | none | = C-JC-ERR-DUP-SERVER. Straight quotes around the entry |

#### Form-level save (B-PREF-3)

| Key (slot ID) | Screen/Component | State | Copy | Words / chars (limit) | Gherkin line quoting it | Notes |
|---|---|---|---|---|---|---|
| `prefs.save.help` | Line above the primary | Always, Settings and wizard | One save covers every section. It re-checks the jobs Eve already found against your saved keyword, role families and job criteria. It sends no applications. | 25 / 156 (25 words) | none | New. Replaces C-JC-SEC-DESC sentence 2. States the R6-3 effect before the press. Also shown to invitees, who have no found jobs yet; it describes the rule, not a count |
| `prefs.save.saving` | Primary label while busy | Saving | Saving… | 1 / 7 (2 words) | none | = C-JC-SAVING (built ellipsis character) |
| `prefs.save.applies` | Persistent line under the primary, line 1 | After a save (Settings) | Saved {date time}. Eve re-checked the jobs it already found. Jobs your changes let back in wait for their next check. | 24 / 128 (25 words, D25) | none | New. Line 1 of 2. `{date time}` as r4 `C-PREF-APPLIES` renders it ("23 Oct 2026, 14:05 WAT"). "Let back in" covers R6-3's return-to-waiting case (keyword cleared or family un-excluded); everything else stored data can settle is already settled |
| `prefs.save.appliesLater` | Persistent line under the primary, line 2 | After a save (Settings), always with line 1 | Eligibility changes, like pay or hours, apply from each job's next check. Queued jobs are checked again before they're sent; sent applications keep their results. | 25 / 162 (25 words, D25) | none | New key from the D25 split. Carries r4 AC 4.23 and r4 `C-PREF-APPLIES` promises. Render as a second paragraph under line 1. The designer named one slot; D25 authorizes the split, so no placement change beyond a second line |
| `prefs.save.error.network` | Alert above the primary | 5xx or network, Settings | Couldn't save your preferences. Nothing changed, and your edits are still here. Try again. Button: Try again | 14 / 90 + button (15 words) | :587 by key | New, C-JC-SAVE-ERR-NET form. Button label = r4 `C-WIZ-ERR-1` button. Wizard keeps `C-WIZ-ERR-1` and `C-WIZ-ERR-2` |
| `prefs.save.error.rateLimited` | Alert above the primary | 429 | Too many saves this minute. Nothing changed. Wait up to a minute, then save again. | 15 / 82 (15 words) | :262 by key | New. No button: the fix is to wait and the primary stays enabled. "Up to a minute" fits the 1 to 60 second wait in :241 |
| `prefs.save.error.api` | Alert above the primary | Other 4xx with a message | {error.message} | n/a | none | = C-JC-SAVE-ERR-API rule: verbatim for 4xx only, never a 5xx message |

#### Reviewed and revised slots

| Key (slot ID) | Screen/Component | State | Copy | Words / chars (limit) | Gherkin line quoting it | Notes |
|---|---|---|---|---|---|---|
| `C-PREF-CONFLICT` | Alert at top of the form + outline button | 409 `preferences_stale` | Your preferences changed in another tab. Reload to see the latest. Your edits here aren't saved. Button: Reload preferences | 16 / 96 + button (20 words + button) | job-preferences.feature:668, onboarding-wizard.feature:773 (both quote the text verbatim, updated for D30 in `1687917`); job-criteria-in-preferences.feature:302 by key | Changed (owner decision D30, applied in slice B1): adds "Your edits here aren't saved." The alert sits above edited fields that stay on screen, so the reader could believe they were saved; the retired `C-JC-CONFLICT` said the same. Implies no merge. Button "Reload preferences" unchanged |
| `C-PREF-SUM` | Error summary at form top | 1+ field errors | Fix {n} field(s) before saving: | 5 / 31 (r4) | job-preferences.feature:21 (header comment) | Unchanged r4 text. Link text is each field's label: "Minimum core Match", "Frameworks", "Technologies" for this group. For a chip error the link reads the list label and goes to the chip's remove button |
| `C-JC-EMPTY-BODY` | Ranked empty state | AC 6.3 holds | Skipped ones are on the Skipped by rules tab, each with its reason. Nothing was deleted. | 16 / 88 (18 words) | none (job-criteria-in-preferences.feature:332 asserts the title by key) | Changed: tab name per D17 (`postings.tabs.skipped`). Title `C-JC-EMPTY-TITLE` and action `C-JC-EMPTY-ACTION` "Change job criteria" unchanged; the action still goes to `/settings#job-criteria` (R6-AC16) |

#### Invitee variants, Stack posts (B-SP-1, slice C)

| Key (slot ID) | Screen/Component | State | Copy | Words / chars (limit) | Gherkin line quoting it | Notes |
|---|---|---|---|---|---|---|
| `C-SP-VERIFY-WHY-INVITEE` | Verification row text | Invitee, not verified | Eve reads no Alert feed until the person who runs your Eve records permitted use. Nothing is needed from you. Search links work now. | 24 / 132 (25 words) | :819 by key; :823 "names nobody" | New. Names nobody, no action (C33). Tells the reader nothing is needed, which the row's missing button would otherwise leave unclear |
| `C-SP-VERIFY-RECORD-INVITEE` | Verification row text | Invitee, verified | Verified {date} | 1 + date / 20 (4 words + date) | :820 by key "with the date only" | New. `{date}` via the built `formatWatDate`. No basis, no colon (D24). The API sends a null basis (:799) |
| `C-SP-POSTS-EMPTY-UNVERIFIED-BODY-INVITEE` | Posts empty state body | Invitee, not verified | Posts start once Eve can read Alert feeds. Nothing is needed from you. Search links work now. | 17 / 93 (18 words) | none | New. Title stays `C-SP-POSTS-EMPTY-UNVERIFIED-TITLE` "Posts start after verification". No action link |

#### Names in the Job Preferences form (permanent from slice B1; B2 keeps them)

Decided for B1-CW-1 and B1-CW-2 (`.runs/epic-0002-b1/reports/frontend-spec.md`). These are fixed lists, so the deck pins every value. Frontend renders exactly these strings and does not read display names from the browser at run time: `Intl.DisplayNames` output depends on the browser's CLDR version (CLDR 48 says "Türkiye"; older data says "Turkey"), and tests must not change with the browser.

**Country names (`prefs.country.name.{code}`).** The 30 codes in `SUPPORTED_COUNTRIES` (`packages/contracts/src/preferences.ts`). Text equals the CLDR 48 English short name, except `TR`. The api's place list, the migrated owner preferences, and the Gherkin all say "Turkey" (`apps/api/src/discovery/rules/locations.ts:2,7`; migration-and-operator-bootstrap.feature:513; eligibility-under-job-preferences.feature:113), so the form says "Turkey" too. Options sort by name in English. Chip remove names use the same text (`Remove {country}`).

| Code | Name | Code | Name | Code | Name | Code | Name |
|---|---|---|---|---|---|---|---|
| AE | United Arab Emirates | CA | Canada | CH | Switzerland | DE | Germany |
| DK | Denmark | EG | Egypt | ES | Spain | FR | France |
| GB | United Kingdom | GH | Ghana | IE | Ireland | IN | India |
| JO | Jordan | KE | Kenya | LB | Lebanon | NG | Nigeria |
| NL | Netherlands | NO | Norway | OM | Oman | PK | Pakistan |
| PL | Poland | PT | Portugal | QA | Qatar | SA | Saudi Arabia |
| SE | Sweden | SG | Singapore | TH | Thailand | TR | Turkey |
| US | United States | ZA | South Africa | | | | |

**Currency names (`prefs.currency.name.{code}`).** The 20 codes in `PAY_CURRENCIES`, in that order (USD, EUR, then by code). Each option renders as "{code}, {name}" (design-spec.r4.md F4 step 10; job-preferences.feature:312 "EUR, Euro"). Names equal CLDR 48 English.

| Code | Name | Code | Name | Code | Name | Code | Name |
|---|---|---|---|---|---|---|---|
| USD | US Dollar | EUR | Euro | AUD | Australian Dollar | BRL | Brazilian Real |
| CAD | Canadian Dollar | CHF | Swiss Franc | CZK | Czech Koruna | DKK | Danish Krone |
| GBP | British Pound | ILS | Israeli New Shekel | INR | Indian Rupee | JPY | Japanese Yen |
| MXN | Mexican Peso | NOK | Norwegian Krone | NZD | New Zealand Dollar | PLN | Polish Zloty |
| SEK | Swedish Krona | SGD | Singapore Dollar | TRY | Turkish Lira | ZAR | South African Rand |

**Region labels (`prefs.region.{key}`).** The 12 keys in `regionKeySchema`. Each label is the first name the PRD's region table gives that region (`prd.r4.md:204-213`: "EU / European Union" gives EU, "APAC / Asia-Pacific" gives APAC, "US / USA / United States" gives US). They fill `{region list}` in `C-PREF-REGIONS`, joined with ", " in the order the API sends `matchedRegions`. The design spec's example "Africa, EMEA" (design-spec.r4.md:939) matches.

| Key | Label | Key | Label | Key | Label | Key | Label |
|---|---|---|---|---|---|---|---|
| `africa` | Africa | `emea` | EMEA | `europe` | Europe | `eu` | EU |
| `middle_east` | Middle East | `north_america` | North America | `americas` | Americas | `latam` | LATAM |
| `apac` | APAC | `asia` | Asia | `uk` | UK | `us` | US |

**Currency select names (DP-B1-05).** Each pay group has an amount input and a currency select. Both used to take the group label (`C-PREF-9`, `C-PREF-10`), so the error summary showed two links with the same name and different targets (WCAG 2.4.4). The currency selects now have their own names. The design spec gives no slot for them (design-spec.r4.md:809 S4b, :925-926 `C-PREF-9` and `C-PREF-10`, :1265 error summary). These keys are permanent, and B2 keeps them.

| Key (slot ID) | Screen/Component | State | Copy | Words / chars | Notes |
|---|---|---|---|---|---|
| `prefs.pay.floor.currencyLabel` | Pay floor currency select: accessible name and error-summary link text | Always; link when the currency is invalid | Currency for lowest pay you'll accept | 6 / 37 | Visually hidden `<label>` (or `aria-label`). The amount input keeps `C-PREF-9` "Lowest pay you'll accept (gross)" as its name and link text. The error under the select stays "Choose a currency." |
| `prefs.pay.preferred.currencyLabel` | Preferred pay currency select: accessible name and error-summary link text | Always; link when the currency is invalid | Currency for pay you'd like | 5 / 27 | Same pattern. The amount input keeps `C-PREF-10` "Pay you'd like (net)" |

Wording rule: "Currency for" plus the pay label without its gross or net suffix. The suffix belongs to the amount, not to the currency. The two names differ from each other and from both amount labels, so every summary link is unique.

**Role family labels (`postings.family.{key}`).** EPIC-0006 `copy-deck.r1.md:75-87` and the built `roleFamilyLabel` (`apps/web/src/entities/job-posting/model/copy.ts:136-150`) win over the nine labels in `copy-deck.r4.md` (glossary line 33) and the slice 8 deck. EPIC-0006 renamed two families on purpose ("Was "DevOps and platform"", "Was "People management""), and no r6 document changes them back. The tier control lists all 13 families in this order, which is the `roleFamilySchema` order:

| Key | Label |
|---|---|
| `senior_frontend` | Frontend |
| `technical_lead` | Hands-on technical lead |
| `fullstack` | Fullstack |
| `product_engineering` | Product engineering |
| `software_engineering` | Software engineering |
| `backend` | Backend |
| `mobile` | Mobile |
| `platform_engineering` | Platform engineering |
| `devops_platform` | DevOps and SRE |
| `people_management` | Engineering management |
| `data_ml` | Data and ML |
| `solutions_customer` | Solutions and customer engineering |
| `other` | Other |

`senior_frontend` keeps "Frontend" (D16), which both decks already say. The r4 glossary row "Family labels" is superseded by this table. `C-PREF-11` and `prefs.families.help` are unchanged. "DevOps and platform" and "People management" appear in no r6 deck string. They remain only in `copy-deck.r4.md:33` (superseded here) and in EPIC-0006's own history notes ("Was ..."). The design spec r4 names no family label beyond `senior_frontend`, but it counts "9 rows" (design-spec.r4.md:6, :171, :810, :1364, :1401). The build and this table have 13. That is a layout count for the Designer, not copy.

#### Eligibility rules seniority and employment type (owner decision D44, permanent from slice B1)

D44 switches on two Eligibility rules in B1. `ruleNameSchema` gains `seniority` and `employment_type` after `industry` (contract v1.23.0, contracts commit `9047bb8`), so the Eligibility panel, the "Unverified: {rule}" badges and the "Excluded: violated {rule} rule." line can name them. Meaning: `eligibility-under-job-preferences.feature:441-495` (PRD r4 AC 5.12, 5.13). Seniority reads the levels the job title states against the Job preferences "Seniority levels" (`C-PREF-12`). Employment type reads the posting's extracted employment type against "Employment types" (`C-PREF-13`). With every level or type accepted, the rule is Not applicable and adds no label. These keys are permanent; B2 keeps them.

Keys use the web map names in `apps/web/src/entities/job-posting/model/copy.ts` (`jobPostingCopy`). The panel shows each rule's label, the result badge (`resultLabel`, unchanged) and one line: the stored quote, or "The posting doesn't say." when the quote is null. For the two new rules the quote is often null for a reason other than silence, so each gets the explicit lines below in the shape of `sponsorshipNotApplicable` (`C-ELIG-1`).

| Key (web map) | Where | State | Copy | Words / chars | Gherkin | Notes |
|---|---|---|---|---|---|---|
| `ruleLabel.seniority` | Eligibility panel row label; sample result `{rule}` | Always | Seniority | 1 / 9 | :448 "the seniority rule" | Same casing as the five built labels |
| `ruleLabel.employment_type` | Eligibility panel row label; sample result `{rule}` | Always | Employment type | 2 / 15 | :480 "the employment type rule" | |
| `ruleInlineLabel.{rule}` (new map, all seven) | `{rule}` inside "Unverified: {rule}" and "Excluded: violated {rule} rule." | Always | location, sponsorship, pay, hours, industry, seniority, employment type | 1 to 2 words | :464 "Unverified: seniority"; :495 "Unverified: employment type" | New. The built `unverified(rule)` and `skip.violated(detail)` print the raw key, which gives "employment_type". Map the key through this table. The first five equal their keys, so no built string changes. Badges then read "Unverified: seniority" and "Unverified: employment type"; skip lines read "Excluded: violated seniority rule." and "Excluded: violated employment type rule." |
| `seniorityNotApplicable` | Seniority row line | `not_applicable` (every level accepted) | You accept every seniority level, so this doesn't apply. | 9 / 56 | :463 | Replaces "The posting doesn't say.", which would be wrong here |
| `seniorityNoLevel` | Seniority row line | `unverified` (title states no level) | The job title doesn't state a level. | 7 / 36 | :455 ("Backend Engineer" is Unverified) | The rule reads the title only, so this is more exact than "The posting doesn't say." Met and violated show the title as the quote, as stored |
| `employmentTypeNotApplicable` | Employment type row line | `not_applicable` (every type accepted) | You accept every employment type, so this doesn't apply. | 9 / 56 | :494 | |
| `employmentTypeStated` | Employment type row line | `met` or `violated` (type stated, quote null) | Stated in the posting: {type}. | 4 + type / 46 at "Independent contractor" | :484-486 | `{type}` is the built `employmentTypeLabel` ("Direct employment", "Employer of record", "Independent contractor"), the same names the detail page and the E1 email use. Unverified keeps the built "The posting doesn't say." |

Badge tone and icon follow the built `RuleResultBadge`; nothing new. Results stored before B1 have five rules, so a panel shows five or seven rows. No copy names the missing two.

Backend note, not a web key: the api builds the same two strings from raw keys. They are the daily summary short form (`notification-sender.ts:28`, "violated {detail} rule") and the E1 "Unverified:" line (`email-content.ts:130`). Both would print "employment_type". They should use the same inline names: "violated employment type rule", "Unverified: seniority, employment type".

#### B1 interim (slice B1 only; B2 reverses)

Slice B1 ships Job Preferences in the rules before the fold (architecture.r6.md "Slice split", lines 25 to 28). Job criteria keeps its own Settings section and its own save until B2, and a B1 save re-decides only the keyword and family steps. The rows below make the copy state what B1 does. B2 restores the r6 text, so the r6 end state above is unchanged.

Changed for B1:

| Key (slot ID) | Screen/Component | State | B1 copy | Words / chars (limit) | B2 action | Reason |
|---|---|---|---|---|---|---|
| `prefs.save.help` | Line above the primary | Always, Settings and wizard | Saving re-checks the jobs Eve already found against your saved keyword and role families. It sends no applications. | 18 / 115 (25 words, design-spec.r6.md:329) | B1 only; B2 restores the r6 text | The r6 text says "One save covers every section" and names job criteria. In B1 neither is true: Job criteria has its own save, and the B1 save re-decides steps 2 and 3 only (architecture.r6.md:25, :162) |
| `C-PREF-APPLIES` | Line under save (r4) | After a save | Retired in B1. Settings shows `prefs.save.applies` and `prefs.save.appliesLater` from B1 | n/a | Stays retired | "Changes apply to the next check" is false once a B1 save skips by keyword and family at once (R6-3, R6-AC10 [B1, B2]). The two r6 lines already describe B1: keyword and family settle now, Eligibility waits |
| `C-JC-EMPTY-BODY` | Ranked empty state | AC 6.3 holds | Skipped ones are on the Skipped by rules tab, each with its reason. Nothing was deleted. | 16 / 88 (18 words) | Unchanged in B2 (text above is the r6 text, moved earlier) | B1 renames the tab to "Skipped by rules" (`postings.tabs.skipped`, D17), so the built text would name a tab that no longer exists |

`prefs.save.applies` in B1: its text ("Eve re-checked the jobs it already found. Jobs your changes let back in wait for their next check.") is true in B1 as written, because a B1 save re-checks keyword and family and returns un-skipped postings to waiting. It ships unchanged.

New keys for strings the design spec already words (B1 and later, kept by B2):

| Key (slot ID) | Screen/Component | State | Copy | Words / chars | Spec source | Notes |
|---|---|---|---|---|---|---|
| `prefs.settings.title` | Settings section heading (h2, `#preferences`) | Always, Settings | Job preferences | 2 / 15 | design-spec.r4.md:160; design-spec.r6.md:53, :199, :253 | Same words as `C-WIZ-S3-T` title |
| `prefs.section.locationHours` | Form section heading | Always | Location and hours | 3 / 18 | design-spec.r4.md:807; design-spec.r6.md:250 | |
| `prefs.section.workArrangement` | Form section heading | Always | Work arrangement | 2 / 16 | design-spec.r4.md:807; design-spec.r6.md:250 | Same words as the `C-PREF-5` label |
| `prefs.section.exclusions` | Form section heading | Always | Exclusions | 1 / 10 | design-spec.r4.md:807; design-spec.r6.md:250 | |
| `prefs.section.pay` | Form section heading | Always | Pay | 1 / 3 | design-spec.r4.md:807; design-spec.r6.md:250 | |
| `prefs.section.seniorityEmployment` | Form section heading | Always | Seniority and employment | 3 / 24 | design-spec.r4.md:807; design-spec.r6.md:250 | |
| `prefs.section.dailyCap` | Form section heading | Always | Daily cap | 2 / 9 | design-spec.r4.md:807; design-spec.r6.md:250 | |
| `prefs.section.documentEmphasis` | Form section heading | Always | Document emphasis | 2 / 17 | design-spec.r4.md:807; design-spec.r6.md:250 | "Role families" is `prefs.families.title`; "Job criteria" is `prefs.criteria.title` (B2) |
| `prefs.save.primary.settings` | Form primary | Settings | Save preferences | 2 / 16 | design-spec.r4.md:160, :600, :807 | Disabled until a field changes (r4 F4 step 1). Busy label `prefs.save.saving` |
| `prefs.save.primary.wizard` | Form primary | Wizard step 3 | Save and continue | 3 / 17 | design-spec.r4.md:145 (F3 table), :600, :807 | |
| `prefs.pay.period.month` | Pay period toggle option | Always | Month | 1 / 5 | design-spec.r4.md:809 | |
| `prefs.pay.period.year` | Pay period toggle option | Always | Year | 1 / 4 | design-spec.r4.md:809 | |
| `prefs.pay.suffix.gross` | Pay floor suffix label | Always | gross | 1 / 5 | design-spec.r4.md:809 | Lowercase, as the spec writes it; matches "(gross)" in `C-PREF-9` |
| `prefs.pay.suffix.net` | Preferred pay suffix label | Always | net | 1 / 3 | design-spec.r4.md:809 | Matches "(net)" in `C-PREF-10` |
| `prefs.cap.optionSr` | Daily cap radio accessible name | Always | {n} per day | 3 / 9 at "5 per day" | design-spec.r4.md:1388 | `{n}` is 1 to 5. Visible segment shows the digit only |
| `prefs.themes.count` | Theme input counter | Always | {n}/60 | 5 chars at "60/60" | design-spec.r4.md:819 | Visual counter; the 60-character error is `C-PREF-15` |

Word limits: the design spec gives no word budget for these labels beyond its own wording, which is used verbatim. The one slotted string, `prefs.save.help`, is 18 of 25 words.

B1 interim Settings (design-spec.r6.md "B1 interim Settings", Designer commit `498caad`). Between B1 and B2, Settings shows Job preferences, then Job criteria, then Contact details, then Monthly cost. The two family controls stay, and each is named for what it does. Job criteria checkboxes decide whether a family appears on the board at all. Job preferences tiers set ranking, and Excluded skips the family. A family is worked on only when it is selected on the board and not Excluded. Every key below is B1 only; B2 removes it, together with the Job criteria section.

| Key (slot ID) | Screen/Component | State | Copy | Words / chars (limit) | Replaces in B1 | Status |
|---|---|---|---|---|---|---|
| `settings.jc.b1.families.legend` | Job criteria, checkbox group legend | Always | Families on your board | 4 / 22 (4 words) | EPIC-0006 `jobCriteria.families.legend` "Role families" | B1 only; B2 removes |
| `settings.jc.b1.families.help` | Job criteria, group help | Always | Unselected families are hidden and get no AI check. Select one again and its postings return unchanged. Job preferences ranks or excludes visible families. | 24 / 155 (25 words) | EPIC-0006 `jobCriteria.families.help` | B1 only; B2 removes. First two sentences keep the built help's meaning; the third points to the tiers |
| `settings.jc.b1.families.prefsLink` | Job criteria, link under the help, to `#preferences` | Always | Go to Job preferences | 4 / 21 (4 words) | none (new) | B1 only; B2 removes. Link text names the destination, unique on the page |
| `settings.jc.b1.seniority.legend` | Job criteria, radio group legend | Always | Entry-level roles on your board | 5 / 31 (5 words) | EPIC-0006 `jobCriteria.seniority.legend` "Seniority" | B1 only; B2 removes. Options "Show all levels" and "Hide intern, junior, graduate and entry-level roles" stay as built |
| `settings.jc.b1.saveScope` | Job criteria, muted line above the button | Always | This saves Job criteria only. Job preferences has its own save. | 11 / 63 (12 words) | none (new) | B1 only; B2 removes |
| `settings.jc.b1.save` | Job criteria, primary button | Always | Save job criteria | 3 / 17 (3 words) | `C-JC-SAVE` "Save changes" | B1 only; B2 removes. Busy label stays `C-JC-SAVING` "Saving…" |
| `settings.jc.b1.saved` | Toast | After a Job criteria save | Job criteria saved. | 3 / 19 (4 words) | `C-JC-SAVED` "Saved." | B1 only; B2 removes |
| `prefs.families.b1.hiddenTag` | Job preferences, tier row status badge (outline, `EyeOff`) | Family not selected on the board | Hidden | 1 / 6 (1 word) | none (new) | B1 only; B2 removes. Read as part of the row's group name ("Mobile, Hidden") |
| `prefs.families.b1.hiddenNote` | Job preferences, muted line under the tier list | 1 or more families hidden | {n, plural, one {1 family is hidden by Job criteria, so its tier has no effect until you select it there.} other {{n} families are hidden by Job criteria, so their tier has no effect until you select them there.}} | 18 / 97 at "13 families" (20 words) | none (new) | B1 only; B2 removes. ICU plural, one key. Absent when none are hidden |
| `prefs.families.b1.criteriaLink` | Job preferences, link after the note, to `#job-criteria` | With the note | Go to Job criteria | 4 / 18 (4 words) | none (new) | B1 only; B2 removes |

`prefs.save.help` review (design-spec.r6.md B1 decision 4): Settings now shows two other saves, so in Settings the B1 text adds a first sentence saying it saves this section only. The wizard shows no other form, so it keeps the 18-word B1 text above.

| Key (slot ID) | Screen/Component | State | Copy | Words / chars (limit) | Status |
|---|---|---|---|---|---|
| `prefs.save.help` (Settings, B1) | Line above "Save preferences" | Always, Settings | This saves Job preferences only. It re-checks the jobs Eve already found against your saved keyword and role families. It sends no applications. | 23 / 144 (25 words, design-spec.r6.md:329) | B1 only; B2 restores the r6 text |
| `prefs.save.help` (wizard, B1) | Line above "Save and continue" | Always, wizard step 3 | Saving re-checks the jobs Eve already found against your saved keyword and role families. It sends no applications. | 18 / 115 (25 words) | B1 only; B2 restores the r6 text (unchanged from the row above) |

Retired in B1 with the Location and work authorization section (design-spec.r6.md "B1 interim Settings", decision 3). Job preferences owns country, work authorization and sponsorship from B1. B2 does not restore any of these keys: the r6 end state has no such section (design-spec.r6.md F23 step 1, B1 amendment).

| Key or ID | Built text | Source | Status |
|---|---|---|---|
| `settings.workAuth.title` (unkeyed section title) | Location and work authorization | `work-authorization-form.tsx:60` | Retired in B1; B2 does not restore |
| `settings.workAuth.label` (unkeyed field label) | Work authorization | `work-authorization-form.tsx:67` | Retired in B1; B2 does not restore |
| `C-SET-1` | Location and work authorization questions are answered truthfully from these settings. Sponsorship need is always answered Yes. | EPIC-0001 design-spec.r4.md:1191 | Retired in B1; B2 does not restore. Untrue after B1's classifier conversion |
| `settings.workAuth.sponsorshipLine` (unkeyed) | Sponsorship need: always answered Yes | `work-authorization-form.tsx:15`; EPIC-0001 design-spec.r4.md:560 | Retired in B1; B2 does not restore |
| `C-VAL-SET-1` | Enter where you're authorized to work, for example "none outside Nigeria". | EPIC-0001 design-spec.r4.md:1192 | Retired in B1; B2 does not restore |
| `C-VAL-SET-2` | Keep it under 200 characters. | EPIC-0001 design-spec.r4.md:1193 | Retired in B1; B2 does not restore |
| Section "Save changes" and busy "Saving…" | Save changes / Saving… | `work-authorization-form.tsx:81` | Retired in B1 with the section only. Contact details keeps its own "Save changes" |

`C-SET-2` to `C-SET-6` and `C-VAL-SET-3` to `C-VAL-SET-5` (hours help and Contact details) are not affected.

Gherkin and built tests that quote the replaced Job criteria strings (see Conflicts, BLOCKER[gherkin] B1-SET-1): EPIC-0006 `target-families-and-seniority-settings.feature` quotes "Role families", "Seniority", "Save changes" and "Saved." (lines 5, 13, 33 to 331, 11 scenarios); EPIC-0006 `settings-apply-to-stored-postings.feature` and `per-candidate-tenancy.feature` quote "Saved." or "Save changes"; EPIC-0004 `job-criteria-settings.feature` and `re-decision-on-save.feature` quote "Save changes" and "Saved." (19 lines). Built tests that must change in B1: `apps/web/src/app/__tests__/job-criteria-settings.test.tsx` (lines 66, 103 to 259), `role-families-settings.test.tsx:34, 38, 45, 69-72`, `role-relevance-settings.epic-0006.test.tsx:25, 26, 33, 72`, `settings-save-focus.test.tsx:28, 67-110` (Location and work authorization region and its save), `approved-answers.test.tsx:494-500` (work authorization field and `C-SET-1`), and `sample-criteria-note.test.tsx:365-366` (Job criteria save and toast).

#### Counts

Design-spec r6 copy slots: 39 (including `prefs.save.appliesLater`, which the design now lists). Filled: 39. Keys in this addendum: 39. PENDING: 0. Proposals for the owner: 0 (D30 adopted the `C-PREF-CONFLICT` sentence).

B1 interim: 1 key with B1-only text (`prefs.save.help`, B2 restores r6), 1 key retired from B1 (`C-PREF-APPLIES`), 1 key moved to B1 (`C-JC-EMPTY-BODY`, r6 text), and 16 new keys for spec-worded strings. Keys in this addendum including the interim section: 55 (39 + 16 new). Names section (B1-CW-1, B1-CW-2): 4 key groups, `prefs.country.name.*` (30), `prefs.currency.name.*` (20), `prefs.region.*` (12) and `postings.family.*` (13, carried from EPIC-0006 r1; 4 of them new to this epic's decks), plus 2 currency select names (DP-B1-05). B1 interim Settings (`498caad` slots): 10 new B1-only keys, a Settings variant of `prefs.save.help` (B1 only), and 7 retired Location and work authorization strings (not restored by B2). D44 Eligibility rules (r6, permanent): 2 rule labels, 1 new inline-name map (7 values), 4 row lines.

Carried byte-equal: 24 group and save keys (`C-JC-*` under `prefs.criteria.*` and `prefs.save.*`), plus `C-PREF-SUM`. Changed: `prefs.criteria.help`, `prefs.criteria.frameworks.help`, `C-JC-EMPTY-BODY`, `C-PREF-CONFLICT` (D30). New: `prefs.save.help`, `prefs.save.applies`, `prefs.save.appliesLater`, `prefs.save.error.network`, `prefs.save.error.rateLimited`, three invitee keys.

#### Keys removed with the standalone Job criteria section

| Key | Built text | Replaced by |
|---|---|---|
| `C-JC-SEC-DESC` | Eve ranks an eligible posting only if it meets these criteria. Saving re-checks the postings Eve already found. | `prefs.criteria.help` and `prefs.save.help` |
| `C-JC-SAVE` | Save changes | The form primary, "Save preferences" or "Save and continue" (r4) |
| `C-JC-SAVING` | Saving… | `prefs.save.saving` (same text) |
| `C-JC-SAVED` | Saved. | `C-PREF-SAVED` toast (r4) |
| `C-JC-SAVE-ERR-NET` | Couldn't save your job criteria. Nothing changed. Try again. | `prefs.save.error.network` |
| `C-JC-SAVE-ERR-API` | {error.message} | `prefs.save.error.api` (same rule) |
| `C-JC-CONFLICT` | Job criteria changed elsewhere. Reload to see the saved values. Your edits here aren't saved. | `C-PREF-CONFLICT` |
| `C-JC-CONFLICT-ACTION` | Reload job criteria | `C-PREF-CONFLICT` button "Reload preferences" |
| `C-PREF-APPLIES` | Saved {date time}. Changes apply to the next check. Queued jobs are checked again before they're sent; sent applications keep their results. | `prefs.save.applies` and `prefs.save.appliesLater` |

Every other `C-JC-*` key the group uses lives on under its `prefs.criteria.*` key with the same text. `C-JC-ROW-NOTCHECKED`, `C-JC-TECH-*`, `C-JC-EMPTY-TITLE` and `C-JC-EMPTY-ACTION` stay as built. `C-SP-VERIFY-WHY`, `C-SP-VERIFY-RECORD` and `C-SP-POSTS-EMPTY-UNVERIFIED-BODY` stay for the Operator.

### Launch copy

**Not in scope.**

### Accessibility text

| Element | Accessible text | Source key | Notes |
|---|---|---|---|
| Job criteria region and h2 | Job criteria | `prefs.criteria.title` | Focus target for `#job-criteria` |
| Match input | Minimum core Match | `prefs.criteria.match.label` | `aria-describedby` help, plus error when invalid. The "%" addon is decorative to SR; the help says "Percent" |
| Add buttons | Add to Frameworks / Add to Technologies | `prefs.criteria.list.addSr` | |
| Chip remove buttons | Remove {entry} from {list} | `prefs.criteria.list.chipRemoveSr` | |
| Chip live region | Added / Removed strings | `prefs.criteria.list.liveAdded`, `.liveRemoved` | Polite |
| Save alert | Its text | `prefs.save.error.*` | Receives focus |
| Pay floor currency select | Currency for lowest pay you'll accept | `prefs.pay.floor.currencyLabel` | Also its error-summary link text |
| Preferred pay currency select | Currency for pay you'd like | `prefs.pay.preferred.currencyLabel` | Also its error-summary link text |
| Invitee verification badge | Not verified / Verified | `C-SP-VERIFY-NONE`, `C-SP-VERIFY-DONE` | Icon decorative |

### Conflicts

- RESOLVED: BLOCKER[designer] `prefs.criteria.list.count` budget. design-spec.r6.md allows 8 chars; "20 of 20" is 8.
- RESOLVED: BLOCKER[designer] (informational, D25) split of the after-save line. design-spec.r6.md now lists `prefs.save.applies` and `prefs.save.appliesLater` as two paragraphs.
- BLOCKER[gherkin] B1-SET-1 (open, B1): B1 interim Settings renames four built Job criteria strings that EPIC-0004 and EPIC-0006 Gherkin quote: legend "Role families" becomes "Families on your board", legend "Seniority" becomes "Entry-level roles on your board", button "Save changes" becomes "Save job criteria", and toast "Saved." becomes "Job criteria saved.". Files: EPIC-0006 `target-families-and-seniority-settings.feature` (11 scenarios), `settings-apply-to-stored-postings.feature`, `per-candidate-tenancy.feature`; EPIC-0004 `job-criteria-settings.feature`, `re-decision-on-save.feature`. Proposed: `@slice-B1` overrides in EPIC-0002 that quote the new text. The old scenarios then hold before B1 only. The Designer's open BLOCKER[gherkin-spec-writer] in design-spec.r6.md covers the order and the removed section, and this adds the strings. Reason for the change: the Designer requires unique save names on one page (WCAG 2.4.6) and legends that do not read as a second "Role families" control (DP-B1-01).
- RESOLVED: BLOCKER[gherkin] `C-PREF-CONFLICT` wording. r6 (review F-R6-05) kept the r4 text and moved the added sentence to Proposals for the owner. Owner decision D30 then adopted it: the key now ends "Your edits here aren't saved.", and Gherkin commit `1687917` updated job-preferences.feature:668 and onboarding-wizard.feature:773 to quote the new text.

### Proposals for the owner

- None open. DECIDED (D30, applied in slice B1): `C-PREF-CONFLICT` adds the third sentence "Your edits here aren't saved." Final text: "Your preferences changed in another tab. Reload to see the latest. Your edits here aren't saved." 16 words, 96 chars, within the 20-word slot in design-spec.r6.md. Button "Reload preferences" unchanged.

### Blockers

- None open. The three Conflicts above are resolved.
- D24 is already met: the API returns a null basis to non-Operators (job-criteria-in-preferences.feature:796), and no invitee string names a person or shows the basis.
- Note for Frontend and QA, not a blocker. Must change in slice B1 (tab rename and `C-JC-EMPTY-BODY`): `apps/web/src/entities/job-posting/model/copy.ts:6` (tabs), `:92` (`postings.rankedEmpty.text`), `:111` (`emptyBody`); tests asserting "Skipped and excluded" or the old body: `job-criteria-postings.test.tsx:51-55, 79, 150, 235, 308, 605`, `job-postings.test.tsx:42, 62`, `postings-paging-filter.test.tsx:412`, `check-again.test.tsx:235, 238`, `job-criteria-settings.test.tsx:288`, `role-relevance-board.test.tsx:148`, `role-relevance-board.epic-0006.test.tsx:33, 196` (all under `apps/web/src/app/__tests__/`). Must change in slice B2: `job-criteria-settings.test.tsx` and `use-save-job-criteria.test.ts` (old save error and "Reload job criteria"), and any B1 test asserting the B1 `prefs.save.help` text. Slice C: `stack-posts-alert-feeds.test.tsx:64` keeps the Operator body; add the invitee variant.

### TL;DR for downstream agents

Frontend: the deck is `copy-deck.r6.md`, an addendum to `copy-deck.r4.md`; keys are authoritative. The Job criteria group reuses the built `C-JC-*` strings byte-equal under `prefs.criteria.*`, except two help lines that now say what each rule reads: the group help ends "The keyword above checks only the job title.", and the Frameworks help says entries count "anywhere in the posting, not just the title." The save footer gets `prefs.save.help` above the primary and, after a Settings save, two lines under it (`prefs.save.applies` with the timestamp, then `prefs.save.appliesLater`). New alerts: `prefs.save.error.network` (with "Try again") and `prefs.save.error.rateLimited` (no button). `C-JC-EMPTY-BODY` now names "Skipped by rules". Invitees on Stack posts get a no-button line, a date-only verified line, and a link-free empty body. Nine keys retire with the old section, including `C-PREF-APPLIES`. Nothing pending. The counter keeps "{n} of 20" (8-char budget). `C-PREF-CONFLICT` now reads "Your preferences changed in another tab. Reload to see the latest. Your edits here aren't saved." (D30, built in slice B1); the button stays "Reload preferences". Slice B1 builds from the "B1 interim" section: `prefs.save.help` uses a B1-only text without job criteria (B2 restores the r6 text), `C-PREF-APPLIES` retires in B1, the r6 `C-JC-EMPTY-BODY` ships in B1 with the tab rename, and 16 new keys cover section headings, the Settings heading, both primaries, pay period and suffix, the daily cap radio names and the theme counter, worded as the design spec words them. Country, currency and region names, and the 13 role family labels, are pinned in "Names in the Job Preferences form": build from those tables, not from `Intl.DisplayNames`; `TR` is "Turkey"; the families use the built EPIC-0006 labels ("DevOps and SRE", "Engineering management"). The currency selects are named "Currency for lowest pay you'll accept" and "Currency for pay you'd like" (also their error-summary link text, DP-B1-05). B1 interim Settings: Job criteria uses "Families on your board", "Entry-level roles on your board", "Save job criteria" and the toast "Job criteria saved.", and the tiers show a "Hidden" badge and note for families the board hides; all B1 only. Location and work authorization copy is retired in B1 and does not return in B2. BLOCKER[gherkin] B1-SET-1 is open for the EPIC-0004 and EPIC-0006 scenarios that quote the old Job criteria strings. D44: the Eligibility panel gains "Seniority" and "Employment type" rows with their own lines for Not applicable, no stated level, and the stated type. "{rule}" in badges and skip lines uses `ruleInlineLabel` ("employment type", never "employment_type").

Gherkin: apart from `C-PREF-CONFLICT` (below), no scenario quotes a changed string; job-criteria-in-preferences.feature references copy by key, and its three quoted labels are unchanged. `C-PREF-CONFLICT` changed under D30; job-preferences.feature:668 and onboarding-wizard.feature:773 quote the new text (Gherkin commit `1687917`). No other quoted string changed.

##### Addendum: Countries to search (D22, FEAT-0007 D20, 2026-12-02)

| Key | Slot | Text | Notes |
|---|---|---|---|
| `prefs.searchCountries.label` | Field label | Countries to search | New list, above "Countries you won't relocate to". |
| `prefs.searchCountries.help` | Field help | Eve adds these countries and their main cities to the hiring search links. Leave empty to search everywhere. | States that only the links change. |
| `prefs.searchCountries.error` | Field error | Choose a supported country. | Same problem as every other country list. |
