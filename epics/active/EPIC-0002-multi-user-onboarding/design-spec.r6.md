# EPIC-0002 design spec r6 addendum: Job criteria inside Job Preferences

Revision round 6, spec mode. This addendum amends `design-spec.r4.md`. Where they disagree, this file wins. Everything r4 says about the Job Preferences form (F3 step 3, F4, B-PREF-1, S4) still holds unless a line below replaces it.

Inputs: `prd.r6.md` (authoritative: D20, R6-1 to R6-5, R6-AC1 to AC18, BLOCKER[designer] (answered by this spec), BLOCKER[copywriter] (answered by `copy-deck.r6.md`)), `owner-decision-d20.md`, `prd.r4.md`, `r5-addendum.md` (BLOCKER[designer]: invitee Alert feeds verification row), `design-spec.r4.md`, `copy-deck.r4.md`, EPIC-0004 `design-spec.r2.md` and `copy-deck.md`, EPIC-0005 `design-spec.r2.md` and `copy-deck.md`, `DESIGN.md`.

Built code read on `main` (`b17e786`):

- `features/edit-job-criteria/ui/job-criteria-form.tsx`: `Section id="job-criteria" layout="split"`, Match field (`InputGroup` with "%" addon, `inputMode="numeric"`, no `maxLength`), two `CriteriaListField` chip lists, save `Alert` (destructive) with "Reload job criteria" on 409, own "Save changes" button with `ButtonSpinner`, polite live region for chip add and remove.
- `features/edit-job-criteria/model/copy.ts`: the `C-JC-*` strings this addendum carries into the form.
- `pages/settings/ui/settings-page.tsx`: Settings order today is Work authorization, Job criteria, Contact details, Monthly cost.
- Three links point at `/settings#job-criteria`: `components/stack-search-links/ui/search-links-section.tsx:11`, `entities/job-posting/model/copy.ts:118` (Ranked empty state and posting detail "Change job criteria"), and `useScrollToHash`.
- `features/manage-alert-feeds/ui/alert-feeds-section.tsx`: verification row with badge, why or record line, and one button (filled "Record verification" or outline "Update verification") for every signed-in user.

Composition rule for this round: the app shell, the Settings column, `Section layout="split"`, the wizard shell and every breakpoint stay as built or as r4 specified. Nothing here adds a token, a component or a layout. The group is the built `JobCriteriaForm` body moved into the Job Preferences form, minus its own Section wrapper, Save button and save alert.

### UX flows

#### F22. (r6, D20) Job criteria group in Job Preferences (slice B2, every Candidate)

Prerequisite: slices B1 and B2 merged. The Candidate is signed in. Settings: onboarding ended, or the Operator. Wizard: invitee on step 3, step 2 Done.

Happy path, Settings:

1. Candidate opens `/settings#preferences`, or arrives at `/settings#job-criteria` from the Ranked empty state, the posting detail link or Stack posts search links. The Job Preferences form loads from `GET /me/preferences`.
2. Sections in order: Location and hours; Work arrangement; Exclusions; Pay; Role families (tiers, excluded note, title keyword); **Job criteria** (new); Seniority and employment; Daily cap; Document emphasis.
3. Job criteria sits directly under Role families because both decide which postings Eve applies to, and the keyword field is the last thing in Role families. The two "must contain" rules sit next to each other, so the help on each can say what it reads: the keyword tests the job title, the lists test what the posting text mentions (R6-1).
4. Candidate edits any fields, in any section, including the Match percent and the chip lists. Chips add with Enter or the Add button, exactly as built (EPIC-0004 B1).
5. Candidate presses the form's one primary, "Save preferences" (r4 F4: disabled until a field changes). Pending text in a chip input is added under the same rules before the save, as built (EPIC-0004 J3).
6. Client validation runs over the whole form. The PUT sends every field plus `baseVersion`.
7. While saving: the button shows `ButtonSpinner` and `prefs.save.saving`, the form is `aria-busy`, inputs are read-only, chip remove buttons do nothing. The server may take up to EPIC-0004's 5-second budget, because a save re-decides stored postings (R6-3).
8. Success: toast `C-PREF-SAVED`; the two persistent lines under the button show `prefs.save.applies` with the save time, then `prefs.save.appliesLater`; `prefs.keyword.active` updates as r4 says. The client invalidates the Job Postings, posting detail and Stack posts queries so the next view shows re-decided rows. No count of changed postings is shown: the contract returns none, and inventing one would be a guess.

Happy path, wizard step 3:

1. Same form, same section order, primary "Save and continue" (r4 F3).
2. Invitee starting values: Match 70, both lists empty, so both lists show `prefs.criteria.list.empty` and Technologies shows `prefs.criteria.list.techOff` (R6-AC14, R5-1). Step 3 starts at whatever `GET /me/preferences` returns; the client does not hard-code 70. Under D23 that is always 70 with empty lists for an invitee: there is no carry-over, and the fold migration refuses (`fold_preflight_unfinished_wizard`) if a Candidate without Job Preferences has non-default criteria. Only a Candidate who already has Job Preferences, such as the owner, gets migrated values, copied byte-equal into a new version (R6-5, R6-AC2). That Candidate has finished step 3 and doesn't see it again.
3. Saving step 3 unchanged stores 70 and empty lists (R6-AC14). Success moves to step 4 as r4 says; no toast in the wizard.
4. Invitee postings are not evaluated before slice D (D13), so the save re-decides nothing for them; the same `prefs.save.help` line still shows, because it describes the rule, not a count.

Failure paths:

