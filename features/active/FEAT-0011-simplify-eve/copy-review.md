# Copy review: EPIC-0011 owner sign-off

Reviewed 2026-11-08 by the Copywriter. Scope: the five string groups the owner asked about. No product code and no copy deck changes were made.

Decision key: **KEEP** ships as written. **CHANGE** applies the proposed text. **ASK OWNER** needs a decision before build.

Sources read: `copy-deck.md` (voice rules, glossary, EXACT markers), `prd.md` (AC-3.6, AC-3.7, AC-4.6, AC-6.1, AC-6.3, AC-6.5), the r1 Gherkin files for advanced-switch, applications-board, status-words and navigation, and the code files named below.

## 1. "Needs you"

| Ref | Location | Current text | Decision | Proposed text | Reason |
|---|---|---|---|---|---|
| 1a | Sidebar strip, `nav.needsYou.entry` | Needs you {n} | KEEP | | EXACT in the deck and navigation.feature. Plain, and it tells the user they have to act. |
| 1b | Home section heading, `home.needsYou.heading` | Needs you | KEEP | | AC-3.7 names this item. Same words as the nav strip, so Home and nav match. |
| 1c | Applications column, `status.app.needsYou` | Needs you | KEEP | | EXACT in the deck and in the Needs you column of applications-board.r1.feature. |

## 2. "Applied"

| Ref | Location | Current text | Decision | Proposed text | Reason |
|---|---|---|---|---|---|
| 2a | Applications column, `status.app.applied` | Applied | KEEP | | EXACT. AC-6.1 and the PRD glossary name this column. |
| 2b | Confirm title, `applications.confirm.applied.title` | Mark as applied? | KEEP | | Plain, and it matches the "I applied" action it confirms. |
| 2c | Confirm body, `applications.confirm.applied.body` | This records that you applied. It can't be undone. | KEEP | | True: a card can't go back to Draft (AC-6.5). applications-board.r1.feature requires the dialog to say the move can't be undone. |
| 2d | Confirm button, `applications.confirm.applied.confirm` | I applied | KEEP | | EXACT in AC-6.3. Same words as the menu item. |

## 3. Automatic applying note

| Ref | Location | Current text | Decision | Proposed text | Reason |
|---|---|---|---|---|---|
| 3a | `NOT_AVAILABLE_NOTE`, `apps/web/src/shared/ui/load-error-alert.tsx` line 7 | Automatic applying isn't available on your account yet. | KEEP | | advanced-switch.r1.feature quotes it verbatim, and test-plan.r2 records it as the F-02 decision. Plain and honest. "Yet" promises no date. |
| 3b | `hiddenNote`, `apps/web/src/features/toggle-advanced/model/copy.ts`, shown by `turn-on-advanced-note.tsx` line 15 | This is part of Advanced: automatic applying. | KEEP | | EXACT in the deck (hidden.note) and quoted by AC-3.6. The component only renders the string; the text lives in `model/copy.ts`. |

## 4. Email failure titles

Role and alert behavior were accepted by the owner. Only the words are reviewed here.

| Ref | Location | Current text | Decision | Proposed text | Reason |
|---|---|---|---|---|---|
| 4a | `apps/web/src/entities/notification/model/copy.ts` line 22, `failure.title` | An email didn't send | KEEP | | Plain, and it states the fact. The body gives the next step. It describes one notification, so "an email" is right. |
| 4b | `copy.ts` line 34, `accessRequests.titleFailed` | An access request email didn't send | CHANGE | Access request emails didn't send | The alert covers any number of failed requests, and its body uses plurals. "An ... email" reads wrong for two or more. The plural matches `titleWaiting` on line 31. |

## 5. Daily summary email

Locations are in `apps/api/src/notification/email-content.ts` unless marked otherwise.

