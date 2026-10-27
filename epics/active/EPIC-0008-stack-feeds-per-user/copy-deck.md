# EPIC-0008 Copy deck: Stack posts Alert feeds per Candidate

Inputs: `prd.md` (AC 1.1 to 7.3), `design-spec.md` (37 copy slot rows, 17 needing wording, 6 retired), `overnight-decisions.md` (OD-1 to OD-7, OD-D1 to OD-D8), the Gherkin files in `gherkin/` as of this pass, EPIC-0007 `copy-deck.r3.md` (Hiring permitted-use strings, the voice reference), EPIC-0005 `copy-deck.md`, and the built strings on `d0ac0b4`: `apps/web/src/entities/stack-post/model/copy.ts`, `features/manage-alert-feeds/model/feed-list.ts`, `apps/api/src/http/api-exception.ts` and `STACK_COPY` in `apps/api/src/notification/email-content.ts`.

Scope: the Stack posts view only. No Hiring string changes. Provisional choices made without the owner are recorded as OD-C1 to OD-C6 in `overnight-decisions.md`.

What this pass does:

1. Writes the 17 slots the Designer marked New, Changed or Review. Each Stack posts string mirrors its Hiring twin from EPIC-0007 r3 word for word, except where this view differs: the Stack posts view has no Check this job, and an invitee may already have saved feeds (OD-7).
2. Checks every reused `C-SP-*` string against AC 7.1. None names the Operator, an admin, another person or a shared record. None says someone else confirms, approves, validates or enables anything.
3. Keeps the `409 alert_feeds_not_verified` server message unchanged (OD-C1). It names neither list, so a list-neutral reword was allowed, but it already passes AC 7.1 and the Hiring endpoint returns the same text.
4. Confirms the daily summary email (`STACK_COPY`) needs no change (AC 7.1, 4.1).

### Voice and tone

The voice is EPIC-0005's and EPIC-0007's: short, literal, second person. One rule from EPIC-0007 D12 binds every string here: the Candidate is the only person in the sentence. Eve is the only other actor, and Eve only reads.

| Adjective | Do | Don't |
|---|---|---|
| Plain | "Permitted use recorded 21 Oct 2026" | "Your permitted-use verification has been successfully recorded." |
| Exact | "Eve reads your Alert feeds only after you record that reading them is permitted." | "Alert feeds are available once verified." (verified by whom?) |
| Self-owned | "You haven't recorded permitted use" | "Alert feeds aren't enabled yet" (implies someone switches them on) |

Tone by context:

- **Success.** One short fact with a full stop. "Permitted use saved." No exclamation marks.
- **Error.** Cause, then the fix. Save failures say "Nothing changed." so the Candidate knows the old record, or no record, still stands.
- **Empty.** Why it's empty and the one next step, which is always the Candidate's own action. Never "waiting for", "pending" or "not available yet".
- **Destructive confirmation.** Feed removal only, unchanged from EPIC-0005. The record has no delete.

Mechanics: as EPIC-0005. Sentence case, straight quotes, no em or en dashes, full stop on sentences only, dates through `formatWatDate` ("21 Oct 2026"; September renders as "Sept").

### Glossary

| Term | Use | Avoid | Notes |
|---|---|---|---|
| permitted use | The Candidate's own record that reading Google Alerts feeds is permitted, on the Stack posts view: "Record permitted use", "Permitted use recorded {date}", "Permitted use saved." | verification (in titles, buttons, toasts, status lines), approval, consent, licence | OD-D5. Same term as the Hiring view. The record is per Candidate and per list. |
| record (verb) | What the Candidate does to create or replace the check | verify (as a button or title), confirm, approve, validate, enable, submit | Second person: "you record". Never passive ("is recorded") where the subject would be hidden. |
| record (noun) | The stored date and basis | verification row, shared record, setting | Used in the dialog help line only ("This record is yours"). |
| Update | Replacing your own record | Edit, change verification | Visible label "Update"; accessible name C-SP-VERIFY-UPDATE-SR. |
| Verification date | Field label in the dialog | Date verified by | Kept: the label is shared with the Hiring dialog (OD-D5). Names no one. |
| Basis for permitted use | Field label in the dialog | Reason, justification | Unchanged. Shown only in the dialog, to its author. |
| Alert feed | A Google Alerts RSS feed the Candidate saved | feed (alone, outside the Alert feeds section), source | EPIC-0005 rule. Inside the section, "saved feeds" and "Your feeds" are fine. |
| saved feed | An Alert feed registered before the Candidate had a record (OD-7) | legacy feed, pending feed, inactive feed, disabled feed | "Saved" is literal: it is stored and nothing else. |
| reads / read | Eve fetching an Alert feed | scrapes, syncs, checks, enables | Unchanged. |
| automation resumes | The end of a global pause | after you resume automation | An invitee can't lift the global pause (OD-D6). Subject-less on purpose: naming who resumes it would name the Operator. |
| Operator, admin, owner, the person who runs your Eve, team, shared, installation, on behalf of | Never on a Stack posts surface | All of them | AC 7.1, GH-2 banned list. Also never: anyone else confirms, approves, validates or enables. |
| Hiring view, Hiring Alert feeds | Only in C-SP-FEED-ERR-OTHER-LIST (a feed-URL clash, EPIC-0007 H6a) | In any permitted-use string | The two records are independent (OD-4). No Stack posts permitted-use string names, links to or compares with the Hiring list. |

