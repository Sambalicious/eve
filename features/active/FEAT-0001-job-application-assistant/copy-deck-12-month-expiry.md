# EPIC-0001 copy deck: automatic 12-month expiry

(r1) Revision 1, 2026-10-22, edited in place. It follows `prd-12-month-expiry.md` r1 (sha256 `f3e5f22c1244823013265ef97a9bb3de0d24c25633d692fa65873782b5156095`), where the Candidate's decisions D-E1 to D-E14 replace every PENDING and PROPOSAL item. Changes: the `C-RET-6` `one` form is now singular; each PENDING or PROPOSAL marker is replaced by the matching D-E decision; both conflicts are closed. All other UI strings are unchanged. Each changed row or paragraph is marked "(r1)".

(r2) Revision 2, 2026-10-23, repair wave 1 of run epic-0001-slice-09-b, edited in place. It follows `.runs/slice-09/reports/design-review.md` DR9-01. Changes: new slot `C-RET-22` (grace note) and new row `C-RET-A3` (accepted by the design review). All other UI strings are unchanged. Each changed row or paragraph is marked "(r2)".

(r3) Revision 3, 2026-10-23, repair wave 2 of run epic-0001-slice-09-b, edited in place. It follows `.runs/slice-09-b/reports/code-review.md` CR9-02. Changes: `C-RET-A1` and `C-RET-A2` now start with the visible link text of `C-RET-5` and `C-RET-7` (WCAG 2.2 AA 2.5.3, `DESIGN.md:57`). All visible UI strings are unchanged. Each changed row or paragraph is marked "(r3)".

Specs only. Copywriter. Fills every `C-RET-*` slot of `design-spec-12-month-expiry.md` (sha256 `b13f69f15127000ba32273e44843aba3a2657663bd7c3c1b278666b5a03af6cb`): 32 slots, 30 visible and 2 accessible names. Retires `C-DATA-1`. Inputs: `prd-12-month-expiry.md` (E5.*, E6.4), `gherkin/automatic-expiry.feature` (quoted text is verbatim), `design-spec.r4.md` copy catalogue and E3, `apps/web/src/entities/requisition-record/model/copy.ts`, `CONTEXT.md`. The voice is Eve's existing voice from r4. This deck adds nothing to it.

Markers used in this deck:

- (r1) **D-E***: the PRD r1 decision a string rests on. No string in this deck is pending or proposed any more.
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
| Waiting for your decision | label and filter notice for records held by a pending decision | stuck, blocked, overdue, on hold | "Blocked" is taken by Blocked Application. (r1) D-E9 |
| Application / Applications | count noun in due counts and the email | job, submission, record (for the whole thing) | `CONTEXT.md` |
| Records | count noun in the waiting line only | items, entries | Gherkin quotes "{n} records" verbatim for E5.5 |
| You / Automatic, 12 months | "Deleted by" values | Candidate, System, Auto, Expired | PRD and Gherkin verbatim |
| Retention | section title and email section heading | Data lifecycle, Storage | Unchanged r4 title |
| Resume / paused | "paused with automation", "after you resume" | suspended, frozen | Matches "Resume automation" and `C-PAUSE-*` |

### Copy deck