| Ref | Location | Current text | Decision | Proposed text | Reason |
|---|---|---|---|---|---|
| 5a | Section heading, line 496 | Needs you | KEEP | | Existing heading with the same words as Home and the nav. Heading order is unchanged. |
| 5b | Needs-you links, lines 480-481, and the section heading on line 498 | Blocked Applications: {n}; Uncertain Submissions: {n} | ASK OWNER | If changed: "Blocked: {n}" and "Unsure sends: {n}", with the heading "Unsure sends" | The deck names these Blocked and Unsure sends. AC-4.6 limits the email change to skipped and excluded postings. The boundary scenario "Email application wording is unchanged" in status-words.r1.feature covers other email wording. Keep for this epic, or approve a follow-up. |
| 5c | Section heading, line 501 | Not a match | KEEP | | The posting word, EXACT in the deck. status-words.r1.feature requires it in this email. |
| 5d | Empty line, line 503 | No jobs were ruled out. | KEEP | | Matches the Not a match empty copy ("Jobs Eve rules out appear here"). test-plan.r3 already accepted it as the AC-4.6 wording. Changing it would also re-capture the golden snapshot. |
| 5e | Reason, `apps/api/src/notification/notification-sender.ts` line 33 (`weak_core_match`) | weak core Match | CHANGE | your profile backs too few of the core responsibilities | "Weak core Match" is internal wording. The new line says what the profile lacks. |
| 5f | Reason, `notification-sender.ts` line 32 (`uncovered_mandatory_prerequisite`) | uncovered mandatory prerequisite | CHANGE | your profile doesn't show a required prerequisite | "Uncovered" is internal wording. The new line names the gap in plain words. |
| 5g | Reason, `notification-sender.ts` line 34 (`no_core_responsibilities`) | no core responsibilities found | KEEP | | Plain, and it says what Eve found. |
| 5h | Reason, `notification-sender.ts` line 29 (`unsupported_application_system`) | unsupported Application System | CHANGE | Eve can't apply through this employer's application system | "Application System" is an internal term. The new line says what Eve cannot do. |
| 5i | Suffix when `manualPossible` is true, line 502 | . You can prepare it as a Manual Application. | CHANGE | . You can prepare it anyway, then apply on the employer's site. | The PRD removed "Manual Application" as a badge, and the glossary says to avoid it. The new sentence uses the Prepare anyway action and the EXACT detail line "You'll apply on the employer's site." |
| 5j | Reason, `notification-sender.ts` line 31 (`violated_rule`) | violated {rule} rule, or violated a rule | CHANGE | doesn't fit your {rule} rule, or doesn't fit one of your rules | "Violated" is the rule engine's word. The new line says the posting doesn't fit the user's own rule. |
| 5k | Reason, `notification-sender.ts` line 46 (`droppedReason`) | posting closed | KEEP | | Plain and accurate. |
| 5l | Reason, `notification-sender.ts` line 40 (override drop) | posting no longer matches your override | ASK OWNER | If changed: the posting changed after you chose to prepare it anyway | The glossary says "Override" never shows with Advanced off. This email is not the web page, so the rule may not reach it. Owner to confirm whether the email follows the same rule. |
| 5m | Reason, `notification-sender.ts` line 36 (`technology_mismatch`) | doesn't mention your frameworks or technologies | KEEP | | Verbatim from the dashboard line C-JC-SKIP-TECH, per the code comment. |

### Scope note on reason copy

The reason phrases in 5e to 5j also appear in the web override view: `apps/web/src/entities/application/model/copy.ts` lines 165 and 169 still say "weak core Match" and "violated" rule wording. I did not review the web strings. If only the email changes, the email and the web will say different things. Owner: either extend the change to web in the same pass, or accept the split.

### Deck follow-ups (not edited here)

- Add a key for the 3a note, for example `automation.notAvailable`, with the 3a text. The deck has no key for it today.
- `nav.needsYou.aria` says "Opens the first one", but navigation.r1.feature says the entry reaches several pages. Proposed: "Needs you, {n} items waiting. Opens the list." It is within the 60-character limit.
- Related, not changed: the plain-mode failure body in `copy.ts` line 25 says "couldn't be delivered" while the title says "didn't send". Consider "couldn't be sent" in the next copy pass.

## Code changes needed