### Copy deck

Char limits are the Designer's budgets, measured after placeholder fill with the worst case (`{date}` = "30 Sept 2026", `{n}` = 10). Counts are characters including spaces. "Reuse" rows keep the built text exactly; the Notes column records the AC 7.1 review. Gherkin references are `file:line` in `gherkin/` as of this pass; see Conflicts for the replacement notes.

#### Alert feeds section (`#alert-feeds`)

| Key (slot ID) | Screen/Component | State | Copy | Char limit | Gherkin ID | Notes |
|---|---|---|---|---|---|---|
| C-SP-FEEDS-SEC-TITLE | Section h2 | always | Alert feeds | 15 | many ("Alert feeds" section) | Reuse. 11 ch. |
| C-SP-FEEDS-DESC | Section description | always | Eve reads your Google Alerts feeds at 02:00, 08:00, 14:00 and 20:00 WAT. It never opens LinkedIn. | 120 | — | Reuse. 98 ch. AC 7.1 clean. True for every Candidate: the schedule is the same, and a not-recorded panel follows it directly. |
| C-SP-PAUSED | Section note (`CirclePause`) | global pause on | Scheduled reads are paused. Your changes here still save. Reads restart at the next scheduled time after automation resumes. | 125 | — | **Changed.** 19 words, 124 ch. Ends "after automation resumes", as C-HP-PAUSED (OD-D6). Middle sentence differs from C-HP-PAUSED's "You can still add feeds.": on this view the note also shows to a Candidate with no record, who can't add feeds but can record and remove. "Your changes here still save" is true in every state (OD-C2). |
| C-SP-VERIFY-MISSING-TITLE | Not-recorded panel h3 | `verification === null` | You haven't recorded permitted use | 40 | own-record:131, copy-and-unchanged:77–83, registration-gate:66–72, migration:87, migration:132–137 (all to be replaced) | **New.** 5 words, 34 ch. Identical to C-HP-VERIFY-MISSING-TITLE. Says what is missing and that the Candidate does it (AC 7.2). Replaces the "Not verified" badge. |
| C-SP-VERIFY-MISSING-BODY | Panel body | not recorded, 0 feeds | Eve reads your Alert feeds only after you record that reading them is permitted. Then you can add feeds. Search links still work. | 150 | registration-gate:72, copy-and-unchanged:82 (replace C-SP-VERIFY-WHY) | **New** (replaces C-SP-VERIFY-WHY). 23 words, 129 ch. Three facts: why, what it unlocks (explains the missing form, AC 2.1), what works without it. Drops "the same rule as every Job Source" (implied a shared rule-holder, OD-D8). |
| C-SP-VERIFY-MISSING-BODY-HASFEEDS | Panel body | not recorded, 1 to 10 feeds | n = 1: Your 1 saved feed is kept, but Eve doesn't read it until you record that reading it is permitted. Search links still work. / n ≥ 2: Your {n} saved feeds are kept, but Eve doesn't read them until you record that reading them is permitted. Search links still work. | 150 | migration:132–137 (to be replaced) | **New.** Two forms keyed on `n === 1` (feed/it, feeds/them). n = 10: 23 words, 129 ch; n = 1: 23 words, 122 ch. "Kept" answers the data-loss worry (OD-D3). No "Then you can add feeds": the list below shows the feeds, and the form appears after recording. Never says why there was no record before; nothing changed for this Candidate (AC 5.4). |
| C-SP-VERIFY-MISSING-ACTION | Filled button | `verification === null` | Record permitted use | 24 | replaces "Record verification" (C-SP-VERIFY-ACTION) everywhere | **New** (replaces C-SP-VERIFY-ACTION). 3 words, 20 ch. Same words as C-HP-VERIFY-MISSING-ACTION. Filled on this view (OD-D1). Visible text is its accessible name. |
| C-SP-VERIFY-RECORDED | Recorded line (`ShieldCheck`) | `verification !== null` | Permitted use recorded {date} | 40 | replaces "Verified" + "Verified {date}: {basis}" (C-SP-VERIFY-DONE, -RECORD) everywhere | **New** (replaces C-SP-VERIFY-DONE, -RECORD). 4 words + date; worst case "Permitted use recorded 30 Sept 2026", 35 ch. `{date}` = `formatWatDate(verification.verifiedOn)`. Never the basis (OD-D2, AC 1.6). Identical to C-HP-VERIFY-DONE. |
| C-SP-VERIFY-UPDATE | Outline `sm` button | recorded | Update | 10 | replaces "Update verification" everywhere | **Changed** (was "Update verification"). 1 word, 6 ch. The line before names the record. |
| C-SP-VERIFY-UPDATE-SR | Accessible name of C-SP-VERIFY-UPDATE | recorded | Update permitted use for your Alert feeds | 50 | — | **New.** 7 words, 41 ch. Starts with the visible label (WCAG 2.5.3). "Your" matches the dialog title and keeps it distinct from C-HP-VERIFY-UPDATE-SR ("…for Hiring Alert feeds") without naming that list. |
| C-SP-FEEDS-TITLE | "Your feeds" heading | recorded, or not recorded with feeds | Your feeds | — | — | Reuse. Also shown in the read-only variant (OD-D3). |
| C-SP-FEEDS-COUNT | Count | same | {n} of 10 | — | — | Reuse. |
| C-SP-FEEDS-CHANGE-HELP | Help line | recorded, ≥ 1 feed | Saved URLs stay hidden. To change one, remove the feed and add the new URL. | — | — | Reuse. Hidden in the read-only variant (no form to add with). |
| C-SP-FEEDS-NONE | List empty | recorded, 0 feeds | None added yet. Create an alert from a query in Search links. | — | — | Reuse. Only reachable when recorded, so "added" is accurate. |
| C-SP-FEED-*, C-SP-REMOVE-* | Form, rows, remove dialog | as EPIC-0005 / EPIC-0007 H6a | as built in `copy.ts` | as EPIC-0005 deck | EPIC-0005, EPIC-0007 | Reuse. AC 7.1 clean. C-SP-FEED-ERR-OTHER-LIST names the Hiring view because it is a URL clash, not a record dependency (design S1 step 7). See Conflicts for a non-blocking accuracy note on C-SP-REMOVE-BODY and C-SP-REMOVE-ERR-NET in the read-only variant. |

