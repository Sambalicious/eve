# SEO plan r2: slice 8, Job Postings paging and filter (slice 8d follow-ups)

Revision r2 of `seo-plan-slice-08-postings-paging-filter.r1.md` (sha256 `a75ad6fc6aca64aad8f21b80df35ea1c3d8421aa15d6b54a842d72d8206169c4`). Run epic-0001-slice-08d, SEO Specialist. Inputs: `prd-slice-08d-postings-follow-ups.md` (sha256 `56613cc6340fdf1f9d15c9058c97ceaa79447dafecc974fce3e46adda7cffda8`), `design-spec-slice-08-postings-paging-filter.r3.md` (sha256 `c52e06e82b8cea4d819568f12074556f86b59569ee7191b171debb73119bc76c`), `copy-deck-slice-08-postings-paging-filter.r2.md` (sha256 `cb293dba94f4324920956095d377c5169da0b327cafac8bdc27cb0d36d3270d7`). Worktree checked at `c2bf6bd`.

Result: no change. The classification, the noindex mechanism, and every finding in r1 and the original plan stand.

### What was re-checked

| Check | Evidence | Result |
|---|---|---|
| Routes | PRD 8d adds no route. Spec r3 changes only behaviour inside `/postings`. `apps/web/src/app/router/routes.tsx` is unchanged in the worktree since `121802c`; `/postings` and `/postings/:postingId` are still children of `<RequireSession />`. | No route added, removed or renamed. Nothing is indexable. |
| URL and query parameters | 8d.13 to 8d.15, spec r3 J2/J6: a `keyword` that folds to empty (zero-width, format or combining characters only) is dropped from the URL with history replaced, like any other invalid value. Mixed visible and invisible keywords stay as given. | The URL surface shrinks; no new parameter, value or pattern. The page is authenticated, so no canonical or redirect rule is needed for the dropped value. |
| Rendering | Unchanged: client-rendered SPA behind a session guard. | Acceptable for an authenticated page (r1). |
| Noindex mechanism | `apps/web/index.html` line 10 still has `<meta name="robots" content="noindex, nofollow" />`. `index.html` and `apps/web/public` (only `favicon.svg`) are unchanged. | Unchanged. Keep the meta tag. |
| Copy deck r2 | No string or key changes; slot count stays 56. No page title, meta description or public text. | No metadata impact. |
| Statement timeout (8d.9 to 8d.12) | A timed-out list query returns the existing `500 internal_error` JSON envelope from the api, shown in the signed-in page. | No crawlable status-code change: crawlers never reach the api list endpoint through a public page. |

### Indexability map

Unchanged: `/postings`, with or without `tab`, `families` or `keyword`, is authenticated, client-rendered, and not indexable.

### Blockers

None. The r1 notes for the Candidate still apply: add an `X-Robots-Tag: noindex, nofollow` header when the dashboard gets a production host, and keep the noindex meta tag in `index.html`.

### TL;DR for downstream agents

No change. Slice 8d adds no route or public page; its only URL change is that a keyword of only invisible characters is dropped from `/postings`. Frontend: add no SEO metadata and keep the `noindex, nofollow` meta tag. DevOps (not enabled; the Candidate owns this): the r1 notes still apply.
