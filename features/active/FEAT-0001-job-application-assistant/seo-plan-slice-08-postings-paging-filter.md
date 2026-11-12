# SEO plan: slice 8, Job Postings paging and filter

Run epic-0001-slice-08b, SEO Specialist. Inputs: `prd-slice-08-postings-paging-filter.md`, `architecture.r1.md`, `design-spec-slice-08-postings-paging-filter.r1.md`, `copy-deck-slice-08-postings-paging-filter.md`, and the code in `apps/web`, `apps/api`, `docker-compose.yml`.

Finding: nothing in this slice can be indexed. The role rule applies, so this plan stops after the indexability map, the evidence for keeping pages out of indexes, and the TL;DR.

### Indexability map

| Page/Route | Class | Rendering | Rendering OK? | Notes |
|---|---|---|---|---|
| `/postings` | authenticated | CSR (Vite SPA) | n/a, not indexable | Private to the single Candidate. Route sits under `<RequireSession />` (`apps/web/src/app/router/routes.tsx`). |
| `/postings?tab=…&families=…&keyword=…` | authenticated | CSR | n/a | Same route. The parameters are view state only (design spec r1, URL behaviour: order `tab`, `families`, `keyword`; no cursors or loaded pages in the URL). |

### Evidence: authenticated routes stay out of indexes

1. **noindex on every route.** `apps/web/index.html` contains `<meta name="robots" content="noindex, nofollow" />`, and the built `apps/web/dist/index.html` keeps it. The SPA serves one HTML shell for every path, so `/postings` with any query string and the public sign-in page all carry it.
2. **Auth redirect.** `RequireSession` (`apps/web/src/app/router/require-session.tsx`) renders no posting data without a session and redirects to sign-in with the requested path and query as `next`. A crawler gets only the empty shell (`<div id="root">`) plus noindex. Posting data comes from the session-authenticated `/v1` API only (architecture r1, trust boundary 1).
3. **No crawlable URL surface from the new params.** The URLs exist only in the Candidate's own address bar and history. Nothing links to them from a public page, and the app has no sitemap. Invalid values are dropped by rewriting the URL in place (`use-postings-url.ts`), so permutations cannot multiply on a public surface. An unauthenticated fetch of any permutation returns the same noindexed shell.
4. **No `robots.txt` and no `X-Robots-Tag` header.** `apps/web/public` holds only `favicon.svg`. The API does not serve the dashboard bundle, and the repo has no production web server or reverse proxy config, so nothing sets response headers for the dashboard. This is acceptable: the meta tag is enough, and a `robots.txt` `Disallow: /` would stop crawlers from reading that meta tag.

### Blockers

None.

Non-blocking notes for the Candidate (DevOps is not enabled in this run):

- NOTE[candidate]: When the dashboard bundle gets a production host or reverse proxy, add `X-Robots-Tag: noindex, nofollow` to every dashboard response. A header also covers non-HTML responses, and it does not depend on the shell staying unchanged. Do not add a `robots.txt` that disallows the dashboard, because crawlers then cannot read the noindex.
- NOTE[candidate]: Keep `<meta name="robots" content="noindex, nofollow" />` in `apps/web/index.html`. It is the only mechanism in the repo today, and no test checks for it.

### TL;DR for downstream agents

Frontend: this slice has no indexable page. Do not add titles, meta descriptions, canonical tags, or structured data for SEO. The `tab`, `families`, and `keyword` parameters are private view state behind the session guard. Keep the existing `noindex, nofollow` meta tag in `index.html`. DevOps (not enabled; owner is the Candidate): ship no sitemap and no `robots.txt` disallow. When the dashboard gets a production host, add an `X-Robots-Tag: noindex, nofollow` header to every dashboard response.