#### Permitted-use dialog (`VerifyAlertSourceDialog`, `list="stack"`)

| Key (slot ID) | Screen/Component | State | Copy | Char limit | Gherkin ID | Notes |
|---|---|---|---|---|---|---|
| C-SP-VERIFY-DIALOG-TITLE | `OverlayHeader` title | open (record and update) | Permitted use for your Alert feeds | 40 | replaces "Verify Google Alerts feeds" (own-record:56, :83) | **Changed.** 6 words, 34 ch. Same for record and update. Accessible name of the dialog. |
| C-SP-VERIFY-DIALOG-HELP | Body, first line; `aria-describedby` | open | This record is yours and covers only your Stack posts Alert feeds. Eve reads them only after it's saved. Only you see the basis. | 150 | — (new scenario, see Conflicts) | **New** (`verifyDialogHelp` was `null`). 24 words, 128 ch. Mirrors C-HP-VERIFY-DIALOG-HELP. "Stack posts Alert feeds" names this list only; "only" bounds the scope without naming the other (AC 6.2). "Only you see the basis" is true: the API returns the basis only to its author and never logs it (own-record:374–393). |
| C-SP-VERIFY-DATE-LABEL | Label | dialog | Verification date | 20 | own-record:209 | Reuse (shared with Hiring). Names no one. |
| C-SP-REQUIRED | Marker | dialog | (Required) | 10 | — | Reuse. |
| C-SP-VERIFY-BASIS-LABEL | Label | dialog | Basis for permitted use | 25 | own-record:211 | Reuse (shared with Hiring). |
| C-SP-VERIFY-BASIS-HELP | Helper | dialog | What you checked and where, for example the Google Alerts terms you reviewed. | 90 | — | Reuse. 77 ch. "You" is the Candidate. |
| C-SP-VERIFY-BASIS-COUNT | Counter | dialog | {n} of 500 | 10 | own-record:58 | Reuse. |
| C-SP-VERIFY-DATE-ERR | Field error | missing or unreal | Enter the verification date. | 40 | own-record:209, :229 | Reuse. Now reaches invitees too (AC 1.4). |
| C-SP-VERIFY-DATE-FUTURE | Field error | after today WAT | Enter today or an earlier date. | 40 | own-record:210, :222 | Reuse. |
| C-SP-VERIFY-BASIS-ERR | Field error | blank | Enter the basis for permitted use. | 45 | own-record:211–212, :222 | Reuse. |
| C-SP-VERIFY-BASIS-ERR-CHARS | Field error | `invalid_characters` | The basis has hidden characters Eve can't save. Type it again or paste it as plain text. | 100 | own-record:214 | Reuse. 88 ch. |
| C-SP-VERIFY-BASIS-LONG | Field error | > 500 | Use 500 characters or fewer. | 35 | own-record:213 | Reuse. |
| C-SP-CANCEL | Button | dialog | Cancel | 10 | own-record:113 | Reuse. |
| C-SP-VERIFY-SUBMIT | Filled submit | idle | Save permitted use | 24 | replaces "Save verification" everywhere | **Changed.** 3 words, 18 ch. Same for record and update. Identical to C-HP-VERIFY-SUBMIT. |
| C-SP-SAVING | Submit pending | saving | Saving… | 10 | — | Reuse. |
| C-SP-VERIFY-SAVED | Toast | save succeeded (record or update) | Permitted use saved. | 30 | replaces "Verification saved." everywhere | **Changed.** 3 words, 20 ch. One text for both. Never shows the basis (own-record:393). |
| C-SP-VERIFY-ERR-NET | Dialog alert | 5xx, network, 4xx without message | Couldn't save permitted use. Nothing changed. Try again. | 70 | replaces own-record:294, :295, :297 | **Changed.** 8 words, 56 ch. Identical to C-HP-VERIFY-ERR-NET. Input kept. |
| C-SP-ERR-API | Dialog / form alert | 4xx with message | {message} (server text, verbatim) | — | own-record:296 | Reuse. |
| C-SP-ERR-NOT-VERIFIED | Server message for `409 alert_feeds_not_verified` | stale registration | Record the permitted-use verification for Google Alerts feeds before registering a feed. | 100 | registration-gate:62 (unchanged) | **Reviewed, unchanged** (OD-C1). 12 words, 88 ch. Server-owned (`api-exception.ts:94`). Names no one and neither list, so it passes AC 7.1. Kept rather than reworded: the Hiring endpoint returns the same text, EPIC-0007 tests and Gherkin assert it verbatim, and the PRD keeps Hiring unchanged. It shows only in the stale-cache case, through C-SP-ERR-API. A list-neutral reword, if the owner wants the newer vocabulary later: "Record permitted use for your Alert feeds before adding a feed." (11 words, 63 ch); it would need a Hiring Gherkin and test update. |

