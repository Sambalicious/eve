# EPIC-0011 Architecture: Simplify Eve

Input: `prd.r1.md` (approved; `prd.md` ignored). Grounded in main `5c24f151` (this worktree, branch head `056a14d9`). Model: Opus (Architect).

### Core technical problem

Nearly all of this epic is web presentation over unchanged backend state. The hard part is hiding the automation surface without hiding anything that needs the user, and without lying about state. Three seams have to stay correct together. (1) A per-user **visibility** flag must be known before the shell paints, must fail safe to "off", and must never fall out of step with `activation_state.automatic_enabled`. The server must enforce "Advanced on whenever automatic submission is on" so no client can break it. (2) One **web-only vocabulary layer** collapses 8 posting words and about 19 application words into 5 each. It must be total over the backend enums, so a new enum value fails the type check instead of rendering blank. (3) The **board** must place each Application from data the list endpoint does not return today: submission state and the newest Outcome. Its Move-to menu must translate each move into exactly one existing write (manual-complete, a new Outcome, or an edited Outcome) and never into a write that can't be undone without saying so. Everything else is routing and layout.

### Architecture decision

This stays inside the existing **modular monolith** (ADR 0004: NestJS on Fastify plus a worker on one Postgres, with a Vite SPA). The changes are one migration, one new Candidate-scoped table, four additive contract changes, and web-only FSD modules. No new service, queue or job is added, and nothing in discovery, evaluation, documents or submission changes behaviour. Ruled out: **(a) storing the flag in `localStorage` or a cookie.** OQ-6 decided on the server, and per-device state would also break AC-3.8's "every device". **(b) Adding the flag to `activation_state`.** That row only exists for Candidates the submission slice seeded, its RLS and grants belong to the submission module, and a visibility flag in a submission table invites someone to read it as automation state. **(c) Renaming backend enums or adding a "board column" field on the server.** AC-4.4 forbids it, and column placement is presentation that will keep changing. **(d) A new "not a match" postings tab on the server.** Two existing tab queries already cover it (see Data flow 3), so no contract change is needed.

### System context diagram

```
                     Invited Candidate / Operator (browser)
                                   │ HTTPS (session cookie + CSRF)
┌──────────────────────────────────▼───────────────────────────────────────────┐
│ Web SPA (apps/web, FSD)                                                      │
│  app/router: RequireSession ──(parallel)── GET /v1/session, GET /v1/me       │
│        │  renders shell only when both settle; /v1/me error → safe view      │
│  entities/viewer (NEW) ── advancedEnabled, advancedLocked, isOperator, notes  │
│  components/app-shell: nav-groups(viewer, needsYou) → 6 items (+ group)      │
│  entities/job-posting  plain-status.ts (NEW)  ┐ web-only vocabulary,          │
│  entities/application  board-column.ts (NEW)  ┘ exhaustive over enums        │
│  pages: welcome (NEW), dashboard, postings ("Jobs"), find-jobs (NEW,          │
│         replaces stack-posts page), applications (board + list),            │
│         pause-and-cost (NEW), settings; legacy routes → redirects/notes       │
└──────────────────────────────────┬───────────────────────────────────────────┘
                                   │ @eve/contracts v1.28.0 (additive)
┌──────────────────────────────────▼───────────────────────────────────────────┐
│ API (apps/api, NestJS)                                                       │
│  me/  GET /v1/me (+view fields) · PUT /v1/me/advanced · POST /v1/me/notes/…  │  [C2]
│  submission/  PUT submission/automatic (also sets advanced on) ·             │  [C2]
│               POST applications/:id/manual-complete (Draft path)            │  [C3]
│  records/     outcomes accept `offer`                                        │  [C1]
│  documents/   GET /v1/applications (+submission, latestOutcome fields)       │  [C4]
│  notification/ daily summary posting words (copy only)                       │
└──────────────────────────────────┬───────────────────────────────────────────┘
                                   │ tenant transactions (RLS: bound Candidate)
┌──────────────────────────────────▼───────────────────────────────────────────┐
│ Postgres                                                                     │
│  candidate_view_setting (NEW, 0033, forced RLS, FK cascade)                  │
│  activation_state.automatic_enabled (read/locked, never written by C2 off)   │
│  outcome.type check += 'offer' (0033) · application (read, manual path)      │
└──────────────────────────────────────────────────────────────────────────────┘
 Worker, discovery, evaluation, submission runner, email sender: unchanged
 (except the daily-summary copy strings).
```

