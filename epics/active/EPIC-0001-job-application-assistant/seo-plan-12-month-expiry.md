# SEO plan: slice 9, 12-month automatic expiry

Run epic-0001-slice-09, actor seo, attempt seo-1. Worktree checked at `eb6fe90`.

**Nothing indexable.** Every surface in this slice is authenticated and client-rendered. No SEO work is needed.

### Input pins

| Input | sha256 |
|---|---|
| `prd-12-month-expiry.md` | `f3e5f22c1244823013265ef97a9bb3de0d24c25633d692fa65873782b5156095` |
| `architecture-12-month-expiry.md` | `507919afaac0ed54e152d6475290af751e46a02a39e4e93ac6f9b3568c94f0f4` |
| `design-spec-12-month-expiry.md` | `b13f69f15127000ba32273e44843aba3a2657663bd7c3c1b278666b5a03af6cb` |
| `copy-deck-12-month-expiry.md` | `847fa1eb7ec149eebeecac0ec8e9136f79ea384290b507e4a9c88ecaf1879627` |

### Indexability map

| Page/Route | Class | Rendering | Rendering OK? | Notes |
|---|---|---|---|---|
| `/privacy` (Retention section, `#retention`, `#records`) | authenticated | CSR | Yes (not indexed) | Under `<RequireSession />` |
| `/applications`, `/applications?retention=due\|waiting` | authenticated | CSR | Yes (not indexed) | Query parameter on an authenticated route |
| `/applications/:applicationId` (expiry item, minimal record view) | authenticated | CSR | Yes (not indexed) | Under `<RequireSession />` |
| `GET /v1/retention` | API, authenticated | JSON | n/a | Not a page |
| Daily summary email line (`C-RET-20`) | email | n/a | n/a | Links to `/privacy#records`, which requires sign-in |

### Repo evidence

| Check | Evidence | Result |
|---|---|---|
| Session gate | `apps/web/src/app/router/routes.tsx:48-66`: `/applications`, `/applications/:applicationId` and `/privacy` are children of `element: <RequireSession />`. Only the sign-in route sits outside. | Authenticated |
| Unauthenticated access | `apps/web/src/app/router/require-session.tsx:18-20`: on 401 it renders `<Navigate … replace />` to sign-in with the path, query and hash as `next`. A crawler never gets page content. | No content exposed |
| noindex | `apps/web/index.html:10`: `<meta name="robots" content="noindex, nofollow" />`. It is the single SPA shell, so it covers every route and every query string. Guarded by `apps/web/src/app/__tests__/index-html-robots.test.ts`. | Unchanged |
| Public files | `apps/web/public` holds only `favicon.svg`: no `robots.txt`, no sitemap. | Unchanged |
| API | `apps/api/src/auth/auth.module.ts` registers a global `APP_GUARD`; the architecture adds `/v1/retention` as an authenticated read. JSON, no HTML. | Not crawlable |

### `?retention` query

It creates no crawlable surface. It is a filter on an authenticated client route: the same `index.html` shell with the same noindex meta is served for any query, and without a session the route redirects to sign-in. Only two values are honoured (`due`, `waiting`); an unknown value shows the full list (design spec B3), so no parameter space is generated. No public page links to it; the links are in `/privacy` and the authenticated list itself. No canonical or sitemap rule is needed.

### URL structure, page metadata, structured data, performance budgets, keyword hypotheses

Not applicable: no public-indexable page. The `<title>` stays "Eve"; add no per-page metadata, Open Graph tags or JSON-LD.

### Crawl configuration

No change. Keep the noindex meta in `index.html`. Ship no `robots.txt` or sitemap for the dashboard.

### Blockers

None. The standing note from slice 8 still applies to DevOps, not this slice: add `X-Robots-Tag: noindex, nofollow` when the dashboard gets a production host.

### TL;DR for downstream agents

Frontend: `/privacy`, `/applications` with `?retention=due|waiting`, and the minimal record view stay behind `RequireSession`, client-rendered and not indexable. Add no SEO metadata, and keep the noindex meta in `apps/web/index.html`. DevOps: no crawl files or headers change in this slice.
