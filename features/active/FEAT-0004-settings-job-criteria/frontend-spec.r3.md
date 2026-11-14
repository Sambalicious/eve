# EPIC-0004 Frontend spec: Job criteria (r3)

> **Revision r3, run 3, after the merge with slice 8.** Reviews the backend engineer's merge resolution in `apps/web` against `design-spec.r2.md` B2, adds tests for the r7 scenarios in `gherkin/postings-page.feature`, and applies D4 (the `CircleQuestionMark` icon). Inputs: `backend-spec.r4.md`, `api-contract.r1.md` (v1.13.0), `design-spec.r2.md`, `prd.r3.md`, `gherkin/postings-page.feature` r7, `copy-deck.md`. The **r3 changes** section at the end supersedes conflicting lines above it, namely the icon, the test results and the postings-page coverage rows.

> **Revision r2, repair wave 2.** This adds the frontend tests QA asked for in `test-plan.md`: QA-02, QA-04 and QA-07. None of the new tests exposed a product defect, so no product code changed in r2. The **r2 changes** section at the end supersedes conflicting lines above it, namely the test-result rows and the AC 1.1, 1.5 and 5.5 coverage rows.

> **Revision r1, repair wave 1 of 3.** Fixes `design-review.md` BLOCKER 1 (`finding-focus`: hash links move focus to the section heading) and BLOCKER 2 (`finding-500-copy`: save-failure routing by status class, per `design-spec.r1.md` J2 step 4, `copy-deck.md` Revised r2, `gherkin/job-criteria-settings.feature` Revised r4). It also fixes one trivial frontend nit, the "Show all" indent. The **r1 changes** section at the end supersedes any conflicting line above it: the save-failure routing under "API integration layer", the test-result rows, and the AC 1.3 coverage rows.

Author: Frontend Engineer. Independent QA and code review are still to do. Branch `epic-0004/job-criteria`, base `14e50c4`, uncommitted. The API and contracts were already in the working tree from the backend work; this change did not touch `apps/api` or `packages/contracts`.

Inputs: `api-contract.md` (v1.12.0), `design-spec.md`, `copy-deck.md` (r1), `gherkin/*.feature` (all six), `seo-plan.md`, `prd.r1.md`, `backend-spec.md` TL;DR.

Cost reporting (`reporting_only`): Estimate unavailable. No shared whole-feature estimate was handed in. Actual cost unavailable: this session has no token or price telemetry.

### Technology choices

The existing stack is unchanged. This epic added no new library.

| Layer | Choice | Rationale |
|---|---|---|
| Framework | Vite + React 19 SPA | Already in use. The pages are authenticated and not indexed (seo-plan). |
| Routing | react-router-dom 7 | Already in use. `#job-criteria` is a fragment handled by `useScrollToHash`. |
| State management | Local component state for the form draft; React Query for server state | The draft belongs to the form. Server data is never copied into Context. |
| Data fetching | TanStack Query 5 | Existing pattern: `queryOptions` in the entity, mutations in the feature. |
| Styling | Tailwind 4 + existing tokens | Follows DESIGN.md. No new tokens. |
| Component library | Existing `shared/ui` (Base UI + shadcn) | Section, Field*, InputGroup, Badge, Alert, QuietEmpty, ButtonLink, toast. No new shared components. |
| Form handling | Hand-written, like the other Settings forms | Matches the Contact and Work authorization forms. Chip lists need custom key handling. |
| Testing | Vitest + RTL + user-event + MSW | Same as the rest of the repo. |

### API contract gaps

None identified. Every display need from the design-spec Blockers is covered by contract v1.12.0: `match.thresholdPercent`, `technologiesNotChecked`, `technologies[].inCriteria`, `criteriaEmptyState`, `fieldErrors`, and the shared normaliser.

One small join was needed, not a gap. The detail summary line ("2 of 5 are in your criteria.") needs to know whether the criterion is on. The detail page gets this by reading `GET /v1/candidate-settings/job-criteria`. While that read is loading or has failed, only that summary line is hidden.

### Screen-to-endpoint mapping

| Screen / component | Method | Endpoint | Auth | Notes |
|---|---|---|---|---|
| Settings, Job criteria section | GET | `/v1/candidate-settings/job-criteria` | Session | Part of the page's loading/error gate and the `useScrollToHash` readiness check. |
| Settings, Save changes | PUT | `/v1/candidate-settings/job-criteria` | Session + `x-csrf-token` | Sends the whole section. On 200: updates the cache and invalidates `["job-postings"]`. |
| Postings list (all tabs) | GET | `/v1/job-postings?tab=` | Session | Uses `criteriaEmptyState`, `technologiesNotChecked`, `match.thresholdPercent`. |
| Posting detail | GET | `/v1/job-postings/{id}` | Session | Uses `technologies`, `technologiesNotChecked`. |
| Posting detail, summary line | GET | `/v1/candidate-settings/job-criteria` | Session | Only to tell whether the criterion is on. |

### Component architecture

Settings (`pages/settings`) now loads a third query, `jobCriteriaQueryOptions()`, and places `JobCriteriaForm` between `WorkAuthorizationForm` and `ContactDetailsForm`. Any failed query shows the page-level `LoadErrorAlert`. Retry refetches only the queries that failed. The Settings skeleton has a new block the same height as this section, so the scroll to `#job-criteria` does not jump.

The `edit-job-criteria` feature is split into three parts:
- **Copy:** `model/copy.ts` holds every `C-JC-*` slot.
- **Pure rules:** `model/criteria-form.ts` holds Match parsing, entry checks that call `normaliseTechnologyName` from `@eve/contracts`, and the mapping from `fieldErrors` to the form.
- **Mutation hook:** `model/use-save-job-criteria.ts`.

`ui/job-criteria-form.tsx` owns the draft state and focus management. `ui/criteria-list-field.tsx` renders one chip list from props and callbacks. The entity `candidate-settings` gained the repository (zod parse, DTO to domain mapping), the domain type `JobCriteria` and the query options.

For Postings, `entities/job-posting` now maps `thresholdPercent`, `technologiesNotChecked`, `criteriaEmptyState` and `technologies`. `skipLine(posting)` now takes the posting and produces C-JC-SKIP-WEAK and C-JC-SKIP-TECH. `TechnologiesNotCheckedBadge` was added. `components/posting-list` shows the badge on ranked rows only. `pages/postings` renders `CriteriaEmptyState` on Ranked when the flag is true. `components/posting-evidence/ui/technologies-panel.tsx` renders "Technologies mentioned" after the Match panel.

