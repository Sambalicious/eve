# Design spec addendum: automatic 12-month expiry

EPIC-0001. Spec mode. Input: `prd-12-month-expiry.md` (sha256 0142c95c…ae81). Extends `design-spec.r4.md` and `DESIGN.md`. Specs only.

## TL;DR

- Surfaces: `/privacy` Retention section (rule `C-RET-1` replaces `C-DATA-1`; "Due in the next 30 days" row; "Waiting for your decision" row only when above zero; failed-run alert; paused note), a "Detailed records expire" item in the Application detail header `dl`, an "Expires" column and `?retention=due|waiting` filter on `/applications`, a "Deleted by" column in minimal records, `C-RET-19` on the minimal record view, and one line in the daily summary.
- No new primary action, toast, dialog or email. No keep/postpone control and no on/off setting (PRD non-goals, PENDING-1). Early deletion stays in the existing overflow menu.
- Weight: due soon is plain neutral; waiting for a decision is strong warning with `Hand`; failed run is an outline warning alert inside the section (it retries by itself).
- Everything about "waiting for your decision" (`C-RET-6`, `-7`, `-11`, `-12w`, `-15`, `-A2`, the `waiting` filter) depends on PENDING-2. The paused note `C-RET-10` depends on PROPOSAL-3.
- Inside the approved shell and layouts; no layout or breakpoint change.

## 1. Scope and surfaces

Grounded in the built web app in this worktree:

- `apps/web/src/pages/privacy/ui/privacy-page.tsx` and `minimal-records.tsx`. `/privacy` is a 960px column of `Section`s with `layout="split"`: AI provider, Retention (`RetentionSection`, renders `C-DATA-1` from `entities/requisition-record/model/copy.ts`), Minimal requisition records (`#records`; a table from md, a row list below 768px).
- `apps/web/src/pages/application-detail/ui/application-detail-page.tsx`. Header: title and overflow menu, a meta line (status badge, "Career Profile version {n}", "Created {date}", employer link), then a `dl` grid (2 columns, 4 from sm) holding Requisition ID, How it was sent, Submitted and Employment type. Deleted details switch the same route to `MinimalRecordView`.
- `apps/web/src/components/application-list/ui/application-list.tsx`. `/applications` table with Select, Application, Requisition ID, Status and Created columns, and a row list below 768px. Filter tabs are not built yet.
- Daily summary E3 in `design-spec.r4.md` §Email templates.

The shell (sidebar, header, inset panel), widths, breakpoints, `Section` split layout, table and row-list patterns stay as approved. This addendum adds content inside them.

| User story (PRD) | Surface | AC |
|---|---|---|
| 1. Automatic deletion after 12 months | Retention section rule text; detail "Detailed records expire" | E5.1, E5.2 |
| 2. Minimal record kept | Rule text; minimal records "Deleted by"; minimal record view | E5.1, E5.3 |
| 3. See what went and what is due | Due-in-30-days row; `/applications?retention=due`; summary line; failed-run alert | E5.2, E5.4, E6.4 |
| 4. Pending decisions left alone | "Waiting for your decision" row; `/applications?retention=waiting`; detail "Kept until you decide" | E5.5 (PENDING-2) |

### UX flows

F-R1. Check what is due (happy path)
1. The Candidate opens Data and privacy (`/privacy`), or follows the summary-email link to `/privacy#retention`.
2. Retention shows the rule (`C-RET-1`), then the "Due in the next 30 days" row: count and earliest date (`C-RET-3`), or `C-RET-4`.
3. "Show these Applications" (`C-RET-5`) opens `/applications?retention=due`, sorted by expiry date, earliest first, with `C-RET-12` above the list.
4. The Candidate opens one. Its header `dl` shows "Detailed records expire" with the date (`C-RET-14`). To keep nothing longer, they can delete now from the existing overflow menu (`C-CONFIRM-11`, unchanged). There is no keep or postpone action (PRD non-goal).

F-R2. After an automatic run
1. At 03:00 WAT the worker deletes due records. No toast or email that night.
2. The 21:00 daily summary carries `C-RET-20` with the count, linking to `/privacy#records`. No line when the count is zero.
3. In `#records`, each row's "Deleted by" reads `C-RET-17` ("Automatic, 12 months") or `C-RET-16` ("You").
4. Opening a deleted Application (link, bookmark or email) shows the minimal record view with `C-RET-19` in place of `C-DATA-3`.

