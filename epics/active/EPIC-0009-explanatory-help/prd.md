# EPIC-0009 PRD: Explanatory help for permitted use and LinkedIn limits

Scope source: `.runs/epic-0009/scope.md` (owner approval 2026-10-30T09:43Z). Base `origin/main` 91109b4.

### Problem statement

The Candidate meets two rules that Eve enforces without explaining them. First, on Job Sources (`/sources`), a remote-job board cannot be enabled until it is "Mark verified" with a "Basis for permitted use". The dialog shows only two labels and two required fields (`apps/web/src/features/manage-job-source/ui/mark-verified-dialog.tsx:54-90`; labels in `apps/web/src/entities/job-source/model/copy.ts:38-44`). It has no description and no field help. The refusal says what to do, not why (`copy.ts:36`, rendered at `remote-boards-table.tsx:99-114`). The rule exists because Eve reads each board automatically every day, and each source's terms must allow that (EPIC-0001 `prd.md:42`, `prd.md:84`; `CONTEXT.md:193`). The UI never says so. Second, on the Hiring view (`/stack-posts?view=hiring`), Eve never reads LinkedIn: it builds search links that open in the Candidate's browser, checks a pasted employer link, and lists post snippets from Google Alerts feeds (EPIC-0007 `prd.r2.md:78-86`). Today's copy states fragments ("Search hints for LinkedIn and Google", `hiring-copy.ts:31`; "never opens LinkedIn", `hiring-copy.ts:118`). The C-HP-HINT note renders only in the links section's ready state (`hiring-search-links-section.tsx:128-143`). No surface answers the owner's question: "so right now, I won't be able to see LinkedIn posts that match my job criteria?" The owner asked for explanations: "there should be tooltips that explains this". Without them, the Candidate cannot make an informed verification or understand what the Hiring view does.

### Goals

- A Candidate who opens the Mark verified dialog can say, without leaving it, why verification is needed and what to type as the basis.
- A Candidate on Job Sources can see why "Not verified" blocks Enabled before and after a refused toggle.
- A Candidate on the Hiring view can answer "Why doesn't Eve show me LinkedIn posts directly?" and name the three workarounds: search links, Check this job and Hiring Alert feeds.
- Every explanation works by mouse, keyboard, touch and screen reader at 375px and 1280px.
- Zero change to API, contracts, schema, verification rules or network behaviour.

### Non-goals

- No API, contract, schema or server behaviour change. No new endpoint or field. Verification rules stay as they are: a required date and basis, the 2,000-character Job Source basis, and the 500-character Alert feed basis.
- No change to what Eve fetches. Eve still makes zero requests to linkedin.com or to Google search, results or redirect pages (EPIC-0007 `prd.r2.md:81`, `:86`). No LinkedIn integration.
- No hover-only tooltips. The approved pattern is an always-visible help line plus a click/tap (i) popover. `shared/ui/tooltip.tsx` is not used for this content.
- No edits to the Alert feed verification dialogs (`verify-alert-source-dialog.tsx`), the Stack posts view, or EPIC-0007/0008 copy slots. See Scope decision.
- No legal advice. The help explains what the record means. It never states that a given board or Google Alerts is permitted.

### Scope decision: Alert feed and Hiring feed verify dialogs

These dialogs are out of scope for edits. They already carry a dialog description and a basis help line (`verify-alert-source-dialog.tsx:123`, `:158`; `hiring-copy.ts:137`, `copy.ts:89-96`). The dialog is one shared component used by both Stack posts and Hiring lists (`verify-alert-source-dialog.tsx:29`, `:74`). Editing it changes the Stack posts view, which the owner did not include. On the Hiring view, the new (i) explanation (surface 3) says in one point why Hiring Alert feeds need a permitted-use record. That covers the Hiring Alert feeds explanation the owner allowed. A matching (i) popover in both feed dialogs is in the Future backlog.

### Future backlog

- **Why-popover in Alert feed verify dialogs.** Add the same (i) "why" to both feed verification dialogs. Deferred: the shared component also changes the Stack posts view, which is out of the approved scope. Worth it: it gives one consistent explanation of "permitted use" everywhere. Prerequisite: this epic's help pattern and copy shipped.
- **Shared HelpPopover primitive in `shared/ui`.** Deferred: the Architect decides whether this epic adds it or composes `popover.tsx` locally. Worth it: future help stays consistent and accessible. Prerequisite: two or more call sites.
- **Help on the Employer list approval.** Deferred: the owner raised no confusion there. Worth it: approval also starts automated reads. Prerequisite: none.
- **"Learn more" page for Eve's data rules.** Deferred: it needs a new route and SEO review. Worth it: one place to link from every popover. Prerequisite: a public or in-app docs route.
- **Basis character count on Job Sources.** Deferred: it changes the dialog's behaviour, not just its explanation. Worth it: it matches the Alert feed dialog. Prerequisite: none.

### Target users

The signed-in Candidate (the owner or an invitee). She sets up Eve once and returns daily. She is technical but not a lawyer. She wants to know what Eve can and cannot do before trusting it with applications.

