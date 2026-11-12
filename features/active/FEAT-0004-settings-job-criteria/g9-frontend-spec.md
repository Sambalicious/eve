# g9 Frontend spec: criteria note on a sample under review

Run g9, branch `feat/sample-review-criteria-status`. Role: Frontend Engineer. Input: `g9-design-spec.md` (commit dcb24fc), user decision O6. Code commit: 53f52f0. This is author evidence, not independent QA or review.

Cost reporting (`reporting_only`): Estimate unavailable, because this worker has no pricing or telemetry source. Actual cost unavailable.

## Technology choices

No new choices. The work uses the existing stack: React and React Router, React Query (the page already reads `GET /v1/job-postings/{id}`), Tailwind with the shadcn `Alert`, lucide `Info`, and Vitest with RTL, user-event and MSW (contract-parsed fakes in `shared/testing`).

## API contract gaps

None identified. The note reads `status`, `skipReason`, `skipDetail`, `applicationSystem` and `match` (mapped to `coverage`) from the posting detail the page already loads.

## Screen-to-endpoint mapping

| Screen / component | Method | Endpoint | Auth | Notes |
|---|---|---|---|---|
| Sample review, `SampleCriteriaNote` | GET | `/v1/job-postings/{id}` | session | Existing query `jobPostingQueryOptions`. No new request. |
| Sample review, action bar | POST | `/v1/applications/{id}/sample/approve`, `/sample/reject` | session + CSRF | Unchanged. |

## Component architecture

FSD layers are respected (`pnpm lint --force` passes, with `eslint-plugin-boundaries` and the component import rule):

- `entities/application/model/submission-copy.ts`: `submissionCopy.sample.criteriaNote.{title, body}`. The doc comment names the slot IDs.
- `features/review-sample/model/criteria-note.ts`: `criteriaNoteReason(posting)` is the posting half of the show rule. It returns `skipLine(posting)` only for `status === "skipped"` with `weak_core_match` or `technology_mismatch`, and `null` otherwise, including when the posting has not loaded.
- `features/review-sample/ui/sample-criteria-note.tsx`: a pure component with props `{ id, reason }`. It renders the `Alert` default variant with `role="note"`, `aria-labelledby` set to its title, an `Info` icon with `aria-hidden`, the title, the reason, the body and a `Link` "Change job criteria" to `/settings#job-criteria`. No data access.
- `features/review-sample/ui/sample-action-bar.tsx`: a new optional prop, `approveDescribedBy`, sets `aria-describedby` on "Approve and submit". It is absent when no note shows.
- `pages/sample-review/ui/sample-review-page.tsx`: the sample half of the show rule, `isAwaiting || review.submitting`. A `useId()` id. The note sits between the stalled line and `MissingAnswerWarning`.

`isAwaiting` already includes "back in review after C-SAMPLE-13": `awaiting_review` with no result, or a result of `not_submitted`. Any other outcome makes both `isAwaiting` and `submitting` false, which hides the note.

## State management plan

| State | Lives in | Changed by |
|---|---|---|
| Posting status and skip reason | React Query `["job-postings","detail",id]` | Load, window-focus refetch, invalidation by a Job criteria save (`["job-postings"]`) |
| Sample under review | Submission query + `useReviewSample` (`result`, `submitting`) | Approve, reject, worker settle polling |
| Note id | `useId()` in the page | Never |

## API integration layer

Unchanged. The repository parses the posting with zod and maps it to `JobPostingDetail`. A loading or failed posting gives `posting.data === undefined`, so no note shows and the page works as before.

## Implementation and tests

Changed files (commit 53f52f0):

- `apps/web/src/entities/application/model/submission-copy.ts`
- `apps/web/src/features/review-sample/model/criteria-note.ts` (new) and `criteria-note.test.ts` (new, unit tests)
- `apps/web/src/features/review-sample/ui/sample-criteria-note.tsx` (new)
- `apps/web/src/features/review-sample/ui/sample-action-bar.tsx`, `index.ts`
- `apps/web/src/pages/sample-review/ui/sample-review-page.tsx`
- `apps/web/src/app/__tests__/sample-criteria-note.test.tsx` (new, 35 page-level MSW tests)
- `apps/web/src/app/__tests__/submission-helpers.tsx`: `openSubmission` now also returns its `career` and `discovery` fakes. The change is additive and existing callers are unaffected.

Responsive behaviour: the reason and body lines use `text-pretty [overflow-wrap:anywhere]`. Below 768px the link has `scroll-mb-20`, which keeps it clear of the sticky action bar when focus scrolls it into view. `md:scroll-mb-0` removes the margin where the bar is static. There is no motion.

TDD: I wrote the page tests first. The red run had 28 failing tests and 7 passing; the 7 were cases where no note already held (`/tmp/g9/g9-red.log`). Then I implemented, and the green run passed 51 of 51 (page and unit tests, `/tmp/g9/g9-green.log`).

## Verification evidence

Candidate is 53f52f0e1ac0. Content hashes (sha256, 12-character prefix): note 89dad652b927, model 9f806e07a812, page c3bf3ae671a8, test 6bab5b9a58eb. Environment: macOS, Node through pnpm, jsdom. The shared machine ran at load 25 to 47.

