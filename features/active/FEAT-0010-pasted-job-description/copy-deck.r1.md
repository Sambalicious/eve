# EPIC-0010 copy deck r1: pasted job descriptions

Fills the 36 `C-PD-*` slots of `design-spec.md` plus four new slots (`C-PD-25b`, `C-PD-27`, `C-PD-28`, `C-PD-33`; see Conflicts). Inputs: PRD, Gherkin (it names messages by meaning, so no exact text is fixed there), design spec, `scope.md` owner decisions, existing copy catalogues. Straight quotes and apostrophes. No em dashes, no exclamation marks, no "please".

Conventions: `{min}` = 200, `{max}` = 30,000 (grouped as "30,000" in strings), `{count}` grouped digits, `{date}` = `formatWatDate` of a WAT calendar date. Nouns keep `CONTEXT.md` capitals: Job Posting, Application, Candidate. "Job title" and "Company" keep the capital J / C when they name the fields in a sentence.

### Changes in r1

Updated to `design-spec.r1.md` and `api-contract.md` v1.27.0. **No visible string changed.** Every string is byte-identical to r0, so the messages the contract exports from this deck (`PASTE_DESCRIPTION_ERROR_MESSAGES`: C-PD-21, 22, 23, 24, 25, 25b, 27, 28) still match.

- C-PD-25 / 25b / 27 / 28 conditions now say 422 (`job_title_too_long`, `company_too_long`, `employer_page_unreadable`) and 409 (`posting_still_checking`), not 400.
- Result-line conditions use the contract's outcomes. `descriptionOutcome` -> line: `stored` C-PD-30; `stored_lookup_failed` C-PD-38; `attached` and `replaced` C-PD-32; `already_pasted` C-PD-33; `employer_page_used` C-PD-31; `unchanged_has_application` C-PD-34 plus C-PD-35. When `waitingReason` is set it replaces the line for `stored`, `stored_lookup_failed`, `attached` and `replaced`: `cost_pause` C-PD-36, `checks_not_enabled` C-PD-37.
- The BLOCKER[designer] and BLOCKER[backend-engineer] items from r0 are resolved (new slots placed; contract adds `stored_lookup_failed` and `attached`). Slot count: 40.
- Wording drift to be aware of, not changed: the spec's intents for C-PD-25 ("over the 200-character limit"), C-PD-27 and C-PD-28 are paraphrases. The deck/contract strings are the authority.

### Voice and tone

Eve's existing voice, unchanged: it says what happened and what happens next, then stops.

| Adjective | Do | Don't |
|---|---|---|
| Plain | "Saved from your description. Eve is checking it." | "Your submission has been successfully processed." |
| Exact | "Over the 30,000-character limit. Shorten it to check this job." | "Your text is too long." |
| Calm | "Eve couldn't read the employer's page, so it used your description." | "Error: lookup failed!" |

Tone by context:
- **Success**: a fact and the next step. No praise.
- **Error**: cause, then what to do. Never blame the Candidate. Field errors name the fix; the toast failure keeps C-ERR-2's "Nothing changed. Try again."
- **Empty**: none added.
- **Destructive**: none. "Remove description" only clears unsent text.
- **Manual-only**: say plainly that Eve never sends these and the Candidate applies themselves. No apology, no warning colour language.

### Glossary

| Term | Use | Avoid | Notes |
|---|---|---|---|
| description | "job description", "your description" | JD, posting text, blob | What the Candidate pastes |
| pasted | "Pasted", "You pasted this text" | imported, manual entry | Badge and notes |
| manual only | "Pasted, manual only", "Eve never sends this one" | not automated, disabled | Pasted Applications |
| apply yourself | "You apply yourself" | submit manually, DIY | Candidate action |
| employer's page | "the employer's page" | ATS, source site | Candidate-facing; ATS only in "ATS score" |
| check | "Eve is checking it", "Check this job" | process, analyse, validate | Matches existing "Checking…" |

### Copy deck