### Key design decisions

| # | Decision | Choice | Rationale | Reversibility |
|---|---|---|---|---|
| D1 | Data store for the Advanced flag | New table `candidate_view_setting` (one row per Candidate, `candidate_id` PK and FK `on delete cascade`, forced RLS with the 0022/0024 `<table>_candidate` policy). Columns: `advanced_enabled bool not null default false`, `simpler_note_due bool not null default false`, `improve_list_dismissed_at timestamptz null`, `updated_at timestamptz not null`. A missing row reads as the defaults. | This is visibility state, not domain or automation state, so it gets its own table. A missing row means safe defaults, so invite creation needs no seeding. It is Candidate-private like every other tenant table. | Easy (drop the table; nothing else reads it) |
| D2 | Where the web reads it | `GET /v1/me` gains `advancedEnabled`, `advancedLocked`, `simplerNoteDue` and `improveListDismissed` [C2]. `RequireSession` runs `/v1/session` and `/v1/me` in parallel (`useQueries`) and renders `<Outlet/>` only when the session succeeds and `/v1/me` has settled. | The shell can't paint Advanced items before the flag is known (AC-3.8). There's no waterfall, because both requests start together. `/v1/me` already exists and is session-scoped, and the web also needs `isOperator` from it (NQ-3, AC-1.6a, AC-2.2a). | Easy |
| D3 | Failure mode of the read | If `/v1/me` fails, the shell renders with `{advancedEnabled:false, isOperator:false}`, and Needs-you counts still load from their own query (AC-3.7). A 401 from `/v1/me` goes through the existing session-ending path. The pre-session skeleton (`AppSidebarSkeleton`) renders only the 6 default items. | Fail safe: an Advanced user sees the group appear late, but hidden items never flash. | Easy |
| D4 | Invariant: `automatic_enabled ⇒ advanced_enabled` | Server-enforced in both directions. `PUT /v1/me/advanced {enabled:false}` refuses with 409 `advanced_locked` while `automatic_enabled` is true (AC-3.9). `PUT /v1/submission/automatic {enabled:true}` upserts `advanced_enabled = true` in the same transaction. Both writers lock `activation_state` `FOR UPDATE` first, then `candidate_view_setting`. This extends the existing lock order (preferences → application → posting → submission_day → controls) by placing `activation_state → candidate_view_setting` after controls. | The UI lock (AC-3.5) alone can be bypassed. Without the second direction, an API call could turn automatic on while Advanced is off, which is the "silent automation" risk. One lock order means two concurrent writers can't deadlock or race. | Easy (code only) |
| D5 | Migration | `0033-simplify-eve` (next free number on main after `0032-stuck-checking`; D19: merge order decides, renumber on rebase, never rename after production). See "Migration 0033". | One epic, one migration, frozen pure SQL, and a schema marker as its last statement, like 0024. | Medium: the `offer` rows are one-way (see Hard-to-reverse) |
| D6 | Status vocabulary | Web-only pure functions: `entities/job-posting/model/plain-status.ts` (`postingWord(posting) → {word, reason}`) and `entities/application/model/board-column.ts` (`boardColumn(app, {advanced}) → {column, reason, movable}`). Each `switch` ends in `assertNever`, and copy maps are typed `satisfies Record<Enum, …>` over the contract enums. Copy keys live in each entity's `model/copy.ts`. | AC-4.4: no API rename. Totality turns a new backend enum value into a type error instead of a missing word. One function per entity is the only place the mapping lives, which also makes the AC-4.7 audit tractable. | Easy |
| D7 | Board data | API change [C4, flagged]: `applicationSummarySchema` gains `submissionState`, `submissionKind`, `sampleState` (all nullable, existing enums) and `latestOutcome: {id, type, createdAt} | null`. `latestOutcome` is the newest Outcome by `(created_at, id)` whose type is not `request_for_action`. A separate `requestForAction: boolean` is true when the newest Outcome overall is `request_for_action`. All fields come from one lateral join in `documents.service.list`. | The list returns neither field today. Building the board from it would mean an N+1 fetch of `/applications/:id/submission` and `/outcomes` per card, and the submission route returns 409 for non-Operators. `request_for_action` "stays in its column" (PRD map), so it must not be the Outcome that places the card. | Easy (additive) |
| D8 | Move-to semantics | One pure resolver `moveAction(card, target) → manualComplete | createOutcome(type) | editOutcome(id, type) | refused(reason)` in `features/move-application`. Forward moves and moves into Closed **create** an Outcome, so history stays true. Backward moves and moves out of Closed **edit** the placing Outcome to the target's type (Applied = `confirmation`). | No Outcome delete endpoint exists, and AC-6.5 limits moves to existing endpoints. Editing corrects a mistaken move without inventing an event. | Easy |
| D9 | Hidden routes | Every route keeps its path. Advanced-only pages (`/activation`, `/activation/:id`, `/blocked`, `/uncertain`, `/answers`, `/pause-and-cost`) are wrapped in `components/advanced-route-note`, which renders the page **plus** the one-line note and "Turn on Advanced" when the flag is off (AC-3.6). | Email links and bookmarks keep working, and nothing is withheld from someone who arrives by a link. | Easy |
| D10 | Authentication and authorization | Unchanged: Google OIDC, invite-only, session cookie and CSRF (ADR 0007, 0010). Every new or changed write is session-Candidate-scoped through `TenantDatabase.run`. Within C3, the Draft path of manual-complete is open to every Candidate, and the blocked path stays behind `ConvertedFeature("submission")`. | Board tracking is not submission. It spends nothing and never counts toward the cap. Without this, invited users couldn't move Draft → Applied. | Easy |
| D11 | Caching | The TanStack Query `viewer` query uses `staleTime` 5 min, like the session. Mutations write the server response into the cache with `setQueryData`. List and board queries are unchanged, and a board move invalidates `applications` only. No server cache. | Low traffic and one VPS. | Easy |
| D12 | Sync vs async | Every new behaviour is synchronous request and response. No new worker job. | Nothing here is slow or external. | Easy |
| D13 | Deployment unit | The same api, worker and web images, deployed together as today. The migration runs before api boot (schema-marker check). | No infrastructure change. DevOps only updates the marker list and backup step. | Easy |

