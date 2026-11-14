# EPIC-0009 Copy deck: explanatory help

Inputs: `prd.md`, `design-spec.md` (copy slots), `gherkin/*.feature` (4 files), existing `entities/job-source/model/copy.ts`, `entities/stack-post/model/copy.ts` and `hiring-copy.ts` at base 91109b4. Facts checked in code: discovery reads a remote-job board only when it is enabled, available and verified (`apps/api/src/discovery/discovery-pipeline.ts:94`), and runs only after the employer list is approved (`:68`); the daily time is 08:00 WAT (`job-source/model/copy.ts`, C-SRC-6/7/9); Hiring Alert feeds are read at 02:00, 08:00, 14:00 and 20:00 WAT (`hiring-copy.ts`, C-HP-FEEDS-DESC); Check this job needs the employer's application link, not the post link (C-HP-CHECK-HELP).

### Voice and tone

The reader is the owner, who asked "what does it mean" about the basis field and "so right now, I won't be able to see LinkedIn posts that match my job criteria?". Every string answers a question like that in the words they would use.

| Adjective | Do | Don't |
|---|---|---|
| Plain | "Its terms need to allow that." | "Automated access must comply with the source's terms of service." |
| Direct | "Eve won't read this board until you save this record." | "Reading may be deferred pending verification." |
| Honest | "Eve doesn't check the terms for you." | "Eve makes sure your sources are compliant." |

Short sentences, one idea each. "You" for the Candidate, "Eve" for the product, active voice. No legal tone, no em dashes, no reassurance Eve can't back up. Match the existing copy files: "Eve reads…", "Eve can't…", "Eve hasn't vetted them".

Tone by context:
- Help (all new strings): calm and factual. Say what happens and why, then stop.
- Error (revised C-SRC-3): cause plus next action, never blame. The action is the existing "Mark verified" button.
- Success, empty, destructive confirmation: none new in this epic. Existing strings stay unchanged.

### Glossary

| Term | Use | Avoid | Notes |
|---|---|---|---|
| board | "this board", "each board" | site, source, Job Source (in new strings) | On-screen name for a Remote-job board. The old C-SRC-3 said "Job Source"; the revision uses "board" to match the section heading and help line. |
| terms | "its terms", "LinkedIn's terms" | ToS, terms of service, legal terms | |
| verify / verified | "verify this board", "Once a board is verified" | approve, certify, validate | Matches the existing "Mark verified" and "Not verified". Never "Eve verified". |
| record | "this record", "save this record" | log, attestation, declaration | What Mark verified saves: a date and a basis. |
| basis | "a basis", "Examples of a basis" | justification, grounds, evidence | Matches the existing field label "Basis for permitted use". |
| record permitted use | "after you record permitted use" | verify the feeds, approve feeds | Existing Hiring Alert feeds wording (C-HP-VERIFY-*). |
| enable | "enable it", "Once a board is verified, you can enable it." | turn on, activate | Matches the "Enabled" switch. |
| discovery | "the daily 08:00 WAT discovery" | crawl, scrape, sync | Existing C-SRC-6/7/8 term. |
| reads | "Eve reads this board", "Eve reads them" | scrapes, crawls, fetches | Existing verb across both copy files. |
| Hiring search links / Check this job / Hiring Alert feeds | exact section titles | "search links section", "the checker", "alerts" | Must match the headings the "Go to" links focus. |
| vetted | "Eve hasn't vetted them" | checked, reviewed | Existing C-HP-POSTS-DESC / C-HP-NOTCHECKED term. "Checked" is reserved for Check this job. |
| application link | "the employer's application link" | job URL, apply URL | Existing C-HP-CHECK-HELP term. |

### Copy deck

Word counts use `wc -w`; char counts include spaces and punctuation. Char limit is the cap Frontend and QA test against.

#### S1. Mark verified dialog (`entities/job-source/model/copy.ts`)

