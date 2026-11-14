### Indexability map

| Page/Route | Class | Rendering | Rendering OK? | Notes |
|---|---|---|---|---|
| `/settings` (incl. `#job-criteria`) | authenticated | CSR (Vite SPA) | Yes, not indexed | Behind the session guard in `app/router/routes.tsx:63`. New Job criteria section only. |
| `/postings` | authenticated | CSR | Yes, not indexed | Reason lines, row badge and criteria empty state are in-app content. |
| `/postings/:postingId` | authenticated | CSR | Yes, not indexed | New "Technologies mentioned" section. Posting data is per-candidate. |

This epic adds no public-indexable page. Per `.agents/seo.md` step 1, the sections below only confirm that the existing noindex setup covers the changed surfaces and record the document-title and anchor rules.

Evidence of the current setup:
- `apps/web/index.html` ships `<meta name="robots" content="noindex, nofollow" />` and `<title>Eve</title>`. Every app route is served from this file, so all three routes carry noindex in the initial HTML before JavaScript runs.
- `apps/web/public/` holds only `favicon.svg`. No `robots.txt` ships yet. EPIC-0003 `architecture.r1.md` (lines 117, 257-265) plans `public/robots.txt` and an `app.html` fallback that keeps noindex for non-public paths. That work belongs to EPIC-0003.
- EPIC-0001 and EPIC-0003 have no `seo-plan.md`. EPIC-0003's crawl rules live in its architecture file.

### URL structure

- No new or changed URLs. `/settings`, `/postings` and `/postings/:postingId` stay as built.
- `#job-criteria` is a fragment, not a URL. Crawlers ignore it and it needs no canonical or redirect. It must match the section `id="job-criteria"` (design-spec B1, architecture line 274), lowercase and hyphenated like the existing `#contact`, `#ai-provider` and `#employer-list` anchors. `useScrollToHash` resolves it once all Settings queries succeed.
- Canonical: none for authenticated routes. Trailing slash: unchanged router behaviour. Redirect map: none.

### Page metadata

No meta description, OG image or canonical: these pages are not indexed and are not shared publicly. Document titles use the existing `useDocumentTitle` hook (`shared/lib/use-document-title.ts`), which sets `"{Page title} · Eve"`.

| Route | Title (max 60 chars) | Meta description | Copy key | OG image | Canonical |
|---|---|---|---|---|---|
| `/settings`, `/settings#job-criteria` | `Settings · Eve` (unchanged) | None | Built literal in `settings-page.tsx:19` | None | None |
| `/postings` | `Job Postings · Eve` (unchanged) | None | `jobPostingCopy.pageTitle` | None | None |
| `/postings/:postingId` | `{posting name} · Eve`, falling back to `Job Postings · Eve` while loading (unchanged) | None | `postingName(posting)` / `jobPostingCopy.pageTitle` | None | None |

Rules for this epic:
- The hash does not change the title. Do not title the page "Job criteria · Eve" when `#job-criteria` is present.
- None of the new copy-deck strings (`C-JC-*`) feed a document title.

### Structured data

**None.** No public page; posting data is private to the candidate. Do not add `JobPosting` JSON-LD to `/postings/:postingId`.

### Performance budgets

Not indexed, so no search ranking impact. Product budgets at Google's "good" thresholds still apply:

| Template | LCP | INP | CLS | Main risk |
|---|---|---|---|---|
| Settings | ≤ 2.5 s | ≤ 200 ms | ≤ 0.1 | The new job-criteria query joins the page loading gate. The scroll to `#job-criteria` runs only after all queries succeed, so skeletons must reserve the section height to avoid a jump. |
| Postings list | ≤ 2.5 s | ≤ 200 ms | ≤ 0.1 | Criteria empty state replacing the list after load. |
| Posting detail | ≤ 2.5 s | ≤ 200 ms | ≤ 0.1 | "Technologies mentioned" section inserted below the Match panel after data loads. |

### Crawl configuration

- Noindex mechanism: the existing `<meta name="robots" content="noindex, nofollow" />` in `apps/web/index.html`. It must stay in the file that serves `/settings` and `/postings*`. If EPIC-0003's prerender ships, these routes must resolve to the noindex `app.html` fallback, never a prerendered public file.
- `robots.txt`: no change from this epic. Ship EPIC-0003's planned contents when that epic lands:
  ```
  User-agent: *
  Disallow: /v1/
  Allow: /
  ```
  This also blocks the new `GET`/`PUT /v1/candidate-settings/job-criteria` endpoints. Do not add `Disallow: /settings` or `/postings`: a crawler blocked by robots.txt cannot read the noindex meta.
- Sitemap: none of these routes are listed.
- Status codes and caching: unchanged. Unauthenticated requests follow the existing session-guard redirect to sign-in.
- `hreflang`: not applicable (English only).

### Keyword hypotheses

| Page | Primary query | Intent | Source or **Unverified** |
|---|---|---|---|
| None | None | None | No indexable page in scope |

### Blockers

None.

### TL;DR for downstream agents

Frontend: no server-rendered metadata or structured data is needed. The three changed routes are authenticated CSR pages already covered by the `noindex, nofollow` meta in `apps/web/index.html`. Keep the existing titles through `useDocumentTitle` ("Settings · Eve", "Job Postings · Eve", "{posting name} · Eve"); the `#job-criteria` hash must not change the title. Give the section `id="job-criteria"` and add its query to the `useScrollToHash` readiness gate. DevOps: ship nothing new for this epic. Keep the noindex meta on the app shell; `robots.txt` and the noindex `app.html` fallback remain EPIC-0003 deliverables. Do not disallow `/settings` or `/postings` in `robots.txt`.
