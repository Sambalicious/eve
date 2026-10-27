# EPIC-0007 Design Spec: Hiring posts (r3)

## r3 changes

This revision resolves my own `BLOCKER[designer]` B-3 from `design-review-phase3.md` ("r1 re-check") and folds in two corrections from the same review. `design-spec.r2.md` is kept unchanged. Phase 3 only; Phases 1 and 2 are not affected. No copy change, no contract change, no token change.

1. **B-3: Hiring row meta capped at 2 lines below 1024px (B4, Responsive behavior, Worst-case data, Accessibility).** With a 60-character source label (`ALERT_FEED_LABEL_MAX`) the meta took 3 lines at 375px and the row took 8, one over D8. r2 said "meta 1–2" and "clamps cap each part" but set no clamp on the meta. The rule, exactly:
   - **Where:** Hiring post rows only, below 1024px (`max-lg:`). The element is the row's meta paragraph (`p[data-slot="row-meta"]` in the shared `StackPostRowBody`).
   - **What:** that paragraph gets `line-clamp-2` (2 visible lines at its 24px leading, so at most 48px), keeping `overflow-wrap:anywhere` on the source part. The meta's parts stay inline and in order: date, then chips or `C-SP-NO-TECH`, then the source (`C-SP-SOURCE` / `C-SP-SOURCE-REMOVED`). The source is last, so when the three parts need more than 2 lines, the cut and the ellipsis ("…") fall inside the source label.
   - **What truncates:** the source label only. The date and the chips are never shortened by this rule: they come first, so they fill the 2 lines before the source does. The chips keep their existing behaviour (4 chips, then "+{n}"; a single chip wider than the line truncates inside itself, as built). The one case this rule cannot cover is in Open design questions 6.
   - **Accessible name:** the clamp is visual only. The full "from {label}" text stays in the DOM, so screen readers read the whole label. Do not shorten the string in code, do not add `aria-label` to the meta or the source, and do not add a `title` tooltip (it is not reachable by keyboard or touch). The full label is also shown, unclamped and wrapping, in the feed's row under "Your feeds" (`FeedRow`, unchanged).
   - **Where it does not apply:** from 1024px the Hiring row is unchanged (meta 1 line, or 2 with a 60-character label and 6 technologies; row 4–5 lines). **Stack posts rows are unchanged:** the clamp is passed by the Hiring list through the shared component's existing `parts.meta` class slot, so the shared `StackPostRowBody` markup does not change and `StackPostList` passes nothing. Stack posts has no D8 budget, and its long-label row is no taller than at baseline (`design-review-phase3.md` r1 re-check).
   - **Target:** rows C, D and E of the r1 re-check take 7 lines at 375px; rows A, B, F and G keep their counts.
2. **Remove dialog corrected (H6 step 11, inventory, Accessibility; my note N-3).** The Hiring feed remove dialog is the shared EPIC-0005 `ConfirmDialog`: a Base UI alert dialog with the title and body centred, no close button, Cancel as the way out, initial focus on Cancel, Escape counts as Cancel, outside clicks do not close it. It does not use `OverlayHeader`. This is the built pattern in Stack posts and at baseline, and the right one for a destructive confirmation: the header-with-close rule covers the permitted-use dialog only. No build change.
3. **Meta leading 24px accepted (B4, Responsive behavior).** The row meta uses a 24px line height in both lists. The chips are 20px `Badge`s inline in the text; with less than about 22px of leading a wrapped chip line touches the one above, and 24px is the next value on the 4px grid. It adds 4 to 12px to some rows but no lines. If the meta ever drops inline badges it returns to the secondary leading (13px / 1.45). No build change.
4. **Badges on the title's first line below 1024px (B4 wireframe, Worst-case data).** The approved B-2 fix puts the kind badge and "Not vetted" on the title's first line in Hiring rows below 1024px; a long title wraps beside them to its 2-line clamp. The r2 wireframe showed the badges on their own line; it is redrawn. No build change.

---

## r2 changes (history)

This revision applies `architecture.r2.md` "Downstream revisions required (r2)" (design row), `prd.r2.md` AC 6.3, 6.6, 7.5 and 9.1, and owner decisions D12 to D16. It also folds in my own notes from `design-review.md` (Phase 2) and `design-review-phase1.md`, and rules on CR-P1-02 from `code-review-phase1.md`. `design-spec.r1.md` is kept unchanged. Phases 1 and 2 are affected only by items 8 to 10, which are spec corrections to match the approved builds; neither needs a code change.

1. **No Operator or invitee split in the Hiring view (D12, D14, SA-5 withdrawn, SA-6).** `canRecordVerification` no longer exists. Every Candidate sees their own permitted-use state for Hiring Alert feeds and their own Record or Update action. The Hiring view reads no role and names no other person. `C-HP-VERIFY-MISSING-BODY-OPERATOR` is removed, and so is the link to `/stack-posts#alert-feeds`.
2. **Not recorded (H6 step 3, B3).** `verification === null` shows the `QuietEmpty` panel with `C-HP-VERIFY-MISSING-TITLE`, `C-HP-VERIFY-MISSING-BODY` and an **outline** button `C-HP-VERIFY-MISSING-ACTION` that opens the dialog empty. The button is outline, not filled, because Check this job keeps the view's one filled button (D9).
3. **Recorded (H6 step 4, B3).** One line: `ShieldCheck`, `C-HP-VERIFY-DONE` ("recorded {date}", from `verification.verifiedOn`; it no longer says "shared with Stack posts"), then an outline `sm` button `C-HP-VERIFY-UPDATE` that opens the same dialog pre-filled with the stored date and basis. The basis is not shown on the page: it appears only in the dialog, to its author (AC 6.6).
4. **New flow H6b: the Hiring permitted-use dialog.** It reuses EPIC-0005's `VerifyAlertSourceDialog`, parametrised by list (`"stack"` or `"hiring"`): title, help line, submit, toast and network-error copy, plus the save mutation (`PUT /v1/stack-posts/hiring-feeds/verification` for `"hiring"`). It keeps the field rules, the field-error copy and the EPIC-0005 r2 N-7 layout (panel capped at `100dvh - 2rem`, pinned header and actions, scrolling body, basis capped at 192px). The header becomes `OverlayHeader` (title and close on one row, divider), for both lists. See H6b for the reason and the Stack posts effect.
5. **Hiring posts not-recorded empty state (H7 step 7, AC 7.5)** now points to the action: a link `C-HP-POSTS-EMPTY-UNVERIFIED-ACTION` → `#hiring-alert-feeds`, which focuses that heading. It is a link, not a second Record button, so the page has one Record control.
6. **Feedback matrix and status map.** The two r1 "not recorded" rows (Operator, other Candidate) become one row. New rows cover opening the dialog, its field errors, saving, saved, 4xx, 5xx or network, and a registration `409 alert_feeds_not_verified` arriving from a stale page. The status map row "Verification missing" gets a new reason: the Candidate acts themselves, and the step is optional because links and Check this job work without it.
7. **Copy slots.** 100 `C-HP-*` rows: r1's 93, minus `C-HP-VERIFY-MISSING-BODY-OPERATOR`, plus 8 new (`C-HP-VERIFY-UPDATE`, `C-HP-VERIFY-UPDATE-SR`, `C-HP-VERIFY-DIALOG-TITLE`, `C-HP-VERIFY-DIALOG-HELP`, `C-HP-VERIFY-SUBMIT`, `C-HP-VERIFY-SAVED`, `C-HP-VERIFY-ERR-NET`, `C-HP-POSTS-EMPTY-UNVERIFIED-ACTION`). Changed intents: `C-HP-VERIFY-MISSING-TITLE`, `-BODY`, `-ACTION`, `C-HP-VERIFY-DONE`, `C-HP-POSTS-EMPTY-UNVERIFIED-TITLE`, `-BODY`. The full list for the Copywriter is under "r2 copy slot changes". Rows marked *(r2, deck to write)* have no deck text yet.
8. **Help line counts corrected (my notes: Phase 2 design-review note 1, Phase 1 design-review note 1).** The built `Section` description is 13px and capped at about 60ch (about 490px). Measured: `C-HP-CHECK-HELP` is 3 lines at 375px and 2 at 1280px; `C-HP-CHECK-HELP-SOLO` is 4 lines at 375px and 3 at 1280px. The SOLO budget exception still stands at 31 words; its cost is lower than r1 claimed. Wireframe line breaks are illustrative; these counts govern. No Frontend action.
9. **"Change job criteria" visibility (my note: Phase 1 design-review note 2).** H2 step 7 now hides `C-HP-LINKS-EDIT` in the loading and error states as well as in the no-family state. That matches the approved build. No Frontend action.
10. **CR-P1-02 ruled: the email title stays a plain paragraph.** `C-HP-EMAIL-LINKS-TITLE` renders as a plain `p`, like the built EPIC-0005 titles in the same section ("New Stack posts: {n}") and like `C-HP-EMAIL-POSTS-TITLE` and `C-HP-EMAIL-FAIL-TITLE`. Reason: a strong variant for one title would make it the only bold line in the Stack posts section, and the `Block` union has no strong paragraph. The text alone separates the parts. B5 is corrected. No backend change.
11. **Text cleanup.** Prerequisites, Most common failure paths, Interaction patterns (Empty), the inventory, Accessibility (tab order, verification states, dialogs), Worst-case data and the TL;DR no longer refer to the Operator, `canRecordVerification` or a shared record in the Hiring view. H6a and every Phase 1 and Phase 2 flow are unchanged.

---

## r1 changes (history)

This revision answers the Copywriter's two `BLOCKER[designer]` items and two notes (`copy-deck.md`, Conflicts), applies architecture r1 (SA-5 and the Phase 3 contract fields) and owner decisions D8 and D9. `design-spec.md` is kept unchanged. Everything not listed here stands as written there.

1. **`C-HP-CHECK-HELP-SOLO` confirmed at 31 words, deck text as written.** The 25-word fallback is rejected: it drops "not the post link", and AC 5.1 requires the contrast with the LinkedIn post link. The slot exceeds the 25-word body budget with this written reason: it is the only place that carries both AC 5.1 and the AC 1.4 caveat when no hint note is on screen (PRD r1 ruling). It fits: 6 lines at 375px (2 more than `C-HP-CHECK-HELP`) and 2 lines at 1280px in the 576px column. In Phase 2 alone the field stays above the fold at 375 × 667. Wireframes and the budget exception are in B2.
2. **Display rule for `C-HP-CHECK-HELP` / `C-HP-CHECK-HELP-SOLO`** (H4 step 1). Exactly one renders. `C-HP-CHECK-HELP` only when `C-HP-HINT` is rendered. `C-HP-CHECK-HELP-SOLO` in every other state: Phase 2 shipped without Phase 1, the no-family empty state, and also while the Hiring search links data is loading or has failed to load. Reason for the last two: SOLO is true in every state, while `C-HP-CHECK-HELP` relies on the hint note being on screen. The help swaps once, without animation or announcement, when the hint renders.
3. **`C-HP-VERIFY-MISSING-BODY-OPERATOR` confirmed**, driven by `canRecordVerification` on the Hiring feeds response (architecture r1 SA-5), not the session. `verification === null && canRecordVerification` → Operator body + `C-HP-VERIFY-MISSING-ACTION`; `verification === null && !canRecordVerification` → `C-HP-VERIFY-MISSING-BODY`, no action. The "until `isOperator` exists" fallback is dropped. `C-HP-VERIFY-DONE` reads `verification.verifiedOn`.
4. **`C-SP-FEED-ERR-OTHER-LIST` position confirmed** (new H6a): field error under Feed URL in the Stack posts `RegisterFeedForm`, the same slot, role and focus behaviour as `C-SP-FEED-URL-ERR-DUP`. Server only. Nothing else in the Stack posts view changes.
5. **Hiring-specific add and remove failure messages adopted**: `C-HP-FEED-ERR-NET` and `C-HP-REMOVE-ERR-NET`, with the Copywriter's proposed text, replace the reused `C-SP-FEED-ERR-NET` and `C-SP-REMOVE-ERR-NET` in the Hiring view. Reason: the glossary keeps "Alert feed" for the Stack posts list, and these two lines are the only Hiring view strings that would name the other list's term. `RegisterFeedForm` and `ConfirmDialog` are already parametrised by feed kind, so this costs two keys. The deck does not yet list them as rows (see Blockers). `C-SP-FEED-ERR-BUSY`, `C-SP-ERR-API` and the reason slots stay reused: none names a list.
6. **Wireframes use deck copy** throughout. The "placeholders" caveat is removed.
7. **Copy slots point at deck keys.** The table gains a "Deck copy" column quoting the deck, which stays authoritative. It now has 93 `C-HP-*` rows: the original 87, the deck's 4 additions (`C-HP-CHECK-HELP-SOLO`, `C-HP-VERIFY-MISSING-BODY-OPERATOR`, and the built aliases `C-HP-CHECK-SUBMIT` and `C-HP-CHECK-PENDING`), and the 2 adopted `*-ERR-NET` rows. `C-SP-FEED-ERR-OTHER-LIST` follows the table as a Stack posts slot. Intents and budgets the r0 table worded differently from the deck now match it ("Not vetted", "Save it anyway", "Your feeds", "Add feed", "View it", "the person who runs your Eve").
8. **Pagination** renders `C-SP-PAGE-STATUS` from `totalCount` and `totalPages` (architecture r1 (c)); the "Page {page}" fallback is dropped.
9. **Open design questions 1 to 4 closed**: D8 (up to 7 lines per Hiring post row at 375px), D9 (only Check this job filled), architecture r1 (c) and (b).
10. **`BLOCKER[architect]` resolved** by architecture r1. Remaining items are under Blockers.

---

Input: `prd.md` and `prd.r1.md` (EPIC-0007), `owner-decisions.md` (D1 to D9, 2026-10-24), `copy-deck.md`, `architecture.r1.md`, `DESIGN.md`, EPIC-0005 `design-spec.r2.md` (Stack posts page, format, error routing, feed rules), EPIC-0006 `design-spec.r1.md` (Role family labels, "Not checked yet" badge), EPIC-0001 `design-spec.r4.md` (`C-LINK-*`, `C-VAL-LINK-*`, `C-ERR-2`). Grounded in the built web app on `main` (`b17e786`): `pages/stack-posts/ui/stack-posts-page.tsx`, `components/stack-search-links` (`SearchLinksSection`), `components/stack-post-list` (`StackPostList`, `StackPostPagination`), `features/manage-alert-feeds` (`AlertFeedsSection`, `FeedRow`, `RegisterFeedForm`), `features/paste-job-link` (`AddJobLink`, `usePasteJobLink`, `jobLinkProblem`), `entities/job-posting` (`PostingStatusBadge`, `roleFamilyLabel`), `shared/ui` (`Tabs` line variant as on `/postings`, `NativeSelect`, `Section`, `SectionNote`, `QuietEmpty`, `Alert`, `Badge`, `ConfirmDialog`, `OverlayHeader`, `ExternalButton`, `LoadErrorAlert`), and `apps/api/src/notification/email-content.ts`.

The app shell, the 1120px list column, the sidebar, breakpoints, the line `Tabs` used on `/postings`, and rows-not-cards are approved. This spec composes inside them and changes no layout or breakpoint. Slot rows cite PRD AC numbers and the Gherkin file abbreviations the deck uses (HV, HSL, CTJ, HAF, HP, DSH).

Copy slot IDs use `C-HP-*` (Hiring posts). Rows marked "reuse" name an existing key whose text stays as it is; they are listed so the engineer knows the source of every string. `copy-deck.md` is authoritative for every string; wireframes quote it.

Ship order (D3): Phase 2, then Phase 1, then Phase 3. Each part below names the phase that adds it. A part that has not shipped renders nothing (AC 1.2).

### UX flows

#### Prerequisites