### API contract changes (contract v1.28.0, all additive)

The Backend Engineer writes the contract in contract mode. This section fixes the shape and the rules, not the prose.

- **[API-C1] `offer` Outcome (accepted).**
  - Add `offer` to `outcomeTypeSchema` in `records.ts` and to `OutcomeType` in `schema.ts`. Migration 0033 widens the DB check constraint.
  - Readers that must accept it: `records.service` (`outcomeOf`) and `details-deletion` (deletes all types). On the web: `entities/outcome` (`OUTCOME_TYPES`, copy, badge) and `entities/requisition-record` (copy map). The daily summary and export render no Outcome types (verified by grep). Each web map is typed `Record<OutcomeType, …>`, so a missed map is a type error.
- **[API-C2] Advanced visibility flag (accepted).** It has four parts:
  - **Read.** `GET /v1/me` adds:
    - `advancedEnabled: boolean`
    - `advancedLocked: boolean`, which equals `activation_state.automatic_enabled` and is false when no row exists. It drives AC-3.5 for every user, because `/submission/status` returns 409 to non-Operators.
    - `simplerNoteDue: boolean`
    - `improveListDismissed: boolean`
    - `meResponseSchema` stays `.strict()` and gains these four required keys.
  - **Write the flag.** `PUT /v1/me/advanced` with body `{enabled: boolean}` returns the new `/v1/me` body. It refuses with 409 `advanced_locked` when `enabled:false` and `automatic_enabled` is true. CSRF is required.
  - **Dismiss a note.** `POST /v1/me/notes/:note/dismiss`, where `note ∈ {simpler_now, improve_results}`. It is idempotent and returns the `/v1/me` body.
  - **Side effect on an existing route.** `PUT /v1/submission/automatic {enabled:true}` also upserts `advanced_enabled = true` (D4). `enabled:false` never touches the flag.
- **[API-C3] manual-complete from a Draft (accepted).**
  - `POST /v1/applications/:id/manual-complete` also accepts `submission_state IS NULL` and sets `manual` and `manual_completed_at`. `submitted_local_day` stays null, so the Application never counts toward the cap.
  - It still refuses with 409 `application_state_conflict` when the state is `queued`, `submit_claimed`, `submitting`, `confirmed`, `uncertain`, `declined` or `not_submitted`, or when details are deleted. `manual` stays idempotent.
  - **Guard change (D10):** the controller drops the class-level `@ConvertedFeature("submission")` for this route only. The service applies `capabilityFor("submission", isOperator)` itself on the `blocked` path. So the blocked → manual path is exactly as today, and the Draft path is open to every Candidate. Security must review this guard split.