| Key (slot ID) | Screen/Component | State | Copy | Words | Char limit | Gherkin ID | Notes |
|---|---|---|---|---|---|---|---|
| C-EH-VERIFY-DESC | Dialog description | Always, under title | Once enabled, Eve reads this board on its own every day. Its terms need to allow that. Saving here records that you checked them. | 24 / 25 | 140 (129) | mark-verified-help AC-1 | "Once enabled" keeps it accurate: a verified but disabled board is not read. "You checked" names the Candidate, never Eve. |
| C-EH-VERIFY-WHY-TRIGGER-SR | (i) button aria-label | Always | Why Eve asks you to verify | 6 / 6 | 40 (26) | AC-3, AC-13 | Starts with "Why". Sibling of the description, so it is not in `aria-describedby`. |
| C-EH-VERIFY-WHY-TITLE | Popover title | Open | Why Eve needs this record | 5 / 6 | 40 (25) | AC-3, AC-15 | |
| C-EH-VERIFY-WHY-P1 | Popover paragraph 1 | Open | A site's terms can forbid programs from reading it automatically. Eve won't read this board until you save this record. | 20 / 30 | 150 (119) | AC-3 | "Can forbid" is general, not a claim about this board. |
| C-EH-VERIFY-WHY-P2 | Popover paragraph 2 | Open | The record notes the date and what you checked, so you can look back later. It covers only this board. | 20 / 30 | 150 (102) | AC-3 | Says nothing about who can see the record (PRD Q2). |
| C-EH-VERIFY-WHY-EXAMPLES | List lead-in | Open | Examples of a basis | 4 / 4 | 24 (19) | AC-3 | |
| C-EH-VERIFY-WHY-EX-1 | List item 1 | Open | A terms page and its section: "Terms page, section 4 allows API use with credit." | 15 / 16 | 90 (81) | AC-3 | Same sample as the help line on purpose, so the format is recognisable. No board named. Straight quotes. |
| C-EH-VERIFY-WHY-EX-2 | List item 2 | Open | A permission email: "Email from support, 27 Oct 2026, says daily reading is OK." | 14 / 16 | 90 (80) | AC-3 | Date format matches `formatWatDate` ("27 Oct 2026"). |
| C-EH-VERIFY-WHY-EX-3 | List item 3 | Open | A public feed or API policy: "API policy page allows public feed use." | 13 / 16 | 90 (70) | AC-3 | Quoted sample matches the Gherkin fixture basis. |
| C-EH-VERIFY-WHY-NOTE | Note, 13px muted, last | Open | These show how to write a basis. They don't mean any board allows it. Eve doesn't check terms for you, and this isn't legal advice. | 25 / 25 | 140 (131) | AC-19 | Carries all three AC-19 disclaimers. "isn't legal advice" passes the forbidden-phrase scan ("this is legal advice" is not a substring). |
| C-EH-VERIFY-BASIS-HELP | Field help under basis | Always | Where you checked and what it says, for example "Terms page, section 4 allows API use with credit." | 18 / 25 | 120 (99) | AC-2 | Answers "what does it mean" by showing a filled-in basis. Contains one example (AC-2). |

#### S2. Job Sources, Remote-job boards (`entities/job-source/model/copy.ts`)

| Key (slot ID) | Screen/Component | State | Copy | Words | Char limit | Gherkin ID | Notes |
|---|---|---|---|---|---|---|---|
| C-EH-SRC-HELP | Section description | Always | Each board must be verified before you can enable it. "Mark verified" records that you checked its terms. | 18 / 25 | 120 (105) | job-sources-help AC-5 | "Mark verified" in straight quotes, matching the button label. |
| C-EH-SRC-WHY-TRIGGER-SR | (i) button aria-label | Always | Why verify a board first | 5 / 6 | 40 (24) | AC-6, AC-13 | Starts with "Why". One per section. |
| C-EH-SRC-WHY-TITLE | Popover title | Open | Why boards need verifying first | 5 / 6 | 40 (31) | AC-6 | |
| C-EH-SRC-WHY-P1 | Popover paragraph 1 | Open | Eve reads each enabled board by itself every day. A site's terms can forbid that kind of automatic reading, so you check the terms first and note what you found. | 30 / 35 | 180 (161) | AC-6 | |
| C-EH-SRC-WHY-P2 | Popover paragraph 2 | Open | Once a board is verified, you can enable it. Eve then reads it in the daily 08:00 WAT discovery, which runs once you approve the employer list. | 27 / 30 | 160 (143) | AC-6 | The employer-list clause is true (`discovery-pipeline.ts:68`) and stops "enable" from sounding like an instant read. |
| C-EH-SRC-WHY-NOTE | Note, 13px muted, last | Open | Eve doesn't check the terms for you. The record notes what you found. It isn't legal advice. | 17 / 20 | 100 (92) | AC-19 | |
| C-SRC-3 (revised) | Inline alert under row | Enable on unverified board, browser or `job_source_not_verified` | Verify this board before you enable it. Eve reads only verified boards. | 12 / 20 | 75 (71) | AC-7 | Replaces "Verify this Job Source for permitted use before enabling it." in place (PRD Q1). Followed by the existing "Mark verified" action: 71 + 14 = 85 chars, two lines at 375px. `role="alert"`, cause plus next action. |

#### S3. Hiring view (`entities/stack-post/model/hiring-copy.ts`)