```
apps/web/src/
├── entities/candidate-settings/
│   ├── api/job-criteria-repository.ts        (new)
│   └── model/{job-criteria.ts, job-criteria-query.ts}  (new)
├── entities/job-posting/
│   ├── api/job-posting-repository.ts         (maps v1.12.0 fields)
│   ├── model/{job-posting.ts, copy.ts, skip-line.test.ts}
│   └── ui/posting-badges.tsx                 (+TechnologiesNotCheckedBadge)
├── features/edit-job-criteria/               (new)
│   ├── model/{copy.ts, criteria-form.ts, criteria-form.test.ts, use-save-job-criteria.ts}
│   └── ui/{job-criteria-form.tsx, criteria-list-field.tsx}
├── components/posting-evidence/
│   ├── model/{technology-rows.ts, technology-rows.test.ts}  (new)
│   └── ui/technologies-panel.tsx             (new)
├── components/posting-list/ui/posting-list.tsx
├── components/page-skeletons/ui/setup-skeletons.tsx
├── pages/{settings,postings,posting-detail}/ui/*-page.tsx
├── shared/api/http-client.ts                 (ApiError.fieldErrors)
├── shared/testing/{career-setup-api.ts, discovery-api.ts}
└── app/__tests__/{job-criteria-helpers.tsx, job-criteria-settings.test.tsx, job-criteria-postings.test.tsx}
```

### State management plan

| State | Lives in | Changed by |
|---|---|---|
| Stored Job criteria | React Query `["job-criteria"]` | GET. On a successful PUT, `setQueryData`. On 409 "Reload job criteria", `fetchQuery`. |
| Form draft (Match text, chips, pending input text) | `JobCriteriaForm` local state | Typing, Add, Remove. Replaced by the server response on success. Kept as-is on failure. |
| Client errors (Match, entry per list) | Local state | Save (Match), Add/Save (entries). Cleared on edit or Escape. |
| Server field errors | Local state | Mapped from a 400's `fieldErrors`. Cleared on the next Save or on changing that list. |
| Save alert (API message, network, 409) | Local state | A failed save. Cleared on the next Save. |
| Live announcement | Local state, polite `role="status"` | Add and remove. |
| Postings lists and details | React Query `["job-postings", …]` | Invalidated by a successful Job criteria save. |
| Active tab | URL `?tab=` | Unchanged. |

### API integration layer

- **Client:** the existing `apiRequest` with session cookie and same-origin requests. The CSRF token comes from `ensureCsrfToken`, which reads `GET /v1/session`.
- **New error field:** `ApiError` now carries `fieldErrors` parsed from the strict envelope schema; it is an empty array otherwise.
- **How failures are shown** (r0 wording; **superseded by r1 below**: 5xx no longer shows its message):
  - 400 with `fieldErrors` goes to the matching field or chip. If an error can't be placed (an `invalid` problem the form never sends), the alert shows the API message instead.
  - Other errors that carry a message (403 CSRF, 500 "Something went wrong.") show that message verbatim in the alert above Save.
  - Network failures or bodies that are not the envelope show C-JC-SAVE-ERR-NET.
  - 409 shows C-JC-CONFLICT and "Reload job criteria".
  - 401 goes to the global sign-in redirect, and the form shows nothing.
- **Success feedback:** only success uses a toast ("Saved.").
- **Loading:** a page skeleton. During a save, the button shows "Saving…" with `aria-busy`, inputs are `readOnly`, and chip remove buttons are disabled but still focusable (`focusableWhenDisabled`), so focus isn't lost.

### Implementation and tests

**What was built:**
- **Settings section `#job-criteria`:**
  - Match input: text field with `inputMode="numeric"`, a `%` addon hidden from screen readers, and no `maxLength`. It is validated on Save and re-validated as you type once an error shows.
  - Two chip lists: Enter or Add adds an entry. Each add is checked in this order: empty, full, too long, characters, duplicate across both lists using `normaliseTechnologyName` from `@eve/contracts`.
  - Pending text in an input is added on Save under the same rules; it is never dropped.
  - "n of 20" counter, "None added." when a list is empty, and C-JC-TECH-OFF while both lists are empty.
  - Save is always enabled except while pending. On success: "Saved." toast, form reset from the response, postings queries invalidated.
- **Postings:**
  - C-JC-SKIP-WEAK, using `floor(covered*100/total)` and the decision's `thresholdPercent`, with C-SKIP-4 as fallback when there are no numbers.
  - C-JC-SKIP-TECH.
  - "Technologies not checked" badge on ranked rows, in both the table and the card list.
  - Criteria empty state on Ranked only (`QuietEmpty`, `ListChecks` icon, outline link to `/settings#job-criteria`).
  - No new controls on the page.
- **Detail, "Technologies mentioned":**
  - Matched rows first, then the rest, each group in stored order. "In your criteria" success badge, and an `aria-label` of "{name}, in your criteria" on matched rows.
  - Each quote is a `blockquote` clamped to 4 lines, preceded by sr-only "From the posting:".
  - Summary line, or "None of these is in your criteria."
  - "None found in the posting." for an empty list.
  - Not-checked badge plus note when there is no technology data and the criterion is on. No section at all when there is no data and the criterion is off.
  - First 12 rows, then "Show all {n}" / "Show less" with `aria-expanded` and `aria-controls`.
- **Accessibility:**
  - Each list is a `fieldset`/`legend`, and its input is named by the legend through `aria-labelledby`.
  - Add buttons are named "Add to {list}". Chip buttons are named "Remove {entry} from {list}".
  - Errors use `FieldError role="alert"` plus `aria-invalid` and `aria-describedby`.
  - After a remove, focus goes to the next chip, then the previous chip, then the input.
  - Backspace in an empty input moves focus to the last chip without deleting it.
  - Escape clears an entry error and keeps the text.
  - A server error focuses the first invalid control. The save alert takes focus (`tabIndex=-1`).
- **Responsive:**
  - The split layout starts at lg.
  - Save is full width below 640px.
  - Long chips wrap inside the pill (`overflow-wrap:anywhere`).
  - Chip remove buttons grow to 40px on coarse pointers.
- **Motion:** chips enter with fade + scale from 0.96 over 150ms on the `cubic-bezier(0.25,1,0.5,1)` curve, only under `motion-safe`.

**MSW fakes:**
- `career-setup-api.ts` gained `GET`/`PUT JOB_CRITERIA_PATH`. It checks CSRF, validates with `jobCriteriaRequestSchema`, and builds `fieldErrors` with a port of the API's `field-errors.ts` mapping. A non-object body or an unknown key gets a plain `bad_request`.
- It also has `failNextJobCriteriaSave()` (500, nothing stored) and an `onJobCriteriaSaved` hook so tests can mimic the server's re-decision. Fresh-installation handlers serve the migrated default (70, empty lists, version 1).
- `discovery-api.ts` (edited earlier by the backend work, kept) serves `criteriaEmptyState` and the new summary fields.

**Changed existing test:** `posting-detail.test.tsx` "weak Match (coverage_below_threshold)" now expects "Skipped: core Match 66% is below your 70%.". This follows AC 2.6, which supersedes C-SKIP-4 for `weak_core_match`, as listed in the migration-and-compatibility.feature header.

**Not done:** see Deviations and Known risks.

### Verification evidence

The author ran every check below. They do not replace independent QA or code review.

