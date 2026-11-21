# FEAT-0017 copy deck: Job added skills

Copywriter. Fills every `C-AF-*` slot of `design-spec.r1.md` (89 IDs; `C-AF-8` is reserved and renders no string). Inputs: `design-spec.r1.md` (with OD-16), `run-brief.md` (OD-1 to OD-19), `prd.r1.md`, `gherkin/` (quoted text reused verbatim), `CONTEXT.md`, and the house voice of FEAT-0009 and FEAT-0014 copy decks and `application-record/`.

Conventions: straight quotes and apostrophes, British spelling, sentence case, no em dashes, no exclamation marks, no emoji. Placeholders: `{n}`, `{m}` counts; `{term}` the posting term as worded; `{terms}` comma-joined terms; `{role}` the role label; `{fact}` the added fact text; `{version}` a Career Profile version number. Slots with a plural or mode have one row each, keyed `C-AF-n.variant`. "Count / limit" is characters of the template as written (placeholders count as written), then words against the Designer's word budget; "fixed" strings are reused exactly and have no budget.

## Voice and tone

| Adjective | Do | Don't |
|---|---|---|
| Plain | "Things you have really done, for this job only." | "Leverage your hidden expertise to boost your match." |
| Exact | "That is 342 characters. The limit is 300." | "Your text is a bit too long." |
| Calm | "Eve couldn't save that. Nothing you entered was lost. Try again." | "Error! Save failed." |

Tone by context:

- **Success**: a fact in the fewest words ("Fact saved."). No praise, no toast. The row moving is the feedback.
- **Error**: cause first, then the next action, Eve as the actor. The Candidate is never the subject of a failure.
- **Empty**: say why it is empty and the fastest way to fill it.
- **Destructive**: Remove has no dialog (PRD 4.1), so the note beside it says what Remove does not do (C-AF-37).
- **Truth**: every string says "done", "used" or "have". Never "learn", "familiar", "exposure", "currently studying" (OD-2). The only place "learn" appears is the Affirmation's negation (C-AF-3), which the PRD fixes.

## Glossary

| Term | Use | Avoid | Notes |
|---|---|---|---|
| added fact | "fact", "added facts", "Added for this job" | skill-only fact, one-liner, Application-scoped, extra skill, custom skill, learning goal | "added fact" is a domain term; in the UI say "fact" |
| skill-only fact | "skill only" (label), "skill", "term" | skill-only fact, tick fact | Fixed label C-AF-22 |
| one-liner | "sentence" | one-liner, bullet fact | Candidate writes a sentence; documents may turn it into a bullet |
| gap term | "term", "Not in your profile" | gap term, gap, missing keyword | Fixed heading C-AF-1 |
| Affirmation | the checkbox text of C-AF-3; "say you have done this" | confirm, certify, attest | The text is the control; do not name it "Affirmation" in the UI |
| Career Profile | "Career Profile" | resume, CV, master profile | Capitalised |
| documents | "documents" | resume and letter, files, drafts | The pair Eve writes |
| stale | "changed after these documents were written" | stale, outdated, out of sync | "stale" is internal |
| Frozen Application | "locked" | frozen, immutable, read-only | Shown with the Lock icon |
| lift | "Strong match with your added facts" | lifted, boosted, upgraded | Panel title C-AF-62 |
| Eve | the actor of writing and submitting | the system, the app, the AI | Never "AI", "model", "validator" |

## Copy deck

