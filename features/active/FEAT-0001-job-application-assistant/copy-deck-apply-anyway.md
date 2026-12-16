# EPIC-0001 copy deck: Apply anyway, bounds and consent

Specs only. Copywriter. Fills every `C-AA-*` slot of `design-spec-apply-anyway.md` r1: 41 IDs, 40 filled, `C-AA-33` reserved by the Designer. Inputs: `prd-apply-anyway.md` (AA-1.1 to AA-7.6), `gherkin/apply-anyway.feature` (quoted text is verbatim), `design-spec.r4.md` copy catalogue (`C-SKIP-*`, `C-DOC-5`, `C-DOC-11`, `C-ERR-2`, `C-SAMPLE-3`, `C-SAMPLE-10`), EPIC-0004 `C-JC-SKIP-WEAK`, EPIC-0006 `api.error.posting_hidden`, `apps/web/src/entities/application/model/copy.ts`, `apps/api/src/notification/email-content.ts`, `DESIGN.md`. The voice is Eve's existing voice. This deck adds nothing to it.

Conventions:

- `{date}` is `formatWatDate` of a WAT calendar date, for example "29 Oct 2026". Never convert it through the browser time zone.
- `{role}`, `{company}`, `{prerequisite}` are untrusted text from a posting. The web renders them as text. Emails pass them through the existing `untrusted()` helper in both parts.
- `{cap}` is the backend `DAILY_CAP` (5). The web may hard-code 5 only if it already does elsewhere; otherwise use the no-cap form of `C-AA-5`.
- `{reason}` is a short form from the reason mapping table below. It starts lower case and is never sentence-initial in any template here.
- Straight quotes and apostrophes. No em dashes, no exclamation marks, no "please".

### Voice and tone

Eve talks to one Candidate about their own Applications. It says what happened and what happens next, then stops.

| Adjective | Do | Don't |
|---|---|---|
| Plain | "Eve may send this Application automatically." | "Your Application may be eligible for automated processing." |
| Exact | "Chosen on 29 Oct 2026 despite weak core Match" | "You overrode this a while ago" |
| Calm | "It already left the queue, so it can't be removed." | "Error! Removal failed!" |

Rules carried from r4 and `copy.ts`:

- `CONTEXT.md` nouns keep their capitals: Application, Job Posting, Candidate, Activation Gate, Uncertain Submission, Blocked Application. "posting" alone is lower case.
- Sentence case. Contractions are fine.
- A refusal never names another Candidate, another posting, or how a rule is computed. It says what didn't happen and what to do next.
- "Nothing changed." closes every refusal where the API changed nothing, as in `C-ERR-2`.

Tone by context:

- **Success** (override recorded, removed from queue): a fact. No "Done", no praise. The new badge already shows the result, so the override gets no toast at all.
- **Error** (409, network): cause, then the next action. Never blame the Candidate for a stale page.
- **Empty**: none added.
- **Consequential confirmation** (override dialog, remove dialog): state the consequence in the Candidate's terms, one fact per line. Neither dialog is destructive, so neither uses "permanently", "delete" or red wording.

### Glossary

| Term | Use | Avoid | Notes |
|---|---|---|---|
| Override | "Override" (badge, fact label, email marker) | exception, bypass, force | PRD AA-4.4 fixes the word. Noun only in UI labels |
| override (verb) | "You're overriding this reason:" | ignore, skip past | Only in the dialog lead-in |
| apply anyway | "Apply to this posting anyway?" | force apply, apply regardless | The dialog title. The button keeps "Prepare documents anyway" because that is what it does now |
| reason | "Reason", "the reason above" | rule internals, score, threshold | What the posting shows: the `C-SKIP-*` or `C-JC-SKIP-WEAK` line |
| decision | "the posting's decision" | status, verdict, evaluation | Status plus reason, as the PRD uses it |
| daily cap | "daily cap" | daily limit, quota | Same word as `C-QUEUE-1` and the daily summary |
| send automatically | "Eve may send", "won't send it automatically" | submit (in dialog body), process | "Submit" stays for result lines (`C-AA-36`, matching `C-SAMPLE-3`) |
| automatic queue | "the automatic queue", "Remove from queue" | schedule, pipeline | Same as `C-QUEUE-1` |
| documents ready | "Prepared for you" (`C-DOC-5`) | draft, unqueued | The badge after a removal or drop |
| kept | "its documents are kept" | saved, preserved, retained | Removal and drops delete nothing |
| hidden | "hidden from your board" | filtered, suppressed | Same as `api.error.posting_hidden` |
| ranked | "isn't ranked any more", "now ranked" | scored, qualified (for rank) | Only where the PRD condition is "ranked" |

