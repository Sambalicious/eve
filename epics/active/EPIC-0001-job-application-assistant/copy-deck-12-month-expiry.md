# EPIC-0001 copy deck: automatic 12-month expiry

Specs only. Copywriter. Fills every `C-RET-*` slot of `design-spec-12-month-expiry.md` (sha256 `b13f69f15127000ba32273e44843aba3a2657663bd7c3c1b278666b5a03af6cb`): 32 slots, 30 visible and 2 accessible names. Retires `C-DATA-1`. Inputs: `prd-12-month-expiry.md` (E5.*, E6.4), `gherkin/automatic-expiry.feature` (quoted text is verbatim), `design-spec.r4.md` copy catalogue and E3, `apps/web/src/entities/requisition-record/model/copy.ts`, `CONTEXT.md`. The voice is Eve's existing voice from r4. This deck adds nothing to it.

Markers used in this deck:

- **PENDING-1** or **PENDING-2**: the string exists only under the PRD's recommended answer to that decision. If the answer changes, the string changes or goes.
- **PROPOSAL**: my wording or a value the product owner should confirm. It ships as written unless they change it.
- Plural rows give `one` (n = 1) and `other` (every other n, including 0 where 0 can reach the string). Counts use `en-US` digit grouping ("1,250").
- `{date}` is `formatWatDate` of a WAT calendar date, for example "20 Oct 2026". Never convert it through the browser time zone.

### Voice and tone

Eve talks to one Candidate about their own records. It says what happened and what happens next, then stops.

| Adjective | Do | Don't |
|---|---|---|
| Plain | "Minimal records stay until you clear them." | "Your minimal records will be retained indefinitely for compliance purposes." |
| Exact | "3 Applications, the first on 24 Oct 2026" | "Some Applications are expiring soon" |
| Calm | "Automatic deletion failed on 20 Oct 2026. It will try again tomorrow." | "Error! Your data could not be deleted!" |

Rules carried from r4 and `copy.ts`:

- `CONTEXT.md` nouns keep their capitals: Application, Outcome, Candidate, Uncertain Submission, Blocked Application. "Detailed records" and "minimal records" stay lower case, as in `C-DATA-2` and `C-DATA-3`.
- Sentence case. Contractions are fine. No exclamation marks, no "please", no "Oops".
- No em dashes and no parentheses in new UI strings. Straight quotes and apostrophes.
- Deletion is never softened. Say "deleted", not "archived", "cleaned up" or "removed from view".
- Never promise an hour. The run is 03:00 WAT, but a pause or a skip can hold it. "Tomorrow" appears only in the PRD's own E6.4 line.

Tone by context:

- **Success** (records deleted on schedule): a fact with a count and a date. No "Done", no praise. Deletion is the expected outcome, not news.
- **Error** (run failed, data failed to load): cause, then what happens next. The failed run needs nothing from the Candidate, so the copy says so by naming the retry.
- **Empty** (nothing due, filter empty): one short line. A zero is a fact, not a problem.
- **Waiting for a decision**: the only state with a call to act. Name who holds it up ("your decision") without blame.
- **Destructive confirmation**: none added. Automatic deletion has no UI trigger. Manual deletion keeps `C-CONFIRM-11` and `C-CONFIRM-12` unchanged.

### Glossary

| Term | Use | Avoid | Notes |
|---|---|---|---|
| Detailed records | "detailed records" for what expires: documents, answers, Outcomes and the Application's details | data, files, history, content | Same term as `C-DATA-2`, `C-DATA-3`, `C-CONFIRM-11` |
| Minimal record | "minimal record" / "minimal records" | stub, tombstone, summary record | `CONTEXT.md` and r4. Section title stays "Minimal requisition records" |
| Automatic deletion | "deleted automatically", "Automatic deletion" as a subject | auto-delete, purge, cleanup, retention job, expiry run | The worker name `retention.daily` never reaches the UI |
| Expire / expiry date | "Detailed records expire" (label), "Expires" (column, row meta) | expiration, end date, retention date | Only for the date. The act is "deleted" |
| 12 months | "12 months" | one year, a year, 365 days | "one year later" appears once, in the rule, because E5.1 asks for "the same date one year later" |
| Due | "due in the next 30 days" | expiring soon, scheduled for deletion | Counts Applications whose details still exist |
| Waiting for your decision | label and filter notice for records held by a pending decision | stuck, blocked, overdue, on hold | "Blocked" is taken by Blocked Application. **PENDING-2** |
| Application / Applications | count noun in due counts and the email | job, submission, record (for the whole thing) | `CONTEXT.md` |
| Records | count noun in the waiting line only | items, entries | Gherkin quotes "{n} records" verbatim for E5.5 |
| You / Automatic, 12 months | "Deleted by" values | Candidate, System, Auto, Expired | PRD and Gherkin verbatim |
| Retention | section title and email section heading | Data lifecycle, Storage | Unchanged r4 title |
| Resume / paused | "paused with automation", "after you resume" | suspended, frozen | Matches "Resume automation" and `C-PAUSE-*` |

