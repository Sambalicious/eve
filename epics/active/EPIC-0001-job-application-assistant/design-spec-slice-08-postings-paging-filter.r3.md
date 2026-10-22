# EPIC-0001 slice 8 design addendum r3: Job Postings paging and Posting filter (slice 8d follow-ups)

(r3) Revision r3 of `design-spec-slice-08-postings-paging-filter.md`, written for run epic-0001-slice-08d under the designer instruction at ai-team `12ed9a7` (spec mode, scaled to a small change). r3 is a delta on r2 (`design-spec-slice-08-postings-paging-filter.r2.md`, sha256 `3d080cae95a17b6377288ea9b0c514aab743990ad983bce252d19697c04110d5`). Only the sections below change; each change is marked "(r3)". Every section not listed here is r2 unchanged and is referenced, not copied.

Inputs: `prd-slice-08d-postings-follow-ups.md` (sha256 `56613cc6340fdf1f9d15c9058c97ceaa79447dafecc974fce3e46adda7cffda8`), ACs 8d.12, 8d.13 to 8d.15, 8d.22 to 8d.25; `.runs/slice-08d/scope.md`; copy deck `copy-deck-slice-08-postings-paging-filter.r1.md` (sha256 `f9f77825428d66d986b33a0607f7226c9a1dbf76c46f5bf7f983cfbe64117d46`); slice 8b design review r1 notes (Shift+Tab, 1px overflow, waiting-notice role); the built page in the slice worktree: `pages/postings/ui/postings-page.tsx`, `pages/postings/model/use-postings-view.ts`, `features/filter-postings/ui/filter-bar.tsx`, `features/filter-postings/model/postings-url.ts`, `shared/ui/alert.tsx`, `shared/ui/load-error-alert.tsx`, `shared/ui/button.tsx`, `app/providers/query-client.ts` (read, not edited).

No layout, token, primitive, motion or copy change. No Mobbin research: nothing new is composed (References: r2 unchanged).

## Sections

### UX flows (r3)

r2 J1 to J7 unchanged except:

- **J2 step 5 (r3)**: append "A field holding only characters that `foldForKeywords` removes (zero-width, format or combining characters, 8d.13) counts as empty: the debounce or Enter removes `keyword` from the URL, exactly as a field of only spaces. If the URL had a keyword, it is removed (history replaced). The field keeps showing what the Candidate typed, so its clear button stays visible and removes the invisible text."
- **J6 step 2 (r3)**: the list of invalid values gains "a keyword that folds to empty (only zero-width, format or combining characters, for example `%E2%80%8B`, `%C2%AD`, `%CC%81`)". It is dropped the same way: no error page, URL rewritten without it, history replaced, field empty. A keyword that mixes visible and invisible characters (`re%E2%80%8Bact`) is valid and stays in the URL as given (trimmed); the server folds it.
- **J8 (r3, new failure path): a list request runs past the statement timeout.** The api cancels the query after 5 s and returns the existing generic error envelope (`500 internal_error`, 8d.12). The page treats it as any other server error; nothing new is shown:
  1. First page (open, tab change, filter change, Clear filters, "Try again" in the page alert): React Query retries a 5xx twice (1 s and 2 s backoff, `query-client.ts`). Meanwhile the previous rows stay dimmed (or the first-load skeleton shows) and the list has `aria-busy`. If all three attempts fail, the existing page alert replaces the list: `postings.loadError.alert` with `postings.loadError.retry` (r2 B5). The filter bar stays usable, so the Candidate can retry or narrow the view.
  2. Load more: the same two retries, button busy throughout ("Loading…"). Then the existing load-more failure: rows stay, `postings.loadMore.error` above the button, the button becomes `postings.loadMore.retry`, `postings.announce.loadFailed` is announced. "Try again" resends the same cursor (a 500 is not a rejected cursor, so no restart from page 1).
  3. Background poll (rows in "Checking"): silent, as every poll; loaded rows stay, no alert, no announcement. The next poll tries again.
  Worst case the Candidate waits about 18 s (three 5 s attempts plus 3 s backoff) before the error shows. That is acceptable for a failure that should never happen at 50 ms typical query time (D8d-4); a "taking longer than usual" message would add a string for a path the timeout exists to make rare. No new state, copy slot or status code on the page. If PRD open question 2 later moves the response to `503`, this flow is unchanged: the web treats both as a retryable server error.

### Screen blueprints

r2 B1 to B6 unchanged. B5 (page-load error) now also covers J8 step 1; its wireframe and slots are unchanged. (r3) The waiting notice in B1 is unchanged visually; only its role changes (Accessibility).

### Screen and component inventory (r3)