| Check | Command (dir `apps/web` unless noted) | Timestamp (UTC) | Exit | Result |
|---|---|---|---|---|
| Red run | `pnpm exec vitest run src/app/__tests__/sample-criteria-note.test.tsx` | 2026-10-22T17:10Z | 1 | 28 failed, 7 passed (expected red) |
| Green targeted run | `vitest run …criteria-note.test.ts …sample-criteria-note.test.tsx --testTimeout=30000` | 17:13Z | 0 | 51 passed |
| Typecheck | `pnpm --filter @eve/web typecheck` (root) | 17:14Z | 0 | clean |
| Lint | `pnpm lint --force` (root) | 17:14Z | 0 | 3 of 3 tasks successful |
| Full suite, first run | `pnpm --filter @eve/web test` (root) | 17:15–17:22Z | 1 | 307 failed / 1093 passed, 226 of them "timed out in 5000ms" at load ~40 (`/tmp/g9/g9-web-full.log`) |
| Rerun of the 27 failed files | `vitest run <27 files> --testTimeout=30000` | 17:26–17:28Z | 1 | 790 passed, 1 failed (`job-criteria-postings` "a load error wins…"). It passed alone twice, and its file passed in the next run |
| Focused group | `vitest run job-criteria-postings activation-gate sample-criteria-note features/review-sample --testTimeout=30000` | 17:29Z | 0 | 152 passed |
| Full suite, final | `pnpm --filter @eve/web test -- --testTimeout=30000` (root) | 17:30–17:31Z | 1 | 1399 passed, 1 failed: `stack-posts-page` "every control is reachable by keyboard", a 5000 ms per-test timeout that the flag doesn't override (`/tmp/g9/g9-web-full2.log`). It passed alone twice. Not touched by this change |

Unrun here: check 14 at real 375px and 1280px viewports (Designer review with Playwright MCP) and check 16 (API characterization test). The backend is unchanged.

## Gherkin scenario coverage (design acceptance checks)

G9 Gherkin is not written yet; the design names it "new (G9 Gherkin to add)". The checks map as follows (all in `sample-criteria-note.test.tsx` unless noted; observed: pass in the green and final runs).

| Check | Behaviour | Test |
|---|---|---|
| 1 | Ranked: no note | "check 1: a ranked posting shows no criteria note" |
| 2, 15 | Title, C-JC-SKIP-WEAK 70%/80%, body, link `/settings#job-criteria`, in order; exact text; no "Filters" | "check 2: …" |
| 3 | `match` null or `totalCount` 0: C-SKIP-4 | "check 3: …" ×2; unit `criteria-note.test.ts` |
| 4 | `technology_mismatch`: C-JC-SKIP-TECH | "check 4: …" |
| 5 | excluded, other skip reasons, checking, waiting, evaluation_failed: no note | "check 5: …" ×8; unit tests |
| 6 | Posting loading or 404: no note, approval works | "check 6: …" ×2 |
| 7 | Approve enabled, C-CONFIRM-3 unchanged, `POST …/sample/approve` sent; Reject unchanged | "check 7: …" ×2 |
| 8 | `aria-describedby` resolves to the note (accessible description equals the note's text); absent without a note | "check 8: …" ×2 |
| 9 | Note before C-SAMPLE-8, both before the action bar | "check 9: …" |
| 10 | Stays during Submitting… (after approving, and when found submitting on load); gone after uncertain, blocked, duplicate, excluded, confirmed; back after C-SAMPLE-13 (worker return and `not_submitted` at approval) | describe "the note through an approval (check 10)" ×8 |
| 11 | Approved (confirmed, blocked) or rejected: no note | "check 11: …" ×3 |
| 12 | `role="note"`, no `aria-live`, icon `aria-hidden`; a focus refetch from ranked to skipped adds the note with focus unchanged; ranked again removes it and the description | "check 12: …" ×2 |
| 13 | A Job criteria save marks the detail query invalidated; returning to the page shows the note without a reload | "check 13: …" |
| 14 | jsdom part only: lines wrap anywhere; link `scroll-mb-20 md:scroll-mb-0` | "check 12: role note…" (class assertions). Real-viewport check unrun (Designer review) |
| 16 | Backend refuses nothing | Backend responsibility; no API change in this run |

## API state coverage

Sample review, posting detail used by the note:
- [x] Loading: no note; the page and action bar render (check 6).
- [x] Success: note per the show rule (checks 1 to 5).
- [x] Empty: not applicable (single resource). A missing `match` gives the C-SKIP-4 fallback (check 3).
- [x] Error: 404 gives no note and approval still works (check 6).

## Known risks and trade-offs

- A second tab's save shows here only after a focus refetch or navigation (accepted in the design's worst-case table). There is no polling for this.
- The 375px link clearance uses `scroll-mb-20` (80px). It assumes the action bar's height with one row of buttons; if the buttons wrap at very narrow widths the bar grows. The Designer's viewport review should confirm it.
- `openSubmission` now returns two more fields. Callers that spread its result get extra keys; none rely on the key set.
- The full-suite runs on this machine were noisy from load. Both failures that were left are 5 s timeouts in files this change does not touch, and each passed when run alone.

## Blockers and repair handoff

None. Open and outside this run, as the design records: a row hint on the Awaiting review list (it needs `SampleRow.postingSkip`) and a future "make sample" web entry. Next steps: independent QA, Designer review at 375px and 1280px (check 14), and a fresh code review.

## TL;DR

Added `SampleCriteriaNote` to `/activation/:applicationId`, between the stalled line and C-SAMPLE-8. It shows while the sample is awaiting review (including after C-SAMPLE-13) or submitting, and only when the posting is `skipped` as `weak_core_match` or `technology_mismatch`. The text is the exact copy, the `skipLine()` reason, and the reused "Change job criteria" link. It is a muted `Alert` with `role="note"` and a hidden `Info` icon, and "Approve and submit" is `aria-describedby` the note. Nothing is refused, and there is no API change. 35 page-level MSW tests and 16 unit tests pass. Typecheck and lint are clean. The final full suite passed 1399 of 1400; the one failure is a load timeout in an untouched file, and that test passes when run alone. The real-viewport check (14) is left for Designer review.
