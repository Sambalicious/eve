# EPIC-0002 copy deck r4: multi-user onboarding, slices B to G

Copywriter, revision round 4. This is the first EPIC-0002 copy deck; earlier rounds kept copy inside the design spec. It holds every copy slot `design-spec.r4.md` defines for slices B to G. Inputs: `prd.r4.md` and `architecture.r4.md` (with D15; (r4, D16, D17) and the owner's decisions of 21:20Z), `design-spec.r4.md` ("Copy slots (r4)", "Exact copy", F15, "Email templates (r2)"), the EPIC-0002 Gherkin, EPIC-0001 `copy-deck-slice-08-postings-paging-filter.r1.md`, EPIC-0003 `copy-deck.r2.md` (branch `feat/epic-0003-landing`, `cfaaf00`), `CONTEXT.md`, `DESIGN.md`, and the built strings in `apps/web/src/entities/job-posting/model/copy.ts`.

How to read it:
- "New and changed slots (r4)" holds full strings. Frontend and Backend build from these keys.
- "Unchanged slots by reference" lists every r3 ID the spec still uses. Their exact text stays in `design-spec.r4.md`, copied word for word from r3, so each string has one source. They are not repeated here.
- Where a new key reuses an existing string, the Copy column says "= {ID}:" followed by the text.

### Voice and tone

Eve's voice from EPIC-0001 r4 and the slice 8 deck. This deck adds nothing to it.

| Adjective | Do | Don't |
|---|---|---|
| Plain | "Ask the person who invited you to finish setup." | "Please contact your administrator to complete configuration." |
| Exact | "Skipped: Mobile is an excluded role family." | "This job didn't fit your preferences." |
| Calm | "This has no letters or numbers to match, so no keyword rule applies." | "Invalid keyword!" |

Tone by context:
- Success: no praise. The toast says what was saved; the persistent line says what happens next.
- Error: cause, then the fix. No blame.
- Empty or locked: why, and whether anything is needed from the reader. When nothing is, say so.
- Destructive confirmation: what is lost, then whether it can be undone. Unchanged from r3.

Rules: sentence case, straight quotes and apostrophes, no exclamation marks, no em dashes, no "please". Contractions are fine. Numbers in digits. An invitee or signed-out visitor never sees the Operator's name or email (C33, EPIC-0003 AC 11.22). The role is "the person who runs your Eve", or "the person who invited you" in onboarding step 2, before the invitee has seen Eve run.

### Glossary

| Term | Use | Avoid | Notes |
|---|---|---|---|
| Role family | "Role family", "role families" mid-sentence | role type, category, department, role filter | `CONTEXT.md` |
| Family labels | The nine `postings.family.*` labels: Frontend, Hands-on technical lead, Fullstack, Product engineering, Backend, Mobile, DevOps and platform, People management, Other | "Senior frontend" from slice B | (r4, D16) `senior_frontend` is labelled "Frontend" from slice B; the key is unchanged. A1 still shows "Senior frontend" |
| Tier 1, Tier 2, Tier 3 | Tier values | priority, level | Rank order, which is also submission order |
| Excluded (family) | The fourth tier value; "Excluded families" as the tab name | hidden, blocked, turned off, disabled | (r4, D17) Postings in an excluded family are on the Excluded families tab only |
| Skipped by rules | (r4, D17) The tab for postings a rule skipped: pre-filter, Eligibility, Match, saved keyword | Skipped and excluded, Rejected | `tab=skipped` keeps its URL value |
| Saved keyword | "your saved keyword" in reasons; "Job title must contain" as the field label | filter, search, saved filter, keyword filter | It limits submission (D15). Never call it a filter |
| Skipped | Status for both new reasons | rejected, filtered out; "excluded" for the keyword | Built Skipped badge |
| Job preferences | "job preferences" in sentences | settings, filters, profile | `CONTEXT.md` "Job Preferences" |
| The person who runs your Eve | The Operator, as an invitee reads it | the admin, the owner, the Operator, a name or email | "The person who invited you" only in onboarding step 2 |
| Close | Accessible name of every overlay close button | Dismiss, Done, X | Matches slice 8 and the shared dialogs |

### Copy deck

#### New and changed slots (r4)

Char limits count the longest real rendering. Changed r3 strings keep their r3 IDs.

| Key (slot ID) | Screen/Component | State | Copy | Char limit | Gherkin ID | Notes |
|---|---|---|---|---|---|---|
| `C-WIZ-S2-NONE.title` | Wizard step 2 fill | No AI terms recorded | Eve isn't ready for AI yet | 40 | onboarding-wizard.feature (step 2 scenarios) | Unchanged from r3 |
| `C-WIZ-S2-NONE.body` | Wizard step 2 fill | No AI terms recorded | Ask the person who invited you to finish setup. This step opens as soon as they do. | 100 | onboarding-wizard.feature (step 2 scenarios) | C33, R4-5. The PRD example repeats the title in the body; the repeat is cut |
| `C-WIZ-S1-F0` | Step 1, consent gate, `/privacy` | Always | The person who runs this Eve is the data controller: they're responsible for the data stored on it and administer the server it runs on. | 150 | onboarding-wizard.feature | C33. Also read signed out on `/privacy`, so it names nobody |
| `C-CONSENT-1` | Consent gate lead | New consent version | The person who runs your Eve updated these terms on {date}. Read what changed and agree to keep using Eve. | 120 | onboarding-wizard.feature | C33 |
| `C-OPPAUSE-1` | Banner | Operator paused this Candidate | The person who runs your Eve paused your automation. Only they can resume it. Links you paste are still checked and queued. | 140 | pauses-caps-and-activation-gate.feature | C33 |
| `C-PAUSES-LIST` | Home pause rows | One row per active pause | "Your pause: lifted by you." / "Paused by the person who runs your Eve: lifted by them." / "Updated terms: lifted when you agree." / "AI terms: lifted when you approve." / "Paused for everyone: lifted by the person who runs your Eve." / "Spend limit: lifts at {reset}." | 70 per row | pauses-caps-and-activation-gate.feature | C33. Rows 1, 3, 4 and 6 are r3 text |
| `C-DOC-PAUSED.operator` | Documents section | Operator pause on this Candidate | The person who runs your Eve paused your automation, so Eve stopped before writing documents. | 110 | none | C33. Other variants are r3 text, by reference |
| `email.E6.body` | E6 email, first paragraph | Consent update | The person who runs your Eve updated the terms for using Eve on {date}. Your automation is paused until you read what changed and agree. Nothing is checked or sent for you in the meantime. | 220 | notification-emails-per-candidate.feature | C33. The rest of E6 is r3 text |
| `prefs.families.title` | Role families section | Always | = `C-PREF-11` label: Role families | 20 | job-preferences.feature | |
| `prefs.families.help` | Section help | Always | Tier 1 jobs rank first. Excluded families are skipped. | 60 | job-preferences.feature | Rank order is send order; the Ranked tab says so |
| `prefs.families.tier.tier1` | Tier control | Option | Tier 1 | 8 | job-preferences.feature | |
| `prefs.families.tier.tier2` | Tier control | Option | Tier 2 | 8 | job-preferences.feature | |
| `prefs.families.tier.tier3` | Tier control | Option | Tier 3 | 8 | job-preferences.feature | |
| `prefs.families.tier.excluded` | Tier control | Option | Excluded | 10 | job-preferences.feature | Fits the 88px segment |
| `prefs.families.excludedNote` | Under the family list | 1 or more Excluded | Postings in an excluded family go to the Excluded families tab. Eve never applies to them. | 100 | eligibility-under-job-preferences.feature | Plain help, `EyeOff` icon. (r4, D17) Names the new tab |
| `prefs.families.error.noneTiered` | Under the list, error summary | All 9 Excluded on save | Put at least one role family in a tier. | 50 | job-preferences.feature ("Excluding every role family is refused") | Names role families, as the Gherkin requires |
| `prefs.keyword.label` | Keyword field | Always | Job title must contain | 30 | job-preferences.feature | |
| `prefs.keyword.optional` | Label suffix | Always | Optional | 10 | none | Muted |
| `prefs.keyword.help` | Keyword help | Always | Eve skips jobs whose title doesn't contain this and never applies to them. Case and accents are ignored. Leave it blank to allow any title. | 150 | job-preferences.feature | D15 |
| `prefs.keyword.placeholder` | Keyword field | Empty | e.g. React | 14 | none | Same example as the slice 8 title search |
| `prefs.keyword.active` | Under the field | Keyword saved | Eve only applies to jobs whose title contains "{keyword}". | 60 plus keyword | job-preferences.feature | Keyword as saved (trimmed), `dir="auto"` |
| `prefs.keyword.info.empty` | Under the field | Saved value folded to nothing | This has no letters or numbers to match, so no keyword rule applies. | 80 | job-postings-per-candidate.feature (zero-width keyword) | CR8-01 |
| `prefs.keyword.error.tooLong` | Field error | Over 100 characters after trimming | Keep the keyword to 100 characters. | 40 | job-postings-per-candidate.feature (keyword length error slot) | |
| `prefs.keyword.error.control` | Field error | Control character | Remove hidden control characters from the keyword. | 55 | job-postings-per-candidate.feature (control-character error slot) | Pasted text is the usual cause |
| `postings.list.skipExcludedFamily` | Job Postings row reason | `excluded_role_family` | Skipped: {family} is an excluded role family. | 66 | eligibility-under-job-preferences.feature ("excluded role family") | `{family}` is the `postings.family.*` label |
| `postings.list.skipKeyword` | Job Postings row reason | `keyword_mismatch` | Skipped: the title doesn't contain your saved keyword. | 56 | job-postings-per-candidate.feature | No keyword text in the row |
| `postingDetail.skipExcludedFamily` | Posting detail | `excluded_role_family` | Skipped: {family} is an excluded role family in your job preferences, so Eve won't apply to it. | 110 | eligibility-under-job-preferences.feature | |
| `postingDetail.skipKeyword` | Posting detail | `keyword_mismatch`, keyword stored | Skipped: the title doesn't contain "{keyword}", your saved keyword, so Eve won't apply to it. | 90 plus keyword | job-postings-per-candidate.feature | Keyword from `skip_detail`, not current preferences |
| `postingDetail.skipKeywordNoDetail` | Posting detail | `keyword_mismatch`, no stored keyword | Skipped: the title doesn't contain your saved keyword, so Eve won't apply to it. | 85 | none | Fallback |
| `postingDetail.changePrefs` | Posting detail link | Preference skip | Change job preferences | 24 | job-postings-per-candidate.feature ("links to Kofi's Job Preferences") | Ghost `ButtonLink` to `/settings#preferences` |
| `postings.family.senior_frontend` | Family panel, rows, detail, Job Preferences | (r4, D16) From slice B | Frontend | 24 | job-postings-per-candidate.feature (r4, D16) | Slice 8 key, changed label. Key `senior_frontend` unchanged in URLs, API and data |
| `postings.tabs.ranked` | Job Postings tab 1 | (r4, D17) Always | Ranked | 12 | job-postings-per-candidate.feature (r4, D17) | Built string, now keyed |
| `postings.tabs.skipped` | Job Postings tab 2, `tab=skipped` | (r4, D17) Always | Skipped by rules | 20 | as above | Replaces "Skipped and excluded" |
| `postings.tabs.excludedFamily` | Job Postings tab 3, `tab=excluded_family` | (r4, D17) Always | Excluded families | 20 | as above | New |
| `postings.tabs.all` | Job Postings tab 4 | (r4, D17) Always | All | 6 | as above | Built string, now keyed |
| `postings.rankedEmpty.text` | Ranked zero state | (r4, D17) No filter, Ranked, no rows, postings exist | No current Job Posting passes Eligibility with a strong core Match. Skipped ones are on the Skipped by rules and Excluded families tabs. | 140 | none | Slice 8 key, changed text (architecture K3). Title unchanged |
| `postings.skippedEmpty.title` | Skipped by rules empty state (h2) | (r4, D17) No filter, no rows, postings exist | Nothing skipped by a rule | 30 | job-postings-per-candidate.feature (r4, D17) | |
| `postings.skippedEmpty.text` | Skipped by rules empty state | as above | When Eve skips a job because of a rule, it shows here with the reason. Nothing is needed from you. | 110 | as above | No action |
| `postings.excludedEmpty.none.title` | Excluded families empty state (h2) | (r4, D17) No family excluded | No excluded role families | 30 | as above | The Operator's permanent state |
| `postings.excludedEmpty.none.text` | Excluded families empty state | as above | Set a role family to Excluded in your job preferences and its postings move here. Eve never applies to them. | 120 | as above | Action `postingDetail.changePrefs` |
| `postings.excludedEmpty.some.title` | Excluded families empty state (h2) | (r4, D17) 1 or more families excluded, no posting in them | No postings in your excluded families | 40 | as above | |
| `postings.excludedEmpty.some.text` | Excluded families empty state | as above | Postings in a role family you excluded show here. Eve never applies to them. | 90 | as above | No action |
| `postings.allExcludedHint` | All tab, under the count line | (r4, D17) 1 or more families excluded | Postings in excluded role families aren't listed here. See Excluded families. | 80 | as above | "Excluded families" is the link to `?tab=excluded_family`, keeping the filter. Absent with no family excluded |
| `postings.count.*` | Count line, every tab | (r4, D17) Always | = slice 8 deck `postings.count.all`, `postings.count.allOne`, `postings.count.partial`, `postings.count.filteredAll`, `postings.count.filteredAllOne`, `postings.count.filteredPartial`, with the open tab's `totalCount` | slice 8 | as above | Unchanged strings; listed so each tab's count line has a key. Not counted as new |
| `postings.filterEmpty.*` | Filter empty state, every tab | (r4, D17) Filter on, `totalCount` 0, incl. Excluded families filtered to a family that isn't excluded | = slice 8 deck `postings.filterEmpty.title`, `postings.filterEmpty.text`, `postings.filterEmpty.action` | slice 8 | as above | Unchanged strings, by reference. Not counted as new |
| `postings.firstRun.textZoned` | Job Postings first run | From slice D | Discovery runs every day at {time} {zone} across your enabled Job Sources. You can also paste a job link. | 110 | none | `{time}` is 07:00 UTC in the Candidate's zone. Lagos renders r4 `C-EMPTY-2` exactly |
| `overlay.close` | Every overlay header | Always | Close | 10 | every overlay scenario | Accessible name |
| `op.rowMenu.title` | People row popover | Open | Actions for {email} | 6 words | operator-console-and-privacy.feature | Same as the trigger's accessible name. Operator's own row: "Actions for you" |
| `pause.everyone.title` | Operator "Everyone" popover | Open | Automation for everyone | 30 | pauses-caps-and-activation-gate.feature | Items keep r3 labels |
| `prefs.country.popoverTitle.home` | Country popover | Home country | = `C-PREF-1` label: Home country | 30 | job-preferences.feature | |
| `prefs.country.popoverTitle.workAuth` | Country popover | Work authorization | Countries you can work in | 30 | job-preferences.feature | Short form of `C-PREF-4` |
| `prefs.country.popoverTitle.excluded` | Country popover | Excluded countries | = `C-PREF-7` label: Countries you won't relocate to | 34 | job-preferences.feature | |
| `C-WIZ-2.sheetTitle` | Steps sheet below lg | Open | = `C-WIZ-2` rail heading: Set up Eve | 14 | onboarding-wizard.feature | |
| `C-TERMS-DLG.title` | Terms dialog header | Open | Review Anthropic's updated terms | 40 | ai-provider-approval-per-candidate.feature | r3 title; the r3 lead moves to the body unchanged |
| `C-CONFIRM-TERMS.title` | Save terms confirm | Open | Save new terms? | 20 | ai-provider-approval-per-candidate.feature | r3 title was 8 words |
| `C-CONFIRM-TERMS.body` | Save terms confirm | Open | Everyone, you included, must approve this version again. {m} people's approvals will lapse, and their paid AI work stops until each approves. | 160 | ai-provider-approval-per-candidate.feature | Carries the old title's re-approval point |
| `dashboard.access_requests.title_waiting` | Home alert | Operator only | = EPIC-0003: Access requests are waiting | 40 | operator-console-and-privacy.feature (r4) | Visibility change only |
| `dashboard.access_requests.text_waiting` | Home alert | Operator only | = EPIC-0003 `copy-deck.r2.md`, unchanged | 260 | as above | |
| `dashboard.access_requests.title_failed` | Home alert | Operator only | = EPIC-0003: An access request email didn't send | 40 | as above | |
| `dashboard.access_requests.text_failed` | Home alert | Operator only | = EPIC-0003 `copy-deck.r2.md`, unchanged | 260 | as above | |

New and changed: 58 keys. 8 rewrite r3 strings (C33), 4 are EPIC-0003 keys whose visibility changes, 33 are new in r4, and (r4, D16, D17) 13 are tab, empty-state, hint and label keys (3 change slice 8 strings, 2 key built strings, 8 are new). `prefs.families.excludedNote` changed text under D17 and keeps its key. `C-PAUSES-LIST` counts as one key with six rows; `postings.count.*` is a reference.

#### Unchanged slots by reference (text in `design-spec.r4.md`)

Each ID keeps its r3 string exactly. Count per row in the last column.

| Slices | Source section | IDs | Count |
|---|---|---|---|
| C-* | Sign-in (design-spec r4 "Exact copy") | `C-SIGNIN-1`, `C-SIGNIN-2`, `C-SIGNIN-3`, `C-SIGNIN-R1`, `C-SIGNIN-R2`, `C-SIGNIN-R3`, `C-SIGNIN-R4`, `C-SIGNIN-R5`, `C-RESTORE-1`, `C-DEL-DONE` | 10 |
| C-* | Wizard (design-spec r4 "Exact copy") | `C-WIZ-1`, `C-WIZ-2`, `C-WIZ-3`, `C-WIZ-4`, `C-WIZ-5`, `C-WIZ-6`, `C-WIZ-7`, `C-WIZ-8`, `C-WIZ-8-PRE-D`, `C-WIZ-9`, `C-WIZ-LATER`, `C-WIZ-LATER-HELP`, `C-WIZ-ERR-1`, `C-WIZ-ERR-2`, `C-WIZ-S1-T`, `C-WIZ-S1-INTRO`, `C-WIZ-S1-VER`, `C-WIZ-S1-F1`, `C-WIZ-S1-F2`, `C-WIZ-S1-F3`, `C-WIZ-S1-F4`, `C-WIZ-S1-F5`, `C-WIZ-S1-F6`, `C-WIZ-S1-LOCK`, `C-WIZ-S1-CB`, `C-VAL-WIZ-1`, `C-WIZ-S2-1`, `C-RES-RETRY-1`, `C-RES-COST-1`, `C-RES-COST-2`, `C-RES-COST-O`, `C-CONSENT-T`, `C-CONSENT-2`, `C-CONSENT-OK`, `C-CONSENT-BANNER`, `C-WIZ-S3-T`, `C-WIZ-S7-1`, `C-CONFIRM-E2-1` | 38 |
| C-* | Job Preferences labels and validation (design-spec r4 "Exact copy") | `C-PREF-1`, `C-PREF-2`, `C-PREF-3`, `C-PREF-4`, `C-PREF-HOME-LOCK`, `C-PREF-5`, `C-PREF-6`, `C-PREF-7`, `C-PREF-8`, `C-PREF-9`, `C-PREF-10`, `C-PREF-11`, `C-PREF-12`, `C-PREF-13`, `C-PREF-14`, `C-PREF-15`, `C-PREF-SUM`, `C-PREF-SAVED`, `C-PREF-APPLIES`, `C-PREF-CONFLICT`, `C-PREF-HOME-CHANGED`, `C-PREF-HOME-UNEXCLUDED`, `C-PREF-CUR-HELP`, `C-PREF-REGIONS`, `C-ELIG-REGION-1`, `C-ELIG-REGION-2`, `C-PREF-CAP-WARN` | 27 |
| C-* | Pause, spend, terms (design-spec r4 "Exact copy") | `C-GPAUSE-1`, `C-GPAUSE-OP`, `C-OPPAUSE-OK`, `C-GPAUSE-OK`, `C-GPAUSE-RESUMED`, `C-CONFIRM-GRESUME`, `C-PAUSE-PARTIAL`, `C-MAIL-DROP-1`, `C-MAIL-OP-1`, `C-MAIL-OP-EMPTY`, `C-COST-E2-1`, `C-COST-E2-2`, `C-COST-1`, `C-COST-OWN-O`, `C-SPEND-1`, `C-SPEND-2`, `C-SPEND-NEAR`, `C-SPEND-OP-OWN`, `C-SPEND-CARD-I`, `C-LINK-8a-I`, `C-LINK-8b-I`, `C-LINK-6-I`, `C-LINK-10a-I`, `C-LINK-10-I`, `C-TERMS-1`, `C-TERMS-OP-SUFFIX`, `C-TERMS-DLG`, `C-TERMS-OK`, `C-TERMS-LAPSED`, `C-TERMS-WIZ`, `C-ERR-SAVE` | 31 |
| C-* | (r2) Send failure, notifications settings, fail-closed states (design-spec r4 "Exact copy") | `C-NOTIFY-1`, `C-NOTIFY-2`, `C-NOT-T`, `C-NOT-TO-I`, `C-NOT-FROM-I`, `C-NOT-SUM-ON`, `C-NOT-SUM-OFF-I`, `C-NOT-TO-O1`, `C-NOT-TO-O2`, `C-NOT-TO-O3`, `C-NOT-FROM-O1`, `C-NOT-FROM-O2`, `C-NOT-SUM-ON-O`, `C-NOT-SUM-OFF-O`, `C-PRE-E-1`, `C-PRE-D-HELP`, `C-PRE-D-TOAST`, `C-PRE-D-WAIT`, `C-PRE-D-COUNT`, `C-PRE-D-EMPTY`, `C-PRE-D-DISC`, `C-PRE-D-SRC`, `C-PRE-E-2`, `C-PRE-E-3a`, `C-PRE-E-3b`, `C-PRE-E-4`, `C-PRE-E-5`, `C-PRE-E-6`, `C-PRE-F-1` | 29 |
| C-* | Your data (design-spec r4 "Exact copy") | `C-EXP-1`, `C-EXP-2`, `C-EXP-3`, `C-EXP-4`, `C-EXP-ERR`, `C-DEL-1`, `C-CONFIRM-DEL`, `C-ACT-EMPTY` | 8 |
| C-* | Operator console (design-spec r4 "Exact copy") | `C-OP-T`, `C-SEATS-1`, `C-VAL-SEATS-1`, `C-VAL-SEATS-2`, `C-INV-LABEL`, `C-VAL-INV-1`, `C-VAL-INV-2`, `C-VAL-INV-3`, `C-VAL-INV-4`, `C-CONFIRM-RESTORE`, `C-INV-SHARE-RESTORE`, `C-RESTORE-FULL`, `C-INV-FULL`, `C-INV-OK`, `C-INV-SHARE`, `C-CONFIRM-INV-REV`, `C-INV-REV-OK`, `C-CONFIRM-REV`, `C-REV-OK`, `C-CONFIRM-OPDEL`, `C-OPDEL-OK`, `C-CONFIRM-OPRESUME`, `C-PEOPLE-EMPTY`, `C-SPEND-OP-3`, `C-VAL-CEIL-1`, `C-VAL-CEIL-2`, `C-VAL-CEIL-3`, `C-TERMS-OP-1`, `C-CONFIRM-TERMS`, `C-TERMS-OP-OK`, `C-TERMS-COUNT`, `C-AUDIT-EMPTY`, `C-LOAD-ERR`, `C-OP-EMAIL-NONE`, `C-OP-GATE-PRE-E` | 35 |
| E, D | F15 zone and UTC templates (design-spec r4 F15 tables) | `C-GATE-4`, `C-CONFIRM-4 body`, `C-CAP-2`, `C-CAP-3 line`, `C-CAP-5`, `C-CAP-6`, `Discovery line`, `F9 column header`, `C-COST-4`, `C-COST-9`, `C-LINK-6, C-LINK-8a, C-LINK-10, C-LINK-10a (F15 row)`, `C-LINK-10, C-LINK-10a (second F15 row)`, `E4 (Operator)`, `E3 status line (Operator)`, `C-COST-6 (E3, Operator)` | 15 |
| F, G | Email templates (design-spec r4 "Email templates (r2)") | `E1`, `E1-I`, `E2`, `E2-I`, `E3`, `E3-I`, `E4`, `E4-G`, `E4-I`, `E4-O`, `E6 (except its first paragraph)`, `E7`, `E8`, `E9`, `C-MAIL-FOOT-I` | 15 |

Unchanged by reference: 208 slots. `C-DOC-PAUSED` (other variants) and E6 (other paragraphs) are counted in their rows; their r4 parts are in the table above. Total for slices B to G: 266 slots, 58 written here and 208 by reference.

### Launch copy

**Not in scope.** No public page copy changes in r4 beyond `C-WIZ-S1-F0`, which `/privacy` shows once slice C makes it public.

### Accessibility text

| Element | Accessible text | Source key | Notes |
|---|---|---|---|
| Family tier group | The family label | `postings.family.*` | Radios read "Tier 1", "Tier 2", "Tier 3", "Excluded". (r4, D16) The first reads "Frontend" |
| (r4, D17) Job Postings tabs | Ranked, Skipped by rules, Excluded families, All | `postings.tabs.*` | `role="tab"`, named by the visible label |
| (r4, D17) All tab hint link | Excluded families | `postings.allExcludedHint` | Link role; same name as the tab |
| Excluded note icon (`EyeOff`) | none | n/a | Decorative |
| Keyword input | Job title must contain, Optional | `prefs.keyword.label`, `prefs.keyword.optional` | Help and active line by `aria-describedby` |
| Change job preferences link | Change job preferences | `postingDetail.changePrefs` | Link role |
| Step 2 lock icon | none | n/a | Decorative |
| Overlay close button | Close | `overlay.close` | Every overlay |
| People row trigger | Actions for {email} | `op.rowMenu.title` | `aria-haspopup="dialog"` |
| Operator "Everyone" trigger | Pause for everyone / Resume for everyone | r3 | `aria-haspopup="dialog"` (r4) |

### Conflicts

- (r4, D16, D17) None open. The owner's decisions close the label and tab questions. EPIC-0001 slice 8 Gherkin and web tests quoting "Senior frontend" and "Skipped and excluded" change in slice B (architecture K1 to K3).
- None open. Gherkin commit `475c584` asserts `C-WIZ-S2-NONE` by slot key (title and body as separate elements, plus a scenario that no Operator address shows), and `job-preferences.feature` counts 9 role families. The skip reasons and keyword errors are asserted by slot key in `job-postings-per-candidate.feature` and `eligibility-under-job-preferences.feature`.

### TL;DR for downstream agents

The deck lives at `epics/active/EPIC-0002-multi-user-onboarding/copy-deck.r4.md`. Its keys are authoritative: build from keys, not spec prose. It covers 266 slots for slices B to G. 58 are written out here: (r4, D16, D17) the "Frontend" label, the four Job Postings tab labels, their empty states and the All-tab hint; the role family and saved keyword controls (the keyword limits what Eve applies to, D15, and is never called a filter), the two skip reasons for Job Postings rows and detail pages, overlay titles and "Close", the shorter save-terms title, and eight r3 strings rewritten so no invitee sees the Operator's name or email. The other 208 keep their r3 text in `design-spec.r4.md`, referenced by ID. EPIC-0003's access-request strings are unchanged and render for the Operator only. No copy conflict is open.