Signed-in dashboard session (`RequireSession`). Unauthenticated visits go to sign-in; an expired session on a write goes to sign-in with `C-AUTH-2`. Every write (paste, record or update the permitted-use check, register feed, remove feed) sends the CSRF header (AC 1.3). (r2) Every Candidate records and updates their own Hiring feed permitted-use check in the Hiring view (AC 6.3, 6.6, D14). There is no role check and no Operator or invitee variant: the Hiring view reads no role and names no other person (D12). The state comes from `verification` on `GET /v1/stack-posts/hiring-feeds` (`{ verifiedOn, verificationBasis, updatedAt } | null`, the caller's own record). The shared EPIC-0005 record is never read or mentioned here (D15).

#### H1. Switch to the Hiring view (stories 1, 2; AC 1.1, 1.2)

1. Candidate opens Stack posts from the sidebar (entry unchanged). Page title stays `C-SP-PAGE-TITLE`.
2. Directly under the page title, a line tab list (`Tabs variant="line"`, as `/postings`) shows `C-HP-VIEW-STACK` and `C-HP-VIEW-HIRING`. Tablist name `C-HP-VIEWS-SR`.
3. Activating Hiring sets `?view=hiring` (history push, so Back returns to Stack posts) and drops `page` and `family`. Activating Stack posts removes `view`, `page` and `family`. No request beyond the page's normal queries.
4. `view` missing or unknown → Stack posts tab, the EPIC-0005 page unchanged. An unknown value is left in the URL.
5. Document title: `C-SP-PAGE-TITLE` on Stack posts; `C-HP-DOC-TITLE` on Hiring.
6. The Hiring panel shows its shipped sections in order: Hiring search links (Phase 1), Check this job (Phase 2), Hiring Alert feeds and Hiring posts (Phase 3). Section ids: `hiring-search-links`, `check-this-job`, `hiring-alert-feeds`, `hiring-posts`.
7. Queries load per view: the Hiring panel's queries (job criteria, target families, job preferences, hiring feeds, hiring posts) start only when the Hiring tab is shown; the Stack posts panel keeps its current queries.

#### H2. Open a hiring search for one Role family (stories 1, 2, 5; AC 1.4, 2.1 to 2.5, 3.2 to 3.5, 3.8) — Phase 1

1. The section opens with the search-hint statement (`SectionNote`, `Info` icon, `C-HP-HINT`), its first child, above the picker and every link. It ends with the in-page link `C-HP-HINT-LINK` → `#check-this-job`, which scrolls to and focuses that heading (Check this job ships before Phase 1, D3). While this note is rendered, Check this job shows `C-HP-CHECK-HELP`; in every other state it shows `C-HP-CHECK-HELP-SOLO` (H4 step 1, PRD r1 AC 1.4).
2. Role family picker: `NativeSelect` labelled `C-HP-FAMILY-LABEL`. Options: the Candidate's target families that have phrases, in EPIC-0006 AC-1.2 order, labelled with the existing EPIC-0006 display labels (`roleFamilyLabel`). Selected: the `family` param when it is a current target family with phrases, else the first option.
   - Exactly one eligible family: no select; a static line `C-HP-FAMILY-SINGLE` names it.
3. Changing the select sets `family=<key>` with history replace (family switches do not fill Back), keeps `view=hiring`, and re-renders the groups from loaded data. No request (AC 2.2). Focus stays on the select; the polite live region says `C-HP-LIVE-FAMILY`.
4. Under the picker, a fact list (`dl`, 13px muted) shows the words every link in this family adds:
   - `C-HP-TITLES-LABEL` → `C-HP-TITLES-VALUE` (the family's phrases, quoted, joined by ", ").
   - `C-HP-HINTS-LABEL` → `C-HP-HINTS-VALUE` (hint terms). Omitted when the Candidate has none (no Job Preferences, AC 2.5).
   Reason: link labels show only technologies; this tells the Candidate which role and eligibility words the search adds, without showing operators.
5. Group rows, as EPIC-0005 B1: `C-SP-GROUP-N` (2+ groups), `C-SP-GROUP-LABEL`, then two `ExternalButton`s, `C-HP-LINK-LI` and `C-HP-LINK-G` (no articles link, AC 3.5). New tab, `rel="noopener noreferrer"`. Eve makes no request.
6. Both technology lists empty: a `SectionNote` (`C-HP-ANYTECH-NOTE`, link `C-HP-ANYTECH-NOTE-LINK` → `/settings#job-criteria`) above exactly one row labelled `C-HP-GROUP-ANY` (AC 3.3).
7. Section action (ghost link): `C-HP-LINKS-EDIT` → `/settings#job-criteria`. Shown only when the links are on screen. (r2) Hidden in the no-family empty state, which has its own action, and while the section is loading or shows its load error, which has its own "Try again". The action belongs to the loaded links.
8. After a save in Settings, the next load uses the new values (AC 3.8). No live update.

**No family with phrases (AC 3.7).** The section shows only `QuietEmpty` (`BriefcaseBusiness`): `C-HP-NOFAMILY-TITLE`, `C-HP-NOFAMILY-BODY`, outline link `C-HP-NOFAMILY-ACTION` → `/settings#job-criteria`. No hint statement, picker, links or queries: nothing is left to qualify, and the empty state must be the one next step. The AC 1.4 caveat moves to Check this job as `C-HP-CHECK-HELP-SOLO` (PRD r1).

#### H3. Copy a hiring Google Alerts query (story 3; AC 3.6) — Phase 1

1. Under each group row, ghost disclosure `C-HP-ALERTQ-TOGGLE` (collapsed, not persisted).
2. Expanded: setup line `C-HP-ALERTQ-HOWTO` (before Phase 3) or `C-HP-ALERTQ-HOWTO-FEEDS` (from Phase 3; names Hiring Alert feeds, with an in-page link to `#hiring-alert-feeds`); reuse `C-SP-ALERTQ-OPEN` → `https://www.google.com/alerts`; one mono query block labelled `C-HP-ALERTQ-LABEL`, with an outline Copy (reuse `C-SP-COPY`).
3. Copy: label swaps to reuse `C-SP-COPIED` with `Check` for 2 s; live text `C-HP-LIVE-COPIED`. Refused: reuse `C-SP-COPY-ERR` under the block (`role="alert"`), text selected. Same as EPIC-0005 F2.

#### H4. Check this job (story 6; AC 5.1 to 5.7, D7) — Phase 2

1. Section `#check-this-job`: heading `C-HP-CHECK-TITLE` (h2, `tabIndex=-1`), then exactly one description:
   - `C-HP-CHECK-HELP` when `C-HP-HINT` is rendered in Hiring search links (Phase 1 shipped, at least one eligible family, data loaded).
   - `C-HP-CHECK-HELP-SOLO` in every other state: Phase 1 not shipped (D3), the no-family empty state, and while the Hiring search links data is loading or failed to load.
   The swap happens once when the hint renders: no animation, not announced (descriptions are static text, and the field keeps focus if it has it). Reason for using SOLO while loading or failed: it is true in every state; `C-HP-CHECK-HELP` relies on the hint note above it.
2. Field: the existing paste input group (`Link2` addon, `type="url"`, `inputmode="url"`, placeholder `https://`, sr-only label `C-HP-CHECK-URL-LABEL`), submit `C-HP-CHECK-SUBMIT` (reuse "Check link"), filled. The pause help lines `C-LINK-9` / `C-LINK-9a` (reuse) show under the field whenever the shared form shows them on `/postings`. The `AddJobLink` default help string is not shown here; the step 1 description replaces it.
3. Submit, client checks in order:
   a. `jobLinkProblem`: empty → reuse `C-VAL-LINK-1`; invalid → reuse `C-VAL-LINK-2`. Field error, focus to the field.
   b. Trimmed URL's host is `linkedin.com` or ends with `.linkedin.com`, and this exact trimmed value is not yet confirmed: nothing is sent; the warning panel appears (H5).
   c. Otherwise `POST /v1/job-postings/links` `{ url }` with CSRF through the shared `usePasteJobLink`. Spinner + reuse "Checking…" (`C-HP-CHECK-PENDING`); field read-only; form `aria-busy`.
4. Outcomes (existing behaviour, AC 5.3):
   - `created: true`: field clears; the existing toast (`C-LINK-1`, or `C-LINK-5` to `C-LINK-7` wherever the shared hook renders pause variants); plus a result line under the field (`role="status"`): `C-HP-CHECK-CREATED` ("Job Posting saved."), the posting's current status as the built `PostingStatusBadge` ("Checking", "Waiting to be checked" and so on), and link `C-HP-CHECK-VIEW` ("View it") → `/postings/:id`. Focus stays on the field.
   - `created: false`: reuse `C-LINK-2` with "View it" → `/postings/:id`. Input kept.
   - Server `job_link_empty` / `job_link_invalid`: the 3a field errors.
   - Any other failure: the existing `C-ERR-2` toast (`toastActionFailed("check the link")`), input kept. Any per-Candidate guard on `main` at build time (for example EPIC-0006's non-Operator paste wait) renders exactly as the shared hook renders it on `/postings` (AC 5.6).
   - Host not Greenhouse, Lever or Ashby: a normal `created` result. Manual Application and `unsupported_application_system` copy appear on the posting detail and Postings list as today (AC 5.4). The Hiring view adds nothing.
5. The result line is replaced by the next outcome and cleared when the field is edited.

#### H5. linkedin.com warning: warn and allow (AC 5.5, D7) — Phase 2

1. Panel under the field, above the help line: `Alert` default (muted fill), `TriangleAlert` in `--warning-text`, body `C-HP-LI-WARN`, outline `sm` button `C-HP-LI-WARN-SEND` inside the panel. The field is not `aria-invalid`: the link is valid, probably just the wrong one.
2. The panel is `role="alert"`, so it is announced; focus stays in the field so the Candidate can replace the link at once.
3. `C-HP-LI-WARN-SEND` ("Save it anyway") sends the current value unchanged (H4 3c). Pressing Check link again with the same value also sends it, so a keyboard user is never stuck in a loop.
4. Editing the field removes the panel and the confirmation; a LinkedIn value shows it again on the next submit.
5. The server result equals any other unsupported host (stored, no fetch). Eve makes no request to LinkedIn (AC 5.7).

#### H6. Hiring Alert feeds (story 7; AC 6.1 to 6.4, 6.6, D5, D12, D14) — Phase 3

1. Section `#hiring-alert-feeds`: heading `C-HP-FEEDS-SEC-TITLE` (h2, `tabIndex=-1`), description `C-HP-FEEDS-DESC`.
2. Global pause on: `SectionNote` with `CirclePause`, `C-HP-PAUSED`. Cost-ceiling pause: nothing (AC 10.2).
3. **Not recorded (r2; AC 6.3, 6.6):** `verification === null` in the Hiring feeds response. `QuietEmpty` (`ShieldQuestionMark`): title `C-HP-VERIFY-MISSING-TITLE`, body `C-HP-VERIFY-MISSING-BODY` (the Candidate hasn't recorded their own check yet; Hiring search links and Check this job still work), and an **outline** button `C-HP-VERIFY-MISSING-ACTION` that opens the H6b dialog empty (date today in WAT, basis empty). Every Candidate sees the same panel; nothing is chosen by role. No feed form, no list: registration would only answer `409` (AC 6.3). The panel waits for the response (the section skeleton holds the place), so it never flashes before the verified line.
4. **Recorded (r2; AC 6.6):** one plain line, `ShieldCheck` in `--success-text`, `C-HP-VERIFY-DONE` with `verification.verifiedOn` formatted by `formatWatDate` ("recorded {date}"), followed on the same line by an outline `sm` button `C-HP-VERIFY-UPDATE` (accessible name `C-HP-VERIFY-UPDATE-SR`). It opens the H6b dialog pre-filled with `verifiedOn` and `verificationBasis`. The basis is not printed on the page. It is shown only inside the dialog, to its author, and that keeps the section short (a basis may be 500 characters). Below 640px the button wraps under the text when the line is too long.
5. Subsection `C-HP-FEEDS-TITLE` (h3) with `C-HP-FEEDS-COUNT` ("{n} of 10", own limit, D5); reuse `C-SP-FEEDS-CHANGE-HELP` when ≥ 1 feed; rows or `C-HP-FEEDS-NONE`; then the form.
6. Rows: the built `FeedRow` (name or `C-HP-FEED-FALLBACK-NAME`, API mask, `Clock` last-read line or `Failing` badge + reason, ghost Remove with reuse `C-SP-FEED-REMOVE-SR`).
7. Form: built `RegisterFeedForm` fields and order (reuse `C-SP-FEED-URL-LABEL`, `-PLACEHOLDER`, `C-SP-FEED-LABEL-LABEL`, `C-SP-OPTIONAL`, `C-SP-FEED-LABEL-HELP`); URL helper `C-HP-FEED-URL-HELP`; submit `C-HP-FEED-ADD`, **outline** (Frame rule: Check this job holds the view's filled button).
8. Validation, first failure shown: 10 already → `C-HP-FEED-ERR-LIMIT` under URL (form never disabled at 10); pattern → reuse `C-SP-FEED-URL-ERR-FORMAT`; already in this list → reuse `C-SP-FEED-URL-ERR-DUP`; already a Stack posts Alert feed → `C-HP-FEED-ERR-OTHER-LIST` (server only, the client does not load that list); label characters → reuse `C-SP-FEED-LABEL-ERR-CHARS`; label length → reuse `C-SP-FEED-LABEL-ERR-LONG`.
9. Registration fetch: reuse `C-SP-FEED-CHECKING`; refusals → the six reuse `C-SP-FEED-ERR-*` reason slots; `503 service_unavailable` → reuse `C-SP-FEED-ERR-BUSY`; other 4xx with message → reuse `C-SP-ERR-API`; other 5xx, network, 4xx without message → `C-HP-FEED-ERR-NET` (r1, replaces the reused `C-SP-FEED-ERR-NET` in this view). Placement and focus as EPIC-0005 F4.
10. Success: toast `C-HP-FEED-ADDED`, form clears, row appended, Hiring posts refetch, counter updates, focus to URL. The full URL never renders (AC 6.4).
11. Remove: the shared EPIC-0005 `ConfirmDialog` (r3: alert dialog, centred title and body, no close button and no `OverlayHeader`; initial focus Cancel; Escape counts as Cancel; outside clicks do not close it; same as Stack posts). Title `C-HP-REMOVE-TITLE`, body `C-HP-REMOVE-BODY`, destructive reuse `C-SP-REMOVE-CONFIRM`, reuse `C-SP-CANCEL`. Success toast `C-HP-REMOVE-DONE`, focus as EPIC-0005 F5 step 4. Failure: alert in the dialog (reuse `C-SP-ERR-API` for a 4xx with message; `C-HP-REMOVE-ERR-NET` for 5xx, network or 4xx without message, r1), row stays.

#### H6b. Record or update your permitted-use check (r2; story 7; AC 6.3, 6.6, D14, D16) — Phase 3

1. Opened by `C-HP-VERIFY-MISSING-ACTION` (empty) or `C-HP-VERIFY-UPDATE` (pre-filled). Component: EPIC-0005 `VerifyAlertSourceDialog`, parametrised by `list: "stack" | "hiring"`. The parameter selects the copy and the save mutation only. Layout, fields, validation, counter and focus rules are shared and unchanged (EPIC-0005 F3 steps 3 to 6, design-spec r2 N-7).
2. Header: `OverlayHeader` with title `C-HP-VERIFY-DIALOG-TITLE` and close `closeLabel` = reuse "Close" (`C-HP-ROW-CLOSE` text), on one row, divider below, no description. The built dialog uses a bare `DialogHeader`; r2 swaps in `OverlayHeader` for **both** lists, so the overlay rule (title only, close on the title row, divider) holds and the two lists stay one component. Effect on Stack posts: the default corner close moves into the header row (`showCloseButton={false}` on `DialogContent`). The Stack posts copy is unchanged. See Open design questions 5.
3. Body, top to bottom: help line `C-HP-VERIFY-DIALOG-HELP` (what this record is for, and that it covers only the Candidate's Hiring Alert feeds; names no one else); date field reuse `C-SP-VERIFY-DATE-LABEL` + reuse "(Required)" marker (native date, default today WAT, `max` today WAT); basis reuse `C-SP-VERIFY-BASIS-LABEL`, helper reuse `C-SP-VERIFY-BASIS-HELP`, counter reuse `C-SP-VERIFY-BASIS-COUNT`. Footer: reuse `C-SP-CANCEL`; submit `C-HP-VERIFY-SUBMIT` (filled; the dialog is its own view), pending reuse `C-SP-SAVING`. The help line sits in the scrolling body above the date, so the header stays title-only.
4. Validation (client on submit, and server `400` field errors), all errors shown at once, focus to the first invalid field: reuse `C-SP-VERIFY-DATE-ERR`, `C-SP-VERIFY-DATE-FUTURE`, `C-SP-VERIFY-BASIS-ERR`, `C-SP-VERIFY-BASIS-ERR-CHARS`, `C-SP-VERIFY-BASIS-LONG` (order: blank, characters, length). None of these names a list, so they stay reused.
5. Saving: inputs read-only, form `aria-busy`, submit shows spinner + `C-SP-SAVING`. No outbound request, no AI (AC 6.6).
6. Success: dialog closes; toast `C-HP-VERIFY-SAVED` (same text for record and update); the section re-reads `GET hiring-feeds`. After a first record, the panel becomes the recorded line, then `C-HP-FEEDS-TITLE`, the empty list line and the form appear. Focus: after a record, to the Feed URL field (the next step); after an update, back to `C-HP-VERIFY-UPDATE`. Hiring posts refetches so its empty state moves from not recorded to no feeds. Last save wins; no conflict prompt.
7. Failure: destructive `Alert` in the dialog body above the footer, input kept, focus to the alert. A `4xx` with a message → reuse `C-SP-ERR-API` (verbatim); 5xx, network or a 4xx without a message → `C-HP-VERIFY-ERR-NET`. `401` → sign-in with `C-AUTH-2`, as every write.
8. Allowed during the global pause and the cost-ceiling pause: the dialog shows no pause note (AC 6.6). The section's `C-HP-PAUSED` note still renders above.
9. No delete or clear control (AC 6.6). Cancel, Escape and the close button discard edits without a prompt and return focus to the opener.
10. Defensive only: the form renders only when a record exists and there is no delete, so a registration should never answer `409 alert_feeds_not_verified`. If it does (for example stale cached data), the form alert shows the response message (reuse `C-SP-ERR-API`), the input is kept, and the feeds list refetches. If the list then has no record, the not-recorded panel replaces the form.

#### H6a. Stack posts view: feed already a Hiring Alert feed (SA-3) — Phase 3

1. The Stack posts Alert feeds form (EPIC-0005 `RegisterFeedForm`) gains one server refusal: `400` with `fieldErrors: [{ field: "url", problem: "in_other_list" }]` from `POST /v1/stack-posts/alert-feeds`.
2. It shows `C-SP-FEED-ERR-OTHER-LIST` as the field error under Feed URL: the same slot as `C-SP-FEED-URL-ERR-DUP`, `CircleAlert`, `role="alert"`, linked by `aria-describedby`, field `aria-invalid`, focus to the URL field, typed URL and label kept. It replaces any earlier field error and clears when the URL is edited, as EPIC-0005 F4.
3. The web picks the line by which endpoint answered: `C-SP-FEED-ERR-OTHER-LIST` from the Stack posts endpoint, `C-HP-FEED-ERR-OTHER-LIST` from the hiring endpoint (architecture r1 (d)).
4. Server only: the Stack posts form never loads the hiring list, so there is no client check. No other change to the Stack posts view, its layout or its filled Add feed button (D9).

#### H7. Read Hiring posts and check one (stories 8, 9; AC 7.4, 7.5, 8.1, 8.2) — Phase 3

1. Section `#hiring-posts`: heading `C-HP-POSTS-TITLE` (h2, `tabIndex=-1`), description `C-HP-POSTS-DESC` when posts exist.
2. Rows, newest first, 50 per page. Anatomy = the built `StackPostList` row (title link + kind badge; 2-line snippet; meta: date, chips or reuse `C-SP-NO-TECH`, source) plus:
   - not-checked label `C-HP-NOTCHECKED`: `Badge variant="outline"` + `MessageSquareDashed`, after the kind badge;
   - row action `C-HP-ROW-CHECK`: outline `sm` button, `ClipboardCheck`, `aria-expanded`, `aria-controls`, name `C-HP-ROW-CHECK-SR`. From 1024px it sits in a right column, top-aligned; below that, on its own line after the meta.
3. `C-HP-ROW-CHECK` opens an inline panel under that row (inset `SectionNote` fill): helper `C-HP-ROW-HELP`, the paste field from H4, empty (never pre-filled with the LinkedIn URL, AC 8.1), sr-only label `C-HP-ROW-URL-LABEL`, submit reuse "Check link" as **outline**, ghost `C-HP-ROW-CLOSE`. Focus moves to the field. Opening another row's panel closes this one and discards its value (no prompt, as in Settings).
4. Submit follows H4 steps 3 to 5 and H5 exactly (AC 8.2); the result line sits inside the panel. The Hiring post row does not change; no link to the posting is stored.
5. `C-HP-ROW-CLOSE`, or Escape with focus in the panel, closes it and returns focus to the row's `C-HP-ROW-CHECK`.
6. Pagination: built `StackPostPagination`, links `?view=hiring&page=n`, `nav` name `C-HP-PAGE-NAV-SR`, reuse `C-SP-PAGE-PREV/-NEXT/-STATUS`; status from `totalCount` and `totalPages` (architecture r1 (c)), with the same visibility rule as on Stack posts. On change, old rows stay `aria-busy`, then the view scrolls and focus moves to the Hiring posts heading; an open panel closes. `page` past the last → last; non-numeric → 1.
7. Empty states, one `QuietEmpty`, in this order (AC 7.5):
   - (r2) Not recorded: `ShieldQuestionMark`, `C-HP-POSTS-EMPTY-UNVERIFIED-TITLE`, `-BODY` (the Candidate's own check isn't recorded yet; names no one), and ghost link `C-HP-POSTS-EMPTY-UNVERIFIED-ACTION` → `#hiring-alert-feeds`, which scrolls to and focuses that heading, where the Record button is. A link rather than a second Record button keeps one Record control on the page.
   - Verified, no feeds, no posts: `Rss`, `C-HP-POSTS-EMPTY-NOFEEDS-TITLE`, `-BODY`, link `C-HP-POSTS-EMPTY-NOFEEDS-ACTION` → `#hiring-search-links` (the query strings, AC 3.6).
   - Feeds, no posts: `Clock`, `C-HP-POSTS-EMPTY-WAITING-TITLE`, `-BODY`.
   - No feeds but posts remain: the list shows normally.
8. No hide, save, search, sort or ranking. Chips are read-only (AC 7.2).

#### H8. Daily summary email (story 4; AC 4.1, 4.2, 9.1, 9.2, D6)

See B5.

#### Most common failure paths

- Pasting the LinkedIn post link instead of the application link → H5 warning; sent anyway, the posting shows as unsupported on its detail page.
- (r2) The Candidate has not recorded their own permitted-use check → H6 step 3 panel with Record, H7 not-recorded empty state linking to it.
- (r2) The permitted-use dialog refuses the input (future date, blank or long basis) → field errors in the dialog, input kept (H6b step 4).
- Only Other targeted → H2 no-family empty state.

### References

Mobbin searches (web): view tabs with a category dropdown; paste-URL field with an inline warning; leads list with an unverified label and a per-row action. Stack posts parts keep the EPIC-0005 references (Plain, Gumloop, Delphi, Square, NYT, Buffer).

| Screen | Reference | Adopt | Reject |
|---|---|---|---|
| View switch | [Klaviyo, Lists & segments](https://mobbin.com/screens/c4857cd8-897f-49b2-b319-d4f934e7bfaf) | Line tabs under the page title switching two views of one page; filters live inside the view | Table with checkboxes and overflow menus |
| View switch | [Microsoft Copilot, Library](https://mobbin.com/screens/3f2164c0-8e73-4eef-84a8-c34726d83d5d) | Few top-level views as tabs | Pill tabs and an overflow chevron (approved line tabs win; two views) |
| Family picker | [Klaviyo, Type dropdown](https://mobbin.com/screens/c4857cd8-897f-49b2-b319-d4f934e7bfaf) | Labelled compact select scoping the list below | Multi-select; one family per query (PRD decision 2) |
| Family picker | [Basecamp, search refine](https://mobbin.com/screens/44363903-807a-44f6-9f6a-fe6a959decc3) | Scope control placed before results; results update in place | Left filter column; the list page keeps one column |
| Check this job | [Klaviyo, Testing instructions](https://mobbin.com/screens/3c61758c-5cbd-4382-afd5-fdf757391f53) | Warning panel with triangle icon and one plain sentence next to the URL field | Yellow filled panel shown before any input (we warn only when the host is LinkedIn) |
| Check this job | [Mistral AI, Index a webpage](https://mobbin.com/screens/ae3f2b3f-78ff-42ed-bcbd-a2671ab32f56) | Short inline note directly under the URL field | Modal container |
| Check this job | [Bloom, Add your brand](https://mobbin.com/screens/0e7ef039-da38-4538-8a62-d5f64589367d) | One URL field with the submit inside the group, one line of help above | Centred hero layout |
| Hiring posts | [AirOps, Opportunities](https://mobbin.com/screens/17f662a0-af51-4281-943d-897d290f881f) | Text row: title, 2-line description, small meta chips, one action at row end | Bordered cards, multi-select, bulk bar |
| Hiring posts | [Mercor, Explore opportunities](https://mobbin.com/screens/dd6e9729-c401-4aa8-b1a0-214a6a942ee8) | A small neutral label on every opportunity row | Split detail pane; pay chips (Eve cannot know pay, AC 1.4) |
| Hiring posts | [Cofounder, Gather prospects](https://mobbin.com/screens/08e66bb0-ee01-4dbf-8b2d-f4595c2735ad) | "Sourced, not verified, review first" framing for found leads | Chat-driven layout |
| (r2) Permitted-use dialog | Eve's own EPIC-0005 `VerifyAlertSourceDialog` (built, design-reviewed in EPIC-0005 run `epic-0005-g`) | Same fields, rules, N-7 layout and Record/Update entry pair as Stack posts, so a Candidate meets one dialog for one kind of record | A new dialog, or showing the basis on the page. No new Mobbin search: the pattern is already built and approved in this product |

### Screen blueprints

#### Frame: Stack posts page with two views

- `AppShell title={C-SP-PAGE-TITLE}`, column `max-w-[1120px] px-4 lg:px-6`.
- Under the title block: `Tabs variant="line"` (`TabsList` full width, `justify-start`, `overflow-x-auto`, as `/postings`), 24px, then the active panel's `SectionStack` in its `TabsContent`.
- Stack posts panel: the EPIC-0005 page, same sections and behaviour.
- **One filled button per view.** Hiring view: Check this job's submit is the only filled button; Add feed (`C-HP-FEED-ADD`) and row-panel submits are outline (D9). Reason: in this view the Candidate comes to get a real job checked; feed registration is one-off setup. The Stack posts view keeps Add feed filled. This is per view and deliberate.
- Phase 2 alone (D3): the Hiring panel holds only Check this job.

```
┌───────────────────────────────────────┐
│ Stack posts                           │ C-SP-PAGE-TITLE
│ Stack posts   Hiring                  │ C-HP-VIEW-STACK, C-HP-VIEW-HIRING
│               ‾‾‾‾‾‾                  │ line tab, active
│ ───────────────────────────────────── │
```

At 1280 the tabs sit left-aligned under the title; nothing else changes.

#### B1. Hiring search links (`#hiring-search-links`) — Phase 1

- **Goal**: open a past-week LinkedIn or Google search for hiring posts that fit one Role family.
- **Primary action**: none filled; links are links.
- **Reading order**:
  1. `C-HP-LINKS-TITLE` (h2); action `C-HP-LINKS-EDIT`.
  2. Hint `SectionNote` (`Info`): `C-HP-HINT` + `C-HP-HINT-LINK`. First child, so it shows above every link at 375 and 1280 (AC 1.4).
  3. `C-HP-FAMILY-LABEL` + select, or `C-HP-FAMILY-SINGLE`.
  4. Facts: `C-HP-TITLES-LABEL`/`-VALUE`; `C-HP-HINTS-LABEL`/`-VALUE`.
  5. `C-HP-ANYTECH-NOTE` when both lists are empty.
  6. Group rows (`ul`, hairlines): `C-SP-GROUP-N`, `C-SP-GROUP-LABEL` or `C-HP-GROUP-ANY`, `C-HP-LINK-LI`, `C-HP-LINK-G`, `C-HP-ALERTQ-TOGGLE` → panel.
  7. Or the no-family empty state.
- **Disclosure**: the Alerts query per group, collapsed. Operators never appear in labels.
- **Wireframe, 375px** (r1: deck copy):

```
┌───────────────────────────────────────┐
│ Hiring search links                   │ C-HP-LINKS-TITLE
│                   Change job criteria │ C-HP-LINKS-EDIT (ghost; built Section header action, drawn on its own line only for width)
│ ┌ ⓘ ────────────────────────────────┐ │ C-HP-HINT (SectionNote, Info)
│ │ Search hints for LinkedIn and     │ │
│ │ Google. Results will include      │ │
│ │ posts that don't fit. Eve can't   │ │
│ │ check pay, hours or sponsorship   │ │
│ │ from a search or post.            │ │
│ │ Paste job links in Check this job │ │ C-HP-HINT-LINK → #check-this-job
│ └───────────────────────────────────┘ │
│ Role family                           │ C-HP-FAMILY-LABEL
│ [ Frontend                       ▾ ]  │ NativeSelect, full width <640
│ Job titles   "frontend engineer",     │ C-HP-TITLES-LABEL / -VALUE
│              "frontend developer",    │
│              "front-end engineer"     │
│ Plus any of  remote, relocation,      │ C-HP-HINTS-LABEL / -VALUE
│              visa sponsorship         │
│ ───────────────────────────────────── │
│ GROUP 1 OF 2                          │ C-SP-GROUP-N
│ React, TypeScript, Next.js, NestJS    │ C-SP-GROUP-LABEL (groups of 4, D4)
│ [LinkedIn posts ↗] [Google posts ↗]   │ C-HP-LINK-LI, C-HP-LINK-G
│ ▸ Google Alerts query                 │ C-HP-ALERTQ-TOGGLE
│ ───────────────────────────────────── │
│ GROUP 2 OF 2                          │
│ Playwright, AWS                       │
│ [LinkedIn posts ↗] [Google posts ↗]   │
│ ▾ Google Alerts query                 │
│ Create an alert with this query, set  │ C-HP-ALERTQ-HOWTO-FEEDS (Phase 3;
│ "Deliver to" to "RSS feed", then      │ before Phase 3: C-HP-ALERTQ-HOWTO,
│ paste the feed URL under Hiring Alert │ which ends after "RSS feed".)
│ feeds.                                │ "Hiring Alert feeds" links #hiring-alert-feeds
│ Open Google Alerts ↗                  │ C-SP-ALERTQ-OPEN
│ HIRING QUERY                 [⧉ Copy] │ C-HP-ALERTQ-LABEL, C-SP-COPY
│ ┌───────────────────────────────────┐ │
│ │ site:linkedin.com/posts ("we're   │ │ mono 12.5px, select-all,
│ │ hiring" OR "we are hiring" OR …)  │ │ overflow-wrap:anywhere
│ │ ("frontend engineer" OR …) …      │ │
│ └───────────────────────────────────┘ │
└───────────────────────────────────────┘
```

- **Wireframe, 1280px** (from lg the picker (`w-64`) and the fact list share a row; group rows use the EPIC-0005 md grid, label column `minmax(0,20rem)` + links column; the query block spans the row):

```
Hiring search links                                                         Change job criteria
┌ ⓘ Search hints for LinkedIn and Google. Results will include posts that don't fit. Eve can't ┐
│   check pay, hours or sponsorship from a search or post. Paste job links in Check this job   │
└──────────────────────────────────────────────────────────────────────────────────────────────┘
Role family                     Job titles   "frontend engineer", "frontend developer", "front-end engineer"
[ Frontend             ▾ ]      Plus any of  remote, relocation, visa sponsorship
───────────────────────────────────────────────────────────────────────────────────────────────
GROUP 1 OF 2
React, TypeScript, Next.js, NestJS     [LinkedIn posts ↗] [Google posts ↗]
                                       ▸ Google Alerts query
───────────────────────────────────────────────────────────────────────────────────────────────
```

One eligible family: the select is replaced by the static line `Role family: Frontend` (`C-HP-FAMILY-SINGLE`).

No technologies (AC 3.3), 375px:

```
│ ┌ ⓘ ────────────────────────────────┐ │ C-HP-ANYTECH-NOTE
│ │ No frameworks or technologies     │ │
│ │ saved, so these links match any   │ │
│ │ technology.                       │ │
│ │ Add job criteria                  │ │ C-HP-ANYTECH-NOTE-LINK
│ └───────────────────────────────────┘ │
│ Any technology                        │ C-HP-GROUP-ANY
│ [LinkedIn posts ↗] [Google posts ↗]   │
│ ▸ Google Alerts query                 │
```

No family with phrases (AC 3.7), 375px (from sm the `QuietEmpty` is a row: icon, text, action). Check this job below it shows `C-HP-CHECK-HELP-SOLO`:

```
┌───────────────────────────────────────┐
│ Hiring search links                   │
│ ┌───────────────────────────────────┐ │
│ │ (💼)                              │ │ BriefcaseBusiness
│ │ No role family to search for      │ │ C-HP-NOFAMILY-TITLE
│ │ Hiring searches need job titles,  │ │ C-HP-NOFAMILY-BODY
│ │ and Other has none. Choose        │ │
│ │ another role family in your job   │ │
│ │ criteria.                         │ │
│ │ [ Choose role families ]          │ │ C-HP-NOFAMILY-ACTION (outline)
│ └───────────────────────────────────┘ │
└───────────────────────────────────────┘
```

(r1: wireframe strings are deck copy. If the deck changes, the deck wins.)

#### B2. Check this job (`#check-this-job`) — Phase 2

- **Goal**: have Eve check a real job found through a hiring post.
- **Primary action**: `C-HP-CHECK-SUBMIT`, filled (the view's one primary, D9).
- **Reading order**: `C-HP-CHECK-TITLE`; `C-HP-CHECK-HELP` or `C-HP-CHECK-HELP-SOLO` (H4 step 1); field + submit; then one of: field error, LinkedIn warning (`C-HP-LI-WARN`, `C-HP-LI-WARN-SEND`), result line (`C-HP-CHECK-CREATED` + status badge + `C-HP-CHECK-VIEW`), or `C-LINK-2` + "View it"; pause help line when shown.
- **Disclosure**: none. Rules and pauses are explained where they already live (posting detail, pause banner).
- **Width**: form column `max-w-xl`, as `AddJobLink`, at every width.
- **Text budget exception** (r1): `C-HP-CHECK-HELP-SOLO` is 31 words against the 25-word body budget. Reason: with no hint note on screen it alone carries AC 5.1 (application link, not the LinkedIn post link; usual rules) and the AC 1.4 caveat (PRD r1). Each clause is required; the 25-word fallback drops the post-link contrast that AC 5.1 names. (r2, measured on the approved builds) The built `Section` description is 13px and caps its measure at about 60ch (≈ 490px), so `C-HP-CHECK-HELP-SOLO` renders in 4 lines at 375px and 3 at 1280px, and `C-HP-CHECK-HELP` in 3 lines at 375px and 2 at 1280px. At 1280 the description ends about 86px short of the field's right edge. That follows the built primitive and matches `AddJobLink` on `/postings`. In Phase 2 alone the field sits at y ≈ 325 at 375 × 667, and in the no-family state at y ≈ 624, both above the fold.
- **Wireframe line breaks below are illustrative.** The counts above govern.
- **Wireframe, 375px, idle, hint on screen** (`C-HP-CHECK-HELP`):

```
┌───────────────────────────────────────┐
│ Check this job                        │ C-HP-CHECK-TITLE
│ Paste the employer's application link │ C-HP-CHECK-HELP
│ from the post, not the LinkedIn post  │
│ link. Eve checks that job with your   │
│ usual rules.                          │
│ ┌───────────────────────────────────┐ │
│ │ 🔗 https://          [Check link] │ │ C-HP-CHECK-SUBMIT (filled)
│ └───────────────────────────────────┘ │
└───────────────────────────────────────┘
```

- **Wireframe, 375px, idle, no hint on screen** (Phase 2 alone, or no-family state; `C-HP-CHECK-HELP-SOLO`):

```
┌───────────────────────────────────────┐
│ Stack posts                           │ C-SP-PAGE-TITLE
│ Stack posts   Hiring                  │ tabs
│ ───────────────────────────────────── │
│ Check this job                        │ C-HP-CHECK-TITLE
│ Eve can't check pay, hours or         │ C-HP-CHECK-HELP-SOLO
│ sponsorship in a LinkedIn post. Paste │ (r2: renders 4 lines at 375; 13px
│ the employer's application link from  │ muted like every section description)
│ the post, not the post link. Eve      │
│ checks that job with your usual       │
│ rules.                                │
│ ┌───────────────────────────────────┐ │
│ │ 🔗 https://          [Check link] │ │ C-HP-CHECK-SUBMIT (filled)
│ └───────────────────────────────────┘ │
└───────────────────────────────────────┘
```

1280px, SOLO (r2): three lines in the ≈ 490px description measure, above the 576px field:

```
Check this job
Eve can't check pay, hours or sponsorship in a LinkedIn post.
Paste the employer's application link from the post, not the
post link. Eve checks that job with your usual rules.
[🔗 https://                                              ][Check link]
```

LinkedIn warning:

```
│ ┌───────────────────────────────────┐ │
│ │ 🔗 https://www.linkedin.com/posts…│ │ value kept, not aria-invalid
│ │                      [Check link] │ │
│ └───────────────────────────────────┘ │
│ ┌ ⚠ ────────────────────────────────┐ │ C-HP-LI-WARN
│ │ Eve can't read LinkedIn, so this  │ │ (Alert default, TriangleAlert)
│ │ link will be saved as not         │ │
│ │ supported. Paste the employer's   │ │
│ │ application link if the post has  │ │
│ │ one.                              │ │
│ │ [ Save it anyway ]                │ │ C-HP-LI-WARN-SEND (outline sm)
│ └───────────────────────────────────┘ │
```

Created:

```
│ ┌───────────────────────────────────┐ │
│ │ 🔗 https://          [Check link] │ │ cleared
│ └───────────────────────────────────┘ │
│ Job Posting saved. (◌ Checking)       │ C-HP-CHECK-CREATED, PostingStatusBadge
│ View it                               │ C-HP-CHECK-VIEW (wraps at 375; one line from sm)
```

- **1280px**: same; the column stays 576px wide at the left of the content column.

#### B3. Hiring Alert feeds (`#hiring-alert-feeds`) — Phase 3

- **Goal**: let Eve collect hiring posts from the Candidate's Google Alerts feeds.
- **Primary action**: none filled; `C-HP-FEED-ADD` is outline (Frame rule, D9).
- **Reading order** (r2): `C-HP-FEEDS-SEC-TITLE`; `C-HP-FEEDS-DESC`; `C-HP-PAUSED` when paused; then one of:
  - not recorded: panel with `C-HP-VERIFY-MISSING-TITLE`, `C-HP-VERIFY-MISSING-BODY`, `C-HP-VERIFY-MISSING-ACTION`;
  - recorded: `C-HP-VERIFY-DONE` + `C-HP-VERIFY-UPDATE`, then `C-HP-FEEDS-TITLE` + `C-HP-FEEDS-COUNT`, `C-SP-FEEDS-CHANGE-HELP`, rows or `C-HP-FEEDS-NONE`, form.
  Same for every Candidate (D12); no role variant.
- **Disclosure**: query strings live in Hiring search links; `C-HP-FEED-URL-HELP` points there. (r2) The basis lives in the H6b dialog, opened by Update; the page shows only the date.
- **Wireframe, 375px, not recorded** (r2; every Candidate). Text in `{braces}` in this block, the recorded block and the dialog block is placeholder wording for slots the deck has not written yet. The deck wins.

```
┌───────────────────────────────────────┐
│ Hiring Alert feeds                    │ C-HP-FEEDS-SEC-TITLE
│ Eve reads these feeds at 02:00,       │ C-HP-FEEDS-DESC
│ 08:00, 14:00 and 20:00 WAT and never  │
│ opens LinkedIn. They're separate from │
│ the Alert feeds under Stack posts.    │
│ ┌───────────────────────────────────┐ │
│ │ (🛡?)                              │ │ ShieldQuestionMark
│ │ {Not recorded title}              │ │ C-HP-VERIFY-MISSING-TITLE (r2, ≤ 6 words)
│ │ {You haven't recorded your own    │ │ C-HP-VERIFY-MISSING-BODY (r2, ≤ 25 words:
│ │ check that reading your Google    │ │  your own check, why it is needed,
│ │ Alerts feeds is permitted. Links  │ │  links and Check this job still work)
│ │ and Check this job still work.}   │ │
│ │ [ {Record permitted use} ]        │ │ C-HP-VERIFY-MISSING-ACTION (outline button → H6b, empty)
│ └───────────────────────────────────┘ │
└───────────────────────────────────────┘
```

From sm the panel is a `QuietEmpty` row: icon, text, button on the right.

- **Wireframe, 375px, recorded, at the limit** (r2):

```
┌───────────────────────────────────────┐
│ Hiring Alert feeds                    │
│ Eve reads these feeds at 02:00, …     │
│ 🛡✓ {Permitted use recorded 21 Oct     │ C-HP-VERIFY-DONE ({date} from verifiedOn;
│ 2026}                     [ Update ]  │  no "shared with Stack posts")
│                                       │ C-HP-VERIFY-UPDATE (outline sm → H6b, pre-filled;
│                                       │  wraps under the text when the line is full)
│ ───────────────────────────────────── │
│ Your feeds                   10 of 10 │ C-HP-FEEDS-TITLE, C-HP-FEEDS-COUNT
│ ⓘ To change a feed's URL, remove it   │ C-SP-FEEDS-CHANGE-HELP (reuse)
│ and add the new one.                  │
│ ───────────────────────────────────── │
│ Frontend hiring           [🗑 Remove] │ FeedRow
│ …482913                               │
│ 🕓 Last read 24 Oct 2026, 14:00 WAT   │
│ ───────────────────────────────────── │
│ … 9 more rows                         │
│ ───────────────────────────────────── │
│ Feed URL                              │
│ [ https://www.google.com/alerts/fe… ] │
│ (!) The limit is 10 Hiring Alert      │ C-HP-FEED-ERR-LIMIT
│ feeds. Remove one to add another.     │
│ The RSS link from your Google alert.  │ C-HP-FEED-URL-HELP
│ The queries are in Hiring search      │
│ links.                                │
│ Label (optional)                      │
│ [                                   ] │
│ Shown in the list and email.          │ C-SP-FEED-LABEL-HELP (reuse)
│ [             Add feed              ] │ C-HP-FEED-ADD (outline, full width <640)
└───────────────────────────────────────┘
```

Recorded, no feeds: in place of rows, `None yet. Create an alert from a query in Hiring search links.` (`C-HP-FEEDS-NONE`).

- **Wireframe, 375px, H6b dialog, updating** (r2; EPIC-0005 dialog with `OverlayHeader`; N-7 layout):

```
┌───────────────────────────────────────┐
│ {Hiring feeds permitted use}     [×]  │ C-HP-VERIFY-DIALOG-TITLE (≤ 6 words), close "Close" (sr)
│ ───────────────────────────────────── │ divider
│ {This record is yours and covers only │ C-HP-VERIFY-DIALOG-HELP (r2, ≤ 25 words)
│ your Hiring Alert feeds. Eve reads    │
│ them only after you record it.}       │
│ Verification date (Required)          │ C-SP-VERIFY-DATE-LABEL (reuse)
│ [ 2026-10-21                     📅 ] │ pre-filled; max today WAT
│ Basis for permitted use (Required)    │ C-SP-VERIFY-BASIS-LABEL (reuse)
│ ┌───────────────────────────────────┐ │
│ │ Reviewed Google Alerts help and   │ │ pre-filled; grows to 192px, then scrolls
│ │ terms on 21 Oct 2026…             │ │
│ └───────────────────────────────────┘ │
│ What you checked and where, … 84 of 500│ C-SP-VERIFY-BASIS-HELP, -COUNT (reuse)
│ ───────────────────────────────────── │
│              [ Cancel ] [{Save}]      │ C-SP-CANCEL; C-HP-VERIFY-SUBMIT (filled)
└───────────────────────────────────────┘
```

Record (from the not-recorded panel) is the same dialog with today's date and an empty basis. At 1280 the dialog is `sm:max-w-lg`, centred; nothing else changes.

- **1280px**: as EPIC-0005 B2 at 1280: rows in a three-column grid; URL, Label and Add on one row; the recorded line and Update on one line, Update right after the text (not pushed to the far edge, so the pair reads together); the not-recorded panel as a `QuietEmpty` row with the Record button at the end.

#### B4. Hiring posts (`#hiring-posts`) — Phase 3

- **Goal**: choose which hiring post to follow up, knowing Eve has not checked it.
- **Primary action**: none filled; per-row `C-HP-ROW-CHECK` (outline).
- **Reading order**: `C-HP-POSTS-TITLE`; `C-HP-POSTS-DESC`; rows (title + kind + `C-HP-NOTCHECKED`; snippet; meta; `C-HP-ROW-CHECK`; panel when open); pagination; or an empty state.
- **Row line exception** (budget 3, approved D8): at 375 a row reaches title 2 (badges on its first line) + snippet 2 + meta 1–2 + action 1 = up to 7 lines; at 1280 the action moves to the right column, so 4–5. Reason: AC 7.4 requires title, date, technologies, a 2-line snippet at 375px, source and the not-checked label, and AC 8.1 the row action. Clamps cap each part.
- **(r3) Clamps, below 1024px, Hiring rows:**

  | Part | Clamp | What gives way |
  |---|---|---|
  | Title link + badge group | one row, `flex-nowrap`; title `line-clamp-2` | The title wraps beside the badges and ends in "…" at 2 lines. Badges never wrap or shrink |
  | Snippet | `line-clamp-2` | End of the snippet |
  | Meta (`p[data-slot="row-meta"]`) | `line-clamp-2`, 24px leading | **The end of the source label only** ("from Frontend hiring in Lagos, Nair…"). Date and chips come first and are never cut by this clamp |
  | Action | own line | — |

  The meta clamp is applied by `HiringPostList` through `parts.meta` (`max-lg:line-clamp-2`). The shared `StackPostRowBody` markup is unchanged and Stack posts rows are unaffected. The full source text stays in the DOM (screen readers read it whole) and is shown in full in "Your feeds". No `aria-label`, no `title` tooltip, no string shortening in code.
- **Wireframe, 375px**:

```
┌───────────────────────────────────────┐
│ Hiring posts                          │ C-HP-POSTS-TITLE
│ LinkedIn posts and articles from your │ C-HP-POSTS-DESC
│ Hiring Alert feeds, newest first. Eve │
│ hasn't vetted them. To check a job    │
│ from one, use Check this job.         │
│ ───────────────────────────────────── │
│ We're hiring a Senior  (◻ Post)       │ title link, clamp 2; r3: badges on the
│ Frontend Engineer (r…↗ (⬚ Not vetted) │ title's first line, C-SP-KIND-POST, C-HP-NOTCHECKED
│ Join our team building React and      │ snippet, clamp 2
│ TypeScript tools for logistics…       │
│ 📅 Posted 24 Oct 2026 · (React)       │ C-SP-POSTED, chips
│ (TypeScript) ⌁ from Frontend hiring i…│ C-SP-SOURCE; r3 meta clamp 2: only the
│                                       │ source label's end is cut (60-ch label)
│ [☑ Check this job]                    │ C-HP-ROW-CHECK (outline sm)
│ ───────────────────────────────────── │
│ Now hiring: tech       (◻ Post)       │
│ lead ↗                 (⬚ Not vetted) │
│ …                                     │
│ [☑ Check this job]          expanded  │
│ ┌───────────────────────────────────┐ │ panel, SectionNote inset
│ │ Paste the employer's application  │ │ C-HP-ROW-HELP
│ │ link from this post. Eve doesn't  │ │
│ │ open the post.                    │ │
│ │ [🔗 https://        ][Check link] │ │ outline submit
│ │                          [Close]  │ │ C-HP-ROW-CLOSE (ghost)
│ └───────────────────────────────────┘ │
│ ───────────────────────────────────── │
│ Page 1 of 3                           │ C-SP-PAGE-STATUS (totalCount/totalPages)
│ [‹ Previous]            [Next ›]      │
└───────────────────────────────────────┘
```

- **Wireframe, 1280px** (row grid `minmax(0,1fr) auto`; action top-aligned on the right; an open panel spans both columns under the row, field column `max-w-xl`):

```
Hiring posts
LinkedIn posts and articles from your Hiring Alert feeds, newest first. Eve hasn't vetted them.
To check a job from one, use Check this job.
───────────────────────────────────────────────────────────────────────────────────────────────
We're hiring a Senior Frontend Engineer (remote, EU) ↗ (◻ Post) (⬚ Not vetted)  [☑ Check this job]
Join our team building React and TypeScript tools for logistics teams across…
📅 Posted 24 Oct 2026 · (React) (TypeScript) · ⌁ from Frontend hiring
───────────────────────────────────────────────────────────────────────────────────────────────
Page 1 of 3                                                             [‹ Previous] [Next ›]
```

Empty, feeds registered:

```
│ ┌───────────────────────────────────┐ │
│ │ (🕓)                              │ │ Clock
│ │ No Hiring posts yet               │ │ C-HP-POSTS-EMPTY-WAITING-TITLE
│ │ Eve reads your Hiring Alert feeds │ │ C-HP-POSTS-EMPTY-WAITING-BODY
│ │ at 02:00, 08:00, 14:00 and 20:00  │ │
│ │ WAT and keeps only LinkedIn posts │ │
│ │ and articles.                     │ │
│ └───────────────────────────────────┘ │
```

Empty, not recorded (r2, `ShieldQuestionMark`): `C-HP-POSTS-EMPTY-UNVERIFIED-TITLE` / `-BODY` (the Candidate's own check isn't recorded; Eve reads no Hiring Alert feeds until then; links still work) / ghost link `C-HP-POSTS-EMPTY-UNVERIFIED-ACTION` → `#hiring-alert-feeds`. Deck text to be rewritten (r2); the r1 title "…after permitted use is recorded" is passive and leaves out who records it.

Empty, verified, no feeds (`Rss`): `No Hiring Alert feeds yet` / `Create an alert from a hiring query, then add its feed URL under Hiring Alert feeds.` / link `Go to hiring queries` → `#hiring-search-links`.

#### B5. Daily summary email: hiring parts of the Stack posts section

Existing block model and the EPIC-0005 label-plus-inline-links block; no new email kind or schedule (AC 4.1). One column, 600px; HTML and text carry the same content.

```
Stack posts                                          existing heading
… existing search links (EPIC-0005) …
Hiring search links                                  p (plain, r2 CR-P1-02)  C-HP-EMAIL-LINKS-TITLE
Past-week search hints for Frontend roles. Some      p            C-HP-EMAIL-LINKS-INTRO {family}
results won't fit, and Eve can't check pay, hours
or sponsorship from them.
React, TypeScript, Next.js, NestJS                   group label  C-SP-GROUP-LABEL / C-HP-GROUP-ANY
LinkedIn posts · Google posts                        inline links C-HP-LINK-LI, C-HP-LINK-G
Playwright, AWS
LinkedIn posts · Google posts
Searches for your other role families                link → {base}/stack-posts?view=hiring  C-HP-EMAIL-OTHER
… existing new posts and failed feeds (EPIC-0005) …
New Hiring posts: 12                                 p            C-HP-EMAIL-POSTS-TITLE
We're hiring a Senior Frontend Engineer…             link → canonical URL
Posted 24 Oct 2026 · React, TypeScript · Not vetted  line         C-HP-EMAIL-POST-META (C-HP-NOTCHECKED)
… up to 10, newest first, no snippet
2 more on the Hiring view                            link → {base}/stack-posts?view=hiring#hiring-posts  C-HP-EMAIL-MORE
Failing Hiring Alert feeds                           p            C-HP-EMAIL-FAIL-TITLE
Frontend hiring (…482913): Not a feed                line         C-HP-EMAIL-FAIL-LINE (C-SP-FAIL-*)
```

| Condition | Part shows | AC |
|---|---|---|
| No target family with phrases | `C-HP-EMAIL-NOFAMILY` + link `C-HP-EMAIL-NOFAMILY-LINK` → `{base}/settings#job-criteria`, instead of intro and groups | 4.2 |
| Exactly one eligible family | `C-HP-EMAIL-OTHER` omitted | 4.1 |
| Both technology lists empty | One group labelled `C-HP-GROUP-ANY` | 3.3 |
| (r2) The summary Candidate has no Hiring feed record of their own | Hiring links part only; no hiring posts part, no hiring count. The shared EPIC-0005 record neither adds nor removes it; another Candidate's record has no effect | 9.1, 9.2 |
| Own record, 0 new hiring posts | `C-HP-EMAIL-NONE-NEW` | 9.1 |
| More than 10 new | 10 posts, then `C-HP-EMAIL-MORE` with the remaining count | 9.1 |
| No failing hiring feed | failures part omitted | 9.1 |
| Empty title | reuse `C-SP-UNTITLED-POST` / `-ARTICLE` | 7.1 |

- The family named is the first target family with phrases in EPIC-0006 order (D6).
- No query strings in email (AC 4.1). LinkedIn and Google links carry `target="_blank" rel="noopener noreferrer"`.
- Titles, labels and reasons go through `untrusted()` and caps. Failing feeds show name and mask, never the URL.
- Part titles (`C-HP-EMAIL-LINKS-TITLE`, `C-HP-EMAIL-POSTS-TITLE`, `C-HP-EMAIL-FAIL-TITLE`) are plain `p` blocks, like the built EPIC-0005 titles in the section (r2, CR-P1-02: accepted as built; no strong variant).
- Plain-text summary line adds `C-HP-EMAIL-SUMMARY-COUNT` after the Stack posts count, only when the summary Candidate has their own record (AC 9.2); the text part's last line (`C-SP-EMAIL-TEXT-SUMMARY`) matches it.

### Screen and component inventory

| Screen/Component | Purpose | Key elements | Reuse |
|---|---|---|---|
| `StackPostsPage` (edit) | Page with two views | `Tabs variant="line"`, two `TabsContent`, `view`/`family`/`page` params | Extended; Stack posts panel unchanged |
| View tabs | Switch views | `TabsList`, `TabsTrigger` | Reused (`/postings` pattern) |
| `HiringSearchLinksSection` (new, `components/stack-search-links`) | Phase 1 links | `Section`, hint `SectionNote`, picker, fact `dl`, group rows, `QuietEmpty` | New |
| Search group row, query block, `CopyButton` | One group | label, `ExternalButton`s, `Collapsible`, mono block, Copy | Reused by extraction from `SearchLinksSection` (takes a list of links and of queries: EPIC-0005 3 + 2, Hiring 2 + 1). No visual change to Stack posts |
| Role family picker | One family | `FieldLabel`, `NativeSelect`, or static line | Reused (`NativeSelect`, `roleFamilyLabel`) |
| Search-hint statement | AC 1.4 | `SectionNote` + `Info` + in-page link | Reused (`SectionNote`) |
| `PasteJobLinkForm` (extracted from `AddJobLink`) | Shared paste field and outcomes | `InputGroup`, `FieldError`, existing-posting line, help line, `usePasteJobLink` | Reused by extraction. `AddJobLink` = `Section` + this form with today's title and help, so Home and `/postings` render unchanged. Options: help text, LinkedIn warning (off by default), created result line (off by default), submit variant |
| LinkedIn warning panel | D7 | `Alert` default, `TriangleAlert`, outline button | New composition of built parts |
| Created result line | AC 5.3 | text, `PostingStatusBadge`, `Link` | New composition; badge reused |
| `CheckThisJobSection` (new, `features/paste-job-link`) | Phase 2 | `Section` + `PasteJobLinkForm` | New, thin |
| `HiringAlertFeedsSection` (new, `features/manage-alert-feeds`) | Phase 3 setup | description, pause note, verification state, rows, form | New section; `FeedRow`, `RegisterFeedForm`, `ConfirmDialog` reused, parametrised by feed kind, copy and submit variant |
| Not-recorded panel (r2) | AC 6.3, 6.6 | `QuietEmpty` + outline Record button; same for every Candidate | Reused (`QuietEmpty`) |
| Recorded line (r2) | AC 6.3, 6.6 | `ShieldCheck` + text + outline `sm` Update button | New, one line |
| `VerifyAlertSourceDialog` (r2) | Record or update the Hiring check (H6b) | `OverlayHeader` title + close, divider; help line; date `Input`; basis `Textarea` + counter; `FieldError`s; `Alert`; footer | Reused from EPIC-0005, parametrised by `list` (copy + mutation only). `OverlayHeader` replaces the bare `DialogHeader` for both lists. N-7 layout unchanged |
| `HiringPostList` (new, `components/stack-post-list`) | Phase 3 list | row parts + not-checked badge + action + panel | New; Frontend adds `badges` and `action` slots to the built row rather than copying it |
| Not-vetted badge ("Not vetted") | AC 7.4 | `Badge outline` + `MessageSquareDashed` | New use; differs in words and icon from EPIC-0006 "Not checked yet" (`CircleDotDashed`) and `TechnologiesNotCheckedBadge` |
| Row Check panel | AC 8.1 | inset fill, helper, `PasteJobLinkForm`, Close | New composition |
| Pagination | Paging | `StackPostPagination` with `view=hiring` | Reused |
| `ConfirmDialog` | Remove hiring feed | (r3) alert dialog: centred title and body, alert, Cancel + destructive confirm; no close button, no `OverlayHeader` | Reused as built (EPIC-0005, same as Stack posts) |
| `HiringSkeleton` (`page-skeletons`) | Loading | per shipped section | New; reuses `SearchLinksBodySkeleton`, `AlertFeedsBodySkeleton`, `PostsBodySkeleton` shapes |
| Section load error | Query failure | `LoadErrorAlert` per section | Reused |
| Email parts | Daily summary | p, label-plus-inline-links, link, lines | Reused blocks |

No new `shared/ui` primitive, token, colour or typeface. Counts: reused as built 10 (`Tabs`, `NativeSelect`, `SectionNote`, `QuietEmpty`, `PostingStatusBadge`, `StackPostPagination`, `ConfirmDialog` (r3: without `OverlayHeader`), `LoadErrorAlert`, `ExternalButton`, email blocks); reused by extraction or parametrisation 6 (search group row with `CopyButton`, `PasteJobLinkForm`, `FeedRow`, `RegisterFeedForm`, Stack post row, r2 `VerifyAlertSourceDialog`); new compositions 10 (`HiringSearchLinksSection`, `CheckThisJobSection`, LinkedIn warning, created result line, `HiringAlertFeedsSection`, recorded line with Update, `HiringPostList`, not-checked badge, row Check panel, `HiringSkeleton`).

Icons (Lucide 1.58, each confirmed in the installed exports): reused `Info`, `ExternalLink`, `ChevronDown`, `Copy`, `Check`, `CircleAlert`, `CirclePause`, `ShieldQuestionMark`, `ShieldCheck`, `CircleX`, `Clock`, `Rss`, `CalendarDays`, `MessageSquare`, `FileText`, `Trash2`, `Link2`, `ChevronLeft`, `ChevronRight`; new here `BriefcaseBusiness`, `TriangleAlert`, `MessageSquareDashed`, `ClipboardCheck`. Rule as EPIC-0005: icons on status, empty states and row-repeating facts and actions; none on section titles, labels or helpers. All `aria-hidden`.

### Feedback matrix

| Event | Pattern | Tone | Weight | Icon | Copy slot ID | Recovery action |
|---|---|---|---|---|---|---|
| Hiring view loading | skeleton per section | neutral | — | — | — | wait |
| A section fails to load | alert panel in that section | destructive | strong | `CircleAlert` | reuse C-ERR-1 | Try again |
| Family switched | groups re-render; polite live text | neutral | plain | — | C-HP-LIVE-FAMILY | — |
| No family with phrases | empty state | neutral | plain | `BriefcaseBusiness` | C-HP-NOFAMILY-* | Choose role families |
| No technologies | note + one any-technology group | neutral | plain | `Info` | C-HP-ANYTECH-NOTE, C-HP-GROUP-ANY | Add job criteria |
| No hint terms | hint fact omitted | — | — | — | — | — |
| Query copied | label swap + polite text | success | plain | `Check` | C-SP-COPIED, C-HP-LIVE-COPIED | — |
| Copy refused | inline under block, text selected | destructive | strong | `CircleAlert` | reuse C-SP-COPY-ERR | Ctrl/Cmd+C |
| Paste empty | inline field error, focus | destructive | strong | `CircleAlert` | reuse C-VAL-LINK-1 | paste a link |
| Paste invalid | inline field error, focus | destructive | strong | `CircleAlert` | reuse C-VAL-LINK-2 | fix the link |
| Paste linkedin.com host | inline warning panel, not sent | warning | outline | `TriangleAlert` | C-HP-LI-WARN | paste the application link, or Save it anyway (C-HP-LI-WARN-SEND) |
| Paste sending | spinner, read-only | neutral | outline | spinner | reuse "Checking…" | wait |
| Paste: new posting | toast + result line with status and link | success | plain | toast; status badge | reuse C-LINK-1 (C-LINK-5 to 7 where built); C-HP-CHECK-CREATED, C-HP-CHECK-VIEW | View it |
| Paste: already stored | inline line + link | neutral | plain | — | reuse C-LINK-2 | View it |
| Paste: 5xx, network, other refusal | toast, input kept | destructive | strong | toast | reuse C-ERR-2 | try again |
| Paste during a pause | help line + toast variants | neutral | outline | — | reuse C-LINK-5 to 7, 9, 9a | — |
| (r2) Own check not recorded (every Candidate) | empty state (feeds and posts) | neutral | plain | `ShieldQuestionMark` | C-HP-VERIFY-MISSING-TITLE, C-HP-VERIFY-MISSING-BODY, C-HP-VERIFY-MISSING-ACTION; C-HP-POSTS-EMPTY-UNVERIFIED-TITLE, -BODY, -ACTION | Record permitted use (opens H6b) / posts link to #hiring-alert-feeds |
| (r2) Own check recorded | plain line + outline Update | success | plain | `ShieldCheck` | C-HP-VERIFY-DONE, C-HP-VERIFY-UPDATE | Update (opens H6b pre-filled) |
| (r2) Dialog opened | dialog, focus to the date field | neutral | — | — | C-HP-VERIFY-DIALOG-TITLE, C-HP-VERIFY-DIALOG-HELP | Cancel |
| (r2) Date missing / not a real date | inline under date, focus, all errors at once | destructive | strong | `CircleAlert` | reuse C-SP-VERIFY-DATE-ERR | fix date |
| (r2) Date after today WAT | inline under date, focus | destructive | strong | `CircleAlert` | reuse C-SP-VERIFY-DATE-FUTURE | fix date |
| (r2) Basis blank / hidden characters / over 500 | inline under basis; counter in destructive text when over | destructive | strong | `CircleAlert` | reuse C-SP-VERIFY-BASIS-ERR / -ERR-CHARS / -LONG | enter / retype / shorten |
| (r2) Saving | spinner, inputs read-only, `aria-busy` | neutral | outline | spinner | reuse C-SP-SAVING | wait |
| (r2) Saved (record or update) | toast; dialog closes; section re-reads | success | plain | toast | C-HP-VERIFY-SAVED | — |
| (r2) Save other 4xx | alert in dialog, input kept | destructive | strong | `CircleAlert` | reuse C-SP-ERR-API | act, resubmit |
| (r2) Save 5xx / network / 4xx without message | alert in dialog, input kept | destructive | strong | `CircleAlert` | C-HP-VERIFY-ERR-NET | resubmit |
| (r2) Register `409 alert_feeds_not_verified` (stale page) | form alert; list refetches | destructive | strong | `CircleAlert` | reuse C-SP-ERR-API | Record permitted use, once the panel returns |
| Global pause | note | neutral | outline | `CirclePause` | C-HP-PAUSED | Resume in the banner |
| 11th hiring feed | inline under URL | destructive | strong | `CircleAlert` | C-HP-FEED-ERR-LIMIT | remove one |
| Wrong URL format | inline, focus | destructive | strong | `CircleAlert` | reuse C-SP-FEED-URL-ERR-FORMAT | paste the RSS link |
| Duplicate in hiring list | inline | destructive | strong | `CircleAlert` | reuse C-SP-FEED-URL-ERR-DUP | — |
| Already a Stack posts feed (hiring form) | inline under URL, focus | destructive | strong | `CircleAlert` | C-HP-FEED-ERR-OTHER-LIST | remove it under Stack posts |
| Already a Hiring Alert feed (Stack posts form, H6a) | inline under URL, focus | destructive | strong | `CircleAlert` | C-SP-FEED-ERR-OTHER-LIST | remove it from the Hiring view |
| Label characters / length | inline under label | destructive | strong | `CircleAlert` | reuse C-SP-FEED-LABEL-ERR-CHARS / -LONG | retype / shorten |
| Registration fetch running | spinner, read-only | neutral | outline | spinner | reuse C-SP-FEED-CHECKING | wait |
| Fetch refused, 6 reasons | inline under URL, focus | destructive | strong | `CircleAlert` | reuse C-SP-FEED-ERR-* | per reason |
| Register 503 lock timeout | form alert | destructive | strong | `CircleAlert` | reuse C-SP-FEED-ERR-BUSY | press Add again |
| Register other 4xx | form alert | destructive | strong | `CircleAlert` | reuse C-SP-ERR-API | act, retry |
| Register 5xx / network | form alert | destructive | strong | `CircleAlert` | C-HP-FEED-ERR-NET (r1) | retry |
| Hiring feed added | toast; row appears | success | plain | toast | C-HP-FEED-ADDED | — |
| Feed reading / failing | line / badge + reason | neutral / destructive | plain / strong | `Clock` / `CircleX` | reuse C-SP-FEED-LASTREAD, C-SP-FEED-FAILING, C-SP-FAIL-* | check the alert in Google |
| Remove requested | confirmation dialog | destructive | strong | — | C-HP-REMOVE-TITLE, C-HP-REMOVE-BODY | Cancel |
| Hiring feed removed | toast; row leaves | success | plain | toast | C-HP-REMOVE-DONE | — |
| Remove failed | alert in dialog | destructive | strong | `CircleAlert` | reuse C-SP-ERR-API / C-HP-REMOVE-ERR-NET (r1) | retry |
| Every Hiring post | status label "Not vetted" | neutral | outline | `MessageSquareDashed` | C-HP-NOTCHECKED | Check this job |
| Row panel opened | inline disclosure, focus to field | neutral | — | — | C-HP-ROW-HELP | — |
| Row panel outcomes | as the paste rows above, inside the panel | — | — | — | same | same |
| Posts empty: no feeds / waiting | empty state | neutral | plain | `Rss` / `Clock` | C-HP-POSTS-EMPTY-NOFEEDS-*, -WAITING-* | go to hiring queries / — |
| Page change | old rows `aria-busy`, focus to heading | neutral | — | — | reuse C-SP-PAGE-STATUS | — |
| 401 | redirect to sign-in | — | — | — | reuse C-AUTH-2 | sign in |

Error routing: EPIC-0004 r1, as EPIC-0005 (400 with field → field; other 4xx message verbatim; 5xx, network or 4xx without message → the fixed retry slot; 5xx text never shown). The paste form keeps its existing routing, so both paste forms behave the same (AC 5.6).

### Status map

| Status | Weight | Tone | Icon | Why this weight |
|---|---|---|---|---|
| Hiring post not vetted | outline | neutral | `MessageSquareDashed` | On every row; a caveat, not a failure. Outline rather than plain so it is not overlooked (PRD risk "false sense of vetting"). Dashed glyph reads "not verified" and differs from EPIC-0006 `CircleDotDashed` |
| LinkedIn link warning | outline | warning | `TriangleAlert` | Probably the wrong link, but allowed (D7); nothing fails, so not destructive |
| (r2) Own check not recorded (Hiring view) | plain | neutral | `ShieldQuestionMark` | The Candidate acts themselves, but the step is optional setup: Hiring search links and Check this job work without it, and nothing has failed. The Record button carries the call to act; a strong label would shout at every Candidate who never wants feeds. Same weight as r1. EPIC-0005 uses an outline badge in its verification row; here the panel's title and icon carry the state, so no badge is added |
| Own check recorded | plain | success | `ShieldCheck` | Settled fact; Update is a quiet outline button beside it |
| Hiring feed reading / failing / paused | as EPIC-0005 | | | Same feed model |
| Posting status after paste | per `PostingStatusBadge` | | | Existing posting statuses |
| Kind (Post / Article) | plain | neutral outline | `MessageSquare` / `FileText` | Classification (reuse) |

### Copy slots

**Copywriter runs: yes** (r2: needs `copy-deck.r2.md` for the rows listed under "r2 copy slot changes"). The "Deck copy" column quotes `copy-deck.r1.md`; if the two differ the deck wins. r2 has 100 `C-HP-*` rows: r1's 93, minus `C-HP-VERIFY-MISSING-BODY-OPERATOR`, plus 8 new. Rows marked *(r2, deck to write)* have no deck text yet; rows marked *(r2, deck to rewrite)* have r1 text that breaks D12 or D14 and must change. One Stack posts slot follows the table.

Budgets are in words unless "ch" (characters). `{}` are variables. Last column: PRD AC; Gherkin file (HV `hiring-view`, HSL `hiring-search-links`, CTJ `check-this-job`, HAF `hiring-alert-feeds`, HP `hiring-posts`, DSH `daily-summary-hiring`) where the deck cites a scenario. Hard rule from AC 7.4: `C-HP-NOTCHECKED` must not reuse EPIC-0006's "Not checked yet" wording, nor the "Not checked" technologies badge.

**Display rules owned here:** exactly one of `C-HP-CHECK-HELP` and `C-HP-CHECK-HELP-SOLO` renders (H4 step 1). (r2) `verification === null` → `C-HP-VERIFY-MISSING-TITLE`, `-BODY`, `-ACTION`; otherwise `C-HP-VERIFY-DONE` + `C-HP-VERIFY-UPDATE`. Same for every Candidate; nothing is chosen by role (H6 steps 3 and 4). No Hiring view string may name the Operator, "the person who runs your Eve", an admin, or a shared record, or imply that anyone else confirms, approves or validates the Candidate's feeds (D12, AC 6.3, SA-6).

| ID | Screen/Component | Situation | Condition | Intent | Budget | Deck copy | PRD AC; Gherkin |
|---|---|---|---|---|---|---|---|
| C-HP-VIEW-STACK | View tab | always | — | Names the practitioner view, matching the page name | 2 / 16 ch | Stack posts | 1.1; HV |
| C-HP-VIEW-HIRING | View tab | always | — | Names the hiring view | 1 / 12 ch | Hiring | 1.1; — |
| C-HP-VIEWS-SR | Tablist name | always | — | What the tabs switch between | 3 | Stack posts views | 1.3; — |
| C-HP-DOC-TITLE | Document title | `view=hiring` | — | Hiring view of Stack posts, distinct in browser tabs | 4 / 32 ch | Hiring · Stack posts | 1.1; — |
| C-HP-LINKS-TITLE | Section h2 | Phase 1 | — | Hiring search links | 3 | Hiring search links | 1.2; DSH, HSL |
| C-HP-LINKS-EDIT | Section action | ≥ 1 family | — | Go to Job criteria; same words as C-SP-LINKS-EDIT | 3 / 20 ch | Change job criteria | 3.8; — |
| C-HP-HINT | Hint note | ≥ 1 family | — | Search hints for LinkedIn and Google; results include posts that don't fit; Eve can't check pay, hours or sponsorship from a search or post | 25 | Search hints for LinkedIn and Google. Results will include posts that don't fit. Eve can't check pay, hours or sponsorship from a search or post. | 1.4; HV |
| C-HP-HINT-LINK | Link ending the hint | Phase 2 shipped | — | Jumps to Check this job; names that section exactly | 7 (r1: over 6 to name the section exactly) | Paste job links in Check this job | 1.4; HV |
| C-HP-FAMILY-LABEL | Select label | ≥ 2 families | — | Role family | 2 | Role family | 2.2; HSL |
| C-HP-FAMILY-SINGLE | Static line | 1 family | {family} | Names the one family searched | 5 | Role family: {family} | 2.2; — |
| C-HP-LIVE-FAMILY | Live region | family changed | {family} | Links now search for {family} roles | 7 | Links now search for {family} roles. | 1.3; — |
| C-HP-TITLES-LABEL | Fact label | ≥ 1 family | — | Job titles the search looks for | 2 / 14 ch | Job titles | 2.1; — |
| C-HP-TITLES-VALUE | Fact value | ≥ 1 family | {phrases} | Fixed form: the family's phrases, each quoted, joined by ", "; nothing added | — | {phrases} | 2.1; HSL |
| C-HP-HINTS-LABEL | Fact label | ≥ 1 hint term | — | The search also asks for any one of these words | 3 / 14 ch | Plus any of | 2.5; — |
| C-HP-HINTS-VALUE | Fact value | ≥ 1 hint term | {terms} | Fixed form: hint terms in AC 2.5 order, joined by ", " | — | {terms} | 2.5; HSL |
| C-HP-GROUP-ANY | Group label (page, email) | both lists empty | — | This group has no technology filter | 2 | Any technology | 3.3; DSH, HP, HSL |
| C-HP-ANYTECH-NOTE | Note | both lists empty | — | No frameworks or technologies saved, so links match any stack | 15 | No frameworks or technologies saved, so these links match any technology. | 3.3; HP, HSL |
| C-HP-ANYTECH-NOTE-LINK | Note link | both lists empty | — | Add job criteria | 3 | Add job criteria | 3.3; — |
| C-HP-LINK-LI | Link (page, email) | per group | — | LinkedIn post search | 2 | LinkedIn posts | 3.4, 4.1; HSL |
| C-HP-LINK-G | Link (page, email) | per group | — | Google search of LinkedIn posts | 2 | Google posts | 3.5, 4.1; HSL |
| C-HP-LINK-LI-SR | Accessible name | per group | {family}, {group} | LinkedIn search + family + group + reuse C-SP-NEWTAB | 14 | LinkedIn posts for {family} roles, {group label} (opens in a new tab) | 1.3; HV |
| C-HP-LINK-G-SR | Accessible name | per group | {family}, {group} | Google search + family + group + reuse C-SP-NEWTAB | 14 | Google posts for {family} roles, {group label} (opens in a new tab) | 1.3; — |
| C-HP-ALERTQ-TOGGLE | Disclosure | per group | — | Google Alerts query (one query) | 3 | Google Alerts query | 3.6; HSL |
| C-HP-ALERTQ-TOGGLE-SR | Accessible name | per group | {group} | Adds the group so toggles differ | 8 | Google Alerts query for {group label} | 1.3; — |
| C-HP-ALERTQ-HOWTO | Disclosure body | before Phase 3 | — | Create an alert with this query and set "Deliver to" to "RSS feed". Keep Google's UI terms exact; promise nothing about Eve reading it | 20 | Create an alert with this query and set "Deliver to" to "RSS feed". | 3.6; HSL |
| C-HP-ALERTQ-HOWTO-FEEDS | Disclosure body | Phase 3 shipped | — | As above, then add its feed URL under "Hiring Alert feeds" (exact section name, linked) | 25 | Create an alert with this query, set "Deliver to" to "RSS feed", then paste the feed URL under Hiring Alert feeds. | 3.6; HSL |
| C-HP-ALERTQ-LABEL | Block label | expanded | — | Hiring query | 2 | Hiring query | 3.6; — |
| C-HP-ALERTQ-BLOCK-SR | Block `aria-label` | expanded | {group} | Hiring query for {group} | 6 | Hiring query for {group label} | 1.3; — |
| C-HP-COPY-SR | Copy accessible name | per block | {group} | Copy hiring query for {group} | 8 | Copy hiring query for {group label} | 1.3; HV |
| C-HP-LIVE-COPIED | Live region | after copy | — | Hiring query copied | 4 | Hiring query copied. | 1.3; HV |
| C-HP-NOFAMILY-TITLE | Empty state | no family with phrases | — | No role family Eve can search for | 8 | No role family to search for | 3.7; HSL |
| C-HP-NOFAMILY-BODY | Empty state | same | — | Why: Other has no job titles; choose another target family in Job criteria | 18 | Hiring searches need job titles, and Other has none. Choose another role family in your job criteria. | 3.7; — |
| C-HP-NOFAMILY-ACTION | Empty link | same | — | Choose role families | 3 | Choose role families | 3.7; HSL |
| C-HP-CHECK-TITLE | Section h2 | Phase 2 | — | Check this job (PRD name; keep it, the row action matches) | 4 | Check this job | 5.1; CTJ |
| C-HP-CHECK-HELP | Description | Phase 2 | `C-HP-HINT` rendered | Paste the employer's application link from the post, not the LinkedIn post link; Eve checks that job with your usual rules | 25 | Paste the employer's application link from the post, not the LinkedIn post link. Eve checks that job with your usual rules. | 5.1; CTJ, HP |
| C-HP-CHECK-HELP-SOLO | Description, same place as C-HP-CHECK-HELP | Phase 2 shipped | `C-HP-HINT` not rendered: Phase 1 not shipped, no-family state, links loading or failed | AC 5.1 instruction plus the AC 1.4 caveat (no pay, hours or sponsorship check from a post); nothing about search hints | 31 (r1 exception: carries AC 5.1 and AC 1.4 alone; see B2) | Eve can't check pay, hours or sponsorship in a LinkedIn post. Paste the employer's application link from the post, not the post link. Eve checks that job with your usual rules. | 1.4 (PRD r1), 5.1; CTJ, HV |
| C-HP-CHECK-URL-LABEL | sr-only label | field | — | Application link | 2 | Application link | 1.3; HV |
| C-HP-CHECK-SUBMIT | Filled button | idle | — | Built "Check link" (alias) | built | Check link | 5.1; CTJ |
| C-HP-CHECK-PENDING | Button | sending | — | Built "Checking…" (alias) | built | Checking… | 5.3; — |
| C-HP-CHECK-CREATED | Result line | `created: true` | — | A Job Posting was saved; its current status follows as a badge; no promise of eligibility | 5 | Job Posting saved. | 5.3; CTJ |
| C-HP-CHECK-VIEW | Result link | `created: true` | — | Open the posting's detail page; same words as the C-LINK-2 link | 2 | View it | 5.3; — |
| C-HP-LI-WARN | Warning panel | linkedin.com host, unconfirmed | — | Eve can't read LinkedIn, so this link will be saved as not supported; paste the employer's application link if the post has one | 25 | Eve can't read LinkedIn, so this link will be saved as not supported. Paste the employer's application link if the post has one. | 5.5; CTJ |
| C-HP-LI-WARN-SEND | Outline button | warning shown | — | Go ahead and save this link; says what happens (saved, not checked) | 3 | Save it anyway | 5.5; CTJ |
| C-HP-FEEDS-SEC-TITLE | Section h2 | Phase 3 | — | Hiring Alert feeds (glossary term, exact) | fixed | Hiring Alert feeds | 6.1; HAF |
| C-HP-FEEDS-DESC | Description | Phase 3 | — | Eve reads these feeds at 02:00, 08:00, 14:00 and 20:00 WAT, never visits LinkedIn, and keeps them apart from Stack posts feeds | 25 | Eve reads these feeds at 02:00, 08:00, 14:00 and 20:00 WAT and never opens LinkedIn. They're separate from the Alert feeds under Stack posts. | 6.1, 6.4; HAF |
| C-HP-PAUSED | Note | global pause | — | Scheduled reads are paused; adding a feed still works; reads restart after automation resumes (an invitee can't resume it) | 22 | Scheduled reads are paused. You can still add feeds. Reads restart at the next scheduled time after automation resumes. | 6.4; HAF |
| C-HP-VERIFY-MISSING-TITLE | Empty state title | `verification === null` | every Candidate | (r2) The Candidate's Hiring Alert feeds wait on one step they take themselves. May keep the r1 text if the Copywriter judges it still true; must not imply someone else enables them | 6 | Hiring Alert feeds aren't available yet *(r2, deck to confirm or rewrite)* | 6.3; HAF |
| C-HP-VERIFY-MISSING-BODY | Empty state body | same | every Candidate | (r2) Second person: you haven't recorded your own check that reading your Google Alerts feeds is permitted; Eve reads them only after you do; Hiring search links and Check this job work without it. Names no one else, no shared record | 25 | *(r2, deck to rewrite; r1 text named "the person who runs your Eve")* | 6.3; HAF |
| C-HP-VERIFY-MISSING-ACTION | Outline button | same | every Candidate | (r2) Opens the dialog to record the check. Verb first; says what is recorded (e.g. "Record permitted use"). Now a button, not a link | 4 / 24 ch | *(r2, deck to rewrite; r1 "Record it under Stack posts" linked away)* | 6.6; HAF |
| C-HP-VERIFY-DONE | Plain line | recorded | {date} | (r2) Permitted use recorded {date} (WAT, from `verifiedOn`). Must not say "shared with Stack posts" or name anyone; one fact only | 6 | *(r2, deck to rewrite; r1 "Permitted use recorded {date}, shared with Stack posts")* | 6.3, 6.6; HAF |
| C-HP-VERIFY-UPDATE | Outline `sm` button, after C-HP-VERIFY-DONE | recorded | — | (r2) Opens the dialog pre-filled to change the date or basis. Short; may be "Update" alone because the line before it names the record | 2 / 16 ch | *(r2, deck to write)* | 6.6; HAF |
| C-HP-VERIFY-UPDATE-SR | Accessible name of C-HP-VERIFY-UPDATE | recorded | — | (r2) Names what is updated, so the button reads alone (e.g. "Update permitted use for Hiring Alert feeds") | 8 | *(r2, deck to write)* | 1.3, 6.6; — |
| C-HP-VERIFY-DIALOG-TITLE | `OverlayHeader` title | dialog open (record and update) | — | (r2) Names the record and the list it covers; distinct from Stack posts' C-SP-VERIFY-DIALOG-TITLE ("Verify Google Alerts feeds") so the two dialogs differ. Same title for record and update | 6 | *(r2, deck to write)* | 6.6; HAF |
| C-HP-VERIFY-DIALOG-HELP | Dialog body, first line | dialog open | — | (r2) This record is the Candidate's own and covers only their Hiring Alert feeds; Eve reads them only after it is saved. Names no one; no legal advice | 25 | *(r2, deck to write)* | 6.3, 6.6; — |
| C-HP-VERIFY-SUBMIT | Dialog filled submit | idle | — | (r2) Save the check; same for record and update | 3 / 20 ch | *(r2, deck to write; may equal "Save verification" if the Copywriter keeps the EPIC-0005 term)* | 6.6; HAF |
| C-HP-VERIFY-SAVED | Toast | save succeeded | — | (r2) The check is saved; Hiring Alert feeds can now be added (first record) or the record changed (update). One text for both is fine; never shows the basis | 6 | *(r2, deck to write)* | 1.3, 6.6; HAF |
| C-HP-VERIFY-ERR-NET | Dialog alert | save 5xx, network, 4xx without message | — | (r2) Couldn't save the check; nothing changed; try again. C-ERR-2 form, as C-SP-VERIFY-ERR-NET but without the Stack posts word "verification" if the deck renames the record | 12 / 70 ch | *(r2, deck to write)* | 6.6; — |
| C-HP-FEEDS-TITLE | Subsection h3 | verified | — | Your feeds ("feed" alone inside its section) | 2 | Your feeds | 6.1; — |
| C-HP-FEEDS-COUNT | Counter | verified | {n} | "{n} of 10" | 3 | {n} of 10 | 6.2; HAF |
| C-HP-FEEDS-NONE | Line | verified, 0 feeds | — | None yet; create an alert from a query in Hiring search links | 12 | None yet. Create an alert from a query in Hiring search links. | 7.5; — |
| C-HP-FEED-URL-HELP | Helper | form | — | The RSS link from the Candidate's Google alert; the queries are in Hiring search links | 15 | The RSS link from your Google alert. The queries are in Hiring search links. | 6.1; — |
| C-HP-FEED-ADD | Outline button | form idle | — | Add feed (outline, D9) | 2 | Add feed | 6.1; HAF |
| C-HP-FEED-ERR-LIMIT | Field error | 11th feed | — | Names the limit of 10 Hiring Alert feeds; remove one to add another | 14 | The limit is 10 Hiring Alert feeds. Remove one to add another. | 6.2; HAF |
| C-HP-FEED-ERR-OTHER-LIST | Field error | URL is a Stack posts Alert feed | — | Already an Alert feed under Stack posts (name that list); remove it there to add it here | 18 | This feed is already an Alert feed under Stack posts. Remove it there to add it here. | 6.1; HAF |
| C-HP-FEED-FALLBACK-NAME | Row name, post source, email | no label | — | Fixed: "Hiring Alert feed"; mask follows as its own element | fixed | Hiring Alert feed | 6.4; HAF |
| C-HP-FEED-ADDED | Toast | success | — | Hiring Alert feed added; never the URL or label | 4 | Hiring Alert feed added. | 1.3; HAF, HP, HV |
| C-HP-FEED-ERR-NET | Form alert | register 5xx, network, 4xx without message | hiring endpoint | Couldn't add the Hiring Alert feed; nothing saved; try again (replaces reused C-SP-FEED-ERR-NET here) | 12 / 70 ch | Couldn't add the Hiring Alert feed. Nothing was saved. Try again. *(deck to add, see Blockers)* | 6.1; — |
| C-HP-REMOVE-TITLE | Confirm title | open | — | Remove this Hiring Alert feed? | 6 | Remove this Hiring Alert feed? | 6.4; — |
| C-HP-REMOVE-BODY | Confirm body | open | {name}, {mask} | Names the feed; Eve stops reading it now; its posts stay until they age out; re-adding needs the RSS link from Google Alerts | 25 | Eve stops reading {name} {mask} now. Its posts stay until they age out. Adding it back needs its RSS link from Google Alerts. | 6.4; HAF |
| C-HP-REMOVE-DONE | Toast | success | — | Hiring Alert feed removed | 4 | Hiring Alert feed removed. | 1.3; HAF, HP, HV |
| C-HP-REMOVE-ERR-NET | Dialog alert | remove 5xx, network, 4xx without message | hiring endpoint | Couldn't remove the Hiring Alert feed; Eve still reads it; try again (replaces reused C-SP-REMOVE-ERR-NET here) | 12 / 70 ch | Couldn't remove the Hiring Alert feed. Eve still reads it. Try again. *(deck to add, see Blockers)* | 6.4; — |
| C-HP-POSTS-TITLE | Section h2 | Phase 3 | — | Hiring posts (glossary term, exact) | fixed | Hiring posts | 7.4; DSH, HP |
| C-HP-POSTS-DESC | Description | ≥ 1 post | — | LinkedIn posts and articles from your Hiring Alert feeds, newest first; Eve hasn't vetted them; use Check this job to check one | 25 | LinkedIn posts and articles from your Hiring Alert feeds, newest first. Eve hasn't vetted them. To check a job from one, use Check this job. | 7.4; HP |
| C-HP-NOTCHECKED | Row badge, email meta | every Hiring post | — | Eve has not vetted this post against any rule. Must not be "Not checked yet", "Not checked" or "Unchecked" | 2 / 16 ch | Not vetted | 7.4, 9.1; DSH, HP |
| C-HP-ROW-CHECK | Row button | every row | — | Check this job (same words as the section) | 3 | Check this job | 8.1; CTJ |
| C-HP-ROW-CHECK-SR | Accessible name | every row | {title} | Check this job from {title} (untitled → reuse C-SP-UNTITLED-*) | 10 | Check this job from {title} | 1.3; HV |
| C-HP-ROW-HELP | Panel helper | panel open | — | Paste the employer's application link from this post; Eve doesn't open the post | 15 | Paste the employer's application link from this post. Eve doesn't open the post. | 8.1; CTJ |
| C-HP-ROW-URL-LABEL | sr-only label | panel open | {title} | Application link for {title} | 6 | Application link for {title} | 1.3; — |
| C-HP-ROW-CLOSE | Ghost button | panel open | — | Close | 1 | Close | 8.1; — |
| C-HP-PAGE-NAV-SR | `nav` label | > 1 page | — | Hiring posts pages | 3 | Hiring posts pages | 1.3; — |
| C-HP-POSTS-EMPTY-UNVERIFIED-TITLE | Empty | own check not recorded | — | (r2) Hiring posts start after you record your permitted-use check (second person, names no one else) | 8 | *(r2, deck to rewrite; r1 "Hiring posts start after permitted use is recorded" is passive)* | 7.5; HP |
| C-HP-POSTS-EMPTY-UNVERIFIED-BODY | Empty | same | — | (r2) Until then Eve reads none of your Hiring Alert feeds; Hiring search links still work. The record step lives in Hiring Alert feeds | 15 | *(r2, deck to confirm or rewrite; r1 "Until then, Eve reads no Hiring Alert feeds. Hiring search links still work.")* | 7.5; HP |
| C-HP-POSTS-EMPTY-UNVERIFIED-ACTION | Ghost link → `#hiring-alert-feeds` | same | — | (r2) Go to where the check is recorded; names the section ("Go to Hiring Alert feeds") | 5 | *(r2, deck to write)* | 6.6, 7.5; HP |
| C-HP-POSTS-EMPTY-NOFEEDS-TITLE | Empty | verified, 0 feeds, 0 posts | — | No Hiring Alert feeds yet | 6 | No Hiring Alert feeds yet | 7.5; HP |
| C-HP-POSTS-EMPTY-NOFEEDS-BODY | Empty | same | — | Create an alert from a hiring query, then add its feed URL under Hiring Alert feeds | 18 | Create an alert from a hiring query, then add its feed URL under Hiring Alert feeds. | 7.5; — |
| C-HP-POSTS-EMPTY-NOFEEDS-ACTION | Empty link | same | — | Go to hiring queries | 4 | Go to hiring queries | 3.6, 7.5; — |
| C-HP-POSTS-EMPTY-WAITING-TITLE | Empty | feeds, 0 posts | — | No Hiring posts yet | 5 | No Hiring posts yet | 7.5; HP |
| C-HP-POSTS-EMPTY-WAITING-BODY | Empty | same | — | Eve reads your Hiring Alert feeds at 02:00, 08:00, 14:00 and 20:00 WAT and keeps only LinkedIn posts and articles | 20 | Eve reads your Hiring Alert feeds at 02:00, 08:00, 14:00 and 20:00 WAT and keeps only LinkedIn posts and articles. | 7.5; — |
| C-HP-EMAIL-LINKS-TITLE | Email p (plain, r2 CR-P1-02) | summary | — | Hiring search links | 3 | Hiring search links | 4.1; DSH |
| C-HP-EMAIL-LINKS-INTRO | Email p | ≥ 1 family | {family} | Names the family; search hints only; Eve can't check pay, hours or sponsorship | 20 | Past-week search hints for {family} roles. Some results won't fit, and Eve can't check pay, hours or sponsorship from them. | 4.1, 1.4; DSH |
| C-HP-EMAIL-OTHER | Email link | ≥ 2 families | — | Searches for the Candidate's other role families, on the Hiring view | 6 | Searches for your other role families | 4.1; DSH, HP |
| C-HP-EMAIL-NOFAMILY | Email p | no family with phrases | — | Same meaning as C-HP-NOFAMILY-BODY | 18 | Hiring searches need job titles, and Other has none. Choose another role family in your job criteria. | 4.2; DSH, HP |
| C-HP-EMAIL-NOFAMILY-LINK | Email link | same | — | Choose role families | 3 | Choose role families | 4.2; — |
| C-HP-EMAIL-POSTS-TITLE | Email p | own record, ≥ 1 new | {n} | "New Hiring posts: {n}", {n} = all new; matches built C-SP-EMAIL-NEW-TITLE | 4 | New Hiring posts: {n} | 9.1; DSH |
| C-HP-EMAIL-POST-META | Email line | per post | {date}, {techs} | "Posted {date} · {techs} · " + C-HP-NOTCHECKED; Found form when no date; date only when no tech | — | Posted {date} · {techs} · Not vetted | 9.1; DSH |
| C-HP-EMAIL-MORE | Email link | > 10 new | {n} | "{n} more on the Hiring view" | 8 | {n} more on the Hiring view | 9.1; DSH |
| C-HP-EMAIL-NONE-NEW | Email p | own record, 0 new | — | No new Hiring posts; no time phrase | 5 | No new Hiring posts. | 9.1; DSH, HP |
| C-HP-EMAIL-FAIL-TITLE | Email p | ≥ 1 failing | — | Failing Hiring Alert feeds (form of C-SP-EMAIL-FAIL-TITLE) | 5 | Failing Hiring Alert feeds | 9.1; DSH |
| C-HP-EMAIL-FAIL-LINE | Email line | per failing feed | {name}, {mask}, {reason} | "{name} ({mask}): {reason}" with reuse C-SP-FAIL-* | — | {name} ({mask}): {reason} | 9.1; — |
| C-HP-EMAIL-SUMMARY-COUNT | Plain-text summary | own record | {n} | "{n} new Hiring posts" (n = 1 singular; 0 shown) after the Stack posts count; omitted without the summary Candidate's own record | 4 | {n} new Hiring posts | 9.2; DSH |

**Stack posts view slot (r1, H6a):**

| ID | Screen/Component | Situation | Condition | Intent | Budget | Deck copy | PRD AC; Gherkin |
|---|---|---|---|---|---|---|---|
| C-SP-FEED-ERR-OTHER-LIST | Stack posts Alert feeds form, field error under Feed URL | `400 url/in_other_list` from `POST /v1/stack-posts/alert-feeds` | server only | Already a Hiring Alert feed (name that list); remove it from the Hiring view to add it here. Same position, role and focus as C-SP-FEED-URL-ERR-DUP | 18 | This feed is already a Hiring Alert feed. Remove it from the Hiring view to add it here. | 6.1; HAF |

#### r2 copy slot changes (for the Copywriter)

Phase 3 only; Phases 1 and 2 have no copy change. Every row must follow D12: no Operator, no "the person who runs your Eve", no shared record, nobody else confirming or validating.

| Change | Key | What the deck needs |
|---|---|---|
| Removed | C-HP-VERIFY-MISSING-BODY-OPERATOR | Delete the row; no role variant exists |
| Rewrite | C-HP-VERIFY-MISSING-BODY | Second person, the Candidate's own check; links and Check this job still work |
| Rewrite | C-HP-VERIFY-MISSING-ACTION | Button text that opens the dialog (was a link to Stack posts) |
| Rewrite | C-HP-VERIFY-DONE | "…recorded {date}" without "shared with Stack posts" |
| Rewrite | C-HP-POSTS-EMPTY-UNVERIFIED-TITLE | Second person, active: the Candidate records it |
| Confirm or rewrite | C-HP-VERIFY-MISSING-TITLE, C-HP-POSTS-EMPTY-UNVERIFIED-BODY | Keep r1 text only if it reads true for a Candidate who acts alone |
| New | C-HP-VERIFY-UPDATE, C-HP-VERIFY-UPDATE-SR | Update button and its accessible name |
| New | C-HP-VERIFY-DIALOG-TITLE, C-HP-VERIFY-DIALOG-HELP | Dialog title (≤ 6 words) and one help line (≤ 25 words) |
| New | C-HP-VERIFY-SUBMIT, C-HP-VERIFY-SAVED, C-HP-VERIFY-ERR-NET | Submit, success toast, network error |
| New | C-HP-POSTS-EMPTY-UNVERIFIED-ACTION | Link from the posts empty state to Hiring Alert feeds |
| Reused, unchanged | C-SP-VERIFY-DATE-LABEL, C-SP-VERIFY-BASIS-LABEL, C-SP-VERIFY-BASIS-HELP, C-SP-VERIFY-BASIS-COUNT, C-SP-VERIFY-DATE-ERR, C-SP-VERIFY-DATE-FUTURE, C-SP-VERIFY-BASIS-ERR, C-SP-VERIFY-BASIS-ERR-CHARS, C-SP-VERIFY-BASIS-LONG, C-SP-SAVING, C-SP-CANCEL, "(Required)", "Close" | None of these names a list. If the Copywriter finds one wrong for the Hiring dialog, add a C-HP twin rather than editing the C-SP row |
| Glossary | "permitted use", "the person who runs your Eve" | "permitted use" in the Hiring view means the Candidate's own record for Hiring Alert feeds; "the person who runs your Eve" is no longer used in the Hiring view |
| Accessibility text | "Verification states" | Drop the `canRecordVerification` note; every Candidate gets the Record or Update control |

The Stack posts verification copy (`C-SP-VERIFY-*`) is unchanged (D15).

`C-DATA-1` (privacy retention, SA-3) is an existing string with new deck text and no layout change; this spec places nothing new for it.

**Reused keys (text unchanged, no Copywriter work):** `C-SP-PAGE-TITLE`, `C-SP-NEWTAB`, `C-SP-GROUP-N`, `C-SP-GROUP-LABEL`, `C-SP-ALERTQ-OPEN`, `C-SP-COPY`, `C-SP-COPIED`, `C-SP-COPY-ERR`, `C-SP-FEEDS-CHANGE-HELP`, `C-SP-FEED-URL-LABEL`, `C-SP-FEED-URL-PLACEHOLDER`, `C-SP-FEED-LABEL-LABEL`, `C-SP-OPTIONAL`, `C-SP-FEED-LABEL-HELP`, `C-SP-FEED-CHECKING`, `C-SP-FEED-URL-ERR-FORMAT`, `C-SP-FEED-URL-ERR-DUP`, `C-SP-FEED-LABEL-ERR-CHARS`, `C-SP-FEED-LABEL-ERR-LONG`, `C-SP-FEED-ERR-*` (6 reasons, BUSY), `C-SP-ERR-API`, `C-SP-FEED-MASKED`, `C-SP-FEED-LASTREAD`, `C-SP-FEED-FAILING`, `C-SP-FEED-FAIL-REASON`, `C-SP-FAIL-*`, `C-SP-FEED-REMOVE`, `C-SP-FEED-REMOVE-SR`, `C-SP-REMOVE-CONFIRM`, `C-SP-CANCEL`, (r2) `C-SP-VERIFY-DATE-LABEL`, `C-SP-VERIFY-BASIS-LABEL`, `C-SP-VERIFY-BASIS-HELP`, `C-SP-VERIFY-BASIS-COUNT`, `C-SP-VERIFY-DATE-ERR`, `C-SP-VERIFY-DATE-FUTURE`, `C-SP-VERIFY-BASIS-ERR`, `C-SP-VERIFY-BASIS-ERR-CHARS`, `C-SP-VERIFY-BASIS-LONG`, `C-SP-SAVING`, `C-SP-KIND-POST`, `C-SP-KIND-ARTICLE`, `C-SP-UNTITLED-POST`, `C-SP-UNTITLED-ARTICLE`, `C-SP-POSTED`, `C-SP-FOUND`, `C-SP-TECH-SR`, `C-SP-TECH-MORE`, `C-SP-NO-TECH`, `C-SP-SOURCE`, `C-SP-SOURCE-REMOVED`, `C-SP-PAGE-PREV`, `C-SP-PAGE-NEXT`, `C-SP-PAGE-STATUS`, `C-SP-EMAIL-TEXT-SUMMARY`, `C-VAL-LINK-1`, `C-VAL-LINK-2`, `C-LINK-1`, `C-LINK-2` (+ "View it"), `C-LINK-5` to `C-LINK-7`, `C-LINK-9`, `C-LINK-9a`, `C-ERR-1`, `C-ERR-2`, `C-AUTH-2`, EPIC-0006 Role family labels and posting status badges. r1: `C-SP-FEED-ERR-NET` and `C-SP-REMOVE-ERR-NET` are no longer reused in the Hiring view (replaced by the two `C-HP-*-ERR-NET` rows); the Stack posts view keeps them.

### Interaction patterns

- **Loading.** Each Hiring section has its own query, skeleton and `LoadErrorAlert`; a slow posts query never hides the links or the paste field. Check this job needs no data and renders at once, with `C-HP-CHECK-HELP-SOLO` until the hint note renders (H4 step 1). The family picker renders with the links (both come from the same settings queries).
- **Empty.** First run for a typical Candidate: links with hints; Check this job ready; (r2) Hiring Alert feeds show the not-recorded panel with Record until the Candidate records their own check; posts empty to match, linking to it. Each empty state names one next step or says none is needed. No filters, so no zero-results state.
- **URL state.** `view` push; `family` replace; `page` push (links). Changing view drops `family` and `page`. Reload keeps all three.
- **Motion.** Tabs: built indicator, no panel animation (instant swap; content height differs a lot). Disclosure and row panel: height + opacity 180ms `cubic-bezier(0.25,1,0.5,1)`; chevron rotates with the disclosure. LinkedIn warning and result line: opacity 150ms in, none out. Feed rows: EPIC-0005 values. Button press and toasts: built. All off under reduced motion.
- **Real-time.** None. Refresh on load or window focus. (r2) Saving the permitted-use check invalidates hiring feeds and Hiring posts. Adding or removing a hiring feed invalidates hiring feeds and Hiring posts; a paste invalidates job postings (existing).
- **(r2) Permitted-use dialog motion.** Built `Dialog` open and close; the panel swap after the first save (panel → recorded line and form) is instant, with focus moved to Feed URL, because the content height changes a lot.
- **Destructive confirmation.** Remove hiring feed only (the URL cannot be shown again). Paste needs no confirmation; the LinkedIn warning is a one-step "Save it anyway", not a dialog, because the result is harmless and visible (PRD risk).
- **Unsaved input.** Switching views, families or pages discards a typed paste value without a prompt, as in Settings.

### Style decisions

**Per DESIGN.md.** No new tokens, colours, typefaces or `shared/ui` primitives. Hairline sections; rows not cards; one filled button per view; icon-plus-text badges; mono 12.5px for queries and masks; WAT dates with tabular figures; warning tone only on the LinkedIn panel icon (`--warning-text`), on the default muted `Alert` fill.

### Worst-case data

| Component | Long text | Empty | Huge count | Missing field | Behaviour |
|---|---|---|---|---|---|
| Tabs | — | — | 2 tabs | unknown `view` | Stack posts selected; list scrolls horizontally if ever wider than 375 |
| Family select | "Solutions and customer engineering" (34 ch) | only Other → empty state | 12 families with phrases | stale `family=other` or removed family | Native select truncates in the closed control, full text in the list; stale value → first family |
| Titles fact | 3 phrases, ~60 ch | — | — | — | Wraps under its label; `dl` grid label column `auto` |
| Hints fact | 3 terms | no Job Preferences → row omitted | — | — | Wraps |
| Group label | 8 × 40-char terms | both lists empty → "any technology" group | 40 terms → 5 groups (or 10 at group size 4, D4) | — | Wraps fully; never truncated; 10 groups stay rows with hairlines |
| Terms `C#`, `C++`, `CI/CD` | — | — | — | — | Shown as entered; the builder encodes |
| Hiring query block | ~600 ch | — | — | — | Wraps inside the block; no horizontal scroll |
| Paste field | 2,048-ch URL | empty → C-VAL-LINK-1 | — | — | Input scrolls horizontally inside the field (native); warning and errors wrap |
| LinkedIn host detection | `https://LinkedIn.com/…`, `uk.linkedin.com`, `linkedin.com.evil.io` | — | — | — | Case-insensitive; host equals `linkedin.com` or ends with `.linkedin.com`; `linkedin.com.evil.io` gets no warning |
| Created result line | long status label | — | — | posting without status | Wraps; falls back to the link alone |
| (r2) Permitted-use record | basis 500 ch, unbroken or emoji | none → not-recorded panel | — | date missing (never: both required) | The page shows only the date. In the dialog the basis grows to 192px then scrolls; `overflow-wrap:anywhere`; title and actions pinned (N-7) |
| Hiring feed name | 60 ch unbroken | no label → "Hiring Alert feed" + mask | 10 feeds | — | As EPIC-0005 feed row |
| Hiring post title | 300 ch, emoji, RTL | empty → C-SP-UNTITLED-* | — | — | Clamp 2, `dir="auto"`, wraps anywhere. (r3) Below 1024px the badges stay on the title's first line and the title wraps beside them; from 1024px badges follow the title inline |
| Snippet | 1,000 ch | empty → line omitted | — | — | Clamp 2 at every width |
| Chips | 40-ch name (`JOB_CRITERIA_ENTRY_MAX_LENGTH`) | none → C-SP-NO-TECH | 40 matched | — | 4 chips then "+{n}"; a chip wider than the line truncates inside itself (built) |
| (r3) Hiring post source (meta) | 60-ch label, unbroken or emoji; "Hiring Alert feed …482913" fallback | removed feed → C-SP-SOURCE-REMOVED | — | no label → fallback name + mask | Below 1024px the meta is clamped to 2 lines; only the source's end is cut, with "…". Full text in the DOM and in "Your feeds". From 1024px: wraps, unclamped (1–2 lines). Stack posts rows: unchanged, wraps unclamped |
| Hiring posts list | — | three empty states | 2,000 posts = 40 pages | — | 50 per page |
| Row panel | — | — | 50 rows | — | One panel open at a time |
| Email | 10 groups (group size 4) | no family → explanation | 10 posts + "{n} more" | — | Same compact block per group |

### Accessibility requirements

- **Tabs.** `role="tablist"` named `C-HP-VIEWS-SR`; arrow keys move between tabs, activation selects (built `Tabs`, automatic activation as `/postings`). Each panel is `role="tabpanel"` labelled by its tab. On view change, focus stays on the tab.
- **Landmarks.** Each Hiring section is a `region` labelled by its h2. Check this job, Hiring Alert feeds and Hiring posts headings are focus targets (`tabIndex=-1`) for in-page links and page changes.
- **Tab order (Hiring view, all phases).** Tabs → Change job criteria → hint link → family select → per group: LinkedIn, Google, Alerts toggle → (expanded) Open Google Alerts, Copy → paste field → Check link → (warning) Save it anyway → (result) View it → (r2, not recorded) Record permitted use, or (recorded) Update → each feed Remove → feed URL → Label → Add feed → per post: title link, Check this job → (panel) field, Check link, Close → Previous → Next.
- **Hint visibility.** The hint is the first content of its section, before the picker, so screen-reader and visual order both meet it before any link (AC 1.4).
- **Picker.** Native `select` with a visible `label for`; change announces via the polite region (`C-HP-LIVE-FAMILY`); no focus move.
- **External links.** LinkedIn and Google links have `target="_blank" rel="noopener noreferrer"`, visible `ExternalLink` icon (`aria-hidden`), sr-only `C-SP-NEWTAB`, and names that include family and group.
- **Paste form.** Label linked; help, error, warning and result linked by `aria-describedby`; `aria-invalid` only for real field errors (not the LinkedIn warning). Errors `role="alert"` with focus to the field; the LinkedIn panel `role="alert"` with focus kept in the field; result line `role="status"`. Submit `aria-busy` while sending.
- **Row panel.** Toggle has `aria-expanded` and `aria-controls`; opening moves focus to the field; Close and Escape return focus to the toggle. Panel field label names the post.
- **Not-vetted label.** Text ("Not vetted"), not icon; read as part of the row (`li` name = title; the badge text follows in reading order).
- **(r3) Clamped source label.** The meta clamp below 1024px is CSS only. The full "from {label}" text stays in the DOM and in reading order, so screen readers announce the whole label; no `aria-label`, `aria-hidden` copy or shortened string. No `title` tooltip (not reachable by keyboard or touch). Sighted users find the full label in "Your feeds", where `FeedRow` shows it unclamped. Zoom to 200% and text spacing overrides (WCAG 1.4.12) may clip more of the label; that is acceptable because the label is supplementary and fully available in "Your feeds".
- **Verification states (r2).** Text carries the meaning; icons `aria-hidden`. Every Candidate gets the same live Record or Update control; there is no inert or hidden control and no role variant. The panel waits for the response, so no wording swaps after render. Update has the accessible name `C-HP-VERIFY-UPDATE-SR`. The posts empty-state link moves focus to the Hiring Alert feeds heading.
- **Remove dialog (r3).** The shared EPIC-0005 `ConfirmDialog`: an alert dialog (`role="alertdialog"`), title as its name and body as its description, no close button and no `OverlayHeader`; focus trapped; initial focus Cancel; Escape counts as Cancel; outside clicks do not close it; focus returns per EPIC-0005 F5. The overlay header rule (title and close on one row, divider) applies to the permitted-use dialog below, not to this confirmation.
- **(r2) Permitted-use dialog.** `OverlayHeader` title is the dialog's accessible name; the help line is its description (`aria-describedby`). Initial focus on the date field. Labels linked; basis described by help, counter and any error. All field errors `role="alert"` at once, focus to the first invalid field; the save alert gets focus. Escape, Cancel and close discard and return focus to the opener; after a first record, focus goes to Feed URL instead (H6b step 6). Title and actions stay pinned at 375 × 667 with a 500-character basis (EPIC-0005 N-7).
- **Contrast, targets, motion.** Built tokens (text ≥ 4.5:1); `--warning-text` on muted fill is AA per DESIGN.md. 24×24 minimum on fine pointers, 40–44px on coarse (paste field grows to 48px as built). Colour is never the only signal. Reduced motion removes animations.

### Responsive behavior

Tailwind sm 640, md 768, lg 1024; checked at 375 and 1280 (and 360, 768, 1024).

| Surface | < 640 (375) | 640–1023 | ≥ 1024 (1280) |
|---|---|---|---|
| Tabs | Full-width line list, left-aligned | Same | Same |
| Hint note | Full width, first in section | Same | Same |
| Picker + facts | Stacked; select full width | Select `w-64`, facts below | Select and facts side by side |
| Group rows | Label, links (wrap), toggle stacked | From md: label column 20rem + links column | Same; query block full row |
| Check this job | Field full width, button inside the group | `max-w-xl` | `max-w-xl`, left |
| Hiring feeds | As EPIC-0005 B2 at 375 (Add full width, outline); (r2) recorded line with Update wrapping under the text when full; not-recorded panel stacked, Record full width | Add auto width; not-recorded panel as a row, Record at the end | Rows grid; one-row form; recorded line and Update on one line |
| (r2) Permitted-use dialog | 16px inset each side; capped at `100dvh - 2rem`; body scrolls, header and actions pinned | `sm:max-w-lg`, centred | Same |
| Hiring post rows | (r3) Badges on the title's first line; title clamp 2, snippet clamp 2, meta clamp 2 (24px leading; only the source label's end is cut); action on its own line; ≤ 7 lines (D8) | Same | Action in right column; badges inline after the title; meta wraps unclamped (1 line, 2 with a 60-ch label and 6 chips); 4–5 lines |
| Stack posts rows (r3, for reference) | Unchanged by r3: shared meta, 24px leading, wraps unclamped | Same | Same |
| Row panel | Full row width; field + Close stacked | Same | Spans row; field column `max-w-xl`; Close beside submit |
| Pagination | Status above, buttons spread | Status left, buttons right | Same |
| Email | One column, 600px; links wrap | — | — |

### Open design questions

5. **(r2, non-blocking, decided; owner may overturn) `OverlayHeader` in the shared verification dialog changes Stack posts slightly.** Reusing one `VerifyAlertSourceDialog` for both lists and meeting the overlay rule means the Stack posts dialog also gets `OverlayHeader`: its close control moves from the panel corner into the title row, with the same divider. Copy, fields and layout are unchanged. The alternative, `OverlayHeader` only when `list === "hiring"`, would give the two dialogs different headers. Recommended and specified: both lists. Design review checks the Stack posts dialog once at 375 and 1280.

6. **(r3, non-blocking, decided) Extreme chips push the source past the clamp.** Chip names may be 40 characters (`JOB_CRITERIA_ENTRY_MAX_LENGTH`). If the date and four very long chips plus "+{n}" fill both meta lines at 375px, the 2-line clamp hides the whole source, and possibly the last chip, rather than adding a third line. The hidden text stays in the DOM for screen readers; the source stays in "Your feeds" and the full technology list is not lost from the data. I accept this: the row budget (D8) holds in every case, real technology names are short (the review's 6-technology row fits), and the alternative (a third line) breaks D8. The frontend must not add logic to reorder parts or shorten chips for this case.

Superseded in r2: item 4 below. `canRecordVerification` is withdrawn (architecture r2 SA-5); there is no Operator in the Hiring view.

Closed in r1:

1. Hiring post row height: up to 7 lines at 375px accepted (D8).
2. Filled button in the Hiring view: only Check this job is filled; Add feed is outline; Stack posts keeps its filled Add feed (D9).
3. Pagination total: `totalCount` and `totalPages` on the Hiring posts response (architecture r1 (c)). No fallback.
4. ~~Who is the Operator in the UI: `canRecordVerification` on the Hiring feeds response (architecture r1 (b), SA-5).~~ Superseded in r2: no role in the Hiring view (D12, D14).

### Blockers

- r3: `BLOCKER[designer]` B-3 (`design-review-phase3.md`, r1 re-check) is resolved by r3 item 1. Follow-up for Frontend (not a new blocker): add `max-lg:line-clamp-2` to the Hiring list's `parts.meta`, then re-measure rows A to G of the r1 re-check at 375 and 1280; Designer re-checks rows C, D and E at 375 and one Stack posts long-label row.
- r2 `BLOCKER[designer]` (architecture r2): resolved by this revision (H6 steps 3 and 4, H6b, H7 step 7, B3, feedback matrix, status map, copy slots).
- BLOCKER[copywriter] (r2): write `copy-deck.r2.md` for the rows in "r2 copy slot changes": remove `C-HP-VERIFY-MISSING-BODY-OPERATOR`; rewrite `C-HP-VERIFY-MISSING-BODY`, `-ACTION`, `C-HP-VERIFY-DONE`, `C-HP-POSTS-EMPTY-UNVERIFIED-TITLE`; confirm or rewrite `C-HP-VERIFY-MISSING-TITLE` and `C-HP-POSTS-EMPTY-UNVERIFIED-BODY`; add `C-HP-VERIFY-UPDATE`, `-UPDATE-SR`, `-DIALOG-TITLE`, `-DIALOG-HELP`, `-SUBMIT`, `-SAVED`, `-ERR-NET` and `C-HP-POSTS-EMPTY-UNVERIFIED-ACTION`; update the glossary and accessibility rows. Phase 3 only.
- BLOCKER[gherkin] (r2, for awareness; already raised by architecture r2): HAF "A non-Operator Candidate cannot record the verification from the Hiring view" and the `canRecordVerification` Outline must become "any Candidate records and updates their own" scenarios, citing the new slot keys once the deck has them. `gherkin/README.md` copy slot table: `C-HP-FEEDS-NOVERIFY` maps to `C-HP-VERIFY-MISSING-TITLE`, `-BODY`, `-ACTION`.
- r0 `BLOCKER[architect]`: resolved by `architecture.r1.md` (a) to (d).
- Resolved by copy-deck r1 (was BLOCKER[copywriter]): add two rows to the deck with the text the Copywriter proposed in Conflicts, so the deck stays the single source: `C-HP-FEED-ERR-NET` "Couldn't add the Hiring Alert feed. Nothing was saved. Try again." (form alert, 5xx/network/4xx without message on `POST /v1/stack-posts/hiring-feeds`) and `C-HP-REMOVE-ERR-NET` "Couldn't remove the Hiring Alert feed. Eve still reads it. Try again." (dialog alert, same failures on hiring-feed removal). Also update the `C-HP-VERIFY-MISSING-BODY-OPERATOR` note: it is driven by `canRecordVerification` (architecture r1 SA-5), not an `isOperator` session field, so the "show the invitee text to everyone until then" fallback no longer applies. Text-only; Phase 3 only; non-blocking for Phase 2 and Phase 1.

### TL;DR for downstream agents

- (r3) Hiring post rows below 1024px: the meta paragraph is clamped to 2 lines (`max-lg:line-clamp-2` via the Hiring list's `parts.meta`, 24px leading). Only the end of the source label is cut, with "…"; the date and chips are not. The full label stays in the DOM for screen readers (no `aria-label`, no tooltip) and in "Your feeds". Stack posts rows and the ≥ 1024px layout are unchanged. Target: every Hiring row ≤ 7 lines at 375 (D8). No copy change.
- (r3) The remove dialog is the shared `ConfirmDialog` (alert dialog, no close button, no `OverlayHeader`), as built. The 24px meta leading is accepted. The badges sit on the title's first line below 1024px, as built.
- r2 of the EPIC-0007 spec. Phases 1 and 2 are unchanged in behaviour; the spec now matches the approved builds (help line counts 3/2 and 4/3; "Change job criteria" hidden while loading, on error and with no family; the email "Hiring search links" title stays a plain `p`, CR-P1-02).
- Phase 3, Hiring Alert feeds (D12, D14): there is no Operator or invitee split and no `canRecordVerification`. With no record of their own, every Candidate sees the panel `C-HP-VERIFY-MISSING-*` with an outline Record button. With a record, they see "recorded {date}" (`C-HP-VERIFY-DONE`, no "shared with Stack posts") and an outline Update button that opens the dialog pre-filled. The basis appears only in the dialog.
- New H6b: the EPIC-0005 `VerifyAlertSourceDialog` is reused and parametrised by list (copy plus `PUT /v1/stack-posts/hiring-feeds/verification`), with the same fields, rules and N-7 layout. `OverlayHeader` replaces the bare header for both lists (Open design question 5). Success shows the toast `C-HP-VERIFY-SAVED` and moves focus to Feed URL after a first record. Failure keeps the input and shows `C-SP-ERR-API` or `C-HP-VERIFY-ERR-NET`. There is no delete.
- The Hiring posts not-recorded empty state links to `#hiring-alert-feeds` (`C-HP-POSTS-EMPTY-UNVERIFIED-ACTION`). Check this job keeps the view's one filled button (D9).
- Open in r2, since resolved (copy-deck r2 and r3, Gherkin r5): BLOCKER[copywriter] for `copy-deck.r2.md` and BLOCKER[gherkin]. r3 opens no blocker. Cost: reporting_only. Estimate unavailable for this role. Actual cost unavailable for this Designer session.
