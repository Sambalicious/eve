# EPIC-0011 full copy review (Copywriter, pass 2)

Reviewed 2026-11-08 by the Copywriter. Worktree `job-assistant-worktrees/epic-0011`. No product code, test, or `copy-deck.md` was changed. This file is the only output.

Inputs read: `.agents/copywriter.md`, `copy-deck.md` (voice rules, glossary, EXACT and PROPOSAL markers), `copy-review.md` (previous pass, "Applied" and "Still open"), `progress-fe.md`, `progress-be.md`, `design-review.md`, `design-review.r1.md`, `design-review.r2.md`, the r1 Gherkin files, and the code named in each row.

Decision key: **CHANGE** means apply the exact new text. **KEEP** means ship as written. **DECIDE** means the owner must rule first. **CONFLICT** means the deck, Gherkin, or code disagree and no text was changed.

Checks run: every PROPOSAL and PENDING-COPY row in `copy-deck.md` was matched against `apps/web/src` and `apps/api/src` by a scripted pass. Rows the script could not match were read by hand. Test and e2e assertions were found with grep over `apps/web/src`, `apps/api/src`, `apps/api/test`, and `apps/e2e`. Re-checked from the previous pass: `notification-sender.ts` lines 29 to 33 and `email-content.ts` line 502 already hold the applied text.

---

## 1. Owner decisions, written as final text

### 1.1 Override reason sentences (A)

The reason phrase comes after "despite", so it has to be a noun or an -ing phrase. The daily-summary wording is kept, with only the verb form changed:

- "your profile backs too few" becomes "your profile backing too few"
- "doesn't show a required prerequisite" becomes "not showing a required prerequisite"
- "doesn't fit your {rule} rule" becomes "not fitting your {rule} rule"

`{rule}` uses the same inline names as the email: location, sponsorship, pay, hours, industry, seniority, employment type.

| State | Web override line (C-AA-17) | Email override line (C-AA-32) |
|---|---|---|
| Weak core Match | Chosen on {date} despite your profile backing too few of the core responsibilities | Override: you chose to apply despite your profile backing too few of the core responsibilities |
| No core responsibilities (KEEP, already the same grammar) | Chosen on {date} despite no core responsibilities found | Override: you chose to apply despite no core responsibilities found |
| Uncovered prerequisite, with detail | Chosen on {date} despite your profile not showing a required prerequisite "{detail}" | Override: you chose to apply despite your profile not showing a required prerequisite "{detail}" |
| Uncovered prerequisite, no detail | Chosen on {date} despite your profile not showing a required prerequisite | Override: you chose to apply despite your profile not showing a required prerequisite |
| Violated rule, rule known | Chosen on {date} despite the posting not fitting your {rule} rule | Override: you chose to apply despite the posting not fitting your {rule} rule |
| Violated rule, rule unknown | Chosen on {date} despite the posting not fitting one of your rules | Override: you chose to apply despite the posting not fitting one of your rules |
| No stored decision (KEEP) | Chosen on {date}. The reason wasn't recorded. | No C-AA-32 line (unchanged) |

Example, 29 Oct 2026, uncovered prerequisite with detail: `Chosen on 29 Oct 2026 despite your profile not showing a required prerequisite "Active security clearance"`. The owner said to keep the quoted detail if it reads well. It does.

The web and API both take the first violated rule. For stored excluded decisions, `skipDetail` already holds that rule (see `apps/e2e/support/apply-anyway-db.ts` and `apps/api/test/support/qa-apply-anyway-bounds.ts` line 37), so either source gives the same rule.

### 1.2 Web and API strings that change (A)

| Ref | Location | Old | New |
|---|---|---|---|
| A1 | `apps/web/src/entities/application/model/copy.ts` line 165 | `return "weak core Match"` | `return "your profile backing too few of the core responsibilities"` |
| A2 | `copy.ts` line 167 | `` return `uncovered mandatory prerequisite "${o.skipDetail ?? ""}"` `` (with no detail it prints empty quotes, a bug) | `` return o.skipDetail ? `your profile not showing a required prerequisite "${o.skipDetail}"` : "your profile not showing a required prerequisite" `` |
| A3 | `copy.ts` line 169 | `` return `violated ${o.skipDetail ?? "industry"} rule` `` (with no detail it names "industry", which may be false) | `` return o.skipDetail ? `the posting not fitting your ${ruleInline(o.skipDetail)} rule` : "the posting not fitting one of your rules" `` |
| A4 | `apps/api/src/documents/override.ts` line 116 | `` return `violated ${decision.violatedRules[0] ?? decision.skipDetail ?? "a"} rule` `` (prints the raw key, e.g. `employment_type`, and "a" when unknown) | `const rule = decision.violatedRules[0] ?? decision.skipDetail` then `` return rule ? `the posting not fitting your ${ruleInlineLabel(rule)} rule` : "the posting not fitting one of your rules" `` |
| A5 | `override.ts` line 119 | `return "weak core Match"` | `return "your profile backing too few of the core responsibilities"` |
| A6 | `override.ts` line 123 | `` decision.skipDetail === null ? "uncovered mandatory prerequisite" : `uncovered mandatory prerequisite "${decision.skipDetail}"` `` | `` decision.skipDetail === null ? "your profile not showing a required prerequisite" : `your profile not showing a required prerequisite "${decision.skipDetail}"` `` |
| A7 | `override.ts` line 125 | `default: return "its reason"` | DECIDE, see DEC-3. Do not ship "despite its reason". |

