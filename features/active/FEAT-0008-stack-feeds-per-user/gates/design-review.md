# EPIC-0008 Design review: Stack posts Alert feeds, own permitted-use record

Role: Product Designer, review mode. Candidate: `job-assistant-worktrees/epic-0008` at `6f83aab` (the worktree was clean before and after the review; no product code or git state was changed). Approved inputs: `design-spec.md`, `copy-deck.md` and `overnight-decisions.md` in `epics/active/EPIC-0008-stack-feeds-per-user/`, plus `DESIGN.md`.

## TL;DR

**Verdict: PASS. No blockers.** Every in-scope state renders as the design spec and copy deck require, at 375px and 1280px, in light and dark mode. The section states S1 4/5/6, the dialog S2 (record, update, validation, network and 4xx errors, saving, toast, every focus rule), the Posts note and empty states S3, and the pause note all match. Visible text, accessible names and the dialog contain no Operator, shared-record or role wording. The Hiring view text is identical to the `origin/main` baseline. There are 0 `BLOCKER[frontend-engineer]`, 0 `BLOCKER[copywriter]` and 0 `BLOCKER[designer]` findings. Two advisory notes follow; neither blocks.

## Method

- Candidate: Vite dev server on **127.0.0.1:5288** (Node 24.22.1, per `.nvmrc`). Baseline: `origin/main` `d5dbf1b` exported with `git archive` to `$TMPDIR/kilo/e8-design-base`, Vite on **5289**. Port 5199 was not used. Both servers ran through `background_process` and are stopped (`lsof` shows nothing on 5288 or 5289).
- Playwright 1.64.1 (Chromium 156), `timezoneId: Africa/Lagos`, reduced motion. Every `/v1` request was answered by `page.route`, using MSW `getResponse` over **each tree's own** fakes (`shared/testing/*-api.ts`) loaded through Vite SSR. Every response body therefore passed through the contract `schema.parse`, and writes were CSRF-checked. 0 unhandled requests and 0 console errors across the run.
- Tools: `.runs/epic-0008/reports/design-tools/` (`harness.mjs`, `review.mjs`, `loading2.mjs`, `pixdiff.mjs`, `fontchk.mjs`). Raw measurements are in `harness.log`. Screenshots (148) are in `.runs/epic-0008/reports/design-shots/`.
- "No Operator wording" check: a regex (`operator|person who runs|shared|admin|owner|team|installation|on behalf of|job source|approv|validat|enabl`) run against `main` text, every `aria-label` and the open dialog's text, in each state. **0 hits in every state.**

## S1 Alert feeds section