- **[API-C4] Board fields on the Applications list (NEW, flagged, not owner-accepted).**
  - `applicationSummarySchema` gains these required fields, per D7: `submissionState` (`submissionStateSchema.nullable()`), `submissionKind` (`"automatic" | "sample" | null`), `sampleState` (`"awaiting_review" | "approved" | "rejected" | null`), `latestOutcome` (`{id, type, createdAt} | null`) and `requestForAction: boolean`.
  - It is read-only and additive, and every field is the caller's own data.
  - **Minimal-record rule.** When details are deleted, `latestOutcome` is null and `requestForAction` is false, because no Outcome remains. The three submission fields keep their stored values.
  - **Why it is needed.** Without C4, AC-6.2 can't be met without N+1 requests, and the submission state is unreadable for non-Operators (409).
- **Error code.** Add `advanced_locked` to `errors.ts` (409).
- **Not changed.** There is no "not a match" tab (see Data flow 3), no new Outcome delete, and no posting field.

### Migration 0033 (`0033-simplify-eve`)

The migration is frozen pure SQL in one transaction. It imports nothing from the app.

1. Run `create table candidate_view_setting (...)` (D1), then enable and force RLS and create the `candidate_view_setting_candidate` policy. Copy the policy text from 0024 (bound Candidate AND `eve.candidate_id`). Grants come from `migrate-and-grant`.
2. **Seeding (AC-7.2).** For each Candidate, bind as 0024 does (`set_config('eve.candidate_id', …)`, then `bind_candidate(…)`) and insert one row:
   - Rows with `role = 'operator'` get `advanced_enabled = true` and `simpler_note_due = false`.
   - Every other existing Candidate (`state = 'active'`) gets `advanced_enabled = false` and `simpler_note_due = true` (AC-7.3: "existing accounts with Advanced off").
   - Candidates created after the migration get no row, which reads as off with no note.
   - Clear the setting at the end.
   - This is the only rule. There is no automation detection (OQ-1).
3. **Invariant check, log only.** Count rows where `activation_state.automatic_enabled = true` and the Candidate isn't an Operator, and `raise notice` the count. The expected count is 0 (AC-7.2a: `CONVERTED.submission` is Operator-only). The migration doesn't change those rows. If the count is ever non-zero, D4 still locks them in the UI as soon as they turn Advanced on, and Needs-you shows their items.
4. Drop and re-add the `outcome.type` check constraint with `'offer'` added.
5. `recordSchemaMarker(db, "0033-simplify-eve")`, and append it to `SCHEMA_MARKERS`. Register it in `migrations/index.ts` and in `qa-migration-numbers.spec.ts`.
6. `down` (development only): drop the table, and restore the four-value check. Refuse if any `offer` row exists.

AC-7.1 holds: no existing row in any other table is written.

### Data flow

**1. First run: sign in → Upload → Home paste → prepared documents (R1, R2)**

1. Sign-in is unchanged and lands on `/dashboard`. `RequireSession` fetches `/v1/session` and `/v1/me` in parallel. The shell renders with the 6 default items, plus the Advanced group only if `advancedEnabled` is true.
2. `pages/dashboard` reads the career-profile query. If no profile is in use (draft or none), it renders `<Navigate to="/welcome" replace>` (AC-2.1). Once a profile is in use, Home never redirects (AC-2.7).
3. `/welcome` (new signed-in page) composes existing features in one screen:
   - `upload-resume` (`POST /v1/career-profile/resume`).
   - The AI-consent line. The Operator gets `approve-ai-provider` (`POST /v1/ai-provider/approval`, `@OperatorOnly`, unchanged). A non-Operator gets a read-only line (AC-2.2a), with no control that would fail.
   - After drafting, the existing drafted-facts review and `approve-career-profile` ("Use this profile").
   - **Contact full name.** Document generation refuses with `contact_details_missing` when `candidate_contact.full_name` is empty (`documents.service.ts:178`). Per the PRD assumption, the full-name field from `edit-contact-details` (existing `PUT` contact endpoint) moves into this screen, pre-filled from the drafted profile name when present.
   - Nothing else is written.
4. Home's paste control is the existing `paste-job-link` feature, unchanged (`POST` paste endpoints, EPIC-0010). The response's posting ID drives an in-place result card: `postingWord()` gives the status, the Match line comes from posting detail, and "Prepare resume and cover letter" calls `POST /v1/applications` (unchanged).
   - **Not a match:** the card shows the plain reason and a single confirm. The request body and its stored Override are unchanged (AC-1.3).
   - **Non-overridable exclusions** show no action.
   - **Non-Operator:** the status stays Checking with the waiting reason (AC-1.6a).
