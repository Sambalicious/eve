# SEO plan r1: slice 8, Job Postings paging and filter

Revision r1 of `seo-plan-slice-08-postings-paging-filter.md` (sha256 `d7779d05d02cbc42031c0dc6200d03e4654b0ba3e884d206f83aa80f8f1fb87c`). Run epic-0001-slice-08b, repair wave 1, seo-attempt-2. Changed inputs: `design-spec-slice-08-postings-paging-filter.r2.md` (sha256 `3d080cae95a17b6377288ea9b0c514aab743990ad983bce252d19697c04110d5`) and `copy-deck-slice-08-postings-paging-filter.r1.md` (sha256 `f9f77825428d66d986b33a0607f7226c9a1dbf76c46f5bf7f983cfbe64117d46`).

Result: no change. The classification and every finding in the original plan stand.

### What was re-checked

| Check | Evidence | Result |
|---|---|---|
| Routes | Spec r2 changes only the `/postings` page. No route is added, removed or renamed. `apps/web/src/app/router/routes.tsx` has no changes in the worktree. | `/postings` is still a signed-in page rendered in the browser. Nothing is indexable. |
| URL and query parameters | Spec r2 keeps `/postings?tab=…&families=…&keyword=…` and the same parameter order. The new panel lives in page state only and writes nothing to the URL. | No new URL surface. |
| Session guard | `/postings` is still under `<RequireSession />`. | Unchanged. |
| Noindex mechanism | `apps/web/index.html` still has `<meta name="robots" content="noindex, nofollow" />`. `apps/web/public` and `index.html` have no changes in the worktree. | Unchanged. |
| Copy deck r1 | It adds two slots for UI inside the panel: `postings.familyMenu.title` "Role family" and `postings.familyMenu.close` "Close". It adds no page title, meta description or public text. | No metadata impact. |

### Indexability map

Unchanged from the original: `/postings`, with or without the filter parameters, is signed-in, rendered in the browser, and not indexable.

### Blockers

None. The two notes for the Candidate in the original plan still apply: add an `X-Robots-Tag: noindex, nofollow` header when the dashboard gets a production host, and keep the noindex meta tag in `index.html`.

### TL;DR for downstream agents

No change. Spec r2's role family panel and copy deck r1's two new strings stay inside the signed-in `/postings` page. They add no route, URL or public text. Frontend: add no SEO metadata and keep the noindex meta tag. DevOps (not enabled; the Candidate owns this): the original notes still apply.