| Key (slot ID) | Screen/Component | State | Copy | Words | Char limit | Gherkin ID | Notes |
|---|---|---|---|---|---|---|---|
| C-EH-HIRING-LINE | Lead line under tabs | Always, every links state | Eve doesn't open or read LinkedIn, so it can't find LinkedIn posts that match your job criteria by itself. The sections below help you find them. | 26 / 28 | 160 (145) | hiring-view-help AC-9 | Answers the owner's question in their words ("LinkedIn posts that match your job criteria"). |
| C-EH-HIRING-WHY-TRIGGER-SR | (i) button aria-label | Always | Why Eve doesn't show LinkedIn posts | 6 / 8 | 48 (35) | AC-10, AC-13 | Starts with "Why". |
| C-EH-HIRING-WHY-TITLE | Popover title | Open | Why Eve can't read LinkedIn | 5 / 6 | 40 (27) | AC-10 | |
| C-EH-HIRING-WHY-REASON | Popover paragraph | Open | LinkedIn's terms restrict automated access, so Eve never sends a request to linkedin.com. | 13 / 25 | 110 (89) | AC-10 | Factual, no interpretation (PRD Q5). Promises no LinkedIn reading. |
| C-EH-HIRING-WHY-WAYS | List lead-in | Open | Three ways to find them | 5 / 5 | 28 (23) | AC-10 | |
| C-EH-HIRING-WHY-LINKS | List item 1 | Open | Hiring search links open LinkedIn and Google searches in your own browser, where you're signed in. Eve doesn't see the results. | 21 / 22 | 140 (127) | AC-10 | |
| C-EH-HIRING-WHY-LINKS-GO | In-page link → `#hiring-search-links` | Open | Go to Hiring search links | 5 / 5 | 28 (25) | AC-11 | |
| C-EH-HIRING-WHY-CHECK | List item 2 | Open | Check this job needs the employer's application link from a post, not the post link. Eve checks it with your usual rules. | 22 / 22 | 140 (121) | AC-10 | Mirrors C-HP-CHECK-HELP. |
| C-EH-HIRING-WHY-CHECK-GO | In-page link → `#check-this-job` | Open | Go to Check this job | 5 / 5 | 28 (20) | AC-11 | |
| C-EH-HIRING-WHY-FEEDS | List item 3 | Open | Hiring Alert feeds bring in short previews of posts Google Alerts found. Eve reads them four times a day, only after you record permitted use. They miss some posts, and Eve hasn't vetted them. | 34 / 35 | 210 (192) | AC-10 | Four required facts: Google found them, read four times a day, only after the record, incomplete and not vetted. Says nothing about Google Alerts being allowed. |
| C-EH-HIRING-WHY-FEEDS-GO | In-page link → `#hiring-alert-feeds` | Open | Go to Hiring Alert feeds | 5 / 5 | 28 (24) | AC-11 | Byte-identical to existing C-HP-POSTS-EMPTY-UNVERIFIED-ACTION. Keep both keys; do not merge. |

#### Shared

| Key (slot ID) | Screen/Component | State | Copy | Words | Char limit | Gherkin ID | Notes |
|---|---|---|---|---|---|---|---|
| C-EH-POPOVER-CLOSE | Popover × aria-label | Open, S1–S3 | Close help | 2 / 2 | 12 (10) | AC-14 | Not "Close": in S1 the dialog's own close button is already named "Close", and two identical names would confuse screen reader users. Define once and reuse in all three popovers. |

Unchanged byte for byte: every C-HP-* string, every `stackPostsCopy` string, C-SRC-2, C-SRC-4, C-VAL-SRC-1, the dialog title, labels, "(Required)", "Cancel" and "Mark verified".

#### Copy checks run on this deck

- Forbidden-phrase scan (AC-19 Examples, case-insensitive): "is permitted", "are permitted", "Eve checked", "Eve verified", "we checked", "this is legal advice". No matches.
- "Only you", "shared", "anyone" and any other reader of the basis: no matches (PRD Q2).
- No string says a named board or Google Alerts allows reading. The quoted examples name no board, and C-EH-VERIFY-WHY-NOTE says they don't mean any board allows it.

### Launch copy

**Not in scope**

### Accessibility text

| Element | Text | Notes |
|---|---|---|
| S1 (i) trigger | C-EH-VERIFY-WHY-TRIGGER-SR "Why Eve asks you to verify" | `aria-label`; `aria-expanded` from Base UI |
| S2 (i) trigger | C-EH-SRC-WHY-TRIGGER-SR "Why verify a board first" | |
| S3 (i) trigger | C-EH-HIRING-WHY-TRIGGER-SR "Why Eve doesn't show LinkedIn posts" | |
| Popover close (×) | C-EH-POPOVER-CLOSE "Close help" | Same key on all three popovers |
| Popovers | `aria-labelledby` the *-WHY-TITLE | No extra description |
| `Info` and `XIcon` icons | none | `aria-hidden` |
| "Go to" links | link text only | Visible text is the accessible name. No "(opens in a new tab)": they stay on the page. |

### Conflicts

**None**

### TL;DR for downstream agents

The deck is `epics/active/EPIC-0009-explanatory-help/copy-deck.md`. Keys are authoritative: put C-EH-VERIFY-*, C-EH-SRC-* and the revised C-SRC-3 in `entities/job-source/model/copy.ts`, C-EH-HIRING-* in `entities/stack-post/model/hiring-copy.ts`, and C-EH-POPOVER-CLOSE in one file reused by all three popovers. Copy strings exactly, with straight quotes. C-SRC-3 becomes "Verify this board before you enable it. Eve reads only verified boards." and replaces the old text; no other existing string changes. C-EH-HIRING-WHY-FEEDS-GO repeats an existing string under a new key. No strings wait on a Gherkin decision. QA: run the AC-19 phrase scan against the copy files and check the C-SRC-3 alert plus "Mark verified" stays within two lines at 375px.