| State | 375 | 1280 | Light | Dark | Verdict | Evidence |
|---|---|---|---|---|---|---|
| Not recorded, no feeds (S1.4) | ✓ | ✓ | ✓ | ✓ | **PASS** | `norec-nofeeds-*-feeds.png`. `QuietEmpty` with `ShieldQuestionMark` and h3 C-SP-VERIFY-MISSING-TITLE; the body is C-SP-VERIFY-MISSING-BODY verbatim. **Filled** "Record permitted use": full width at 375 (303px), at the row end at 1280. No "Your feeds" and no form. 1 filled button in `main`. |
| Not recorded, saved feeds, read-only (S1.5) | ✓ | ✓ | ✓ | ✓ | **PASS** | `norec-feeds-*`, `norec-1feed-*`. The plural body is right for n=3 and n=1 ("Your 1 saved feed is kept … reading it is permitted"). Then a hairline and "Your feeds 3 of 10", with rows and Remove only. No C-SP-FEEDS-CHANGE-HELP and no form. The 60-character label wraps, and an unlabelled feed shows "Alert feed …482913". Rows show no Failing. Tab order: Record, then the Removes. |
| Read-only: remove the last feed | ✓ | ✓ | ✓ | – | **PASS** | `ro-remove-dialog-*`, `ro-removed-*`. The built `ConfirmDialog` is unchanged. After removal the list goes, the body switches to C-SP-VERIFY-MISSING-BODY, and **focus is on "Record permitted use"**. |
| Recorded, with feeds (S1.6) | ✓ | ✓ | ✓ | ✓ | **PASS** | `rec-feeds-*`. `ShieldCheck` in success-text, then "Permitted use recorded 21 Oct 2026", then an outline `sm` "Update" right after the text, not at the far edge, as on Hiring. The accessible name is "Update permitted use for your Alert feeds". **The basis is not on the page.** Change help, rows and the form follow; Add feed is the one filled button. The 3-column row grid and the one-row form at 1280 are unchanged. |
| Recorded, no feeds | ✓ | ✓ | ✓ | ✓ | **PASS** | `rec-nofeeds-*`. "0 of 10", then C-SP-FEEDS-NONE, then the form. |
| Loading | ✓ | ✓ | ✓ | – | **PASS** | `loading-*-feeds.png`. With the GET held, the skeleton shows and neither the panel nor the Record button renders, so the panel does not flash before the recorded line. |
| Load error | ✓ | ✓ | ✓ | – | **PASS** | `loaderr-*-feeds.png`. Built `LoadErrorAlert` with "Try again", unchanged. |
| Pause note | ✓ | ✓ | ✓ | ✓ | **PASS** | `paused-{norec-nofeeds,norec-feeds,rec-feeds}-*`. `CirclePause` `SectionNote`, first in the section, above the panel or recorded line in all three states. The text is C-SP-PAUSED (EPIC-0008) verbatim; it never says "you resume". |

There is no horizontal overflow (0px) in any state at either width. Dark mode: the tokens hold, the panel fill reads, and the filled cobalt button and the success icon have contrast (`*-dark-feeds.png`).

## S2 Permitted-use dialog (`list="stack"`)

| Check | 375 | 1280 | Light | Dark | Verdict | Evidence |
|---|---|---|---|---|---|---|
| Record opens empty | ✓ | ✓ | ✓ | ✓ | **PASS** | `dlg-record-*`. Title (accessible name) "Permitted use for your Alert feeds"; `aria-describedby` is C-SP-VERIFY-DIALOG-HELP verbatim. Date defaults to today in WAT (2026-10-28); basis is empty. `OverlayHeader` with the close control in the header row. |
| Update opens pre-filled | ✓ | ✓ | ✓ | ✓ | **PASS** | `dlg-update-*`. Date is 2026-10-21 and the basis is the stored text, with counter "45 of 500". |
| Initial focus on the date field | ✓ | ✓ | ✓ | ✓ | **PASS** | `activeElement` = `INPUT[type=date]` on open (record, update, long basis). |
| Validation (future date and blank basis) | ✓ | ✓ | ✓ | ✓ | **PASS** | `dlg-errors-*`. Both errors show at once ("Enter today or an earlier date.", "Enter the basis for permitted use."), and focus goes to the first invalid field (date). |
| Saved: toast and first-record focus to Feed URL | ✓ | ✓ | ✓ | ✓ | **PASS** | `dlg-saved-*`, `after-record-*`. 1 PUT; toast "Permitted use saved."; the panel becomes the recorded line with today's date, then the form. **Focus is on the Feed URL input** in all 4 runs, and also when recording from the saved-feeds state (`after-record-hasfeeds-*`, where the Posts note disappears after the refetch). |
| Update saved: focus back to Update | ✓ | ✓ | ✓ | ✓ | **PASS** | `dlg-update-saved-*`. Same toast; the line shows "26 Oct 2026"; focus is on the Update button. |
| Escape returns focus to the opener | ✓ | ✓ | ✓ | ✓ | **PASS** | Focus is back on "Record permitted use". |
| Network error | ✓ | ✓ | ✓ | ✓ | **PASS** | `dlg-neterr-*`. A destructive `Alert` above the footer, C-SP-VERIFY-ERR-NET verbatim. The input is kept, focus moves to the alert, and the dialog stays open. |
| 4xx with a message | ✓ | ✓ | ✓ | – | **PASS** | `dlg-4xx-*`. The server message is shown verbatim (C-SP-ERR-API). |
| Saving | ✓ | ✓ | ✓ | – | **PASS** | `dlg-saving-*`. The submit reads "Saving…"; Cancel stays. |
| N-7: 500-character basis at 375×667 | ✓ | – | ✓ | – | **PASS** | `dlg-longbasis-375.png`. The dialog is 16px from each viewport edge (height 635). The header and the actions are pinned; the basis caps and scrolls; the counter reads "500 of 500". |
| One filled button | ✓ | ✓ | ✓ | ✓ | **PASS** | Only "Save permitted use" is filled; Cancel is outline. The order is stacked at 375 and inline at 1280, as built. |

