# EPIC-0006 Frontend spec: role relevance, posting age, Check again

## TL;DR

The web implements contract v1.18.0 (r1). It builds against MSW fakes that parse every body with the real `@eve/contracts` schemas from Backend commit `ab72269`, so no temporary contract module exists. Branch `epic-0006/fe`.

Built:

- Settings > Job criteria: "Role families" (13 checkboxes, examples, a counter linked by `aria-describedby`) and "Seniority" (radios). One Save sends all five fields.
- Postings: the age label from server `ageDays >= 31`, the hidden-count line, the all-hidden empty state, and the Check again panel with its dialog and toasts.
- Statuses: the Not checked yet badge, the waiting notice variant chosen by `waitingReason`, and the new failure lines.
- Detail page: the hidden notice, the Posted/Updated date fact, and no Prepare documents button when hidden.
- Paste result: a line that names the hidden reason.
- Posting filter panel: lists only target families.

Fast checks pass: tsc, eslint, and vitest at 2193/2193. The integration against the real backend has not run yet. The designer preview runs at **http://127.0.0.1:5186** (background process `bgp_16c39007e001ajchVO4S7dRAwx`, pid 99277).

## Technology choices

| Layer | Choice | Rationale |
|---|---|---|
| Framework, routing, data | React 19, react-router 7, React Query 5 (existing) | No change |
| Types | `@eve/contracts` v1.18.0 zod schemas | Single writer is Backend; no retyped shapes |
| New slice | `features/check-again` (model + ui) | FSD; components take props, hook owns mutation |
| Copy | `entities/job-posting/model/relevance-copy.ts`, `features/edit-job-criteria/model/copy.ts` | Keyed by copy-deck.r1 slots; `relevance-copy.test.ts` reads the deck and fails on drift |
| Tests | Vitest + RTL + MSW (existing fakes extended) | Contract-parsed fixtures |
| Preview | Vite plugin `contractPreview` (dev serve only, `EVE_PREVIEW=1`) + `preview.html` + `src/app/preview/*` | Real app over MSW browser worker; excluded from `vite build` (verified) |

## API contract gaps

None identified. Every field the design needs exists in api-contract.r1. The web uses the contract's field names, `postedDateKind` and `recheckableCount`, instead of the design-spec names.

## Screen-to-endpoint mapping

| Screen / component | Method | Endpoint | Notes |
|---|---|---|---|
| Settings Job criteria | GET / PUT | `/v1/candidate-settings/job-criteria` | PUT always sends 5 fields + CSRF |
| Postings board, panel, hidden line, filter panel | GET | `/v1/job-postings` | `hiddenCounts`, `recheckableCount`, `targetRoleFamilies`, `waitingReason` from page 1 |
| Check again | POST | `/v1/job-postings/check-again` | body `{}` + CSRF; invalidates `["job-postings"]` on 200 |
| Posting detail | GET | `/v1/job-postings/{id}` | `hiddenReason`, `postedOn`, `postedDateKind`, `ageDays` |
| Add a job link | POST | `/v1/job-postings/links` | `posting.hiddenReason` picks the hidden line; suppresses the success toast |

## What was built (file map)

- `entities/job-posting`:
  - `model/job-posting.ts`: 13 families, `not_checked`, `PostedDate`, `HiddenCounts`, `WaitingReason`, `CheckAgainResult`.
  - `api/job-posting-repository.ts`: maps the new fields and adds `checkAgain()`, which parses the response with zod.
  - `model/relevance-copy.ts`, `model/reason-line.ts`, `ui/posting-badges.tsx`: `PostingAge`, the Not checked yet badge, and the failed badge text from the deck.
  - `model/copy.ts`: the 13 labels and the new failure lines. "Paste the link again later" is gone.
- `entities/candidate-settings`: adds `targetRoleFamilies` and `seniorityFloor` to the model and the PUT.
- `features/edit-job-criteria`:
  - `ui/role-families-field.tsx`: the group is named by its legend through `aria-labelledby`. The counter and helper describe it, plus the error when shown. Each checkbox is named by its label and described by its example. Checkboxes use `aria-disabled`, never `disabled`.
  - `ui/seniority-field.tsx`.
  - Form: families come first. Zero families is refused before sending, focus moves to the first checkbox, and the error re-validates on change. A server field error on `targetRoleFamilies` shows `errorServer`.
- `features/check-again`:
  - Outcome mapping in this order: `queued === 0`, then `checking`, then `waiting_to_be_checked`. Waiting is an info toast with an announcement.
  - Failures: 401 goes to the global sign-in. A 4xx with a message shows the message verbatim. A 5xx, a network failure, a 4xx without a message, or a schema-invalid 200 shows `errorNet`.
  - The panel has no live role. The dialog uses `ConfirmDialog` with Cancel focused and the alert slot. When the panel unmounts, focus returns to the active tab.