| Key (slot ID) | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|
| C-RET-0 `privacy.retention.title` | `/privacy` Retention | always | Retention | 12 | — | Unchanged r4 string |
| C-RET-1 `privacy.retention.rule` | `/privacy` Retention, section description | always | Detailed records are deleted automatically 12 months after creation, on the same date one year later. This covers documents, answers and Outcomes. Minimal records stay to block duplicates. | 210 (30 words; this text is 28) | E5.1 "The Retention section says detailed records are deleted automatically" | **Replaces `C-DATA-1`.** Follows the E5.1 Gherkin wording. If it must shrink, cut the middle sentence first, per the slot. Says no hour. (r1) D-E8: always on with no Candidate setting, so the rule states no condition. The operator switch (E3.8) is not Candidate-visible |
| C-RET-2 `privacy.retention.due.label` | Retention facts `dt` | always | Due in the next 30 days | 30 | E5.2 | |
| C-RET-3 `privacy.retention.due.value` | Retention facts `dd` | count ≥ 1 | one: 1 Application, on {date}<br>other: {n} Applications, the first on {date}<br>date missing: one "1 Application", other "{n} Applications" | 50 | E5.2 "shows 3 Applications due … earliest expiry date "24 Oct 2026"" | Date-missing form is the contract-bug fallback from spec §5. Never render "on null". (r1) Under launch grace (D-E5) `{date}` is the grace end date |
| C-RET-4 `privacy.retention.due.none` | Retention facts `dd` | count = 0 | No Applications are due in the next 30 days. | 50 (8 words) | E5.2 "says no records are due in the next 30 days" | (r1) D-E6. Gherkin asserts by meaning, so "Applications" for "records" holds and matches `C-RET-3` |
| C-RET-5 `privacy.retention.due.link` | Retention facts link | count ≥ 1 | one: Show this Application<br>other: Show these Applications | 26 | — | Accessible name `C-RET-A1` |
| C-RET-6 `privacy.retention.waiting.value` | Retention facts `dd`, warning text + `Hand` | waiting ≥ 1 | other: {n} records are past 12 months and wait for your decision<br>one: 1 record is past 12 months and waits for your decision | 64 (11 words) | E5.5 outline (2026-11-19 row) and "follows the link in …" | (r1) D-E9. `one` is the Candidate's singular from PRD r1; `other` is the PRD and Gherkin text. Counts only records 30 or more days past their date (D-E12, E5.8) |
| C-RET-7 `privacy.retention.waiting.link` | Retention facts link | waiting ≥ 1 | one: Review it<br>other: Review them | 14 | E5.5 | (r1) D-E9. Accessible name `C-RET-A2` |
| C-RET-8 `privacy.retention.minimalHelp` | Retention helper, muted | always | Minimal records stay until you clear them.<br>Link: See minimal records | 45 + 20 | — | Link to `#records` |
| C-RET-9 `privacy.retention.runFailed` | Retention alert title, no body | latest finished run `failed` | Automatic deletion failed on {date}. It will try again tomorrow. | 75 (11 words) | E6.4 "Automatic deletion failed on 20 Oct 2026. It will try again tomorrow." | PRD and Gherkin verbatim. `{date}` is the failed run's WAT date. Stays through a paused run (E6.4 boundary scenario) |
| C-RET-10 `privacy.retention.paused` | Retention note, `Pause` icon | global pause on | Automatic deletion is paused with automation. It catches up after you resume. | 80 (12 words) | E3.3 | (r1) D-E3: the global pause stops expiry; the PRD r1 designer handoff keeps this slot |
| C-RET-11 `privacy.retention.waiting.label` | Retention facts `dt` | waiting ≥ 1 | Waiting for your decision | 26 | E5.5 | (r1) D-E9 |
| C-RET-12 `applications.retentionFilter.due` | `/applications?retention=due` notice | filter active | Due in the next 30 days, earliest first. | 45 | — | Same opening as `C-RET-2` so the link and the list name the same thing |
| C-RET-12w `applications.retentionFilter.waiting` | `/applications?retention=waiting` notice | filter active | Past 12 months, waiting for your decision, earliest first. Each is deleted after you decide. | 95 (15 words) | E5.5 "the Application list shows "R-1042" and "L-77"" | (r1) D-E9, D-E11. "Each is deleted after you decide" names the only way out without promising a night |
| C-RET-12a `applications.retentionFilter.showAll` | filtered list link | filter active | Show all Applications | 22 | — | Removes `?retention` |
| C-RET-12e `applications.retentionFilter.empty` | filtered list, soft muted fill | filter active, 0 rows | No Applications match right now. | 35 | — | "right now" covers the case where a run changed the count since `/privacy` loaded |
| C-RET-13 `application.expiry.label` | Application detail `dl` `dt` | details exist | Detailed records expire | 24 (3 words) | E5.2 | Wraps to 2 lines at 375; allowed by the spec |
| C-RET-13s `applications.columns.expires` | `/applications` column header | always | Expires | 8 | — | (r1) D-E11: the column is kept (E5.7) |
| C-RET-14 `application.expiry.value` | detail `dd`, list cell | `expiresOn` set | {date} | 11 | E5.2 "shows the expiry date "20 Oct 2026"" | Date only, `<time dateTime="YYYY-MM-DD">` |
| C-RET-14s `applications.row.expires` | `/applications` row list < 768px, meta fragment | `expiresOn` set | Expires {date} | 20 | — | Appended after "Created {date}" with " · ". (r1) D-E11, E5.7 |
| C-RET-15 `application.expiry.waiting` | detail `dd` suffix, warning + `Hand` | past expiry, pending decision | Kept until you decide. | 24 (4 words) | E3.6 | (r1) D-E9; also shown 1 to 29 days past the date (D-E12, E5.8). Renders as "20 Oct 2026. Kept until you decide." |
| C-RET-15b `application.expiry.inFlight` | detail `dd` suffix, `LoaderCircle` | past expiry, generating or submitting | Deleted once the current step finishes. | 42 (6 words) | E3.5 | Renders as "20 Oct 2026. Deleted once the current step finishes." No hour |
| C-RET-16h `privacy.records.columns.deletedBy` | minimal records column header | always | Deleted by | 12 | E5.3 | |
| C-RET-16 `privacy.records.deletedBy.candidate` | minimal records cell | `deletedBy = candidate` | You | 3 | E5.3 "shows deleted by "You"" | Verbatim. Also for rows backfilled as `candidate` |
| C-RET-17 `privacy.records.deletedBy.expiry` | minimal records cell | `deletedBy = expiry` | Automatic, 12 months | 20 | E5.3 "shows deleted by "Automatic, 12 months"" | Verbatim. `whitespace-nowrap` from md |
| C-RET-18 `privacy.records.row.meta` | minimal records < 768px | always | {date} · {finalStatus} · {deletedBy} | template | — | `deletedBy` absent (old API): "{date} · {finalStatus}". Never guess "You" |
| C-RET-19 `application.minimal.deletedAutomatically` | minimal record view header line | `deletedBy = expiry` | Detailed records were deleted automatically on {date}, after 12 months. This minimal record still blocks duplicate Applications. | 140 (22 words; this text is 19) | E2.4; E5.2 "shows the minimal record view" | Parallel to `C-DATA-3`, which stays for `candidate`. "after 12 months" stays true when grace, a pause or a pending decision held it longer |
| C-RET-20 `email.dailySummary.retention` | E3 section 7 body, HTML and plain text | that day's run deleted ≥ 1 | one: Detailed records of 1 Application were deleted automatically today, after 12 months. Its minimal record stays.<br>other: Detailed records of {n} Applications were deleted automatically today, after 12 months. Their minimal records stay. | 125 (16 words) | E5.4 "one line with the count 3 of Applications deleted automatically" | (r1) D-E7. Names no company, role or requisition. Absent at 0 |
| C-RET-20h `email.dailySummary.retention.heading` | E3 section heading | same as C-RET-20 | Retention | 12 | E5.4 | (r1) D-E7. Section 7, after "Spend"; the status line moves to 8 |
| C-RET-21 `email.dailySummary.retention.link` | E3 link label | same as C-RET-20 | See minimal records | 20 | E5.4 | (r1) D-E7. Target `{base}/privacy#records`; plain text prints the URL after the label |
| C-RET-22 `privacy.retention.graceStarts` | `/privacy` Retention, note line, `CalendarClock` | `graceEndsOn` non-null, any due count | Automatic deletion starts on {date}. | 60 (10 words; this text is 5 plus the date) | E4.6/E5.6 "the Retention section shows that automatic deletion starts on "1 Dec 2026"" | (r2) DR9-01, design-review F-FE9-01 ruling. `{date}` is `formatWatDate(graceEndsOn)`. Says no hour and offers no setting (D-E5). "Starts on" stays true when a pause delays the first run. Shown with or without `C-RET-3`, which keeps its grace date |
| C-RET-A1 `privacy.retention.due.linkLabel` | accessible name of `C-RET-5` | count ≥ 1 | one: Show this Application, due in the next 30 days<br>other: Show these Applications, {n} due in the next 30 days | 60 | — | (r3) CR9-02, WCAG 2.2 2.5.3 Label in Name. The name starts with the visible `C-RET-5` text, word for word. Render the visible text plus an sr-only suffix (one ", due in the next 30 days", other ", {n} due in the next 30 days") and no `aria-label`. See Accessibility text |
| C-RET-A2 `privacy.retention.waiting.linkLabel` | accessible name of `C-RET-7` | waiting ≥ 1 | one: Review it, 1 record waiting for your decision<br>other: Review them, {n} records waiting for your decision | 55 | — | (r1) D-E9. (r3) CR9-02, WCAG 2.2 2.5.3. The name starts with the visible `C-RET-7` text, word for word. Render the visible text plus an sr-only suffix (one ", 1 record waiting for your decision", other ", {n} records waiting for your decision") and no `aria-label` |
| C-RET-A3 `applications.row.expires.none` | `/applications` Expires cell | `expiresOn` null | Visible: — (glyph, `aria-hidden`)<br>sr-only: No expiry date | 4 words | — | (r2) Accepted by the design review as built: `<span aria-hidden="true">—</span><span class="sr-only">No expiry date</span>`. The glyph is a cell filler, not prose, so the no-em-dash rule does not apply. The < 768px row omits the "· Expires" fragment |