#### Posts section (`#posts`)

| Key (slot ID) | Screen/Component | State | Copy | Char limit | Gherkin ID | Notes |
|---|---|---|---|---|---|---|
| C-SP-POSTS-UNVERIFIED-NOTE | `SectionNote` above the first row (`ShieldQuestionMark`) | `verification === null` and ≥ 1 post | No new posts until you record permitted use. These posts stay until they age out. | 90 | — (new scenario, see Conflicts) | **New.** 15 words, 81 ch. Explains a list that won't grow (OD-D4). "These posts" are the rows below. Followed by the link C-SP-POSTS-EMPTY-UNVERIFIED-ACTION. |
| C-SP-POSTS-EMPTY-UNVERIFIED-TITLE | Empty state h3 | `verification === null`, 0 posts | Posts start after you record permitted use | 50 | copy-and-unchanged:90 (slot) | **Changed** (was "Posts start after verification"). 7 words, 42 ch. Active, second person (AC 7.2). Mirrors C-HP-POSTS-EMPTY-UNVERIFIED-TITLE without "Hiring". |
| C-SP-POSTS-EMPTY-UNVERIFIED-BODY | Empty state body | same | Eve reads no Alert feed until then. Search links still work. | 90 | copy-and-unchanged:90 (slot) | **Changed** (was "Record permitted use under Alert feeds, then add a feed."). 11 words, 60 ch. True with or without saved feeds (design S3 step 3). Differs from C-HP-POSTS-EMPTY-UNVERIFIED-BODY ("you can't add Hiring Alert feeds") because a Stack posts Candidate may already have feeds. |
| C-SP-POSTS-EMPTY-UNVERIFIED-ACTION | Ghost link | same, and after the note | Go to Alert feeds | 20 | copy-and-unchanged:91 | Reuse. 17 ch. To `#alert-feeds`; focuses the heading. |
| C-SP-POSTS-EMPTY-NOFEEDS-TITLE, -BODY | Empty state | recorded, 0 feeds | No Alert feeds yet / Create an alert from a query in Search links, then add its feed URL under Alert feeds. | as EPIC-0005 | — | Reuse. Only reachable when recorded. |
| C-SP-POSTS-EMPTY-WAITING-TITLE, -BODY | Empty state | feeds, 0 posts | No posts yet / Eve reads your feeds at 02:00, 08:00, 14:00 and 20:00 WAT and keeps only LinkedIn posts and articles. | as EPIC-0005 | — | Reuse. Display order (design S3 step 3) puts not-recorded first, so "Eve reads your feeds" never shows to a Candidate whose feeds aren't read. |

