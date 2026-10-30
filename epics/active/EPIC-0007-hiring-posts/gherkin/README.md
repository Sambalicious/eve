# EPIC-0007 Hiring posts: Gherkin index (r8)

## r8 changes (2026-10-29)

Inputs: EPIC-0008 `overnight-decisions.md` "Owner decisions 2026-10-29 17:29Z" OWN-4 (Hiring posts are pruned the same way as Stack posts when a Hiring read is skipped), EPIC-0008 `api-contract.md` (Hiring loop) and `../api-contract.r1.md` (Retention). Only `hiring-posts.feature` changes; added scenarios carry `@r8`. Scenarios: **335 before, 339 after** (+4). Outlines unchanged (52).

1. **Retention on a skipped Hiring read** (Retention section of `hiring-posts.feature`): a Candidate without her own permitted-use record has Hiring posts older than 90 days and beyond the newest 2,000 deleted with no request, and the `skipped_unverified` run records the count; posts within the limits are kept; only that Candidate's Hiring posts are touched (never her Stack posts, never a revoked Candidate's, who gets no run row); during the global pause every active Candidate's Hiring posts still age out (`skipped_global_pause` with the count).
2. **Unchanged in meaning:** HP "Retention counts each Candidate's Hiring posts separately" still holds; its test now gives Bola recent posts, because her own skipped run prunes aged ones since r8.
3. **Line numbers moved** in `hiring-posts.feature` after the Retention section. Regenerate any `FILE:line` map for it.
4. **Same revision in EPIC-0008:** `stack-feed-scheduled-reads.feature` r3.
5. **Blockers:** none open.

| File | r7 | r8 | Outlines r8 |
|---|---|---|---|
| `hiring-posts.feature` | 50 | 54 | 6 |
| other six files | 285 | 285 | 46 |
| **Total** | **335** | **339** | **52** |

Tests: `apps/api/test/hiring-posts-reader.int-spec.ts` "retention runs when her Hiring read is skipped". The r7 to r1 notes below are kept for reference; where they conflict with r8, r8 wins.


## r7 changes (2026-10-28)

Inputs: EPIC-0008 `overnight-decisions.md` OWN-1 and `api-contract.md` r2 (the Hiring Alert feeds response gains `globalPaused`, the global pause flag only), EPIC-0008 code review CR-F1 and CR-F2 (`.runs/epic-0008-followup/reports/code-review.md`), `../follow-ups.md`. Only `hiring-alert-feeds.feature` changes; changed or added scenarios carry `@r7`. Scenarios: **333 before, 335 after** (+2). Outlines: 50 before, 52 after.

1. **Response fields.** "The Hiring Alert feeds response has no role field, and the Operator and an invited Candidate see the same panel" now expects exactly `verification`, `feeds`, `limit` and `globalPaused`, and no `globalPausedAt`, cost pause or spend figure.
2. **New Outline** "The Hiring Alert feeds list carries the global pause flag for every Candidate": an invited Candidate without the `spend` feature gets `true` while the global pause is on, `false` while it is off, and `false` when only the cost ceiling has paused paid work.
3. **New Outline** "The Hiring Alert feeds pause note follows the header pause control without a reload" (CR-F1): after the Operator pauses or resumes from the header, C-HP-PAUSED appears or disappears with no reload, focus change or navigation.
4. **Line numbers moved** in `hiring-alert-feeds.feature`. Regenerate any `FILE:line` map for it.
5. **Blockers:** none open.

| File | r6 | r7 | Outlines r7 |
|---|---|---|---|
| `hiring-alert-feeds.feature` | 97 | 99 | 18 |
| other six files | 236 | 236 | 34 |
| **Total** | **333** | **335** | **52** |

The r6 to r1 notes and the r0 index below are kept for reference; where they conflict with r7, r7 wins.

## r6 changes (2026-10-25)

Inputs: `../design-spec.r2.md` (Hiring posts row reuses the Stack posts row: "Posted 24 Oct 2026", C-SP-POSTED), `../copy-deck.r3.md` (C-DATA-1 r3), EPIC-0001 `copy-deck-12-month-expiry.md` (C-RET-1). Only `hiring-posts.feature` changes; changed or added scenarios carry `@r6`. Scenarios: **331 before, 333 after** (+2). Outlines: 49 before, 50 after.

1. **Row date follows the design.** HP "A row shows title link, WAT date, …" is renamed "A row shows title link, posted date, …". The step "the row shows the date 24 Oct 2026, 09:30 WAT in the app's date format" becomes `the row shows "Posted 24 Oct 2026" (C-SP-POSTED) with no time of day`. The fixture date (2026-10-24T08:30:00Z) is unchanged.
2. **New WAT day boundary Outline** "The posted date is the WAT calendar day of the post's date": 2026-10-24T22:59:00Z → "Posted 24 Oct 2026"; 2026-10-24T23:00:00Z → "Posted 25 Oct 2026"; 2026-10-23T23:30:00Z → "Posted 24 Oct 2026". No Hiring posts boundary check existed before.
3. **New privacy scenario** "The privacy page states the posts retention under the 12-month rule" (Retention section of `hiring-posts.feature`): the Retention section shows C-RET-1, then the r3 C-DATA-1 "Eve deletes Stack posts and Hiring posts 90 days after it first finds them, and keeps no more than your newest 2,000 of each.", and contains neither "Outcomes stay until you delete them" nor "Nothing is deleted automatically.". No earlier scenario covered the privacy page, so nothing else changes.
4. **Line numbers moved** in `hiring-posts.feature` (r6 header plus the edits). Regenerate any `FILE:line` map for it.
5. **Blockers closed:** none were filed; this aligns the Gherkin to design-spec r2 and copy-deck r3. None open.

