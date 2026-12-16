# EPIC-0007 Copy deck: Hiring posts (r3)

## r3 changes

This revision fixes one string, `C-DATA-1`, the posts retention line on the privacy page. Everything not listed here is unchanged from r2.

Inputs added in r3: EPIC-0001 `copy-deck-12-month-expiry.md` (`C-RET-1`, row 61; Retired table, row 99) and the built Retention section (`apps/web/src/pages/privacy/ui/retention-section.tsx`, `entities/retention/model/copy.ts`, `entities/stack-post/model/hiring-copy.ts` in the `epic-0007-p3-fe` worktree).

1. **`C-DATA-1` first sentence removed.** The r2 text opened with "Application records, documents, answers and Outcomes stay until you delete them." EPIC-0001 slice 9 retired the old `C-DATA-1` and shipped `C-RET-1` as the Retention section description: "Detailed records are deleted automatically 12 months after creation, on the same date one year later. This covers documents, answers and Outcomes. Minimal records stay to block duplicates." The r2 first sentence says the opposite of that, so it is cut. `C-DATA-1` now states only the Stack posts and Hiring posts limits.
2. **Final string, from Phase 3:** "Eve deletes Stack posts and Hiring posts 90 days after it first finds them, and keeps no more than your newest 2,000 of each." 24 words, 125 characters. This is the second sentence the frontend already shipped (`hiringCopy.dataRetentionPosts`). **Confirmed as built; no frontend change.**
3. **Placement:** a second paragraph in the Retention section description, directly after `C-RET-1`, as built. `C-RET-1` covers Application records; `C-DATA-1` covers posts. Neither restates the other, and neither says anything is kept until the Candidate deletes it.
4. **Pre-Phase-3 row** cut the same way: "Eve deletes Stack posts 90 days after it first finds them, and keeps no more than your newest 2,000." 100 characters. Only relevant if a build without Hiring posts ships after slice 9.
5. **Key note:** EPIC-0001 marks the old `C-DATA-1` (`recordCopy.retention`) as retired. This deck reuses the key name for the posts line only. The retired Application-records string must not come back.
6. **Gherkin:** the privacy page now has an assertion in Gherkin r6. The Conflicts note for QA is updated.


## r2 changes

This revision resolves BLOCKER[copywriter] (r2) from `design-spec.r2.md` (Blockers), `architecture.r2.md` SA-6 and `api-contract.r1.md`. It applies owner decisions D12, D14 and D16: every Candidate records their own permitted-use check for their own Hiring Alert feeds. No Hiring view string names the Operator, "the person who runs your Eve", an admin or a shared record. No string implies that anyone else confirms, approves or validates a Candidate's feeds. Phase 3 only. Phases 1 and 2 have no copy change. Everything not listed here is unchanged from r1.

Inputs added in r2: `prd.r2.md` (AC 6.3, 6.6, 7.5, 9.1), `architecture.r2.md` (SA-6, downstream table), `api-contract.r1.md` (`GET hiring-feeds`, `PUT hiring-feeds/verification`, the 409 `alert_feeds_not_verified` message), `design-spec.r2.md` ("r2 copy slot changes", H6, H6b, H7 step 7, B3), `owner-decisions.md` D12 to D16, and EPIC-0005 `copy-deck.md` (C-SP-VERIFY-* voice and reused dialog strings).

1. **Removed:** `C-HP-VERIFY-MISSING-BODY-OPERATOR`. No role variant exists.
2. **Rewritten:**
   - `C-HP-VERIFY-MISSING-TITLE`: "Hiring Alert feeds aren't available yet" → "You haven't recorded permitted use". The r1 title read as if someone else would switch the feeds on. The new title says what is missing and who does it.
   - `C-HP-VERIFY-MISSING-BODY`: "The person who runs your Eve hasn't confirmed…" → "Eve reads your Hiring Alert feeds only after you record that reading them is permitted. Hiring search links and Check this job still work." 24 words, 138 characters.
   - `C-HP-VERIFY-MISSING-ACTION`: link "Record it under Stack posts" → outline button "Record permitted use". It opens the dialog in place.
   - `C-HP-VERIFY-DONE`: "Permitted use recorded {date}, shared with Stack posts" → "Permitted use recorded {date}".
   - `C-HP-POSTS-EMPTY-UNVERIFIED-TITLE`: "Hiring posts start after permitted use is recorded" → "Hiring posts start after you record permitted use". Active voice, and the Candidate is the one who records it.
   - `C-HP-POSTS-EMPTY-UNVERIFIED-BODY`: "Until then, Eve reads no Hiring Alert feeds…" → "Until then, you can't add Hiring Alert feeds. Hiring search links still work." The r1 line is literally true, but the Candidate has no feeds for Eve to read at this point. Registration is what is blocked (AC 6.3), so the new line names that.
3. **New:** `C-HP-VERIFY-UPDATE` "Update", `C-HP-VERIFY-UPDATE-SR` "Update permitted use for Hiring Alert feeds", `C-HP-VERIFY-DIALOG-TITLE` "Permitted use for Hiring Alert feeds", `C-HP-VERIFY-DIALOG-HELP`, `C-HP-VERIFY-SUBMIT` "Save permitted use", `C-HP-VERIFY-SAVED` "Permitted use saved.", `C-HP-VERIFY-ERR-NET` "Couldn't save permitted use. Nothing changed. Try again.", `C-HP-POSTS-EMPTY-UNVERIFIED-ACTION` "Go to Hiring Alert feeds".
4. **Naming.** In the Hiring view, the record is called "permitted use" everywhere ("Record permitted use", "Update", "Save permitted use", "Permitted use saved."). EPIC-0005 calls the same kind of record "verification" ("Record verification", "Save verification"). The two lists therefore read differently, and a Candidate can tell which record a control changes. The reused dialog field labels keep "Verification date (Required)" (see Conflicts, note for Designer).
5. **Glossary:** "permitted use" now means the Candidate's own record for their Hiring Alert feeds. "the person who runs your Eve" is listed as an avoided phrase in the Hiring view. "record" and "Update" get rows, and "verify, confirm, approve, validate" are avoided in the Hiring view.
6. **Accessibility:** the "Verification states" row is rewritten. New rows cover the Update button, the dialog and the posts empty-state link.
7. **Gherkin:** the new "Replaces Gherkin slot" entries and a new BLOCKER[gherkin] list the HAF and HP scenarios whose quoted text must change.
8. **409 `alert_feeds_not_verified`:** the contract message is unchanged ("Record the permitted-use verification for Google Alerts feeds before registering a feed.") and names no one, so it meets D12. The web shows it only in the defensive case (design-spec r2 H6b step 10, via `C-SP-ERR-API`). Normally the web keys the no-record state on `verification === null` and shows the `C-HP-VERIFY-MISSING-*` panel. No deck change.

All strings were counted: words split on spaces, characters with `{date}` rendered as "21 Oct 2026" (11 characters). Every new or rewritten string fits its design budget.

## r1 changes

This revision resolves BLOCKER[copywriter] from `design-spec.r1.md` (Blockers). Everything not listed here is unchanged from `copy-deck.md`.

1. **Two rows added**, Hiring view only, under Hiring Alert feeds (Phase 3). They replace the reused `C-SP-FEED-ERR-NET` and `C-SP-REMOVE-ERR-NET` in the Hiring view; the Stack posts view keeps those.
   - `C-HP-FEED-ERR-NET`: "Couldn't add the Hiring Alert feed. Nothing was saved. Try again." 65 characters, 11 words.
   - `C-HP-REMOVE-ERR-NET`: "Couldn't remove the Hiring Alert feed. Eve still reads it. Try again." 69 characters, 12 words.
   Both fit the design budget (12 words / 70 characters) and follow the voice: what failed, what state the Candidate is left in, then the next step, no blame, no apology. Text kept as proposed; no rule is broken.