| Acceptance | Test path | Tier | Command (dir) | Env | Candidate | Time (UTC) | Exit | Result |
|---|---|---|---|---|---|---|---|---|
| All web | `apps/web/src/**/*.test.ts(x)` | Unit + page (MSW) | `pnpm --filter @eve/web test` (repo root; run as `pnpm test` in `apps/web`) | Node v26.6.0, jsdom | base `14e50c4` + dirty tree; web diff+untracked sha256 prefix `98116598efd8598a` | 2026-10-21T16:26:50Z | 0 | 56 files, 830 tests passed (was 51 files and 613 tests before this change) |
| Typecheck | — | Static | `pnpm typecheck` (`apps/web`, runs `tsc -b`) | same | same | 16:26:50Z run | 0 | clean |
| Lint | — | Static | `pnpm lint` (repo root, turbo) | same | same | 16:26:50Z run | 0 | 3/3 tasks successful (boundaries + `no-restricted-imports` included) |
| Job criteria page tests | `job-criteria-settings.test.tsx`, `job-criteria-postings.test.tsx` | Page (MSW) | `npx vitest run <files>` (`apps/web`) | same | same | after 16:26:50Z | 0 | 129 passed |
| Mutation checks | invalidation test; "ranked rows only" test | Page | removed `invalidateQueries` and the `status === "ranked"` guard one at a time, then restored both | same | temporary edits | ~16:21Z | 1 (expected) | each test failed against its mutation |
| Visual smoke | Playwright (separate browser context) | Manual smoke, **stub API** | Vite on 127.0.0.1:5199 proxied to a throwaway Node stub (`$TMPDIR/kilo/smoke/stub.mjs`) | Chromium via Playwright MCP | same | 16:24–16:26Z | — | See below |

Contract hash: `api-contract.md` sha256 prefix `ee04cca43ee48a0e`.

What the visual smoke showed:
- **Settings, 1280px:**
  - Order is Location and work authorization → Job criteria → Contact details → Monthly cost.
  - `#job-criteria` is scrolled into view. The title stays "Settings · Eve".
  - Adding "ReactJS" next to "React" shows "Already in your list.".
  - Saving "101" shows the Match error and focuses the field.
  - Saving 75 shows "Saved.".
  - A 40-character chip fits.
- **Settings, 375px:** no horizontal overflow, and Save is full width.
- **Postings, 1280 and 375:**
  - The ranked row has "Technologies not checked".
  - Skipped rows show "Skipped: core Match 60% is below your 80%." and the technology line.
  - No overflow at either width.
  - With `criteriaEmptyState` true, the empty state renders and its link lands on `/settings#job-criteria` with the section in view.
- **Detail, both widths:**
  - 12 rows plus "Show all 15".
  - "2 of 15 are in your criteria."
  - Matched rows first, with the badge.
  - No overflow.

**Limits of the smoke test:** it ran against a contract-shaped stub, not the real API and Postgres. A real session needs Google OIDC (`GOOGLE_CLIENT_ID`, `CANDIDATE_GOOGLE_SUB`), and this environment has no `.env` or dev-session path. The shared Playwright MCP tab was being driven by another agent on port 4683, so the smoke used its own browser context. Screenshots are in `$TMPDIR/kilo/smoke/` (not committed). **The integration against the real backend has not been verified;** QA must run it.