### User stories

1. As a Candidate, I want the Mark verified dialog to say why verification is needed, so that I understand what I am confirming.
2. As a Candidate, I want guidance and examples for the basis field, so that I know what to write.
3. As a Candidate, I want Job Sources to say why an unverified board cannot be enabled, so that a refusal does not surprise me.
4. As a Candidate, I want the Hiring view to explain that Eve cannot read LinkedIn, so that I know why matching posts do not appear automatically.
5. As a Candidate, I want the Hiring view to say how search links, Check this job and Hiring Alert feeds work around that, so that I can still find hiring posts.
6. As a keyboard, touch or screen-reader user, I want every explanation reachable and readable, so that no one depends on hover.

### Explanation content requirements (what each surface must convey; the Copywriter writes the words)

**S1. Mark verified dialog** (`mark-verified-dialog.tsx`)
- Dialog description, always visible, under the title: Eve reads this board automatically every day, so its terms must allow that first. Saving records that you checked.
- Basis help line, always visible, under the basis field: what to write (where you checked and what it says), with at least one short example.
- (i) popover next to the basis label or in the description: the longer "why".
  - Automated reading of a site can break its terms.
  - Eve reads a board only after this record exists.
  - The record keeps a dated trail of what you checked.
  - Two or three basis examples: a terms or API page with its section, a written permission email, and a public-feed or API policy.
  - The examples are illustrative formats, not claims that any board is permitted.
  - The record does not change what Eve reads beyond that board.
- Never say the basis is legal advice or that Eve checked the terms.