| Key slot | Key | Screen/Component | State | Copy | Char limit (budget / actual) | Gherkin ID | Notes |
|---|---|---|---|---|---|---|---|
| C-PD-1 | `paste.description.toggle` | B1 toggle | Panel closed | Add the job description | 5 words / 23 chars | PD-1.1 | Button. Plain verb, no icon text. |
| C-PD-2 | `paste.description.remove` | B1 panel | Panel open | Remove description | 3 words / 18 chars | PD-1.2 | Ghost button. Clears unsent text only. |
| C-PD-3 | `paste.field.optional` | B1 link label, description label | Panel open | Optional | 2 words / 8 chars | PD-1.1 | Suffix after "Application link" / "Link" label and after C-PD-4, as "Job description (Optional)" rendering is Frontend's; the string is the word only. |
| C-PD-4 | `paste.description.label` | B1 | Panel open | Job description | 3 words / 15 chars | PD-1.1 | Field label. |
| C-PD-5 | `paste.description.help` | B1 | Panel open | Paste the full text if Eve can't read the link, at least {min} characters. You apply yourself. Eve never sends it. | 25 words / 114 chars | PD-1.1, PD-1.3, PD-4.1 | `{min}` = 200, from the API constant. Does not promise Eve reads the link. |
| C-PD-6 | `paste.description.count` | B1 counter | Panel open | {count} / {max} | 3 tokens / 15 chars | PD-1.1 | Grouped digits: `0 / 30,000`, `1,240 / 30,000`. `{count}` = trimmed length, `{max}` = 30,000. |
| C-PD-7 | `paste.description.count.sr` | B1 counter | Panel open | {count} of {max} characters | 6 words / 27 chars | PD-1.3 | Accessible text via `aria-describedby`. Grouped digits. |
| C-PD-9 | `paste.title.label` | B1 | Panel open | Job title | 2 words / 9 chars | PD-1.4 | Field label. |
| C-PD-10 | `paste.company.label` | B1 | Panel open | Company | 2 words / 7 chars | PD-1.4 | Field label. |
| C-PD-11 | `paste.names.help` | B1 | Panel open | Needed unless the link is a Greenhouse, Lever or Ashby job. Eve uses what you type, not the text. | 22 words / 97 chars | PD-1.4 | Helper under the pair. |
| C-PD-12 | `paste.submit.withDescription` | B1 send button | Panel open | Check this job | 3 words / 14 chars | PD-1.1 | Pending label stays "Checking…". Same words as the Hiring section title; the button is in a form, so no clash. |
| C-PD-20 | `paste.error.nothing` | B1 link field | Link and description both blank | Paste a link or the job description. | 9 words / 36 chars | PD-1.1 | Field error. |
| C-PD-21 | `paste.error.descriptionShort` | B1 description | Under {min} after trimming | Too short to check. Paste the full description, at least {min} characters. | 14 words / 74 chars | PD-1.3 | `{min}` = 200. Client and server refusal. |
| C-PD-22 | `paste.error.descriptionLong` | B1 description | Over {max} | Over the {max}-character limit. Shorten it to check this job. | 14 words / 61 chars | PD-1.3 | `{max}` = 30,000, grouped. Says nothing about Eve cutting text. |
| C-PD-23 | `paste.error.titleMissing` | B1 Job title | Blank when required | Enter the job title. | 6 words / 20 chars | PD-1.4 | Field error. |
| C-PD-24 | `paste.error.companyMissing` | B1 Company | Blank when required | Enter the company. | 6 words / 18 chars | PD-1.4 | Field error. |
| C-PD-25 | `paste.error.titleTooLong` | B1 Job title | 422 `job_title_too_long`, or client mirror on send | Job title is over 200 characters. Shorten it. | 14 words / 45 chars | I-2 | Replaces the spec's generic nameUnusable: the architecture refuses only over-length names, never cuts. Needs Designer to ratify the key change. |
| C-PD-25b | `paste.error.companyTooLong` | B1 Company | 422 `company_too_long`, or client mirror on send | Company is over 200 characters. Shorten it. | 14 words / 43 chars | I-2 | Same; nothing is cut. |
| C-PD-26 | `paste.error.failedVerb` | B5 toast (inside C-ERR-2) | Network or 5xx on a description send | check the job | 4 words / 13 chars | - | `{action}` in "Couldn't {action}. Nothing changed. Try again." Full toast: "Couldn't check the job. Nothing changed. Try again." |
| C-PD-28 | `paste.error.stillChecking` | B1 form-level error (same place as C-PD-27) | 409 `posting_still_checking` | Eve is still checking your earlier description for this job. Try again when that finishes. | 20 words / 90 chars | architecture re-paste | Placed in design-spec.r1 (form-level alert). Nothing changed; typed text stays. Cause plus next action. |
| C-PD-30 | `paste.result.created` | B1 result | `stored` (201), `waitingReason` null | Saved from your description. Eve is checking it. | 10 words / 48 chars | PD-1.1, PD-2.1 | `role=status`. |
| C-PD-33 | `paste.result.alreadyPasted` | B1 result | `already_pasted` (description-only, same text, title and company) | You already have this Job Posting. Nothing changed. | 12 words / 51 chars | PD-5.4 (OQ-4 d) | `role=status`. Placed in design-spec.r1 as the result line. |
| C-PD-31 | `paste.result.employerPage` | B1 result | `employer_page_used` | Eve read the job from the employer's page and used that. Your description wasn't saved. | 18 words / 87 chars | PD-5.1 | `role=status`. |
| C-PD-32 | `paste.result.updated` | B1 result | `attached` or `replaced` (200), `waitingReason` null | Your description is now on the Job Posting you already had. Eve is checking it again. | 16 words / 85 chars | PD-5.2 | `role=status`. |
| C-PD-34 | `paste.result.hasApplication` | B1 result | `unchanged_has_application` (200), uses `applicationId` | You already have an Application for this job. Its description, documents and ATS score are unchanged. | 18 words / 101 chars | PD-5.3 | `role=status`. |
| C-PD-35 | `paste.result.viewApplication` | B1 result | With C-PD-34 | Go to that Application | 4 words / 22 chars | PD-5.3 | Link. |
| C-PD-36 | `paste.result.waitingCost` | B1 result | `waitingReason` `cost_pause`, with `stored`, `stored_lookup_failed`, `attached` or `replaced` | Saved. Eve checks it when paid automation resumes on {date}, or sooner if the ceiling is raised. | 22 words / 96 chars | PD-6.3 | `{date}` via `formatWatDate`, e.g. "1 Dec 2026". Matches C-LINK-10 wording. |
| C-PD-37 | `paste.result.waitingInvitee` | B1 result | `waitingReason` `checks_not_enabled`, same outcomes | Saved. It's checked once the person who runs your Eve turns on checks for you. | 20 words / 78 chars | PD-6.4 | Matches `waitingNotice.textInvitee`. |
| C-PD-38 | `paste.result.lookupFailed` | B1 result | `stored_lookup_failed` (201), `waitingReason` null | Eve couldn't read the employer's page, so it used your description. You'll apply to this one yourself. | 18 words / 102 chars | PD-5.1 | `role=status`. Not an error: the paste succeeded. |
| C-PD-40 | `posting.pasted.badge` | B2 header, B4 rows | Pasted-description posting | Pasted | 2 words / 6 chars | PD-2.1, PD-2.5 | Outline badge. |
| C-PD-41 | `posting.pasted.textNote` | B2 Posting section | Pasted-description posting | You pasted this text. Eve didn't read the employer's page. | 12 words / 58 chars | PD-2.1, PD-1.6 | Section description. |
| C-PD-42 | `pasted.warning.title` | B2, B3 warning | Skipped or excluded | Eve wouldn't apply to this job by itself. | 8 words / 41 chars | PD-4.3 | Alert title, both states. |
| C-PD-43 | `posting.pasted.warning.body` | B2 warning last line | Skipped or excluded, no Application | You can still prepare documents and apply yourself. | 12 words / 51 chars | PD-4.3 | After the reason line or rule list. |
| C-PD-44 | `pasted.warning.rulesLead` | B2, B3 warning | Excluded | It breaks these rules: | 5 words / 22 chars | PD-4.3 | Followed by existing rule labels. |
| C-PD-51 | `application.pasted.badge` | B3 header, B4 lists | Application from a pasted description | Pasted, manual only | 3 words / 19 chars | PD-4.4 | Outline badge; one label. |
| C-PD-60 | `application.manualOnly.title` | B3 notice | Pasted-description Application | Eve never sends this one. You apply yourself. | 8 words / 45 chars | PD-4.1, PD-4.4 | Alert title. |
| C-PD-61 | `application.manualOnly.body` | B3 notice | Posting has a link | Download the resume and cover letter, then apply on the employer's site. It isn't queued or counted in the daily cap. | 25 words / 117 chars | PD-4.1, PD-4.2 | Alert body. |
| C-PD-62 | `application.manualOnly.bodyNoLink` | B3 notice | No link | Download the resume and cover letter, then apply wherever you found the job. It isn't queued or counted in the daily cap. | 25 words / 121 chars | PD-4.1 | Alert body. |
| C-PD-63 | `application.pasted.warning.body` | B3 warning last line | Skipped or excluded | The documents are here if you decide to apply anyway. | 12 words / 53 chars | PD-4.3 | Alert body. |
| C-PD-27 | `paste.error.employerPageUnreadable` | B1 form-level error, above the send button | 422 `employer_page_unreadable`: Greenhouse/Lever/Ashby link, description, a name missing, lookup failed; refused, nothing stored | Eve couldn't read the employer's page. Enter the Job title and Company to use your description. | 20 words / 95 chars | I-6 (scope.md decision) | Placed in design-spec.r1 (form-level alert above send, role=alert). Typed text stays in the form. |