2. **`C-HP-VERIFY-MISSING-BODY-OPERATOR` note updated.** It is chosen by `canRecordVerification` on the Hiring feeds list response (`architecture.r1.md` (b), SA-5), not a session `isOperator` field. The fallback "show the invitee text to everyone until `isOperator` exists" is removed. The intro bullet, the `C-HP-VERIFY-MISSING-BODY` and `C-HP-VERIFY-MISSING-ACTION` State columns, the accessibility row and the TL;DR say the same. The two Operator rows now cite the Gherkin r1 HAF Outline keyed on the flag.
3. **`C-HP-CHECK-HELP-SOLO` decision recorded.** The Designer kept it at 31 words as a written text-budget exception (`design-spec.r1.md` r1 change 1 and B2) and rejected the 25-word fallback. The PM confirmed in `prd.r1.md` AC 1.4 that it satisfies AC 1.4 when `C-HP-HINT` is not rendered. Text unchanged. The row note now cites both, and the display rule includes the Designer's loading and failed-to-load states.
4. **Conflicts** updated to match items 1 to 3: the SOLO BLOCKER[designer] and the Operator-variant BLOCKER[designer] are marked resolved, and the `*-ERR-NET` note is marked adopted. The two BLOCKER[gherkin] entries are left as written; this revision does not rule on them.

Inputs: `prd.md` (AC 1.1 to 10.5), `owner-decisions.md` (D1 to D9), `gherkin/*.feature` r0 and `gherkin/README.md` (proposed slots), `design-spec.md` (87 `C-HP-*` slots), `architecture.md` notes SA-2 and SA-3, EPIC-0005 `copy-deck.md` (voice and reused `C-SP-*` keys), EPIC-0006 `copy-deck.r1.md` (role family labels, "Not checked yet"), EPIC-0002 `copy-deck.r4.md` ("the person who runs your Eve", C33), and built copy in `features/paste-job-link`, `entities/job-posting/model/copy.ts` and `entities/requisition-record/model/copy.ts`.

Every design-spec slot has a row: 87 of 87, none dropped. Four strings are added on top, each in a place the design or architecture already defines:

- `C-HP-CHECK-HELP-SOLO`: the SA-2 variant. Same placement as `C-HP-CHECK-HELP`. r1: kept at 31 words as a Designer budget exception; PM confirmed it against AC 1.4.
- ~~`C-HP-VERIFY-MISSING-BODY-OPERATOR`~~: removed in r2 (D12, D14). Every Candidate sees the same `C-HP-VERIFY-MISSING-*` panel.
- `C-SP-FEED-ERR-OTHER-LIST`: the SA-3 `in_other_list` refusal in the Stack posts view. Same placement as `C-SP-FEED-URL-ERR-DUP`.
- `C-DATA-1` (revised text): the SA-3 privacy retention line. Existing slot, new words.

r1 adds two rows the Designer adopted in `design-spec.r1.md`: `C-HP-FEED-ERR-NET` and `C-HP-REMOVE-ERR-NET`.

r2: design-spec r2 has 100 `C-HP-*` slots. The deck has a row for every one, plus `C-HP-CHECK-HELP-SOLO`, the aliases and `C-SP-FEED-ERR-OTHER-LIST` as before.

Key conflicts are under Conflicts. Nothing is PENDING; build every string as written.

### Voice and tone

The voice is EPIC-0005's: short, literal, second person, cause then next step, no apologies. This page adds one rule. Never let a hiring post look vetted. Eve builds links, reads Google Alerts feeds and stores what they return. It never opens LinkedIn, and it checks nothing about a job until the Candidate pastes the employer's application link into Check this job.

| Adjective | Do | Don't |
|---|---|---|
| Plain | "The limit is 10 Hiring Alert feeds. Remove one to add another." | "Maximum Hiring Alert feed capacity reached." |
| Exact | "Eve can't read LinkedIn, so this link will be saved as not supported." | "LinkedIn links may not work." |
| Honest | "Results will include posts that don't fit." | "Hiring posts matched to your profile." |

Tone by context:

- **Success.** A short fact with a full stop. "Hiring Alert feed added." No exclamation marks.
- **Error.** Cause, then the fix. A refused registration says what to do: remove, use another alert, or try again. Never blame the Candidate.
- **Warning.** Only the LinkedIn panel. Says what will happen and what to do instead, then offers to go ahead. It does not call the link wrong.
- **Empty.** Why the list is empty and the one next step, or that none is needed. No encouragement copy.
- **Destructive confirmation.** Removing a Hiring Alert feed is the only one. Name the feed, say what stops, what stays and what re-adding needs.

Mechanics, as EPIC-0005: sentence case; straight quotes; no em or en dashes; no parentheses in new UI strings except "(opens in a new tab)", "(optional)" and the email failure line; full stop on sentences, none on labels, buttons and badges; "WAT" after every clock time; dates through `formatWatDate` ("21 Oct 2026"); "…" is one character. Glossary terms keep their capitals mid-sentence ("Hiring post", "Hiring Alert feed", "Job Posting"); "role family" is lower case mid-sentence, as in EPIC-0006.

### Glossary

| Term | Use | Avoid | Notes |
|---|---|---|---|
| Hiring post | One stored LinkedIn post or article found through a Hiring Alert feed | Lead, job post, opportunity, Stack post (for this kind) | PRD proposed term. Never a Job Posting. |
| Hiring Alert feed | A Google Alerts RSS feed made from a hiring query and registered in the Hiring view | Hiring feed, job feed, Job Source | PRD proposed term. Inside its section, buttons and the subheading say "feed" ("Add feed", "Your feeds"), as EPIC-0005 does. Toasts, errors, dialogs and email say "Hiring Alert feed". |
| Alert feed | EPIC-0005's practitioner feed, registered under Stack posts | Stack feed, practitioner feed | When both lists appear in one string, say "an Alert feed under Stack posts" and "a Hiring Alert feed". |
| Hiring | The view tab; "the Hiring view" in sentences and email | Hiring tab, Jobs view | PRD-fixed tab label. |
| Hiring search links | The Phase 1 section and email part | Hiring searches (as a name), saved searches | Gherkin quotes it. |
| hiring query | The copyable Google Alerts string | Search string, filter | Block label "Hiring query". |
| search hints | What the links are | Search results, matches, filters | Carries AC 1.4: the links narrow a search, they verify nothing. |
| Check this job | The Phase 2 section and the per-row button | Verify job, Check post, Check link (as a name) | PRD-fixed. The submit keeps the built "Check link". |
| application link | The employer's job or apply URL the Candidate pastes | Job URL, apply URL, the real link | Always contrasted with "the LinkedIn post link". |
| Not vetted | The label on every Hiring post | Not checked, Not checked yet, Unchecked, Unverified, Lead | AC 7.4 bans EPIC-0006's wording; EPIC-0006 lists "Unchecked" as an avoided synonym for its badge; "Unverified" is a CONTEXT.md Eligibility term. |
| role family | One target Role family; "role families" for the setting | Category, job type, discipline | EPIC-0006 glossary. Labels come from `roleFamilyLabel`. |
| job titles | The family's fixed phrases shown in the fact list | Keywords, phrases (in UI) | |
| permitted use | r2: the Candidate's own record, date and basis, that reading their Google Alerts feeds is permitted. In the Hiring view it names the record ("Record permitted use", "Permitted use recorded {date}") | Verification (in Hiring view copy), approval, consent, licence, permission, shared record | EPIC-0005 term. The Hiring view uses "permitted use" for the record and its controls. Stack posts keeps "verification". The reused dialog field label "Verification date (Required)" is the one exception (see Conflicts). |
| record (verb) | The Candidate saving their own permitted-use check | Verify, confirm, approve, validate, enable (for this action) | r2. Only the Candidate acts. No string says anyone else confirms, approves or validates (D12). |
| Update | Changing the recorded date or basis | Edit, change verification, renew | r2. Button text. There is no delete (AC 6.6). |
| the person who runs your Eve | Not used in the Hiring view (r2, D12) | the Operator, the admin, a name or email, any third party | EPIC-0002 C33 phrase. Still valid elsewhere in Eve. No EPIC-0007 string names any other person. |
| Job Posting | What a successful paste creates | Job, listing, role (for the stored thing) | CONTEXT.md. |
| reads | Eve fetching a Hiring Alert feed | Scrapes, crawls, syncs | EPIC-0005. |

### Copy deck