| Key (slot ID) | Screen/Component | State | Copy | Count / limit | spec ID | Notes |
|---|---|---|---|---|---|---|
| `C-AF-1` | ATS card, group heading | Editable, Frozen | Not in your profile | 19 / fixed | AC 1.1 | Existing label. Code appends the count: "Not in your profile · 12". |
| `C-AF-2` | ATS card, under heading | Editable | Tick the ones you have used. | 28 chars, 6 words / 8 words | AC 1.1, 3.1 | Plain instruction. "used" is the Candidate's word for the Affirmation. |
| `C-AF-3` | ATS card affirmation; form checkbox label; muted text in edit and add-a-sentence forms | Editable | I have done this in real work, a project or study. It is not something I plan to learn. | 87 chars, 19 words / 22 words | AC 3.1 | Meaning fixed by PRD 3.1; this is the PRD's own wording. Same string everywhere (OD-2). |
| `C-AF-4.one` | ATS card save bar button | One term ticked | Add {n} skill to this job | 25 chars, 6 words / 5 words OVER | AC 1.2 | See BLOCKER[designer] on word count. Fallback if the Designer holds 5 words: "Add {n} skill". |
| `C-AF-4.other` | ATS card save bar button | Two or more ticked | Add {n} skills to this job | 26 chars, 6 words / 5 words OVER | AC 1.2 | `{n}` is a number. Pending label is C-AF-47. |
| `C-AF-5` | ATS card save bar ghost button | Something ticked | Clear ticks | 11 chars, 2 words / 2 words | none | Clears local ticks only. Nothing is stored. |
| `C-AF-6` | Under each ticked row; form checkbox | Editable, unticked | Also add to my Career Profile (needs your approval) | 51 / fixed | AC 6.1 | Exact string from the slot. Unticked by default. |
| `C-AF-7` | Accessible description of the per-row profile checkbox (r2, design review [6b]) | Ticked row | {term} | the term only | AC 6.1 | Name is the visible label C-AF-6 exactly (WCAG 2.5.3); the term is the description. Was "Also add {term} to my Career Profile", which omitted the visible label. |
| `C-AF-8` | Reserved | n/a | (not rendered) | n/a | none | Reserved by the Designer. No string. |
| `C-AF-9` | Gap list, all terms added | Editable | Every missing term is added for this job. | 41 chars, 8 words / 10 words | AC 1.3 | Replaces the list when no gap term is left. |
| `C-AF-10` | ATS card, last line | Facts added | Added for this job: {terms} | 27 / none (1 line) | AC 1.3 | `{terms}` comma-joined, first 5. One line. With more than 5, C-AF-11 follows the list. |
| `C-AF-11` | ATS card, last line, overflow | More than 5 added | and {n} more | 12 chars, 3 words / 4 words | none | Appended after `{terms}`: "Added for this job: Figma, CI/CD, a, b, c and 2 more". |
| `C-AF-12` | ATS card, link to #added-facts | Facts added | Manage added facts | 18 chars, 3 words / 4 words | none | Link, with a decorative arrow icon. Moves focus to the section heading. |
| `C-AF-13` | ATS card, Frozen | Frozen | Terms can't be ticked: this Application is locked. | 50 chars, 8 words / 12 words | AC 4.2 | "locked" covers submitted, marked complete and Uncertain Submission. Pairs with the Lock icon. |
| `C-AF-14` | ATS card, busy | Documents generating | Wait for the documents to finish, then tick terms. | 50 chars, 9 words / 12 words | AC 4.4 | Also used for the Designer's `C-AF-14b` busy variant. Static line. |
| `C-AF-15` | ATS card, under the score | Stale | This score is from before your added facts. | 43 chars, 8 words / 12 words | AC 1.3 | Shown only while documents are stale. |
| `C-AF-16` | Section heading (h2) | All | Added for this job | 18 / fixed | AC 1.3 | Fixed. `id="added-facts"`. |
| `C-AF-17` | Section description | All | Things you have really done, for this job only. | 47 chars, 9 words / 25 words | OD-1, OD-2 | "really done" keeps the no-aspiration line in view. |
| `C-AF-18` | Section header action | Editable | Add a fact | 10 / fixed | AC 2.2 | Fixed. |
| `C-AF-19` | Under the description | All | {n} of 10 sentences | 19 / none (1 line) | AC 1.7 | Tabular figures. Counts sentences only, not skill-only facts. "1 of 10 sentences" reads correctly, so one key. |
| `C-AF-20` | Empty state | No facts, gap list exists | Nothing added yet. Tick terms on the score card, or add a fact. | 63 chars, 13 words / 18 words | AC 1.5 | Two ways in, in order of speed. |
| `C-AF-21` | Empty state | No facts, no ATS result | Terms from the posting appear after Eve writes the documents. You can add a fact now. | 85 chars, 16 words / 22 words | AC 1.5, OD-14 | Says why the list is absent and what works anyway. |
| `C-AF-22` | Row meta, kind label | skill-only fact | skill only | 10 / fixed | AC 1.3 | Fixed, lowercase, exactly as the Gherkin asserts. Rendered after the Tag icon. |
| `C-AF-23` | Row meta, kind label | one-liner fact | sentence | 8 chars, 1 words / 2 words | AC 2.1 | Lowercase to match C-AF-22. Rendered after the TextQuote icon. |
| `C-AF-24` | Row meta, role | one-liner fact | at {role} | 9 / none (1 line) | AC 2.1 | In this slot `{role}` is "{title}, {employer}" (comma, not "at"), so the row reads "at Frontend Engineer, Acme Ltd". The select option (C-AF-42) keeps "{title} at {employer}". |
| `C-AF-25` | Row meta, posting term | Fact tied to a gap term | Posting term: {term} | 20 chars, 3 words / 4 words | AC 1.2 | Hidden for free-entry facts. |
| `C-AF-26` | Row meta, usage | Cited in current documents | Used in the documents | 21 chars, 4 words / 5 words | AC 5.10 | Plain. |
| `C-AF-27` | Row meta, usage | Not cited | Not used in the documents yet | 29 chars, 6 words / 7 words | AC 5.10 | Not a warning. "yet" is honest: a fact may never be cited. |
| `C-AF-28.approved` | Row meta, profile marker | Saved to profile, approved | also in Career Profile version {n} | 34 / fixed | AC 6.5 | Fixed. Lowercase after the meta separator. |
| `C-AF-28.draft` | Row meta, profile marker | Saved to profile, draft | also in your Career Profile draft | 33 chars, 6 words / 6 words | AC 6.5 | Same position. |
| `C-AF-29` | Row note | Profile draft full | Saved to this job only: your Career Profile draft is full. | 58 / fixed | AC 6.3 | Fixed by the PRD. |
| `C-AF-30` | Row note | Already in the Career Profile | Already in your Career Profile. | 31 chars, 5 words / 8 words | AC 6.4 | The fact is still added to this job. |
| `C-AF-31` | Row action | Editable, one-liner | Edit | 4 chars, 1 words / 1 words | AC 4.1 | Accessible name: "Edit, {fact}" (see Accessibility text). |
| `C-AF-32` | Row action | Editable, skill-only | Add a sentence | 14 chars, 3 words / 3 words | AC 1.4 | Accessible name adds "about {term}". |
| `C-AF-33` | Row action | Editable | Remove | 6 chars, 1 words / 1 words | AC 4.1 | No confirmation. Accessible name adds the fact. |
| `C-AF-34` | Section line | Frozen | Added facts are locked: this Application was submitted or marked complete. | 74 chars, 11 words / 14 words | AC 4.2 | Also shown for an Uncertain Submission (submitted, outcome unknown). Pairs with the Lock icon. |
| `C-AF-35` | Section line | Documents generating | Wait until the documents finish, then change facts. | 51 chars, 8 words / 12 words | AC 4.4 | Static; the live region does not repeat it. |
| `C-AF-36` | Under the list | Facts present and Outreach shown | Texts you copy to send are written from your Career Profile only. | 65 / fixed | AC 8.2 | Exact string from the PRD and the Gherkin. |
| `C-AF-37` | Under Remove | Fact also saved to the profile | Removing it here doesn't remove it from your Career Profile. | 60 chars, 10 words / 12 words | AC 6.6 | Always visible, never a tooltip. |
| `C-AF-38.add` | Form title | Add a fact | Add a fact | 10 chars, 3 words / 3 words | AC 2.2 | Same words as C-AF-18, on purpose. |
| `C-AF-38b` | Form title | Add a sentence | Add a sentence | 14 chars, 3 words / 3 words | AC 1.4 | Keyed `form.title.addSentence`. |
| `C-AF-38c` | Form title | Edit | Edit sentence | 13 chars, 2 words / 3 words | AC 4.1 | Keyed `form.title.edit`. |
| `C-AF-39` | Form label | All modes | What you did | 12 chars, 3 words / 3 words | AC 2.1 | Label of the textarea. |
| `C-AF-40` | Under the field | Add, add a sentence, edit | Say what you did and, if you can, with what and where. For example: Set up GitHub Actions CI/CD at Acme. | 104 chars, 21 words / 25 words | AC 2.6 | Exactly one example, as the Gherkin asserts. |
| `C-AF-41` | Under the field | Opened from the blocked alert | The documents mentioned {term}. If you have done this, say what you did. | 72 / fixed | AC 2.7 | Fixed by the PRD. The term is never inserted as text. |
| `C-AF-42` | Form label | Roles available | Role | 4 chars, 1 words / 1 words | AC 2.1 | Label of the select. |
| `C-AF-43` | Replaces the form | No role in the Career Profile | Add a role to your Career Profile first. Sentences print under a role. Ticking terms still works. | 97 chars, 17 words / 25 words | AC 2.4 | Link label "Go to Career Profile" (3 words), target `/profile`. |
| `C-AF-44` | Blocked alert button | unsupported_terms, Editable, a term listed | Add a fact about {term} | 23 / fixed | AC 2.7 | Fixed. The first listed term. |
| `C-AF-45` | Blocked alert button | unsupported_terms, no term listed | Add a fact | 10 chars, 3 words / 3 words | AC 2.7 | Same as C-AF-18. |
| `C-AF-46` | Select placeholder | More than one role | Choose a role | 13 chars, 3 words / 3 words | AC 2.1 | Disabled first option. |
| `C-AF-47.save` | Form button | Add, add a sentence | Add fact | 8 chars, 2 words / 2 words | none | Outline. |
| `C-AF-47.saving` | Form and tick-save pending label | Pending | Adding… | 7 chars, 1 words / 2 words | none | Also the tick save bar's pending label. `aria-disabled`, not `disabled`. |
| `C-AF-47.cancel` | Form button | All modes | Cancel | 6 chars, 1 words / 2 words | none | Ghost. |
| `C-AF-47.edit` | Form button | Edit | Save | 4 chars, 1 words / 2 words | none | Edit variant. |
| `C-AF-47.editing` | Form button pending | Edit, pending | Saving… | 7 chars, 1 words / 2 words | none | Edit variant. |
| `C-AF-48` | Under the field | Once typed | {n} of 300 | 10 / none (1 line) | AC 2.5 | Numbers and "of" only. Never coloured. |
| `C-AF-49` | Chip above the field | Add a sentence | About {term} | 12 chars, 2 words / 4 words | AC 1.4 | Shows the term being written about. |
| `C-AF-50` | Field error | Text empty | Write a sentence about what you did. | 36 chars, 7 words / 14 words | AC 2.5 | Cause plus action. |
| `C-AF-51` | List error above the save bar | Ticked term no longer a gap | That term is not in this job's list. The list is refreshed. | 59 chars, 12 words / 14 words | AC 1.2 | Reuses the Gherkin placeholder as its first sentence. `{term}` is not used: the term is unticked in the refreshed list. |
| `C-AF-52` | List error | Ceiling of 40 skills | You can add up to 40 skills for one job. | 40 chars, 10 words / 14 words | AC 1.7 | Same pattern as C-AF-55. Action implied: untick some. |
| `C-AF-53` | Field error | Text states a plan or aspiration | Write only what you have done. | 30 / fixed | AC 3.3 | Fixed. Never lists the trigger words. |
| `C-AF-54` | Field error | Tied sentence does not name its term | Say what you did with {term}. | 29 / fixed | AC 2.3 | Fixed. |
| `C-AF-55` | Form and count line | Ten sentences added | You can add up to 10 sentences for one job. | 43 chars, 10 words / 14 words | AC 1.7 | Gherkin placeholder kept verbatim. |
| `C-AF-56` | Field error | Over 300 characters | That is {n} characters. The limit is 300. | 41 chars, 8 words / 12 words | AC 2.5 | Count in the message; the text is kept for correction. |
| `C-AF-57` | Inline alert | Changed elsewhere | This job's facts changed elsewhere. The list is refreshed. Check it, then save again. | 85 chars, 14 words / 20 words | AC 4.5 | Typed text is kept. |
| `C-AF-58` | Inline alert, with a Try again button | Network or server failure (ticks, add, edit, remove, confirm) | Eve couldn't save that. Nothing you entered was lost. Try again. | 64 chars, 11 words / 16 words | none | Button label "Try again" (2 words). Eve is the actor. |
| `C-AF-59.contact` | Field error | Contact detail in the text | Leave out emails, phone numbers, links and your address. | 56 chars, 9 words / 14 words | AC 3.2, 9.4 | Exact list of what counts as a contact detail is the Architect's; widen this wording if it covers more. |
| `C-AF-59.duplicate` | Field error | Same text as another fact | That is already added for this job. | 35 chars, 7 words / 14 words | AC 2.5 | One-liner duplicate. |
| `C-AF-59.duplicate.term` | List or row error | Ticked term already added | {term} is already added. | 24 chars, 4 words / 14 words | AC 1.9 | Gherkin placeholder kept verbatim. |
| `C-AF-59.role` | Field error | No role chosen | Choose a role. | 14 chars, 3 words / 14 words | AC 2.1 | Same as C-AF-46 without the verb change. |
| `C-AF-59.affirm` | Field error | Affirmation unticked | Tick the box to say you have done this. | 39 chars, 9 words / 14 words | AC 3.1 | Points at the checkbox. |
| `C-AF-59.frozen` | Inline line | API refused: frozen | This Application is locked, so facts can't change. | 50 chars, 8 words / 14 words | AC 4.2 | Same cause as C-AF-34. |
| `C-AF-59.busy` | Inline line | API refused: busy | Eve is writing the documents. Try again when they finish. | 57 chars, 10 words / 14 words | AC 4.4 | Cause then action. |
| `C-AF-59.gone` | Inline line | API refused: not found | That fact is gone. The list is refreshed. | 41 chars, 8 words / 14 words | AC 1.9 | Another tab removed it. |
| `C-AF-59.ticksNone` | Inline line (API message) | Save with nothing ticked | Tick at least one term. | 23 chars, 5 words / 14 words | AC 1.2 | Gherkin placeholder kept verbatim. The web button is absent with no ticks, so this is an API-only message. See BLOCKER[designer]. |
| `C-AF-60` | Stale notice, line one | Documents stale | Your added facts changed after these documents were written. Regenerate to use them. | 84 / fixed | AC 5.6 | Fixed by the PRD. |
| `C-AF-61` | Stale notice, line two | Queue or lift affected | It won't be submitted automatically until you generate again. | 61 chars, 9 words / 12 words | AC 5.7 | Second line only. |
| `C-AF-62` | Lift panel heading | Lifted | Strong match with your added facts | 34 chars, 6 words / 8 words | AC 7.6 | Not "Strong only with added facts" (OD-16 dropped that marker). |
| `C-AF-63` | Lift panel list heading | Lifted | What lifted it | 14 chars, 3 words / 4 words | AC 7.4 | One line per covering fact. |
| `C-AF-64` | Under the action | Ready | It joins the automatic queue. No new documents are written. | 59 chars, 10 words / 15 words | AC 7.6 | Promises the queue, not a send. |
| `C-AF-65.action` | Lift panel button | Ready | Submit with your added skills | 29 / fixed | AC 7.6 | Fixed. |
| `C-AF-65.pending` | Lift panel button | Pending | Confirming… | 11 chars, 1 words / 1 words | AC 7.6 | `aria-disabled`. |
| `C-AF-66` | Lift panel line | Confirmed | Confirmed. It joins the automatic queue. | 40 chars, 6 words / 14 words | AC 7.6 | Does not claim a send. "Remove from queue" (existing) is the undo. |
| `C-AF-67` | Under the disabled button | Stale | Generate again first, so the documents match. | 45 chars, 7 words / 10 words | AC 7.6, 5.7 | Described-by the button. |
| `C-AF-68` | Panel notice | Confirmation voided | Your confirmation was cleared because the facts changed. Generate again, then confirm again. | 92 chars, 13 words / 20 words | AC 7.7 | Cause then action. |
| `C-AF-69` | Live region | Form opened from the alert | Add a fact form opened for {term}. | 34 chars, 7 words / 8 words | AC 2.7 | Polite. |
| `C-AF-70.one` | Live region | Ticks saved | {n} skill added to this job | 27 chars, 6 words / 8 words | AC 1.2 | Polite. |
| `C-AF-70.other` | Live region | Ticks saved | {n} skills added to this job | 28 chars, 6 words / 8 words | AC 1.2 | Polite. |
| `C-AF-71` | Live region | Fact added or edited | Fact saved. | 11 chars, 2 words / 5 words | AC 2.2, 4.1 | Polite. |
| `C-AF-72.plain` | Live region | Free-entry fact removed | Fact removed. | 13 chars, 2 words / 10 words | AC 4.1 | Polite. |
| `C-AF-72.gap` | Live region | Fact tied to a term removed | Fact removed. {term} is back in the list. | 41 chars, 8 words / 10 words | AC 4.1 | Polite. |
| `C-AF-73.one` | Live region | After 600 ms of no change | {n} term ticked | 15 chars, 3 words / 4 words | none | Polite. |
| `C-AF-73.other` | Live region | After 600 ms of no change | {n} terms ticked | 16 chars, 3 words / 4 words | none | Polite. |
| `C-AF-74` | Sr-only name of each tick row | Editable | {term}, I have used this | 24 chars, 5 words / 6 words | AC 3.1 | Visible label is the term alone. |
| `C-AF-75.add` | Accessible name of the form | Add a fact | Add a fact form | 15 chars, 4 words / 4 words | none | Keyed `form.region.label`. |
| `C-AF-75.addSentence` | Accessible name of the form | Add a sentence | Add a sentence form | 19 chars, 4 words / 4 words | none |  |
| `C-AF-75.edit` | Accessible name of the form | Edit | Edit sentence form | 18 chars, 3 words / 4 words | none |  |
| `C-AF-76` | Accessible name of the list | All | Facts added for this job | 24 chars, 5 words / 5 words | none |  |
| `C-AF-77` | Accessible name of the tick group | Editable | Terms not in your profile | 25 chars, 5 words / 5 words | none | Legend or group label. |
| `C-AF-78.kind` | Sr-only prefix in row meta | All | Kind | 4 chars, 1 words / 3 words | none | Read before the kind label. |
| `C-AF-78.role` | Sr-only prefix in row meta | One-liner | Role | 4 chars, 1 words / 3 words | none |  |
| `C-AF-78.used` | Sr-only prefix in row meta | All | Used | 4 chars, 1 words / 3 words | none | Reads "Used: Used in the documents"; use "In documents" if QA finds the echo awkward. |
| `C-AF-79` | Sr-only reason | No role in the profile | Needs a role in your Career Profile first. | 42 chars, 8 words / 8 words | AC 2.4 | Why "Add a sentence" is off. |
| `C-AF-80` | Match panel and lift panel | Facts added | Match with your Career Profile: {n}/{m} | 39 / fixed | AC 7.4 | Fixed. |
| `C-AF-81` | Match panel and lift panel | Facts added | With the facts you added: {n}/{m} | 33 / fixed | AC 7.4 | Fixed. |
| `C-AF-82` | Coverage lines | Covered by a skill-only fact | skill only | 10 chars, 2 words / 3 words | AC 7.4 | Same words as C-AF-22, in brackets in the UI. |
| `C-AF-83` | Match panel | Facts added | What your added facts cover | 27 chars, 5 words / 5 words | AC 7.4 | Heading. |
| `C-AF-84` | Match panel | Override exists and facts lift it | The Override stays as you saw it. Your added facts now make it strong. | 70 chars, 14 words / 18 words | AC 7.8 | Both facts are true: the stored decision is unchanged. |
| `C-AF-85` | Sample review badge | Sample cites added facts | Added skills used | 17 / fixed | AC 7.9, OD-16 | Fixed by OD-16. |
| `C-AF-86` | Sample review list heading | Sample cites added facts | Added facts in this sample | 26 chars, 5 words / 5 words | AC 7.9 |  |
| `C-AF-87` | Sample review link | Sample cites added facts | Edit on the Application page | 28 chars, 5 words / 5 words | AC 7.9 |  |
| `C-AF-88` | Sample review line | Facts changed while waiting | The facts changed, so this sample needs a new review. | 53 chars, 10 words / 14 words | AC 7.9 | Replaces the approve bar's helper. |
| `C-AF-89` | Submission evidence heading | Sent Application | Added facts used | 16 chars, 3 words / 4 words | AC 5.10, 9.5 | Rows reuse C-AF-22, C-AF-23 and the fact text. |