F-R3. Pending decision past expiry (PENDING-2)
1. An Uncertain Submission, Blocked Application, queued submission or sample awaiting review is 30 days or more past its expiry date.
2. Retention shows "Waiting for your decision" with `C-RET-6` and the link `C-RET-7` to `/applications?retention=waiting`.
3. The detail page shows the expiry date with `C-RET-15`. Once the Candidate resolves it, the next 03:00 run deletes it.

Failure path F-R4. A run failed: Retention shows `C-RET-9` until a later run completes. No Candidate action exists or is offered.

Failure path F-R5. The retention data fails to load: the rule text still shows (static copy); the facts area shows `C-ERR-1` with "Try again".

Prerequisite: signed in (F0). No other prerequisite; retention runs without an approved AI provider.

### References

Mobbin was not searched (brief: optional). Composition reuses the approved Eve patterns above. Public products drawn from: Google Takeout/My Activity auto-delete ("Auto-delete activity older than 18 months", shown as a rule plus next deletion date) and Slack's message retention settings (rule sentence, then a fact line). Adopted: rule as one sentence, then dated facts. Rejected: a per-item "keep" control and a settings toggle (PRD non-goals, PENDING-1).

## 2. Blueprints

All screens sit inside the approved shell. Widths, breakpoints, `Section` split layout (title left from lg), table from md and row list below 768px are unchanged. Numbers and dates use tabular figures and `formatWatDate` (WAT, for example "20 Oct 2026").

### B1. Data and privacy, Retention section (`/privacy#retention`)

- **Goal**: know the rule and what goes next.
- **Primary action**: none in this section. The page keeps its one primary button ("Approve Anthropic" in AI provider, when shown). The two links are plain links.
- **Reading order**:
  1. Section title `C-RET-0` ("Retention", unchanged string, new `id="retention"` on the section and `id="retention-heading"` on the heading).
  2. Rule `C-RET-1` (replaces `C-DATA-1`). From lg it sits under the title on the left as the section description; below lg it sits under the title.
  3. Facts list (`dl`, hairline between rows, 12px row padding):
     - a. Failed-run alert `C-RET-9` above the list, only when the latest finished run failed (E6.4).
     - b. Paused note `C-RET-10`, only while the global pause is on (PROPOSAL-3).
     - c. Row "Due in the next 30 days" (`C-RET-2`): value `C-RET-3`, or `C-RET-4` at zero. Link `C-RET-5` only when the count is above zero.
     - d. Row "Waiting for your decision" (`C-RET-11`): value `C-RET-6`, link `C-RET-7`. **Rendered only when the count is above zero** and only if PENDING-2 is "skip until resolved".
  4. Helper `C-RET-8`: minimal records stay; link "See minimal records" to `#records`.
- **Disclosure**: the list of Applications behind each count is on `/applications?retention=…` (B3). Exactly what is deleted stays in `C-DATA-2` and `C-CONFIRM-11`; it is not repeated here.
- **Loading**: rule text renders at once (static). The facts list shows two skeleton rows (same height as the loaded rows).
- **Error**: rule stays; facts area shows `LoadErrorAlert` (`C-ERR-1`, "Try again").

375px:

```
┌─────────────────────────────────────┐
│ Retention                           │  C-RET-0  section title
│ Detailed records are deleted        │  C-RET-1  rule (≤ 30 words)
│ automatically 12 months after you   │
│ created them. Minimal records stay. │
│                                     │
│ ┌─────────────────────────────────┐ │  C-RET-9  only after a failed run
│ │ ⚠ Automatic deletion failed on  │ │  (warning alert, inside section)
│ │   21 Oct 2026. It will try      │ │
│ │   again tomorrow.               │ │
│ └─────────────────────────────────┘ │
│ ⏸ Paused while automation is        │  C-RET-10 only while globally paused
│   paused.                           │
│ ─────────────────────────────────── │
│ Due in the next 30 days             │  C-RET-2  (dt, 12.5px muted)
│ 3 Applications, the first on        │  C-RET-3  (dd, 14px)
│ 20 Nov 2026                         │
│ Show these Applications →           │  C-RET-5  link
│ ─────────────────────────────────── │
│ Waiting for your decision           │  C-RET-11 (only if n > 0, PENDING-2)
│ ✋ 2 records are past 12 months and  │  C-RET-6  warning text shade + icon
│   wait for your decision            │
│ Review them →                       │  C-RET-7  link
│ ─────────────────────────────────── │
│ Minimal records stay until you      │  C-RET-8  helper, muted 13px
│ clear them. See minimal records     │           link → #records
└─────────────────────────────────────┘
```