Char limits are hard maximums for the rendered string with typical worst values: family "Solutions and customer engineering" (34 ch), a 60-character feed label, a 6-digit mask, a 300-character title only where noted. `{date}` is `formatWatDate`. Gherkin file abbreviations: HV `hiring-view`, HSL `hiring-search-links`, CTJ `check-this-job`, HAF `hiring-alert-feeds`, HP `hiring-posts`, DSH `daily-summary-hiring`. The **Replaces Gherkin slot** column marks strings whose proposed Gherkin slot reference must be replaced by this deck key and text in the Gherkin revision.

#### View frame

| Key (slot ID) | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Replaces Gherkin slot | Notes |
|---|---|---|---|---|---|---|---|
| C-HP-VIEW-STACK | View tab | always | Stack posts | 11, fixed | HV: "The Stack posts page offers two views, "Stack posts" and "Hiring"" | C-HP-VIEW-STACK | PRD-fixed. |
| C-HP-VIEW-HIRING | View tab | always | Hiring | 6, fixed | same | C-HP-VIEW-HIRING | PRD-fixed. |
| C-HP-VIEWS-SR | Tablist name | always | Stack posts views | 17 | — | — | |
| C-HP-DOC-TITLE | Document title | `view=hiring` | Hiring · Stack posts | 20 | — | — | View first so browser tabs differ. The shell suffix, if any, follows. |

#### Hiring search links (Phase 1)

| Key (slot ID) | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Replaces Gherkin slot | Notes |
|---|---|---|---|---|---|---|---|
| C-HP-LINKS-TITLE | Section h2 | Phase 1 | Hiring search links | 19, fixed | DSH and HSL quote it | — | |
| C-HP-LINKS-EDIT | Section action | ≥ 1 family | Change job criteria | 19 | — | — | Same text as C-SP-LINKS-EDIT: one destination, one name. |
| C-HP-HINT | Hint note | ≥ 1 family | Search hints for LinkedIn and Google. Results will include posts that don't fit. Eve can't check pay, hours or sponsorship from a search or post. | 145 | HV: "The Hiring view says these are search hints that cannot check pay, hours or sponsorship"; "The statement is visible without scrolling past the links" | C-HP-HINT | 25 words. Carries all three AC 1.4 facts. Must not be shortened. |
| C-HP-HINT-LINK | Link ending the hint | Phase 2 shipped (always, per D3) | Paste job links in Check this job | 33 | HV: "With Phase 2 shipped the statement points to "Check this job"" | part of C-HP-HINT | 7 words, 1 over the 6 budget, to name the section exactly as Gherkin requires. Jumps to `#check-this-job`. |
| C-HP-FAMILY-LABEL | Select label | ≥ 2 families | Role family | 11 | HSL family-choice scenarios | — | |
| C-HP-FAMILY-SINGLE | Static line | 1 family | Role family: {family} | 47 | — | — | Label form, so the one-family case reads like the select it replaces. |
| C-HP-LIVE-FAMILY | Polite live region | family changed | Links now search for {family} roles. | 51 | — | — | |
| C-HP-TITLES-LABEL | Fact label | ≥ 1 family | Job titles | 10 | — | — | |
| C-HP-TITLES-VALUE | Fact value | ≥ 1 family | {phrases} | — | HSL role phrase table | — | Confirmed: each phrase in straight double quotes, joined by ", ", nothing added. |
| C-HP-HINTS-LABEL | Fact label | ≥ 1 hint term | Plus any of | 11 | — | — | Reads as "the search also wants one of these words". |
| C-HP-HINTS-VALUE | Fact value | ≥ 1 hint term | {terms} | — | HSL hint-term scenarios | — | Confirmed: AC 2.5 order, unquoted, joined by ", ". |
| C-HP-LINKEDIN-CAP | Note under the facts | ≥ 1 family (D17, D18) | LinkedIn's own search limits how many terms a link can carry, so the LinkedIn posts links use fewer terms than the Google ones. | 128 | — | — | New in D17. Explains why the LinkedIn link drops the hint clause and, when technologies are saved, the role clause. Muted, no icon. |
| C-HP-GROUP-ANY | Group label, page and email | both lists empty | Any technology | 14 | HSL and DSH: "labelled with the copy for slot C-HP-GROUP-ANY" | C-HP-GROUP-ANY | |
| C-HP-ANYTECH-NOTE | Note | both lists empty | No frameworks or technologies saved, so these links match any technology. | 73 | HSL: "the note for slot C-HP-NO-TECH" | C-HP-NO-TECH | 11 words. |
| C-HP-ANYTECH-NOTE-LINK | Note link | both lists empty | Add job criteria | 16 | same | part of C-HP-NO-TECH | Same text as C-SP-LINKS-EMPTY-ACTION. To `/settings#job-criteria`. |
| C-HP-LINK-LI | Link, page and email | per group | LinkedIn posts | 14 | HSL LinkedIn link scenarios | — | Same words as C-SP-LINK-LI. |
| C-HP-LINK-G | Link, page and email | per group | Google posts | 12 | HSL Google link scenarios | — | Same words as C-SP-LINK-G-POSTS. |
| C-HP-LINK-LI-SR | Accessible name | per group | LinkedIn posts for {family} roles, {group label} (opens in a new tab) | — | HV accessibility and new-tab scenarios | — | Starts with the visible label. Suffix is C-SP-NEWTAB. |
| C-HP-LINK-G-SR | Accessible name | per group | Google posts for {family} roles, {group label} (opens in a new tab) | — | same | — | |
| C-HP-ALERTQ-TOGGLE | Disclosure | per group | Google Alerts query | 19 | HSL: "The section links to Google Alerts…" | — | Singular: one query per group. |
| C-HP-ALERTQ-TOGGLE-SR | Accessible name | per group | Google Alerts query for {group label} | — | — | — | State comes from `aria-expanded`. |
| C-HP-ALERTQ-HOWTO | Disclosure body | before Phase 3 | Create an alert with this query and set "Deliver to" to "RSS feed". | 67 | HSL: "Before Phase 3 ships the instruction does not point to a Hiring Alert feeds section" | C-HP-ALERTQ-HOWTO | 13 words. Promises nothing about Eve reading the feed. |
| C-HP-ALERTQ-HOWTO-FEEDS | Disclosure body | Phase 3 shipped | Create an alert with this query, set "Deliver to" to "RSS feed", then paste the feed URL under Hiring Alert feeds. | 114 | HSL: "Once Phase 3 ships the instruction names Hiring Alert feeds" | C-HP-ALERTQ-HOWTO (Phase 3 rows) | 21 words. "Hiring Alert feeds" is the in-page link to `#hiring-alert-feeds`. Never says "Alert feeds" alone. |
| C-HP-ALERTQ-LABEL | Block label | expanded | Hiring query | 12 | — | — | |
| C-HP-ALERTQ-BLOCK-SR | Block `aria-label` | expanded | Hiring query for {group label} | — | — | — | |
| C-HP-COPY-SR | Copy accessible name | per block | Copy hiring query for {group label} | — | HV: "A copy button announces success to screen readers" | — | |
| C-HP-LIVE-COPIED | Polite live region | after copy | Hiring query copied. | 20 | HV: "A copy button announces success…"; "A copy that the browser refuses…" | C-HP-LIVE-COPIED | Cleared after 2 s. A refused copy writes nothing here. |
| C-HP-NOFAMILY-TITLE | Empty state title | no family with phrases | No role family to search for | 28 | HSL: "With only Other targeted the section explains why…" | C-HP-LINKS-NOFAMILY | |
| C-HP-NOFAMILY-BODY | Empty state body | same | Hiring searches need job titles, and Other has none. Choose another role family in your job criteria. | 101 | same | C-HP-LINKS-NOFAMILY | 17 words. "Other" is the built family label. |
| C-HP-NOFAMILY-ACTION | Empty state link | same | Choose role families | 20 | HSL: "The empty-state link opens Settings at Role families" | C-HP-LINKS-NOFAMILY | To `/settings#job-criteria`; Role families is that section's first field. |

Reused here unchanged: C-SP-GROUP-N, C-SP-GROUP-LABEL, C-SP-NEWTAB, C-SP-ALERTQ-OPEN ("Open Google Alerts", replaces Gherkin C-HP-ALERTQ-OPEN), C-SP-COPY, C-SP-COPIED, C-SP-COPY-ERR ("Couldn't copy. The query is selected, so press Ctrl+C or Cmd+C.", replaces Gherkin C-HP-COPY-ERR).

