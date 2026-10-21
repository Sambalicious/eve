### Indexability map

| Page/Route | Class | Rendering | Rendering OK? | Notes |
|---|---|---|---|---|
| `/stack-posts` (incl. `?page=N`, `#alert-feeds`) | authenticated | CSR (Vite SPA) | Yes, not indexed | New route under `RequireSession` (design-spec r1 line 28, architecture line 410). Unauthenticated visits go to sign-in. All three sections render only from authenticated API responses. |
| `/settings#job-criteria` | authenticated | CSR | Yes, not indexed | Target of `C-SP-LINKS-EDIT` and `C-SP-LINKS-EMPTY-ACTION`. Unchanged from EPIC-0004. |
| Daily summary email, Stack posts section | not a web page | Server-rendered email | N/A | Not crawlable. Covered below only for link `rel` and URL exposure. |

This epic adds no public-indexable page. Per `.agents/seo.md` step 1, the sections below only confirm that the existing noindex setup covers `/stack-posts`, record the document title, and set the outbound-link and exposure rules.

Evidence of the current setup:
- `apps/web/index.html` ships `<meta name="robots" content="noindex, nofollow" />` and `<title>Eve</title>`. `/stack-posts` is served from this shell, so it carries noindex in the initial HTML before JavaScript runs.
- `apps/web/public/` holds only `favicon.svg`. No `robots.txt` ships yet. EPIC-0003 `architecture.md` (lines 21-29) plans `/robots.txt` and an `app.html` SPA-shell fallback with noindex for every non-public path. That work belongs to EPIC-0003.

### URL structure

- New route: `/stack-posts`. Lowercase, hyphenated, stable. Matches the architecture (line 410), the design spec (line 32) and the email link in `C-SP-EMAIL-MORE` (`{base}/stack-posts`).
- `?page=N` is in-app pagination state. No canonical, no `rel="prev"`/`"next"`: the page is not indexed.
- `#alert-feeds` (target of `C-SP-POSTS-EMPTY-UNVERIFIED-ACTION`) is a fragment. Crawlers ignore it; it needs only the matching section `id="alert-feeds"`.
- Canonical: none for authenticated routes. Trailing slash: existing router behaviour. Redirect map: none (no URL changes).

### Page metadata

No meta description, OG image or canonical: the page is authenticated, noindex and not shared publicly. The document title uses the existing `useDocumentTitle` hook (`apps/web/src/shared/lib/use-document-title.ts`), which sets `"{Page title} · Eve"`.

| Route | Title (max 60 chars) | Meta description | Copy key | OG image | Canonical |
|---|---|---|---|---|---|
| `/stack-posts`, any `?page=N`, any hash | `Stack posts · Eve` (17 chars) | None | `C-SP-PAGE-TITLE` ("Stack posts", fixed) | None | None |

Rules:
- Call `useDocumentTitle(stackPostsCopy[C-SP-PAGE-TITLE])` (or the equivalent copy-object field). Do not hard-code a second literal.
- The title never changes with `?page=`, the hash, the verification state or the feed count. No post title, feed label, mask or job criteria term ever goes into `document.title`. Browser history, tab titles and any analytics that record titles must not carry post content.
- Wording is the Copywriter's. No copy dispute; no `BLOCKER[copywriter]`.

### Structured data

**None.** No public page. Do not add `Article`, `SocialMediaPosting`, `ItemList` or any other JSON-LD for Stack posts. That content is third-party LinkedIn text held privately for one Candidate (PRD AC 5.4, 5.5) and must never be republished as markup.

### Performance budgets

Not indexed, so no search ranking impact. Product budgets at Google's "good" thresholds still apply:

| Template | LCP | INP | CLS | Main risk |
|---|---|---|---|---|
| Stack posts | ≤ 2.5 s | ≤ 200 ms | ≤ 0.1 | Three parallel queries (job criteria, alert feeds, posts) fill three sections. Skeletons must reserve each section's height, and the 50-row Posts list with 2-line clamped snippets must not shift when the empty state resolves. The "Copy" to "Copied" swap must keep its width (copy deck `C-SP-COPIED`). |

### Crawl configuration

**Noindex mechanism.** The existing `<meta name="robots" content="noindex, nofollow" />` in `apps/web/index.html`. It must stay in the file that serves `/stack-posts`. If EPIC-0003's prerender ships first, `/stack-posts` must resolve to the noindex `app.html` fallback, never to a prerendered public file. Never add `/stack-posts` to the prerender list.