| File | r5 | r6 | Outlines r6 |
|---|---|---|---|
| `hiring-posts.feature` | 48 | 50 | 6 |
| other six files | 283 | 283 | 44 |
| **Total** | **331** | **333** | **50** |

The r5 to r1 notes and the r0 index below are kept for reference; where they conflict with r6, r6 wins.


## r5 changes (2026-10-25)

Inputs: the Phase 3 QA author report `.runs/epic-0007-p3/reports/qa-tests.md` (QA-P3-T-01, QA-P3-T-02), `../api-contract.r1.md` (migration: `hiring_alert_feed.url` check `^https://www\.google\.com/alerts/feeds/[0-9]+/[0-9]+$`), `../architecture.r2.md` (feed URL pattern). Files revised in place; changed or added scenarios carry `@r5`. Scenarios: **332 before, 331 after** (−1). Outlines: 50 before, 49 after.

1. **QA-P3-T-01, the current build is Phases 1, 2 and 3 shipped.** "Phases 2 and 1 shipped, Phase 3 not" can no longer be reached, so its specs are removed, not kept as historical (same treatment as r3 point 3 for Phase 2 alone).
   - `hiring-view.feature`: the Outline "A phase that has not shipped shows nothing, not a placeholder" (was HV:106, rows "Phases 2 and 1" and "Phases 2, 1 and 3") is removed. Its Phase 3 row and its no-placeholder check move into HV:104 "With all three phases shipped the Hiring view shows exactly four sections in order" (sections shown are exactly the four, in order; no "coming soon" or placeholder text).
   - `hiring-view.feature`: the help-text rule Outline HV:291 drops the two "Phases 2 and 1" rows. It now runs on Phases 1, 2 and 3 with rows Frontend (hint, C-HP-CHECK-HELP), Frontend and Backend (hint, C-HP-CHECK-HELP), Other only (no hint, C-HP-CHECK-HELP-SOLO).
   - `hiring-search-links.feature`: the scenario "Before Phase 3 ships the instruction does not point to a Hiring Alert feeds section" (was HSL:96) is removed. HSL:82 (was "The section links to Google Alerts with the instruction to create an RSS alert", Given "Phase 3 has not shipped") is now "The section links to Google Alerts next to the query string": it asserts only the C-SP-ALERTQ-OPEN link. The instruction text is asserted by HSL:89 (C-HP-ALERTQ-HOWTO-FEEDS and its in-page link), unchanged. C-HP-ALERTQ-HOWTO is not shown in this build.
   - Kept: the Phase 3 section-present assertions (HV:104; HSL:89), which QA covers as OUT3-01 and OUT3-02. Givens that say "Phases 2 and 1 have shipped" or "Phases 1 and 2 have shipped" without "only" (CTJ Background, HV:255/:262/:282, HSL:575, OUT:104/:181) still hold in this build and are unchanged.
   - **QA retires** `tests/hiring-view.phase1.spec.ts` HV1-01 (old HV:105 row "Phases 2 and 1") and `tests/hiring-search-links.phase1.spec.ts` HSL-06 (old HSL:96). Any Phase 1 test that drives the old HV:294 "Phases 2 and 1" help-text rows or the old HSL:79 C-HP-ALERTQ-HOWTO text under "Phase 3 has not shipped" is retired or re-pointed to HV:291 and HSL:82/:89 the same way.
2. **QA-P3-T-02, a stored non-feed URL is impossible.** The table check refuses any `hiring_alert_feed.url` outside the Google Alerts feed path, so no scenario starts from one. Intent kept: Eve never requests a Google search page.
   - `hiring-alert-feeds.feature` HAF:942 (was HAF:936 "The outbound allowlist refuses any stored Hiring Alert feed URL outside the Google Alerts feed path"): a direct database insert of `https://www.google.com/search?q=hiring` is refused by the `hiring_alert_feed` URL check, the Candidate has no such feed, and the 08:00 WAT run makes no request to it or to any Google search page.
   - `hiring-alert-feeds.feature` HAF:811 URL format Outline gains the row `https://www.google.com/search?q=hiring` (registration refuses it with the EPIC-0005 URL format error, before any request).
   - `outbound-and-separation.feature`: row 2 of the Outline OUT:62 (was OUT:57, "a stored Hiring Alert feed URL") is removed. New scenario OUT:75 "A Google search URL never becomes a Hiring Alert feed, so Eve never requests it": registration refused, database insert refused, the run makes no request to it or any Google search page.