#### Check this job (Phase 2)

| Key (slot ID) | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Replaces Gherkin slot | Notes |
|---|---|---|---|---|---|---|---|
| C-HP-CHECK-TITLE | Section h2 | Phase 2 | Check this job | 14, fixed | CTJ: every "in "Check this job"" step | — | PRD-fixed. |
| C-HP-CHECK-HELP | Description | Phase 2, and C-HP-HINT is on screen | Paste the employer's application link from the post, not the LinkedIn post link. Eve checks that job with your usual rules. | 123 | CTJ: "it shows the help text for slot C-HP-PASTE-HELP" | C-HP-PASTE-HELP | 21 words. Carries AC 5.1. |
| C-HP-CHECK-HELP-SOLO | Description, same place | **SA-2**: C-HP-HINT is not on screen (Phase 1 not shipped, or the no-family empty state) | Eve can't check pay, hours or sponsorship in a LinkedIn post. Paste the employer's application link from the post, not the post link. Eve checks that job with your usual rules. | 176 | CTJ help scenario; HV: "The statement is still shown when the links section shows its empty state" (see Conflicts) | C-HP-PASTE-HELP (Phase 2-only rows) | New. 31 words, over the slot's 25: it carries AC 5.1 plus the part of AC 1.4 that is still true with no links (Eve can't check those rules from a post). It says nothing about search hints, because none are on screen. r1: the Designer kept 31 words as a written budget exception and rejected the 25-word fallback because it drops "not the post link" (`design-spec.r1.md` r1 change 1, B2; 6 lines at 375px, 2 at 1280px). The PM confirmed it satisfies AC 1.4 (`prd.r1.md` AC 1.4). Shown whenever C-HP-HINT is not rendered, including while the links load or fail to load (`design-spec.r1.md` H4 step 1). |
| C-HP-CHECK-URL-LABEL | sr-only label | field | Application link | 16 | HV: "A field validation error is linked to its field and announced" | — | |
| C-HP-CHECK-SUBMIT | Filled button | idle | Check link | 10, built | CTJ | — | Alias of the built "Check link". |
| C-HP-CHECK-PENDING | Button | sending | Checking… | 9, built | — | — | Alias of the built "Checking…". |
| C-HP-CHECK-CREATED | Result line, `role="status"` | `created: true` | Job Posting saved. | 18 | CTJ created scenarios; "the row shows the existing result message with a link to the posting's detail page" | — | The status badge follows; nothing here suggests the job fits. |
| C-HP-CHECK-VIEW | Result link | `created: true` | View it | 7 | same | — | Same words as the built C-LINK-2 link, which goes to the same page. Accessible name "View it" is fine because the line before names the Job Posting. |
| C-HP-LI-WARN | Warning panel, `role="alert"` | linkedin.com host, not yet confirmed | Eve can't read LinkedIn, so this link will be saved as not supported. Paste the employer's application link if the post has one. | 128 | CTJ: "A linkedin.com URL shows a warning before anything is sent"; "A row field shows the LinkedIn warning…" | C-HP-PASTE-LINKEDIN-WARN | 23 words. Matches the Gherkin assertion clause for clause. |
| C-HP-LI-WARN-SEND | Outline button | warning shown | Save it anyway | 14 | CTJ: "The Candidate can send a linkedin.com URL anyway…" | part of C-HP-PASTE-LINKEDIN-WARN | "Save", not "Check": the server stores it and checks nothing, so the button says what happens. "Change link" has no button; the Candidate edits the field, which keeps focus (CTJ "chooses to change the link"). |

Reused here unchanged: C-VAL-LINK-1, C-VAL-LINK-2, C-LINK-1, C-LINK-2 with "View it", C-LINK-5 to C-LINK-7, C-LINK-9, C-LINK-9a, C-ERR-2.

#### Hiring Alert feeds (Phase 3)