5. Generation is unchanged. The card links to `/applications/:id`, and the new Application appears in the board's Draft column.

Reads: session, me, career profile, AI approval, posting detail. Writes: resume upload, AI approval (Operator only), profile approval, contact name, posting, Application, documents. None are new writes.

**2. Advanced switch (R3)**

1. Settings → `features/toggle-advanced` reads `viewer.advancedEnabled` and `viewer.advancedLocked`. While locked, the switch is disabled, with a note and a link to `/pause-and-cost#automatic`, where the automatic on/off control lives (AC-3.5).
2. Toggling sends `PUT /v1/me/advanced`. The server transaction runs:
   - Lock `activation_state` `FOR UPDATE` (absent row means unlocked).
   - If `enabled:false` and the lock is held, return 409 `advanced_locked`.
   - Otherwise upsert `candidate_view_setting`, then return the `/v1/me` body.
   - The web writes the body into the `viewer` cache, and the nav re-derives in the same render.
3. Nothing in submission, controls, queue or Applications is read for writing or changed (AC-3.4).
4. Enabling automatic from `/pause-and-cost` (`PUT /v1/submission/automatic`) runs the same lock order and sets the flag on. The web invalidates `viewer`.
5. Needs-you (AC-3.7) stays independent of the flag. `useNeedsYouBadges` keeps reading `GET /v1/submissions/summary`, and a 409 `feature_not_yet_available` reads as zero. `nav-groups` adds one "Needs you" entry per non-empty page (Blocked incl. same-company holds, Uncertain, samples awaiting review) when Advanced is off. Home shows the same counts.
6. **Pause banner (AC-1.6).** It uses the existing `use-automation-banner` and needs the global and cost pause state, which today comes from `/submission/status` and spend status. Those return 409 to non-Operators. A non-Operator's postings aren't evaluated today anyway (`evaluationAllowed`), so their checks are never delayed by a pause, and the banner correctly shows only for Candidates who can read the control. No contract change.

**3. Status words, Jobs tabs and the board (R4, R6)**

- **Posting word precedence in `postingWord()`.** Precedence: `hiddenReason != null` → **Hidden**. `checking` and `waiting_to_be_checked` → **Checking**, with the reason from `waitingReason`. `ranked` → **Good match**. `skipped` and `excluded` → **Not a match**, with the reason from `skipReason` or the violated rule. `evaluation_failed` and `not_checked` → **Couldn't check**, with Check again. `applyMode: manual` is never a badge, only the detail line.
- **Jobs "Not a match" tab (AC-4.5).** It renders two stacked sections, each with its own existing query and cursor: `tab=skipped`, then `tab=excluded_family`. Each row keeps its reason. The hidden-count line is unchanged. The web tab values become `good`, `not_a_match` and `all`. The legacy URL values `ranked`, `skipped` and `excluded_family` map onto them, with `excluded_family` scrolled to its section. **No [API-C*] is needed.** Cursors stay bound to the tab they came from, exactly as today (EPIC-0001 slice 8).
- **Board (`boardColumn(app, {advanced})`), first match wins:**
  1. `latestOutcome.type`: `offer` → **Offer**, `interview_invitation` → **Interview**, `rejection` → **Closed**, `confirmation` → **Applied** (AC-6.2, newest Outcome wins). The only exception is step 2.
  2. Safety override: `submissionState ∈ {blocked, uncertain}` or `sampleState = awaiting_review` → **Needs you**, whatever the flag (AC-3.7). An item that needs action is never buried under an Outcome.
  3. `submissionState`: `manual` or `confirmed` → **Applied**. `declined` or `not_submitted` → **Closed**. `queued`, `submit_claimed` or `submitting` → **Sending** when Advanced is on. When Advanced is off, the card goes to **Draft** with a reason line meaning "waiting to send automatically". This case only arises if automatic was turned off with items still queued.
  4. Otherwise **Draft**, with the reason from `state`: generating, blocked or failed documents.
  - `requestForAction` adds the "Employer asked for something" line in whatever column the card is in.