### Reason mapping (`{reason}` values)

One table drives the dialog quote, the Override fact (`C-AA-17`), and the email fact line (`C-AA-32`). The dialog quote is the posting's full reason line, unchanged. Every other place uses the short form, which reuses the existing `C-SKIP-*` daily-summary short forms. The short forms carry no percentages, so the stored decision is enough to render them and the daily email keeps "weak core Match" (EPIC-0004 AC 5.9).

| Stored decision | Dialog quote (full line, existing) | `{reason}` short form (B3, E1, E2) | Source |
|---|---|---|---|
| `skipped`, `weak_core_match`, Match counts known | "Skipped: core Match {p}% is below your {t}%." | weak core Match | `C-JC-SKIP-WEAK`; short form `C-SKIP-4` |
| `skipped`, `weak_core_match`, Match null | "Skipped: core Match isn't strong enough." | weak core Match | `C-SKIP-4` |
| `skipped`, `uncovered_mandatory_prerequisite`, detail `{prerequisite}` | "Skipped: uncovered mandatory prerequisite "{prerequisite}"." | uncovered mandatory prerequisite "{prerequisite}" | `C-SKIP-2`; short form `C-AA-19` |
| `skipped`, `no_core_responsibilities` | "Skipped: no core responsibilities found in the posting, so the Match can't be checked." | no core responsibilities found | `C-SKIP-4a` |
| `excluded`, violated rules exactly {industry} | "Excluded: violated industry rule." | violated industry rule | `C-SKIP-1` with `{rule}` = industry |
| Legacy override, no stored decision | none (never offered) | none: use `C-AA-18` | AA-2.7 |

The daily summary's dropped-override reason is `C-AA-35`, not a row above. A closed posting keeps the `C-SKIP-7` short form "posting closed" for non-override drops.

### Copy deck