1280px (split layout, 960px column):

```
┌──────────────────────────────────────────────────────────────────────────────┐
│ Retention                      │ ⚠ Automatic deletion failed on 21 Oct 2026. │ C-RET-9
│                                │   It will try again tomorrow.               │
│ Detailed records are deleted   │ ─────────────────────────────────────────── │
│ automatically 12 months after  │ Due in the next 30 days                     │ C-RET-2
│ you created them. Minimal      │ 3 Applications, the first on 20 Nov 2026    │ C-RET-3
│ records stay.                  │ Show these Applications →                   │ C-RET-5
│  (C-RET-1 as description)      │ ─────────────────────────────────────────── │
│                                │ Waiting for your decision                   │ C-RET-11
│                                │ ✋ 2 records are past 12 months and wait for │ C-RET-6
│                                │   your decision   Review them →             │ C-RET-7
│                                │ ─────────────────────────────────────────── │
│                                │ Minimal records stay until you clear them.  │ C-RET-8
│                                │ See minimal records                         │
└──────────────────────────────────────────────────────────────────────────────┘
```

From lg each `dt`/`dd` pair stays stacked (label above value), as in the Application detail `dl`; the link wraps under the value when it does not fit on the value's line.

Zero state (nothing due, nothing waiting, no failure): one row, "Due in the next 30 days" / `C-RET-4`, then `C-RET-8`. No empty fill: a fact with value zero is a fact, not an empty list.

### B2. Application detail header (`/applications/:applicationId`)

- **Goal**: unchanged (the full record of what was sent). This adds one fact.
- **Primary action**: unchanged. No new action. Deleting early stays in the overflow menu.
- **Reading order** (only the change): in the header `dl`, add the item "Detailed records expire" (`C-RET-13`) as the **last** item, after Employment type. Value: `C-RET-14`, extended by `C-RET-15` or `C-RET-15b` by state (feedback matrix). It renders only while details exist (`expiresOn` not null). The "Created {date}" meta line is unchanged.
- **Disclosure**: the rule is not explained here; `C-RET-13` is a plain label with no link. The rule lives on `/privacy#retention`.

375px (2-column grid, unchanged):

```
┌─────────────────────────────────────┐
│ Senior Data Analyst at Acme    [⋯] │
│ ✓ Confirmed Submission              │
│ Career Profile version 3            │
│ Created 20 Oct 2025 · Employer page │
│                                     │
│ Requisition ID    How it was sent   │
│ R-10293           Automatic         │
│ Submitted         Employment type   │
│ 20 Oct 2025 09:14 Direct employment │
│ Detailed records                    │  C-RET-13 (dt; wraps, ≤ 3 words)
│ expire                              │
│ 20 Oct 2026                         │  C-RET-14
└─────────────────────────────────────┘
```

Past due and waiting (PENDING-2):

```
│ Detailed records expire             │
│ ✋ 20 Oct 2026. Kept until you       │  C-RET-14 + C-RET-15, warning text + Hand icon
│   decide.                           │  dd spans both columns (col-span-2)
```

1280px (4-column grid, unchanged): the new item takes the next cell in the grid; in the past-due state the `dd` spans 2 columns.

```
│ Requisition ID   How it was sent   Submitted          Employment type   │
│ R-10293          Automatic         20 Oct 2025 09:14  Direct employment │
│ Detailed records expire                                                  │
│ 20 Oct 2026                                                              │
```

### B3. Applications list (`/applications`) and the retention filter