- **Move-to resolver (`moveAction`).** Column order: Draft < Applied < Interview < Offer, and Closed is terminal.

  | From → To | Action |
  |---|---|
  | Draft → Applied | `manualComplete` [C3], behind a confirm dialog saying it can't be undone. Draft offers no other target. |
  | Applied/Interview → a later column, or anything → Closed | `createOutcome(type)` |
  | A card placed by an Outcome → an earlier column, or out of Closed | `editOutcome(latestOutcome.id, targetType)`, where Applied = `confirmation` |
  | Applied or Closed placed by submission state alone → earlier | `refused`, with a one-line reason: can't go back to Draft, or "not submitted" can't be reopened |
  | Sending or Needs you → anywhere, or anywhere → Sending or Needs you | `refused`; actions stay on the Blocked and Uncertain pages (AC-6.7) |

  - The menu is a keyboard-accessible `DropdownMenu` (AC-6.6). Drag is optional, and if built it calls the same resolver.
  - After a write, invalidate `["applications"]`.
  - The List view is today's `application-list` with its delete toolbar.

### Routes and redirects (AC-3.6, AC-5.6, AC-6.8, AC-7.5)

| Path | After | Notes |
|---|---|---|
| `/dashboard` | Home (redirects to `/welcome` when no profile is in use) | |
| `/welcome` | **new**, signed-in Upload screen | Not public, behind `RequireSession` |
| `/postings`, `/postings/:id` | "Jobs" | Tab URL values mapped as above |
| `/find-jobs` | **new**, signed-in Find jobs | Replaces the stack-posts page module and keeps its `view`, `page` and `family` query params. Sections are `#search-links`, `#hiring-posts`, `#practitioner-posts`, `#set-up-alerts` and `#job-sources` (Operator only) |
| `/stack-posts` | redirect to `/find-jobs`, keeping search and hash | Email links `?view=hiring#hiring-posts` keep working |
| `/sources` | redirect to `/find-jobs#job-sources` for the Operator, `#set-up-alerts` otherwise | Job Sources content moves from `pages/job-sources` into `components/job-sources-panel` |
| `/applications`, `/applications/:id` | board (List view toggle via `?view=list`) and detail, which links to its documents | |
| `/documents` | unchanged page, not in the nav | |
| `/activation`, `/activation/:id`, `/blocked`, `/uncertain`, `/answers` | unchanged pages wrapped in `advanced-route-note` | |
| `/pause-and-cost` | **new** signed-in page: global pause, monthly cost, the automatic on/off control and the cap warning, moved from Settings and Home | Wrapped in `advanced-route-note` |
| `/settings#cost` and other moved anchors | Settings, on mount, `navigate("/pause-and-cost#cost", {replace:true})` for moved anchors | Email link `settings#cost` keeps working. `#job-criteria` stays on Settings |
| `/existing-applications`, `/profile`, `/privacy`, `/errors/*`, `*` | unchanged | |

Redirects are client-side `<Navigate replace>` elements in `routes.tsx` (`stack-posts`) or small redirect components (`sources`, which needs `viewer.isOperator`). Search and hash are preserved. `shell-fallback` `routeSkeleton` gains `/welcome`, `/find-jobs` and `/pause-and-cost`.

### FSD placement (ADR 0003: app → pages → components → features → entities → shared)

- **entities**
  - `viewer` (new): `api/viewer-repository.ts`, `model/viewer-query.ts`, `useViewer()` and `SAFE_VIEWER`.
  - `job-posting/model/plain-status.ts` and its copy.
  - `application/model/board-column.ts` and its copy.
  - `outcome`: `offer` support.
- **features**
  - `toggle-advanced` (switch with lock and note), `dismiss-note` (simpler-now and improve-list).
  - `move-application`: the Move-to menu, `moveAction` resolver and confirm dialog. It calls the manual-complete and outcome repositories.
  - Existing features are reused unchanged.
- **components**
  - `app-shell/model/nav-groups.ts`: a pure function, which replaces the inline `navGroups`.
  - `advanced-route-note`, `application-board`, `improve-results` (from `setup-checklist/model/setup-items.ts` derivations, with the full checklist kept for Advanced on), `job-sources-panel` and `paste-result-card`.
- **pages**
  - New: `welcome`, `find-jobs` and `pause-and-cost`.
  - Edited: `dashboard`, `postings`, `applications`, `settings`, plus the `advanced-route-note` wraps.
  - `stack-posts` and `job-sources` page modules are removed once their redirects land. Their UI lives on in components.
- **app/router**: `RequireSession` (parallel viewer read), `routes.tsx` (new routes and redirects).

### Test strategy