### Copy deck

| Key (slot ID) | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|
| C-RET-0 `privacy.retention.title` | `/privacy` Retention | always | Retention | 12 | — | Unchanged r4 string |
| C-RET-1 `privacy.retention.rule` | `/privacy` Retention, section description | always | Detailed records are deleted automatically 12 months after creation, on the same date one year later. This covers documents, answers and Outcomes. Minimal records stay to block duplicates. | 210 (30 words; this text is 28) | E5.1 "The Retention section says detailed records are deleted automatically" | **Replaces `C-DATA-1`.** Follows the E5.1 Gherkin wording. If it must shrink, cut the middle sentence first, per the slot. Says no hour. **PENDING-1**: assumes always on; a Candidate switch would need a conditional rule |
| C-RET-2 `privacy.retention.due.label` | Retention facts `dt` | always | Due in the next 30 days | 30 | E5.2 | |
| C-RET-3 `privacy.retention.due.value` | Retention facts `dd` | count ≥ 1 | one: 1 Application, on {date}<br>other: {n} Applications, the first on {date}<br>date missing: one "1 Application", other "{n} Applications" | 50 | E5.2 "shows 3 Applications due … earliest expiry date "24 Oct 2026"" | Date-missing form is the contract-bug fallback from spec §5. Never render "on null". Under launch grace (PROPOSAL-5) `{date}` is the grace date |
| C-RET-4 `privacy.retention.due.none` | Retention facts `dd` | count = 0 | No Applications are due in the next 30 days. | 50 (8 words) | E5.2 "says no records are due in the next 30 days" | **PROPOSAL** (PROPOSAL-6). Gherkin asserts by meaning, so "Applications" for "records" holds and matches `C-RET-3` |
| C-RET-5 `privacy.retention.due.link` | Retention facts link | count ≥ 1 | one: Show this Application<br>other: Show these Applications | 26 | — | Accessible name `C-RET-A1` |
| C-RET-6 `privacy.retention.waiting.value` | Retention facts `dd`, warning text + `Hand` | waiting ≥ 1 | other: {n} records are past 12 months and wait for your decision<br>one: 1 records are past 12 months and wait for your decision | 64 (11 words) | E5.5 outline (2026-11-19 row) and "follows the link in …" | **PENDING-2.** Both forms are the Gherkin's verbatim text. The `one` form is ungrammatical; see Conflicts. Proposed `one` after the Gherkin fix: "1 record is past 12 months and waits for your decision" |
| C-RET-7 `privacy.retention.waiting.link` | Retention facts link | waiting ≥ 1 | one: Review it<br>other: Review them | 14 | E5.5 | **PENDING-2.** Accessible name `C-RET-A2` |
| C-RET-8 `privacy.retention.minimalHelp` | Retention helper, muted | always | Minimal records stay until you clear them.<br>Link: See minimal records | 45 + 20 | — | Link to `#records` |
| C-RET-9 `privacy.retention.runFailed` | Retention alert title, no body | latest finished run `failed` | Automatic deletion failed on {date}. It will try again tomorrow. | 75 (11 words) | E6.4 "Automatic deletion failed on 20 Oct 2026. It will try again tomorrow." | PRD and Gherkin verbatim. `{date}` is the failed run's WAT date. Stays through a paused run (E6.4 boundary scenario) |
| C-RET-10 `privacy.retention.paused` | Retention note, `Pause` icon | global pause on | Automatic deletion is paused with automation. It catches up after you resume. | 80 (12 words) | E3.3 | **PROPOSAL** (depends on PROPOSAL-3; drop the slot if the global pause stops nothing here) |
| C-RET-11 `privacy.retention.waiting.label` | Retention facts `dt` | waiting ≥ 1 | Waiting for your decision | 26 | E5.5 | **PENDING-2** |
| C-RET-12 `applications.retentionFilter.due` | `/applications?retention=due` notice | filter active | Due in the next 30 days, earliest first. | 45 | — | Same opening as `C-RET-2` so the link and the list name the same thing |
| C-RET-12w `applications.retentionFilter.waiting` | `/applications?retention=waiting` notice | filter active | Past 12 months, waiting for your decision, earliest first. Each is deleted after you decide. | 95 (15 words) | E5.5 "the Application list shows "R-1042" and "L-77"" | **PENDING-2.** "Each is deleted after you decide" names the only way out without promising a night |
| C-RET-12a `applications.retentionFilter.showAll` | filtered list link | filter active | Show all Applications | 22 | — | Removes `?retention` |
| C-RET-12e `applications.retentionFilter.empty` | filtered list, soft muted fill | filter active, 0 rows | No Applications match right now. | 35 | — | "right now" covers the case where a run changed the count since `/privacy` loaded |
| C-RET-13 `application.expiry.label` | Application detail `dl` `dt` | details exist | Detailed records expire | 24 (3 words) | E5.2 | Wraps to 2 lines at 375; allowed by the spec |
| C-RET-13s `applications.columns.expires` | `/applications` column header | always | Expires | 8 | — | **PROPOSAL**: the column itself is OQ-R6, pending product owner |
| C-RET-14 `application.expiry.value` | detail `dd`, list cell | `expiresOn` set | {date} | 11 | E5.2 "shows the expiry date "20 Oct 2026"" | Date only, `<time dateTime="YYYY-MM-DD">` |
| C-RET-14s `applications.row.expires` | `/applications` row list < 768px, meta fragment | `expiresOn` set | Expires {date} | 20 | — | Appended after "Created {date}" with " · ". **PROPOSAL** with `C-RET-13s` |
| C-RET-15 `application.expiry.waiting` | detail `dd` suffix, warning + `Hand` | past expiry, pending decision | Kept until you decide. | 24 (4 words) | E3.6 | **PENDING-2.** Renders as "20 Oct 2026. Kept until you decide." |
| C-RET-15b `application.expiry.inFlight` | detail `dd` suffix, `LoaderCircle` | past expiry, generating or submitting | Deleted once the current step finishes. | 42 (6 words) | E3.5 | Renders as "20 Oct 2026. Deleted once the current step finishes." No hour |
| C-RET-16h `privacy.records.columns.deletedBy` | minimal records column header | always | Deleted by | 12 | E5.3 | |
| C-RET-16 `privacy.records.deletedBy.candidate` | minimal records cell | `deletedBy = candidate` | You | 3 | E5.3 "shows deleted by "You"" | Verbatim. Also for rows backfilled as `candidate` |
| C-RET-17 `privacy.records.deletedBy.expiry` | minimal records cell | `deletedBy = expiry` | Automatic, 12 months | 20 | E5.3 "shows deleted by "Automatic, 12 months"" | Verbatim. `whitespace-nowrap` from md |
| C-RET-18 `privacy.records.row.meta` | minimal records < 768px | always | {date} · {finalStatus} · {deletedBy} | template | — | `deletedBy` absent (old API): "{date} · {finalStatus}". Never guess "You" |
| C-RET-19 `application.minimal.deletedAutomatically` | minimal record view header line | `deletedBy = expiry` | Detailed records were deleted automatically on {date}, after 12 months. This minimal record still blocks duplicate Applications. | 140 (22 words; this text is 19) | E2.4; E5.2 "shows the minimal record view" | Parallel to `C-DATA-3`, which stays for `candidate`. "after 12 months" stays true when grace, a pause or a pending decision held it longer |
| C-RET-20 `email.dailySummary.retention` | E3 section 7 body, HTML and plain text | that day's run deleted ≥ 1 | one: Detailed records of 1 Application were deleted automatically today, after 12 months. Its minimal record stays.<br>other: Detailed records of {n} Applications were deleted automatically today, after 12 months. Their minimal records stay. | 125 (16 words) | E5.4 "one line with the count 3 of Applications deleted automatically" | **PROPOSAL** (PROPOSAL-7). Names no company, role or requisition. Absent at 0 |
| C-RET-20h `email.dailySummary.retention.heading` | E3 section heading | same as C-RET-20 | Retention | 12 | E5.4 | **PROPOSAL** with `C-RET-20`. Section 7, after "Spend"; the status line moves to 8 |
| C-RET-21 `email.dailySummary.retention.link` | E3 link label | same as C-RET-20 | See minimal records | 20 | E5.4 | **PROPOSAL** with `C-RET-20`. Target `{base}/privacy#records`; plain text prints the URL after the label |
| C-RET-A1 `privacy.retention.due.linkLabel` | accessible name of `C-RET-5` | count ≥ 1 | one: Show the Application due in the next 30 days<br>other: Show the {n} Applications due in the next 30 days | 60 | — | See Accessibility text |
| C-RET-A2 `privacy.retention.waiting.linkLabel` | accessible name of `C-RET-7` | waiting ≥ 1 | one: Review the record waiting for your decision<br>other: Review the {n} records waiting for your decision | 55 | — | **PENDING-2** |

