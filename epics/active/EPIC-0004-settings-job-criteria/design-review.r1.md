# EPIC-0004 Design review r1: Job criteria (repair wave 1)

Re-review after `frontend-spec.r1.md` (section "r1 changes"), against `design-spec.r1.md` (J2 step 4, J5 step 5) and `copy-deck.md` Revised r2. This file lists changes only. Everything not listed here stands as written in `design-review.md`.

Build:
- `apps/web` Vite dev server on port 5791, with `API_PROXY_TARGET` pointed at the throwaway contract-shaped stub on port 4790. The stub gained `503` and dropped-connection save modes for this pass.
- Every scenario ran in a fresh browser context (`browser.newContext()`) at 1280×900 and 375×812.
- A connection reset interrupted the run after checks (a) to (c). I restarted the stub and the dev server and ran (d) and (e) in new contexts.
- Both of my processes are stopped, and ports 4790 and 5791 are free. The two persistent `pnpm --filter ./apps/web dev` processes in the session list weren't started by this review, so I left them alone.

Screenshots are in `/var/folders/85/_62w7s6936v3_66s0tjcs_kr0000gn/T/kilo/epic-0004-run/reports/`, with the prefix `r1-`.

### Resolved

**BLOCKER 1 (frontend-engineer): hash link doesn't focus the heading. RESOLVED.**

- **(a) From the Ranked empty state:** clicking "Change job criteria" lands on `/settings#job-criteria` with `document.activeElement` = `H2` "Job criteria" (`tabindex="-1"`). The section top sits at 152px, below the sticky header, with no extra jump.
  - Measured at 1280 and 375.
  - The next Tab goes to the Minimum core Match input.
  - Evidence: `r1-a-empty-link-focus-1280.png`, `r1-a-empty-link-focus-375.png`.
- **The same holds for these routes:**
  - The detail page's "Change job criteria" link → `H2` "Job criteria".
  - Direct load of `/settings#contact` → `H2` "Contact details".
  - Direct load of `/settings#job-criteria` → `H2` "Job criteria".
  - An in-document anchor from `#contact` to `#job-criteria` → `H2` "Job criteria".
- **No regression without a hash:** plain `/settings` keeps focus on `body` at scroll 0.
- **Not a defect:** one probe showed `body` after a raw `page.goto` that only changed the hash on an already-loaded Settings page. A browser treats that as a same-document fragment navigation, and React Router's `hash` didn't update in that probe. Real in-app paths (link click, anchor click, full load) all focus the heading. I'm not raising it.

**BLOCKER 2 (designer → spec r1 → frontend-engineer): a 500 shows "Something went wrong.". RESOLVED.**

- **(b) 500 `internal_error`:** after the Candidate edited Match to 82, added "Svelte" and left "Go" pending in Technologies, the alert above Save reads exactly "Couldn't save your job criteria. Nothing changed. Try again.".
  - "Something went wrong." isn't shown.
  - The input is kept: Match 82, Svelte as a chip, and "Go" added to Technologies under the pending-text rule.
  - The alert takes focus. No toast appears.
  - Measured at 1280 and 375. Evidence: `r1-b-500-1280.png`, `r1-b-500-375.png`.
- **503 and dropped connection:** both show the same `C-JC-SAVE-ERR-NET` line. Evidence: `r1-b-network-1280.png`, `r1-b-network-375.png`.
- **(c) 4xx with a message (403 `csrf_invalid`):** the alert shows "The request is missing a valid CSRF token." verbatim, with no prefix. The input is kept and the alert takes focus. Evidence: `r1-c-403-1280.png`, `r1-c-403-375.png`.
- **Recovery:** the next Save, answered 200, clears the alert, shows the "Saved." toast, keeps focus on Save, and the stub stored `{82, [React, Next.js, …, Svelte], [TypeScript, Go], version 4}`. Evidence: `r1-ok-after-errors-1280.png`, `r1-ok-after-errors-375.png`.

**NIT "Show all" indent (frontend-engineer). RESOLVED.**

- **(d)** The button is now a link-style button. Its label's left edge is at 281px against the row names at 280px (1280), and 17px against 16px (375), so it is aligned within a pixel.
- The hit area is 32px tall. It still has `aria-expanded` and `aria-controls`, and "Show less" (`aria-expanded="true"`) reveals all 16 rows.
- The style matches "Show full posting".
- Evidence: `r1-d-show-all-1280.png`, `r1-d-show-all-375.png`.

### Regressions (e)

No regressions at either width.

**Postings, Ranked:**
- The "Technologies not checked" badge appears on the ranked row only (1 occurrence).
- No horizontal overflow (`scrollWidth` 1280 / 375).
- Evidence: `r1-e-ranked-1280.png`, `r1-e-ranked-375.png`.

**Postings, Skipped and excluded:** the skip lines are byte-identical to r0.
- "Skipped: core Match 60% is below your 70%."
- "Skipped: doesn't mention your frameworks or technologies."
- "Skipped: core Match 2% is below your 85%."
- Evidence: `r1-e-skipped-*.png`.

**Postings, Ranked empty state:** the copy and the "Change job criteria" link are unchanged. Evidence: `r1-e-empty-*.png`.

**Posting detail:** the not-checked badge with its note and "None found in the posting." are unchanged.

**Settings, Job criteria:**
- Saving 101 together with an entry containing `$` shows both errors, and focus goes to Match. Evidence: `r1-e-validation-*.png`.
- Adding "ReactJS" when "React" is already in the other list shows "Already in your list.".
- A server `duplicate_entry` shows the named-entry error, and focus goes to that chip's ×.
- Saving shows "Saving…" with `aria-busy`, and the inputs are read-only.
- Adding a 21st entry shows "This list is full at 20 entries. Remove one to add another." with "20 of 20". Evidence: `r1-e-20-full-*.png`.
- After a save, the "Saved." toast appears. Evidence: `r1-e-saved-toast-*.png`.

### Carried forward, unchanged, not blocking

- NIT (frontend-engineer): at 375 the toast covers Save. This is app-wide toast placement, deferred as out of scope.
- NIT (designer): the not-checked badge shares the `CircleDashed` icon with "Unverified". The spec is unchanged, so it stays a designer-owned nit for a later spec revision.

### Verdict

**Design review passes for repair wave 1. No blockers remain.** Both r0 blockers and the "Show all" nit are fixed in the rendered build at 375 and 1280, and no reviewed screen regressed. This is a design verification only. It isn't a release approval, and independent QA, Security and code review still apply.

### TL;DR

- Hash links now focus the section heading: `activeElement` = H2 "Job criteria" from the empty-state link, from the detail link, and on direct load. `#contact` works too.
- A 500, a 503 or a network failure shows `C-JC-SAVE-ERR-NET` and keeps the input. A 403 message is shown verbatim.
- "Show all" is aligned within 1px.
- No regressions. Two non-blocking nits are carried forward.
- Remaining blockers: none.