**`robots.txt`.** No change from this epic. Ship EPIC-0003's planned contents when that epic lands:

```
User-agent: *
Disallow: /v1/
Allow: /
```

`Disallow: /v1/` also covers the new `GET /v1/stack-posts`, `GET`/`POST /v1/stack-posts/alert-feeds`, `PUT /v1/stack-posts/alert-feeds/verification` and `DELETE /v1/stack-posts/alert-feeds/:id`. They already sit behind the session guard, so robots.txt is defence in depth, not the control. Do not add `Disallow: /stack-posts`: a crawler blocked by robots.txt cannot read the noindex meta and may still list the bare URL.

**Sitemap.** `/stack-posts` is not listed in any sitemap. No sitemap exists today. When EPIC-0003 adds one, it lists only its public pages (`/`). No Stack post canonical URL, feed URL or search link is ever written to a sitemap.

**Status codes and caching.** Unchanged for the HTML shell. Unauthenticated requests follow the existing session-guard redirect to sign-in. API: the architecture (line 366) requires `cache-control: no-store` on the `POST /alert-feeds` 201, the only response that carries a full feed URL. Existing read controllers that return private data (`records.controller.ts`, `approved-answers.controller.ts`) also set `no-store`; whether the new GET routes follow that convention is a Backend and Security decision, not an SEO requirement.

**`hreflang`.** Not applicable (English only).

**Notes for DevOps.**
- Ship nothing new for crawlers in this epic. Keep the noindex meta on the SPA shell.
- If an `X-Robots-Tag: noindex` header is added for the app shell or `/v1/*` (EPIC-0003 scope), `/stack-posts` and `/v1/stack-posts*` are covered by the same rule. Not required here.
- The optional `ALERT_FEED_TEST_ORIGIN` (architecture line 168) is a server-side fetch origin, never a public URL. It must not appear in any served HTML, robots.txt or sitemap, and config refuses it in production.

### Outbound link `rel` attributes

Scope: every link to `linkedin.com` or `google.com` on the page (LinkedIn posts, Google posts, Google articles, Open Google Alerts, post title links) and in the daily summary email.

| Attribute | Rule | Reason |
|---|---|---|
| `target="_blank"` | Required | PRD AC 1.4; Gherkin SPP line 241, PL line 108, DS line 120. |
| `rel="noopener noreferrer"` | Required, exactly these two tokens | AC 1.4 and the three Gherkin steps above. `noopener` stops the opened tab from reaching `window.opener`. `noreferrer` stops LinkedIn and Google from receiving `/stack-posts?page=N` as the Referer. Reuse `ExternalButton` (`features/resolve-submission/ui/external-button.tsx`), which already renders this pair. |
| `rel="nofollow"` | Do not add | See below. |
| `rel="ugc"`, `rel="sponsored"` | Do not add | No crawler sees these links, so the hints have no effect. |

**Why not `nofollow`.** `nofollow` is a hint to crawlers about passing ranking signals. Crawlers never reach these links: the page is behind sign-in and the shell already sends `noindex, nofollow` page-wide; email is not crawled. Adding it would change nothing for search, and it would put a third token in the `rel` that the Gherkin steps assert as `"noopener noreferrer"`. Frontend should not add it. The existing `AttributionLink` in `posting-badges.tsx` (followed link, `rel="noopener"`) is a separate EPIC-0001 contract and must not be reused for Stack posts links.

**Post title hrefs.** Always the stored canonical `https://www.linkedin.com/…` URL (architecture line 364). Never the original `google.com/url` redirect from the feed: a link to the redirect would send the Candidate's click through Google with tracking parameters and would break the "never the redirect" rule in PRD AC 5.1.

### Exposure check: feed URLs and post content

Goal: no Alert feed URL, Stack post, title, snippet or matched-technology list is ever reachable by a crawler or embedded in a crawlable artifact. Each row is a check QA and Security can run against the candidate.