## Placeholder text now final (for QA)

All quoted placeholder messages in `gherkin/` and their outcome. Text not listed was already the PRD's fixed string.

| Scenario (file:line) | Old placeholder | Final string | Slot | QA action |
|---|---|---|---|---|
| `added-skills-tick.feature:102` | "Tick at least one term." | "Tick at least one term." | C-AF-59.ticksNone | None (kept). API-only message |
| `added-skills-tick.feature:107`, `:235` | "That term is not in this job's list." | "That term is not in this job's list. The list is refreshed." | C-AF-51 | Assert the new full string, or assert it contains the old one |
| `added-skills-tick.feature:301`, `:320` | "You can add up to 10 sentences for one job." | same | C-AF-55 | None |
| `added-skills-tick.feature:386` | "Figma is already added." | "{term} is already added." (term "Figma") | C-AF-59.duplicate.term | None |
| `added-skills-one-liners.feature:132` | "Say what you did with CI/CD pipelines." | same (PRD fixed) | C-AF-54 | None |
| `added-skills-one-liners.feature:304` | "Write only what you have done." | same (PRD fixed) | C-AF-53 | None |
| `added-skills-entry-points.feature:146` | "The documents mentioned Storybook. If you have done this, say what you did." | same (PRD fixed) | C-AF-41 | None |
| `added-skills-lifecycle.feature:351` | "Texts you copy to send are written from your Career Profile only." | same (PRD fixed) | C-AF-36 | None |
| `added-skills-one-liners.feature:206` | helper "gives exactly one example" | C-AF-40 contains exactly one: "Set up GitHub Actions CI/CD at Acme" | C-AF-40 | Assert the example string |
| Scenarios asserting the "Strong only with added facts" marker | PRD string | **Dropped by OD-16.** The marker is now "Added skills used" (C-AF-85), shown whenever the sample's documents cite added facts | C-AF-85 | Replace the assertion; drop "strong only with added facts" as a condition |
| Scenarios with unquoted placeholder meaning (stale reason, frozen line, busy line, lift confirmed, voided) | meaning only | strings in this deck | C-AF-34, 35, 61, 66, 67, 68 | Assert by key from this deck, not by prose |