#### Daily summary email

| Key (slot ID) | Screen/Component | State | Copy | Char limit | Gherkin ID | Notes |
|---|---|---|---|---|---|---|
| C-SP-EMAIL-* | Stack posts section of the daily summary (HTML and text) | as EPIC-0005 B4 | as built in `STACK_COPY` (`email-content.ts:273–288`) | as EPIC-0005 deck | daily-summary-stack-gate (all), copy-and-unchanged:50–54 | Reuse. Reviewed for AC 7.1: heading, links intro, link labels, empty line, "New Stack posts: {n}", "{n} more on your Stack posts page", "No new Stack posts.", "Failing Alert feeds", fallback name, untitled labels and the summary count. None names the Operator, a shared record or anyone who approves. No "record your check" line is added (design S4 step 2). The code comment "shown only with the shared record" (line 386) is not copy; the Backend updates it. |

#### Retired (remove from `copy.ts` and its tests)

| Key | Built text | Replaced by |
|---|---|---|
| C-SP-VERIFY-SOURCE | Google Alerts feeds | — (no source name row) |
| C-SP-VERIFY-NONE | Not verified | C-SP-VERIFY-MISSING-TITLE |
| C-SP-VERIFY-DONE | Verified | C-SP-VERIFY-RECORDED |
| C-SP-VERIFY-WHY | Eve reads no Alert feed until you record that reading them is permitted, the same rule as every Job Source. Search links work without it. | C-SP-VERIFY-MISSING-BODY, -BODY-HASFEEDS |
| C-SP-VERIFY-RECORD | Verified {date}: {basis} | C-SP-VERIFY-RECORDED (date only) |
| C-SP-VERIFY-ACTION | Record verification | C-SP-VERIFY-MISSING-ACTION |

**Count.** 37 design rows covered: 17 written (8 new, 8 changed, 1 reviewed and kept), 20 reuse rows reviewed and kept. 6 slots retired. No slot added; no string the UI needs lacks a slot.

#### Builder map (`stackPostsCopy` and `FEED_LIST_COPY.stack`)