- **Goal**: see which Applications go when.
- **Change 1**: a new column "Expires" (`C-RET-13s`) after "Created", tabular date (`C-RET-14`). Below 768px the row's meta line appends "· Expires {date}" (`C-RET-14s`).
- **Change 2**: `?retention=due` and `?retention=waiting` filter the list. A notice line above the table shows `C-RET-12` or `C-RET-12w` and a "Show all Applications" link (`C-RET-12a`) that removes the parameter. Sort: expiry date ascending. Bulk delete keeps working inside the filter. Empty result: `C-RET-12e` in the soft muted fill. An unknown `retention` value is ignored (full list), with no error.
- Filter tabs from F9 are not built yet (OPEN[frontend-engineer] in the code). When they land, the retention filter stays a URL parameter, not a tab.

375px:

```
┌─────────────────────────────────────┐
│ Applications                        │
│ Due in the next 30 days, earliest   │  C-RET-12
│ first. Show all Applications        │  C-RET-12a link
│ ─────────────────────────────────── │
│ ☐ Senior Data Analyst at Acme       │
│   R-10293 · ✓ Confirmed Submission  │
│   Created 20 Oct 2025 · Expires     │  C-RET-14s
│   20 Oct 2026                       │
└─────────────────────────────────────┘
```

1280px:

```
│ Due in the next 30 days, earliest first.  Show all Applications            │
│ ☐ │ Application                 │ Requisition ID │ Status     │ Created     │ Expires     │
│ ☐ │ Senior Data Analyst at Acme │ R-10293        │ ✓ Confirmed│ 20 Oct 2025 │ 20 Oct 2026 │
```

### B4. Minimal requisition records (`/privacy#records`)

- **Change**: a new column "Deleted by" (`C-RET-16h`) after "Final status", before the Clear column. Value `C-RET-16` ("You") or `C-RET-17` ("Automatic, 12 months"). Plain text, no badge: it is a settled, secondary fact.
- Below 768px the existing meta line becomes "{date} · {final status} · {deleted by}" (`C-RET-18` joins them).
- `C-DATA-2` (help) is unchanged; it already says "After detailed records are deleted", which covers both paths.

1280px:

```
│ Company │ URL               │ Requisition ID │ Date        │ Final status │ Deleted by           │       │
│ Acme    │ https://acme.wd…  │ R-10293        │ 20 Oct 2025 │ Confirmed    │ Automatic, 12 months │ Clear │
│ Globex  │ https://boards.…  │ G-77           │ 3 Jan 2026  │ Rejection    │ You                  │ Clear │
```

375px:

```
│ Acme                                │
│ https://acme.wd1.myworkdayjobs.com/…│
│ R-10293                             │
│ 20 Oct 2025 · Confirmed ·           │  C-RET-18
│ Automatic, 12 months                │
│ [Clear]                             │
```

### B5. Minimal record view (`/applications/:id` after deletion)

- **Change**: the header line `C-DATA-3` is chosen by `deletedBy`: `candidate` keeps `C-DATA-3`; `expiry` shows `C-RET-19`. `C-DATA-6` (email link) is unchanged. A "Deleted by" field is not added; the line already says it.

### B6. Daily summary email (E3)

- **Change**: one new line, `C-RET-20`, as a new section 7 "Retention" placed after "Spend" and before the status line, **only when that day's run deleted one or more Applications** (PROPOSAL-7). It links to `{base}/privacy#records` (`C-RET-21`). The plain-text part carries the same line and URL. Subject and preheader are unchanged. No line on zero; no other retention line (not for due counts, failures or pauses).
- Which run counts: the 03:00 run of the same WAT date as the summary (the summary goes at 21:00 the same day).

## 3. Feedback matrix

No new toast, dialog or email. Automatic deletion happens while the Candidate is away, so every signal is a status shown where they look next. Manual deletion feedback (`C-CONFIRM-11/12`, `C-DATA-4`) is unchanged.