## Launch copy

**Not in scope.**

## Accessibility text

| Control | Accessible name | Notes |
|---|---|---|
| Tick row checkbox | "{term}, I have used this" (C-AF-74) | Visible label is the term alone |
| Per-row profile checkbox | name C-AF-6, description "{term}" (C-AF-7 r2) | Tab stop only when its row is ticked |
| Tick group | "Terms not in your profile" (C-AF-77) | `aria-describedby` = C-AF-2 and C-AF-3 |
| Row Edit | "Edit, {fact}" | Visible label first (WCAG 2.5.3) |
| Row Add a sentence | "Add a sentence about {term}" | |
| Row Remove | "Remove, {fact}" | |
| Added list | "Facts added for this job" (C-AF-76) | |
| Form | "Add a fact form", "Add a sentence form", "Edit sentence form" (C-AF-75) | |
| Blocked alert button | "Add a fact about {term}" | Same as visible text |
| Manage link on the ATS card | "Manage added facts" | Arrow icon is `aria-hidden` |
| Kind icons (`Tag`, `TextQuote`), `BookCheck`, `Lock`, `Info`, `ListPlus` | Decorative, `aria-hidden` | The adjacent text carries the meaning |
| Live region | C-AF-69 to C-AF-73 | One message per event, polite |
| Pending buttons | Visible pending label ("Adding…", "Saving…", "Confirming…") | `aria-disabled`, focus stays |