- `features/filter-postings`: the panel lists `targetRoleFamilies`. URL parsing still accepts all 13 keys (AC-3.7).
- `pages/postings`:
  - B4 precedence: filter empty, then rows, then all hidden (unfiltered All with no rows; on other tabs, the existing one-row All probe says nothing is visible), then the criteria empty state, then the built empty state.
  - The hidden line has its link except in the all-hidden state.
- `pages/posting-detail`: the hidden notice (link only for `off_target` and `below_seniority_floor`), the Posted/Updated fact in `<time>`, and the age label in the header. Prepare documents shows only when `ranked && hiddenReason === null`.
- `features/paste-job-link`: the `addJobLink.hidden.created` and `.existing` lines with "View it".
- `shared/lib/format-wat.ts`: Node and Chromium ICU format September as "Sept". The function now writes "Sep", per posting-age.feature ("24 Sep 2026").
- `shared/testing`: the discovery fake adds `hiddenReason`-driven visibility, counts, `recheckableCount`, `waitingReason`, Check again (claim, movedTo, and the outcomes nothing_left, 500, 403, malformed, network), and the `dated()` and `UNDATED` helpers. The career fake adds `defaultJobCriteria()`. `contract-handlers` adds `posting_hidden` 409 with the deck message.

## Gherkin mapping (frontend rows)

| Feature : scenario group | Test |
|---|---|
| role-family-catalog AC-1.2 labels/order/old labels gone | `relevance-copy.test.ts`, `role-families-settings.test.tsx`, updated `postings-paging-filter.test.tsx` |
| target-families: fields, defaults, add/remove, combined save, 1 and 13, CSRF, zero refused, cleared, other input kept, 500 keeps input, a11y/keyboard, legend name | `role-families-settings.test.tsx` |
| hidden-board AC-3.5 line (text, tabs, singular, absent, filter ignored, link, not live) | `role-relevance-board.test.tsx` |
| hidden-board AC-3.6 empty states (filter empty + line, Ranked empty + line, all-hidden both bodies, one link, first run) | `role-relevance-board.test.tsx`, `settled-content.test.ts` |
| hidden-board AC-3.7 panel lists targets; follows save; non-target URL → filter empty | `role-relevance-board.test.tsx`, `role-families-settings.test.tsx` |
| applications-and-links AC-3.8 notice per reason, link rule, no rank, no create action (manual), visible has none | `role-relevance-detail-paste.test.tsx` |
| posting-age AC-6.3/6.4 row, card, detail, 30 vs 31, `<time>`, detail date, hidden detail date, undated none | `role-relevance-board.test.tsx`, `role-relevance-detail-paste.test.tsx`, `format-wat.test.ts` |
| posted-date AC-5.7 paste hidden lines (4 reasons, known link, visible keeps toast) | `role-relevance-detail-paste.test.tsx` |
| settings-apply AC-4.3 Not checked yet badge and line, All only, differs from failed | `role-relevance-board.test.tsx` |
| check-again AC-7.3/7.5 count, page level, filter ignored, singular, absent, confirm dialog, cancel, queued toast, nothing new, errorNet, errorApi, panel gone | `check-again.test.tsx`, `check-again-outcome.test.ts` |
| per-candidate AC-7.4/7.5 waiting toast (plural, singular), never queued toast | `check-again.test.tsx` |
| (r1) waiting-notice variant by `waitingReason` | `role-relevance-board.test.tsx` |
| evaluation-failure-lines AC-7.7 all kinds; no "Paste the link again later"; not_configured has no action | `role-relevance-board.test.tsx`, `relevance-copy.test.ts` |

## Designer preview

Server: `EVE_PREVIEW=1 API_PROXY_TARGET=http://127.0.0.1:9 npx vite --port 5186 --strictPort --host 127.0.0.1` from `apps/web`. It runs as background process `bgp_16c39007e001ajchVO4S7dRAwx` (pid 99277) with session lifetime.

Open any app path with `?scenario=<name>`. The choice persists for the tab in sessionStorage. Each load re-seeds the fakes. Signed in as an approved Candidate.