| Event | Pattern | Tone | Weight | Icon | Copy slot | Recovery action |
|---|---|---|---|---|---|---|
| Retention facts load | skeleton rows, then facts | neutral | plain | none | `C-RET-2..7` | none |
| Retention facts fail to load | inline alert panel in the section | destructive | strong | `CircleAlert` | `C-ERR-1` | "Try again" |
| Nothing due in 30 days | fact row | neutral | plain | none | `C-RET-4` | none |
| 1+ due in 30 days | fact row + link | neutral | plain | `CalendarClock` | `C-RET-3`, `C-RET-5` | open filtered list; optional manual delete |
| 1+ past expiry by 30+ days, waiting (PENDING-2) | fact row, warning text shade | warning | strong (the Candidate must act to let it go) | `Hand` | `C-RET-6`, `C-RET-7` | open `?retention=waiting`, resolve each |
| Latest run failed (E6.4) | persistent alert panel inside the section (not a page banner: nothing is lost and nothing to do) | warning | outline | `TriangleAlert` | `C-RET-9` | none; next run retries. Cleared when a later run completes |
| Global pause on (PROPOSAL-3) | note line above facts | warning | plain | `Pause` | `C-RET-10` | the existing header "Resume automation" |
| Run skipped during pause, then caught up | no extra UI; due count drops after the run | — | — | — | — | — |
| Launch grace (PROPOSAL-5) | due row shows the grace date as earliest date | neutral | plain | `CalendarClock` | `C-RET-3` | none |
| Detail: details exist, not due | `dl` item | neutral | plain | none | `C-RET-13`, `C-RET-14` | none |
| Detail: due within 30 days | `dl` item | neutral | plain | none | `C-RET-14` | none. Not urgent: deletion is the expected outcome |
| Detail: past expiry, in flight (generating, submitting) | `dl` item + suffix | info | outline | `LoaderCircle` (static under reduced motion) | `C-RET-14` + `C-RET-15b` | none; goes on the next run after it finishes |
| Detail: past expiry, waiting for decision (PENDING-2) | `dl` item + suffix | warning | strong | `Hand` | `C-RET-14` + `C-RET-15` | the page's existing decision controls |
| Automatic deletion done (Candidate on the page at 03:00 or returns later) | route renders the minimal record view on next fetch | neutral | plain | none | `C-RET-19` | "Clear record" (existing) |
| Daily summary after 1+ automatic deletions | email line | neutral | plain | none (email) | `C-RET-20` | link to `#records` |
| Filtered list empty | soft muted fill in the list area | neutral | plain | none | `C-RET-12e` | `C-RET-12a` |
| Retention filter list load fails | existing list error | destructive | strong | `CircleAlert` | `C-ERR-1` | "Try again" |

### Status map

| Status | Weight | Tone | Icon | Why this weight |
|---|---|---|---|---|
| Due in the next 30 days | plain | neutral | `CalendarClock` | Expected outcome of a rule the Candidate knows; no action needed |
| Waiting for your decision (past 12 months) | strong | warning | `Hand` | Only the Candidate's action ends it; reuses the "Held for your review" icon |
| Automatic deletion failed | outline | warning | `TriangleAlert` | Retries by itself; nothing is lost; no action exists |
| Paused with automation | plain | warning | `Pause` | Already shown by the global pause banner; this only explains the effect here |
| Deleted by: You / Automatic, 12 months | plain | neutral | none | Settled history in a table column; text only |

## 4. Copy slots

IDs follow the existing catalogue (`C-AREA-n`) so they sit next to `C-DATA-*`; the `screen.element.state` key is given for the copy deck. Draft strings are intent examples only; the Copywriter owns the words. Budgets are maximums. "Gherkin" cites the post-MVP outlines in `gherkin/data-retention-and-privacy.feature` (lines 92 and 175) where relevant; the restarted Gherkin worker may renumber them.