## Conflicts

- `BLOCKER[designer]`: C-AF-4.one and C-AF-4.other. The Designer's own copy, "Add 7 skills to this job" (Journey A and the wireframe), is 6 words against a 5-word button budget. Deck keeps it. Proposed change: raise the budget to 6 words for this one button (it names where the facts go, which matters because the page's other buttons act on documents). Fallback if the budget holds: "Add {n} skills".
- `BLOCKER[designer]`: C-AF-59.ticksNone ("Tick at least one term."). The Gherkin asserts it, but the Save button is absent with nothing ticked, so no web slot exists for it. Proposed: confirm it is an API-only message with no visible location, or add a slot. The deck keeps the string.
- `BLOCKER[spec-writer]`: orphaned fixed string. PRD 7.9 and the README quote "Strong only with added facts". OD-16 drops that marker and replaces it with "Added skills used". Proposed: remove the old string from the Gherkin assertions.
- `BLOCKER[architect]` (not a spec text conflict): C-AF-59.contact lists "emails, phone numbers and links". Widen or narrow it to match the contact-detail rule the API enforces.

## TL;DR for downstream agents

The deck is `features/active/FEAT-0017-job-added-skills/copy-deck.md`. Keys are authoritative: Frontend references `C-AF-n` (and `.variant`), never prose. It fills all 89 slots, with 113 string rows because plurals, modes and the seven `error.*` messages each have a row; `C-AF-8` is reserved and renders nothing. Every PRD, OD and Gherkin fixed string is reused exactly, including the Affirmation text, "skill only" (lowercase), "Added skills used" (OD-16), the stale notice and the two Match labels. Nothing in the deck suggests aspiration: the only appearance of "learn" is the Affirmation's own negation. QA: the table "Placeholder text now final" lists the one Gherkin assertion that changes (C-AF-51 gained a second sentence) and the one that is dropped (the "Strong only with added facts" marker). Still pending: two `BLOCKER[designer]` items (the 6-word Add button, the API-only "Tick at least one term." message), one `BLOCKER[spec-writer]` cleanup, and the contact-detail wording check with the Architect. None blocks implementation of the other slots.