| State | URL |
|---|---|
| Board: age labels (45 Posted, 38/60 Updated, 3 none), hidden line with 4 reasons and link, Check again (4) | http://127.0.0.1:5186/postings?scenario=board |
| Not checked yet badge + line, failure lines (provider_error, not_configured, no_career_profile) | http://127.0.0.1:5186/postings?scenario=board&tab=all |
| Check again → dialog → queued toast; panel leaves, focus to tab | board scenario, press "Check again", confirm |
| Waiting toast (non-Operator) + invitee waiting notice | http://127.0.0.1:5186/postings?scenario=invitee (confirm Check again; Ranked shows notice) |
| Cost-pause waiting notice | http://127.0.0.1:5186/postings?scenario=cost-pause |
| Nothing-new toast | http://127.0.0.1:5186/postings?scenario=nothing-new, confirm |
| Dialog errorNet (500), then retry succeeds | http://127.0.0.1:5186/postings?scenario=check-again-error |
| Dialog errorApi (403 verbatim) | http://127.0.0.1:5186/postings?scenario=check-again-csrf |
| All hidden, undated body (2,222) | http://127.0.0.1:5186/postings?scenario=all-hidden-undated |
| All hidden, settings body (All tab) | http://127.0.0.1:5186/postings?scenario=all-hidden-settings&tab=all |
| Filter empty + linked hidden line | http://127.0.0.1:5186/postings?scenario=board&tab=all&keyword=zzz |
| Posting filter panel (9 target families) | board scenario, "Role family" button |
| Worst case: 4-digit reasons (19,133 hidden), long title/company, Updated 60 days ago | http://127.0.0.1:5186/postings?scenario=worst-case |
| First run, no hidden line | http://127.0.0.1:5186/postings?scenario=empty |
| Detail hidden: older than 60 days (no link, Posted 1 Aug 2026, "Posted 84 days ago", no Prepare documents) | http://127.0.0.1:5186/postings/60000000-0000-4000-8000-000000000004?scenario=board |
| Detail hidden: off-target (link) | http://127.0.0.1:5186/postings/60000000-0000-4000-8000-000000000001?scenario=board |
| Detail hidden: entry-level (link) | http://127.0.0.1:5186/postings/60000000-0000-4000-8000-000000000002?scenario=board |
| Detail hidden: undated (no date fact, no link) | http://127.0.0.1:5186/postings/60000000-0000-4000-8000-000000000003?scenario=board |
| Detail visible: Posted fact + age label + Prepare documents | http://127.0.0.1:5186/postings/60000000-0000-4000-8000-000000000005?scenario=board |
| Detail visible Not checked yet | http://127.0.0.1:5186/postings/60000000-0000-4000-8000-000000000006?scenario=board |
| Settings Role families + Seniority; zero-families refusal (uncheck all, Save) | http://127.0.0.1:5186/settings?scenario=board#job-criteria |
| Paste hidden line | `nextPasted` is not hidden in the preview; use the RTL tests (`role-relevance-detail-paste.test.tsx`) or paste a stored link: none stored hidden by URL. Gap, see below |

Smoke check (Playwright, 1280 and 375 px):

- Board: 4 rows with age labels, the hidden line, and the panel count of 4.
- Settings: 13 checkboxes; the group is described by the count and helper; 2 radios.
- Check again: the dialog title reads "Check 4 postings again?"; after confirming, the toast shows and the panel is gone.
- Hidden detail: the notice shows, Prepare documents is absent, and "1 Aug 2026" shows.
- Off-target detail: one link.
- All hidden: exactly one link to Job criteria.

## Commands and results

Working directory `apps/web` (contracts in `packages/contracts`), Node v26.6.0, pnpm 10.14.0. Run on 2026-10-24 around 04:46Z at candidate `760f980` before this report.

| Command | Exit | Result |
|---|---|---|
| `npx tsc -b` | 0 | no errors |
| `npx eslint .` | 0 | no problems |
| `npx vitest run` | 0 | 118 files, 2193 tests passed |
| `npx vitest run` (packages/contracts) | 0 | 13 files, 730 passed (Backend's, unchanged) |
| `npx vite build --outDir $TMP/eve-build` | 0 | no `setupWorker`, `mockServiceWorker` or preview code in output |

Existing tests changed only where the approved deck or contract supersedes them:

- The 13 family labels.
- `jobCriteria.section.desc`.
- The waiting notice text in WEB-39 and C-LINK-11.
- The `no_career_profile` failure line.
- PUT bodies, which now carry the 2 required fields.
- One more Tab press in WEB-41, because Software engineering now sits before Backend.
- The paged override fixture, which gains the 4 required response keys.
- `postings-copy.test.ts`, which skips the slice-8 deck rows that EPIC-0006 supersedes. `relevance-copy.test.ts` checks those rows against copy-deck.r1 instead.

No test was deleted or weakened.

## Gaps and notes

- **Not integrated with the real backend yet.** That happens when the controller provides the backend build.
- **Paste hidden line is not reachable in the preview.** The preview fake always saves a new link as visible. It is covered by RTL. The Designer can review it from the test, or a later run can add a scenario for it.
- The "Not checked yet" line shows only on visible postings. A hidden `not_checked` detail page shows the hidden notice and the badge, per the deck note.
- `waitingReason` null with a count above 0 is impossible by contract. In that case the web falls back to the cost-pause text.
- Unknown stored family keys can't occur, because the contract enum is strict.
- Gherkin BLOCKERs that the contract carries (the `posting_hidden` text at lines 160) are not frontend items. The web shows API messages verbatim, and the fake uses the r1 message.

## Cost reporting

Mode: reporting_only. Whole-feature estimate: Estimate unavailable, because this session has no pricing or attempt telemetry. Actual cost unavailable for this Frontend session.

## Blockers

None.