| Key (slot ID) | Deck key | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|---|
| C-AA-1 | `posting.anyway.button` | B1 posting header | show rule met | Prepare documents anyway | 24 | AA-1.1, AA-4.1 (verbatim) | Reuses `applicationCopy.prepareAnyway` |
| C-AA-2 | `posting.anyway.button.name` | B1 | accessible name | Prepare documents anyway for {role} at {company} | 24 + vars | AA-4.1 | Reuses `prepareAnywayFor`. Starts with the visible label (WCAG 2.5.3). Without both vars, no aria-label |
| C-AA-3 | `posting.anyway.dialog.title` | B2 | always | Apply to this posting anyway? | 30 | AA-4.1 | Covers skipped and excluded. Bricolage title |
| C-AA-4 | `posting.anyway.dialog.reasonLead` | B2 | always, above the quote | You're overriding this reason: | 31 | AA-4.1 | The quote that follows is the full line from the mapping table, rendered from the dialog's snapshot |
| C-AA-50 (D-A18) | `posting.anyway.dialog.documentsOnlyTitle` | B2 | a location override | Prepare documents without sending? | 41 | Gherkin "A location exclusion is overridable for a manual application only" | D-A18. Replaces `C-AA-3` in this case only |
| C-AA-51 (D-A18) | `posting.anyway.dialog.documentsOnlyBound` | B2, `ShieldCheck` | a location override | Eve prepares both documents and you apply on the employer's site. Nothing is queued, and nothing counts toward the daily cap. | 132 | same scenario | D-A18. Replaces `C-AA-5` and `C-AA-6`: there is no automatic send to bound |
| C-AA-52 (D-A18) | `posting.anyway.dialog.documentsOnlyConfirm` | B2 | a location override | Prepare documents | 17 | same scenario | D-A18. Replaces `C-AA-7`. The action label stays `C-AA-1` |
| C-AA-5 | `posting.anyway.dialog.autoSend` | B2, `CalendarClock` | always | Eve may send this Application automatically. It counts toward the daily cap of {cap} automatic submissions. | 110 | AA-4.1 | 16 words. No-cap form: "Eve may send this Application automatically. It counts toward the daily cap like any other." |
| C-AA-6 | `posting.anyway.dialog.bound` | B2, `ShieldCheck` | always | This covers only the reason above. If the posting's decision changes, Eve won't send it automatically. | 105 | AA-4.1, AA-2.3 | 16 words |
| C-AA-7 | `posting.anyway.dialog.confirm` | B2 | always | Prepare anyway | 14 | AA-4.1 | Default (cobalt) variant |
| C-AA-8 | `posting.anyway.dialog.pending` | B2 | request in flight | Preparing… | 10 | AA-4.2 | `{Verb}ing…` pattern. Single ellipsis character |
| C-AA-9 | `api.error.override_decision_changed` | B1 refusal panel; contract message | 409 decision changed | This posting's decision changed after you opened the dialog, so your override wasn't recorded. Review its new reason, then try again. | 135 | AA-2.1, AA-4.2, AA-7.2 | Contract byte for byte. 21 words. True for a new or an existing Application: nothing is created or changed. Names no rule and no old or new value |
| C-AA-10 | `api.error.override_not_allowed` | B1 refusal panel; contract message | 409 not overridable | This posting's reason can't be overridden. Nothing changed. | 60 | AA-1.3, AA-7.2 | Contract byte for byte. Differs from `application_not_eligible`. Does not list which rules can be overridden |
| C-AA-11 | `api.error.override_application_state` | B1 refusal panel; contract message | 409 existing Application state | The Application for this requisition is past the point where you can record an override. Nothing changed. Open it from Applications. | 135 | AA-6.3, AA-7.2 | Contract byte for byte. 22 words. Does not name the state, so it reads the same for a sample, a submission or deleted details |
| C-AA-12 | `api.error.override_acknowledgement_missing` | B1 refusal panel; contract message | 409 missing acknowledgement | Confirm the override in its dialog first. Nothing changed. Reload the page and try again. | 90 | AA-2.1, AA-7.2 | Contract byte for byte. 15 words |
| C-AA-13 | `posting.anyway.actionPhrase` | `C-ERR-2` `{action}` | network or 5xx | prepare the Application | 23 | AA-4.2 | Renders "Couldn't prepare the Application. Nothing changed. Try again." Inline in the dialog, `role="alert"` |
| C-AA-14 | `application.override.becameRanked` | info toast on detail | response `override` null | This posting is now ranked, so Eve prepared it normally. No override was recorded. | 85 | AA-2.1, AA-1.6 | 14 words |
| C-AA-15 | `application.override.badge` | Badge, detail and three lists | override recorded | Override | 8 | AA-4.4 (verbatim) | `Signature` icon `aria-hidden` |
| C-AA-16 | `application.override.label` | B3 `dt` | override recorded | Override | 8 | AA-4.4 | Same word as the badge on purpose |
| C-AA-17 | `application.override.value` | B3 `dd` | stored decision | Chosen on {date} despite {reason} | 26 + vars | AA-4.4 | `{reason}` from the mapping table. Example: "Chosen on 29 Oct 2026 despite uncovered mandatory prerequisite "Active security clearance"". Date in `<time>`. No final period, like other `dd` values |
| C-AA-18 | `application.override.legacyValue` | B3 `dd` | legacy, no stored decision | Chosen on {date}. The reason wasn't recorded. | 42 + var | AA-2.7 | |
| C-AA-19 | `override.reason.uncovered` | `{reason}` in B3, E1, E2 | `uncovered_mandatory_prerequisite` | uncovered mandatory prerequisite "{prerequisite}" | 35 + var | AA-4.4, AA-4.6 | Straight quotes. Wraps anywhere |
| C-AA-20 | `application.override.inactive.title` | B3 alert | AA-4.5 r1 conditions | This override no longer applies | 31 | AA-4.5 | |
| C-AA-21 | `application.override.inactive.body` | B3 alert | `notAppliesReason` = `decision_changed`, or null (fallback) | The posting's decision changed after you chose this, so Eve won't send it automatically. Decide again from the posting. | 120 | AA-4.3, AA-4.5 | 19 words |
| C-AA-22 | `application.override.inactive.link` | B3 alert link | any reason | Open the posting | 16 | AA-4.5 | Links to `/postings/:id` |
| C-AA-23 | `application.queue.remove.button` | B3 | `queued`, details exist | Remove from queue | 17 | AA-5.1 (verbatim) | Outline, `ListX` |
| C-AA-24 | `application.queue.remove.name` | B3 | accessible name | Remove from queue for {role} at {company} | 22 + vars | AA-5.1 | Starts with the visible label. Without both vars, no aria-label |
| C-AA-25 | `application.queue.remove.dialog.title` | B4 | always | Remove from the automatic queue? | 32 | AA-5 | |
| C-AA-26 | `application.queue.remove.dialog.body` | B4 | always | Eve won't send this Application automatically. Its documents, answers and any override are kept. You can't queue it again in Eve, but you can still apply on the employer's site. | 180 | AA-5.2, AA-5.5 | 30 words, at the Designer's budget |
| C-AA-27 | `application.queue.remove.dialog.confirm` | B4 | always | Remove from queue | 17 | AA-5 | Default variant, not destructive |
| C-AA-28 | `application.queue.remove.dialog.pending` | B4 | request in flight | Removing… | 9 | AA-5 | |
| C-AA-29 | `application.queue.remove.success` | success toast | 200, also on repeat | Removed from the queue. Nothing was sent, and its documents are kept. | 70 | AA-5.2 | 12 words. Shown once |
| C-AA-30 | `application.queue.remove.conflict` | error toast | 409 `application_state_conflict` | It already left the queue, so it can't be removed. Its status shows where it is now. | 85 | AA-5.3 | 17 words. No action button, so standard error duration |
| C-AA-31 | `application.queue.remove.actionPhrase` | `C-ERR-2` `{action}` | network or 5xx | remove it from the queue | 24 | AA-5 | Renders "Couldn't remove it from the queue. Nothing changed. Try again." |
| C-AA-32 | `email.override.fact` | E1 after "Sent:", E2 after "Reason:" | stored decision exists | Override: you chose to apply despite {reason} | 38 + var | AA-4.6 | Plain text, identical in HTML and text parts. Example: "Override: you chose to apply despite weak core Match" |
| C-AA-33 | — | — | — | Reserved, not used | — | — | E1 and E2 can't be sent for a legacy override (AA-2.7) |
| C-AA-34 | `email.summary.overrideMarker` | E3 Submitted, Uncertain, Failures, Skipped lines | override recorded | " [Override]" | 11 | AA-4.6 | One leading space is part of the marker. Brackets read cleanly after a line ending in ")" or ".". Example: "Senior Frontend Engineer at Acme Payments (R-4312) [Override]" |
| C-AA-35 | `email.summary.skip.overrideDropped` | E3 Skipped reason | queued override dropped at a check | posting no longer matches your override | 39 | AA-4.6, AA-2.4 | Never "posting closed". Renders "Frontend Engineer at Lucky Odds Ltd: posting no longer matches your override [Override]" |
| C-AA-36 | `sample.result.notRanked` | Sample review result | approve, not ranked, not excluded | Not submitted. This Job Posting isn't ranked any more, so nothing was sent. | 75 | AA-3.2 | Same form as `C-SAMPLE-3`. `C-SAMPLE-10` follows |
| C-AA-37 | `api.error.sample_not_allowed` | API message | 409 on make sample | An Application with an override, or for a Job Posting that isn't ranked, can't be an Activation Gate sample. Nothing changed. | 125 | AA-3.1 | Contract byte for byte. 21 words |
| C-AA-38 | `application.override.inactive.body.hidden` | B3 alert | `notAppliesReason` = `hidden` | The posting is now hidden from your board, so Eve won't send this Application automatically. | 95 | AA-4.3, AA-4.5 | 15 words. No "decide again": the button isn't offered on a hidden posting (AA-1.2) |
| C-AA-39 | `application.override.inactive.body.legacy` | B3 alert | `notAppliesReason` = `legacy_no_decision` | You chose this before Eve recorded reasons, so Eve won't send it automatically. Decide again from the posting to confirm the current reason. | 140 | AA-2.7, AA-4.5 | 24 words |
| C-AA-40 | `application.dropped.closed` | B3a drop line | drop reason closed | Left the automatic queue on {date} because the posting closed. Nothing was sent, and its documents are kept. | 100 + var | AA-2.5 | 18 words. No-date form: "Left the automatic queue because the posting closed. Nothing was sent, and its documents are kept." Not `C-SKIP-7` |
| C-AA-41 | `application.dropped.notSubmittable` | B3a drop line | any other drop reason | Left the automatic queue on {date} because the posting no longer qualifies. Nothing was sent, and its documents are kept. | 115 + var | AA-2.5 | 20 words. No-date form: "Left the automatic queue because the posting no longer qualifies. Nothing was sent, and its documents are kept." Names no ranking internals, offers no re-queue |