Slot count: 32 `C-RET-*` slots filled (`C-RET-0` to `-21`, with `-12w`, `-12a`, `-12e`, `-13s`, `-14s`, `-15b`, `-16h`, `-20h`, `-A1`, `-A2`).

#### Retired

| Key | Old copy | Replacement | Action |
|---|---|---|---|
| C-DATA-1 (`recordCopy.retention`) | "Application records, documents, answers and Outcomes stay until you delete them. Nothing is deleted automatically." | `C-RET-1` | Delete the old string from `entities/requisition-record/model/copy.ts` so it can't reappear. Gherkin E5.1 asserts the section no longer says "Nothing is deleted automatically." |

Unchanged and still valid: `C-DATA-2` to `C-DATA-6`, `C-CONFIRM-11` to `C-CONFIRM-13`, `C-EMPTY-6`, `C-ERR-1` ("Couldn't load this page." / "Try again"), used for both retention load failures.

Outside this deck, for the owner of `CONTEXT.md`: its rule "Automatic deletion after 12 months is post-MVP" and "kept until the Candidate deletes them" become false when expiry ships. Not a UI string, so no copy row.

#### Rendered examples

- Retention, 3 due, nothing waiting: "Due in the next 30 days" / "3 Applications, the first on 24 Oct 2026" / "Show these Applications".
- Retention, 1 due: "1 Application, on 24 Oct 2026" / "Show this Application".
- Retention, zero: "Due in the next 30 days" / "No Applications are due in the next 30 days." then "Minimal records stay until you clear them. See minimal records".
- Detail past expiry, Blocked Application: "Detailed records expire" / "20 Oct 2026. Kept until you decide."
- Daily summary, 3 deleted: "Retention" / "Detailed records of 3 Applications were deleted automatically today, after 12 months. Their minimal records stay." / "See minimal records".