Notes on code: `ruleInlineLabel` already exists in `apps/api/src/notification/rule-labels.ts`, and the API can import it. The web cannot import `job-posting` from `application` (entities do not import each other), so copy the seven-key map as `stack-post` does, or move it to shared.

### 1.3 Daily summary labels (B)

| Ref | Location | Old | New |
|---|---|---|---|
| B1 | `apps/api/src/notification/email-content.ts` line 480 | `` `Blocked Applications: ${input.blockedCount}` `` | `` `Blocked: ${input.blockedCount}` `` (renders "Blocked: 2 (https://.../blocked)") |
| B2 | `email-content.ts` line 481 | `` `Uncertain Submissions: ${input.uncertainCount}` `` | `` `Unsure sends: ${input.uncertainCount}` `` (renders "Unsure sends: 1 (https://.../uncertain)") |
| B3 | `email-content.ts` line 498, section heading | `"Uncertain Submissions"` | `"Unsure sends"` |
| B4 | `email-content.ts` line 498, empty line | `"No Uncertain Submissions."` | `"No unsure sends."` (follows B3, not in the owner's list, so confirm with B3) |
| B5 | `email-content.ts` line 515, summary and preheader | `` `${input.uncertain.length} uncertain` `` (preheader reads "0 not a match, 0 failed, 0 uncertain.") | `` `${input.uncertain.length} unsure` `` (reads "0 not a match, 0 failed, 0 unsure.") |

B5 is the one line the owner did not name. It is in the same section family and the same rule applies. It changes `apps/api/src/stack-posts/__golden__/stack-posts.snap.json`, which holds the text "0 uncertain," twice. Under `test-plan.r3`, re-capture the golden file in its own commit. If the owner does not want that churn now, keep B5 and record it as a follow-up.

Risk on B (for the owner, not a copy block): the daily summary goes to every user, including people with Advanced off. "Unsure sends" is one of the words AC-3.2 hides from Home, the nav, and Settings. AC-3.2 does not cover email, so no scenario breaks, but a simple user will read the term. The owner decision is applied as given. See DEC-4.

### 1.4 Override drop reason in the email (C)

| Ref | Location | Old | New |
|---|---|---|---|
| C1 | `apps/api/src/notification/notification-sender.ts` line 40, `OVERRIDE_DROPPED` | `"posting no longer matches your override"` | `"the posting changed after you chose to prepare it anyway"` |

The line reads: "Frontend Engineer at Lucky Odds Ltd: the posting changed after you chose to prepare it anyway [Override]". The `[Override]` marker is not changed here. See DEC-5.

---

## 2. Full pass on the PROPOSAL and PENDING-COPY strings (D)

### 2.1 Owner-named items

| Item | Location | Decision | Reason |
|---|---|---|---|
| "Eve stopped and needs you." | `apps/web/src/entities/application/model/board-copy.ts` line 27 (`blockedPlain`); deck `status.app.reason.blocked` | KEEP | Plain and calm. It names what Eve did and what the user does next. |
| Jobs help line | `apps/web/src/features/paste-job-link/ui/add-job-link.tsx` line 5 (`HELP`) | KEEP | "Paste a link to a job. Eve checks how well it fits your profile." is plain and true for this link-only field. The name mismatch with Home is DEC-2. |
| Settings contact helper | `apps/web/src/features/edit-contact-details/model/contact-form.ts` line 6 | CHANGE D4 | "head" used as a verb is not plain. "never sent to Anthropic" stays, because that is the point of the line. |
| Profile description | `apps/web/src/entities/career-profile/model/copy.ts` line 8 (`pageDescription`) | KEEP | Plain. It says what the facts are for and that documents use nothing else. |
| `applications.move.noReopen` | `apps/web/src/entities/application/model/board-ui-copy.ts` line 36 | CHANGE D7 | "Outcome" is an internal term, and the line does not say what the user can do. |
| Two "Not a match" headings | `apps/web/src/entities/job-posting/model/copy.ts` line 9 (`notMatchSections`) | KEEP both | "Doesn't fit your criteria" uses the Settings name "Job criteria". "Outside your role families" uses the Settings term and matches the row detail. |
| No-date pause banner | `apps/web/src/entities/job-posting/model/home-copy.ts` line 44 (`banner.pauseOpen`) | KEEP | No end date is known, so the banner must not promise one. A line such as "until you turn them on" would point at the global pause control, which AC-3.2 hides with Advanced off. |
| "See what Eve is unsure about" | `apps/web/src/components/app-shell/model/nav-copy.ts` line 31; `application-board.tsx` line 26 | KEEP | Plain, honest, and it matches the row label "1 send Eve is unsure about". |
| "See samples to review" | `nav-copy.ts` line 40; `application-board.tsx` line 26 | CHANGE D8 | "samples" is Advanced jargon. The deck's "Open Check first sends" would show a hidden control name with Advanced off, which AC-3.2 forbids. |

### 2.2 CHANGE rows

Each row gives location, old text, new text, and the tests that assert the old text. Limits: none of these deck rows sets a limit above the new text, and none has an em dash or a parenthesis.

**D1. Draft column empty state.** Deck `applications.column.empty.draft` (PROPOSAL, 40).
- Location: `apps/web/src/entities/application/model/board-ui-copy.ts` line 12 (`columnEmpty.draft`).
- Old: `Prepared applications land here.`
- New: `Applications Eve prepares land here.`
- Tests: `apps/e2e/tests/simplify-eve.board.e11.spec.ts` lines 24 and 102 (regex `Prepared applications land here`). No unit test.
- Why: the glossary says Draft is not "Prepared".

**D2. Home, Recent applications empty state.** Deck `home.recent.empty` (PROPOSAL, 64).
- Location: `apps/web/src/entities/job-posting/model/home-copy.ts` line 51 (`recent.empty`).
- Old: `Prepared applications appear here after you paste a job.`
- New: `Applications Eve prepares appear here after you paste a job.`
- Tests: `apps/web/src/app/__tests__/epic-0011-home.test.tsx` line 139.
- Why: same glossary rule. Design review r1 P8 raised the same line.

**D3. Application detail status badge.** Deck has no row. Basis: AC-4.2 "exactly one status word", and the board table in `status-words.r1.feature` lines 79 to 82, which maps these states to Draft.
- Location: `apps/web/src/entities/application/model/copy.ts` lines 33 to 36 (`badge`), used by `apps/web/src/entities/application/ui/application-status-badge.tsx` lines 21 to 45.
- Old badge texts: `Prepared for you` (prepared and documents_ready), `Generating`, `Document blocked`, `Not generated`.
- New: `Draft` for all four states. Add `badge.draft: "Draft"`. The status icons stay.
- Unchanged: the failure and claim text in the Documents section (`applicationCopy.blocked`, `documentFailureCopy`), so no information is lost.
- Tests: `apps/web/src/app/__tests__/application-detail.test.tsx` lines 39, 240, 251 ("Generating" badge), 282 ("Not generated" badge). Keep line 214 ("Document blocked" alert title). `apps/web/src/app/__tests__/application-submission.test.tsx` line 129. `apps/web/src/app/__tests__/apply-anyway-override-marks.test.tsx` lines 43, 124, 134. `apps/web/src/app/__tests__/apply-anyway-remove-from-queue.test.tsx` lines 62, 83. `apps/e2e/tests/apply-anyway.spec.ts` line 47 (`preparedForYou`).
- Owner check: this applies AC-4.2 to the detail page too. If the owner reads AC-4.2 as board-only, keep the detail badge and record this row as KEEP. The board is already correct.
- Not changed: "Prepared for you" in the minimal-records final status (`requisition-record.ts` lines 33 to 36). The copy audit (`apps/e2e/support/epic-0011-copy-audit.test.ts`) lists that file as an allowed historical label.

**D4. Settings, Contact details helper.** Not in the deck. Found in code (`contactFormCopy.help`, shown under the Settings heading).
- Location: `apps/web/src/features/edit-contact-details/model/contact-form.ts` line 6.
- Old: `These head every resume and cover letter. They're added after writing and are never sent to Anthropic.`
- New: `These appear at the top of every resume and cover letter. Eve adds them after writing, so they're never sent to Anthropic.`
- Tests: `apps/web/src/app/__tests__/contact-details.test.tsx` line 45.

**D5. Upload, full-name helper.** Progress-fe copy gap, no slot. Found in code (`uploadCopy.fullNameHelp`, shown on Welcome).
- Location: `apps/web/src/entities/career-profile/model/upload-copy.ts` line 22; used in `apps/web/src/pages/welcome/ui/welcome-page.tsx` line 162.
- Old: `Your name heads every resume and cover letter.`
- New: `Your name appears at the top of every resume and cover letter.`
- Tests: none found.

**D6. Drafting status line.** Found in code (`careerProfileCopy.drafting`). Shown on Welcome and on Profile, and it uses "Career Profile" with no explanation (AC-8.3).
- Location: `apps/web/src/entities/career-profile/model/copy.ts` line 17.
- Old: `` `Drafting your Career Profile from ${filename}…` ``
- New: `` `Drafting your profile from ${filename}…` ``
- Tests: `apps/web/src/app/__tests__/career-profile.test.tsx` lines 78, 101, 160, 334, 531 (exact text); lines 140, 175, 453 (regex `/^Drafting your Career Profile/`, change to `/^Drafting your profile/`).
- Note: the same string appears on Profile. That is intended. The Profile page headings can keep "Career Profile".

**D7. Board, Closed card that Eve placed.** Deck `applications.move.noReopen` (no slot, progress-fe gap).
- Location: `apps/web/src/entities/application/model/board-ui-copy.ts` line 36 (`move.noReopen`).
- Old: `Can't reopen. Eve closed this one, so there's no Outcome to change.`
- New: `Eve closed this one, so you can't move it by hand.`
- Tests: none found.
- Why: "Outcome" is internal. The new line says who closed it and what the user can't do. It matches `automaticSending` ("You can't move it by hand.").

**D8. Needs you, sample row and link.** Deck `needs.sample.label` and `needs.sample.link` (PROPOSAL). Code diverged.
- Location: `apps/web/src/components/app-shell/model/nav-copy.ts` lines 39 and 40 (`needsCopy.sample`); `apps/web/src/components/application-board/ui/application-board.tsx` line 26 (`PLAIN_LINK_LABEL.sample`).
- Old label: `1 sample is waiting for your review` / `{n} samples are waiting for your review`. New label: `1 application is waiting for your review` / `{n} applications are waiting for your review`. A sample is an Application, and "application" is the glossary word.
- Old link: `See samples to review`. New link: `See what needs you`.
- Board line: `PLAIN_LINK_LABEL.sample`: `See samples to review` becomes `See what needs you`.
- Tests: `apps/web/src/app/__tests__/epic-0011-shell.test.tsx` line 63 (link name "See samples to review").

**D9. Alert feeds, empty list (verified).** Deck `find.alerts.feeds.empty` (PROPOSAL, 90). Code shows a different line when the list is empty after confirmation.
- Location: `apps/web/src/entities/stack-post/model/copy.ts` line 124 (`feedsNone`), shown by `apps/web/src/features/manage-alert-feeds/ui/feeds-list.tsx` line 117.
- Old: `None added yet. Create an alert from a query in Search links.`
- New: `No alert feeds yet. Add a Google Alerts feed to see posts from your field.`
- Tests: `apps/web/src/app/__tests__/stack-posts-alert-feeds.test.tsx` lines 101, 633, 849.
- Why: "query" is internal, and the empty list should say what to do next, as the deck does.

**D10. Hiring alert feeds, empty list.** Deck `find.alerts.hiringFeeds.empty` (PROPOSAL, 70).
- Location: `apps/web/src/entities/stack-post/model/hiring-copy.ts` line 146 (`feedsNone`).
- Old: `None yet. Create an alert from a query in Hiring search links.`
- New: `No hiring alert feeds yet. Add one to see hiring posts.`
- Tests: `apps/web/src/app/__tests__/hiring-alert-feeds.test.tsx` line 436; `apps/e2e/support/phase3-copy.ts` line 27.

**D11. Feed URL help, both lists.** Not in the deck. "RSS" is jargon, and the glossary avoids "RSS feed".
- Location and old/new:
  - `apps/web/src/entities/stack-post/model/copy.ts` line 128 (`feedUrlHelp`). Old: `The RSS link from your Google alert. The queries are in Search links.` New: `The feed link from your Google Alert. The search behind it is in Search links.`
  - `apps/web/src/entities/stack-post/model/hiring-copy.ts` line 148 (`feedUrlHelp`). Old: `The RSS link from your Google alert. The queries are in Hiring search links.` New: `The feed link from your Google Alert. The search behind it is in Hiring search links.`
- Tests: `apps/web/src/app/__tests__/hiring-alert-feeds.test.tsx` line 435. No stack test found.
- Related, not changed: the error strings still say "RSS link" (see DEC-6).

**D12. Posting reason line for a violated rule.** Not in the deck's PROPOSAL list, but it is the Home reason family the deck describes. Align it with the email and override wording.
- Location: `apps/web/src/entities/job-posting/model/copy.ts` line 233 (`violatedRuleLine`).
- Old: `` `This job breaks your ${ruleInline(rule)} rule.` ``
- New: `` `This job doesn't fit your ${ruleInline(rule)} rule.` ``
- Tests: `apps/web/src/app/__tests__/apply-anyway-posting.test.tsx` lines 80, 191; `apps/web/src/app/__tests__/qa-apply-anyway.test.tsx` line 122; `apps/web/src/components/posting-evidence/model/rule-line.test.ts` lines 19 and 24; `apps/e2e/tests/apply-anyway.spec.ts` line 37 (`industryReason`).

**D13. Posting reason line for an uncovered prerequisite.** Same family as D12 and the email wording.
- Location: `apps/web/src/entities/job-posting/model/copy.ts` line 83 (`skip.uncovered`).
- Old: `` `Your profile doesn't back a must-have for this job: "${prerequisite}".` ``
- New: `` `Your profile doesn't show a required prerequisite for this job: "${prerequisite}".` ``
- Tests: `apps/web/src/app/__tests__/apply-anyway-posting.test.tsx` lines 78, 189, 332, 338; `apps/web/src/app/__tests__/qa-apply-anyway.test.tsx` line 121; `apps/web/src/app/__tests__/posting-detail.test.tsx` line 158; `apps/web/src/app/__tests__/job-postings.test.tsx` line 67.

**D14. Undated postings, all hidden.** Deck is EPIC-0006 copy, not EPIC-0011, and it names "Job Source", which the glossary bans on screen.
- Location: `apps/web/src/entities/job-posting/model/relevance-copy.ts` line 50 (`allHidden.bodyUndated`).
- Old: `Posted dates fill in the next time Eve reads each Job Source. Your job criteria decide the rest.`
- New: `Posted dates fill in the next time Eve reads each job board. Your job criteria decide the rest.`
- Tests: `apps/web/src/app/__tests__/role-relevance-board.test.tsx` line 132; `apps/web/src/app/__tests__/role-relevance-board.epic-0006.test.tsx` line 114.

**D15. Application detail, profile version.** Design review r1 P6 raised it. The glossary says "profile" on new screens, and AC-8.3 requires "Career Profile" to be explained where it appears.
- Location: `apps/web/src/entities/application/model/copy.ts` line 13 (`profileVersion`), used on `application-detail-page.tsx` line 174 and `sample-review-page.tsx` line 106.
- Old: `Career Profile version ${n}`
- New: `Profile version ${n}`
- Tests: `apps/web/src/app/__tests__/application-detail.test.tsx` lines 32 (test title), 40, 241 (absence check, update the regex to `/Profile version/`), 253; `apps/web/src/app/__tests__/activation-gate.test.tsx` line 207 (sample review page, Advanced on).

### 2.3 Already verified fixed in the design reviews (not re-reviewed)

- design-review r1 F6 (email failure wording) was fixed and passes in design-review r2 F6.
- design-review F1, F2, F3 (Find jobs confirm step, List "Stage", Jobs description) passed in r1.
- design-review F4, F5, F7 passed in r2.

### 2.4 KEEP

All other PROPOSAL and PENDING-COPY rows were checked and are KEEP. Their wording is already plain and honest, and they match the voice rules. This includes the Upload title, description, consent lines, and drop prompt; the Home description, paste labels, error lines, pause and waiting lines, Prepare anyway dialog, Improve list and helpers, and the "Eve is simpler now" note; the Find jobs description and "Posts from your field" helper; the Jobs empty states; the Applications confirm dialog, toasts, and column empties except Draft; the status reason lines; and the Settings Advanced copy.

### 2.5 Conflicts (no text changed)

- **CF-1, keyword rule.** Deck `home.result.reason.keyword` says "The title or text contains a word you asked Eve to avoid." Code (`job-posting/model/copy.ts`, `keyword_mismatch`) says "The title doesn't contain your saved keyword." These are opposite rules. Owner or PM to say which is right. Code kept.
- **CF-2, technology rule.** Deck `home.result.reason.technology` says "asks for a technology you told Eve to avoid." Code (C-JC-SKIP-TECH, fixed by EPIC-0004) says "doesn't mention the technologies you told Eve to look for." The code is the require-list rule. Deck is wrong. Code kept.
- **CF-3, Advanced-off link labels.** Deck `needs.blocked.link` "Open Blocked", `needs.uncertain.link` "Open Unsure sends", and `needs.sample.link` "Open Check first sends" would show hidden control names with Advanced off. AC-3.2 forbids that (`advanced-switch.r1.feature` lines 37 to 39). Code uses the plain labels. Deck to be updated.
- **CF-4, email scope.** `status-words.r1.feature` line 209 says "Email application wording is unchanged" for "any other notification email". B1 to B5 change only the daily summary, which AC-4.6 names. The Gherkin owner should confirm no scenario asserts the old labels.
- **CF-5, cost pause reason.** Deck `status.reason.waiting.costPause` includes "until {date}". Code (`job-posting/model/plain-status.ts` line 17) has no date. The code is plain and the component has no date. Code kept; deck to match.
- **CF-6, hidden count.** Deck `jobs.hiddenCount` is "{n} jobs hidden by your job criteria." Code (`relevanceCopy.postings.hidden.total`) is "{n} postings hidden" with reason counts. Code kept; deck to match.
- **CF-7, search hints.** Deck `find.search.helper` and `find.hiring.helper` are not in code. Code shows the EPIC-0007 hint "Search hints for LinkedIn and Google. ..." Code kept; deck to match.
- **CF-8, upload errors.** Five deck rows `upload.error.*` are not wired. See DEC-1.
- **CF-9, card reasons.** Deck `status.app.reason.sameCompany` and `status.app.reason.captcha` are not built. The Needs you card uses `boardReasonCopy.blocked` and `uncertain`. Frontend to confirm which copy the same-company hold shows.
- **CF-10, feed toasts.** Deck `find.alerts.toast.added` ("Feed saved") and `.removed` ("Feed removed") are not in code. Frontend to confirm the add and remove feedback text.
- **CF-11, drag invalid line.** Deck `applications.drag.invalid` is the long line. Code uses "Can't move there. Use Move to…", which resolves the designer blocker. Deck to be updated.
- **CF-12, dismissed toast.** Deck `home.improve.dismissed` is "List hidden. Undo". Code is "List hidden." with a separate Undo action. Keep code.
- **CF-13, upload helper.** Deck `upload.drop.helper` is a template. Code is "PDF or DOCX, up to 5 MB and 20 pages." Keep code.
- **CF-14, email Override line.** The C-AA-32 line and `[Override]` marker are not in EPIC-0011 Gherkin. See DEC-5.

### 2.6 DECIDE (owner)

- **DEC-1, upload error copy on Welcome and Profile.** Deck `upload.error.read`, `.empty`, `.tooLarge`, `.type`, and `upload.error.upload` are not wired. Welcome shows the C-PROFILE text (`apps/web/src/entities/career-profile/model/copy.ts` lines 22 to 40 and 48 to 51, through `resume-problem.ts`). That text says "Career Profile" and "the assistant" on a default-path screen, which AC-8.3 forbids without an explanation. Gherkin `onboarding.feature` has PENDING-COPY for could-not-read, file-is-empty, file-too-large, and unsupported-type. Code gives one message (`copy.wrongFile`) for empty, too large, and wrong type. Options: (a) Welcome uses the deck text, which needs a reason split in `resume-problem.ts`; (b) keep the C-PROFILE text and retire the five deck rows. Not changed.
- **DEC-2, Jobs paste form names.** The Jobs form says "Add a job link" (`add-job-link.tsx` line 14) and the button says "Check link". Home says "Paste a job" and "Check this job". The glossary says the same thing has one name. Pick one. Tests and e2e use the current names (`apps/web/src/app/__tests__/job-postings.test.tsx` line 162, `apps/e2e/support/copy.ts` line 44). Not changed.
- **DEC-3, override with an unknown skip reason.** `apps/api/src/documents/override.ts` line 125 returns "its reason", so the email would say "despite its reason". Proposed: send no C-AA-32 line for that case, as the web already shows "Chosen on {date}. The reason wasn't recorded." This is a behaviour choice, so it is not a copy change.
- **DEC-4, Advanced-off email words.** See the risk note under 1.3. Keep "Unsure sends" as the owner decided, or choose a plainer label for Advanced-off recipients.
- **DEC-5, "Override" in email.** The C-AA-32 line "Override: you chose to apply despite {reason}" (`email-content.ts` line 115) and the `[Override]` marker (`email-override.spec.ts` lines 87 and 88) show "Override" with Advanced off. The glossary says it never shows with Advanced off, and the email does not check Advanced. Decide with the owner of the apply-anyway spec.
- **DEC-6, "RSS link" in error copy.** After D11, the help says "feed link", but the error lines still say "RSS link" (`stack-post/model/copy.ts` lines 144 to 147; `write-failure.ts`; `apps/web/src/app/__tests__/stack-posts-alert-feeds.test.tsx` lines 618 to 620). Align them, or keep both.
- **DEC-7, "Application System" label.** Internal term, the same class as the 5h email change. Used in `job-posting/model/copy.ts` line 102 and shown in `posting-list.tsx` line 57, `posting-detail-page.tsx` line 183, and `sample-review-page.tsx` line 114. Proposed: "Application form". Not changed.
- **DEC-8, retired words outside the deck.** Not PROPOSAL rows, so not changed: "Back to Job Postings" and "This Job Posting is still being checked" (`job-posting/model/copy.ts` line 146; `application/model/copy.ts` notEligible), "Application" capitalised in `relevance-copy.ts` line 32, and "Uncertain Submission" with "the assistant" in `submission-copy.ts` (Advanced-on pages, an audit exception). Owner to sweep in a later pass.

---

## 3. Deck follow-ups (`copy-deck.md` not edited)

- Update the needs.* rows to D8, CF-3, and the Advanced-off link text. Keep "See what needs you" for Advanced off.
- Update `applications.column.empty.draft` (D1), `home.recent.empty` (D2), `applications.move.noReopen` (D7), `find.alerts.feeds.empty` and `find.alerts.hiringFeeds.empty` (already match D9 and D10 after the change).
- Add keys that the deck lacks: `contact.help` (D4), `upload.fullNameHelp` (D5), `profile.pageDescription` (AC-8.1), `jobs.help` (Jobs paste line), `home.banner.pauseOpen` (no date), the two Not a match headings, and the override reason lines (C-AA-17, in the apply-anyway deck).
- Update CF-1, CF-2, CF-5, CF-6, CF-7, CF-11, CF-12 to the code text, or the reverse per the owner's ruling.

---

## 4. Code changes needed

Apply only the CHANGE rows. Old strings are exact. Update the listed tests in the same commit.

| # | File and line | Old | New | Tests to update |
|---|---|---|---|---|
| A1 | `apps/web/src/entities/application/model/copy.ts` 165 | `return "weak core Match"` | `return "your profile backing too few of the core responsibilities"` | `override-view.test.ts` 22 |
| A2 | `copy.ts` 167 | `` `uncovered mandatory prerequisite "${o.skipDetail ?? ""}"` `` | `` o.skipDetail ? `your profile not showing a required prerequisite "${o.skipDetail}"` : "your profile not showing a required prerequisite" `` | `override-view.test.ts` 24; `apply-anyway-override-marks.test.tsx` 46 |
| A3 | `copy.ts` 169 | `` `violated ${o.skipDetail ?? "industry"} rule` `` | `` o.skipDetail ? `the posting not fitting your ${ruleInline(o.skipDetail)} rule` : "the posting not fitting one of your rules" `` | `override-view.test.ts` 25 |
| A4 | `apps/api/src/documents/override.ts` 116 | `` `violated ${decision.violatedRules[0] ?? decision.skipDetail ?? "a"} rule` `` | `` rule ? `the posting not fitting your ${ruleInlineLabel(rule)} rule` : "the posting not fitting one of your rules" `` (with `const rule = decision.violatedRules[0] ?? decision.skipDetail`) | `override.spec.ts` 154; `apps/api/test/qa-apply-anyway-bounds.int-spec.ts` 1623 and 1624 |
| A5 | `override.ts` 119 | `"weak core Match"` | `"your profile backing too few of the core responsibilities"` | `override.spec.ts` 151; `qa-apply-anyway-bounds.int-spec.ts` 1596 |
| A6 | `override.ts` 123 | `` `uncovered mandatory prerequisite "${decision.skipDetail}"` `` and `"uncovered mandatory prerequisite"` | `` `your profile not showing a required prerequisite "${decision.skipDetail}"` `` and `"your profile not showing a required prerequisite"` | `override.spec.ts` 153; `qa-apply-anyway-bounds.int-spec.ts` 1598 |
| A7 | `override.ts` 125 | `"its reason"` | DEC-3 | none until DEC-3 is ruled |
| B1 | `apps/api/src/notification/email-content.ts` 480 | `` `Blocked Applications: ${input.blockedCount}` `` | `` `Blocked: ${input.blockedCount}` `` | `email-content.spec.ts` 173 |
| B2 | `email-content.ts` 481 | `` `Uncertain Submissions: ${input.uncertainCount}` `` | `` `Unsure sends: ${input.uncertainCount}` `` | `email-content.spec.ts` 174 |
| B3 | `email-content.ts` 498 | `"Uncertain Submissions"` | `"Unsure sends"` | `email-stack-posts.spec.ts` 53 |
| B4 | `email-content.ts` 498 | `"No Uncertain Submissions."` | `"No unsure sends."` | `email-content.spec.ts` 145; `apps/api/test/notifications.int-spec.ts` 511 |
| B5 | `email-content.ts` 515 | `` `${input.uncertain.length} uncertain` `` | `` `${input.uncertain.length} unsure` `` (owner to confirm; golden re-capture in its own commit) | `email-content.spec.ts` 144; `apps/api/src/stack-posts/__golden__/stack-posts.snap.json` |
| C1 | `apps/api/src/notification/notification-sender.ts` 40 | `"posting no longer matches your override"` | `"the posting changed after you chose to prepare it anyway"` | `email-override.spec.ts` 72, 88, 114, 115; `apps/api/test/support/qa-apply-anyway-bounds.ts` 29 |
| D1 | `apps/web/src/entities/application/model/board-ui-copy.ts` 12 | `Prepared applications land here.` | `Applications Eve prepares land here.` | `apps/e2e/tests/simplify-eve.board.e11.spec.ts` 24, 102 |
| D2 | `apps/web/src/entities/job-posting/model/home-copy.ts` 51 | `Prepared applications appear here after you paste a job.` | `Applications Eve prepares appear here after you paste a job.` | `epic-0011-home.test.tsx` 139 |
| D3 | `apps/web/src/entities/application/model/copy.ts` 33 to 36; `application-status-badge.tsx` | `Prepared for you`, `Generating`, `Document blocked`, `Not generated` (badge only) | `Draft` (badge only; owner check) | `application-detail.test.tsx` 39, 240, 251, 282; `application-submission.test.tsx` 129; `apply-anyway-override-marks.test.tsx` 43, 124, 134; `apply-anyway-remove-from-queue.test.tsx` 62, 83; `apps/e2e/tests/apply-anyway.spec.ts` 47 |
| D4 | `apps/web/src/features/edit-contact-details/model/contact-form.ts` 6 | `These head every resume and cover letter. They're added after writing and are never sent to Anthropic.` | `These appear at the top of every resume and cover letter. Eve adds them after writing, so they're never sent to Anthropic.` | `contact-details.test.tsx` 45 |
| D5 | `apps/web/src/entities/career-profile/model/upload-copy.ts` 22 | `Your name heads every resume and cover letter.` | `Your name appears at the top of every resume and cover letter.` | none |
| D6 | `apps/web/src/entities/career-profile/model/copy.ts` 17 | `` `Drafting your Career Profile from ${filename}…` `` | `` `Drafting your profile from ${filename}…` `` | `career-profile.test.tsx` 78, 101, 140, 160, 175, 334, 453, 531 |
| D7 | `apps/web/src/entities/application/model/board-ui-copy.ts` 36 | `Can't reopen. Eve closed this one, so there's no Outcome to change.` | `Eve closed this one, so you can't move it by hand.` | none |
| D8 | `apps/web/src/components/app-shell/model/nav-copy.ts` 39, 40; `application-board.tsx` 26 | `1 sample is waiting for your review` / `{n} samples are waiting for your review`; `See samples to review` (twice) | `1 application is waiting for your review` / `{n} applications are waiting for your review`; `See what needs you` | `epic-0011-shell.test.tsx` 63 |
| D9 | `apps/web/src/entities/stack-post/model/copy.ts` 124 | `None added yet. Create an alert from a query in Search links.` | `No alert feeds yet. Add a Google Alerts feed to see posts from your field.` | `stack-posts-alert-feeds.test.tsx` 101, 633, 849 |
| D10 | `apps/web/src/entities/stack-post/model/hiring-copy.ts` 146 | `None yet. Create an alert from a query in Hiring search links.` | `No hiring alert feeds yet. Add one to see hiring posts.` | `hiring-alert-feeds.test.tsx` 436; `apps/e2e/support/phase3-copy.ts` 27 |
| D11 | `apps/web/src/entities/stack-post/model/copy.ts` 128; `hiring-copy.ts` 148 | `The RSS link from your Google alert. The queries are in Search links.` / `... in Hiring search links.` | `The feed link from your Google Alert. The search behind it is in Search links.` / `... is in Hiring search links.` | `hiring-alert-feeds.test.tsx` 435 |
| D12 | `apps/web/src/entities/job-posting/model/copy.ts` 233 | `` `This job breaks your ${ruleInline(rule)} rule.` `` | `` `This job doesn't fit your ${ruleInline(rule)} rule.` `` | `apply-anyway-posting.test.tsx` 80, 191; `qa-apply-anyway.test.tsx` 122; `rule-line.test.ts` 19, 24; `apps/e2e/tests/apply-anyway.spec.ts` 37 |
| D13 | `apps/web/src/entities/job-posting/model/copy.ts` 83 | `` `Your profile doesn't back a must-have for this job: "${prerequisite}".` `` | `` `Your profile doesn't show a required prerequisite for this job: "${prerequisite}".` `` | `apply-anyway-posting.test.tsx` 78, 189, 332, 338; `qa-apply-anyway.test.tsx` 121; `posting-detail.test.tsx` 158; `job-postings.test.tsx` 67 |
| D14 | `apps/web/src/entities/job-posting/model/relevance-copy.ts` 50 | `Posted dates fill in the next time Eve reads each Job Source. Your job criteria decide the rest.` | `Posted dates fill in the next time Eve reads each job board. Your job criteria decide the rest.` | `role-relevance-board.test.tsx` 132; `role-relevance-board.epic-0006.test.tsx` 114 |
| D15 | `apps/web/src/entities/application/model/copy.ts` 13 | `` `Career Profile version ${n}` `` | `` `Profile version ${n}` `` | `application-detail.test.tsx` 32, 40, 241, 253; `activation-gate.test.tsx` 207 |

Not changed, and no test change needed: `email-override.spec.ts` lines 31 to 50 pass reason strings in as fixtures, so the A changes do not affect them. Optional: rename its test titles that say "violated industry rule".

---

## TL;DR

- A, B, and C are written as exact text, not yet applied to code: override lines will read "despite your profile backing too few of the core responsibilities" and "despite the posting not fitting your {rule} rule", and the email uses "Blocked: {n}", "Unsure sends: {n}", and the new drop reason.
- Full pass: 15 CHANGE rows (D1 to D15) with exact old and new text, and their tests. Everything else is KEEP, including "Eve stopped and needs you.", the Jobs help line, Profile description, Not a match headings, and the no-date banner.
- Changed from the owner's list: "Settings contact helper", "noReopen", and "See samples to review". Named items KEEP: the Jobs help line, Profile description, Not a match headings, and the no-date banner.
- Decide: upload error copy (DEC-1), unknown override reason (DEC-3), Jobs form names (DEC-2), Advanced-off "Unsure sends" in email (DEC-4), and B5 preheader (golden re-capture).
- No CHANGE row touches a Gherkin EXACT string. Conflicts CF-1 and CF-2 are deck errors, and CF-3 breaks AC-3.2 if the deck labels ship.
- Code changes are in section 4, with tests to update in the same commit.