| Key (slot ID) | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Replaces Gherkin slot | Notes |
|---|---|---|---|---|---|---|---|
| C-HP-FEEDS-SEC-TITLE | Section h2 | Phase 3 | Hiring Alert feeds | 18, fixed | HAF quotes it | — | Glossary term. |
| C-HP-FEEDS-DESC | Description | Phase 3 | Eve reads these feeds at 02:00, 08:00, 14:00 and 20:00 WAT and never opens LinkedIn. They're separate from the Alert feeds under Stack posts. | 141 | HAF schedule and separation scenarios | — | 24 words. |
| C-HP-PAUSED | Note | global pause | Scheduled reads are paused. You can still add feeds. Reads restart at the next scheduled time after automation resumes. | 119 | HAF global-pause scenarios | — | 19 words. Ends "after automation resumes" instead of C-SP-PAUSED's "after you resume automation", because an invitee can't lift the global pause (EPIC-0002). |
| C-HP-VERIFY-MISSING-TITLE | Empty state title | `verification === null` (every Candidate) | You haven't recorded permitted use | 34 | HAF r1 "Without the verification…" scenarios (to be replaced, see Conflicts) | C-HP-FEEDS-NOVERIFY | r2, rewritten. 5 words (budget 6). Second person: the Candidate is the one who records it. The r1 "Hiring Alert feeds aren't available yet" suggested someone else switches them on (D12). |
| C-HP-VERIFY-MISSING-BODY | Empty state body | same | Eve reads your Hiring Alert feeds only after you record that reading them is permitted. Hiring search links and Check this job still work. | 140 | same | C-HP-FEEDS-NOVERIFY | r2, rewritten. 24 words (budget 25), 138 ch. Says why the step is needed and what still works. Names no one else and no shared record (D12, AC 6.3). Same text for every Candidate. |
| C-HP-VERIFY-MISSING-ACTION | Outline button | same | Record permitted use | 24 | same | C-HP-FEEDS-NOVERIFY | r2, rewritten. 3 words, 20 ch (budget 4 / 24). Now a button that opens the H6b dialog empty, not a link to Stack posts. Outline (D9). Same words AC 6.6 calls "Record". |
| C-HP-VERIFY-DONE | Plain line | recorded | Permitted use recorded {date} | 34 | HAF r1 "With the verification recorded…" (to be replaced) | — | r2, rewritten. 4 words + date (budget 6). {date} is `formatWatDate(verification.verifiedOn)`, e.g. "Permitted use recorded 21 Oct 2026". No "shared with Stack posts". One fact only. The basis is never shown here (AC 6.6). |
| C-HP-VERIFY-UPDATE | Outline `sm` button after C-HP-VERIFY-DONE | recorded | Update | 16 | — | — | r2, new. 1 word, 6 ch (budget 2 / 16). The line before names the record. Opens H6b pre-filled. Accessible name is C-HP-VERIFY-UPDATE-SR. |
| C-HP-VERIFY-UPDATE-SR | Accessible name of C-HP-VERIFY-UPDATE | recorded | Update permitted use for Hiring Alert feeds | — | — | — | r2, new. 7 words (budget 8). Starts with the visible label "Update" (label-in-name). |
| C-HP-VERIFY-DIALOG-TITLE | `OverlayHeader` title | dialog open, record and update | Permitted use for Hiring Alert feeds | 36 | — | — | r2, new. 6 words (budget 6). Same title for record and update, as EPIC-0005. Differs from C-SP-VERIFY-DIALOG-TITLE ("Verify Google Alerts feeds") so the two dialogs can't be confused. |
| C-HP-VERIFY-DIALOG-HELP | Dialog body, first line | dialog open | This record is yours and covers only your Hiring Alert feeds. Eve reads them only after it's saved. Only you see the basis. | 125 | — | — | r2, new. 23 words (budget 25), 123 ch. Three facts: own record, scope, basis visibility (AC 6.6). Names no one else. No legal advice. "Only you see the basis" is true: the basis goes back only to its author and is never logged (contract). |
| C-HP-VERIFY-SUBMIT | Dialog filled submit | idle | Save permitted use | 20 | — | — | r2, new. 3 words, 18 ch (budget 3 / 20). Same for record and update. Pending state reuses C-SP-SAVING ("Saving…"). |
| C-HP-VERIFY-SAVED | Toast | save succeeded (record or update) | Permitted use saved. | 20 | — | — | r2, new. 3 words. One text for both. Never shows the basis. Same form as C-SP-VERIFY-SAVED ("Verification saved."). The form appearing after a first record is the next step, so the toast doesn't repeat it. |
| C-HP-VERIFY-ERR-NET | Dialog alert | save 5xx, network, or 4xx without message | Couldn't save permitted use. Nothing changed. Try again. | 70 | — | — | r2, new. 8 words, 56 ch (budget 12 / 70). C-ERR-2 form, as C-SP-VERIFY-ERR-NET, with this list's name for the record. Input kept. A 4xx with a message uses C-SP-ERR-API. |
| C-HP-FEEDS-TITLE | Subsection h3 | verified | Your feeds | 10 | — | — | "feed" alone inside its section, as EPIC-0005. |
| C-HP-FEEDS-COUNT | Counter | verified | {n} of 10 | 8 | HAF cap scenarios | — | Confirmed. Tabular figures. |
| C-HP-FEEDS-NONE | Line in place of rows | verified, 0 feeds | None yet. Create an alert from a query in Hiring search links. | 62 | — | — | 12 words. |
| C-HP-FEED-URL-HELP | Helper | form | The RSS link from your Google alert. The queries are in Hiring search links. | 76 | — | — | 14 words. |
| C-HP-FEED-ADD | Outline button | form idle | Add feed | 8 | HAF registration scenarios | — | Outline per D9. Same words as C-SP-FEED-ADD; the section heading names the term. |
| C-HP-FEED-ERR-LIMIT | Field error under URL | 11th feed | The limit is 10 Hiring Alert feeds. Remove one to add another. | 62 | HAF: "An 11th Hiring Alert feed is refused…"; concurrent cap scenario | C-HP-FEED-ERR-LIMIT | "10" as a numeral, so it is assertable. |
| C-HP-FEED-ERR-NET | Form alert | register 5xx, network, or 4xx without message on the hiring endpoint | Couldn't add the Hiring Alert feed. Nothing was saved. Try again. | 70 | — | — | r1, new. 11 words, 65 ch. Replaces the reused C-SP-FEED-ERR-NET in the Hiring view only, so the Hiring view never says "Alert feed" alone. Placement and focus as EPIC-0005 F4. |
| C-HP-FEED-ERR-OTHER-LIST | Field error under URL | **SA-3**: `in_other_list` from the hiring endpoint | This feed is already an Alert feed under Stack posts. Remove it there to add it here. | 85 | HAF: "A URL registered as a Stack posts Alert feed is refused as a Hiring Alert feed with a message naming that list"; "The cross-list check compares the trimmed URL" | C-HP-FEED-ERR-OTHER-LIST | 17 words. Names the list and the fix. |
| C-HP-FEED-FALLBACK-NAME | Row name, post source, email | no label | Hiring Alert feed | 17, fixed | HAF: "A Hiring Alert feed with no label is shown…" | — | Confirmed. Mask follows as its own element. |
| C-HP-FEED-ADDED | Toast | success | Hiring Alert feed added. | 24 | HAF: "a success toast with the copy for slot C-HP-FEED-ADDED"; HV toast outline | C-HP-FEED-ADDED | Never the URL or label. |
| C-HP-REMOVE-TITLE | Confirm title | open | Remove this Hiring Alert feed? | 30 | — | — | |
| C-HP-REMOVE-BODY | Confirm body | open | Eve stops reading {name} {mask} now. Its posts stay until they age out. Adding it back needs its RSS link from Google Alerts. | 160 | HAF removal scenarios | — | 24 words with a 2-word name. Limit allows a 60-character label. |
| C-HP-REMOVE-DONE | Toast | success | Hiring Alert feed removed. | 26 | HAF: "a success toast with the copy for slot C-HP-FEED-REMOVED"; HV toast outline | C-HP-FEED-REMOVED | |
| C-HP-REMOVE-ERR-NET | Alert in remove dialog | remove 5xx, network, or 4xx without message on the hiring endpoint | Couldn't remove the Hiring Alert feed. Eve still reads it. Try again. | 70 | — | — | r1, new. 12 words, 69 ch. Replaces the reused C-SP-REMOVE-ERR-NET in the Hiring view only. The row stays; a 4xx with a message still uses C-SP-ERR-API. |

Reused here unchanged: C-SP-FEEDS-CHANGE-HELP, C-SP-FEED-URL-LABEL, C-SP-FEED-URL-PLACEHOLDER, C-SP-FEED-LABEL-LABEL, C-SP-OPTIONAL, C-SP-FEED-LABEL-HELP, C-SP-FEED-CHECKING, C-SP-FEED-URL-ERR-FORMAT, C-SP-FEED-URL-ERR-DUP, C-SP-FEED-LABEL-ERR-CHARS, C-SP-FEED-LABEL-ERR-LONG, the six C-SP-FEED-ERR-* reasons, C-SP-FEED-ERR-BUSY, C-SP-ERR-API, C-SP-FEED-MASKED, C-SP-FEED-LASTREAD, C-SP-FEED-FAILING, C-SP-FEED-FAIL-REASON, C-SP-FAIL-*, C-SP-FEED-REMOVE, C-SP-FEED-REMOVE-SR, C-SP-REMOVE-CONFIRM, C-SP-CANCEL. r1: C-SP-FEED-ERR-NET and C-SP-REMOVE-ERR-NET are no longer reused in the Hiring view; the Stack posts view keeps them.

#### Stack posts view addition (SA-3)

| Key (slot ID) | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Replaces Gherkin slot | Notes |
|---|---|---|---|---|---|---|---|
| C-SP-FEED-ERR-OTHER-LIST | Stack posts Alert feeds form, field error under URL | `in_other_list` from `POST /alert-feeds` | This feed is already a Hiring Alert feed. Remove it from the Hiring view to add it here. | 88 | HAF: "A URL registered as a Hiring Alert feed is refused as a Stack posts Alert feed with a message naming that list" | "a message that names the Hiring Alert feeds list" | New. 18 words. Same position and focus as C-SP-FEED-URL-ERR-DUP. The web picks the line by which endpoint answered (architecture). The Stack posts view changes only when this refusal happens, so EPIC-0005 tests stay as they are. |

#### Hiring posts (Phase 3)