### Changed existing strings (Hiring help)

The Designer asked whether the Hiring help should change. Yes, minimally: today three strings tell the Candidate only to paste the employer link, which is a dead end when the post has none. Each gains one clause pointing at the description; existing wording is otherwise kept byte for byte. Frontend updates the matching tests. File: `apps/web/src/entities/stack-post/model/hiring-copy.ts`.

| Key (const) | Slot | Old | New |
|---|---|---|---|
| `checkHelp` | C-HP-CHECK-HELP | Paste the employer's application link from the post, not the LinkedIn post link. Eve checks that job with your usual rules. | Paste the employer's application link from the post, not the LinkedIn post link. No link? Add the job description. Eve checks that job with your usual rules. |
| `checkHelpSolo` | C-HP-CHECK-HELP-SOLO | Eve can't check pay, hours or sponsorship in a LinkedIn post. Paste the employer's application link from the post, not the post link. Eve checks that job with your usual rules. | Eve can't check pay, hours or sponsorship in a LinkedIn post. Paste the employer's application link from the post, not the post link. No link? Add the job description. Eve checks that job with your usual rules. |
| `rowHelp` | C-HP-ROW-HELP | Paste the employer's application link from this post. Eve doesn't open the post. | Paste the employer's application link from this post, or add the job description. Eve doesn't open the post. |
| `linkedInWarning` | C-HP-LI-WARN | Eve can't read LinkedIn, so this link will be saved as not supported. Paste the employer's application link if the post has one. | Eve can't read LinkedIn, so this link will be saved as not supported. Paste the employer's application link if the post has one, or add the job description. |