- Field error in the group (Match not a whole number 1 to 100; a list entry blank, over 40 characters, with a disallowed character, a duplicate; a list over 20): inline under the field, announced, listed in the error summary `C-PREF-SUM` at the top of the form with a link to the field. Focus moves to the summary (r4 F4 step 3). The whole save is refused; nothing in any section is saved (R6-AC5).
- Server 400 naming a group field: mapped to that field the same way, including the per-chip duplicate error `prefs.criteria.error.dupServer` on the chip's remove button, as built.
- 409 `preferences_stale`: r4 F4 step 7 unchanged. Destructive `Alert` at the top of the form, `C-PREF-CONFLICT`, outline action `C-PREF-CONFLICT` button "Reload preferences"; edits stay on screen; nothing re-decided (R6-AC7). Reload replaces every field, Job criteria included.
- 429 (11th save in a minute, R6-AC6): destructive `Alert` above the primary, `prefs.save.error.rateLimited`. Edits stay. No retry button: the fix is to wait, and the primary stays enabled.
- 5xx or network: Settings `prefs.save.error.network` in the same alert slot; wizard `C-WIZ-ERR-1` (offline `C-WIZ-ERR-2`) as r4 says. Edits stay. "Try again" re-submits. Per R6-AC11 nothing changed on the server, and the copy says so.
- Other 4xx with a message (CSRF): `prefs.save.error.api`, message verbatim, as EPIC-0004 r1 rules. A 5xx message is never shown.
- 401: sign-in redirect as built.

#### F23. (r6) Settings without the standalone Job criteria section

1. `JobCriteriaForm` is removed from `settings-page.tsx`, with its query from the page's loading gate. Settings order becomes Work authorization, Job preferences, Contact details, Monthly cost (Job preferences takes the slot the old section held, so nothing below it moves).
2. The anchor `#job-criteria` moves to the Job criteria group's heading inside Job Preferences. Every existing link keeps its URL, so R6-AC16 needs no link change, only the target. `useScrollToHash` waits for the preferences query, scrolls the group into view and focuses its heading (`tabIndex=-1`), as EPIC-0004 built for the old section.
3. The group has no Save of its own. "Save changes", "Saved." (`C-JC-SAVE`, `C-JC-SAVED`) and "Reload job criteria" (`C-JC-CONFLICT-ACTION`) are retired with the old section. `C-JC-SAVING` ("Saving…") is not retired: it is renamed `prefs.save.saving`, same text, the form primary's busy label (copy-deck.r6.md).

#### F24. (r5, slice C) Alert feeds verification row, invitee variant

Prerequisite: slice C merged, signed-in invitee on `/stack-posts`. The verification record is installation-wide and only the Operator may write it (K6: `PUT /v1/stack-posts/alert-feeds/verification` returns 404 to anyone else). Showing an invitee "Record verification" would send them into a dialog that always fails.

1. The row keeps the built shape: name `C-SP-VERIFY-SOURCE`, then badge, then one line. It has no button for an invitee in either state.
2. Not verified: badge `C-SP-VERIFY-NONE` (outline, `ShieldQuestionMark`), line `C-SP-VERIFY-WHY-INVITEE`. The line says Eve reads no Alert feed until the person who runs Eve records permitted use, and that search links work now. It names nobody: no email, name or link (r4 C33).
3. Verified: badge `C-SP-VERIFY-DONE` (success, `ShieldCheck`), line `C-SP-VERIFY-RECORD-INVITEE` with the date only. The basis is the Operator's own note and may name people or sources the invitee has no use for; see Open design questions 2.
4. No verification dialog is mounted for an invitee.
5. The Posts section empty state for an invitee while not verified uses `C-SP-POSTS-EMPTY-UNVERIFIED-TITLE` (unchanged), body `C-SP-POSTS-EMPTY-UNVERIFIED-BODY-INVITEE`, and no action link: "Go to Alert feeds" would lead to a row with nothing to do.
6. Primary action: not verified, none; verified, `C-SP-FEED-ADD` as built. Feed rows, the form and the 10-feed limit are the built ones, scoped to the invitee.
7. The Operator sees the built row and dialog, unchanged. Which variant renders comes from the session's role on `/me`; OPEN[frontend-engineer] reuse the same role check the Operator console uses.

### References