## S3 Posts

| State | 375 | 1280 | Light | Dark | Verdict | Evidence |
|---|---|---|---|---|---|---|
| Not recorded, posts exist: note | ✓ | ✓ | ✓ | ✓ | **PASS** | `norec-feeds-*-posts.png`. A `SectionNote` with `ShieldQuestionMark` above the first row: C-SP-POSTS-UNVERIFIED-NOTE verbatim, then the "Go to Alert feeds" link, inline at 1280 and on its own line at 375. The note shows on **page 2 too** (`note-page2-*`, 60 posts). The link scrolls and **focuses the `#alert-feeds` h2**. |
| Not recorded, 0 posts: empty state | ✓ | ✓ | ✓ | ✓ | **PASS** | `norec-nofeeds-*-posts.png`. "Posts start after you record permitted use" / "Eve reads no Alert feed until then. Search links still work." / link (focuses the h2). It no longer says "then add a feed". It is also correct when the saved feeds have no posts (`norec-1feed`). |
| Recorded, no feeds | ✓ | ✓ | ✓ | ✓ | **PASS** | "No Alert feeds yet" (reused, unchanged). |
| Recorded, feeds, 0 posts | ✓ | ✓ | ✓ | ✓ | **PASS** | "No posts yet" (reused, unchanged). |
| Recorded, posts | ✓ | ✓ | ✓ | ✓ | **PASS** | No note; rows are unchanged. |

## Hiring view unchanged

**PASS.** The same Hiring state was rendered on both trees: no record, and recorded with 1 feed, at 375 and 1280, light and dark. The `main` innerText is **byte-identical** between candidate and baseline in all 4 light comparisons. The Hiring dialog has the same name, description, values, size (343×533.5 at 375; 512×432.5 at 1280) and initial focus. The Hiring Record button is still **outline** (C-HP rule), which is correct.

The pixel diffs (`pixdiff.mjs`) are not regressions. They are a harness artefact: the baseline's `node_modules` is a symlink outside its Vite root, so Vite refused the `@fontsource` files ("outside of Vite serving allow list"). The baseline therefore rendered in fallback fonts, as `fontchk.mjs` confirms: candidate fonts loaded Geist and Bricolage, baseline loaded none. As a result, widths differ by about 1px and the full-page height differs by 1px. Text, structure and component order are identical.

## Findings

No blockers.

Advisory notes, not blocking, no owner action required:

- **A-1 (method).** The baseline screenshots use fallback fonts (explained above), so baseline-versus-candidate comparisons are textual and structural, not pixel-exact. A future review that needs pixel parity should copy `node_modules` or set `server.fs.allow` in the export instead of symlinking.
- **A-2 (observation).** On a fine pointer at 375px, the recorded-line Update is 28px tall (`size="sm"`), the same as Hiring and as the spec says (outline `sm`; it grows to 40px on coarse pointers per DESIGN.md). This review does not emulate a coarse pointer.

## Blockers

None.