Reused unchanged (not re-keyed): "Cancel"; `C-DOC-11` "Prepare documents"; `C-DOC-5` "Prepared for you"; `C-ERR-2` "Couldn't {action}. Nothing changed. Try again."; `api.error.posting_hidden` "This Job Posting is hidden from your board. Eve won't start a new Application or sample from it. Reload the page to see why."; `application_not_eligible` "This Job Posting is still being checked or couldn't be checked, so it can't become an Application yet."; `C-SKIP-1`, `C-SKIP-2`, `C-SKIP-4`, `C-SKIP-4a`, `C-SKIP-7`, `C-JC-SKIP-WEAK`, `C-SAMPLE-3`, `C-SAMPLE-3a`, `C-SAMPLE-10`.

#### Email examples (text part)

E1 facts block:

```
Sent: Automatically
Override: you chose to apply despite no core responsibilities found
```

E2 facts block:

```
Reason: Missing Approved Answer
Override: you chose to apply despite violated industry rule
```

E3 lines:

```
Senior Frontend Engineer at Acme Payments (R-4312) [Override]
Frontend Engineer at Lucky Odds Ltd, submitted 10:04. No confirmation seen; it won't be retried. [Override]
Frontend Lead at Initech: Missing Approved Answer [Override]
Mobile Engineer at Globex: weak core Match [Override]
Frontend Engineer at Lucky Odds Ltd: posting no longer matches your override [Override]
```