| ID | Deck key | Screen/Component | Situation | Condition | Intent | Budget | Gherkin |
|---|---|---|---|---|---|---|---|
| C-RET-0 | `privacy.retention.title` | `/privacy` Retention | section title | always | Unchanged "Retention" | 1 word | — |
| C-RET-1 | `privacy.retention.rule` | `/privacy` Retention | rule text. **Replaces `C-DATA-1`** | always | Detailed records (documents, answers, Outcomes) are deleted automatically on the same date one year after the Application was created. Minimal records stay to block duplicates. Must not say "nothing is deleted automatically". Must not promise an exact hour (the run is 03:00 WAT and can be delayed by a pause or a skip) | ≤ 30 words (body budget 25 + 5: the PRD requires both the rule and "minimal records stay"; the list of what is deleted may be cut first) | E5.1; retires the `@r5` scenario at line 142 |
| C-RET-2 | `privacy.retention.due.label` | Retention facts | `dt` | always | Names the 30-day window | ≤ 5 words | — |
| C-RET-3 | `privacy.retention.due.value` | Retention facts | `dd` | count ≥ 1 | `{n}` Applications and the earliest expiry date `{date}`. Plural-aware (1 Application / n Applications). When `{n}` = 1, the date is that Application's date | ≤ 10 words | E5.2 |
| C-RET-4 | `privacy.retention.due.none` | Retention facts | `dd` | count = 0 | Nothing is due in the next 30 days | ≤ 8 words | E5.2 (PROPOSAL-6) |
| C-RET-5 | `privacy.retention.due.link` | Retention facts | link | count ≥ 1 | Opens the list of those Applications | ≤ 4 words | — |
| C-RET-6 | `privacy.retention.waiting.value` | Retention facts | `dd` | waiting ≥ 1. **PENDING-2** | PRD text: "{n} records are past 12 months and wait for your decision". Plural-aware. Say what blocks deletion is the Candidate's decision | ≤ 12 words | E5.5 |
| C-RET-7 | `privacy.retention.waiting.link` | Retention facts | link | waiting ≥ 1. **PENDING-2** | Opens the filtered list to resolve them | ≤ 3 words | E5.5 |
| C-RET-8 | `privacy.retention.minimalHelp` | Retention | helper + link label | always | Minimal records stay until the Candidate clears them; link label to `#records` | ≤ 12 words + ≤ 4-word link | — |
| C-RET-9 | `privacy.retention.runFailed` | Retention alert | alert title (no body) | latest finished run `failed` | PRD text: "Automatic deletion failed on {date}. It will try again tomorrow." Nothing to do | ≤ 14 words | E6.4 |
| C-RET-10 | `privacy.retention.paused` | Retention note | note | global pause on. Depends on PROPOSAL-3 | Automatic deletion waits while automation is paused; it catches up after resume | ≤ 12 words | E3.3 |
| C-RET-11 | `privacy.retention.waiting.label` | Retention facts | `dt` | waiting ≥ 1. **PENDING-2** | Names the state | ≤ 4 words | — |
| C-RET-12 | `applications.retentionFilter.due` | `/applications?retention=due` | notice line | filter active | Showing Applications due in the next 30 days, earliest first | ≤ 12 words | — |
| C-RET-12w | `applications.retentionFilter.waiting` | `/applications?retention=waiting` | notice line | filter active. **PENDING-2** | Showing records past 12 months that wait for a decision; resolving each lets it be deleted | ≤ 16 words | E5.5 |
| C-RET-12a | `applications.retentionFilter.showAll` | filtered list | link | filter active | Return to the full list | ≤ 4 words | — |
| C-RET-12e | `applications.retentionFilter.empty` | filtered list | empty fill | filter active, 0 rows | None match now (counts can change after a run) | ≤ 10 words | — |
| C-RET-13 | `application.expiry.label` | Application detail `dl` | `dt` | details exist | Names the date detailed records go | ≤ 4 words | E5.2 |
| C-RET-13s | `applications.columns.expires` | `/applications` table | column header | always | Short form of C-RET-13 | 1 word | — |
| C-RET-14 | `application.expiry.value` | detail, list | `dd` / cell | `expiresOn` set | The WAT date `{date}` in the house format | date only | E5.2 |
| C-RET-14s | `applications.row.expires` | `/applications` row list < 768px | meta fragment | `expiresOn` set | "Expires {date}" | ≤ 3 words + date | — |
| C-RET-15 | `application.expiry.waiting` | Application detail | `dd` suffix | past expiry, pending decision. **PENDING-2** | Kept past the date until the Candidate decides | ≤ 6 words | E3.6 |
| C-RET-15b | `application.expiry.inFlight` | Application detail | `dd` suffix | past expiry, generating or submitting | Goes after the current step finishes | ≤ 8 words | E3.5 |
| C-RET-16h | `privacy.records.columns.deletedBy` | minimal records table | column header | always | Names who deleted | ≤ 2 words | E5.3 |
| C-RET-16 | `privacy.records.deletedBy.candidate` | minimal records | cell | `deletedBy = candidate` | PRD text: "You" | 1 word | E5.3 |
| C-RET-17 | `privacy.records.deletedBy.expiry` | minimal records | cell | `deletedBy = expiry` | PRD text: "Automatic, 12 months" | ≤ 3 words | E5.3 |
| C-RET-18 | `privacy.records.row.meta` | minimal records < 768px | meta line | always | Joins date, final status, deleted by with " · " | n/a (template) | — |
| C-RET-19 | `application.minimal.deletedAutomatically` | minimal record view | header line | `deletedBy = expiry` | Detailed records were deleted automatically on `{date}`, 12 months after creation; this minimal record still blocks duplicates. Parallel to `C-DATA-3` | ≤ 22 words | E2.4 |
| C-RET-20 | `email.dailySummary.retention` | E3 daily summary | body line under a "Retention" heading | that day's run deleted ≥ 1 | `{n}` Applications' detailed records were deleted automatically (12 months old); minimal records stay. Plural-aware | ≤ 18 words | E5.4 |
| C-RET-20h | `email.dailySummary.retention.heading` | E3 | section heading | same as C-RET-20 | "Retention", matching the dashboard | 1 word | — |
| C-RET-21 | `email.dailySummary.retention.link` | E3 | link label | same as C-RET-20 | Opens minimal records | ≤ 4 words | — |