| Screen | Reference | Adopt | Reject |
|---|---|---|---|
| Job criteria group in a long settings form | [AirOps, Insights settings](https://mobbin.com/screens/d350d34b-f154-4ed8-af7f-780c1ce45bfc) | Split rows: group title and help on the left, chip fields stacked on the right, one rule between groups. Same as our `Section layout="split"` | Per-group "Add" buttons that save on their own; one save per record is the point of D20 |
| Same | [Mercor, Work preferences](https://mobbin.com/screens/fb371f8b-a2a6-4c95-9694-aa94dff2440d) | Job-matching preferences and a numeric floor with a unit addon in one form, each with a one-line consequence under it ("We won't reach out about roles below this") | Toast as the only save feedback; ours keeps the persistent applies line |
| Same | [Meetup, profile settings](https://mobbin.com/screens/b44ce9c4-5fa5-46c9-8e87-d068dc8ef342) | One "Save changes" at the end of several chip groups | Emoji chips and filled purple pills; our chips stay the built neutral ones |
| Chip list entry | [Klaviyo, Create tag group](https://mobbin.com/screens/441f35e7-51c0-4fce-b8cf-7c3081085583) | Input with an adjacent Add button and removable chips below, which is what EPIC-0004 built | Placing the list inside a dialog |
| Chip list entry | [Snowflake, Product updates](https://mobbin.com/screens/4395738a-6152-4b45-81d3-f849504066cb) | Helper line under the chip field saying what the entries do | Chips inside the input box; the built field keeps chips below the input for long lists at 375px |

EPIC-0004 `design-spec.r2.md` References still apply to the fields themselves.

### Screen blueprints

#### B-PREF-2. (r6) Job Preferences, "Job criteria" section (wizard step 3 and `/settings#preferences`)

- **Goal**: set how well a role must fit and which technologies it must mention before Eve ranks it.
- **Primary action**: the form's existing one, "Save and continue" (wizard) or "Save preferences" (Settings). The section adds none.
- **Section id**: `job-criteria`, on the section's `region`; heading focusable for hash arrival.
- **Reading order**:
  1. `prefs.criteria.title`, `prefs.criteria.help`.
  2. `prefs.criteria.match.label`, input with `prefs.criteria.match.suffix`, `prefs.criteria.match.help`, `prefs.criteria.match.error` (on refusal).
  3. Frameworks: `prefs.criteria.frameworks.label` with `prefs.criteria.list.count`, input with `prefs.criteria.frameworks.placeholder`, `prefs.criteria.list.add` (`prefs.criteria.list.addSr` for screen readers), `prefs.criteria.frameworks.help`, entry error (`prefs.criteria.error.*`), chips (`prefs.criteria.list.chipRemoveSr`) or `prefs.criteria.list.empty`.
  4. Technologies: same slots under `prefs.criteria.technologies.*`, then `prefs.criteria.list.techOff` when both lists are empty.
- **Disclosure**: none. Synonym rules ("React.js counts as React") stay in the Frameworks help, as built.
- **Wireframe, 375px** (single column; the section follows Role families with one hairline rule; invitee starting values):

```
┌─────────────────────────────────────┐
│ … Role families section …           │
│ Job title must contain  Optional    │  prefs.keyword.* (r4)
│ [ e.g. React                      ] │
│ Eve skips jobs whose title doesn't  │
│ contain this…                       │
│─────────────────────────────────────│  ledger rule
│ Job criteria                        │  prefs.criteria.title  (h2, #job-criteria)
│ Checked against what each posting   │  prefs.criteria.help
│ says, not only its title…           │
│                                     │
│ Minimum core Match                  │  prefs.criteria.match.label
│ [  70 | % ]                         │  w-28, suffix addon
│ Percent of a role's core            │  prefs.criteria.match.help
│ responsibilities your profile…      │
│                                     │
│ Frameworks                  0 of 20 │  label + list.count
│ [ e.g. React              ] [ Add ] │  input + outline Add
│ Eve ranks postings that mention any │  frameworks.help
│ one entry from either list…         │
│ None added.                         │  list.empty (muted)
│                                     │
│ Technologies                0 of 20 │
│ [ e.g. TypeScript         ] [ Add ] │
│ Languages, platforms and tools…     │  technologies.help
│ None added.                         │
│ With both lists empty, Eve doesn't  │  list.techOff
│ skip postings for technology.       │
│─────────────────────────────────────│
│ … Seniority and employment …        │
│ … Daily cap, Document emphasis …    │
│                                     │
│ ┌ ⊗ Couldn't save… ───────────────┐ │  save alert slot (only on failure)
│ └─────────────────────────────────┘ │
│ Saving re-checks the jobs Eve       │  prefs.save.help (always)
│ already found…                      │
│ [        Save preferences         ] │  primary, full width
│ Saved 23 Oct 2026, 14:05 WAT. Eve   │  prefs.save.applies (after a save)
│ re-checked the jobs it already…     │
│ Eligibility changes, like pay or    │  prefs.save.appliesLater (always with
│ hours, apply from each job's next…  │  the line above)
└─────────────────────────────────────┘
```

After-save lines (Settings only, r6 D25 split). Two `<p>` elements in one wrapper: 8px below the primary, 4px between the paragraphs (4px base). Both use the Secondary type role (Geist 13px / 1.45, muted), the timestamp in tabular figures. At 375px each wraps to the full 343px content width, about four lines each; at 1280px both sit in the fields column, capped at 72ch, left-aligned with the primary. They appear and disappear together. Neither paragraph is a live region. The save produces one announcement, the `C-PREF-SAVED` toast (Sonner, polite). Announcing 49 more words on every save would bury it, and the lines stay in reading order right after the primary, so a screen reader reaches them with the next swipe or arrow key.

Wizard at 375px: the primary sits in r4's sticky action bar; `prefs.save.help` and the alert slot sit directly above the bar in the content flow, so the bar stays one button high.

- **Wireframe, 375px, Owner with saved values**:

```
│ Frameworks                  2 of 20 │
│ [                         ] [ Add ] │
│ Eve ranks postings that mention…    │
│ (React ×) (Next.js ×)               │  chips wrap; long entries break
│ Technologies                1 of 20 │
│ [                         ] [ Add ] │
│ Languages, platforms and tools…     │
│ (TypeScript ×)                      │
```

- **Wireframe, 1280px** (split layout inside Settings' column: title and help left, fields right, the same grid every Job Preferences section uses):

```
│ Role families              │ … tiers …                                               │
│ Tier 1 jobs rank first…    │ Job title must contain  Optional                        │
│                            │ [ e.g. React                     ]                      │
│                            │ Eve skips jobs whose title doesn't contain this…        │
│────────────────────────────┼─────────────────────────────────────────────────────────│
│ Job criteria               │ Minimum core Match                                      │
│ Checked against what each  │ [  70 | % ]                                             │
│ posting says, not only its │ Percent of a role's core responsibilities your…         │
│ title. Eve ranks a job     │                                                         │
│ only if it meets these.    │ Frameworks                                      2 of 20 │
│                            │ [ e.g. React                          ] [ Add ]         │
│                            │ Eve ranks postings that mention any one entry…          │
│                            │ (React ×) (Next.js ×)                                   │
│                            │                                                         │
│                            │ Technologies                                    1 of 20 │
│                            │ [ e.g. TypeScript                     ] [ Add ]         │
│                            │ Languages, platforms and tools. Same rule as…           │
│                            │ (TypeScript ×)                                          │
│────────────────────────────┼─────────────────────────────────────────────────────────│
│ Seniority and employment   │ …                                                       │
│              …             │                                                         │
│                            │ Saving re-checks the jobs Eve already found…            │
│                            │ [ Save preferences ]                                    │
│                            │ Saved 23 Oct 2026, 14:05 WAT. Eve re-checked the jobs…  │
│                            │ Eligibility changes, like pay or hours, apply from…     │
```

Wizard step 3 at 1280px: r4's 220px rail plus 760px content column. The split layout collapses to stacked from lg inside 760px exactly as the other sections already do in step 3; nothing changes for this section.

#### B-PREF-3. (r6) Form-level save states (wizard step 3 and Settings)

- **Goal**: save the whole record once and know what the save did.
- **Primary action**: "Save preferences" or "Save and continue".
- **Reading order** at the bottom of the form: save alert slot (`prefs.save.error.network`, `.rateLimited`, `.api`; wizard `C-WIZ-ERR-1`, `C-WIZ-ERR-2`) → `prefs.save.help` → primary (`prefs.save.saving` while busy) → `prefs.save.applies` → `prefs.save.appliesLater` (both after a save, Settings only). At the top: `C-PREF-CONFLICT` alert, then `C-PREF-SUM` error summary.
- **Disclosure**: none. The R6-3 rule (what settles now, what waits) sits in `prefs.save.help` and the two after-save lines, `prefs.save.applies` and `prefs.save.appliesLater`; the detailed reasons live on each posting row.
- **Wireframe, 375px, conflict** (top of form):

```
│ Job preferences                     │
│ ┌─────────────────────────────────┐ │
│ │ ⊗ Your preferences changed in   │ │  C-PREF-CONFLICT (destructive Alert, focus)
│ │   another tab. Reload to see…   │ │
│ │   [ Reload preferences ]        │ │  outline
│ └─────────────────────────────────┘ │
│ … sections with edits kept …        │
```

- **Wireframe, 375px, rate limited** (bottom):

```
│ ┌─────────────────────────────────┐ │
│ │ ⊗ Too many saves in a minute…   │ │  prefs.save.error.rateLimited
│ └─────────────────────────────────┘ │
│ Saving re-checks the jobs Eve…      │
│ [        Save preferences         ] │
```

#### B-SP-1. (r5, slice C) Stack posts, Alert feeds verification row, invitee

- **Goal** (invitee): know whether feeds can be read yet, without a control they can't use.
- **Primary action**: none while not verified; `C-SP-FEED-ADD` once verified (built).
- **Reading order**: `C-SP-VERIFY-SOURCE` → badge `C-SP-VERIFY-NONE` or `C-SP-VERIFY-DONE` → `C-SP-VERIFY-WHY-INVITEE` or `C-SP-VERIFY-RECORD-INVITEE` → (verified) built feeds subsection.
- **Disclosure**: the basis text is not shown to invitees.
- **Wireframe, 375px, not verified**:

```
│ Alert feeds                           │  section title (built)
│ Google Alerts feeds                   │  C-SP-VERIFY-SOURCE
│ (🛡? Not verified)                     │  C-SP-VERIFY-NONE, outline
│ Eve can't read Alert feeds until      │  C-SP-VERIFY-WHY-INVITEE
│ setup is finished. Search links…      │
│                                       │  no button
```

- **Wireframe, 375px, verified**:

```
│ Google Alerts feeds                   │
│ (🛡✓ Verified)                         │  C-SP-VERIFY-DONE, success
│ Verified 21 Oct 2026                  │  C-SP-VERIFY-RECORD-INVITEE
│ Your feeds                    0 of 10 │  built
```

- **Wireframe, 1280px**: built one-line row, `Google Alerts feeds  (🛡? Not verified)  Eve can't read…`, with the button cell empty and no reserved width.

### Screen and component inventory

| Screen/Component | Purpose | Key elements | Notes |
|---|---|---|---|
| S4 Job Preferences form (r6) | Edit the whole record | Sections: Location and hours; Work arrangement; Exclusions; Pay; Role families; **Job criteria**; Seniority and employment; Daily cap; Document emphasis | Replaces r4's S4 section list. Same component in step 3 and Settings |
| S4d Job criteria section (new in the form) | Match percent and two technology lists | `Section layout="split" id="job-criteria"`; Match `InputGroup` + "%" addon; two built `CriteriaListField`; polite live region | Body moved from `JobCriteriaForm`; drop its `<form>`, Save `Button`, save `Alert`, `useSaveJobCriteria`. Field state joins the Job Preferences form model and its dirty check |
| S4 save footer (r6) | One save for the record | Alert slot, `prefs.save.help`, primary with `ButtonSpinner`, `prefs.save.applies`, `prefs.save.appliesLater` | Replaces `C-PREF-APPLIES` with the two after-save lines |
| Settings page (r6) | Lists Settings sections | Work authorization, Job preferences, Contact details, Monthly cost | `JobCriteriaForm` and `jobCriteriaQueryOptions` removed from the page gate |
| Ranked empty state, posting detail link, Stack posts search links | Lead to the criteria | Built `ButtonLink` to `/settings#job-criteria` | URL unchanged; target is now S4d (R6-AC16) |
| Alert feeds verification row, invitee (r5) | Read-only status | Name, badge, one line, no button, no dialog | Operator variant unchanged |
| Posts empty state, invitee, not verified (r5) | Explain empty posts | `QuietEmpty`, title, invitee body, no link | Operator variant unchanged |

### Feedback matrix

| Event | Pattern | Tone | Weight | Icon | Copy slot ID | Recovery action |
|---|---|---|---|---|---|---|
| Form loading (Settings or step 3) | Built Settings or wizard skeleton; the Job criteria section adds one field row and two list rows to it | Neutral | Outline | none | none | Wait |
| Preferences query fails | Built `LoadErrorAlert` for the page | Destructive | Strong | `CircleAlert` | built | Try again |
| Saving | Button spinner, `aria-busy` form, read-only inputs | Neutral | Outline | `ButtonSpinner` | `prefs.save.saving` | Wait (up to about 5 s) |
| Saved (Settings) | Toast plus two persistent lines under the button | Neutral | Plain | Sonner default | `C-PREF-SAVED` (the only announcement), `prefs.save.applies`, `prefs.save.appliesLater` (static, not live) | Edit again |
| Saved (wizard step 3) | Step advances, rail tick; no toast (r4 F3) | Neutral | Plain | `CircleCheck` in rail | none | Revisit step |
| Match not a whole number 1 to 100 | Inline field error, announced; summary entry | Destructive | Strong | `CircleAlert` | `prefs.criteria.match.error`, `C-PREF-SUM` | Fix the number |
| List entry blank, full, too long, bad characters, duplicate | Inline under the list input on Add or Save, announced | Destructive | Strong | `CircleAlert` | `prefs.criteria.error.empty`, `.full`, `.long`, `.chars`, `.dup` | Fix or remove |
| Server duplicate in a list | Inline under the chip, focus on its remove button; summary entry | Destructive | Strong | `CircleAlert` | `prefs.criteria.error.dupServer`, `C-PREF-SUM` | Remove one |
| Any field error anywhere in the form | Error summary at top, focus to it | Destructive | Strong | `CircleAlert` | `C-PREF-SUM` | Follow the links |
| Chip added or removed | Polite live region only | Neutral | Plain | none | `prefs.criteria.list.liveAdded`, `.liveRemoved` | Undo by add or remove |
| Both lists empty (state) | Persistent muted line under Technologies | Neutral | Plain | none | `prefs.criteria.list.techOff` | Add an entry |
| List empty (state) | Muted line in place of chips | Neutral | Plain | none | `prefs.criteria.list.empty` | Add an entry |
| Stale `baseVersion` (409) | Alert panel at top, focus; edits kept; nothing re-decided | Destructive | Strong | `CircleAlert` | `C-PREF-CONFLICT` (text and button) | Reload preferences |
| Rate limited (429) | Alert panel above the primary, focus | Destructive | Strong | `CircleAlert` | `prefs.save.error.rateLimited` | Wait, then save |
| 5xx or network (Settings) | Alert panel above the primary, focus; edits kept | Destructive | Strong | `CircleAlert` | `prefs.save.error.network` | Try again |
| 5xx or network (wizard) | r4 inline alert | Destructive | Strong | `CircleAlert` | `C-WIZ-ERR-1`, `C-WIZ-ERR-2` | Try again |
| Other 4xx with message | Alert panel, message verbatim | Destructive | Strong | `CircleAlert` | `prefs.save.error.api` | Per message |
| Posting re-decided at save (keyword, family, Match, technologies) | Status label on the row on next load; no toast | Neutral | Plain | built Skipped icon | built and r4 row reasons | Change preferences |
| Posting returned to waiting at save | Built "waiting to be checked" status on next load | Neutral | Outline | built | built | None needed |
| Arrive via `#job-criteria` | Scroll and focus the section heading | Neutral | Plain | none | `prefs.criteria.title` | none |
| Ranked empty because of criteria | Built empty state, link to S4d | Neutral | Plain | `ListChecks` | `C-JC-EMPTY-TITLE`, `C-JC-EMPTY-BODY` (r6 revision), `C-JC-EMPTY-ACTION` | Change job criteria |
| Alert feeds not verified, invitee | Status label + text, no action | Neutral | Outline | `ShieldQuestionMark` | `C-SP-VERIFY-NONE`, `C-SP-VERIFY-WHY-INVITEE` | None; waits on the Operator |
| Alert feeds verified, invitee | Status label + date | Success | Plain | `ShieldCheck` | `C-SP-VERIFY-DONE`, `C-SP-VERIFY-RECORD-INVITEE` | none |
| Posts empty, not verified, invitee | Empty state, no link | Neutral | Plain | built | `C-SP-POSTS-EMPTY-UNVERIFIED-TITLE`, `C-SP-POSTS-EMPTY-UNVERIFIED-BODY-INVITEE` | Use search links |

### Status map

| Status | Weight | Tone | Icon | Why this weight |
|---|---|---|---|---|
| Technology rule off (both lists empty) | Plain | Neutral | none | A valid default, not a problem; invitees start here |
| Save in progress | Outline | Neutral | spinner | Something is happening; the user waits |
| Save refused (409, 429, network) | Strong | Destructive | `CircleAlert` | Nothing was saved; the user must act or wait |
| Alert feeds not verified, invitee | Outline | Neutral | `ShieldQuestionMark` | Pending on someone else; outline says "in progress", not "your fault" |
| Alert feeds verified | Plain | Success | `ShieldCheck` | Settled |

### Copy slots

IDs follow r4's `screen.element.state` keys. "Carries" names the built EPIC-0004 or EPIC-0005 string the Copywriter starts from; carrying it unchanged is allowed where the intent is unchanged.

| ID | Screen/Component | Situation | Condition | Intent (what the string must convey) | Budget | Carries | Gherkin ID |
|---|---|---|---|---|---|---|---|
| `prefs.criteria.title` | B-PREF-2 | Section heading | Always | Names the group. Fixed by PRD R6-5: "Job criteria" | 2 words | C-JC-SEC-TITLE | R6-AC7 |
| `prefs.criteria.help` | B-PREF-2 | Section help (left column from lg) | Always | These are checked against the posting's content, unlike the title keyword above; Eve ranks a job only if it meets them. No save behaviour here | 25 words | C-JC-SEC-DESC (first sentence) | R6-AC7, R6-1 |
| `prefs.criteria.match.label` | B-PREF-2 | Field label | Always | Names the percent | 4 words | C-JC-MATCH-LABEL | EPIC-0004 AC 2.x |
| `prefs.criteria.match.suffix` | B-PREF-2 | Input addon | Always | Unit | 1 char | C-JC-MATCH-SUFFIX | |
| `prefs.criteria.match.help` | B-PREF-2 | Field help | Always | What the percent measures; default is 70 | 20 words | C-JC-MATCH-HELP | R6-AC14 |
| `prefs.criteria.match.error` | B-PREF-2 | Field error | Not a whole number 1 to 100 | The allowed range | 10 words | C-JC-MATCH-ERR | EPIC-0004 AC 2.2, 2.3 |
| `prefs.criteria.frameworks.label` | B-PREF-2 | List label | Always | Names the list | 1 word | C-JC-FW-LABEL | |
| `prefs.criteria.frameworks.help` | B-PREF-2 | List help | Always | Any one entry from either list is enough; spellings count; says this reads the posting text, not the title | 25 words | C-JC-FW-HELP | R6-1 |
| `prefs.criteria.frameworks.placeholder` | B-PREF-2 | Input placeholder | Empty input | Example entry | 3 words | C-JC-FW-PLACEHOLDER | |
| `prefs.criteria.technologies.label` | B-PREF-2 | List label | Always | Names the list | 1 word | C-JC-TECH-LABEL | |
| `prefs.criteria.technologies.help` | B-PREF-2 | List help | Always | What belongs here; same rule as Frameworks | 12 words | C-JC-TECH-HELP | |
| `prefs.criteria.technologies.placeholder` | B-PREF-2 | Input placeholder | Empty input | Example entry | 3 words | C-JC-TECH-PLACEHOLDER | |
| `prefs.criteria.list.count` | B-PREF-2 | Counter beside label | Always | `{n}` of the 20 limit | 8 chars (reason: "20 of 20" is 8; "{n}/20" fits 6 but screen readers say "20 slash 20", and it would stop matching the `liveAdded` and `liveRemoved` strings. At 13px muted tabular figures, 8 chars is about 52px; beside "Technologies", the longest label, the row needs about 140px of the 328px content width at 360px and fits on one line at 375px and in the 1280px fields column) | C-JC-LIST-COUNT | EPIC-0004 AC 3.2 |
| `prefs.criteria.list.add` | B-PREF-2 | Outline button | Always | Adds the typed entry | 1 word | C-JC-LIST-ADD | |
| `prefs.criteria.list.addSr` | B-PREF-2 | Button accessible name | Always | Add to `{list}` | 4 words | C-JC-LIST-ADD-SR | |
| `prefs.criteria.list.empty` | B-PREF-2 | Muted line | List empty | Nothing added yet | 3 words | C-JC-LIST-EMPTY | R6-AC14 |
| `prefs.criteria.list.techOff` | B-PREF-2 | Muted line under Technologies | Both lists empty | No posting is skipped for technology | 15 words | C-JC-TECH-OFF | EPIC-0004 AC 5.1 step 5 |
| `prefs.criteria.list.chipRemoveSr` | B-PREF-2 | Chip remove accessible name | Always | Remove `{entry}` from `{list}` | 6 words + entry | C-JC-CHIP-REMOVE-SR | |
| `prefs.criteria.list.liveAdded` | B-PREF-2 | Live region | After add | Entry, list, new count | 10 words + entry | C-JC-LIVE-ADDED | |
| `prefs.criteria.list.liveRemoved` | B-PREF-2 | Live region | After remove | Entry, list, new count | 10 words + entry | C-JC-LIVE-REMOVED | |
| `prefs.criteria.error.empty` | B-PREF-2 | Entry error | Add with blank input | Type a name first | 6 words | C-JC-ERR-EMPTY | EPIC-0004 AC 3.x |
| `prefs.criteria.error.full` | B-PREF-2 | Entry error | 21st entry | Limit and fix | 15 words | C-JC-ERR-FULL | EPIC-0004 AC 3.2 |
| `prefs.criteria.error.long` | B-PREF-2 | Entry error | Over 40 characters | Limit | 10 words | C-JC-ERR-LONG | EPIC-0004 AC 3.3 |
| `prefs.criteria.error.chars` | B-PREF-2 | Entry error | Disallowed character | Allowed set | 15 words | C-JC-ERR-CHARS | EPIC-0004 AC 3.1 |
| `prefs.criteria.error.dup` | B-PREF-2 | Entry error | Duplicate on add | Already listed | 5 words | C-JC-ERR-DUP | EPIC-0004 AC 3.7 |
| `prefs.criteria.error.dupServer` | B-PREF-2 | Chip error | Server duplicate | Which entry repeats; remove one to save | 12 words + entry | C-JC-ERR-DUP-SERVER | R6-AC5 |
| `prefs.save.help` | B-PREF-3 | Line above the primary | Always, Settings and wizard | One save covers every section and re-checks the jobs Eve already found against the title keyword, families and Job criteria; nothing is sent by saving | 25 words | C-JC-SEC-DESC (second sentence) | R6-3, R6-AC10 |
| `prefs.save.saving` | B-PREF-3 | Primary label while busy | Saving | In progress | 2 words | C-JC-SAVING | |
| `prefs.save.applies` | B-PREF-3 | Persistent line under the primary, paragraph 1 | After a save (Settings) | Saved `{date time}`. Jobs Eve could settle are already updated; some wait for their next check. Together with `prefs.save.appliesLater`, replaces `C-PREF-APPLIES` | 25 words (D25) | C-PREF-APPLIES | R6-3 |
| `prefs.save.appliesLater` | B-PREF-3 | Persistent line under the primary, paragraph 2 | After a save (Settings), always with `prefs.save.applies` | Eligibility changes apply from each job's next check. Queued jobs are checked again before sending; sent ones keep their results | 25 words (D25) | C-PREF-APPLIES | R6-3, R6-4, r4 AC 4.23 |
| `prefs.save.error.network` | B-PREF-3 | Alert above the primary | 5xx or network, Settings | Nothing was saved and nothing changed; try again | 15 words | C-JC-SAVE-ERR-NET | R6-AC11 |
| `prefs.save.error.rateLimited` | B-PREF-3 | Alert above the primary | 429 | Too many saves this minute; nothing changed; wait a minute | 15 words | none | R6-AC6 |
| `prefs.save.error.api` | B-PREF-3 | Alert above the primary | Other 4xx with message | `{error.message}` verbatim | n/a | C-JC-SAVE-ERR-API | |
| `C-PREF-CONFLICT` (r6 review) | B-PREF-3 | Alert at top + button | 409 `preferences_stale` | Changed elsewhere; reload to see the latest. Button "Reload preferences". Must not imply a merge. Settled for r6: the r4 text holds now that it covers Job criteria (copy-deck.r6.md). Saying "your edits here aren't saved" is a pending owner PROPOSAL in copy-deck.r6.md, not part of this slot | 20 words + button | r4 + C-JC-CONFLICT | R6-AC7 |
| `C-PREF-SUM` (r6 review) | Form top | Error summary | 1+ field errors | Count and links; link text uses each field's label, including the three group fields | r4 | r4 | R6-AC5 |
| `C-JC-EMPTY-BODY` (r6 revision) | Ranked empty | AC 6.3 holds | Names the tab skipped postings are on. Built text says "Skipped and excluded"; D17 renamed it "Skipped by rules", and R6-2 puts both criteria skips there | 18 words | C-JC-EMPTY-BODY | R6-AC9, R6-AC16 |
| `C-SP-VERIFY-WHY-INVITEE` | B-SP-1 | Row text | Invitee, not verified | Eve reads no Alert feed until the person who runs Eve records permitted use; search links work now. Names nobody; no action for the reader | 25 words | C-SP-VERIFY-WHY | r5 BLOCKER[designer] |
| `C-SP-VERIFY-RECORD-INVITEE` | B-SP-1 | Row text | Invitee, verified | Verified `{date}`; no basis | 4 words + date | C-SP-VERIFY-RECORD | r5 |
| `C-SP-POSTS-EMPTY-UNVERIFIED-BODY-INVITEE` | Posts section | Empty state body | Invitee, not verified | Posts start once Alert feeds can be read; search links work meanwhile. No instruction to record anything | 18 words | C-SP-POSTS-EMPTY-UNVERIFIED-BODY | r5 |

Retired: `C-JC-SAVE`, `C-JC-SAVED`, `C-JC-CONFLICT`, `C-JC-CONFLICT-ACTION`, `C-PREF-APPLIES` (replaced by `prefs.save.applies` and `prefs.save.appliesLater`).

### Interaction patterns

- **Loading.** No new spinner. The Job Preferences skeleton grows by the section's rows. In Settings the page's loading gate now waits for the preferences query instead of the old criteria query.
- **Empty.** First run (invitee): Match 70, both lists `prefs.criteria.list.empty`, `techOff` shown. That is a complete, valid state; no prompt to add entries.
- **Dirty check.** Adding or removing a chip, or editing the percent, enables the primary and arms r4's `C-CONFIRM-E2-1` and the native leave prompt. Text typed in a chip input but not added also counts as a change, because Save adds it (EPIC-0004 J3).
- **Motion.** Chips appear and leave with the built behaviour. Scroll to `#job-criteria` uses the built smooth scroll, instant under reduced motion. No motion is added for the save.
- **Re-decision visibility.** The save changes posting statuses on the server only. Job Postings and Stack posts show the result on the next visit through query invalidation. No banner on Job Postings announces "your preferences changed these": the row reasons already say why each posting is skipped.
- **Destructive confirmations.** None. Raising the percent or adding a technology can skip ranked postings and drop queued Applications at claim time (R6-4). r4 already decided no extra dialog for excluding families; the same reasoning holds, and `prefs.save.help` states the effect before the press.

### Style decisions

Per DESIGN.md.

### Worst-case data

| Component | Long text | Empty | Huge count | Missing field | Behaviour |
|---|---|---|---|---|---|
| Chip list | 40-character unbroken entry ("SuperLongFrameworkNameWithoutSpaces1234") | `list.empty` line | 20 chips per list | n/a | Chips wrap; text breaks with `overflow-wrap:anywhere`; chip max width 100% at 360px; remove button stays 40px on coarse pointers |
| Match input | Pasted "1000000000000" | Blank on save | n/a | n/a | No `maxLength`; validation shows `match.error`; the input stays w-28 and scrolls its text |
| Section help at 1024px | Copy at full 25 words | n/a | n/a | n/a | Left column wraps; fields column top-aligned |
| `prefs.save.applies` + `prefs.save.appliesLater` | 25 words + timestamp, then 25 words | Neither shown before the first save | n/a | n/a | Two paragraphs, 4px apart; each wraps under the button at 375px (about four lines each), max 72ch at 1280px |
| Error summary | All three group fields plus others invalid | n/a | 12+ links | n/a | List grows; the alert scrolls with the page, never fixed |
| Verification date, invitee | n/a | n/a | n/a | Record without date (should not happen) | Treat as not verified and show the invitee not-verified line |

### Accessibility requirements

- The Job criteria section is a labelled `region` (built `Section`). Its h2 has `tabIndex=-1` and is the focus target for `#job-criteria`.
- The Match input keeps `aria-describedby` to help and, when invalid, to the error; `aria-invalid` set on error.
- Each list input has a visible label; the Add button's accessible name is `list.addSr`; each chip's remove button is `list.chipRemoveSr`. Focus after removing goes to the next chip, else the previous one, else the input, as built.
- Live announcements for chips stay polite and separate from the form's error summary.
- The save alert receives focus when shown; the error summary receives focus on validation failure; the conflict alert receives focus on 409.
- The primary keeps `focusableWhenDisabled` while saving so focus doesn't drop to `body`.
- Invitee verification row: badge is icon plus text; with no button, the row has no focusable element, which is correct for read-only status.

### Responsive behavior

| Surface | < 640 (from 360) | 640–1023 | ≥ 1024 |
|---|---|---|---|
| Job criteria section | Single column; Match input w-28; list input and Add on one row (Add 64px min); chips wrap below | Same | Split: title and help left, fields right (r4 Job Preferences row) |
| Save footer, Settings | Primary full width; help above, the two after-save lines below | Primary auto width | Same |
| Save footer, wizard | r4 sticky action bar; help and alert slot above it in the flow | r4 | r4 |
| Invitee verification row | Stacked: name, badge, line | Stacked | Built one-line row, no button cell |

### Open design questions

1. Resolved by D25: the after-save text is two strings of 25 words or fewer, `prefs.save.applies` and `prefs.save.appliesLater`, laid out as two paragraphs (B-PREF-2, after the 375px wireframe).
2. Resolved by owner decision D24: from slice C, `GET /v1/stack-posts/alert-feeds` returns `verificationBasis: null` to every Candidate except the Operator (`architecture.r6.md`, R6-AC18). The invitee row shows no basis because the API sends none, not only because the UI hides it.

### Blockers

- RESOLVED: BLOCKER[copywriter], by `copy-deck.r6.md`: every slot has a key (39/39), `C-PREF-CONFLICT` keeps the r4 text (review F-R6-05), `C-PREF-SUM` unchanged, `C-JC-EMPTY-BODY` names Skipped by rules. Original ask: fill every new slot above (`prefs.criteria.*`, `prefs.save.*`, three `C-SP-*-INVITEE` slots), review `C-PREF-CONFLICT` and `C-PREF-SUM` for r6, and revise `C-JC-EMPTY-BODY` (it names the old "Skipped and excluded" tab). `prefs.criteria.help` and the Frameworks help must tell the title keyword (job title only) apart from the lists (what the posting mentions). Carried `C-JC-*` strings may stay byte-equal where the intent is unchanged.
- BLOCKER[frontend-engineer] (informational, for B2; open until built): move the `JobCriteriaForm` body into the Job Preferences form as S4d with `id="job-criteria"`, delete the section from Settings, retire `useSaveJobCriteria`, invalidate postings, posting detail and Stack posts queries on save. OPEN[frontend-engineer]: the role check for the invitee verification variant (slice C).
- RESOLVED: BLOCKER[gherkin-spec-writer], by `gherkin/job-criteria-in-preferences.feature`: `#job-criteria` landing (:315, :337), the 429 alert (:242, :254, :263), the invitee verification row without a record action (:811).

### TL;DR for downstream agents

- Job criteria (Match %, Frameworks, Technologies) become a section of the Job Preferences form, right after Role families and its title keyword, in wizard step 3 and Settings. The anchor `#job-criteria` moves with it, so existing links keep working (R6-AC16).
- One primary saves the whole record. `prefs.save.help` before the press and `prefs.save.applies` after it say that a save re-checks found jobs: some settle now, some wait. No counts. 409 keeps r4's `C-PREF-CONFLICT`; 429 and network failures get alerts above the primary; edits always stay on screen.
- Invitees start at 70% with empty lists, which shows "None added." and the technology-off line. The standalone Settings section and its own Save, "Saved." toast and "Reload job criteria" go away.
- Invitee Alert feeds row (slice C): badge and one line, no button, no dialog, no basis, names nobody. Posts empty state for invitees loses its link.
- Copywriter: fill the `prefs.criteria.*`, `prefs.save.*` and `C-SP-*-INVITEE` slots, and fix the tab name in `C-JC-EMPTY-BODY`. The API withholds `basis` from invitees (D24).