- **Contracts** (`packages/contracts` specs):
  - C1 enum, C2 `meResponseSchema` (strict, the four new keys) and request bodies, C4 summary fields (strict, nullable enums), and the `advanced_locked` code.
- **API integration (Postgres):**
  - **Migration 0033 (frozen spec, `qa-migration-numbers`):** the Operator row is on, existing invitees are off with the note due, a new Candidate has no row and reads off, `offer` is accepted by the check, and no other table changes (row checksums before and after, AC-7.1). Also a `down` refusal test when `offer` rows exist.
  - **RLS isolation:** Candidate A can't read or write B's view row.
  - **D4:** off refused while automatic is on, automatic-on sets Advanced, and a concurrent automatic-on plus advanced-off pair always ends consistent (no deadlock, invariant holds).
  - **C3:**
    - The Draft path works for the Operator and for a non-Operator.
    - The blocked path still returns 409 `feature_not_yet_available` for a non-Operator.
    - The `queued`, `submitting`, `confirmed`, `declined` and `not_submitted` states return 409 `application_state_conflict`.
    - `manual` is idempotent, `submitted_local_day` stays null, and the cap count is unchanged.
  - **C4:** `latestOutcome` ordering, with `request_for_action` excluded and its flag set. Edits keep the order, and a minimal record gives nulls.
  - **Regression:** the existing automation suites must pass unchanged (AC-7.4).
- **Web unit:** table-driven tests over every enum value for `postingWord`, `boardColumn` (Advanced on and off) and `moveAction`, and `nav-groups` for each viewer and needs-you combination. Totality is enforced at compile time.
- **Web component (MSW from the contract):**
  - `RequireSession` never renders Advanced items while `/v1/me` is pending, and a `/v1/me` 500 gives the safe view with Needs-you visible.
  - The switch lock and the 409 handling.
  - The redirects keep search and hash.
  - `advanced-route-note` on each hidden route.
- **E2E (Playwright, QA [5e]):**
  - The happy-path screen count on the Operator (metrics).
  - Every legacy route resolves (AC-7.5), including email link shapes.
  - Board moves using the keyboard only.
  - Advanced off plus a seeded Blocked item shows Needs you.
  - The non-Operator waiting wording.
  - The copy audit (AC-4.7) uses a script that lists status strings in `apps/web/src`, checked against the Copywriter's map.

### Slice order (one candidate, built in this order)

1. **S1 contracts, migration and API.** C1–C4, 0033 and the `/v1/me` fields. This unblocks the rest.
2. **S2 R4.** Vocabulary functions, badges and the Jobs tabs.
3. **S3 R3.** `viewer`, `RequireSession`, nav-groups, the switch, `advanced-route-note`, `/pause-and-cost` and Needs-you.
4. **S4 R2.** `/welcome`, Improve your results and the simpler-now note.
5. **S5 R1.** The Home paste result card.
6. **S6 R5.** `/find-jobs`, redirects and `job-sources-panel`.
7. **S7 R6.** Board and Move-to.

### Scalability and constraints

- **Per-request cost.** The app gets one more read per page load (`/v1/me` reads one primary-key row, and only when the 5-minute cache is stale). C4 adds a lateral join per Application to `outcome`, which is indexed on `application_id` via its FK plus the candidate index, on a list that is already unpaged and capped by usage.
- **First bottleneck.** The unpaged `GET /v1/applications`, which is already true today. At about 2,000 Applications per Candidate, the board payload and join become noticeable. The fix then is board paging per column, which is a contract change for later.
- **Users.** Nothing here changes the 10× user picture from EPIC-0002, where the bottleneck stays evaluation and AI spend.
- **Version skew.** Strict schemas mean a stale browser bundle against the new API fails to parse `/v1/me` (it falls back to the safe view) and `/v1/applications` (page error until chunk-reload). This is the same skew every earlier strict additive bump had. Deploy web and API together.

### Hard-to-reverse decisions

- **`offer` Outcome rows (C1).** Once users record Offers, rolling back to an image without `offer` leaves rows the old web's strict `outcomesResponseSchema` rejects. That breaks the old Outcome list on those Applications, and the old API returns them as-is. Rolling back means a forward fix, not a data rewrite. We still make the call because the owner accepted Offer as a board column and an additive enum is the smallest form of it.
- **The manual-complete guard split (C3, D10).** Once non-Operators have `manual` Applications, a later submission conversion (slice E) must treat them as completed, which it already does for the Operator. We make the call because the board's core move must work for invited users, and the blocked path keeps its gate.
- **Server-enforced `automatic ⇒ advanced` (D4).** Future features that turn automation on by any path must go through the same lock order. It is cheap to keep and prevents silent automation.
- **The Advanced-off default for every non-Operator, with no detection (OQ-1).** If slice E ships before this is revisited, a converted user starts with Advanced off. Needs-you and the pause banner cover the safety cases.