Apply only the CHANGE rows. Old strings are exact.

1. `apps/web/src/entities/notification/model/copy.ts` line 34
   - Old: `titleFailed: "An access request email didn't send",`
   - New: `titleFailed: "Access request emails didn't send",`
   - Update the asserted title in `apps/web/src/entities/notification/ui/access-request-alert.test.tsx`.

2. `apps/api/src/notification/notification-sender.ts` line 29
   - Old: `() => "unsupported Application System"`
   - New: `() => "Eve can't apply through this employer's application system"`

3. `apps/api/src/notification/notification-sender.ts` line 31
   - Old: `` `violated ${detail === null ? "a" : ruleInlineLabel(detail)} rule` ``
   - New: `` detail === null ? "doesn't fit one of your rules" : `doesn't fit your ${ruleInlineLabel(detail)} rule` ``

4. `apps/api/src/notification/notification-sender.ts` line 32
   - Old: `() => "uncovered mandatory prerequisite"`
   - New: `() => "your profile doesn't show a required prerequisite"`

5. `apps/api/src/notification/notification-sender.ts` line 33
   - Old: `() => "weak core Match"`
   - New: `() => "your profile backs too few of the core responsibilities"`

6. `apps/api/src/notification/email-content.ts` line 502
   - Old: `. You can prepare it as a Manual Application.`
   - New: `. You can prepare it anyway, then apply on the employer's site.`

Tests and fixtures to update with these:
- `apps/api/src/notification/email-content.spec.ts` line 179: expected text still has the Manual Application sentence and the old reason. Line 178 passes the reason through as input, so it needs no change.
- `apps/api/src/notification/rule-labels.spec.ts` lines 31-34: expected outputs of `SKIP_LABEL.violated_rule`.
- Search `apps/api/test` for "violated", "uncovered mandatory", "unsupported Application System" and "Manual Application." Update any daily-summary assertions that match.
- If `apps/api/src/stack-posts/__golden__/stack-posts.snap.json` changes, re-capture it in its own commit, as test-plan.r3 requires.

Optional, no string change:
- `apps/web/src/shared/ui/load-error-alert.tsx` line 25: after sign-off, replace the comment "COPY PROPOSAL (F-02, owner to rule)" with a plain note.
- `apps/api/src/notification/rule-labels.ts` line 5: the comment quotes the old "violated {rule} rule" wording. Update it if the change lands.

## Applied (2026-11-08)

Owner decisions applied to the code:
- 4b: `titleFailed` is now "Access request emails didn't send" (`apps/web/src/entities/notification/model/copy.ts`). Tests updated: `access-request-alert.test.tsx`, `home-notifications.test.tsx`.
- 5e, 5f, 5h, 5i, 5j: daily-summary reason labels and the Manual Application sentence (`notification-sender.ts`, `email-content.ts`). Tests updated: `email-content.spec.ts`, `rule-labels.spec.ts`, `apps/api/test/notifications.int-spec.ts`.
- Optional: the F-02 comment in `load-error-alert.tsx` now records the owner ruling.

Still open, not applied:
- 5b (email "Blocked Applications" and "Uncertain Submissions" labels): ASK OWNER. Kept as written.
- 5l (override drop reason in the email): ASK OWNER. Kept as written.
- Web override copy (`apps/web/src/entities/application/model/copy.ts` lines 165 and 169, and `documents/override.ts`): the same reason phrases still read "weak core Match" and "violated". The email now says the new wording, so the email and the web differ for the same posting. Owner: extend the change, or accept the split.

## TL;DR

- Keep 16 strings as written, including the three "Needs you" words, the "Applied" column and dialog, the automatic applying note, and "An email didn't send".
- Change 6: the access request title (plural) and five daily-summary lines (four reasons and the "Manual Application" sentence). Exact code edits and test updates are at the end of the file.
- Owner decisions needed on 2: the email's "Blocked Applications" and "Uncertain Submissions" labels, and whether the override drop reason follows the Advanced rule in email.
- The reason changes also touch web override copy with the same phrases, which I did not review. Extend or accept the split.