### Launch copy

**Not in scope.**

### Accessibility text

| Element | Text | Notes |
|---|---|---|
| "Prepare documents anyway" button | `C-AA-2` | Visible label first |
| Override dialog | `aria-labelledby` → `C-AA-3`; `aria-describedby` → body (`C-AA-4`, quote, `C-AA-5`, `C-AA-6`) | Icons `aria-hidden` |
| Confirm while pending | `C-AA-8`, `aria-busy="true"`, `aria-disabled="true"` | |
| Dialog network error | `C-ERR-2` + `C-AA-13`, `role="alert"` | |
| Refusal panel | `C-AA-9` to `C-AA-12`, `posting_hidden` or `application_not_eligible`, `role="alert"` | Title only |
| Override badge | "Override" as plain text | `Signature` icon `aria-hidden`. No tooltip |
| No-longer-applies alert | Title then body in reading order, link text `C-AA-22` | No live role |
| Drop line | `C-AA-40` / `C-AA-41`, date in `<time datetime>` | `Info` icon `aria-hidden`, no live role |
| "Remove from queue" button | `C-AA-24` | |
| Remove dialog | `aria-labelledby` → `C-AA-25`; `aria-describedby` → `C-AA-26` | |
| Remove pending | `C-AA-28`, `aria-busy="true"` | |

### Conflicts

**None.** Every Gherkin quote in `apply-anyway.feature` that this deck covers is used verbatim: "Prepare documents anyway", "Override", "Remove from queue", the four dialog reason lines, the `posting_hidden` and `application_not_eligible` messages, and the generic toast "Couldn't prepare the Application. Nothing changed. Try again." (`C-ERR-2` with `C-AA-13`). The Gherkin cites `C-AA-9` to `C-AA-12`, `C-AA-14`, `C-AA-20` to `C-AA-37` by key, so the deck text needs no Gherkin edit. Two notes for the parallel writers, not blockers:

- Backend: `C-AA-9` to `C-AA-12` and `C-AA-37` are contract messages. Copy them byte for byte, including the straight apostrophes.
- Gherkin outline AA-4.6 expects the E1/E2 reason "C-AA-19 with "Active security clearance"". `C-AA-32` renders it as `Override: you chose to apply despite uncovered mandatory prerequisite "Active security clearance"`.

### TL;DR for downstream agents

The deck is `epics/active/EPIC-0001-job-application-assistant/copy-deck-apply-anyway.md`. The keys are authoritative: Frontend and Backend reference `C-AA-*` and the deck keys, not the prose. Backend copies `C-AA-9` to `C-AA-12` and `C-AA-37` into the contract byte for byte. `{reason}` always comes from the reason mapping table. The dialog quotes the posting's full reason line. The Override fact and the emails use the short form. `C-AA-34` includes its leading space and is appended at the end of each daily-summary line. All email strings are plain text and must match in the HTML and text parts, with untrusted values escaped. No string is pending a Gherkin decision. QA can assert every row as written. No blockers.