| Key (slot ID) | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Replaces Gherkin slot | Notes |
|---|---|---|---|---|---|---|---|
| C-HP-POSTS-TITLE | Section h2 | Phase 3 | Hiring posts | 12, fixed | HP and DSH quote it | — | Glossary term. |
| C-HP-POSTS-DESC | Description | ≥ 1 post | LinkedIn posts and articles from your Hiring Alert feeds, newest first. Eve hasn't vetted them. To check a job from one, use Check this job. | 140 | HP list-order scenarios | — | 25 words. "Vetted" matches the row label; "check" is kept for the action, which really does check. |
| C-HP-NOTCHECKED | Row badge, email meta | every Hiring post | Not vetted | 10 | HP: "The not-checked label does not reuse EPIC-0006's posting status wording"; DSH new-post scenario | C-HP-POST-NOTCHECKED | Not "Not checked yet", not "Not checked", not "Unchecked". Outline badge with `MessageSquareDashed`. |
| C-HP-ROW-CHECK | Row button | every row | Check this job | 14, fixed | CTJ: "A Hiring post row's "Check this job" control opens an empty URL field…" | — | Same words as the section. |
| C-HP-ROW-CHECK-SR | Accessible name | every row | Check this job from {title} | — | HV accessibility | — | Untitled rows use C-SP-UNTITLED-POST or C-SP-UNTITLED-ARTICLE as {title}. |
| C-HP-ROW-HELP | Panel helper | panel open | Paste the employer's application link from this post. Eve doesn't open the post. | 80 | CTJ: "Opening the row field never fetches the LinkedIn post" | — | 13 words. |
| C-HP-ROW-URL-LABEL | sr-only label | panel open | Application link for {title} | — | — | — | |
| C-HP-ROW-CLOSE | Ghost button | panel open | Close | 5 | — | — | |
| C-HP-PAGE-NAV-SR | `nav` label | > 1 page | Hiring posts pages | 18 | — | — | |
| C-HP-POSTS-EMPTY-UNVERIFIED-TITLE | Empty state title | `verification === null` | Hiring posts start after you record permitted use | 50 | HP: "No verification yet"; "Exactly one empty state is shown at a time" | C-HP-POSTS-EMPTY-NOVERIFY | r2, rewritten. 8 words (budget 8), 49 ch. Active, second person (D12, AC 7.5). |
| C-HP-POSTS-EMPTY-UNVERIFIED-BODY | Empty state body | same | Until then, you can't add Hiring Alert feeds. Hiring search links still work. | 80 | same | C-HP-POSTS-EMPTY-NOVERIFY | r2, rewritten. 13 words (budget 15), 77 ch. The r1 "Eve reads no Hiring Alert feeds" was true but empty for a Candidate who can't have feeds yet. Registration is what waits on the record (AC 6.3). |
| C-HP-POSTS-EMPTY-UNVERIFIED-ACTION | Ghost link | same | Go to Hiring Alert feeds | 24 | same | C-HP-POSTS-EMPTY-NOVERIFY | r2, new. 5 words (budget 5). To `#hiring-alert-feeds`; focuses that heading, where C-HP-VERIFY-MISSING-ACTION is. Same pattern as C-HP-POSTS-EMPTY-NOFEEDS-ACTION ("Go to hiring queries"). |
| C-HP-POSTS-EMPTY-NOFEEDS-TITLE | Empty state title | verified, 0 feeds, 0 posts | No Hiring Alert feeds yet | 25 | HP: "Verified but no Hiring Alert feeds points to the query strings" | C-HP-POSTS-EMPTY-NOFEEDS | |
| C-HP-POSTS-EMPTY-NOFEEDS-BODY | Empty state body | same | Create an alert from a hiring query, then add its feed URL under Hiring Alert feeds. | 84 | same | C-HP-POSTS-EMPTY-NOFEEDS | 16 words. |
| C-HP-POSTS-EMPTY-NOFEEDS-ACTION | Empty state link | same | Go to hiring queries | 20 | same | C-HP-POSTS-EMPTY-NOFEEDS | To `#hiring-search-links`. When only Other is targeted, that section shows its own next step (Gherkin README point 3). |
| C-HP-POSTS-EMPTY-WAITING-TITLE | Empty state title | feeds, 0 posts | No Hiring posts yet | 19 | HP: "Feeds registered but no Hiring posts yet" | C-HP-POSTS-EMPTY-WAITING | |
| C-HP-POSTS-EMPTY-WAITING-BODY | Empty state body | same | Eve reads your Hiring Alert feeds at 02:00, 08:00, 14:00 and 20:00 WAT and keeps only LinkedIn posts and articles. | 114 | same | C-HP-POSTS-EMPTY-WAITING | 20 words. Explains why a healthy feed can still add nothing. |

Reused here unchanged: C-SP-KIND-POST, C-SP-KIND-ARTICLE, C-SP-UNTITLED-POST, C-SP-UNTITLED-ARTICLE, C-SP-POSTED, C-SP-FOUND, C-SP-TECH-SR, C-SP-TECH-MORE, C-SP-NO-TECH, C-SP-SOURCE, C-SP-SOURCE-REMOVED, C-SP-PAGE-PREV, C-SP-PAGE-NEXT, C-SP-PAGE-STATUS.

#### Daily summary email: hiring parts of the Stack posts section

HTML and plain text carry the same strings. Titles, labels and reasons pass through `untrusted()`. No query strings, snippets or full feed URLs.

| Key (slot ID) | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Replaces Gherkin slot | Notes |
|---|---|---|---|---|---|---|---|
| C-HP-EMAIL-LINKS-TITLE | Email p, strong | summary | Hiring search links | 19, fixed | DSH: "the "Hiring search links" part follows them" | — | |
| C-HP-EMAIL-LINKS-INTRO | Email p | ≥ 1 family | Past-week search hints for {family} roles. Some results won't fit, and Eve can't check pay, hours or sponsorship from them. | 150 | DSH: "the "Hiring search links" part names the family Frontend" | — | 23 words, 3 over budget with the longest family. {family} is the first target family with phrases (D6). |
| C-HP-EMAIL-OTHER | Email link | ≥ 2 families | Searches for your other role families | 37 | DSH: "a link with the copy for slot C-HP-EMAIL-MORE-FAMILIES" | C-HP-EMAIL-MORE-FAMILIES | To `{base}/stack-posts?view=hiring`. Plain text: "Searches for your other role families: {url}". |
| C-HP-EMAIL-NOFAMILY | Email p | no family with phrases | Hiring searches need job titles, and Other has none. Choose another role family in your job criteria. | 101 | DSH: "the explanation for slot C-HP-EMAIL-LINKS-NOFAMILY" | C-HP-EMAIL-LINKS-NOFAMILY | Same text as C-HP-NOFAMILY-BODY. |
| C-HP-EMAIL-NOFAMILY-LINK | Email link | same | Choose role families | 20 | same | part of C-HP-EMAIL-LINKS-NOFAMILY | To `{base}/settings#job-criteria`. Plain text: "Choose role families: {url}". |
| C-HP-EMAIL-POSTS-TITLE | Email p | verified, ≥ 1 new | New Hiring posts: {n} | 24 | DSH: "the "Hiring posts" part follows…" | — | {n} counts all new posts. "Label: n" form, matching the built C-SP-EMAIL-NEW-TITLE ("New Stack posts: {n}") rather than the design's "New hiring posts ({n})". |
| C-HP-EMAIL-POST-META | Email line | per post | Posted {date} · {techs} · Not vetted | 130 | DSH: "it shows the date and "React"; it shows the not-checked label…" | C-HP-POST-NOTCHECKED (email step) | {techs} joined by ", ". No match: "Posted {date} · Not vetted". No feed date: "Found {date}…". The label is C-HP-NOTCHECKED. |
| C-HP-EMAIL-MORE | Email link | > 10 new | {n} more on the Hiring view | 28 | DSH remaining-count outline | C-HP-EMAIL-MORE | Confirmed. To `{base}/stack-posts?view=hiring#hiring-posts`. Reads correctly for n = 1. |
| C-HP-EMAIL-NONE-NEW | Email p | verified, 0 new | No new Hiring posts. | 20 | DSH: "the "Hiring posts" part shows the copy for slot C-HP-EMAIL-NONE-NEW" | C-HP-EMAIL-NONE-NEW | No time phrase. |
| C-HP-EMAIL-FAIL-TITLE | Email p | ≥ 1 failing | Failing Hiring Alert feeds | 26 | DSH: "Every Hiring Alert feed whose last read failed is listed…"; "…listed in their own parts" | — | Same form as C-SP-EMAIL-FAIL-TITLE ("Failing Alert feeds"). |
| C-HP-EMAIL-FAIL-LINE | Email line | per failing feed | {name} ({mask}): {reason} | 100 | same | — | Confirmed. {reason} from C-SP-FAIL-*. |
| C-HP-EMAIL-SUMMARY-COUNT | Plain-text summary count | verified only | {n} new Hiring posts | 22 | DSH: "The plain-text summary line adds the count of new Hiring posts separately"; singular/plural outline | C-HP-EMAIL-SUMMARY-COUNT | n = 1: "1 new Hiring post". n = 0: "0 new Hiring posts", shown, as C-SP-EMAIL-SUMMARY-COUNT is (closes Gherkin README point 4). Comes after the Stack posts count: "3 skipped, 0 failed, 1 uncertain, 14 new Stack posts, 12 new Hiring posts." Omitted when unverified. |

#### Privacy page (SA-3)