r2 table unchanged except these rows:

| Screen/Component | Purpose | Key elements | Notes |
|---|---|---|---|
| Waiting notice (`C-LINK-11`) (r3) | Unchecked pasted links | Existing `Alert` with `Clock`, `role="status"` | `role="status"` overrides the `Alert` default `role="alert"` on this one use, as `notify-failure-alert.tsx` and `sample-outcome-alert.tsx` already do. Copy, link and behaviour unchanged (8d.24). Other `Alert` uses keep their roles |
| Page load error (`C-ERR-1`) (r3) | First page failed, including a cancelled (timed-out) list query | Existing `LoadErrorAlert` | No change to the component's content. Optional 8d.25 class fix in `shared/ui/alert.tsx`, see Responsive behavior |
| Title search (r3) | Keyword filter | Unchanged | A value that folds to empty is treated as empty for the URL (J2). The clear button still keys off the raw field value, so invisible text can be cleared |

### Feedback matrix (r3)

r2 table unchanged, with two rows edited and one added:

| Event | Pattern | Tone | Weight | Icon | Copy slot ID | Recovery action |
|---|---|---|---|---|---|---|
| First page fails (r3: network, 5xx, or the api's 5 s statement timeout, after React Query's two retries) | Inline alert panel in place of the list | Destructive | Strong | `CircleAlert` | `postings.loadError.alert`, `postings.loadError.retry` | "Try again" (same request) |
| Load more fails (r3: network, 5xx, or statement timeout, after two retries) | Inline error line above the button, button becomes retry, announced | Destructive | Strong | `CircleAlert` | `postings.loadMore.error`, `postings.loadMore.retry`, `postings.announce.loadFailed` | "Try again" resends the cursor |
| Poll refresh fails (r3, new row; was implicit) | Silent; loaded rows stay | n/a | n/a | none | none | Next poll |
| Invalid value in URL (r3: includes a keyword that folds to empty) | Silent: value dropped, URL rewritten (replace) | n/a | n/a | none | none | n/a. Silence is deliberate (WEB-16) |
| Keyword field holds only invisible characters (r3, new row) | Nothing happens: no URL change, no refetch, no count wording change, no announcement | n/a | n/a | none | none | Clear button or Escape empties the field |
| Waiting postings exist (r3) | Existing notice, neutral alert panel, now a polite status (`role="status"`) | Neutral | Outline | `Clock` | `postings.waitingNotice.text`, `.link` | "See them" |

### Status map

r2 unchanged. A timed-out query has no status of its own: it is "First page failed" or "Next page failed".

### Copy slots (r3)

**Added: none. Changed text: none.** The copy deck r1 needs no revision.

Condition clarifications only (no string change, no Copywriter action):

| ID | r3 condition note |
|---|---|
| `postings.loadError.alert`, `postings.loadError.retry` | "First page failed" includes a list query the api cancelled at its 5 s statement timeout (8d.12). "Couldn't load this page." and "Try again" stay accurate: the cause is not shown, and retrying is safe |
| `postings.loadMore.error`, `postings.loadMore.retry`, `postings.announce.loadFailed` | "Last page request failed" includes a statement timeout. "The ones above are still here." stays true |
| `postings.waitingNotice.text`, `.link` | Rendered in a `role="status"` element instead of `role="alert"`; text unchanged (WEB-39 still quotes it exactly) |

Total stays 56 slots (44 new in slice 8, 12 existing).

### Interaction patterns (r3)

r2 unchanged except:

- **Loading (r3)**: during React Query's retries of a 5xx (J8), the r2 dim (or skeleton on first load) and `aria-busy` simply continue; no extra indicator.
- **URL behaviour (r3)**: the "Keyword" row reads "`keyword` trimmed, removed when empty or when it folds to empty (8d.13)". The "Invalid value on load" row covers a keyword that folds to empty. The web uses the shared `packages/contracts` function the PRD names (8d.14), so the page and the API never disagree on which keywords count.
- **Family panel behaviour, Tab row (r3)**, replaces the r2 row:

| Aspect | Behaviour |
|---|---|
| Tab (r3) | Moves through the panel in DOM order: Close, nine checkboxes, "Show all" (when shown). Focus starts on the first checkbox, so Shift+Tab from it reaches Close. Tab from the last control closes the panel and moves focus to the next control after the button in page order ("Clear filters", or the first list control). **Shift+Tab from Close closes the panel on that same press and puts focus on the "Role family" button** (8d.22); one press, never two. Selections stay applied. No focus trap: the panel is non-modal |

  Implementation note (Frontend's choice): a `keydown` handler on the Close button that, for Shift+Tab, prevents the default move and closes the panel with focus returned to the trigger (as Escape does), or an equivalent focus-out rule. Either way the trigger must hold focus with `aria-expanded="false"` after the single press, at 375 px and 1280 px.

### Style decisions

**Per DESIGN.md.** Unchanged.

### Worst-case data (r3)

r2 table unchanged, plus:

| Component | Long text | Empty | Huge count | Missing field | Behaviour |
|---|---|---|---|---|---|
| Title search (r3) | n/a | Field holding only invisible characters (U+200B, U+00AD, U+2060, U+FEFF, a lone U+0301) looks empty | n/a | n/a | Treated as empty for the URL and the request (no `keyword`). The clear button is visible because the raw value is not empty; it empties the field. No "matching" wording, no rank hint, no "Clear filters" |
| Page alert after timeout (r3) | Fixed text | n/a | n/a | n/a | Same as any first-page failure |

### Accessibility requirements (r3)

r2 unchanged except:

- **Live regions (r3)**: the waiting notice uses `role="status"` (polite) instead of `role="alert"`. It is a calm, persistent fact the Candidate can act on later; it must not interrupt a screen reader on every page load or tab change. It sits outside the page's single visually hidden status region (r2) and does not replace it; the hidden region's messages are unchanged. `LoadErrorAlert` and the load-more error line keep their current roles.
- **Family panel keyboard (r3)**: Shift+Tab from Close closes the panel and returns focus to the "Role family" button in one press (see Interaction patterns). Escape, Close, Tab-out and outside click unchanged.
- **Target size (r3)**, confirms r2, no change: on fine pointers the panel's Close is 28 × 28 px (`Button size="icon-sm"`, `size-7`), on coarse pointers 40 × 40 px (`pointer-coarse:size-10`). 28 px is the intended size, not a defect (8d.23, D8d-8). Basis: WCAG 2.2 SC 2.5.8 Target Size (Minimum, AA) requires 24 × 24 CSS px or the spacing exception; 28 px exceeds it with no reliance on spacing. It matches the other fine-pointer icon buttons in the panel and app (`icon-sm`), keeps the one-line header at 288 px panel width, and the coarse-pointer size covers touch. The 44 px figure (SC 2.5.5, AAA) is not this product's target on fine pointers; DESIGN.md's coarse-pointer sizes apply on touch.

### Responsive behavior (r3)

Breakpoints unchanged. Optional 8d.25 (skip if not trivial):

- **Problem**: on coarse pointers `AlertAction` is `absolute top-2 right-2` and its `Button size="sm"` grows to 40 px (`pointer-coarse:h-10`). A one-line alert is about 46 px tall (12 + 20 + 12 + 2 border), so the button's bottom sits 8 + 40 = 48 px down, past the bottom border (the slice 8b review measured 1 px at 375 coarse; the exact amount depends on line-height rounding).
- **Fix (one class in `shared/ui/alert.tsx` `alertVariants` base)**: add `pointer-coarse:has-data-[slot=alert-action]:min-h-14` (56 px), so the panel always contains the 8 px offset plus the 40 px button plus 8 px below. The title stays top-aligned beside the icon; fine pointers are untouched (8 + 28 = 36 px fits the 46 px panel). Do not move `AlertAction` to vertical centring: on multi-line alerts it would float the button away from the title, and it changes every fine-pointer alert.
- **Recheck** (shared component): every view that renders `AlertAction`, at 375 px coarse and 1280 px fine: `LoadErrorAlert` on Job Postings, Posting detail, Blocked, Documents, Sample review, Settings, Job Sources, Dashboard, Uncertain, Privacy (and minimal records), Application detail, Profile, Applications, Answers, Activation, outcomes list, form answers panel, monthly cost; and the router `page-load-error.tsx`. Pass: the button is fully inside the border, no text overlap with the 72 px right padding, no horizontal scroll.
- If anything beyond that class is needed, 8d.25 is reported as not done and moves to a later slice (PRD 8d.25); it does not block.

### Open design questions (r3)

r2 Q1 to Q7 stand, except:

- **Q6 (r3)**: the waiting notice `role="alert"` item is resolved in this slice (8d.24). The 1 px `LoadErrorAlert` overflow is optional here (8d.25, fix above). The "link(s)" pseudo-plural and the first-run view's two filled buttons stay deferred (PRD non-goals).
- **Q8 (r3, non-blocking)**: a "this is taking longer than usual" message during the up-to-18 s retry window after a timeout. Not added: the timeout should be rare, and the existing dim and error cover it. Revisit only if logs show `57014` on list requests.

### TL;DR for downstream agents (r3)

- No visible layout, motion or copy change; no copy slot added or changed (56 total stands). Copy deck r1 stays as is.
- Shift+Tab from the family panel's Close closes the panel and focuses "Role family" in one press. Close stays 28 px on fine pointers (40 px coarse), above WCAG 2.5.8's 24 px: confirmed, no change.
- The waiting notice becomes `role="status"`; text, link and behaviour unchanged.
- A keyword that folds to empty (zero-width, format, combining characters) is no keyword: dropped from a loaded URL like other invalid values, and typing it changes nothing. Same shared contracts function as the API.
- A list query cancelled by the 5 s statement timeout reuses the existing failure patterns (page alert "Couldn't load this page." / load-more error line, both with "Try again", after React Query's two retries; polls stay silent). Optional: one class in `alert.tsx` fixes the 1 px coarse-pointer overflow, with an all-pages recheck.

### Required Gherkin changes (r3)

Owner: gherkin writer. File `postings-page-filter.feature`. No quoted string changes. Append new scenarios after WEB-46 so no ID shifts; update the SUMMARY rows (8W.6, 8W.13, 8W.14, plus the 8d ACs).

1. **WEB-16 (8W.6, 8d.15)**: add Examples rows to the invalid-URL outline:

   | url | view | rewritten |
   |---|---|---|
   | `/postings?tab=ranked&keyword=%E2%80%8B` | the Ranked tab with no keyword | `/postings?tab=ranked` |
   | `/postings?tab=ranked&keyword=%C2%AD` | the Ranked tab with no keyword | `/postings?tab=ranked` |
   | `/postings?tab=ranked&keyword=%CC%81` | the Ranked tab with no keyword | `/postings?tab=ranked` |
   | `/postings?tab=ranked&families=mobile&keyword=%E2%81%A0%E2%80%8B` | the Ranked tab filtered by "Mobile" with no keyword | `/postings?tab=ranked&families=mobile` |

2. **New WEB-47 (8d.15)**:

   ```gherkin
   @validation @ac-8d.15
   Scenario: A keyword of only invisible characters is no keyword
     Given the Candidate is signed in to the dashboard with their Google account
     And ranked Job Postings exist in the "backend" and "mobile" families
     When the Candidate opens "/postings?tab=ranked&keyword=%E2%80%8B"
     Then the view shows the Ranked tab unfiltered
     And the count line does not say "matching"
     And the rank hint is not shown
     And "Clear filters" is not shown
     And the list request carries no keyword
     When the Candidate types a zero-width space (U+200B) into "Search job titles" and presses Enter
     Then the URL is still "/postings?tab=ranked"
     And the list is not requested again
   ```

3. **New WEB-48 (8d.22)**:

   ```gherkin
   @happy @ac-8d.22 @ac-8W.14
   Scenario Outline: Shift+Tab from Close closes the Role family panel on the first press
     Given the Candidate is signed in to the dashboard with their Google account
     And 3 Job Postings exist
     And the browser window is <width> px wide
     And the Candidate is on "/postings?tab=ranked"
     When the Candidate opens the "Role family" panel with the keyboard
     And presses Shift+Tab once, moving focus to "Close"
     And presses Shift+Tab once more
     Then the panel is closed
     And focus is on the "Role family" button

     Examples:
       | width |
       | 375   |
       | 1280  |
   ```

4. **WEB-39 (8W.13, 8d.24)**: append one step after the notice step: `And the notice is a status message (role "status"), not an alert`.

5. **Statement timeout (8d.12)**, optional web scenario if QA wants the page path asserted (the backend `@technical` scenarios own the 5 s, `57014` and envelope checks):

   ```gherkin
   @sad @ac-8d.12
   Scenario: A list request the server cancels shows the existing load error
     Given the Candidate is signed in to the dashboard with their Google account
     And every "GET /v1/job-postings" request returns 500 "internal_error" because the api cancelled the query
     When the Candidate opens "/postings?tab=ranked"
     Then after the automatic retries the alert "Couldn't load this page." is shown with the button "Try again"
     And the filter bar is still usable
   ```

No Gherkin for 8d.23 (no behaviour change) or 8d.25 (optional visual fix; checked in design review).

### API change (r3)

None from design. The web reads the shared "folds to empty" function from `packages/contracts` (8d.14). Web files touched: `features/filter-postings/model/postings-url.ts` (and the search commit path in `filter-bar.tsx`), `features/filter-postings/ui/filter-bar.tsx` (Shift+Tab on Close), `pages/postings/ui/postings-page.tsx` (`role="status"` on `WaitingNotice`), optionally `shared/ui/alert.tsx` (one class).

### Blockers

None.
