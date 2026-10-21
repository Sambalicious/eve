# EPIC-0004 Frontend spec: Job criteria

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
- **How failures are shown:**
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
