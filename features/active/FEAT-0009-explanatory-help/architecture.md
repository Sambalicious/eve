# EPIC-0009 Architecture: explanatory help (frontend only)

Inputs: `prd.md`, `design-spec.md`, `copy-deck.md`, `gherkin/*.feature`. Base `origin/main` 91109b4. Base UI checked in installed `@base-ui/react` 1.9.0 (`apps/web/node_modules/@base-ui/react`).

### Core technical problem

Layered dismissal and focus. One non-modal Base UI Popover is used three times, once inside a modal Base UI Dialog (Mark verified). Escape and outside click must close only the popover there, focus must return to the trigger, and S3 section links must close the popover without returning focus. The rest is copy placement and layout.

### Architecture decision

A single presentational component, `HelpPopover`, in `apps/web/src/shared/ui/help-popover.tsx`, built on `shared/ui/popover.tsx` and `Button`. It goes in `shared/ui`, not in `components`, because it has no domain knowledge. Each surface passes in its own strings and body. Three call sites meet the PRD's backlog condition (two or more), and AC-13 to AC-16 are then proven once. Ruled out: three local compositions, which would give three copies of the a11y logic. Also ruled out: `tooltip.tsx` and `hover-card.tsx`, which open on hover (PRD non-goal).

### System context diagram

```
Candidate (mouse/keyboard/touch/SR)
  │
  ▼  apps/web (no new request; no API, contract or schema change)
pages/job-sources ──► features/manage-job-source ──► RemoteBoardsTable (S2), MarkVerifiedDialog (S1)
pages/stack-posts ──► HiringView (S3)                      │
        │                                                  │
        └──────────────► shared/ui/help-popover ◄──────────┘
                             └─► shared/ui/popover (Base UI Popover) + shared/ui/button
copy: entities/job-source/model/copy.ts (S1, S2) · entities/stack-post/model/hiring-copy.ts (S3)
      · "Close help" default in shared/ui/help-popover.tsx
```

### Component API

```ts
// shared/ui/help-popover.tsx
interface HelpPopoverProps {
  triggerLabel: string            // *-WHY-TRIGGER-SR; aria-label on the (i) <button>
  title: React.ReactNode          // PopoverTitle; labels the role="dialog" popup
  children: React.ReactNode       // body: paragraphs, list, note (caller-owned)
  closeLabel?: string             // default "Close help" (C-EH-POPOVER-CLOSE)
  open?: boolean; onOpenChange?: (open: boolean) => void  // controlled, for S3 links
  finalFocus?: PopoverPrimitive.Popup.Props["finalFocus"] // S3: false after a "Go to" link
  className?: string              // trigger wrapper
}
```

- Trigger: `PopoverTrigger render={<Button variant="ghost" size="icon-sm" className="pointer-coarse:size-10 -my-1 pointer-coarse:-my-2.5" />}` with lucide `Info` (`aria-hidden`). There is no `openOnHover`. Base UI sets `aria-expanded` and `aria-haspopup`.
- Root: `modal={false}` (the default). The page stays usable, as AC-14 requires.
- Popup: `PopoverContent side="bottom" align="start" sideOffset={6} collisionPadding={16}`, `w-[min(22rem,calc(100vw-2rem))]`, `max-h-[min(30rem,var(--available-height))]`, pinned header plus a scrolling body, `motion-reduce:animate-none`. `initialFocus` moves focus to the popup (`tabIndex=-1`), so the title is read first (`PopoverPopup.d.ts:37-47`; touch already focuses the popup).
- The help line is a caller sibling, `flex items-start gap-1`. `HelpPopover` never renders the line, so the trigger name stays out of `aria-describedby`.
- `popover.tsx` stays unchanged. Its `className` merges through `cn`.
- S3 links are plain `<a href="#id">`. On click: `preventDefault`, then `onOpenChange(false)` with `finalFocus={false}`, then `focusSection(id)` on the next frame. `focusSection` is at `pages/stack-posts/ui/stack-posts-page.tsx:307`. The S3 body is built in the page, so it reuses `focusSection` and the section ids: `CHECK_THIS_JOB_SECTION_ID` (`features/paste-job-link/ui/check-this-job-section.tsx:7`), `HIRING_ALERT_FEEDS_SECTION_ID` (`features/manage-alert-feeds/ui/hiring-alert-feeds-section.tsx:11`) and the search-links id from `components/stack-search-links`. No URL change, so `?view=hiring&family=` is kept (AC-11).

### Base UI behaviour inside the Dialog (verified in source)