**S2. Job Sources page** (`remote-boards-table.tsx`, Remote-job boards section)
- One always-visible help line for the section: each board must be verified for permitted use before Eve reads it, and "Mark verified" records that.
- An (i) popover, with one trigger for the section, not one per row: same reason in more depth, and what happens after verification (you can enable the board; discovery reads it daily at 08:00 WAT).
- The refused-Enable message (`copy.ts:36`) gains the reason ("why"), kept on one or two lines, and keeps its "Mark verified" action.
- Existing row states (Not verified badge, Verified text, Remotive's `unavailableReason`) keep their current text.

**S3. Hiring view** (`stack-posts-page.tsx` `HiringView`, `:123-151`)
- One always-visible line at the top of the Hiring view, shown in every state of the links section (loading, error, no Role family, ready): Eve doesn't open or read LinkedIn, so it can't list LinkedIn posts that match your criteria by itself. Here are the ways to find them.
- An (i) popover with the full answer:
  - Why: LinkedIn's terms restrict automated access, so Eve makes no request to linkedin.com.
  - Hiring search links open LinkedIn and Google searches in your own browser, where you're signed in.
  - Check this job: paste the employer's application link from a post; Eve checks that job with your usual rules.
  - Hiring Alert feeds: Google Alerts sends post snippets Google has found. Eve reads them four times a day after you record permitted use. They're not complete and Eve hasn't vetted them.
  - Each point that names a section offers an in-page link to it (the existing `focusSection` behaviour, `stack-posts-page.tsx:307`) where that section is on the page.
- Existing C-HP-* strings stay unchanged (C-HP-HINT is marked "must not be shortened", `hiring-copy.ts:30`).

### Acceptance criteria

Mark verified dialog (stories 1, 2)
- [ ] **AC-1** The Mark verified dialog shows a description under its title, and the dialog's accessible description (`aria-describedby` via `DialogDescription`) contains that text.
- [ ] **AC-2** A help line with at least one example is visible under the basis field without any interaction, and is in the textarea's `aria-describedby` alongside the error id when an error is shown.
- [ ] **AC-3** The dialog contains exactly one (i) trigger. Activating it opens a popover with the S1 "why" points and 2–3 basis examples. Closing it leaves the typed date and basis unchanged.
- [ ] **AC-4** Submitting still sends exactly `{ verifiedOn, basis }` to the same endpoint, and the existing required-field errors and focus order are unchanged (existing `job-sources.test.tsx:122-145` passes unmodified).

Job Sources page (story 3)
- [ ] **AC-5** The Remote-job boards section shows one always-visible help line saying a board must be verified for permitted use before Eve reads it.
- [ ] **AC-6** The section has exactly one (i) trigger, not one per row. Its popover gives the reason and what happens after verification.
- [ ] **AC-7** Toggling Enabled on an unverified board shows a refusal that states the reason and still offers "Mark verified". The message remains `role="alert"` and stays linked to the switch through `aria-describedby`.
- [ ] **AC-8** Not verified, Verified and Remotive `unavailableReason` rows render the same text as before.

Hiring view (stories 4, 5)
- [ ] **AC-9** The Hiring view shows the S3 always-visible line in each of these links-section states: loading, error, no Role family and ready.
- [ ] **AC-10** The Hiring view has one (i) trigger for the S3 explanation. Its popover covers all four S3 points: why, search links, Check this job and Hiring Alert feeds (including the permitted-use record).
- [ ] **AC-11** Each popover link to a section moves focus to that section's heading and keeps `?view=hiring` (and `family`) in the URL.
- [ ] **AC-12** All existing C-HP-* and `stackPostsCopy` strings are byte-for-byte unchanged. The Stack posts view renders no new help.

Accessibility (story 6)
- [ ] **AC-13** Each (i) trigger is a `<button>` with an accessible name that says what it explains (not just "info"). It opens on click, tap, Enter and Space, never on hover alone, and exposes `aria-expanded`.
- [ ] **AC-14** When a popover opens, focus moves into it or its content is announced. Escape and outside click close it, and focus returns to the trigger. Escape inside a popover in the Mark verified dialog closes only the popover, not the dialog.
- [ ] **AC-15** Popover content is readable by screen readers (labelled dialog or region with its title). Links inside it are reachable by Tab.
- [ ] **AC-16** At 375px and 1280px, help lines wrap without horizontal scroll. Popovers stay in the viewport and scroll internally if long. Triggers meet 40–44px touch targets on coarse pointers (DESIGN.md:64). Text meets WCAG 2.2 AA contrast. Reduced motion is honoured.

Safety and invariants
- [ ] **AC-17** No new network request is made by any help element. A test asserts zero requests to linkedin.com and google.com hosts while the S3 popover is opened (EPIC-0007 `prd.r2.md:81`).
- [ ] **AC-18** No file under `apps/api`, `packages/contracts` or database migrations changes. New strings live in the entity copy files (`entities/job-source/model/copy.ts`, `entities/stack-post/model/hiring-copy.ts`) under Copywriter slot keys.
- [ ] **AC-19** No help text claims that a board or Google Alerts is permitted, that Eve checked any terms, or that it offers legal advice. The Copywriter and the code reviewer confirm this against the copy deck.

### Accessibility requirements (summary)

The pattern is a visible help line plus a click/tap (i) popover built on `shared/ui/popover.tsx` (Base UI). It must have keyboard parity (Tab, Enter/Space, Escape), touch parity (tap to open, tap outside to close), and screen-reader parity (named trigger, `aria-expanded`, labelled content, focus return). Escape is layered inside the Mark verified dialog. There is no hover-only content. It is verified at 375px and 1280px. Coarse-pointer targets are 40–44px. WCAG 2.2 AA applies (DESIGN.md:64).

### Fast-lane record

- **Copywriter: yes.** Trigger: new user-visible strings on three surfaces (S1, S2, S3: help lines, popover bodies, trigger accessible names, the revised refusal). The Designer lists the copy slots.
- **SEO: no.** Public routes changed: no. `/sources` and `/stack-posts` are authenticated app routes (`apps/web/src/app/router/routes.tsx:63`). No metadata or crawl change.

### Assumptions

- "Tooltip" in the owner's request means the approved inline line + (i) popover, per `scope.md:4`.
- Remote-job board verification is recorded per the existing behaviour. The help does not state who else can see the basis (see Q2).
- The refused-Enable message may change wording (new slot or revised C-SRC-3). The label "Basis for permitted use" stays, because it matches the Alert feed dialogs (`copy.ts:93`).

### Open questions

1. **Change the refusal text (C-SRC-3) or add a separate line?** Non-blocking. Recommended: revise C-SRC-3 in place to include the reason. Update the one test that asserts it. One message is clearer than two.
2. **Is a Job Source verification shared across Candidates (Operator catalog, EPIC-0002 `prd.md:172`) or per Candidate?** Non-blocking for the PRD; the Architect confirms. Recommended: the help avoids any claim about who sees the basis until confirmed.
3. **Placement of the S3 line: view-level above Hiring search links, or inside each section?** Non-blocking; the Designer decides. Recommended: view-level, once, directly under the tabs. This satisfies AC-9 in every links state without repeating text.
4. **Add a shared `HelpPopover` in `shared/ui` now?** Non-blocking; the Architect decides. Recommended: yes, one small composition over `popover.tsx` used by all three surfaces, so AC-13 to AC-16 are met once.
5. **Should the S3 popover name LinkedIn's terms as the reason?** Non-blocking. Recommended: yes, factually ("LinkedIn's terms restrict automated access") without legal interpretation, matching EPIC-0001 `prd.md:42`.

### TL;DR for downstream agents

EPIC-0009 is a frontend copy-and-UI epic. It adds explanations to three surfaces with the approved pattern: an always-visible help line plus a click/tap (i) popover on `shared/ui/popover.tsx`, never hover-only. (1) The Mark verified dialog on Job Sources gains a description, a basis help line with an example, and an (i) "why" with basis examples. (2) The Remote-job boards section gains one help line and one (i), and the refused-Enable message states why. (3) The Hiring view gains one always-visible line and one (i) explaining that Eve never reads LinkedIn, and how Hiring search links, Check this job and Hiring Alert feeds (with their permitted-use record) work around that. There is no API, contract, verification-rule or network change: Eve still never requests linkedin.com or Google search. The Alert feed verify dialogs and the Stack posts view are unchanged, and existing copy strings stay byte-for-byte. The Copywriter runs (new strings); SEO is skipped (Public routes changed: no). ACs AC-1 to AC-19 are the test basis.