Retired: `C-DATA-1` (replaced by `C-RET-1`; delete the old string from `entities/requisition-record/model/copy.ts` so it can't reappear). Unchanged and still valid: `C-DATA-2..6`, `C-CONFIRM-11..13`, `C-EMPTY-6`, `C-ERR-1`.

Accessible names (not visible, still deck strings):

| ID | Deck key | Intent | Budget |
|---|---|---|---|
| C-RET-A1 | `privacy.retention.due.linkLabel` | "Show the {n} Applications due in the next 30 days" | ≤ 10 words |
| C-RET-A2 | `privacy.retention.waiting.linkLabel` | "Review the {n} records waiting for your decision". **PENDING-2** | ≤ 9 words |

## 5. Worst-case data

| Component | Long text | Empty | Huge count | Missing field | Behaviour |
|---|---|---|---|---|---|
| Due row (`C-RET-3`) | n/a (count and date only) | `C-RET-4` | 1,250 Applications: grouped digits ("1,250"); value wraps under the label at 375 | earliest date null with n ≥ 1 (contract bug): show the count alone, never "on null" | tabular figures |
| Waiting row (`C-RET-6`) | n/a | row not rendered | 999+: show the real number, no cap | — | warning shade + icon, wraps at 375 |
| Failed alert (`C-RET-9`) | n/a | not rendered | several failed runs in a row: shows only the latest failure date | failure date null: hide the alert, log it | one alert, never stacked |
| Detail `dl` "expire" item | label wraps to 2 lines in the 2-column grid at 375 | `expiresOn` null: item not rendered | n/a | — | past-due suffix makes `dd` span 2 columns so it never squeezes to 1 word per line |
| `/applications` Expires column | n/a | `expiresOn` null rows don't appear (list already hides deleted rows) | 25 per page unchanged | null: cell "—" with sr-only "No expiry date" | `whitespace-nowrap` on dates |
| Filtered list | long company/role: existing `overflow-wrap:anywhere` | `C-RET-12e` in soft fill | paginated 25/page | — | count on `/privacy` may differ from the list after a run; list is the truth |
| Minimal records "Deleted by" | "Automatic, 12 months" must not wrap mid-phrase at 1280: `whitespace-nowrap` from md | n/a | hundreds of rows: existing table, no paging added (OPEN, see questions) | `deletedBy` absent (old API): show nothing, never guess "You" in the UI; backfill makes it rare | below 768px the meta line wraps after a " · " |
| Daily summary line | n/a | not sent at 0 | 400 deleted in one run (launch day after grace): one line, the number, no list of companies | — | plain text identical |
| Dates near midnight | — | — | — | — | All dates come from the API as WAT dates (`expiresOn` is a date, not an instant). The UI must not convert it through the browser time zone (format as a calendar date), or a Candidate abroad sees the day before |

## 6. Accessibility

- Retention is a labelled `region` (`aria-labelledby="retention-heading"`), reachable at `/privacy#retention` with focus moved to the heading by the existing `useScrollToHash`.
- Facts are a `dl`; each `dt`/`dd` pair is read together. Icons are `aria-hidden`; the text carries the meaning (warning colour is never the only signal).
- (r3, CR9-02) The two links keep their visible text (`C-RET-5` / `C-RET-7`) and add the rest of the name as sr-only text after it, with no `aria-label`. Their accessible names are `C-RET-A1` / `C-RET-A2`, which start with the visible text word for word (WCAG 2.2 AA 2.5.3 Label in Name), for example "Show these Applications, 3 due in the next 30 days" and "Review them, 2 records waiting for your decision". A speech-input user can say the words on screen, and the count makes the link clear out of context.
- Failed-run alert uses `role="status"` semantics of the existing `Alert` (not `role="alert"`): it is present on load, not a live event. Facts do not announce on background refetch.
- `/applications?retention=…` notice line is the first thing after the page title in reading order; "Show all Applications" is a link, keyboard reachable before the table. Focus on arrival goes to the page title as today.
- Minimal records: new `<TableHead>` "Deleted by" with `scope="col"`; row list puts "deleted by" in the same text line, no icon-only content.
- Detail: `C-RET-15b` uses `LoaderCircle` static under reduced motion. Dates in `<time dateTime="YYYY-MM-DD">`.
- Contrast: warning text uses the `--warning-text` shade (≥ 5.3:1 per DESIGN.md). Touch targets for the links grow to 40 to 44px on coarse pointers (link row padding), per DESIGN.md.
- Email line: plain sentence, link text describes the target (`C-RET-21`), no "click here".

### Responsive behavior

No breakpoint changes. Below 768px: Retention stacks title, rule, facts; `dl` pairs stay stacked; lists use the existing row lists with the new meta fragments. From lg: Retention uses the split layout with `C-RET-1` as the description.

### Interaction patterns

- Loading: two skeleton rows in Retention facts; existing skeletons elsewhere.
- Real-time: retention data is fetched on page load and on window focus (the existing query defaults); no polling. A deletion at 03:00 appears on the next fetch.
- Motion: none added. No destructive confirmation added (automatic deletion has no UI trigger).

### Style decisions

Per DESIGN.md.

## 7. Open questions and PENDING dependencies

| ID | Question | Depends on | Proposal |
|---|---|---|---|
| OQ-R1 | If PENDING-2 is "delete on the date anyway", drop `C-RET-6`, `-7`, `-11`, `-12w`, `-15`, `-A2` and the `waiting` filter. If PENDING-1 adds a setting, a new switch, confirm dialog and copy are needed (not specified here) | PENDING-1, PENDING-2 | Ship as specified with the recommended answers |
| OQ-R2 | Should the paused note `C-RET-10` exist at all? It explains why records stay past the date while paused | PROPOSAL-3 | Keep it; drop it if PROPOSAL-3 is reversed |
| OQ-R3 | Retention data source: the Architect chooses a block in an existing privacy response or `GET /v1/retention` (E5.6). The UI needs `dueIn30Count`, `earliestDueOn`, `waitingCount`, `lastRun {outcome, watDate}`, `globalPaused`; the list needs `expiresOn` per Application, a `retention=due|waiting` filter and expiry sort; minimal records need `deletedBy` | Architect | ⚠ CONTRACT GAP until the Architect confirms |
| OQ-R4 | The PRD wording "{n} records are past 12 months" counts only records 30+ days past expiry (E5.5). Records 1–29 days past their date and waiting appear in neither row. Is that intended? | PM | Count every waiting record past its date in `C-RET-6` and keep the 30-day threshold only for the email, or accept the gap |
| OQ-R5 | Minimal records table has no paging; after the first automatic run it may hold hundreds of rows | — | Non-blocking; add paging when it hurts |
| OQ-R6 | "Expires" column on `/applications` is beyond the PRD's "each Application record shows its expiry date" | product owner | Keep: it is the only way to scan dates; remove if unwanted |

## 8. Blockers

- No blocker for this spec. Build blocked on PENDING-1 and PENDING-2 (PRD).
- Handoff to Copywriter: fill `C-RET-*` and delete `C-DATA-1` from the deck and `copy.ts`.
- Handoff to Architect: the fields in OQ-R3.