| Key (slot ID) | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Replaces Gherkin slot | Notes |
|---|---|---|---|---|---|---|---|
| C-DATA-1 | Privacy, Retention section, second paragraph of the description, after C-RET-1 | from Phase 3 | Eve deletes Stack posts and Hiring posts 90 days after it first finds them, and keeps no more than your newest 2,000 of each. | 210 (this text is 125) | HP "The privacy page states the posts retention under the 12-month rule" (r6) | — | r3: first sentence removed; it contradicted C-RET-1. Confirms the built `hiringCopy.dataRetentionPosts`. Numbers are `RETENTION_DAYS` and `RETENTION_MAX_POSTS`, shared by both lists (architecture, AC 7.3). Adds to C-RET-1 and restates nothing from it. |
| C-DATA-1 (before Phase 3) | same | until Phase 3 ships | Eve deletes Stack posts 90 days after it first finds them, and keeps no more than your newest 2,000. | 185 (this text is 100) | — | — | r3: first sentence removed, as above. Phase 3 swaps in the row above. |

### Launch copy

**Not in scope**

### Accessibility text

| Element | Accessible text | Notes |
|---|---|---|
| View tabs | Tablist "Stack posts views"; tabs "Stack posts" and "Hiring" | Panels labelled by their tab. |
| Hint note | Text C-HP-HINT, then link C-HP-HINT-LINK | `Info` `aria-hidden`. |
| Role family select | Name "Role family"; change announced by C-HP-LIVE-FAMILY (polite) | |
| Fact list | `dl` terms "Job titles" and "Plus any of" | |
| Search links | C-HP-LINK-LI-SR / C-HP-LINK-G-SR, e.g. "LinkedIn posts for Frontend roles, React, TypeScript (opens in a new tab)" | `ExternalLink` `aria-hidden`. |
| Alerts disclosure | C-HP-ALERTQ-TOGGLE-SR with `aria-expanded`, `aria-controls` | `ChevronDown` `aria-hidden`. |
| Query block | `aria-label` C-HP-ALERTQ-BLOCK-SR | |
| Copy button | C-HP-COPY-SR; label becomes "Copied" for 2 s; C-HP-LIVE-COPIED announced | A refused copy announces only C-SP-COPY-ERR (`role="alert"`). |
| Paste field | Name "Application link" (row: C-HP-ROW-URL-LABEL); described by the help line, any error, the warning and the result line | `aria-invalid` only for real errors, not the LinkedIn warning. |
| LinkedIn warning | `role="alert"`, text C-HP-LI-WARN; button "Save it anyway" | `TriangleAlert` `aria-hidden`. |
| Result line | `role="status"`: "Job Posting saved.", status badge text, "View it" | |
| Verification states | r2: not recorded: title C-HP-VERIFY-MISSING-TITLE, body C-HP-VERIFY-MISSING-BODY, button "Record permitted use" (C-HP-VERIFY-MISSING-ACTION, its visible text is its name). Recorded: text C-HP-VERIFY-DONE, then button with accessible name C-HP-VERIFY-UPDATE-SR ("Update permitted use for Hiring Alert feeds") | `ShieldQuestionMark` / `ShieldCheck` `aria-hidden`. Same for every Candidate: no role variant, no inert or hidden control. The panel waits for the response, so no text swaps after render. |
| Permitted-use dialog | r2: dialog named by C-HP-VERIFY-DIALOG-TITLE; C-HP-VERIFY-DIALOG-HELP read first in the body; fields as EPIC-0005 (C-SP-VERIFY-DATE-LABEL, C-SP-VERIFY-BASIS-LABEL, described by C-SP-VERIFY-BASIS-HELP, -COUNT and any error); close button "Close"; submit "Save permitted use", "Saving…" while pending | Success: toast C-HP-VERIFY-SAVED (polite). Failure: C-HP-VERIFY-ERR-NET or C-SP-ERR-API in a `role="alert"`, focus to it. `CircleAlert` `aria-hidden`. |
| Posts not-recorded link | r2: "Go to Hiring Alert feeds" (C-HP-POSTS-EMPTY-UNVERIFIED-ACTION); moves focus to the Hiring Alert feeds heading | Visible text is the name. |
| Feed add and remove failures | C-HP-FEED-ERR-NET in the form alert; C-HP-REMOVE-ERR-NET in the dialog alert | r1. `CircleAlert` `aria-hidden`. |
| Feed rows, Remove, dialog | As EPIC-0005: row `aria-label` "{name}, feed ending {digits}"; C-SP-FEED-REMOVE-SR; dialog title C-HP-REMOVE-TITLE | Unlabelled: "Hiring Alert feed, feed ending 4 8 2 9 1 3". |
| Not-vetted badge | Text "Not vetted", read after the kind badge | `MessageSquareDashed` `aria-hidden`. |
| Row Check button | C-HP-ROW-CHECK-SR with `aria-expanded`, `aria-controls` | `ClipboardCheck` `aria-hidden`. |
| Pagination | `nav` "Hiring posts pages" | As EPIC-0005. |
| Empty-state icons | `BriefcaseBusiness`, `ShieldQuestionMark`, `Rss`, `Clock` `aria-hidden` | Decorative. |

### Conflicts

- BLOCKER[gherkin] (r2, Phase 3 only): the verification scenarios quote r1 text and test a role split that no longer exists (D12, D14, D16). Replace in Gherkin r4:
  - HAF:254 "Without the verification an invited Candidate reads that the person who runs her Eve…" and HAF:264 "…the Operator reads her own wording and a link to record it" → one scenario for any Candidate with no record of their own: title "You haven't recorded permitted use" (C-HP-VERIFY-MISSING-TITLE), body "Eve reads your Hiring Alert feeds only after you record that reading them is permitted. Hiring search links and Check this job still work." (C-HP-VERIFY-MISSING-BODY), button "Record permitted use" (C-HP-VERIFY-MISSING-ACTION), registration form unavailable.
  - HAF:275 Outline on `canRecordVerification` and HAF:299 `canRecordVerification` permission scenario → remove. If wanted, replace with an Outline over `ada@example.com` and `bola@example.com` asserting the same panel text for both.
  - HAF:289 "…shows its date, shared with Stack posts, and no record action" → "Permitted use recorded 21 Oct 2026" (C-HP-VERIFY-DONE) and the button "Update" with accessible name "Update permitted use for Hiring Alert feeds" (C-HP-VERIFY-UPDATE, -UPDATE-SR), from the Candidate's own record.
  - New scenarios for AC 6.6: Record opens "Permitted use for Hiring Alert feeds" (C-HP-VERIFY-DIALOG-TITLE) with C-HP-VERIFY-DIALOG-HELP; submit "Save permitted use"; success toast "Permitted use saved." (C-HP-VERIFY-SAVED); Update pre-fills; a network failure shows "Couldn't save permitted use. Nothing changed. Try again." (C-HP-VERIFY-ERR-NET) and keeps the input.
  - HAF:324 "The one shared verification record enables both…", HAF:332 "A non-Operator Candidate cannot record…" and HAF:340 "The Hiring view adds no second verification record" contradict D14 and the contract. Rewriting them is a behaviour change for the Gherkin owner, not copy.
  - HP:353 "No verification yet" → title "Hiring posts start after you record permitted use" (C-HP-POSTS-EMPTY-UNVERIFIED-TITLE), body "Until then, you can't add Hiring Alert feeds. Hiring search links still work." (C-HP-POSTS-EMPTY-UNVERIFIED-BODY), link "Go to Hiring Alert feeds" (C-HP-POSTS-EMPTY-UNVERIFIED-ACTION) that focuses the Hiring Alert feeds heading.
  - README point 5 and copy slot table: C-HP-FEEDS-NOVERIFY → C-HP-VERIFY-MISSING-TITLE, -BODY, -ACTION ("The Candidate hasn't recorded their own permitted use"). C-HP-VERIFY-MISSING-BODY-OPERATOR is gone.
  Non-blocking for Phases 1 and 2. Blocking for the Phase 3 build, together with the contract's existing BLOCKER[gherkin].