3. **Line numbers moved** in `hiring-view.feature`, `hiring-search-links.feature`, `hiring-alert-feeds.feature` and `outbound-and-separation.feature` (r5 header lines plus the edits). Regenerate any `FILE:line` map for these files from the r5 files.
4. **Blockers closed:** QA-P3-T-01 and QA-P3-T-02. None open from this revision.

| File | r4 | r5 | Outlines r5 |
|---|---|---|---|
| `hiring-view.feature` | 33 | 32 | 7 |
| `hiring-search-links.feature` | 66 | 65 | 8 |
| `check-this-job.feature` | 36 | 36 | 6 |
| `hiring-alert-feeds.feature` | 97 | 97 | 16 |
| `hiring-posts.feature` | 48 | 48 | 5 |
| `daily-summary-hiring.feature` | 34 | 34 | 4 |
| `outbound-and-separation.feature` | 18 | 19 | 3 |
| **Total** | **332** | **331** | **49** |

The r4, r3, r2 and r1 notes and the r0 index below are kept for reference; where they conflict with r5, r5 wins.

## r4 changes (2026-10-25)

Inputs: `../prd.r2.md` (AC 6.3, 6.5, 6.6, 7.5, 9.1, 9.2), `../architecture.r2.md`, `../api-contract.r1.md` (Phase 3: `GET` and `PUT hiring-feeds/verification`, `POST hiring-feeds` check order, advisory lock, scheduled read, daily summary, migration), `../design-spec.r2.md` (H6, H6b), `../copy-deck.r2.md` (Conflicts, BLOCKER[gherkin] r2), `../owner-decisions.md` D12 to D16. Phase 3 only: Phase 1 and Phase 2 scenarios are unchanged in behaviour. Files revised in place; changed or added scenarios carry `@r4`. Scenarios: **286 before, 332 after** (+46). Outlines: 37 before, 50 after.