`hint`, `hintLink` (C-HP-HINT must not be shortened), `linkedInSend` and `checkUrlLabel` do not change. The Home / Job Postings "Add a job link" copy and the `C-LINK-*`, `C-VAL-LINK-*` strings are unchanged.

### Launch copy

**Not in scope.**

### Accessibility text

- `paste.description.count.sr` (C-PD-7) is the counter's accessible text; the visible `{count} / {max}` is `aria-hidden`.
- The description textarea's accessible name is C-PD-4 "Job description"; "Optional" (C-PD-3) is part of the label text, not a separate name.
- C-PD-35 "Go to that Application" is already descriptive out of context.
- Badges "Pasted" and "Pasted, manual only" are text, so no extra label.

### Conflicts

None open. Resolved in r1: placement of C-PD-25b, C-PD-27, C-PD-28, C-PD-33 (design-spec.r1); the `stored` ambiguity (contract v1.27.0 adds `stored_lookup_failed` and `attached`). Gherkin names messages by meaning only, so there is no verbatim text to reconcile. C-PD-42 is 8 words ("by itself") against the spec's 9-word wording.

### TL;DR for downstream agents

Frontend: this file is the source of text; slot IDs and dotted keys are authoritative. 40 slots, no visible change from r0. Map result lines by the contract's `descriptionOutcome` and `waitingReason` (see Changes in r1). The contract exports C-PD-21 to 25b, 27 and 28 byte for byte; field errors come back as 422 with `fieldErrors`. Four existing Hiring strings in `hiring-copy.ts` get one added clause each (table above); update their tests. C-PD-26 is only the `{action}` for the existing C-ERR-2 toast. QA: assert exact strings with placeholders substituted (`{min}`=200, `{max}`=30,000 grouped).