- **Escape.** `useDismiss` closes on Escape from three places: the floating `onKeyDown` (`floating-ui-react/hooks/useDismiss.js:498`), the reference `onKeyDown` (`:493`) and a `document` keydown listener (`:475`). `bubbles.escapeKey` defaults to `false` (`:29-33`), so after closing it calls `event.stopPropagation()` (`:117-118`). The popover popup and trigger are React descendants of the Dialog popup. When focus is in the popover or on (i), the popover's React handler runs first and stops propagation. The Dialog's floating `onKeyDown` and its document listener then never see the key. Result: Escape closes only the popover.
- **No shared FloatingTree.** `PopoverRoot` creates its own `FloatingTree` (`popover/root/PopoverRoot.js:92-102`). The Dialog tracks only nested dialogs (`dialog/root/useDialogRoot.js:26-28`). So `hasBlockingChild` (`useDismiss.js:83-87`, `:109`) does not link them. The stopPropagation path above is the only guarantee, and the Frontend test must prove it (AC-14).
- **Focus leaving the popover.** A non-modal popover closes on focus-out (`FloatingFocusManager.js:231-336`). So when focus moves back into the dialog, the popover is already closed, and Escape there closes the dialog, as it should.
- **Outside click on the dialog surface.** The popover's capture-phase `pointerdown`/`click` listeners close it (`useDismiss.js:475`). The Dialog's own outside press only fires outside the Dialog popup. A click inside the dialog therefore closes only the popover.
- **Portal and z-index.** `FloatingPortal` mounts into the parent portal node when there is one (`floating-ui-react/components/FloatingPortal.js:42`, `:64`). Inside the Dialog, the popover mounts in the dialog's portal, after the dialog popup in DOM order. Both use `z-50` (`popover.tsx` Positioner, `dialog.tsx:33`, `:55`), so later DOM order paints the popover on top. No z-index change is needed. The 1280px and 375px e2e checks confirm this visually.
- **Focus return.** The default `finalFocus` returns focus to the trigger (`PopoverPopup.d.ts:49-57`).

### Copy placement (FSD check)

The Copywriter's placement is correct, with one correction.

- Correct: C-EH-VERIFY-*, C-EH-SRC-* and the revised C-SRC-3 go in `entities/job-source/model/copy.ts`. C-EH-HIRING-* goes in `entities/stack-post/model/hiring-copy.ts`. Each is read only by its own feature or page (`features/manage-job-source`, `pages/stack-posts`). No entity imports another entity.
- **Correction: C-EH-POPOVER-CLOSE goes in `shared/ui/help-popover.tsx` as the default `closeLabel = "Close help"`.** It does not go in an entity copy file. All three surfaces share it, `shared` cannot import from `entities` (ESLint boundaries, `apps/web/eslint.config.js:9-12`), and job-source and stack-post cannot import each other. Precedent: `shared/ui/load-error-alert.tsx:12-13` keeps its default strings in the component. Callers do not pass it.
- Unchanged byte for byte: every C-HP-* string, `stackPostsCopy`, C-SRC-2/4, C-VAL-SRC-1. One existing test changes: the one that asserts the old C-SRC-3 text (PRD Q1).

### PRD Q2: remote board verification is installation-wide and Operator-only

- `remote_board` has no `candidate_id`. Its key is the board key (`apps/api/src/db/migrations/0004-discovery.ts:60-74`). It is not in `CANDIDATE_TABLES` (`apps/api/src/db/migrations/0016-multi-candidate.ts:48-72`), so it has no RLS (`0017-row-level-security.ts:40`). The registry test names it a shared table (`apps/api/test/cross-candidate-registry.int-spec.ts:73`).
- The verify and enable routes are `@OperatorOnly()` (`apps/api/src/discovery/discovery.controller.ts:44-56`). The guard doc reads "installation-wide shared state (… the remote board catalog …). Anyone but the Operator gets 404" (`apps/api/src/auth/operator-only.guard.ts:10-15`). The registry case lists it as "operator-only, a non-Operator gets 404" (`apps/api/test/cross-candidate.cases.ts:124-125`).
- The write updates the single shared row (`apps/api/src/discovery/discovery.repository.ts:596-597`). Discovery reads any board that is enabled, available and verified (`discovery-pipeline.ts:94`).
- **What help text may say:** "this board", "Eve reads this board", "the record notes the date and what you checked". **What it may not say:** "only you see it", "yours", "your boards" or "covers only you". Each would be false. The basis is shown to every signed-in Candidate who opens `/sources` (`GET` has no role guard, `discovery.controller.ts:30-34`). The copy deck already meets this rule (`copy-deck.md` scan: no "only you", "shared" or "anyone"). "It covers only this board" (C-EH-VERIFY-WHY-P2) is true. Do not copy the Hiring feed's "Only you see the basis" (`hiring-copy.ts:138`) into S1 or S2.
- Note for Frontend and QA, not a blocker: a non-Operator who opens Mark verified gets a 404 on save, and the current UI shows the generic failure toast (`features/manage-job-source/model/use-manage-remote-board.ts:36`). This is existing behaviour and stays out of scope. The help must not promise that every Candidate can verify.

### Key design decisions

| Decision | Choice | Rationale | Reversibility |
|---|---|---|---|
| Component home | `shared/ui/help-popover.tsx` | Domain-free, 3 call sites | Easy |
| Modality | Non-modal Popover in a modal Dialog | Escape and outside click layer correctly (above) | Easy |
| Strings | Entity copy files; shared close label in component | FSD boundaries | Easy |
| Data, API, cache, auth, deploy | None changed | Copy and UI only (AC-18) | n/a |

