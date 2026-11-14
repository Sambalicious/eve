# EPIC-0004 Design Spec: Job criteria in Settings

> **Revision r2** (resolves the `design-review.md` NIT (designer): "Technologies not checked" used `CircleDashed`, the same icon as the adjacent "Unverified: {rule}" labels, and records user decision D1 from `prd.r3.md`). Two changes only.
> 1. **Icon.** "Technologies not checked" (row badge and detail badge) uses `CircleQuestionMark` instead of `CircleDashed`. Tone (outline), weight (plain) and copy are unchanged. Rationale in Status map.
> 2. **Slice 8 coexistence (D1).** Slice 8's role-family and title-keyword controls on Postings (`features/filter-postings`, on `origin/main`) stay. They are list navigation, not Job criteria. The criteria empty state on Ranked shows only when no posting meets the Job criteria at all (`criteriaEmptyState`, which ignores the slice 8 selection). When a slice 8 selection hides the criteria-matching postings, slice 8's own filter-empty state shows instead.
> Changed sections: Input line, J5 steps 1 and 4, References (Unify row), B2 (Primary action, Row label style, wireframe legend, new "Empty-state precedence" block), Inventory (row label and criteria empty state rows; icons line), Feedback matrix (not-checked rows, new slice 8 row), Status map, Interaction patterns ("Empty"), Accessibility ("Postings"), Open design questions (new item 6), TL;DR. Everything else is identical to `design-spec.r1.md`.