Slot count: (r2) 34 `C-RET-*` slots filled (`C-RET-0` to `-22`, with `-12w`, `-12a`, `-12e`, `-13s`, `-14s`, `-15b`, `-16h`, `-20h`, `-A1`, `-A2`, `-A3`).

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
- (r2) Retention, launch grace, zero due: "Automatic deletion starts on 1 Dec 2026." / "Due in the next 30 days" / "No Applications are due in the next 30 days."
- Detail past expiry, Blocked Application: "Detailed records expire" / "20 Oct 2026. Kept until you decide."
- Daily summary, 3 deleted: "Retention" / "Detailed records of 3 Applications were deleted automatically today, after 12 months. Their minimal records stay." / "See minimal records".

### Launch copy

**Not in scope.**

### Accessibility text

| Element | Text | Notes |
|---|---|---|
| Retention region | named by its heading "Retention" (`aria-labelledby="retention-heading"`) | No extra string |
| `C-RET-5` link | `C-RET-A1` ("Show these Applications, {n} due in the next 30 days") | Visible text alone is vague out of context. (r3) The name starts with the visible text (WCAG 2.5.3), so a speech-input user can say "click Show these Applications" |
| `C-RET-7` link | `C-RET-A2` ("Review them, {n} records waiting for your decision") | (r1) D-E9. (r3) The name starts with the visible text (WCAG 2.5.3) |
| (r3) Other links in this deck: `C-RET-8` "See minimal records", `C-RET-12a` "Show all Applications", `C-RET-21` email link | none; the visible text is the name | (r3) Checked for CR9-02: no `aria-label`, so they pass 2.5.3. `C-RET-A3` labels a table cell, not a control, and its glyph is `aria-hidden`, so 2.5.3 does not apply |
| `Hand`, `TriangleAlert`, `Pause`, `CalendarClock`, `LoaderCircle` icons | none, `aria-hidden` | The text carries the meaning |
| `/applications` Expires cell with `expiresOn` null | visible "—", sr-only "No expiry date" | (r2) Slot `C-RET-A3` `applications.row.expires.none`, accepted by the design review; see the copy deck row |
| Dates | `<time dateTime="YYYY-MM-DD">{date}</time>` | No extra string |