### Data flow

1. S1: the Candidate opens (i), reads, presses Escape, and focus returns to (i). Form state stays in `VerifyForm` (`mark-verified-dialog.tsx:32-37`), and the popover does not touch it. Submit sends `{ verifiedOn, basis }` as before. The basis textarea's `aria-describedby` becomes `"{help} {error?}"`.
2. S2: (i) sits in the Section description slot (`shared/ui/section.tsx` `description`). The refusal row is unchanged apart from the new C-SRC-3 text.
3. S3: the line and (i) render once in `HiringView`, above `HiringSearchLinksSection` (`stack-posts-page.tsx:123-151`). They are independent of the links query state, so AC-9 holds in every state. Links close the popover and focus the section heading. There is no fetch.

### Public routes changed

`no`. Only the authenticated routes `/sources` and `/stack-posts` change (`apps/web/src/app/router/routes.tsx:63`). Rendering is unchanged (client SPA). SEO stays skipped.

### Testing approach

- **Vitest + RTL + MSW** (`apps/web/src/app/__tests__`):
  - New `shared/ui/help-popover.test.tsx`: named trigger, `aria-expanded`, open by click/Enter/Space and not hover, focus into the popup, Escape and outside click close it and focus returns, controlled close with `finalFocus={false}`.
  - Extend `job-sources.test.tsx`: S1 description and `aria-describedby`, basis help id, one (i), Escape in the popover leaves the dialog open with values kept (AC-14), payload unchanged (AC-4; `:122-145` stays green), S2 line plus one (i), revised C-SRC-3 alert.
  - Extend `hiring-view.test.tsx` with `hiring-view-helpers.tsx`: the line in the loading, error, no-family and ready states. Links keep `view`/`family` and focus headings. Stack posts view has no help (AC-12).
  - Copy scan unit test (AC-19) over the two copy files.
- **Playwright (`apps/e2e`)**:
  - Extend `tests/outbound-and-separation.phase1.spec.ts` with an OUT1 row: open the S3 popover and follow each link. Assert with `recordRequests` and `isForbiddenHost` (`support/hiring-page.ts:66-80`) and `outboundRequests` (`support/db.ts`) that no linkedin.com or google.com request is made (AC-17).
  - Extend `tests/hiring-view.phase1.spec.ts`, reusing its `for (const width of [375, 1280])` pattern (`:58`) and `HiringLinksPage`: keyboard open/close, popover inside the viewport, no horizontal scroll.
  - Add `tests/job-sources-help.epic9.spec.ts` for S1 and S2 at 375 and 1280, signed in as `ADA` (Operator, `support/stack.ts:9`). Cover Escape layering in the real browser.

### Scalability and constraints

None at runtime. Static strings and one portal per open popover. The limit is copy length at 375px. The body scrolls internally (`max-h`).

### Hard-to-reverse decisions

None. All changes are component and copy changes, revertible in one commit.

### What this design defers

- (i) in the Alert feed verify dialogs.
- A non-Operator Mark verified state: hide the button or show a specific error.
- Adopting `OverlayHeader` in Mark verified.
- A "Learn more" route.

### Risks

1. **Escape layering depends on stopPropagation and React tree order, not a shared FloatingTree.** A Base UI upgrade could change this. Mitigation: the RTL test and the e2e test both assert that the dialog stays open.
2. **Focus is in the dialog while the popover is open.** Covered by close-on-focus-out. Test Tab out of the popover, then Escape: the dialog closes, which is expected.
3. **Inaccurate ownership claims (Q2).** Any copy edit that adds "your" or "only you" to S1 or S2 is false. The reviewer checks it against this section.
4. **`-my` negative margins on the trigger** can overlap adjacent rows on coarse pointers. Designer review checks this at 375px.
5. **Non-Operator Candidates see the S1 and S2 help but cannot verify.** This is existing behaviour, flagged as a backlog item.

### TL;DR for downstream agents

Frontend-only. Add `shared/ui/help-popover.tsx`: a ghost (i) `Button` trigger plus a non-modal Base UI popover. It takes props `triggerLabel`, `title`, `children`, `closeLabel` (default "Close help"), optional `open`/`onOpenChange`/`finalFocus`. Use it on S1 (Mark verified), S2 (Remote-job boards section) and S3 (Hiring view, above the links section). Copy goes in `entities/job-source/model/copy.ts` and `entities/stack-post/model/hiring-copy.ts`. The one correction: "Close help" lives in the shared component, not an entity file. Base UI source shows Escape inside the popover stops propagation, so the Dialog stays open. A test must prove it. Remote board verification is installation-wide and Operator-only (`remote_board` has no `candidate_id`; routes are `@OperatorOnly`), so help must never say "only you" or "yours". No API, contract, schema, network or route change. Public routes changed: no. Engineer: keep `popover.tsx` untouched and prove AC-14 in RTL and Playwright. DevOps: nothing to do. Security: verify AC-17 (no linkedin.com or google.com request) and the AC-19 copy claims.