### What this design defers

- Per-Candidate AI consent and non-Operator evaluation (EPIC-0002 C and D, NQ-2 default (c)).
- Public sign-up (NQ-1).
- Board paging, per-column queries and drag-and-drop beyond optional.
- An Outcome delete endpoint, because moves edit the Outcome instead.
- Plain-language emails beyond the daily-summary posting words, and landing-page realignment.
- Removing Job Sources, the 08:00 discovery job or any automation code.
- Analytics for the success metrics, which QA measures in e2e.
- Changing the strict-schema skew posture.

### Public routes changed

**No.** `/`, `/about` and `/sign-in` are untouched, and so are their rendering (prerendered landing), metadata and crawl config. The new routes `/welcome`, `/find-jobs` and `/pause-and-cost` and the redirects (`/stack-posts`, `/sources`, `/settings#cost`) are all signed-in SPA routes behind `RequireSession`, never indexed. SEO does not run.

### Migrations and ADRs needed

- **Migration:** `0033-simplify-eve` (one; see above). If another branch merges a 0033 first, renumber to the next free number (D19).
- **ADR 0014**, "Advanced is a server-stored, visibility-only flag with an enforced `automatic ⇒ advanced` invariant": D1–D4, D9.
- **ADR 0015**, "UI status vocabulary is a web-only, exhaustive mapping over unchanged backend enums; board placement is derived (newest Outcome wins, safety override)": D6–D8.
- No change to existing ADRs. CONTEXT.md gains a UI-label column (Copywriter, PRD risk), not an ADR.

### Flags and blockers

- **BLOCKER[product-manager]: [API-C4]** adds `submissionState`, `submissionKind`, `sampleState`, `latestOutcome` and `requestForAction` to `GET /v1/applications`. These are additive and read-only, and required by AC-6.2 without N+1 requests. The owner accepted only C1–C3, so C4 needs owner acceptance before the contract task starts. There is no fallback: per-card `/applications/:id/submission` returns 409 for non-Operators.
- **Flag for owner and Security, within C3 (not a blocker if C3's intent covers invited users):** the Draft path of manual-complete is exempt from `ConvertedFeature("submission")`, so invited non-Operators can move Draft → Applied. The blocked path keeps the gate.
- **Flag for Designer (the PRD assumption applies, no blocker):** document generation needs `candidate_contact.full_name` (`contact_details_missing`), so the full-name field moves onto `/welcome`.
- **Flag for Designer and Copywriter:** the board needs plain words for "waiting to send automatically" (queued items with Advanced off). Each Move-to refusal needs a reason line, and "Needs you" nav entries need a label per page.

### TL;DR for downstream agents

EPIC-0011 is a web-presentation epic over unchanged backend behaviour, inside the existing modular monolith.

- **Advanced flag.** It is a new RLS table, `candidate_view_setting`, created by migration `0033-simplify-eve`. The migration seeds the Operator on and existing invitees off with the "simpler now" note due. A missing row means off. The table is exposed on `GET /v1/me`, written by `PUT /v1/me/advanced` and `POST /v1/me/notes/:note/dismiss` [C2].
- **The invariant.** The server enforces `automatic_enabled ⇒ advanced_enabled` both ways, under one lock order (`activation_state` then `candidate_view_setting`).
- **No flash.** The web reads `/v1/me` in parallel with the session in `RequireSession`, renders nothing Advanced until it settles, and falls back to off.
- **Vocabulary and board.** Status words are exhaustive web-only functions. The board is derived from four new read-only list fields [C4, needs owner OK]. Moves map to manual-complete [C3: Draft path, open to all Candidates], a new Outcome [C1 adds `offer`], or an edited Outcome.
- **Routes.** No public route changes. Legacy in-app routes redirect or keep loading with an Advanced note.
- **Backend Engineer:** C3's guard split and the D4 lock order are the two places a mistake is a safety bug.
- **DevOps:** add the 0033 schema marker and take a verified backup before the constraint change. The rollback is image-only and the table is harmless to old code.
- **Security:** review the C3 guard split, the RLS policy on the new table, and that no `/v1/me` field leaks another Candidate's state.