1. **One record per Candidate (D14).** Every Phase 3 Given that said "the Alert feed verification is recorded" now says `"ada@example.com" has her own permitted-use record` (or names both Candidates). Where a scenario also registers or reads a Stack posts Alert feed, it adds "the shared EPIC-0005 Alert feed verification is recorded". `hiring-posts.feature` moves this into its Background. Terms are defined in the `hiring-alert-feeds.feature` header.
2. **Copy-deck r2 Conflicts applied (`hiring-alert-feeds.feature`, `hiring-posts.feature`).**
   - HAF:254 and HAF:264 → one Outline for any Candidate with no own record, over Operator/invitee and shared record recorded/not (HAF:314): C-HP-VERIFY-MISSING-TITLE "You haven't recorded permitted use", -BODY, button -ACTION "Record permitted use", form unavailable.
   - HAF:275 (`canRecordVerification` Outline) and HAF:299 (`canRecordVerification` permission) → removed. Replaced by HAF:352: the response holds only `verification`, `feeds`, `limit`, and both Candidates see the same panel. HAF:333 asserts no text names the Operator, "the person who runs your Eve" or a shared record.
   - HAF:289 → HAF:341: "Permitted use recorded 21 Oct 2026" (C-HP-VERIFY-DONE), "Update" with accessible name "Update permitted use for Hiring Alert feeds", basis not printed on the page, form available.
   - HAF:324, HAF:332, HAF:340 (one shared record enables both lists; non-Operator cannot record; no second record type) → removed. Replaced by per-Candidate records: HAF:648, :656, :665 (isolation and RLS), :673, :681, :692 (shared record neither enables nor blocks Hiring feeds, and recording the Hiring check leaves it unchanged), :701 and :710 (EPIC-0005 write stays Operator-only, D15), :717 (no copy or backfill, D16).
   - HAF:307 and HAF:316 (no record → refused / not read) → HAF:630 (409 with the exact contract message) and HAF:746 (scheduled read, `skipped_unverified`).
   - HP:353 → HP:357, an Outline: "Hiring posts start after you record permitted use", "Until then, you can't add Hiring Alert feeds. Hiring search links still work.", link "Go to Hiring Alert feeds". Added HP:373 (link focuses the Hiring Alert feeds heading), HP:381 (empty state moves to no-feeds after the first save), HP:388 (another Candidate's record has no effect).
3. **Record and update (AC 6.6, H6b), `hiring-alert-feeds.feature` HAF:362 to HAF:619.** Dialog empty and pre-filled, title, help, submit, toast, focus, Cancel; UI field errors (C-SP-VERIFY-* reused) and API problem codes, every error at once, malformed body, future date at the WAT day boundary, code-point length after trimming; network and 4xx failures keep input (C-HP-VERIFY-ERR-NET, C-SP-ERR-API); session and CSRF refusals; no role check; idempotent save; last save wins; no delete; both pauses; no outbound, no AI, no spend; basis never logged and only returned to its author. The Hiring view CSRF and toast Outlines gain a permitted-use save row (HV:142, HV:166); the outbound audit gains a row (OUT:25).
4. **Registration check order (api-contract.r1 steps 1 to 9).** HAF:198 Outline: 409 first for the caller (even with the shared record recorded, 10 feeds and a duplicate), then limit, duplicate, `in_other_list`. HAF:216: a field error comes before 409. HAF:224: session and CSRF come before 409. HAF:236: the Stack posts form keeps the shared-record 409 (a Candidate's own Hiring record does not lift it). HAF:638: a stale-page 409 shows the contract message and the not-recorded panel after refetch.
5. **Concurrency (advisory lock).** HAF:175 (one URL in both lists, kept) and new HAF:186 (50 repeats, no deadlock, 503 with Retry-After 5 on a lock wait over 3 s); HAF:725 (registration racing the first save never stores a feed without a record); HAF:733 (different Candidates never change each other's results); HAF:572 (two saves race, last wins).
6. **Per-Candidate scheduled reads.** HAF:746 (nobody has a record: nothing read, even with the shared record), :756 (only Candidates with their own record), :765 (read from the first run after recording), :774 (one Candidate's failure does not stop another), :783 (Stack posts and Hiring reads isolated from each other), :797 (inactive Candidate not read).
7. **Daily summary (AC 9.1, 9.2), `daily-summary-hiring.feature`.** Gate is the summary Candidate's own record: DSH:222 (no own record → part left out whatever the shared record says; Stack posts parts follow the shared record as in EPIC-0005), :239 (own record, no shared record → Hiring part shown, Stack posts parts left out, Hiring count stands alone), :250 and :259 (cross-Candidate), :267 (Stack posts parts byte-identical for a given shared-record state), :319 (plain-text count absent without own record).
8. **README point 5 and the r0 slot table:** C-HP-FEEDS-NOVERIFY now maps to C-HP-VERIFY-MISSING-TITLE, -BODY and -ACTION ("the Candidate hasn't recorded their own permitted use"). C-HP-VERIFY-MISSING-BODY-OPERATOR and `canRecordVerification` no longer exist. Rows below that say otherwise are superseded.
9. **Unchanged on purpose.** HSL:619 "Hiring links are shown without a recorded Alert feed verification" is a Phase 1 scenario and stays as written; with neither record present it still holds. Phase 1 and 2 rows of the shared Outlines (HV:142, HV:166, OUT:25) are unchanged.
10. **Line numbers moved** in every file except `check-this-job.feature` and `hiring-search-links.feature` (tag edits only). Regenerate the Phase 3 `FILE:line` responsibility map (`backend-spec.r2.md`, api-contract map) from the r4 files.
11. **Blockers closed:** copy-deck r2 BLOCKER[gherkin] (r2) and api-contract r1 BLOCKER[gherkin] (Phase 3 shared-record scenarios). None open from this revision.

| File | r3 | r4 | Outlines r4 |
|---|---|---|---|
| `hiring-view.feature` | 33 | 33 | 8 |
| `hiring-search-links.feature` | 66 | 66 | 8 |
| `check-this-job.feature` | 36 | 36 | 6 |
| `hiring-alert-feeds.feature` | 58 | 97 | 16 |
| `hiring-posts.feature` | 45 | 48 | 5 |
| `daily-summary-hiring.feature` | 30 | 34 | 4 |
| `outbound-and-separation.feature` | 18 | 18 | 3 |
| **Total** | **286** | **332** | **50** |

The r3, r2 and r1 notes and the r0 index below are kept for reference; where they conflict with r4, r4 wins.

## r3 changes (2026-10-25)

Inputs: `../owner-decisions.md` D10 and D11, the QA gate report `.runs/epic-0007-p1/reports/qa-gate.md` (QA-P1-R-01 to R-03), EPIC-0006 `prd.r3.md` AC-3.4, AC-5.5, AC-5.7 and EPIC-0006 `copy-deck.r1.md` B7 (both read from `origin/main`), EPIC-0002 `prd.r3.md` D13. Files revised in place; changed or added scenarios carry `@r3`. Scenarios: **281 before, 286 after** (+5). Outlines: 34 before, 37 after.

1. **D10 / QA-P1-R-01, pasted links follow EPIC-0006 hiding (`check-this-job.feature`, `hiring-view.feature`, `outbound-and-separation.feature`).**
   - The Background now sets the current build (Phases 2 and 1), Frontend as target family, the default seniority setting and today 2026-10-24 WAT. The header defines a "visible posting": a valid posted date within 60 days, title in a target family, not below the seniority setting.
   - Every scenario that expects "Job Posting saved." (C-HP-CHECK-CREATED), a success toast, an evaluation or spend now states a visible posting in Given: CTJ:64, :79, :122, :133, :260, :292, :315, :360; HV:163 (paste row); OUT:85 (Phase 2 spend), OUT:162 (existing paste form).
   - New hidden result. New link: "Saved, but hidden: {reason}." (`addJobLink.hidden.created`) plus "View it" (`addJobLink.hidden.view`), no C-HP-CHECK-CREATED, no success toast (CTJ:92, an Outline over the four reasons and the first-reason rule). Known link: "You already have this Job Posting. It's hidden: {reason}." (`addJobLink.hidden.existing`) plus "View it" (CTJ:112, and CTJ:217 for a re-sent linkedin.com URL). Row form: CTJ:369.
   - Hosts Eve does not fetch (careers.example.org, linkedin.com, the 2,048-character link) are always undated, so CTJ:158, :182 and :208 replace "the existing unsupported copy with the Manual Application route" with the B7 line "no posted date". The skip reason `unsupported_application_system` is unchanged.
   - OUT:162 is now an Outline: a visible Greenhouse paste and an undated unsupported-host paste through the existing form, both equal to the result recorded on `origin/main` with EPIC-0006 merged.
2. **D11 / QA-P1-R-02, CTJ:183 split.** The old scenario asserted equal status, Eligibility and Match for two Candidates, which cannot hold before EPIC-0002 slice D.
   - CTJ:260: same-form equivalence, one Candidate, both forms (AC 5.6).
   - CTJ:269: Operator's row evaluated; invitee's row `waiting_to_be_checked`, no Eligibility, no Match, no model call; each Candidate has their own row; nothing of one Candidate's status, results or result line reaches the other.
   - CTJ:284: the Operator's later evaluation does not change the invitee's waiting row and does not reveal it.
3. **QA-P1-R-03, help text for the current build.** Rule: C-HP-CHECK-HELP while C-HP-HINT is rendered, C-HP-CHECK-HELP-SOLO otherwise.
   - CTJ:50 (was CTJ:29) is now an Outline: Frontend → hint rendered, C-HP-CHECK-HELP; Other only → no hint, SOLO. Each row asserts the other text is absent.
   - HSL:581 asserts no hint and SOLO under "Phases 2 and 1".
   - **Phase 2 alone is unreachable in this build, so its specs are removed, not kept as historical:** HV:97 row "Phase 2"; the scenario "With Phase 2 shipped alone the Hiring view shows the solo help text and no links section" (was HV:288); the two "Phase 2" rows of the help-rule Outline HV:294 (was HV:297). QA retires E2E HV-09, HV-10 and the Phase-2-alone part of CTJ-01 (QA-P1-T-04).
4. **Line numbers moved** in all four changed files. Regenerate any `FILE:line` coverage map (backend-spec, test plan, QA tests) from the r3 files. CTJ:29 → CTJ:50, CTJ:183 → CTJ:260/:269/:284, HV:297 → HV:294, OUT:156 → OUT:162.

| File | r2 | r3 | Outlines r3 |
|---|---|---|---|
| `hiring-view.feature` | 34 | 33 | 8 |
| `hiring-search-links.feature` | 66 | 66 | 8 |
| `check-this-job.feature` | 30 | 36 | 6 |
| `hiring-alert-feeds.feature` | 58 | 58 | 6 |
| `hiring-posts.feature` | 45 | 45 | 4 |
| `daily-summary-hiring.feature` | 30 | 30 | 2 |
| `outbound-and-separation.feature` | 18 | 18 | 3 |
| **Total** | **281** | **286** | **37** |

The r2 and r1 notes and the r0 index below are kept for reference; where they conflict with r3, r3 wins.


## r2 changes (2026-10-24)

Inputs: the two BLOCKER[gherkin] items in `../api-contract.md` / `../backend-spec.md`, `../architecture.r1.md`, `../prd.r1.md` (owner decision D3), and `apps/web/src/features/paste-job-link/` on `origin/main`. Files revised in place; changed scenarios carry `@r2`. Scenarios: **280 before, 281 after** (+1). Outlines: 35 before, 34 after.

1. **`hiring-alert-feeds.feature`, "A Candidate cannot remove another Candidate's Hiring Alert feed by its id".** Now asserts "the response is 204, the same as for an unknown id" and that ada@example.com still has feed F1 (EPIC-0002 R5-2, architecture.r1.md, api-contract.md). Was "refused as not found".
2. **`check-this-job.feature`, the 2,048-character limit.** The Outline "The existing 2,048-character limit applies unchanged" is split into two scenarios. 2048 characters: sent and accepted by the paste flow. 2049 characters: sent with no browser-side length check; the existing endpoint returns plain `400 bad_request` with no field code; `usePasteJobLink` shows the C-ERR-2 toast "Couldn't check the link. Nothing changed. Try again." (`toastActionFailed("check the link")`); no field error, field not marked invalid, input kept, no posting stored. Phase 2 makes no API change (D3, prd.r1.md).
3. **r0 copy-deck BLOCKER[gherkin] entries closed (applied in r1).** (a) Slot references replaced with deck keys and text: r1 change 1. (b) HV no-family hint scenario changed to C-HP-CHECK-HELP-SOLO, plus the Phase-2-only scenario: r1 change 2. Both are resolved; no further Gherkin action.
4. **Both api-contract BLOCKER[gherkin] items resolved.** r2 header comments shift line numbers in both files from line 9 (`check-this-job.feature`) and line 19 (`hiring-alert-feeds.feature`), so the `FILE:line` IDs in `backend-spec.md` and the hashes in `api-contract.md` are stale for these two files; regenerate the coverage map from the r2 files. The removal scenario is now HAF:539, the 2,049-character scenario CTJ:99 and the 2,048 scenario CTJ:93.

| File | r1 | r2 | Outlines r2 |
|---|---|---|---|
| `hiring-view.feature` | 34 | 34 | 8 |
| `hiring-search-links.feature` | 66 | 66 | 8 |
| `check-this-job.feature` | 29 | 30 | 4 |
| `hiring-alert-feeds.feature` | 58 | 58 | 6 |
| `hiring-posts.feature` | 45 | 45 | 4 |
| `daily-summary-hiring.feature` | 30 | 30 | 2 |
| `outbound-and-separation.feature` | 18 | 18 | 2 |
| **Total** | **280** | **281** | **34** |

The r1 notes and r0 index below are kept for reference; where they conflict with r2, r2 wins.

## r1 changes (2026-10-24)

Inputs: `../copy-deck.md` (rename map, "Replaces Gherkin slot" column, Conflicts) and `../architecture.r1.md` (SA-1 to SA-5, Phase 3 contract fields (a) to (d)). Files were revised in place. Every changed or added scenario carries `@r1`. Scenarios: **266 before, 280 after** (+14). Outlines: 30 before, 35 after.

1. **Copy deck keys replace proposed slots.** Every "slot C-HP-…" step now names the deck key and quotes the deck text where the deck fixes it. Renames applied: C-HP-NO-TECH → C-HP-ANYTECH-NOTE (+ -LINK); C-HP-LINKS-NOFAMILY → C-HP-NOFAMILY-TITLE/-BODY/-ACTION; C-HP-ALERTQ-OPEN → C-SP-ALERTQ-OPEN; C-HP-ALERTQ-HOWTO → C-HP-ALERTQ-HOWTO (before Phase 3) and C-HP-ALERTQ-HOWTO-FEEDS (from Phase 3); C-HP-COPY-ERR → C-SP-COPY-ERR; C-HP-PASTE-HELP → C-HP-CHECK-HELP and C-HP-CHECK-HELP-SOLO; C-HP-PASTE-LINKEDIN-WARN → C-HP-LI-WARN + C-HP-LI-WARN-SEND ("Save it anyway"); C-HP-FEED-REMOVED → C-HP-REMOVE-DONE; C-HP-FEEDS-NOVERIFY → C-HP-VERIFY-MISSING-TITLE + -BODY; C-HP-POST-NOTCHECKED → C-HP-NOTCHECKED ("Not vetted"); C-HP-POSTS-EMPTY-NOVERIFY/-NOFEEDS/-WAITING → their -UNVERIFIED/-NOFEEDS/-WAITING -TITLE/-BODY(/-ACTION) keys; C-HP-EMAIL-MORE-FAMILIES → C-HP-EMAIL-OTHER; C-HP-EMAIL-LINKS-NOFAMILY → C-HP-EMAIL-NOFAMILY + -LINK. Paste results now quote C-HP-CHECK-CREATED and C-HP-CHECK-VIEW; the row field quotes C-HP-ROW-URL-LABEL and C-HP-ROW-HELP; the email post line quotes C-HP-EMAIL-POST-META.
2. **SA-2, `hiring-view.feature`.** "The statement is still shown when the links section shows its empty state" now asserts that C-HP-HINT is not rendered and "Check this job" shows C-HP-CHECK-HELP-SOLO. Added: Phase 2 shipped alone (C-HP-CHECK-HELP-SOLO, no links section, no hint note); the hint-on-screen case (C-HP-CHECK-HELP); and an Outline proving the rule "C-HP-CHECK-HELP-SOLO exactly when C-HP-HINT is not rendered" across phase and family combinations. `check-this-job.feature` runs with Phase 2 alone, so its help scenario asserts C-HP-CHECK-HELP-SOLO.
3. **SA-1, `hiring-search-links.feature` and `daily-summary-hiring.feature`.** HIRING_GROUP is 4. All group-size-8 rows and `Given HIRING_GROUP is 8` steps for hiring links are gone; the 40-term maximum asserts 10 groups. The "same terms as Stack posts groups" scenario now asserts hiring groups of 4 while the Stack posts view keeps EPIC-0005's groups of 8. The span-boundary and repeated-clauses scenarios use size-4 data.
4. **SA-3, `in_other_list`, `hiring-alert-feeds.feature`.** The Hiring form refusal quotes C-HP-FEED-ERR-OTHER-LIST. Added for the Stack posts form: C-SP-FEED-ERR-OTHER-LIST placement, focus and kept input; its trimmed-URL check; and an unchanged EPIC-0005 path when the URL is in no other list. Added two check-order Outlines (Hiring and Stack posts forms): not verified 409, then limit, then duplicate, then `in_other_list`, then fetch errors.
5. **Verification text driven by `canRecordVerification`.** Invitee (false) sees C-HP-VERIFY-MISSING-BODY; Operator (true) sees C-HP-VERIFY-MISSING-BODY-OPERATOR and C-HP-VERIFY-MISSING-ACTION. Added an Outline keyed on the flag, a verified state with C-HP-VERIFY-DONE (`verification.verifiedOn`), and a per-role flag test. The copy deck's note that the Operator variant waits for `isOperator` is superseded by architecture.r1.md (b).
6. **Hiring posts list fields, `hiring-posts.feature`.** Paging scenarios assert `page`, `pageSize` 50, `totalCount`, `totalPages` and "Page 1 of 3" (C-SP-PAGE-STATUS). Added a totalPages rounding Outline and a per-Candidate totalCount test. A page past the last returns empty items with true totals.
7. **AC 9.2 zero count.** The plain-text Outline asserts "0 new Hiring posts", "1 new Hiring post" and "2 new Hiring posts".
8. **Open points closed:** 1 (SA-1), 2 (SA-2), 3 (link lands on the links section's own no-family next step), 4 (zero shown). Point 5 remains.
9. **Still open, non-blocking for the build:** BLOCKER[product-manager]: confirm that C-HP-CHECK-HELP-SOLO (Phase 2 alone and the no-family state) satisfies AC 1.4, as the copy deck asks. The r1 scenarios assert the deck text. BLOCKER[designer] on the SOLO length (31 words) stays with the Designer; if it changes to the 25-word fallback, only the quoted text in `hiring-view.feature` and `check-this-job.feature` changes.

| File | r0 | r1 | Outlines r1 |
|---|---|---|---|
| `hiring-view.feature` | 31 | 34 | 8 |
| `hiring-search-links.feature` | 66 | 66 | 8 |
| `check-this-job.feature` | 29 | 29 | 5 |
| `hiring-alert-feeds.feature` | 49 | 58 | 6 |
| `hiring-posts.feature` | 43 | 45 | 4 |
| `daily-summary-hiring.feature` | 30 | 30 | 2 |
| `outbound-and-separation.feature` | 18 | 18 | 2 |
| **Total** | **266** | **280** | **35** |

The sections below are the r0 index, kept for reference; where they conflict with the r1 notes above, r1 wins.


Source: `../prd.md` (acceptance criteria 1.1 to 10.5) and `../owner-decisions.md` (D1 to D7). Ship order (D3): Phase 2, then Phase 1, then Phase 3. Scenarios carry `@phase1`, `@phase2` or `@phase3` (several when a rule spans phases), `@ac-X.Y` tags and one path tag (`@happy`, `@sad`, `@validation`, `@boundary`, `@permission`, `@duplicate`, `@empty-state`, `@concurrent`). No scenario is `@manual`.

## Files

| File | Scope | Phase | Scenarios | Outlines |
|---|---|---|---|---|
| `hiring-view.feature` | View choice in the URL, section order and phase gating, session and CSRF, toasts, accessibility, external links, the search-hint statement and SOLO help, tenancy | 1, 2 (frame), 3 | 33 | 8 |
| `hiring-search-links.feature` | Role phrase table, family choice, technology groups of 4, hiring phrases, hint terms, clause order, encoding, empty states, freshness, build-never-fetch, AC 3.9 unit cases | 1 | 66 | 8 |
| `check-this-job.feature` | Paste through the existing flow, existing outcomes, EPIC-0006 hidden results, unsupported hosts, linkedin.com warning, same-as-existing guards, Operator vs invitee evaluation, row "Check this job" | 2, 3 | 36 | 6 |
| `hiring-alert-feeds.feature` | Separate list, cross-list refusal in both forms, refusal order, own cap of 10, (r4) per-Candidate permitted-use record (panel, record/update dialog, save rules, gates, D15/D16), per-Candidate reads, EPIC-0005 feed rules, RLS tenancy | 3 | 97 | 16 |
| `hiring-posts.feature` | Kept entries, canonical URL, de-duplication per list, matched technologies, separate retention, list order and paging with totals, row content, "Not vetted" label, empty states (r4: own record) | 3 | 48 | 5 |
| `daily-summary-hiring.feature` | "Hiring search links" part (first target family), "Hiring posts" part gated by the Candidate's own record (r4), failing feeds, plain-text count, rest of summary unchanged | 1, 3 | 34 | 4 |
| `outbound-and-separation.feature` | Outbound host audit, no AI or spend, pauses, separation from Job Postings, Job Sources, Applications, cap and Activation Gate, existing tests unchanged, fixtures only | 1, 2, 3 | 18 | 3 |
| **Total** | | | **332** | **50** |

Scenario Outlines count as one scenario each.

## Conventions

- **Candidates.** `ada@example.com` is the Operator; `bola@example.com` is an invited Candidate. Tenancy scenarios use both.
- **Copy.** r1: steps use `../copy-deck.md` keys and text; the r0 note follows. The Copywriter had not run. Fixed PRD strings are quoted ("Stack posts", "Hiring", "Check this job", "Not checked yet" as the wording the not-checked label must avoid). All other displayed text is named by a proposed slot key below and described by meaning. When `copy-deck.md` exists, a revision replaces the slot references with deck text.
- **Existing copy.** Paste outcomes and EPIC-0005 feed errors reuse existing messages; steps name them by error code or "the existing … message".
- **HIRING_GROUP.** r1: 4 (architecture.r1.md SA-1). The 40-term maximum gives 10 hiring groups. Practitioner links keep 8.
- **Feed URLs.** `HFEED_A`, `HFEED_B`, `SFEED_A` are defined in the `hiring-alert-feeds.feature` header. CAP, TIMEOUT and the retry limit are EPIC-0005's.
- Times are WAT (UTC+1). Fixtures and stubs only (AC 10.5).

## Proposed copy slots (r0, superseded by the copy deck; see r1 change 1)

| Slot | Meaning | AC |
|---|---|---|
| C-HP-VIEW-STACK, C-HP-VIEW-HIRING | View choice labels | 1.1 |
| C-HP-HINT | Search hints only; results include posts that do not fit; Eve cannot check pay, hours or sponsorship; use "Check this job" | 1.4 |
| C-HP-GROUP-ANY | Label of the single group with no technology clause | 3.3 |
| C-HP-NO-TECH | Note with link to Settings Job criteria when both technology lists are empty | 3.3 |
| C-HP-LINKS-NOFAMILY | Empty state: no target Role family has hiring phrases; link to Settings Role families | 3.7 |
| C-HP-ALERTQ-OPEN, C-HP-ALERTQ-HOWTO | "Open Google Alerts" link and RSS instruction (names Hiring Alert feeds once Phase 3 ships) | 3.6 |
| C-HP-LIVE-COPIED, C-HP-COPY-ERR | Copy announced / copy failed | 1.3 |
| C-HP-PASTE-HELP | Paste the employer's application link, not the LinkedIn post link; Eve checks with normal rules | 5.1 |
| C-HP-PASTE-LINKEDIN-WARN | Eve cannot read LinkedIn; saved as not supported; paste the employer link; send anyway / change link | 5.5 |
| C-HP-FEED-ADDED, C-HP-FEED-REMOVED | Toasts | 1.3, 6.4 |
| C-HP-FEED-ERR-OTHER-LIST | URL already registered in the other list, naming it | 6.1 |
| C-HP-FEED-ERR-LIMIT | Limit of 10 Hiring Alert feeds | 6.2 |
| C-HP-FEEDS-NOVERIFY | (r4: superseded) The Candidate hasn't recorded their own permitted use: C-HP-VERIFY-MISSING-TITLE, -BODY, -ACTION | 6.3 |
| C-HP-POST-NOTCHECKED | Row label; must not be "Not checked yet" | 7.4 |
| C-HP-POSTS-EMPTY-NOVERIFY, -NOFEEDS, -WAITING | Three Hiring posts empty states | 7.5 |
| C-HP-EMAIL-MORE-FAMILIES | Email link to the Hiring view for other families | 4.1 |
| C-HP-EMAIL-LINKS-NOFAMILY | Email explanation when AC 3.7 applies | 4.2 |
| C-HP-EMAIL-NONE-NEW, C-HP-EMAIL-MORE | No new Hiring posts; remaining-count line | 9.1 |
| C-HP-EMAIL-SUMMARY-COUNT | Plain-text count of new Hiring posts (zero, singular, plural) | 9.2 |

## AC coverage (scenario tags, r1 counts)

Every AC from 1.1 to 10.5 has at least one scenario. Counts are tagged scenarios:

| AC | # | AC | # | AC | # | AC | # |
|---|---|---|---|---|---|---|---|
| 1.1 | 11 | 2.6 | 1 | 3.9 | 9 | 7.1 | 13 |
| 1.2 | 3 | 3.1 | 2 | 4.1 | 11 | 7.2 | 4 |
| 1.3 | 17 | 3.2 | 6 | 4.2 | 4 | 7.3 | 7 |
| 1.4 | 7 | 3.3 | 5 | 5.1 | 3 | 7.4 | 15 |
| 2.1 | 6 | 3.4 | 4 | 5.2 | 4 | 7.5 | 6 |
| 2.2 | 12 | 3.5 | 3 | 5.3 | 8 | 8.1 | 3 |
| 2.3 | 8 | 3.6 | 6 | 5.4 | 2 | 8.2 | 4 |
| 2.4 | 2 | 3.7 | 8 | 5.5 | 6 | 9.1 | 12 |
| 2.5 | 5 | 3.8 | 7 | 5.6 | 4 | 9.2 | 3 |
| | | | | 5.7 | 1 | 10.1 | 9 |
| 6.1 | 14 | 6.2 | 9 | 6.3 | 13 | 10.2 | 9 |
| 6.4 | 24 | 6.5 | 14 | | | 10.3 | 9 |
| | | | | | | 10.4 | 4 |
| | | | | | | 10.5 | 1 |

## Open points for downstream roles

1. **AC 3.9 vs D4.** AC 3.9 names "the 40-term maximum (5 groups)", true only if HIRING_GROUP is 8. With groups of 4, 40 terms give 10 groups. Scenarios cover both; the Architect's measurement decides.
2. **AC 1.4 with Phase 2 alone.** D3 ships Phase 2 first. AC 1.4 is a Phase 1 criterion, and the statement points to "Check this job". The PRD does not say whether the Phase 2-only view shows any statement. No scenario asserts it; Designer and Copywriter decide.
3. **AC 7.5 no-feeds empty state vs AC 3.7.** When no target family has phrases, there are no query strings to point to. Scenario asserts the slot only.
4. **AC 9.2 zero count.** Whether a zero Hiring posts count is shown or left out of the plain-text line is not stated.
5. **AC 6.4 depth.** (r4: the verification copy formerly tracked here as C-HP-FEEDS-NOVERIFY is C-HP-VERIFY-MISSING-TITLE, -BODY and -ACTION; see r4 change 8.) EPIC-0005 feed rules (code points, control characters, busy 503, log frames) are asserted by reference, not repeated. The Architect should state whether EPIC-0005 feed tests are parameterised over both feed kinds.