> **Revision r1** (resolves `design-review.md` BLOCKER 2, `BLOCKER[designer]`: a `500 internal_error` save showed "Something went wrong." verbatim, so the deck's recovery line never appeared for the most likely save failure). One change only: save-failure routing in the Job criteria section. The API `error.message` is rendered verbatim (`C-JC-SAVE-ERR-API`) **only for 4xx** responses; field-level 400 errors still map to their fields. Every 5xx and every network failure shows `C-JC-SAVE-ERR-NET` "Couldn't save your job criteria. Nothing changed. Try again." and never the server message. Changed sections: J2 steps 1 and 4, B1 reading order item 5, Save error panel in the inventory, Feedback matrix (save-failure rows), Copy slots `C-JC-SAVE-ERR-API` and `C-JC-SAVE-ERR-NET` conditions, Worst-case "Save error alert" row, Gherkin coverage note, Blockers (two follow-ups), TL;DR "Errors" line. Copy strings are unchanged. Everything else is identical to `design-spec.md`.

Input: `prd.r1.md` (r2: `prd.r3.md` AC 6.1, 6.3 for D1), `gherkin/*.feature`, `DESIGN.md`, `CONTEXT.md`, EPIC-0001 `design-spec.r4.md`, EPIC-0002 `design-spec.r2.md` (F4, S4). Grounded in the built UI on the current branch. The app shell, Settings 960px column, `Section layout="split"`, Postings table/card list and posting detail grid are approved; this spec composes inside them and changes no layout or breakpoint.

### UX flows

#### Prerequisites

Signed-in dashboard session (EPIC-0001 F0). Unauthenticated visits to `/settings` or `/postings` go to sign-in; an expired session on save goes to sign-in with the existing `C-AUTH-2` copy ("Your session ended. Sign in with Google again to continue where you left off.").

#### J1. Set Job criteria (happy path, user stories 1, 2, 5)

1. Candidate opens `/settings` (or `/settings#job-criteria`; `useScrollToHash` scrolls the section into view once all Settings queries succeed). Section order: Location and work authorization, **Job criteria**, Contact details, Monthly cost.
2. The section loads stored values: Match input shows the number (70 on a migrated install); both lists show their chips or the empty line `C-JC-LIST-EMPTY`. With both lists empty the helper `C-JC-TECH-OFF` sits under Technologies.
3. Candidate edits Minimum core Match (types a number).
4. Candidate types "React" into the Frameworks input and presses Enter (or activates "Add"). The entry is validated at once (AC 3.1 to 3.3). Valid: a chip appears at the end of the list, the input clears and keeps focus, the counter updates, a polite live region says `C-JC-LIVE-ADDED`.
5. Candidate removes a chip with its × button (mouse or keyboard). The chip leaves, focus moves per the focus rule (Accessibility), live region says `C-JC-LIVE-REMOVED`.
6. Candidate activates "Save" (`C-JC-SAVE`). Client validation runs on the Match field and on any pending, un-added text in either list input (see J3). On pass: PUT with CSRF token; button shows spinner and `C-JC-SAVING`; inputs become read-only and chip remove buttons `aria-disabled` while the request runs (up to 5 s, AC 5.5).
7. Success: toast `C-JC-SAVED` ("Saved."). Form state is replaced by the response (trimmed, stored spelling). Postings queries are invalidated so the next visit to `/postings` shows re-decided statuses. No other section is touched; unsaved edits in Contact details stay on screen.

#### J2. Save fails (most common failure, AC 1.3)

1. Save returns an error (400 field error, other 4xx such as 403 CSRF, 409, 5xx, network).
2. Every typed value and chip stays exactly as the Candidate left it. Stored values and posting statuses are unchanged (server guarantee).
3. 400 with a field-level error: mapped to that field (Match → `C-JC-MATCH-ERR` under the input; list + position → the chip at that position gets `aria-invalid` and an error line under that list naming the entry, `C-JC-ERR-DUP-SERVER` or the matching entry error). Focus moves to the first invalid control.
4. Any other error: inline destructive `Alert` directly above the Save button. Its text depends on the failure class, decided by HTTP status, never by whether a message is present (r1):
   - **4xx with `error.message`** (403 CSRF, a 400 that maps to no field, other 4xx): the message verbatim (`C-JC-SAVE-ERR-API`). These messages name a cause the Candidate can act on, e.g. "The request is missing a valid CSRF token.". 409 keeps its own handling (J4).
   - **4xx without a message:** `C-JC-SAVE-ERR-NET`.
   - **Any 5xx** (with or without body or message) and **any network failure** (no response, timeout, aborted, unparseable body): `C-JC-SAVE-ERR-NET` "Couldn't save your job criteria. Nothing changed. Try again.". The server message (e.g. "Something went wrong.") is never shown; it gives no cause, no next action, and doesn't confirm that nothing was stored (AC 1.3).
   The alert is not a toast because the Candidate must act and the input is still on screen. It clears on the next Save attempt.
5. 401 `session_expired` / `unauthenticated`: existing global handling, redirect to sign-in.

#### J3. Validation (AC 2.2, 3.1 to 3.3)

- **Match field.** Validated on Save only, then re-validated on every change once an error is showing (so the error clears as soon as the value is fixed). Trim first; after trimming only `0`–`9` allowed, value 1–100. Any refusal shows `C-JC-MATCH-ERR`, sets `aria-invalid`, focuses the field, blocks the PUT. Not validated on blur: typing "1" on the way to "100" must not flash an error.
- **List entry.** Validated on add (Enter or "Add"). Trim, then check in this order and show the first failing message under that list's input: empty → `C-JC-ERR-EMPTY`; list already has 20 → `C-JC-ERR-FULL`; over 40 chars → `C-JC-ERR-LONG`; disallowed characters → `C-JC-ERR-CHARS`; duplicate in either list after normalisation → `C-JC-ERR-DUP`. The refused text stays in the input so the Candidate can fix it. The error clears when the input text changes.
- **Pending text on Save.** If a list input holds non-blank text when Save is activated, it is added first under the same rules. If valid it becomes a chip and is saved; if invalid the entry error shows, focus goes to that input, and nothing is sent. Text is never silently dropped.
- **Normalisation in the UI** must use the same alias table as the backend (Architect exposes it to the client or the API's duplicate refusal is the fallback, see Blockers). The UI keeps the Candidate's spelling on the chip; normalisation is only for the duplicate check.
- The input is never disabled at 20 entries: Gherkin requires the 21st add to show `C-JC-ERR-FULL`. The counter `C-JC-LIST-COUNT` warns before that.

#### J4. Two tabs / stale form (AC 1.4)

1. AC 1.4: last successful save wins, no version check. Two tabs each save; both get "Saved.". No conflict UI is required.
2. Defensive only: if the API ever returns 409 (for example a serialisation failure while re-deciding, or a version check the Architect adds later), show the destructive `Alert` above Save with `C-JC-CONFLICT` and the outline button `C-JC-CONFLICT-ACTION`. Focus moves to the alert. Edited values stay until the Candidate reloads; reload refetches and replaces the form, nothing is merged (same pattern as EPIC-0002 F4 step 7). If the 409 carries a `message`, the message replaces `C-JC-CONFLICT`.

#### J5. See the effect on Postings (user stories 4, 6, 7)

1. Candidate opens `/postings`. Tabs unchanged: Ranked, Skipped and excluded, All. No Job criteria controls (no minimum core Match, frameworks, technologies or threshold control). r2 (D1): slice 8's "Search job titles" field, "Role family" menu and "Clear filters" stay exactly as built on `origin/main`; they narrow the postings a tab already holds and never change a status or skip reason.
2. Ranked lists ranked postings. A ranked posting with no technology data while the technology criterion is on carries the row label `C-JC-ROW-NOTCHECKED` (decision on PRD Open question 5, below).
3. Skipped and excluded lists each skip with its reason line in the Status cell: `C-JC-SKIP-WEAK` ("Skipped: core Match 60% is below your 70%.") or `C-JC-SKIP-TECH`.
4. Ranked empty, at least one `weak_core_match` or `technology_mismatch` skip exists, and criteria differ from defaults: `C-JC-EMPTY-TITLE`, `C-JC-EMPTY-BODY`, link `C-JC-EMPTY-ACTION` to `/settings#job-criteria`. Otherwise the existing EPIC-0001 empty states, unchanged (first-run `C-EMPTY-2`, or "Nothing eligible right now"). r2: these conditions are read with no slice 8 selection (the API's `criteriaEmptyState` counts every posting). If criteria-matching postings exist but a slice 8 selection hides them all, slice 8's filter-empty state shows instead (B2, Empty-state precedence).
5. Following the link lands on Settings scrolled to the Job criteria section with focus on its heading (`tabIndex=-1`, like Contact details).

#### J6. Inspect a posting's technologies (user story 3, AC 4.4, 4.5, 3.6)

1. Candidate opens `/postings/:id`. Under the Match panel (left column) a new section `C-JC-TECH-TITLE` "Technologies mentioned" lists each verified technology: name, its quote styled like Eligibility quotes, and the badge `C-JC-TECH-IN` when the technology criterion is on and it matches a listed entry.
2. Zero verified technologies: `C-JC-TECH-NONE`.
3. No technology data and criterion on: outline badge `C-JC-TECH-NOTCHECKED` plus `C-JC-TECH-NOTCHECKED-BODY`.
4. No technology data and criterion off: the section is not rendered (AC 3.6 hides the label everywhere, and there is no evidence to show).
5. Skipped posting: the existing reason `Alert` under the header shows the new reason line.

#### Decision: PRD Open question 5 ("Technologies not checked" placement)

Shown in **both** places, with a narrow row rule:

- **Row:** only on postings whose status is `ranked` (Ranked and All tabs), when the criterion is on and the posting has no technology data. That is the only case where the missing data changed the outcome: the posting passed a rule it was never checked against. On skipped or excluded rows the fact is irrelevant to the verdict and would push the row past 3 lines.
- **Detail page:** always when the criterion is on and the posting has no technology data, whatever its status (AC 4.5).
- `C-JC-TECH-IN` stays on the detail page only (PRD 4.4). Rows show no "In your criteria" label: on Ranked every checked posting matches by definition, so the label would repeat on every row and say nothing.

### References

Mobbin searches run: tag/chip input in settings; job match threshold and preferred technologies (search failed, 401 from Mobbin, recorded); job detail with matched skills; empty list explaining saved criteria. Public products drawn from where Mobbin failed: LinkedIn Job Preferences, Wellfound job preferences, Otta "Your preferences" skills list.

| Screen | Reference | Adopt | Reject |
|---|---|---|---|
| Settings, Job criteria lists | [Voicenotes, Edit tag keywords](https://mobbin.com/screens/aeaa21a7-56df-4217-a0b6-a0d252ef24e3) | Chips with inline ×, input + explicit "Add" button beside it, helper line under the input | Dialog container; filled black primary "Add" (our Add is outline, Save is the one primary) |
| Settings, Job criteria lists | [Klaviyo, Create tag group](https://mobbin.com/screens/441f35e7-51c0-4fce-b8cf-7c3081085583) | Input on top, chips wrapping below, "Add tag" disabled-looking only when empty | Disabling Add when the input is empty (we want the empty-entry error to be reachable, Gherkin AC 3.2) |
| Settings, Job criteria lists | [Delphi, Pinned questions "Max 5"](https://mobbin.com/screens/83ea0a26-3a4b-4c5a-8cb8-206dc0dfdc9b) | Limit stated next to the label before the Candidate hits it | Per-row text inputs (our entries are short tokens, chips read faster) |
| Settings, Job criteria section | [Meetup, settings chips + "Save changes"](https://mobbin.com/screens/c576aa53-8e46-4caf-bb27-364dd04dd4aa) | One save at the end of the group | Toggle chips from a fixed vocabulary (our lists are free text, PRD Assumptions) |
| Settings, Match % | LinkedIn Job Preferences / Wellfound (public, Mobbin unavailable) | A single numeric value with its unit as a suffix, plain explanation of what it does | Slider: imprecise for a whole-number threshold and harder to set exactly by keyboard |
| Postings, criteria empty state | [Unify, "No tasks matching these filters"](https://mobbin.com/screens/c4b23ce7-b83a-4f89-99a5-ca874425e715) | Say the saved criteria caused the emptiness; one action to change them | Centred hero, "Clear filters" as this state's action (r2: slice 8's "Clear filters" belongs to its own filter-empty state, not to the criteria empty state) |
| Postings, criteria empty state | [NotebookLM, "No notebooks found"](https://mobbin.com/screens/e40ed10f-5c9a-4bbb-9750-5602a6cfe3bb) | Soft muted fill, small icon, one line of body | Large search icon hero |
| Posting detail, Technologies mentioned | Otta / Wellfound job pages (public) | Stack listed as named items, matched ones marked | Unquoted tag cloud: our evidence rule needs the quote beside each name |

### Screen blueprints

#### B1. Settings → Job criteria section (`/settings#job-criteria`)

- **Goal**: state the minimum core Match and the stack Eve should look for.
- **Primary action**: Save (`C-JC-SAVE`). The only filled button in the section. "Add" buttons are outline `size="sm"`.
- **Reading order**:
  1. Heading `C-JC-SEC-TITLE` (h2, `id` for `aria-labelledby`, `tabIndex=-1`), description `C-JC-SEC-DESC` (left column from lg).
  2. Label `C-JC-MATCH-LABEL`; number input with `%` suffix addon `C-JC-MATCH-SUFFIX`; helper `C-JC-MATCH-HELP`; error `C-JC-MATCH-ERR`.
  3. Fieldset legend `C-JC-FW-LABEL` with counter `C-JC-LIST-COUNT` on the same line, right-aligned; helper `C-JC-FW-HELP`; input (placeholder `C-JC-FW-PLACEHOLDER`) + "Add" `C-JC-LIST-ADD`; entry error; chip list or `C-JC-LIST-EMPTY`.
  4. Same for Technologies: `C-JC-TECH-LABEL`, `C-JC-LIST-COUNT`, `C-JC-TECH-HELP`, `C-JC-TECH-PLACEHOLDER`, `C-JC-LIST-ADD`, chips or `C-JC-LIST-EMPTY`; `C-JC-TECH-OFF` when both lists are empty.
  5. Save error alert, only when present: `C-JC-SAVE-ERR-API` (4xx message, verbatim) / `C-JC-SAVE-ERR-NET` (5xx, network, 4xx without message) / `C-JC-CONFLICT` + `C-JC-CONFLICT-ACTION` (409). Routing per J2 step 4.
  6. Save button `C-JC-SAVE` / `C-JC-SAVING`.
- **Disclosure**: the alias rules and matching details are not explained in the section; `C-JC-TECH-HELP` names the "any one entry" rule and that spelling variants count. Nothing else is hidden.
- **Section id**: `job-criteria` (the anchor the empty state links to).
- **Match input**: `Input type="text" inputmode="numeric" autocomplete="off"` inside `InputGroup` with an inline-end addon "%", width `w-28` (fits "100" + suffix). Not `type="number"`: it accepts "e", "-", "." and scroll-wheel changes, and Gherkin requires those to be refused with our message, not the browser's. No `maxLength` (pasted values must reach validation, same reason as the built Contact form).
- **List input**: `Input` (`autocomplete="off"`, `enterKeyHint="done"`) plus outline `Button size="sm"` "Add" in a row. Enter inside the input adds and prevents form submit. Chips are `Badge variant="secondary"` pills (radius full, per EPIC-0002 chips) with a trailing ghost `icon-xs` × button; chips wrap with 6px gaps. Chip order: insertion order, stored order on load.
- **Wireframe, 375px**:

```
┌───────────────────────────────────────┐
│ Job criteria                          │ C-JC-SEC-TITLE
│ Eve ranks only postings that meet     │ C-JC-SEC-DESC
│ these. Saving re-checks current ones. │
│                                       │
│ Minimum core Match                    │ C-JC-MATCH-LABEL
│ ┌──────────┐                          │
│ │ 70     % │                          │ input + C-JC-MATCH-SUFFIX
│ └──────────┘                          │
│ Share of a role's core work your      │ C-JC-MATCH-HELP
│ Career Profile must cover.            │
│ (!) Enter a whole number from 1 to 100│ C-JC-MATCH-ERR (when invalid)
│                                       │
│ Frameworks                    3 of 20 │ legend + C-JC-LIST-COUNT
│ Eve ranks postings that mention any…  │ C-JC-FW-HELP
│ ┌───────────────────────────┐ ┌─────┐ │
│ │ e.g. React                │ │+Add │ │ C-JC-FW-PLACEHOLDER, C-JC-LIST-ADD
│ └───────────────────────────┘ └─────┘ │
│ (!) Already in your list.             │ entry error (when refused)
│ (React ×) (Next.js ×) (Vue ×)         │ chips
│                                       │
│ Technologies                  0 of 20 │
│ ┌───────────────────────────┐ ┌─────┐ │
│ │ e.g. TypeScript           │ │+Add │ │
│ └───────────────────────────┘ └─────┘ │
│ None added.                           │ C-JC-LIST-EMPTY
│ With no entries, Eve doesn't check    │ C-JC-TECH-OFF (both lists empty)
│ technologies.                         │
│                                       │
│ ┌ (x) Couldn't save … Try again. ────┐│ save error alert (when present)
│ └────────────────────────────────────┘│
│ [ Save ]                              │ C-JC-SAVE (filled, full width <640)
└───────────────────────────────────────┘
```

- **Wireframe, 1280px** (`layout="split"`: 15rem heading column, content column; content max ~640px within the 960px page):

```
Job criteria                 │ Minimum core Match
Eve ranks only postings that │ [ 70   % ]
meet these. Saving re-checks │ Share of a role's core work your Career Profile must cover.
current ones.                │
                             │ Frameworks                                   3 of 20
                             │ Eve ranks postings that mention any one entry …
                             │ [ e.g. React                         ] [ + Add ]
                             │ (React ×) (Next.js ×) (Vue ×)
                             │
                             │ Technologies                                 1 of 20
                             │ [ e.g. TypeScript                    ] [ + Add ]
                             │ (TypeScript ×)
                             │
                             │ [ Save ]
```

#### B2. Postings list changes (`/postings`)

- **Goal**: unchanged (review what Eve found). This epic only changes reason lines, one row label, and one empty state.
- **Primary action**: unchanged (none new). No Job criteria controls (AC 6.1). r2 (D1): slice 8's filter bar ("Search job titles", "Role family", "Clear filters") stays above the tab section, unchanged in layout, copy and behaviour.
- **Reading order (row)**: Role link + attribution → Eligibility summary → Match "x of y" → Status cell: status badge (+ Manual badge) → `C-JC-ROW-NOTCHECKED` (ranked rows only, per decision) → reason line (`C-JC-SKIP-WEAK`, `C-JC-SKIP-TECH`, or existing `C-SKIP-*`). A ranked row has no reason line, so the label never makes a row exceed 3 lines in the Status cell.
- **Row label style**: `Badge variant="outline"` with `CircleQuestionMark` icon (r2; was `CircleDashed`, which the adjacent "Unverified: {rule}" labels use), placed in the badge wrap next to the status badge (not a new column). Plain neutral weight: it is a settled fact needing no action.
- **Reason line**: existing `text-xs text-muted-foreground` paragraph; no styling change.
- **Wireframe, 375px (card list)**:

```
┌───────────────────────────────────────┐
│ 1  Frontend Tech Lead at Globex       │
│    via Himalayas                      │
│ Unverified: Hours                     │
│ Match: 8 of 10                        │
│ (✓ Ranked) (? Technologies not checked)│ status + C-JC-ROW-NOTCHECKED (wraps)
├───────────────────────────────────────┤
│ Frontend Engineer at Initech          │  (Skipped and excluded tab)
│ Match: 6 of 10                        │
│ (− Skipped)                           │
│ Skipped: core Match 60% is below your │ C-JC-SKIP-WEAK
│ 70%.                                  │
└───────────────────────────────────────┘
```

- **Criteria empty state (Ranked)**, `QuietEmpty` inside the tab section, icon `ListChecks`, title `C-JC-EMPTY-TITLE` (h2), description `C-JC-EMPTY-BODY`, action `ButtonLink variant="outline"` `C-JC-EMPTY-ACTION` → `/settings#job-criteria`. Outline, not filled: the page's only primary stays "Check link" in Add job link.

```
375px
┌───────────────────────────────────────┐
│ (☰✓)                                  │
│ No postings meet your job criteria.   │ C-JC-EMPTY-TITLE
│ Skipped ones are on the Skipped and   │ C-JC-EMPTY-BODY
│ excluded tab, with the reason.        │
│ [ Change job criteria ]               │ C-JC-EMPTY-ACTION
└───────────────────────────────────────┘
1280px: icon · title/body · action on one row (built QuietEmpty sm:flex-row).
```

- **Empty-state precedence on Ranked (r2, D1, AC 6.3).** Verified against `git show origin/main:apps/web/src/pages/postings/ui/postings-page.tsx`: slice 8 computes `isFilterEmpty = view.isFiltered && page?.totalCount === 0 && !view.isPlaceholder` and renders `FilterEmpty` (`QuietEmpty`, icon `SearchX`, title and text `postingsCopy.filterEmpty` "No postings match these filters" / "Try fewer words in the title search or more role families.", outline `Button` "Clear filters" calling `view.clearFilters`). It wins over the other empty states; otherwise an empty page renders `EmptyState` (first-run or `rankedEmpty`, icon `BriefcaseBusiness`). The filter bar hides its own "Clear filters" while `FilterEmpty` shows (`showClear={!isFilterEmpty}`). This epic keeps all of that and adds one branch. Decision order on the Ranked tab, first match wins:
  1. Load error → built `LoadErrorAlert`.
  2. Rows present → list (slice 8's count line and filtered rank hint unchanged).
  3. Slice 8 selection on and `totalCount === 0` (`isFilterEmpty`) → slice 8's `FilterEmpty`, unchanged. This holds whether or not `criteriaEmptyState` is true: the selection is the visible cause, and "Clear filters" is the one-step recovery. After Clear filters, the unfiltered result decides again (step 4 or 5).
  4. No selection, empty, and `criteriaEmptyState === true` → the criteria empty state (`ListChecks`, `C-JC-EMPTY-*`).
  5. Otherwise → built `EmptyState` (first-run or "Nothing eligible right now").
  So the criteria empty state appears only when no posting meets the Job criteria at all. It never appears because slice 8's selection hid criteria-matching postings, and it never appears while a selection is on. Both states use `QuietEmpty` in the same slot, so the swap moves no layout. The waiting notice above them is unchanged. Skipped and All tabs keep slice 8's behaviour (filter-empty when a selection empties them; built `C-EMPTY-2` otherwise).

#### B3. Posting detail → Technologies mentioned (`/postings/:id`)

- **Goal**: see which technologies the employer actually wrote, with proof, and which are in the Candidate's criteria.
- **Primary action**: unchanged (Prepare documents on ranked postings). Section action: link `C-JC-TECH-EDIT` → `/settings#job-criteria` in `Section actions` (ghost link, only when the criterion is on or the list is non-empty).
- **Placement**: left column (`xl:col-span-8`), after the Match panel, as a `Section` with hairline separation (ledger rule). Hidden in "checking" and "waiting to be checked" states like the other panels.
- **Reading order**:
  1. Heading `C-JC-TECH-TITLE`, action `C-JC-TECH-EDIT`.
  2. Summary line (criterion on only): `C-JC-TECH-MATCHCOUNT` ("2 of 5 are in your criteria.") or `C-JC-TECH-NOMATCH` when none match. Hidden when criterion off.
  3. List rows (divided like Eligibility rows): name (14px medium) + `C-JC-TECH-IN` badge (`success`, `Check` icon) on the right; quote below in the built Eligibility `blockquote` style (muted, thin rule, not italic). Matched rows first, then the rest, each in stored order.
  4. Or: `C-JC-TECH-NONE` (zero technologies), or `C-JC-TECH-NOTCHECKED` badge + `C-JC-TECH-NOTCHECKED-BODY` in a `SectionNote` (no data, criterion on).
- **Disclosure**: more than 12 technologies: first 12 shown, then a ghost button `C-JC-TECH-SHOWALL` ("Show all {n}") / `C-JC-TECH-SHOWLESS`, the same pattern as "Show full posting". Matched rows always sit inside the first 12 because they sort first.
- **Wireframe, 375px**:

```
┌───────────────────────────────────────┐
│ Technologies mentioned  Change job cr…│ C-JC-TECH-TITLE, C-JC-TECH-EDIT
│ 2 of 5 are in your criteria.          │ C-JC-TECH-MATCHCOUNT
│ ───────────────────────────────────── │
│ React              (✓ In your criteria)│ C-JC-TECH-IN
│ ┃ You will build features in React and│ quote
│ ┃ TypeScript                          │
│ ───────────────────────────────────── │
│ TypeScript         (✓ In your criteria)│
│ ┃ You will build features in React …  │
│ ───────────────────────────────────── │
│ AWS                                   │
│ ┃ deployed on AWS with Terraform      │
└───────────────────────────────────────┘

No data, criterion on:
┌───────────────────────────────────────┐
│ Technologies mentioned                │
│ ┌ (? Technologies not checked) ──────┐│ C-JC-TECH-NOTCHECKED
│ │ Eve checked this posting before it ││ C-JC-TECH-NOTCHECKED-BODY
│ │ read technologies, so this rule    ││
│ │ wasn't applied.                    ││
│ └────────────────────────────────────┘│
└───────────────────────────────────────┘
```

- **1280px**: same section inside the 8/12 left column; name and badge on one line, quote under the name (`@lg` container: name column 9rem, quote, badge right, matching Eligibility rows).

### Screen and component inventory

| Screen/Component | Purpose | Key elements | Notes |
|---|---|---|---|
| `JobCriteriaForm` (new, `features/edit-job-criteria`) | Settings section | `Section` (split, `id="job-criteria"`), Match field, two `CriteriaListField`, save error `Alert`, Save `Button` + `ButtonSpinner` | Inserted in `settings-page.tsx` between `WorkAuthorizationForm` and `ContactDetailsForm`; its query joins the page's loading/error gate and `useScrollToHash` readiness |
| Match field | Minimum core Match | `FieldLabel`, `InputGroup` + `InputGroupInput` + `InputGroupAddon align="inline-end"` ("%"), `FieldDescription`, `FieldError` | Text input with `inputmode="numeric"` |
| `CriteriaListField` (new, used twice) | Add/remove entries | `fieldset` + legend (`FieldSet`, `FieldLegend variant="label"`), counter, `FieldDescription`, `Input`, outline `Button size="sm"` with `Plus`, `FieldError`, `ul` of chips (`Badge variant="secondary"` + ghost `Button size="icon-xs"` with `X`), `C-JC-LIST-EMPTY` line | Same component for Frameworks and Technologies; shared duplicate check spans both |
| Polite live region (one per form) | Announce add/remove | visually hidden `div role="status" aria-live="polite"` | Not the error channel; `FieldError` already has `role="alert"` |
| Save error panel | 4xx API error / 5xx and network failure / conflict | `Alert variant="destructive"` with `CircleAlert`, `AlertTitle`, optional `AlertAction` (`C-JC-CONFLICT-ACTION`) | Above Save; receives focus (`tabIndex=-1`). Text chosen by status class (J2 step 4): 4xx message verbatim, otherwise `C-JC-SAVE-ERR-NET` |
| Settings loading | Section skeleton | Existing `SettingsSkeleton`, add one block for this section | Same height as the loaded section to avoid jump |
| Settings load error | Query failure | Existing `LoadErrorAlert` page-level | Retry refetches the failed query only (built pattern) |
| `skipLine` (`entities/job-posting/model/copy.ts`) | Reason lines | adds `technology_mismatch`; `weak_core_match` becomes numbered | Needs covered, total, and decision threshold for the row (Blockers) |
| Row label "Technologies not checked" | Ranked rows lacking tech data | `Badge variant="outline"` + `CircleQuestionMark` in `StatusCell` badge wrap (r2) | Table and card list both |
| Criteria empty state | Ranked empty because of criteria | `QuietEmpty` + `ListChecks` + `ButtonLink variant="outline"` | Replaces `EmptyState first={false}` only when AC 6.3 holds and no slice 8 selection is on; slice 8's `FilterEmpty` takes precedence (r2) |
| `TechnologiesPanel` (new, `components/posting-evidence`) | Detail evidence | `Section`, `Badge success` (`Check`), Eligibility-style `blockquote`, `SectionNote`, ghost "Show all" `Button`, `Link` in actions | After `MatchPanel` |
| Toast | "Saved." | existing `toastSuccess` (Sonner, `role="status"`) | Only success uses a toast |
| Sign-in redirect | Session expiry | existing | No new UI |

Shared UI reused (no new components in `shared/ui`): `Section`, `SectionNote`, `QuietEmpty`, `FieldSet`, `FieldLegend`, `FieldLabel`, `FieldDescription`, `FieldError`, `Input`, `InputGroup`/`InputGroupInput`/`InputGroupAddon`, `Button`, `ButtonSpinner`, `ButtonLink`, `Badge`, `Alert`/`AlertTitle`/`AlertAction`, `LoadErrorAlert`, `Skeleton`, `Table`, `Tabs`, `toast`. Icons (Lucide): `Plus`, `X`, `CircleAlert`, `Check`, `CircleQuestionMark` (r2, replaces `CircleDashed` in this epic's UI), `ListChecks`, existing `Info` on the detail reason alert. Slice 8's `SearchX` (filter-empty) is built and unchanged.

### Feedback matrix

| Event | Pattern | Tone | Weight | Icon | Copy slot ID | Recovery action |
|---|---|---|---|---|---|---|
| Settings loading | skeleton | neutral | — | — | — | wait |
| Settings load fails | alert panel (`LoadErrorAlert`) | destructive | strong | built | existing C-ERR load copy | "Try again" |
| Entry added | chip appears + polite live text | neutral | plain | — | C-JC-LIVE-ADDED | — |
| Entry removed | chip leaves + polite live text | neutral | plain | — | C-JC-LIVE-REMOVED | — |
| Add empty entry | inline under list input | destructive | strong | `CircleAlert` | C-JC-ERR-EMPTY | type an entry |
| Add 21st entry | inline under list input | destructive | strong | `CircleAlert` | C-JC-ERR-FULL | remove one first |
| Add entry > 40 chars | inline | destructive | strong | `CircleAlert` | C-JC-ERR-LONG | shorten |
| Add entry with other characters | inline | destructive | strong | `CircleAlert` | C-JC-ERR-CHARS | edit text |
| Add duplicate (either list, after aliases) | inline | destructive | strong | `CircleAlert` | C-JC-ERR-DUP | none needed; clear input |
| Save with invalid Match | inline under Match, focus field | destructive | strong | `CircleAlert` | C-JC-MATCH-ERR | fix value |
| Save with invalid pending list text | inline under that list input, focus it | destructive | strong | `CircleAlert` | matching C-JC-ERR-* | fix or clear |
| Save in flight | button spinner + label; fields read-only | neutral | outline | `ButtonSpinner` | C-JC-SAVING | wait |
| Save succeeds | toast | success | plain | Sonner success | C-JC-SAVED | — |
| Save succeeds with both lists empty | toast; `C-JC-TECH-OFF` appears | success | plain | — | C-JC-SAVED, C-JC-TECH-OFF | — |
| Server 400 on Match | inline under Match | destructive | strong | `CircleAlert` | C-JC-MATCH-ERR (server message if it differs) | fix value |
| Server 400 on list entry (list + position) | inline under that list; chip marked invalid | destructive | strong | `CircleAlert` | C-JC-ERR-DUP-SERVER or matching C-JC-ERR-* | remove chip |
| Server 403 CSRF / other 4xx with message (not 401, not 409, no field mapping) | alert panel above Save, focus | destructive | strong | `CircleAlert` | C-JC-SAVE-ERR-API (verbatim message) | act on the message, Save again |
| Server 4xx without message | alert panel above Save, focus | destructive | strong | `CircleAlert` | C-JC-SAVE-ERR-NET | Save again |
| Server 5xx, with or without message (r1: server message never shown) | alert panel above Save, focus | destructive | strong | `CircleAlert` | C-JC-SAVE-ERR-NET | Save again |
| Network failure (no response, timeout, unparseable body) | alert panel above Save, focus | destructive | strong | `CircleAlert` | C-JC-SAVE-ERR-NET | Save again |
| 409 (defensive) | alert panel above Save, focus | destructive | strong | `CircleAlert` | C-JC-CONFLICT, C-JC-CONFLICT-ACTION | Reload job criteria |
| 401 session expired | redirect | — | — | — | existing C-AUTH-2 | sign in |
| Posting skipped for weak Match | status label + reason line | neutral | plain (settled) | built Skipped badge | C-JC-SKIP-WEAK | change criteria in Settings |
| Posting skipped for technology | status label + reason line | neutral | plain | built Skipped badge | C-JC-SKIP-TECH | change criteria |
| Ranked posting without tech data, criterion on | row status label | neutral | plain | `CircleQuestionMark` (r2) | C-JC-ROW-NOTCHECKED | — (backlog backfill) |
| Ranked empty because of criteria (no slice 8 selection on) | empty state | neutral | plain | `ListChecks` | C-JC-EMPTY-TITLE, C-JC-EMPTY-BODY, C-JC-EMPTY-ACTION | Change job criteria |
| Tab empty because of a slice 8 selection (r2; wins over the criteria empty state) | built slice 8 filter-empty state | neutral | plain | built `SearchX` | built `postingsCopy.filterEmpty` | Clear filters |
| Ranked empty, other cause | existing empty states | — | — | built | C-EMPTY-2 / emptyRanked | existing |
| Detail: technology in criteria | status label | success | plain | `Check` | C-JC-TECH-IN | — |
| Detail: zero technologies | inline text | neutral | plain | — | C-JC-TECH-NONE | — |
| Detail: none in criteria | summary line | neutral | plain | — | C-JC-TECH-NOMATCH | Change job criteria link |
| Detail: no data, criterion on | status label + note | neutral | plain | `CircleQuestionMark` (r2) | C-JC-TECH-NOTCHECKED, C-JC-TECH-NOTCHECKED-BODY | — |
| Detail: skipped reason | existing reason `Alert` | neutral | plain | `Info` | C-JC-SKIP-WEAK / C-JC-SKIP-TECH | — |

Gherkin coverage: every outcome in `job-criteria-settings.feature` (toast, field errors, entry errors, duplicate, API error, auth/CSRF refusal, keyboard remove), `postings-page.feature` (reason lines, empty states, not-checked label), `technology-extraction.feature` and `criteria-decision.feature` UI assertions (Technologies mentioned, In your criteria, hidden labels when off) map to a row above. CSRF and unauthenticated API refusals ("The request is missing a valid CSRF token.", "Sign in to continue.") are 4xx and stay verbatim through `C-JC-SAVE-ERR-API` and the sign-in redirect. Any 5xx or network failure in "A failed save shows the API error…" must show `C-JC-SAVE-ERR-NET`, not the server message (r1).

### Status map

| Status | Weight | Tone | Icon | Why this weight |
|---|---|---|---|---|
| Skipped (`weak_core_match`, `technology_mismatch`) | plain | neutral (built outline Skipped badge) | built | Settled outcome of the Candidate's own choice; nothing to fix on the posting |
| Technologies not checked | plain | neutral (outline) | `CircleQuestionMark` (r2) | Genuinely secondary fact: it explains a pass, asks nothing; the question mark reads "not known yet" |

**r2 icon rationale.** DESIGN.md rule 5: status is an icon plus text from the Status vocabulary, shown as a quiet badge, so the icon must carry its own meaning and not repeat a neighbour's. `CircleDashed` is the vocabulary's "Eligibility Unverified" icon and sits beside this badge on ranked rows ("Unverified: Hours"), so two labels with close meanings shared one glyph. `CircleQuestionMark` is already imported in `apps/web/src` (`entities/application/ui/submission-status-badge.tsx`, `features/review-sample/ui/sample-outcome-alert.tsx`, `pages/uncertain/ui/uncertain-page.tsx`, `components/app-shell/ui/app-sidebar.tsx`), so it adds no new icon. It follows an existing vocabulary pattern: a question-mark glyph in an outline badge means "not known, nothing to do" (Job Source "Not verified", outline, `ShieldQuestionMark`); in a warning badge it means "needs you" (Uncertain Submission). Here the tone stays outline, so it reads as the first. Inside the Postings and posting detail content it appears nowhere today (the sidebar's "Uncertain Submissions" nav icon is in the shell, far from any row), so nothing next to the badge shares it. Rejected: `CircleMinus` (the outline "Weak core Match" badge in the Match panel, directly above Technologies mentioned on detail, would look identical); `Circle` (the checklist "Not done" icon; a solid ring next to a dashed ring is too close at badge size); `Minus` ("Not applicable", a different meaning); `ScanSearch` (not imported; would add an icon). DESIGN.md World: colour stays neutral because the fact carries no status meaning.
| In your criteria | plain | success | `Check` | Positive evidence, low urgency; success tone so a matched row is findable without reading every name |
| Saving | outline | neutral | spinner | In progress |
| Field / save error | strong | destructive | `CircleAlert` | Candidate must act before anything is stored |

### Copy slots

Budgets: words unless stated as characters. "Fixed" means the PRD or Gherkin sets the exact text; the Copywriter must keep it.

| ID | Screen/Component | Situation | Condition | Intent | Budget | Gherkin ID |
|---|---|---|---|---|---|---|
| C-JC-SEC-TITLE | Settings section heading | always | — | Fixed: "Job criteria". Never "Filters" | 2 words | job-criteria-settings: "Settings shows the Job criteria section…" |
| C-JC-SEC-DESC | Section description | always | — | What these decide (which postings are ranked) and that saving re-checks postings already found at once | 20 words | — |
| C-JC-MATCH-LABEL | Match label | always | — | Fixed: "Minimum core Match" | 3 words | "holds three fields" |
| C-JC-MATCH-SUFFIX | Input addon | always | — | "%" unit; `aria-hidden`, the label/helper carry "percent" for SR | 1 char | — |
| C-JC-MATCH-HELP | Under Match | always | — | Meaning: share of a role's core responsibilities the Career Profile must cover; default 70 | 18 words | — |
| C-JC-MATCH-ERR | Under Match | invalid on Save, or server field error | — | Fixed: "Enter a whole number from 1 to 100." | fixed | "refuses anything but a whole number…" |
| C-JC-FW-LABEL | Legend | always | — | Fixed: "Frameworks" | 1 word | "holds three fields" |
| C-JC-TECH-LABEL | Legend | always | — | Fixed: "Technologies" | 1 word | same |
| C-JC-FW-HELP | Under Frameworks legend | always | — | Postings must mention any one entry from either list; spelling variants like React.js count | 18 words | — |
| C-JC-TECH-HELP | Under Technologies legend | always | — | Languages, platforms, tools; same rule as Frameworks (may reference it, not repeat) | 14 words | — |
| C-JC-FW-PLACEHOLDER | Input placeholder | empty input | — | Example entry, e.g. a framework. Placeholder never replaces the label | 3 words | — |
| C-JC-TECH-PLACEHOLDER | Input placeholder | empty input | — | Example technology | 3 words | — |
| C-JC-LIST-COUNT | Beside legend | always | {n} entries | "{n} of 20" style count; SR text includes the list name via `aria-describedby` | 4 words | — |
| C-JC-LIST-ADD | Button | always | — | Verb "Add" | 1 word | — |
| C-JC-LIST-ADD-SR | Button accessible name | always | — | "Add to {list}" so two Add buttons are distinguishable | 4 words | "keyboard only" scenario |
| C-JC-LIST-EMPTY | Under list input | list has 0 entries | — | Nothing added yet, neutral | 3 words | "Both lists can be saved empty" |
| C-JC-TECH-OFF | Under Technologies | both lists empty | — | With no entries Eve skips nothing for technology | 12 words | "With both lists empty…" |
| C-JC-CHIP-REMOVE-SR | × button accessible name | per chip | {entry}, {list} | "Remove {entry} from {list}" | 6 words | "A list entry can be removed with the keyboard" |
| C-JC-LIVE-ADDED | Live region | after add | {entry}, {list}, {n} | Entry added, new count | 10 words | — |
| C-JC-LIVE-REMOVED | Live region | after remove | {entry}, {list}, {n} | Entry removed, new count | 10 words | — |
| C-JC-ERR-EMPTY | Under list input | add blank | — | Type a name first | 6 words | "An empty list entry is refused" |
| C-JC-ERR-FULL | Under list input | 21st add | — | List holds at most 20; remove one to add another | 12 words | "A 21st entry is refused" |
| C-JC-ERR-LONG | Under list input | > 40 chars | — | Keep it to 40 characters | 8 words | "An entry of 41 characters is refused" |
| C-JC-ERR-CHARS | Under list input | disallowed char | — | Which characters are allowed: letters, digits, spaces and . + # - / _ | 16 words | "List entries with disallowed characters are refused" |
| C-JC-ERR-DUP | Under list input | duplicate | — | Fixed: "Already in your list." | fixed | "An entry equal to an existing entry…" |
| C-JC-ERR-DUP-SERVER | Under list | server 400 duplicate at position | {entry} | Name the entry that repeats another; remove one | 10 words | AC 3.7 (API) |
| C-JC-SAVE | Primary button | idle | — | Save verb. Copywriter aligns with built "Save changes" vs Gherkin "Save" (Blockers) | 2 words | "exactly one Save action" |
| C-JC-SAVING | Primary button | pending | — | "Saving…" (built pattern) | 1 word | — |
| C-JC-SAVED | Toast | success | — | Fixed: "Saved." | fixed | "The Candidate saves new Job criteria" |
| C-JC-SAVE-ERR-API | Alert above Save | 4xx (not 401, not 409) with message and no field mapping | API `error.message` | Rendered verbatim; no slot text. Copywriter confirms no wrapper. Never used for 5xx (r1) | — | "A failed save shows the API error…" (4xx cases) |
| C-JC-SAVE-ERR-NET | Alert above Save | any 5xx (message ignored), any network failure, 4xx without message | — | Use C-ERR-2 form: "Couldn't save your job criteria. Nothing changed. Try again." | 10 words | same (5xx and network cases) |
| C-JC-CONFLICT | Alert above Save | 409 without message | — | Criteria changed elsewhere; reload to see the latest; your edits are still shown | 16 words | — |
| C-JC-CONFLICT-ACTION | Alert action | 409 | — | "Reload job criteria" | 3 words | — |
| C-JC-SKIP-WEAK | Row + detail reason | `weak_core_match` | {p} floor(covered/total×100), {t} decision threshold | Fixed: "Skipped: core Match {p}% is below your {t}%." | fixed | postings-page: "Skipped tab shows each Job criteria skip…" |
| C-JC-SKIP-TECH | Row + detail reason | `technology_mismatch` | — | PRD text "Skipped: doesn't mention your frameworks or technologies." Must say "doesn't mention" | 10 words | same |
| C-JC-ROW-NOTCHECKED | Row badge | ranked, criterion on, no tech data | — | Fixed: "Technologies not checked" | fixed | "A posting marked 'Technologies not checked' appears in Ranked" |
| C-JC-EMPTY-TITLE | Ranked empty | AC 6.3 holds | — | Fixed: "No postings meet your job criteria." | fixed | "The Ranked tab names the Job criteria…" |
| C-JC-EMPTY-BODY | Ranked empty | AC 6.3 holds | — | Skipped ones are on the Skipped and excluded tab with their reason; nothing was deleted | 18 words | — |
| C-JC-EMPTY-ACTION | Ranked empty link | AC 6.3 holds | — | Fixed: "Change job criteria" | fixed | "The 'Change job criteria' link opens…" |
| C-JC-TECH-TITLE | Detail section | posting evaluated (not checking/waiting) | not (no data and criterion off) | Fixed: "Technologies mentioned" | fixed | "The posting detail page lists verified technologies…" |
| C-JC-TECH-EDIT | Detail section action | criterion on | — | Link to Settings Job criteria; may reuse "Change job criteria" | 3 words | — |
| C-JC-TECH-IN | Detail row badge | criterion on, matches | — | Fixed: "In your criteria" | fixed | "A technology that matches the Candidate's criteria is marked" |
| C-JC-TECH-MATCHCOUNT | Detail summary | criterion on, ≥1 match | {m}, {n} | "{m} of {n} are in your criteria." | 8 words | — |
| C-JC-TECH-NOMATCH | Detail summary | criterion on, data, 0 matches, n ≥ 1 | — | None of these is in your criteria | 8 words | — |
| C-JC-TECH-NONE | Detail | valid empty list | — | No technologies named in the posting (consistent with "None found in the posting.") | 6 words | "…stores an empty list, not missing data" |
| C-JC-TECH-NOTCHECKED | Detail badge | no data, criterion on | — | Fixed: "Technologies not checked" | fixed | "A posting evaluated before this epic has no technology data" |
| C-JC-TECH-NOTCHECKED-BODY | Detail note | same | — | Checked before Eve read technologies, so the technology rule wasn't applied; re-checked postings get it | 22 words | — |
| C-JC-TECH-SHOWALL | Detail toggle | n > 12, collapsed | {n} | "Show all {n}" | 3 words | — |
| C-JC-TECH-SHOWLESS | Detail toggle | expanded | — | reuse "Show less" | 2 words | — |
| C-JC-TECH-QUOTE-SR | Quote prefix (sr-only) | per row | — | "From the posting:" before each quote | 3 words | — |

Existing copy affected (not new slots): `C-SKIP-4` "Skipped: core Match isn't strong enough." is replaced for `weak_core_match` by `C-JC-SKIP-WEAK` and stays only if a reason without numbers ever reaches the UI (fallback). `C-MATCH-1` and `C-MATCH-4` keep their text; their `{threshold}` now comes from the decision's stored threshold. The Ranked tab label stays "Skipped and excluded" (built, EPIC-0001 approved).

### Interaction patterns

- **Loading.** Settings: `SettingsSkeleton` gains a block shaped like this section (label, short input, two input rows, button). Postings and detail: unchanged skeletons; the Technologies section has no own skeleton (it arrives with the posting).
- **Saving.** Spinner inside the button, label "Saving…", width unchanged; inputs `readOnly`, chip × `aria-disabled` (still focusable, so focus is not lost). Up to 5 s is expected; no progress bar.
- **Empty.** First run with defaults: Match 70, both lists show `C-JC-LIST-EMPTY`, `C-JC-TECH-OFF` visible. Zero results on Ranked: slice 8's filter-empty state when a slice 8 selection is on (r2); else the criteria empty state under AC 6.3; otherwise existing states. Precedence in B2.
- **Motion.** Chip add: fade + scale from 0.96, 150ms `cubic-bezier(0.25,1,0.5,1)`. Chip remove: fade out 120ms, then siblings reflow without animation (layout animation is not worth it for a 20-item wrap). Error lines appear without motion. Toast uses built Sonner motion. Detail "Show all" expands instantly. All motion off under `prefers-reduced-motion`. Button press scale is built.
- **Real-time.** None added. Postings reflect a save on next load or refetch (invalidate `jobPostings` queries on save success; an open Postings tab refetches on focus per existing query defaults).
- **Destructive confirmations.** None. Tightening criteria deletes nothing and is reversible by saving again, so a confirm dialog would add friction for no safety. Removing a chip is local until Save.
- **Unsaved changes.** No navigate-away prompt, matching the built Settings sections (none of them prompt).
- **Save button state.** Always enabled except while pending. Unlike EPIC-0002 F4 ("disabled until a field changes"), Gherkin requires saving unchanged criteria to succeed and show "Saved." twice.

### Style decisions

**Per DESIGN.md.** No new tokens, components, or icon set. Chips use `Badge variant="secondary"` with full radius; the in-criteria mark uses `Badge variant="success"`; not-checked uses `Badge variant="outline"`. Match value and counters use tabular figures.

### Worst-case data

| Component | Long text | Empty | Huge count | Missing field | Behaviour |
|---|---|---|---|---|---|
| Chip | 40-char entry ("Amazon Web Services Elastic Beanstalk v2") | — | — | — | Chip `max-w-full`, text wraps with `[overflow-wrap:anywhere]` inside the pill (pill becomes 2 lines rather than truncating, so the full entry is always readable); × stays top-aligned and 40px target on coarse pointers |
| Chip list | — | `C-JC-LIST-EMPTY` | 20 + 20 chips | — | Wraps; at 375px 20 short chips take about 5 rows; no inner scroll |
| Match input | pasted "   70   " or 500 chars | empty → error | "100000" → error | — | Input does not grow; value scrolls inside; validation message only |
| Entry input | pasted 300 chars | — | — | — | Input scrolls; `C-JC-ERR-LONG` on add |
| Non-Latin / emoji entry ("Реакт", "⚛️") | — | — | — | — | Refused by `C-JC-ERR-CHARS` per AC 3.1 ("letters" interpreted by Architect; see Blockers) |
| Save error alert | long 4xx API message | — | — | 4xx message missing, or any 5xx/network → `C-JC-SAVE-ERR-NET` | Wraps, `[overflow-wrap:anywhere]` |
| Row reason line | `C-JC-SKIP-WEAK` with 1 of 37 (2%) | — | — | coverage or threshold missing → fallback `C-SKIP-4` | Wraps in Status cell |
| Row label | — | — | — | — | Badge wraps to its own line under the status badge at 375px |
| Technologies list | 60-char name; 400-char quote | `C-JC-TECH-NONE` | 40 items | no data → not-checked note or hidden | Names wrap; quotes clamp to 4 lines with no toggle (full text is in the posting text column); >12 items behind "Show all {n}" |
| Same technology twice in data | — | — | — | — | Rendered as returned; keys use index |
| Criteria empty state | — | — | thousands of skips | — | Copy has no counts, so size never matters |

### Accessibility requirements

- **Landmarks.** Job criteria is a `section` labelled by its h2 (built `Section`). Focus target: the h2 (`tabIndex=-1`) when arriving via `#job-criteria` from the empty-state link.
- **Tab order** (Gherkin "keyboard only"): Match input → Frameworks input → Add (Frameworks) → each Frameworks chip × → Technologies input → Add (Technologies) → each Technologies chip × → Save. The Gherkin order "Match, Frameworks, Technologies, Save" holds for the fields; chip buttons sit inside their field.
- **Labels.** Match: `<label for>` = `C-JC-MATCH-LABEL`; `aria-describedby` = helper (+ error). Each list is a `fieldset` with `legend`; its input's accessible name equals the legend (`aria-labelledby` the legend id) so "Frameworks" and "Technologies" are the fields' names; `aria-describedby` = helper, counter, and error when present. Add buttons named `C-JC-LIST-ADD-SR`. Chip list is a `ul` with `aria-label` = list name; each chip `li` contains the text and a button named `C-JC-CHIP-REMOVE-SR`.
- **Keyboard.** Enter in a list input adds (never submits the form). Backspace in an empty list input moves focus to the last chip's × button (does not delete; EPIC-0002 combobox pattern). Enter or Space on × removes. Escape in the input clears an entry error, not the text.
- **Focus after remove.** To the next chip's ×; if none, the previous chip's ×; if the list is now empty, the list's input. Satisfies "focus moves to an element inside the Frameworks field".
- **Focus after errors.** Client Match error → Match input. Entry error → stays in that input. Server field error → first invalid control (Match input or the invalid chip's ×). Save error alert / conflict → the alert (`tabIndex=-1`). Success → focus stays on Save.
- **Announcements.** Field and entry errors use `FieldError` (`role="alert"`), linked with `aria-describedby` and `aria-invalid="true"` on the control; an invalid chip gets `aria-invalid` on its × button and the error id in `aria-describedby`. Add/remove go to the form's polite `role="status"` region (`C-JC-LIVE-*`). Pending: Save has `aria-busy`. Toast "Saved." is `role="status"` (built). The read-only state during save is conveyed by `aria-busy` on the form.
- **Postings.** The row badge text is the label; `CircleQuestionMark` is `aria-hidden` (the glyph is never the accessible name, so no "question" is announced). Reason lines are plain text in the row. Empty state h2 + link with descriptive text. r2: slice 8's filter-empty state and its announcement (`postingsCopy.announce.filterEmpty`) are unchanged; the criteria empty state never replaces them. The tab panel keeps its built `aria-live="polite"`.
- **Detail.** Technologies list is a `ul`; each row's `aria-label` = "{name}, in your criteria" when matched; quotes are `blockquote` preceded by sr-only `C-JC-TECH-QUOTE-SR`. Show all is a `button` with `aria-expanded` and `aria-controls`.
- **Contrast and targets.** Built tokens (≥5.3:1 text). Chip × and Add are 40–44px on coarse pointers (`pointer-coarse` sizes in `Button`); on fine pointers × hit area is at least 24×24 (WCAG 2.5.8). Colour never alone: matched rows have a text badge; error lines have an icon and text.
- **Motion.** Reduced motion removes chip animations.

### Responsive behavior

Tailwind sm 640, md 768, lg 1024; checked at 375 and 1280 (plus 360, 768, 1024).

| Surface | < 640 (375) | 640–1023 | ≥ 1024 (1280) |
|---|---|---|---|
| Job criteria section | Stacked: heading and description above fields; Match input `w-28`; list input fills width with Add beside it (Add never wraps under; input shrinks to min 0); chips wrap; Save full width | Same, Save auto width | `Section layout="split"`: heading column 15rem, fields column; Save auto width |
| Save error alert | Full width, action button below text | Action at end | Same |
| Postings rows | Built card list; not-checked badge wraps under the status badge; reason line under badges | Built table from md; label in Status cell | Built table, max 1120px |
| Criteria empty state | Icon, text and action stacked (built `QuietEmpty`) | Row layout | Row layout |
| Technologies mentioned | Name + badge on one line (badge wraps below a long name), quote under | Same | Inside the 8/12 left column; container-query row like Eligibility (name 9rem, quote, badge right) |

### Open design questions

1. **Tab label.** PRD and `postings-page.feature` say tabs "Ranked", "Skipped" and "All"; the built, approved EPIC-0001 label is "Skipped and excluded". This spec keeps the built label. See BLOCKER[gherkin].
2. **Save label.** Gherkin asserts one "Save" action; built Settings sections use "Save changes". Copywriter picks one; this spec assumes the built "Save changes" for consistency and asks Gherkin to match the deck.
3. **Section title consistency.** AC 1.1 names neighbours "Work authorization" and "Contact"; built titles are "Location and work authorization" and "Contact details". Order is what matters; no rename proposed.
4. **"Letters" in AC 3.1.** ASCII only or Unicode letters? This spec assumes ASCII letters (so "Реакт" is refused with `C-JC-ERR-CHARS`). Architect/PM confirm; the client and API must agree.
5. **409.** AC 1.4 needs no version check, so a 409 should not occur. The defensive conflict alert is specified so the UI never shows a raw error if the Architect adds one.
6. **Resolved in r2 (D1).** Slice 8's role-family and title-keyword controls stay on Postings. Slice 8's filter-empty state wins whenever its selection empties the tab; the criteria empty state is decided without the selection (B2, Empty-state precedence).

### Blockers

- BLOCKER[architect]: The UI must refuse duplicates on add using the same normalisation and alias table as the backend (AC 3.3, 3.5). Expose the alias table to the client (shared package in `packages/contracts` or a `GET` field) so client and server cannot drift. Without it the UI can only catch case-only duplicates and Gherkin rows like "React" vs "ReactJS" fail at add time.
- BLOCKER[backend-engineer]: The posting list item and detail need, for display only: covered and total counts (exist as `coverage`), the threshold the decision used (for `C-JC-SKIP-WEAK` "below your {t}%"), a technology-data state distinguishing "not checked" from an empty list, the verified technologies with quote and an `inCriteria` flag per item (detail), and whether the technology criterion is on. The UI must not compute verdicts or matches itself.
- BLOCKER[backend-engineer]: The Ranked list response needs a flag for the AC 6.3 criteria empty state (`criteriaCausedEmpty` or the three inputs), so the UI doesn't fetch the Skipped tab and Settings just to decide which empty state to show.
- BLOCKER[backend-engineer]: Field-level 400 errors for lists must carry the list name and entry position (AC 3.7) in a machine-readable shape (`fields: { frameworks: { index, code } }` or similar) so the UI can mark the exact chip.
- BLOCKER[gherkin]: `postings-page.feature` "keeps exactly the tabs Ranked, Skipped and All" conflicts with the built EPIC-0001 label "Skipped and excluded". Align the scenario to the built label (or PM decides to rename). Also replace "the <kind> entry error" steps with the copy deck strings once the Copywriter fills `C-JC-ERR-*`, and align the "Save" action name with `C-JC-SAVE`.
- BLOCKER[copywriter]: Fill every `C-JC-*` slot, keep the fixed strings verbatim, and confirm `C-JC-SAVE` ("Save" vs "Save changes").
- r1 follow-up, BLOCKER[copywriter]: `copy-deck.md` conditions for `C-JC-SAVE-ERR-NET` ("network error or 5xx with no message") and `C-JC-SAVE-ERR-API` must match the r1 routing (5xx with a message also uses `C-JC-SAVE-ERR-NET`). Condition column only; both strings stay as written.
- r1 follow-up, BLOCKER[gherkin]: "A failed save shows the API error and keeps the unsaved input" must assert the verbatim message only for 4xx, and add a 500-with-message case and a network case that expect "Couldn't save your job criteria. Nothing changed. Try again." with the input kept. The frontend follows (status-class routing in the save error panel).

### TL;DR for downstream agents

- Surfaces: new **Job criteria** `Section` (`id="job-criteria"`, split layout) in Settings between work authorization and Contact details; Postings reason lines, a "Technologies not checked" row badge, and an AC 6.3 criteria empty state; a **Technologies mentioned** section after the Match panel on posting detail. Built shared UI only (`Section`, `Field*`, `InputGroup`, `Badge`, `Alert`, `QuietEmpty`, `ButtonLink`, `toast`).
- Settings form: Match is a text input with `inputmode="numeric"` and a "%" suffix, validated on Save. The two chip lists validate on add (empty, full, length, characters, duplicate across both lists via the shared alias table). Pending input text is added on Save, never dropped. Save always enabled, "Saving…" while pending, toast "Saved." on success.
- Errors: field errors inline and announced, server field errors mapped to the exact chip. API, network and 409 errors go in an inline destructive alert above Save, never a toast. r1: the alert shows the API message verbatim only for 4xx; every 5xx and network failure shows `C-JC-SAVE-ERR-NET` "Couldn't save your job criteria. Nothing changed. Try again." Input is kept on failure. 409 is defensive only (AC 1.4 has no version check).
- r2: "Technologies not checked" uses `CircleQuestionMark` (outline), not `CircleDashed`, so it no longer shares the Unverified icon. Slice 8's role-family and title-keyword controls stay (D1). On Ranked, slice 8's filter-empty state wins when its selection empties the tab; the criteria empty state shows only when no posting meets the Job criteria, with no selection on.
- Open question 5 decision: "Technologies not checked" shows on **ranked** rows and on the detail page whenever the criterion is on and data is missing. "In your criteria" appears on the detail page only. Both are hidden when both lists are empty.
- Blockers: Architect shares the alias table with the client; Backend adds display fields (decision threshold, tech-data state, `inCriteria`, empty-state flag, list error positions); Gherkin aligns the "Skipped and excluded" tab label and the Save label; Copywriter fills the `C-JC-*` slots.