### Conflicts

(r1) **None open.** Both earlier conflicts are closed:

- (r1) Closed, was BLOCKER[gherkin]: `automatic-expiry.feature` line 583 said "1 records are past 12 months and wait for your decision". The Candidate chose "1 record is past 12 months and waits for your decision" (PRD r1, D-E9 and the Gherkin handoff). The deck uses it as `C-RET-6` `one`; the Gherkin row is being fixed to match.
- (r1) Closed, was BLOCKER[designer]: the `/applications` Expires cell with `expiresOn` null uses "—" and sr-only "No expiry date" without a slot ID. It stays a proposal for the designer, not a blocker: add `C-RET-A3` `applications.row.expires.none` with those strings. The deck carries the text under Accessibility text.
- (r2) Closed, was BLOCKER[copywriter] DR9-01: `C-RET-22` had no deck string. Filled above. `C-RET-A3` is now a deck row.
- (r3) Closed, was BLOCKER[copywriter] CR9-02: `C-RET-A1` and `C-RET-A2` replaced the visible link text instead of containing it. Rewritten above. Frontend: drop the `aria-label`, add the sr-only suffix, and update the `getByRole("link", { name })` assertions.

### TL;DR for downstream agents

The deck is `epics/active/EPIC-0001-job-application-assistant/copy-deck-12-month-expiry.md`. Keys are the Designer's `C-RET-*` IDs and their deck keys, and they are authoritative. Frontend reads them, not the prose in the spec. Delete `C-DATA-1` from `copy.ts` and render `C-RET-1` in its place. Every count string has `one` and `other` forms; pick by n. QA asserts four strings verbatim: "You", "Automatic, 12 months", the E6.4 failure line, and the E5.5 waiting line, whose `one` form is "1 record is past 12 months and waits for your decision" (r1). (r1) No string is pending or proposed: PRD r1 decisions D-E1 to D-E14 settle them, and each row cites its decision (D-E3 paused note, D-E5 grace date, D-E6 no-records line, D-E7 daily summary, D-E8 always-on rule, D-E9 waiting for a decision, D-E11 Expires column and filters, D-E12 the 1 to 29 day gap).