| Key | Property | Value |
|---|---|---|
| C-SP-PAUSED | `paused` | as deck |
| C-SP-VERIFY-MISSING-TITLE | new `verifyMissingTitle` | as deck |
| C-SP-VERIFY-MISSING-BODY | new `verifyMissingBody` (replaces `verifyWhy`) | as deck |
| C-SP-VERIFY-MISSING-BODY-HASFEEDS | new `verifyMissingBodyHasFeeds: (n: number) => string` | `n === 1` form, else `{n}` form |
| C-SP-VERIFY-MISSING-ACTION | `verifyAction` → rename `verifyMissingAction` | as deck |
| C-SP-VERIFY-RECORDED | new `verifyRecorded: (verifiedOn: string) => string` (replaces `verifyRecord`, `verifiedBadge`) | `Permitted use recorded ${formatWatDate(verifiedOn)}` |
| C-SP-VERIFY-UPDATE, -UPDATE-SR | `verifyUpdate`, new `verifyUpdateSr` | as deck |
| C-SP-VERIFY-DIALOG-TITLE, -HELP, -SUBMIT, -SAVED, -ERR-NET | `verifyDialogTitle`, new `verifyDialogHelp` (and `FEED_LIST_COPY.stack.verifyDialogHelp`), `verifySubmit`, `verifySaved`, `verifyErrNet` | as deck |
| C-SP-POSTS-UNVERIFIED-NOTE | new `postsUnverifiedNote` | as deck |
| C-SP-POSTS-EMPTY-UNVERIFIED-TITLE, -BODY | `postsEmptyUnverifiedTitle`, `postsEmptyUnverifiedBody` | as deck |
| retired | `verifySource`, `notVerified`, `verifiedBadge`, `verifyWhy`, `verifyRecord` | delete |

### Launch copy

**Not in scope.**

### Accessibility text

| Element | Accessible text | Notes |
|---|---|---|
| Not-recorded panel | Heading (h3) "You haven't recorded permitted use" (C-SP-VERIFY-MISSING-TITLE); body C-SP-VERIFY-MISSING-BODY or -BODY-HASFEEDS; button "Record permitted use" (visible text is the name) | `ShieldQuestionMark` `aria-hidden`. Same text for every Candidate; no role variant, no disabled control. Rendered only after the response, so no text swaps. |
| Recorded line | Text "Permitted use recorded 21 Oct 2026" (C-SP-VERIFY-RECORDED) | `ShieldCheck` `aria-hidden`; the text carries the meaning. |
| Update button | Accessible name "Update permitted use for your Alert feeds" (C-SP-VERIFY-UPDATE-SR); visible "Update" | Label-in-name (WCAG 2.5.3). |
| Read-only feed list | Heading "Your feeds" with count "{n} of 10"; rows and Remove names as built (C-SP-FEED-REMOVE-SR "Remove {name}, feed ending 4 8 2 9 1 3") | No form, so tab order is Record → each Remove. After the last removal, focus goes to "Record permitted use". |
| Dialog | Name "Permitted use for your Alert feeds" (C-SP-VERIFY-DIALOG-TITLE); description C-SP-VERIFY-DIALOG-HELP (`aria-describedby`); close "Close"; fields as EPIC-0005; submit "Save permitted use", "Saving…" while pending | Success: toast "Permitted use saved." (polite). Failure: C-SP-VERIFY-ERR-NET or C-SP-ERR-API in `role="alert"`, focus to it. `CircleAlert` `aria-hidden`. |
| Pause note | C-SP-PAUSED as text | `CirclePause` `aria-hidden`. |
| Posts note | C-SP-POSTS-UNVERIFIED-NOTE, then link "Go to Alert feeds" | `ShieldQuestionMark` `aria-hidden`. The link moves focus to the "Alert feeds" heading. |
| Posts not-recorded empty state | Heading "Posts start after you record permitted use"; body C-SP-POSTS-EMPTY-UNVERIFIED-BODY; link "Go to Alert feeds" | As above. |
| AC 7.3 web test | Assert the GH-2 banned list against visible text and accessible names of: the Alert feeds section in all three states, the dialog, the toast, the Posts note and empty state | Include C-SP-VERIFY-UPDATE-SR and the dialog description; they are not visible text. |

### Conflicts

