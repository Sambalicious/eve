# SEO plan r3: slice 8, Job Postings paging and filter (slice 8d, repair wave 1)

Revision r3 of `seo-plan-slice-08-postings-paging-filter.r2.md` (sha256 `cdd307e27a16fcff5f6396685f7ef7eb15bf2785661ca5edb9f9eb6da48d23f3`). Run epic-0001-slice-08d-b, repair wave 1, seo-attempt-2. Worktree checked at `8d2eae5`.

**No change.** r2 stands in full. This note only re-pins the inputs.

### New input pins

| Input | sha256 |
|---|---|
| `prd-slice-08d-postings-follow-ups.md` (r1) | `44f6807d95630e145a9b17c25a598941a881505fba01afed1f75a21955c59593` |
| `design-spec-slice-08-postings-paging-filter.r4.md` | `3c655208cfb0f0f9012ecf486ee52e4fbf18d25b787d19a8f3579cc999058e11` |
| `copy-deck-slice-08-postings-paging-filter.r3.md` | `43082b21bf7b1d8f4f7931f0b504a96f399a03765a6e484a382d3468a0b1ba7d` |

### What was re-checked

| Check | Evidence | Result |
|---|---|---|
| PRD r1 | Changes the backend pre-filter skip matching and the cursor rule, makes 8d.25 required, and keeps the generic 500 for a timeout. None of these touch routes, URLs or public pages. | No impact |
| Design spec r4 | Makes the `alert.tsx` class fix required and withdraws the `503` sentence. No screen, route or URL change. | No impact |
| Copy deck r3 | No key or string changes; still 56 slots. | No metadata impact |
| Routes and noindex | `apps/web/src/app/router/routes.tsx`, `apps/web/index.html` and `apps/web/public` are unchanged since `121802c`. `/postings` is still under `<RequireSession />`. `index.html` line 10 still has `<meta name="robots" content="noindex, nofollow" />`. | Unchanged |

### Blockers

None. The r1 note for the Candidate still applies: add `X-Robots-Tag: noindex, nofollow` when the dashboard gets a production host.

### TL;DR for downstream agents

No change. `/postings` stays authenticated, client-rendered and not indexable. Frontend: add no SEO metadata and keep the noindex meta tag.