### Launch copy

**Not in scope.**

### Accessibility text

| Element | Text | Notes |
|---|---|---|
| Retention region | named by its heading "Retention" (`aria-labelledby="retention-heading"`) | No extra string |
| `C-RET-5` link | `C-RET-A1` ("Show the {n} Applications due in the next 30 days") | Visible text alone is vague out of context |
| `C-RET-7` link | `C-RET-A2` ("Review the {n} records waiting for your decision") | **PENDING-2** |
| `Hand`, `TriangleAlert`, `Pause`, `CalendarClock`, `LoaderCircle` icons | none, `aria-hidden` | The text carries the meaning |
| `/applications` Expires cell with `expiresOn` null | visible "—", sr-only "No expiry date" | String comes from spec §5 and has no slot ID; see Conflicts. Proposed key `C-RET-A3` `applications.row.expires.none` |
| Dates | `<time dateTime="YYYY-MM-DD">{date}</time>` | No extra string |

### Conflicts

- BLOCKER[gherkin]: `automatic-expiry.feature` line 583, "Records waiting on a decision 30 days past expiry are counted in the Retention section", 2026-11-19 row. Current text "1 records are past 12 months and wait for your decision" → proposed "1 record is past 12 months and waits for your decision". Reason: the count is 1, so the noun and verb must be singular. The PRD's "{n} records are…" only covers n ≥ 2. The deck keeps the quoted text as `C-RET-6` `one` until the Gherkin owner and PM decide; the `other` form at line 592 ("2 records are past 12 months and wait for your decision") is correct and unchanged. **PENDING-2.**
- BLOCKER[designer]: §5 worst-case table, `/applications` Expires cell with `expiresOn` null, uses the strings "—" and sr-only "No expiry date" without a copy slot ID → add `C-RET-A3` `applications.row.expires.none` with those strings. Non-blocking for the deck, which already carries the text.

### TL;DR for downstream agents

The deck is `epics/active/EPIC-0001-job-application-assistant/copy-deck-12-month-expiry.md`. Keys are the Designer's `C-RET-*` IDs and their deck keys, and they are authoritative. Frontend reads them, not the prose in the spec. Delete `C-DATA-1` from `copy.ts` and render `C-RET-1` in its place. Every count string has `one` and `other` forms; pick by n. QA asserts four strings verbatim: "You", "Automatic, 12 months", the E6.4 failure line, and the E5.5 waiting line. The singular E5.5 form ("1 records are…") is the Gherkin's current text and waits on the BLOCKER[gherkin] decision, which would change it to "1 record is past 12 months and waits for your decision". Everything about waiting for a decision (`C-RET-6`, `-7`, `-11`, `-12w`, `-15`, `-A2`) depends on PENDING-2. `C-RET-1` assumes PENDING-1 stays "always on". `C-RET-4`, `-10`, `-13s`, `-14s`, `-20`, `-20h` and `-21` are PROPOSAL wording or depend on a PRD proposal, so the product owner should confirm them.
