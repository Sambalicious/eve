# EPIC-0011 Frontend progress log

Worktree epic-0011-fe, branch epic-0011/fe (from 816bc500). Dev server for the preview: port 5201. The backend is built in parallel, so the web builds against MSW fakes derived from the contract (`apps/web/src/shared/testing`, `me-api.ts` and the board fields in `documents-api.ts`). Integration against the real backend is still to do.

## Units

| Unit | State | Commit subject |
|---|---|---|
| Compile fix (offer Outcome type, advanced_locked MSW message) | done | EPIC-0011 FE: fix web compile |
| R3 shell: `viewer` entity, `/v1/me` read before the shell draws, `nav-groups`, Needs-you strip, Advanced switch, hidden-route note, `/pause-and-cost` | done | EPIC-0011 FE R3 |
| R4 status words: `postingWord`, `boardColumn`, Jobs tabs (Good matches, Not a match, All) | done | EPIC-0011 FE R4 |
| R1 Home paste front door, in-place result, Prepare; R2 `/welcome`, Improve your results | done | EPIC-0011 FE R1+R2 |
| R5 `/find-jobs`, Set up alerts (Operator-only job boards), `/stack-posts` and `/sources` redirects | done | EPIC-0011 FE R5 |
| R6 board, Move to menu, I applied confirm, Undo, List view, detail documents links | done | EPIC-0011 FE R6 |
| R8 descriptions and empty states on the default-path screens | done | with the above |
| MSW fakes, preview scenarios, component tests | done | EPIC-0011 FE: MSW fakes ... |
| Existing tests migrated to the new nav, words, Jobs tabs, Find jobs page, Home and board (about 55 edits across 40 files; obsolete tab-frame tests replaced, none skipped) | done | EPIC-0011 FE: migrate existing tests ... |
| Integration against the real backend | not started (backend not provided yet) | |

## Preview

`EVE_PREVIEW=1 pnpm --filter @eve/web exec vite --port 5201 --strictPort --host 127.0.0.1`, then open
`/dashboard?scenario=simple` (invited non-Operator, Advanced off, a board in every column), `?scenario=advanced`
(Operator, Advanced on, Sending and Needs you columns), `?scenario=newcomer` (no resume, Home goes to `/welcome`).
The scenario is kept in sessionStorage for reloads.

## Decisions and deviations (for the orchestrator)

- Hidden routes follow architecture D9: the page loads with the note and "Turn on Advanced" above it, so a Needs-you or email link shows real content. The design spec's "body replaced by a note" is not built.
- Needs-you strip shows with Advanced off only. With Advanced on the group items carry the counts.
- Home goes to `/welcome` only when Advanced is off and nothing is uploaded (no profile in use, no draft, no drafting). An Advanced-on user, or someone with a draft, stays on Home and sees the single link to Upload (AC-1.7). The Gherkin for AC-1.7 "no Career Profile in use" and the architecture's redirect pull in opposite directions; this is the reading that satisfies both for first sign-in.
- Posting words: `not_checked` without a hidden reason reads "Couldn't check" (architecture precedence). A posting skipped for an unsupported Application System reads "Not a match" with the line "You'll apply on the employer's site"; the status is still `skipped` on the API.
- Board placement order follows the contract (safety override first, then newest Outcome, then submission state), not the architecture text, which lists them the other way round.
- The board always refetches before a move (one GET) instead of trusting data under 5 seconds old, so the "changed on another device" case is caught every time.
- "Check again" on a result is the existing bulk request (it rechecks every failed posting). There is no single-posting check endpoint.
- Global pause has no end date, so its banner reads "Eve has paused checks. Your pasted job is saved." without one; the cost pause names the resume date.
- Home's pause banner replaces the shell banner on `/dashboard` only. "Resume automation" in the shell banner shows with Advanced on only.
- Job criteria "Done" uses `version > 1` (criteria saved at least once). The contract has no explicit saved flag; if the default row starts at version 1 this is right, if it starts at 0 it should be `version > 0`.
- Find jobs keeps "Check this job" (paste a hiring post's application link) between the search links and Hiring posts, because the hiring search links' hint points at it.
- Hiring posts keep `?page`; posts from your field use `?spage`. `/stack-posts?page=3` redirects to `/find-jobs?spage=3#practitioner-posts`.

## Copy gaps (BLOCKER[copywriter], proposals shipped, edit in the copy files)

- `upload.*` full-name field: no slot. The field reuses the Contact details label and validation messages; helper text is a proposal.
- Profile page description (AC-8.1): no slot. Proposal in `entities/career-profile/model/copy.ts`.
- `applications.move.noReopen` (a Closed card no Outcome placed): no slot. Proposal in `board-ui-copy.ts`.
- Section headings when Not a match shows two lists ("Doesn't fit your criteria", "Outside your role families"): proposal in `job-posting/model/copy.ts`.
- Home pause banner without a date (global pause): proposal in `home-copy.ts`.

## Baseline before this work

22 tests failed by 5 s timeouts under full-suite load (automatic-expiry 15, application-records 5, apply-anyway-override-marks 1, pasted-description-records 1). They pass in isolation.

## Fast checks (final run, apps/web)

- `pnpm exec tsc -b`: pass.
- `pnpm exec eslint .`: pass, no warnings.
- `pnpm exec vitest run`: 3259 tests, 3258 pass. The one failure in the full run was a 5 s timeout on a keyboard board test that passes alone (timeout since raised to 15 s). The 22 load timeouts recorded before this work no longer occur; those suites (automatic-expiry, application-records, override-marks, pasted-description-records) were opened on `/applications`, which now shows the Board, so they open `?view=list`.
- `pnpm build` (tsc, vite build, prerender, public-output check): pass.
- `pnpm check:budget`: FAIL on "dashboard chunk drift" (3.7 KB over the 0.5 KB allowance; baseline 3790 B, now 7532 B). The guard is the EPIC-0003 OPEN-FE-1 ruling and the Home rewrite moves that chunk by design. Needs a ruling to rebaseline; I did not edit the script. The first-load budget of `/` passes (366 KB of 400 KB).

## Existing tests changed because the approved behaviour changed

Not skipped, weakened or deleted to get a pass; each states the new behaviour. Obsolete frame tests (the Stack posts and Hiring view tabs, the sidebar Work and Setup groups, `view=` values) were rewritten as the equivalent Find jobs checks or replaced, and the list is in the git log of this branch.

## Not touched

- `apps/e2e` (Playwright): its specs open `/stack-posts`, `/sources` and the old nav and titles; the redirects keep most paths working, but the selectors for the old frame (view tabs, "Stack posts" nav entry, Job Sources headings) belong to QA [5e] to update.
- Integration with the real backend: not done, the backend was not provided to this worker.