- Note for Designer, not a blocker (r2): the reused field label C-SP-VERIFY-DATE-LABEL reads "Verification date (Required)" inside "Permitted use for Hiring Alert feeds". It names no one and breaks no D12 rule, so the reuse stands as design-spec r2 H6b step 3 says. If the Designer wants the Hiring dialog to use one term only, the Hiring-only label would be "Date you checked (Required)" (key C-HP-VERIFY-DATE-LABEL). Field errors keep "Enter the verification date." with either label.
- Superseded in r2: the "Resolved in r1" Operator-variant entry below. C-HP-VERIFY-MISSING-BODY-OPERATOR and `canRecordVerification` no longer exist.
- BLOCKER[gherkin]: replace the proposed slot references with deck keys and text. The "Replaces Gherkin slot" column gives each mapping. Renames: C-HP-NO-TECH → C-HP-ANYTECH-NOTE (+ -LINK); C-HP-LINKS-NOFAMILY → C-HP-NOFAMILY-TITLE/-BODY/-ACTION; C-HP-ALERTQ-OPEN → C-SP-ALERTQ-OPEN; C-HP-ALERTQ-HOWTO → C-HP-ALERTQ-HOWTO before Phase 3 and C-HP-ALERTQ-HOWTO-FEEDS from Phase 3; C-HP-COPY-ERR → C-SP-COPY-ERR; C-HP-PASTE-HELP → C-HP-CHECK-HELP and C-HP-CHECK-HELP-SOLO; C-HP-PASTE-LINKEDIN-WARN → C-HP-LI-WARN + C-HP-LI-WARN-SEND; C-HP-FEED-REMOVED → C-HP-REMOVE-DONE; C-HP-FEEDS-NOVERIFY → C-HP-VERIFY-MISSING-TITLE + -BODY; C-HP-POST-NOTCHECKED → C-HP-NOTCHECKED; C-HP-POSTS-EMPTY-NOVERIFY → C-HP-POSTS-EMPTY-UNVERIFIED-*; C-HP-POSTS-EMPTY-NOFEEDS/-WAITING → their -TITLE/-BODY(/-ACTION) keys; C-HP-EMAIL-MORE-FAMILIES → C-HP-EMAIL-OTHER; C-HP-EMAIL-LINKS-NOFAMILY → C-HP-EMAIL-NOFAMILY + -LINK. Unchanged keys: C-HP-VIEW-STACK, C-HP-VIEW-HIRING, C-HP-HINT, C-HP-GROUP-ANY, C-HP-LIVE-COPIED, C-HP-FEED-ADDED, C-HP-FEED-ERR-LIMIT, C-HP-FEED-ERR-OTHER-LIST, C-HP-EMAIL-MORE, C-HP-EMAIL-NONE-NEW, C-HP-EMAIL-SUMMARY-COUNT. HAF "…refused as a Stack posts Alert feed with a message naming that list" should cite C-SP-FEED-ERR-OTHER-LIST. DSH plain-text outline: the zero form is "0 new Hiring posts", shown. CTJ "she chooses to send it anyway" is the "Save it anyway" button. Non-blocking for build.
- BLOCKER[gherkin]: HV "The statement is still shown when the links section shows its empty state" asserts C-HP-HINT in the no-family state. The design spec shows only the empty state there, and the hint talks about searches that don't exist in that state. Proposed: when C-HP-HINT is not on screen (no-family state, or Phase 1 not shipped), Check this job shows C-HP-CHECK-HELP-SOLO, which keeps the pay, hours and sponsorship caveat and points to the action. Change the scenario to "the Hiring view shows C-HP-CHECK-HELP-SOLO in the Check this job section". Add one Phase-2-only scenario for the same string (Gherkin README point 2, architecture SA-2). The PM decides whether that satisfies AC 1.4.
- Resolved in r1 (was BLOCKER[designer]): C-HP-CHECK-HELP-SOLO stays at 31 words. The Designer recorded it as a written text-budget exception and rejected the 25-word fallback because it drops "not the post link", which AC 5.1 requires (`design-spec.r1.md` r1 change 1, B2). The PM confirmed it satisfies AC 1.4 (`prd.r1.md` AC 1.4). Rule: SOLO whenever C-HP-HINT is not rendered, including while the links load or fail to load.
- Resolved in r1 (was BLOCKER[designer]): both variants confirmed (`design-spec.r1.md` r1 changes 3 and 7). C-HP-VERIFY-MISSING-BODY-OPERATOR is chosen by `canRecordVerification` on the Hiring feeds response (`architecture.r1.md` (b), SA-5); the "invitee text for everyone until `isOperator` exists" fallback is removed. C-SP-FEED-ERR-OTHER-LIST is the SA-3 refusal in the Stack posts form.
- Resolved in r1 (was a note for Designer): the Designer adopted C-HP-FEED-ERR-NET and C-HP-REMOVE-ERR-NET for the Hiring view (`design-spec.r1.md` r1 change 5). Both are now deck rows with the proposed text.
- Note for Designer, not a blocker: wireframe placeholders are replaced. "Unchecked lead" → "Not vetted" (CONTEXT avoids "Lead"; EPIC-0006 avoids "Unchecked"). "Check it anyway" → "Save it anyway". "Your hiring feeds" / "Add hiring feed" → "Your feeds" / "Add feed" (glossary). "Job saved. View posting" → "Job Posting saved. View it". "Any of" → "Plus any of". "New hiring posts (12)" → "New Hiring posts: 12". "Hiring Alert feeds that failed" → "Failing Hiring Alert feeds". C-HP-HINT-LINK runs 7 words against 6 so that it names "Check this job".
- Note for QA and Frontend, not a blocker (r3): C-DATA-1 is the posts retention line only. It sits after C-RET-1 in the Retention section and must not say anything about Application records. Gherkin r6 asserts the exact string and that the section does not contain "Outcomes stay until you delete them". The built frontend already matches.

### TL;DR for downstream agents

The deck is `epics/active/EPIC-0007-hiring-posts/copy-deck.r3.md`; slot keys are authoritative. r3 changes only C-DATA-1 (see the last paragraph). r2 changed Phase 3 copy only. Phases 1 and 2 are unchanged from r1, and their builds need no change.

Phase 3, Hiring Alert feeds (D12, D14): every Candidate sees the same strings. Nothing is chosen by role, and no string names the Operator, "the person who runs your Eve" or a shared record. Show these strings by state:

- `verification === null`: show C-HP-VERIFY-MISSING-TITLE "You haven't recorded permitted use", C-HP-VERIFY-MISSING-BODY and the outline button C-HP-VERIFY-MISSING-ACTION "Record permitted use", which opens the dialog empty.
- A record exists: show C-HP-VERIFY-DONE "Permitted use recorded {date}" and the outline `sm` button C-HP-VERIFY-UPDATE "Update", whose accessible name is C-HP-VERIFY-UPDATE-SR. It opens the dialog pre-filled.
- The dialog, record or update: title "Permitted use for Hiring Alert feeds", help C-HP-VERIFY-DIALOG-HELP, submit "Save permitted use" and toast "Permitted use saved.". A 5xx, a network failure or a 4xx without a message shows "Couldn't save permitted use. Nothing changed. Try again.". A 4xx with a message shows C-SP-ERR-API. Field labels, helpers, the counter, field errors, Cancel and "Saving…" reuse the EPIC-0005 C-SP-VERIFY-* strings.
- Hiring posts with no record: show C-HP-POSTS-EMPTY-UNVERIFIED-TITLE, -BODY and the link -ACTION "Go to Hiring Alert feeds", which goes to `#hiring-alert-feeds`.
- C-HP-VERIFY-MISSING-BODY-OPERATOR is removed. So are the link to `/stack-posts#alert-feeds` and "shared with Stack posts".

The 409 `alert_feeds_not_verified` message is unchanged. The page shows it only in the defensive case, through C-SP-ERR-API.

Everything else in the r1 TL;DR still holds. Fixed strings must match byte for byte. Truthfulness lines must not be shortened. SA-2 and SA-3 rules are unchanged. C-DATA-1 changed in r3: it is now only "Eve deletes Stack posts and Hiring posts 90 days after it first finds them, and keeps no more than your newest 2,000 of each.", shown after C-RET-1. The built frontend already matches. C-HP-FEED-ERR-NET and C-HP-REMOVE-ERR-NET still apply in the Hiring view.

Open items:
- BLOCKER[gherkin] (r2): replace the HAF and HP verification scenarios, as listed in Conflicts. This blocks the Phase 3 build only.
- The two r0 BLOCKER[gherkin] entries are unchanged.
- A Designer note on the reused "Verification date" label, non-blocking.

Cost: reporting_only. Estimate unavailable for this role. Actual cost unavailable for this Copywriter session.