Not run: the API test suites (not this role's scope; backend-spec reports them passing), and the @manual Gherkin scenarios.

### Gherkin scenario coverage

Files are under `apps/web/src/app/__tests__/` unless a full path is given. "S" = `job-criteria-settings.test.tsx`, "P" = `job-criteria-postings.test.tsx`. All the listed tests passed in the run above.

**job-criteria-settings.feature**

| AC | Tag | Scenario | UI responsibility | Test |
|---|---|---|---|---|
| 1.1 | happy | Section between Work authorization and Contact | `SettingsPage` order | S: "@ac-1.1 sits after Location and work authorization…" |
| 1.1 | happy | Three fields and one "Save changes" | `JobCriteriaForm` | S: "@ac-1.1 holds the three fields…" |
| 1.1, 1.2 | happy | Candidate saves new criteria | save, toast, reload | S: "@ac-1.1 @ac-1.2 saves new criteria with the CSRF token…" |
| 1.1 | happy | Does not save or reset another section | separate forms | S: "…leaves unsaved Contact edits on screen…" |
| 1.1 | happy | Save carries the CSRF token | `ensureCsrfToken` | S: "…saves new criteria with the CSRF token…" (asserts the header) |
| 1.2 | happy | Migrated installation shows defaults | GET defaults | S: "@ac-1.2 a migrated installation shows 70…" |
| 1.2 | happy | Section loads stored values | GET | S: "@ac-1.2 loads the stored values in their saved order" |
| 3.1 | happy | Remove an entry and save | chip remove | S: "@ac-3.1 removes an entry and saves the rest" |
| 1.3 | sad | Failed save shows API error, keeps input | alert above Save | S: "shows the API message above Save, keeps every unsaved value…" |
| 1.3 | sad | Failed save changes no stored value or status | server; UI stores nothing | S: same test (fake state unchanged). The posting-status half is backend-only. |
| 2.2 | validation | Match refuses non-whole-number inputs (15 rows) | `parseMinCoreMatch` | S: "refuses %j on Save…" (all rows); `features/edit-job-criteria/model/criteria-form.test.ts` |
| 2.2 | validation | Only spaces refused | same | S: 'refuses "   " on Save…' |
| 2.3, 2.7 | validation | API refuses non-number JSON | **backend** | API integration tests (backend-spec). The UI never sends these. |
| 2.7 | happy | API accepts 70.0, 100.0 | **backend** | — |
| 3.1, 3.2 | validation | Disallowed characters (6 rows) | `checkNewEntry` | S: "refuses %j in %s with the characters error…" |
| 3.2 | validation | Empty entry (4 rows) | `checkNewEntry` | S: "refuses the empty entry %j in %s" |
| 3.2 | validation | API enforces list limits | **backend**; fake mirrors it | S: "the fake API mirrors the real validation…" (duplicate case) |
| 1.4 | validation | API refuses `baseVersion` | **backend** | The UI never sends a version (S save test asserts the exact body). |
| 2.1 | boundary | Match accepts 1, 2, 70, 99, 100 | parse + save | S: "accepts %j and stores %i" |
| 2.2 | boundary | Trims whitespace, "070" is 70 | parse | S: same outline |
| 2.1, 2.2 | boundary | 0 and 101 refused | parse | S: "refuses %j…" ("0", "101") |
| 3.1 | boundary | Every allowed character class (8 rows) | `checkNewEntry` | S: "accepts %j in %s and stores it" |
| 3.1, 3.2 | boundary | 40 characters accepted | — | S: "accepts exactly 40 characters and refuses 41" |
| 3.1, 3.2 | boundary | 41 characters refused | — | S: same |
| 3.1 | boundary | Length measured after trimming | — | S: "measures an entry after trimming…" |
| 3.1 | boundary | Up to 20 entries (2 rows) | — | S: "%s holds up to 20 entries" |
| 3.2 | boundary | 21st entry refused (2 rows) | — | S: "%s refuses a 21st entry" |
| 3.1 | boundary | Each list has its own limit | — | S: "each list has its own 20-entry limit" |
| 3.3, 3.5 | duplicate | Equal after normalisation is refused (21 rows) | shared normaliser | S: "with %s %j, refuses %s %j…" (all 21) |
| 3.3, 3.5 | happy | Look-alikes are not duplicates (6 rows) | — | S: "with %s %j, accepts the look-alike…" |
| 3.7, 3.5 | duplicate | API refuses duplicates with position | **backend**; UI maps `fieldErrors` | S: "marks the chip at the reported position…", "the fake API mirrors…" |
| 3.7 | duplicate | API never removes a duplicate silently | **backend** | — |
| 3.7, 3.5 | happy | API accepts look-alikes | **backend** | — |
| 1.1 | duplicate | Saving the same criteria twice | Save always enabled | S: "saving unchanged criteria twice shows Saved. after each save" |
| 3.1, 3.6 | empty-state | Both lists can be saved empty | — | S: "@ac-3.1 @ac-3.6 both lists can be saved empty" |
| 1.1 | permission | Visitor not signed in cannot open | existing `RequireSession` | Existing `session-flow.test.tsx` (route guard covers `/settings`) |
| 1.1 | permission | GET/PUT without session refused | **backend** | — |
| 1.1 | permission | Missing/foreign/altered CSRF refused | backend; UI shows message | S: "a refused CSRF token shows the API message verbatim…" |
| 1.1 | permission | Save after session ended goes to sign-in | global 401 handler | S: "a save after the session ended goes to sign-in…" |
| 1.5 | happy | Labelled and keyboard operable | fieldset/legend, tab order | S: "every field is named by its visible label…", "adds with Enter in each list and saves using only the keyboard" |
| 1.5 | happy | Remove with the keyboard, focus stays in the field | focus rule | S: "removes an entry from the keyboard…" |
| 1.5 | validation | Error linked to its field | `aria-describedby`, `aria-invalid` | S: "@ac-1.5 links the error to the field…" |
| 1.5 | @manual | Screen reader announces the entry error | `role="alert"` | S: "the entry error is announced as an alert…" (proxy). A real screen reader pass is QA's. |
| 1.4 | concurrent | Two tabs, last save wins | no version sent | Covered by design: the S save test asserts the body has no version. Two-tab behaviour is backend. |
| 1.4 | @manual | Simultaneous saves | **backend** | — |

**postings-page.feature**

| AC | Scenario | Test |
|---|---|---|
| 6.1 | Exactly three tabs | P: "@ac-6.1 keeps exactly the tabs…" |
| 6.1, 7.3 | No filter controls, no "Filters" | P: same test; S: "Settings has no Filters wording" |
| 6.2 | Each tab lists matching statuses | P: "@ac-6.2 each tab lists the postings with the matching status" |
| 6.2, 2.6, 5.2 | Skip reason lines (outline) | P: "@ac-6.2 @ac-2.6 @ac-5.2 %s at %s skipped as %s…" |
| 6.4, 4.5 | Not checked appears in Ranked | P: "@ac-6.4 @ac-4.5 a ranked posting with no technology data…" |
| 6.4, 4.5 | No data and below minimum → Skipped line "80% … 90%" | P: outline row "Frontend Tech Lead, Globex, 8/10, 90" |
| 6.3 | Ranked names the criteria | P: "@ac-6.3 Ranked names the Job criteria…" |
| 6.3 | Link opens the Settings section | P: same test (path, region id, title) |
| 6.3 | Shown only when all three hold (9 rows) | **backend** computes `criteriaEmptyState`. UI: P "…otherwise Ranked keeps the EPIC-0001 empty state", "…criteria empty state shows only on Ranked" |
| 6.3 | Technologies list alone differs from defaults | **backend** (flag) |
| 6.3 | New installation keeps first-run state | P: "@ac-6.3 a new installation with no postings…" |
| 6.3 | A ranked posting means no empty state | P: "@ac-6.3 a ranked posting means no empty state…" |
| 6.2 | Skipped tab lists skips while Ranked is empty | P: "@ac-6.2 lists both weak-Match skips…" |
| 6.1 | Visitor not signed in | existing route guard tests |

**technology-extraction.feature**

| AC | Scenario | Test |
|---|---|---|
| 4.4 | Detail lists technologies with quotes | P: "@ac-4.4 lists each verified technology with its quote…" |
| 4.4 | Matched technology is marked | P: "@ac-4.4 marks a technology in the criteria…" |
| 4.5 | Empty list is data, not "not checked" | P: "@ac-4.5 an empty list is technology data…" |
| 4.5 | Evaluated before this epic shows not checked | P: "@ac-4.5 a posting evaluated before this epic…" |
| 4.5, 6.4 / 4.8 / 4.8+3.6 | Row or detail shows / hides "Technologies not checked" | P: row and detail tests above, plus "@ac-3.6 the not-checked label is absent…", "@ac-3.6 no technology data with the criterion off…" |
| 4.1–4.3, 4.6–4.9, cost, quality | Extraction, verification, limits | **backend** / @manual |

**criteria-decision.feature**

| AC | Scenario | Test |
|---|---|---|
| 2.4, 2.6, 5.1, 5.2 | "posting shows …" reason lines | `entities/job-posting/model/skip-line.test.ts` (every AC 2.6 row plus 65/66), P outline, P "the detail reason alert shows the numbered weak-Match line" |
| 3.6 | Not-checked label hidden everywhere when lists are empty | P: "@ac-3.6 the not-checked label is absent…" + "…no technology data with the criterion off…" |
| 3.6, 4.4 | Detail lists technologies without criteria marks | P: "@ac-3.6 @ac-4.4 with both lists empty…" |
| All verdict, order, concurrency, version, email scenarios | **backend** | — |

**re-decision-on-save.feature**

| AC | Scenario | Test |
|---|---|---|
| 5.5 | Postings reflects new criteria on next load | S: "invalidates the postings queries after a save…" (asserts `isInvalidated` and the refreshed list) |
| 5.3 "it shows …" lines | reason line copy | skip-line unit tests |
| 5.5, 1.3 | Failure shows the API error | S: "shows the API message above Save…" |
| 5.3 empty-state | Save with no postings shows "Saved." | S: "saves new criteria…" (no postings in the fake) |
| All re-decision mechanics | **backend** | — |

**migration-and-compatibility.feature**

| AC | Scenario | Test |
|---|---|---|
| 7.1 | Weak-Match line uses new copy after migration | skip-line unit test (6 of 10, 70) |
| 7.3 | Titled "Job criteria", never "Filters" | S: region name "Job criteria" in every test; S "Settings has no Filters wording"; P tabs test |
| 7.4 | Rounded threshold line "65% … 66%" | skip-line unit test (21 of 32, 66) |
| Others | **backend** / @manual | — |

No in-scope UI scenario is left without a component.

### API state coverage

**Settings, Job criteria** (`JobCriteriaForm` plus the page gate)
- [x] Loading: `SettingsSkeleton` block
- [x] Success
- [x] Empty: defaults, "None added.", technology-off note
- [x] Error: `LoadErrorAlert` with retry (test "loading Job criteria fails…"); save errors in the alert

**Postings list**
- [x] Loading (existing)
- [x] Success
- [x] Empty: criteria empty state, EPIC-0001 states
- [x] Error (existing)

**Posting detail, Technologies mentioned**
- [x] Loading: arrives with the posting
- [x] Success
- [x] Empty: "None found in the posting." and the not-checked note
- [x] Error: page `LoadErrorAlert`. If the criteria read fails, only the summary line is hidden.

### Known risks and trade-offs

- **Smoke was against a stub.** Field-error shapes and the re-decision timing (up to 5 s) are proven only against the MSW port of `field-errors.ts`. If the API mapping changes, the fake must change with it.
- **The detail summary needs a second read.** `GET /job-criteria` is fetched on every detail visit. If that read fails, only the summary line is hidden. A per-posting `criterionOn` field would remove the extra read; this is not requested.
- **Chip motion is enter-only.** Removal has no 120ms fade-out (design-spec Motion). Exit animation needs a presence wrapper that isn't in the codebase yet. Under reduced motion there is no change.
- **409 is defensive and untested against a real server.** The API has no 409. The test fakes one with code `application_state_conflict` and an empty message, because no contract code fits.
- **"Letters" follows the shared pattern.** The pattern is `/^[\p{L}0-9 .+#\-/_]+$/u`, so "Реакт" is **accepted**, matching the API. The design spec assumed ASCII only (open question 4). The client follows the contract.

### Deviations

1. **Unicode letters:** accepted, per the contract pattern, not ASCII-only as design-spec open question 4 assumed. Copy C-JC-ERR-CHARS says "letters", which stays accurate. Route to Designer for awareness; no action is needed unless PM wants ASCII only, which would be a contract change.
2. **Chip removal has no exit animation** (see Known risks). Designer to accept or request it.
3. **Existing assertion updated:** `posting-detail.test.tsx` now expects the numbered weak line. This follows AC 2.6 supersession; the test was not weakened.
4. **Postings tab `aria-busy` and existing behaviour are unchanged.** The Ranked tab's first-run check still fetches `tab=all` when Ranked is empty, as built.

### Blockers and repair handoff

None. No `BLOCKER[backend-engineer]`: the contract covered every need.

### Development setup

Unit and page tests need no backend:
```
pnpm install
pnpm --filter @eve/web test        # or: cd apps/web && pnpm test
pnpm --filter @eve/web typecheck
pnpm lint
```

**Real stack** (needs a filled `.env` with Google OIDC credentials and `CANDIDATE_GOOGLE_SUB`):
```
cp .env.example .env               # fill in Postgres roles, Google OAuth, Anthropic key
docker compose up --build          # postgres, provision-roles, migrate (runs 0011), api on 127.0.0.1:3000, worker
cd apps/web && pnpm dev            # Vite on http://localhost:5173, proxies /v1 to http://localhost:3000
```
- Set the API's `PUBLIC_ORIGIN` to the Vite origin, sign in with Google, then open `http://localhost:5173/settings#job-criteria` and `http://localhost:5173/postings`.
- To use another backend, set `API_PROXY_TARGET` before `pnpm dev`, for example `API_PROXY_TARGET=http://127.0.0.1:3000`.

### TL;DR for downstream agents

**What was built:**
- Settings has a "Job criteria" section (`#job-criteria`, between Location and work authorization and Contact details): a Match % text input and Frameworks/Technologies chip lists.
- Entries are checked on add with the shared `@eve/contracts` normaliser. Server `fieldErrors` are mapped to the field or chip. API errors show above Save. Success toasts "Saved." and invalidates the postings queries.
- Postings: numbered weak-Match and technology skip lines, a "Technologies not checked" badge on ranked rows, and the criteria empty state linking to `/settings#job-criteria`.
- Detail: "Technologies mentioned" with quotes, "In your criteria" marks, and "Show all {n}" over 12.

**Candidate:** base `14e50c4` with an uncommitted tree; web diff sha256 prefix `98116598efd8598a`.

**Results:** web 830/830 tests passed (129 new page tests), typecheck clean, lint clean. The visual smoke at 375 and 1280 ran against a stub API only.

**For QA:**
- No blockers.
- Run the Settings and Postings flows against the real API, with a Google session and migration 0011 applied. Check the real `fieldErrors` mapping, the 5 s save, and the re-decided statuses after a save.
- Note the Unicode-letters deviation.


---

## r1 changes (repair wave 1)

### 1. finding-focus: hash links focus the section heading (design-spec J5 step 5)

`shared/lib/use-scroll-to-hash.ts`: once the page's data has loaded (`isReady`), the hook scrolls the `#hash` target into view as before. Then, if the section's heading (found through its `aria-labelledby`) has `tabIndex={-1}`, the hook calls `heading.focus({ preventScroll: true })`.

- This covers `#job-criteria` and `#contact`; both headings were already `tabIndex=-1`.
- Sections without a focusable heading (`#cost`, `#salary`, `#ai-provider`) still only scroll. Focus stays put there, which is the old behaviour, so the Answers and Privacy pages are unchanged.
- "Change job criteria" on Postings therefore lands with focus on the "Job criteria" heading.

### 2. finding-500-copy: save failures are routed by status class

`features/edit-job-criteria/model/use-save-job-criteria.ts` `toSaveFailure` now decides as follows:

| Failure | Shows |
|---|---|
| 401 | nothing here; the global sign-in redirect |
| 409 | conflict alert (its message, else C-JC-CONFLICT) + "Reload job criteria" |
| 400 with `fieldErrors` that map | the matched field or chip (unchanged) |
| other 4xx with a non-blank `error.message` | the message verbatim (C-JC-SAVE-ERR-API) |
| any 5xx (whatever its message), network failure, body that is not the envelope, 4xx with an empty or blank message | C-JC-SAVE-ERR-NET "Couldn't save your job criteria. Nothing changed. Try again." |

- A 400 whose `fieldErrors` can't be placed falls back to its message, or to C-JC-SAVE-ERR-NET when the message is empty.
- The input is always kept, the alert takes focus, and it clears on the next Save.
- The fake `failNextJobCriteriaSave()` still answers 500 `internal_error` "Something went wrong.". The tests assert that this string is **not** shown.

### 3. Nits from design-review.md

- **"Show all {n}" indent (frontend, trivial): fixed.** The button is now `variant="link" className="px-0"`, matching "Show full posting" in `pages/posting-detail/ui/posting-text.tsx`, so its label lines up with the row names.
- **Not-checked badge icon (designer nit): not changed.** It is designer-owned, and `design-spec.r1.md` still specifies `CircleDashed`, at lines 166, 254, 290, 296 and 306. It will change if the Designer revises the spec.
- **Toast covers Save at 375 (frontend nit): not changed.** This is the app-wide Sonner/Base UI toast placement, out of this epic's scope. Changing it would affect every page.

### r1 files changed

- `apps/web/src/shared/lib/use-scroll-to-hash.ts`
- `apps/web/src/features/edit-job-criteria/model/use-save-job-criteria.ts`
- `apps/web/src/features/edit-job-criteria/model/use-save-job-criteria.test.ts` (new)
- `apps/web/src/components/posting-evidence/ui/technologies-panel.tsx` (Show all button variant)
- `apps/web/src/app/__tests__/job-criteria-settings.test.tsx` (failed-save describe rewritten; new describe for hash focus)
- `apps/web/src/app/__tests__/job-criteria-postings.test.tsx` (empty-state link test now asserts heading focus)

`apps/api` and `packages/contracts` are untouched. Nothing is committed. The backend's migration-0011 change in this wave changes no contract and needs no frontend work.

### r1 verification evidence

The author ran every check below. They do not replace independent QA or code review.

| Check | Command (dir) | Candidate | Time (UTC) | Exit | Result |
|---|---|---|---|---|---|
| All web tests | `pnpm --filter @eve/web test` (repo root) | base `14e50c4` + dirty tree; web diff+untracked sha256 prefix `506c3986f020e2f8` | 2026-10-21T17:00:46Z | 0 | 57 files, 848 tests passed (r0: 56 / 830) |
| Typecheck | `pnpm --filter @eve/web typecheck` (`tsc -b`) | same | same run | 0 | clean |
| Lint | `pnpm lint` (repo root, turbo, includes boundaries) | same | same run | 0 | 3/3 tasks successful |
| Mutation: focus | removed the `focus({ preventScroll: true })` call, then restored it | temporary | ~16:59Z | 1 (expected) | 2 focus tests failed |
| Mutation: routing | removed the 5xx → retry-line branch, then restored it | temporary | ~16:59Z | 1 (expected) | 2 failed-save tests failed |

No browser re-smoke in r1. The changes are focus and copy routing, and both are covered by RTL tests. Live Playwright confirmation against the real API is QA's, as in r0.

### r1 Gherkin coverage update

Files are under `apps/web/src/app/__tests__/` unless a full path is given. S = `job-criteria-settings.test.tsx`, P = `job-criteria-postings.test.tsx`.

| AC | Scenario (feature r4 / spec r1) | Test |
|---|---|---|
| 1.3 | A failed save shows the API error and keeps the unsaved input (4xx, no field) | S: "a 4xx refusal that maps to no field shows the API message verbatim and keeps the unsaved input" |
| 1.3 | A save that fails with a server error shows the retry line, not the server message | S: "a 500 with a message shows the retry line, never the server message, keeps the input and stores nothing" |
| 1.3 | A save that never reaches the server shows the retry line | S: "a save that never reaches the server shows the retry line and keeps the unsaved input" |
| 1.3 | A failed save changes no stored value (UI half) | S: "a 500 with a message shows the retry line…" (fake state unchanged) |
| 1.3 (spec r1 J2 step 4) | 503 and 4xx-without-message use C-JC-SAVE-ERR-NET | S: "a 503 and a 4xx without a message also show the retry line"; `features/edit-job-criteria/model/use-save-job-criteria.test.ts` (all classes) |
| 1.1 (permission) | Missing/altered CSRF refused (403, verbatim) | S: "a refused CSRF token shows the API message verbatim and stores nothing" (unchanged, still passing) |
| 6.3 / J5 step 5 | The empty-state link opens the Job criteria section | P: "@ac-6.3 Ranked names the Job criteria…" (now asserts focus on the "Job criteria" heading) |
| J5 step 5 | Direct `/settings#job-criteria` and `#contact` focus the heading with `preventScroll` | S: "/settings%s focuses the %s heading without scrolling again, once the data has loaded" (both rows) |
| — | Non-focusable target (`#cost`) and no hash leave focus alone | S: "a section whose heading isn't focusable…", "without a hash, nothing is focused" |

The r0 row "Failed save shows API error, keeps input → S: shows the API message above Save…" is replaced by the first three rows above. All other r0 rows stand.

### r1 Blockers

None.

### r1 TL;DR

- Hash links to Settings sections now move focus to a focusable section heading with `preventScroll`.
- Job criteria save failures follow design-spec.r1: the API message is shown verbatim only for 4xx (not 401 or 409) with a message. Every 5xx, network failure or message-less 4xx shows "Couldn't save your job criteria. Nothing changed. Try again.". Input is kept.
- "Show all" now aligns with the row names.
- Results: web tests 848/848, typecheck clean, lint clean (2026-10-21T17:00:46Z, candidate sha256 prefix `506c3986f020e2f8`). No blockers.


---

## r2 changes (repair wave 2)

All changes in r2 are test-only, in `apps/web/src/app/__tests__/job-criteria-settings.test.tsx`. No product code changed. `apps/api` and `packages/contracts` are untouched. Nothing is committed.

### QA-02: re-decision failure (re-decision-on-save.feature r5)

New test: S "re-decision-on-save r5: a failure during re-decision shows the retry line, not the server's message, and changes nothing".

- **Setup:** Initech is ranked at 7 of 10. Hooli is skipped as `weak_core_match` at 6 of 10. The Candidate saves 60 with frameworks "React". The fake answers 500 `internal_error` "Something went wrong.", which is what the API returns after rolling back a failed re-decision.
- **The test asserts:**
  - The alert text is exactly "Couldn't save your job criteria. Nothing changed. Try again.", and "Something went wrong." is absent.
  - The stored criteria equal `{70, [], [], version 1}`.
  - The PUT body was `{60, ["React"], []}`.
  - On Postings, Initech is still ranked, and Hooli is still on Skipped and excluded with "Skipped: core Match 60% is below your 70%.".
- The status rollback itself is server-side. QA's J atomic-save test covers that.

### QA-04: exact keyboard focus order (AC 1.5)

The `expect.any(String)` assertion is replaced. The test now finds each control by role and accessible name, tabs from Minimum core Match, and compares the elements focused at each step by identity, so a wrong control in any position fails:

1. Minimum core Match
2. Frameworks input
3. Add to Frameworks
4. Technologies input
5. Add to Technologies
6. Save changes

It also checks the accessible name of each of the three inputs.

A second new test covers lists that already hold entries. The order there is Match → Frameworks → Add to Frameworks → "Remove React from Frameworks" → Technologies → Add to Technologies → "Remove Go from Technologies" → Save changes.

### QA-07: signed-out visitor (AC 1.1)

New test: S "a visitor who is not signed in opening /settings#job-criteria is sent to sign-in and sees no criteria".

- No session is set up, so the default handlers answer 401.
- The test asserts the sign-in button shows and the path is `/sign-in?next=%2Fsettings%23job-criteria`.
- It also asserts there is no "Job criteria" region and no "Minimum core Match" field.

### r2 verification evidence

The author ran every check below. They do not replace independent QA or code review. The host had just rebooted; the load average was about 11.6 during the run.

| Check | Command (dir) | Candidate | Time (UTC) | Exit | Result |
|---|---|---|---|---|---|
| All web tests | `pnpm --filter @eve/web test` (repo root) | base `14e50c4` + dirty tree; web diff+untracked sha256 prefix `11a1859b19f90504` | 2026-10-21T20:57:00Z | 0 | 57 files, 851 tests passed (r1: 848, +3 new tests) |
| Typecheck | `pnpm --filter @eve/web typecheck` (`tsc -b`) | same | same run | 0 | clean |
| Lint | `pnpm lint` (repo root, turbo, includes boundaries) | same | same run | 0 | 3/3 tasks successful |

### r2 Gherkin coverage update

S = `apps/web/src/app/__tests__/job-criteria-settings.test.tsx`.

| AC | Scenario | Test | Replaces |
|---|---|---|---|
| 5.5, 1.3 | re-decision-on-save r5 "A failure during re-decision leaves the old criteria and every old status" (UI half) | S "re-decision-on-save r5: a failure during re-decision shows the retry line…" | r0 row "Failure shows the API error" (re-decision-on-save) |
| 1.5 | "Every Job criteria field is labelled and keyboard operable" | S "every field is named by its visible label and focus moves Match, Frameworks, Technologies, Save changes" (exact elements); S "with entries saved, each chip's remove button sits in the order after its list's Add button" | the weak `expect.any(String)` version |
| 1.1 | "A visitor who is not signed in cannot open the Job criteria section" | S "a visitor who is not signed in opening /settings#job-criteria is sent to sign-in and sees no criteria" | r0 row pointing to the generic `/dashboard` guard test |

All other r1 rows stand.

### r2 Blockers

None.

### r2 TL;DR

- r2 is test-only and found no product defect.
- QA-02: a page test proves that a re-decision 500 shows exactly "Couldn't save your job criteria. Nothing changed. Try again.", never the server message, and leaves the criteria and posting statuses unchanged.
- QA-04: the focus-order test now checks the exact element at each step, with and without chips.
- QA-07: opening `/settings#job-criteria` while signed out goes to sign-in and shows no criteria.
- Results: web tests 851/851, typecheck clean, lint clean (2026-10-21T20:57:00Z, candidate sha256 prefix `11a1859b19f90504`).

## r3 changes (run 3, after the slice 8 merge)

Author: Frontend Engineer. Branch `epic-0004/job-criteria`, on top of the backend merge commit `8940a31`. No change to `apps/api` or `packages/contracts`.

Cost reporting (`reporting_only`): Estimate unavailable (no shared whole-feature estimate was handed in). Actual cost unavailable: this session has no token or price telemetry.

### 1. Merge review (design-spec r2 B2, api-contract r1 "How the two features combine")

Checked in `apps/web` after the merge with `origin/main` (slice 8):

| Item | Finding |
|---|---|
| Slice 8 filter bar ("Search job titles", "Role family", "Clear filters") | Kept above the tab section, unchanged. `FilterBar` still gets `showClear={!isFilterEmpty}`. |
| Load error (B2 step 1) | `LoadErrorAlert` is the first branch. Correct. |
| Rows (step 2), count line, filtered rank hint | Unchanged from slice 8. Correct. |
| `FilterEmpty` (step 3) | Checked before rows and the criteria state. `isFilterEmpty` needs `totalCount === 0`, so it never hides rows. Correct. |
| Criteria empty state (step 4) | **Fixed.** The merge rendered it when `tab === "ranked" && page.criteriaEmptyState`, without the "no selection on" condition. In a settled view `FilterEmpty` already won, but while a filtered view loads (`isPlaceholder`, so `isFilterEmpty` is false) an empty Ranked page with a selection on could show the criteria state for one frame. The branch is now `tab === "ranked" && !view.isFiltered && page.criteriaEmptyState`, which matches B2 step 4 word for word. |
| Built `EmptyState` (step 5) | Unchanged. |
| "Technologies not checked" badge on paged rows | `StatusCell` renders it from each row's `technologiesNotChecked` (ranked rows only), so rows added by Load more get it. Now covered by a test. |
| New skip lines on paged rows | `skipLine(posting)` reads each row, so pages 2+ get `C-JC-SKIP-WEAK` and `C-JC-SKIP-TECH`. Now covered by a test. |

The order in the JSX is load error, `FilterEmpty`, rows, criteria state, `EmptyState`. That is the same outcome as B2's order because `FilterEmpty` implies zero rows. A code comment in `postings-page.tsx` says so.

### 2. D4: `CircleQuestionMark`

"Technologies not checked" uses Lucide `CircleQuestionMark` (outline badge, `aria-hidden` icon, copy unchanged) instead of `CircleDashed`:

- Row: `entities/job-posting/ui/posting-badges.tsx` `TechnologiesNotCheckedBadge`.
- Detail: `components/posting-evidence/ui/technologies-panel.tsx` now renders the same `TechnologiesNotCheckedBadge` instead of its own copy of the badge, so the two cannot drift.
- `CircleDashed` stays for the "Unverified: {rule}" labels, as the design spec requires.

Tests assert the rendered SVG has class `lucide-circle-question-mark`, not `lucide-circle-dashed`, and `aria-hidden="true"`, on the table row, the card and the detail section.

### r3 files changed

| File | Change |
|---|---|
| `apps/web/src/pages/postings/ui/postings-page.tsx` | Criteria empty state gated on no selection; precedence comment |
| `apps/web/src/entities/job-posting/ui/posting-badges.tsx` | `CircleQuestionMark` |
| `apps/web/src/components/posting-evidence/ui/technologies-panel.tsx` | Reuses `TechnologiesNotCheckedBadge`; drops `CircleDashed` |
| `apps/web/src/app/__tests__/job-criteria-postings.test.tsx` | 6 new tests (r7 and B2), icon assertions |

### r3 Gherkin coverage update (postings-page.feature r7)

P = `apps/web/src/app/__tests__/job-criteria-postings.test.tsx`.

| AC | Scenario | Test | Replaces |
|---|---|---|---|
| 6.1, 7.3 | The Postings page offers no Job criteria controls (r7) | P "@ac-6.1 @ac-7.3 keeps exactly the tabs…, with no Job criteria controls" (asserts the only list controls are the "Search job titles" box and the "Role family" button) | r2 row "No filter controls, no Filters" |
| 6.1 | Slice 8 controls narrow the Ranked tab's criteria-matching postings (r7) | P "@ac-6.1 role family and title search narrow the Ranked tab's criteria-matching postings; Clear filters restores them" (exact table data; Clear filters restores the three; skip lines unchanged) | new |
| 6.1, 6.3 | A slice 8 selection that empties Ranked shows slice 8's empty state (r7) | P "@ac-6.1 @ac-6.3 a selection that empties Ranked shows slice 8's filter-empty state, even when criteriaEmptyState is true" | new |
| 6.3 | B2 step 3 then 4 | P "@ac-6.3 a selection on an already criteria-empty Ranked tab still shows filter-empty; Clear filters then shows the criteria empty state" | new |
| 6.3 | B2 step 5 | P "@ac-6.3 with no selection and criteriaEmptyState false, Ranked keeps the built empty state" | adds to r2 row |
| — | B2 step 1 | P "a load error wins over every empty state" | new |
| 6.4, 4.5 | Not checked appears in Ranked | P "@ac-6.4 @ac-4.5 … on its row (table and card)" (now also the icon) and P "@ac-6.4 the not-checked badge renders on rows loaded by Load more, and skip lines on paged Skipped rows" | adds to r2 row |
| 4.5 | Detail: not checked | P "@ac-4.5 a posting evaluated before this epic shows Technologies not checked with its note" (now also the icon) | — |

All other r2 rows stand. The nine-row outline for the three conditions stays a backend responsibility (`criteriaEmptyState`).

### r3 verification evidence

The author ran every check below on commit `132aae7` (clean `apps/web` tree). They do not replace independent QA or code review.

The first full web run, at a 1-minute load of 42.8 on 14 cores, had 44 failures, all 5 s test timeouts (1007/1051). A stray job-assistant vitest fork from an earlier session (PID 81304, parent 1, 18 minutes old) was stopped, another project's test run finished, and the load fell to 10. The rerun below passed. No test or timeout was changed.

| Check | Command (repo root) | Time (UTC) | Exit | Result |
|---|---|---|---|---|
| All web tests | `pnpm --filter @eve/web test` | 2026-10-21T23:41Z | 0 | `Test Files 64 passed (64)`, `Tests 1051 passed (1051)`, `Duration 27.09s` |
| Typecheck | `pnpm --filter @eve/web typecheck` (`tsc -b`) | 2026-10-21T23:38Z | 0 | clean, no output |
| Lint | `pnpm lint --force` (turbo, includes boundaries) | 2026-10-21T23:42Z | 0 | `Tasks: 3 successful, 3 total`, `Cached: 0 cached, 3 total` |

### r3 Blockers

None. The contract (`api-contract.r1.md`) gives everything B2 needs: `totalCount` for the filter-empty check and `criteriaEmptyState`, computed with no filter applied.

### r3 TL;DR

- Merge review: the filter bar, title search and role-family selector are intact. One fix: the criteria empty state now also requires no slice 8 selection (B2 step 4); before, it could flash while a filtered view loaded.
- Precedence on Ranked: load error, rows, filter-empty, criteria empty state, built empty state. Tested at each step.
- D4: "Technologies not checked" uses `CircleQuestionMark` on the row and the detail page. The detail page reuses the row's badge component.
- 6 new tests cover the r7 scenarios, the precedence and paged rows. Web tests 1051/1051, typecheck clean, lint clean.

## r3b changes (run 3, repair wave 1)

Fixes `design-review.r2.md` BLOCKER[frontend-engineer] `finding-r3-empty-flash` (`.runs/epic-0004/reports/finding-r3-empty-flash.md`). This supersedes the r3 merge-review row "Criteria empty state (step 4)", which only stopped a criteria-state flash and still let the built "Nothing eligible right now" show during a placeholder load.

### Cause

During a placeholder load (`isPlaceholderData`), `isFilterEmpty` was false (it required `!isPlaceholder`) and the criteria branch was false (the new filter, or `criteriaEmptyState` on the old page), so an empty previous page fell through to the built `EmptyState`. `isFirstRun` was also false while the first-run check was pending, so a first visit to an empty Ranked tab showed "Nothing eligible right now" before "No Job Postings yet".

### Fix

- `pages/postings/model/use-postings-view.ts`: new pure `settledContent()` applies design-spec r2 B2 to a **settled** page and returns `"list" | "filterEmpty" | "criteriaEmpty" | "firstRun" | "rankedEmpty"`, or `undefined` while the view is unsettled (placeholder load, or the first-run check pending). The hook keeps the last settled value and exposes `content` (rows win as soon as they exist; nothing settled yet shows the skeleton) and `isStale`.
- `pages/postings/ui/postings-page.tsx`: renders from `view.content`. The empty-state slot gets the same `opacity-60 delay-150` dimming as the rows while `isStale`. The filter bar's "Clear filters" still hides while `FilterEmpty` shows, including a stale one, so only one "Clear filters" is ever on screen.
- Precedence is unchanged for settled views: load error, filter-empty, rows, criteria empty state (Ranked, no selection), built empty state.

### Tests (written first, red before the fix)

P = `apps/web/src/app/__tests__/job-criteria-postings.test.tsx`, describe "the last settled empty state stays while a view loads". The MSW list handler holds every request until the test releases it. A `MutationObserver` records whether "Nothing eligible right now" (and, where wrong, "No Job Postings yet") was ever in the DOM, so a one-frame flash also fails.

| Path | Test | Red before the fix |
|---|---|---|
| Ranked, type a filter | criteria empty state stays dimmed, then filter-empty | no dimmed criteria state (built empty state showed) |
| Ranked, Clear filters | filter-empty stays dimmed, then criteria empty state; one Clear filters | same |
| Ranked, Clear filters, no postings | filter-empty dimmed, then first-run; never Nothing eligible | same |
| Ranked, Clear filters, no criteria cause | filter-empty dimmed; Nothing eligible only after the page arrives | same |
| Skipped, Clear filters | filter-empty dimmed, then rows | same |
| All, type a filter on an empty tab | first-run dimmed, then filter-empty | first-run not dimmed |
| Tab change from empty Ranked to Skipped | criteria state dimmed, then rows | same |
| First visit to an empty Ranked tab | never Nothing eligible before first-run | `expected [ 'Nothing eligible right now' ] to deeply equal []` |

Red run: 8 failed, 29 skipped (filter `-t "last settled"`). After the fix: P 37/37.

Other placeholder paths checked: Skipped and All tabs share the same branch, so a filter change, Clear filters or a tab change all keep the last settled state (covered above). A view with rows already kept them dimmed (slice 8 WEB-18b, unchanged and passing). Polling refetches are not placeholder loads and do not dim.

### r3b verification evidence

Commit `7e9cc99`, clean `apps/web` tree. Load average 12.0 on 14 cores at the start.

| Check | Command (repo root) | Time (UTC) | Exit | Result |
|---|---|---|---|---|
| All web tests | `pnpm --filter @eve/web test` | 2026-10-22T06:48Z | 0 | `Test Files 64 passed (64)`, `Tests 1059 passed (1059)` (r3: 1051, +8), `Duration 33.58s` |
| Typecheck | `pnpm --filter @eve/web typecheck` (`tsc -b`) | 2026-10-22T06:48Z | 0 | clean, 0 `error TS` |
| Lint | `pnpm lint --force` | 2026-10-22T06:48Z | 0 | `Tasks: 3 successful, 3 total`, `Cached: 0 cached, 3 total` |

### r3b Blockers

None.

### r3b TL;DR

- While a filter change, Clear filters or a tab change loads with no rows yet, the last settled empty state stays, dimmed like rows, until the new page arrives. "Nothing eligible right now" can no longer appear between states, including on a first visit.
- B2 precedence for settled views is unchanged and now lives in one pure function, `settledContent()`.
- 8 new delayed-response tests, written red first. Web 1059/1059, typecheck clean, lint clean.