## Addendum r1: strings the API contract needs (lead, 2026-11-21)

Written by the orchestrator to close the contract's BLOCKER[copywriter]; same voice as the FEAT-0009 deck
(`reason.*` keys there). C-AF-59.contact widened to match `containsContactDetail` (emails, phone-like
digit runs, and the Candidate's own identifying contact lines: address, profile links, hosts).

| Key | Location | Trigger | Final string | Notes |
|---|---|---|---|---|
| `C-AF-90` `reason.skillOnlyInBullet` | Blocked alert reason (FEAT-0009 card) | Block cause `skill_only_in_bullet` | Part of the {document} used a skill you added with only a tick as if it were work at a job, so the Application didn't go ahead. | Says the rule, not a missing fact. A one-liner tied to a role is the fix; no add-a-fact action (hidden for this cause). |
| `C-AF-91` `reason.addedFactHedge` | Blocked alert reason | Block cause `added_fact_hedge` | Part of the {document} described an added skill as something you're learning or familiar with, which your fact doesn't say, so the Application didn't go ahead. | OD-2. No add-a-fact action for this cause. |
| `C-AF-59.characters` | Field error | `invalid_characters` | Remove hidden or control characters from this text. | |
| `C-AF-92` `profile.draftUnavailable` | Row note | Save-to-profile outcome `draft_unavailable` | Saved to this job only: your Career Profile can't take a draft right now. | Mirrors C-AF-29. |
| `C-AF-93` `profile.failed` | Row note | Save-to-profile outcome `failed` | Saved to this job only: adding it to your Career Profile failed. You can add it there yourself. | |