- BLOCKER[gherkin]: replace the EPIC-0005 verification strings and retired slot keys in the EPIC-0008 feature files with this deck's keys and text. GH-1 already says the deck wins, so this does not block the build or the contract; it blocks the Gherkin from matching the shipped UI. Mappings:
  - "Record verification" (C-SP-VERIFY-ACTION) → "Record permitted use" (C-SP-VERIFY-MISSING-ACTION): own-record:38, 51, 55, 168, 201, 220; registration-gate:52, 71; migration:87, 137; copy-and-unchanged:83, 97.
  - "Save verification" → "Save permitted use" (C-SP-VERIFY-SUBMIT): own-record:39, 59, 169, 202, 221, 450, 453.
  - "Verification saved." → "Permitted use saved." (C-SP-VERIFY-SAVED): own-record:41, 91, 170, 353, 393, 455, 463.
  - Badge "Verified" (C-SP-VERIFY-DONE) and "Verified {date}: {basis}" (C-SP-VERIFY-RECORD) → "Permitted use recorded {date}" (C-SP-VERIFY-RECORDED), and add "the basis is not shown in the section" (AC 1.6): own-record:42, 74, 93, 435–436; migration:48, 198.
  - "Update verification" → button "Update" with accessible name "Update permitted use for your Alert feeds" (C-SP-VERIFY-UPDATE, -UPDATE-SR): own-record:75, 79, 82, 87, 112, 286, 341; migration:49.
  - "Verify Google Alerts feeds" → "Permitted use for your Alert feeds" (C-SP-VERIFY-DIALOG-TITLE): own-record:56, 83.
  - "Couldn't save the verification. Nothing changed. Try again." → "Couldn't save permitted use. Nothing changed. Try again." (C-SP-VERIFY-ERR-NET): own-record:294, 295, 297.
  - Badge "Not verified" (C-SP-VERIFY-NONE) and C-SP-VERIFY-WHY → title "You haven't recorded permitted use" (C-SP-VERIFY-MISSING-TITLE), body C-SP-VERIFY-MISSING-BODY: own-record:131, 417, 437–438; registration-gate:71–72; migration:87, 137; copy-and-unchanged:81–82, 97 ("the same 'Alert feeds' text" stays).
  - migration:132–137 (invitee with legacy feeds): the panel shows C-SP-VERIFY-MISSING-TITLE and C-SP-VERIFY-MISSING-BODY-HASFEEDS ("Your 1 saved feed is kept, but Eve doesn't read it until you record that reading it is permitted. Search links still work."), the button "Record permitted use", "Bola React" with "222333" and Remove, and no registration form and no C-SP-FEEDS-CHANGE-HELP.
  - New scenarios needed, no current Gherkin: the dialog help line C-SP-VERIFY-DIALOG-HELP is the dialog's description (AC 1.6); the Posts note C-SP-POSTS-UNVERIFIED-NOTE shows above the list on every page when there is no record and at least 1 post, and not otherwise (OD-D4); C-SP-VERIFY-MISSING-BODY-HASFEEDS for n = 1 and n = 3 (plural); removing the last saved feed switches the body to C-SP-VERIFY-MISSING-BODY and focuses the Record button; C-SP-PAUSED text during a global pause in the not-recorded state.
  - Unchanged, keep verbatim: the 409 message at registration-gate:62; every field error at own-record:209–222, 229; C-HP-* references at own-record:402, 410, 435–438.
- Note for Designer, not a blocker: in the read-only variant (not recorded, saved feeds), two reused remove strings say Eve reads the feed, which is false because these feeds were never read. C-SP-REMOVE-BODY starts "Eve stops reading {name} {mask} now." and C-SP-REMOVE-ERR-NET says "Eve still reads it." They break no AC 7.1 rule and the feeds are removed either way, so the reuse stands (OD-C4). If the Designer wants them exact, add two keys shown only while `verification === null`: C-SP-REMOVE-BODY-UNREAD "This deletes {name} {mask}. Its posts stay until they age out. Adding it back needs its RSS link from Google Alerts, because Eve can't show the URL again." and C-SP-REMOVE-ERR-NET-UNREAD "Couldn't remove the Alert feed. It's still saved. Try again." (10 words, 60 ch).

### TL;DR for downstream agents

The deck is `epics/active/EPIC-0008-stack-feeds-per-user/copy-deck.md`, and its keys are authoritative; the Builder map lists the `stackPostsCopy` property for each. The Stack posts permitted-use strings now match the Hiring ones from EPIC-0007 r3: "You haven't recorded permitted use", "Record permitted use" (filled here), "Permitted use recorded {date}" with "Update", dialog "Permitted use for your Alert feeds" with a new help line, "Save permitted use", "Permitted use saved.", "Couldn't save permitted use. Nothing changed. Try again." New for this view: a plural-aware body for Candidates with saved feeds, a Posts note when old posts exist, and a pause note that no longer says "you resume". Six EPIC-0005 slots are retired. The 409 message and every field label and error are unchanged, and the daily summary email needs no copy change. No string names the Operator, anyone else or the Hiring list (except the existing feed-URL clash error). The Gherkin still quotes the EPIC-0005 strings; GH-1 says the deck wins, and BLOCKER[gherkin] lists every line to replace. That is non-blocking for the build. Every choice is provisional (OD-C1 to OD-C6).