| # | Surface | Rule | Source | Check |
|---|---|---|---|---|
| E1 | Initial HTML of `/stack-posts` | Contains only the static shell: no feed URL, mask, post title, snippet or criteria term. Content arrives only through authenticated `/v1/*` calls after the session check. | `apps/web/index.html`; architecture line 372 | `curl -s {base}/stack-posts` without a cookie: shell or sign-in redirect only, with `noindex, nofollow` present. |
| E2 | `/stack-posts` signed out | Redirects to sign-in. No data rendered, no partial list. | design-spec r1 line 28 | Playwright, no session: lands on sign-in. |
| E3 | `/v1/stack-posts*` signed out | The existing session guard refuses with the `unauthenticated` error envelope (`api-exception.filter.ts`). The body holds only code and message, no feed or post data. | architecture line 281 | `curl` each route without a cookie. |
| E4 | Full feed URL in API responses | Appears only in the `POST /alert-feeds` 201 body, with `cache-control: no-store`. `GET /alert-feeds`, `GET /stack-posts` (`source.maskedUrl`), errors and logs carry the mask only. | PRD AC 7.4, D-E5-5; architecture lines 296, 366 | Int-spec: grep every non-201 response body for `/alerts/feeds/`. |
| E5 | Full feed URL in the DOM after registration | The form clears it after success; the list shows only `{label}` and `…NNNNNN`. The UI reads only label, mask and last-read time from the 201 and never writes the URL to `localStorage`, `sessionStorage` or the document title. | design-spec r1 lines 65, 80; copy deck `C-SP-FEED-ADDED`, `C-SP-FEED-MASKED` | Playwright: after "Alert feed added.", `document.documentElement.outerHTML` and `localStorage` contain no `/alerts/feeds/`. |
| E6 | Feed URL in URLs | Never in a route, query string or hash. `?page=N` is the only query parameter. | architecture line 302 | Review routes and links; Playwright history check. |
| E7 | Referer leakage | Outbound links use `noreferrer`, so LinkedIn and Google never receive `/stack-posts` URLs. The `/stack-posts` URL itself carries no feed URL (E6), so even a leaked Referer would expose nothing private. | AC 1.4 | Web test asserts `rel` on every external link (architecture line 402). |
| E8 | Daily summary email | No full feed URL (label plus mask on failures), no snippet, titles through `untrusted()`. Links are builder search URLs or canonical LinkedIn URLs only. | PRD AC 7.4, 8.4; copy deck `C-SP-EMAIL-FAIL-LINE` | Unit test on `renderDailySummary` output: no `/alerts/feeds/`, no snippet text. |
| E9 | robots.txt, sitemap, prerender output | None of them lists `/stack-posts`, any Stack post URL or any feed URL. | Crawl configuration above | Inspect `dist/` after build: `grep -r "alerts/feeds\|stack-posts" dist/` matches only the JS bundle's route string and copy, never data. |
| E10 | Structured data and meta | No JSON-LD, OG or Twitter tags with post content. Title fixed at `Stack posts · Eve`. | Page metadata above | Playwright: `document.title` constant across states; no `script[type="application/ld+json"]`. |

All ten rules follow from existing PRD, architecture, design and copy decisions. No new behaviour is requested.

### Keyword hypotheses

| Page | Primary query | Intent | Source or **Unverified** |
|---|---|---|---|
| None | None | None | No indexable page in scope |

### Blockers

None.

### TL;DR for downstream agents

Frontend: `/stack-posts` is an authenticated CSR page covered by the `noindex, nofollow` meta in `apps/web/index.html`; it needs no server-rendered metadata, canonical, OG tags or structured data, and must never get JSON-LD for posts. Set the document title through `useDocumentTitle` from `C-SP-PAGE-TITLE`, giving "Stack posts · Eve", and keep it fixed across `?page=`, hashes and states; never put a post title, feed label, mask or criteria term in it. Every linkedin.com and google.com link (search link buttons, Open Google Alerts, post titles) uses `target="_blank" rel="noopener noreferrer"`, exactly those two tokens, through `ExternalButton` or the same markup; do not add `nofollow`, `ugc` or `sponsored`, and do not reuse `AttributionLink`. Post title hrefs are the stored canonical `https://www.linkedin.com/…` URL, never the Google redirect. After a successful registration the full feed URL must leave the DOM and never reach browser storage. Backend: emails use the same `rel` pair and never contain a full feed URL or snippet; keep `cache-control: no-store` on the registration 201. DevOps: ship nothing new for crawlers in this epic. Keep the noindex meta on the SPA shell, never prerender `/stack-posts`, keep it out of any sitemap, and rely on EPIC-0003's planned `robots.txt` (`Disallow: /v1/`, which also covers `/v1/stack-posts*`). Do not add `Disallow: /stack-posts`. QA and Security can run exposure checks E1 to E10 to confirm no feed URL or post content reaches a crawler.
