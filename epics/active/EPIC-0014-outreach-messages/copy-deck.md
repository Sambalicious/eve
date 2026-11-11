# EPIC-0014 copy deck: Outreach messages

Specs only. Copywriter. Fills every `C-OM-*` slot of `design-spec.r1.md` section 7: 53 IDs (`C-OM-1` to `C-OM-53`), 52 rendered, `C-OM-38` renders no string. Inputs: `prd.r1.md`, `design-spec.r1.md`, the Gherkin files in `gherkin/` (quoted text is reused verbatim), `DESIGN.md`, `CONTEXT.md`, `copy-deck-apply-anyway.md` and `apps/web/src/entities/application/model/copy.ts` for house voice, and the EPIC-0009 blocked-claim alert for the quote pattern.

Conventions:

- Straight quotes and apostrophes. British spelling. Sentence case. No em dashes, no exclamation marks, no emoji.
- `{kind}` is the lower-case kind from `C-OM-4` to `C-OM-6` (`.lower`). `{Kind}` is the sentence-case label (`.label`). `{max}` is 600, 800 or 500. `{n}` and `{m}` are Career Profile versions. `{date}` is `formatWatDate` of a WAT date, for example "10 Nov 2026". `{application}` is the existing `applicationName` output, for example "Frontend Engineer at Reddit". `{name}` is the name the Candidate typed. `{role}` and `{company}` are exactly as shown on the Application.
- Length columns are measured with `{kind}` at its longest form (16 characters) and `{max}` at 3 digits. "Limit" is the Designer's budget in words unless it says characters.
- The model's sentence in a blocked notice is model text. It is never copy and never a slot. See `C-OM-53`.

## Voice guide

Five rules. Every string in the deck follows them.

| # | Rule | Good | Bad |
|---|---|---|---|
| 1 | Eve is the actor. The Candidate is never the subject of a failure, and Eve never blames them. | "The referral request wasn't written: Anthropic didn't answer." | "You hit an error, so nothing was written." |
| 2 | Say what happened, then what to do, in that order. Skip the apology. | "Couldn't copy. Select the text and copy it yourself." | "Sorry, something went wrong. Please try again later." |
| 3 | Eve writes, the Candidate sends. Never claim a send, a referral, a relationship, or that anything reached a person. | "Eve sends nothing." | "Your message is on its way." |
| 4 | Use nouns the Candidate already knows: Career Profile, facts, text, Anthropic. No "AI", "model", "prompt", "validator" or internal codes. | "Anthropic's reply wasn't in a form Eve could use." | "The LLM returned an invalid completion." |
| 5 | Short, calm sentences. No exclamation marks, emoji, em dashes or filler. | "Name saved. The greeting uses it." | "Saved successfully, and your greeting has been personalised for maximum impact." |

## Never

These phrases must not appear in any string in a Copy cell of the Copy deck table or in the Accessibility text below. The Intent and Notes cells, the Bad examples above and this table quote some of them and are the only exception. Negated forms are allowed where stated.

| Never | Reason |
|---|---|
| "sent", "delivered", "posted", "on its way", "shared with" as a claim about the text. Allowed only as a negation: "Eve sends nothing", "nothing was sent to anyone", "nothing was copied or sent", "no career data was sent" | Eve writes and the Candidate sends. A claim of delivery is false for every Run (AC 6.6) |
| "referred", "referral sent", "your contact", "mutual connection", "as discussed", "following up", "hope you're well", "thanks for referring me" | Relationship and referral claims are banned inside the text (AC 3). The UI and the subjects must not model them either |
| "Re:", "Fwd:", "reply", "thread", "follow-up" in any subject or control | They imply an existing conversation, which does not exist (design spec section 3) |
| "applied", "Application submitted", "your application was sent" in any outreach string. "Applying for" is allowed | Only a Confirmed Submission counts as applied (`CONTEXT.md`). The text may say the Candidate is applying, never that they have |
| "AI", "AI-generated", "LLM", "model", "prompt", "validator", "Claude" | House voice (design spec section 7). "Anthropic" is the one provider name the Candidate already knows |
| "message", "DM", "draft", "template", "Reader", "recipient" for the text or the person | `CONTEXT.md` avoids "Message" alone (collides with Unmatched Message). "Reader" is a PRD term. The `mailto:` link has no recipient |
| "Generate", "Regenerate", "Retry" for this section's actions | The actions are Write and Write again |
| "below", "above", "the sentence shown", "the text shown here", "the Resume button", "click Resume" | `C-OM-26` must be true with or without a quote. `C-OM-31` and `C-OM-32` must be true when the shell's Resume control is not on screen |
| "failed", "error", "problem" in `C-OM-19`, `C-OM-31`, `C-OM-32` | A pause is not a failure and is not stored as one (AC 10.3, 10.4) |
| "Oops", "Whoops", "Sorry", "Unfortunately", "please", "Great", "Success" | Apology, alarm and praise filler |
| "powerful", "seamless", "smart", "perfect", "magic", "supercharge", "stand out", "get noticed", "more likely to be hired" | Marketing voice, and a promise about an outcome Eve cannot control |
| "Eve found", "Eve chose", "the right person", "decision maker we found" | Eve finds no one (non-goal). The Candidate chooses who to write to |
| "salary", "pay", "availability", "notice period", "start date", "visa", "sponsorship", "relocation", "work authorisation" in `C-OM-4` to `C-OM-6` | The purpose lines must not invite topics the text is forbidden to hold (AC 3) |
| American spellings ("personalize", "authorization", "color") | British spelling |
| Any character that is an exclamation mark, an emoji, a sparkle or an em dash | Voice and `DESIGN.md` World: the look must not read as a chat assistant |

## Voice and tone

Three adjectives, as in the house deck.

| Adjective | Do | Don't |
|---|---|---|
| Plain | "Short texts for this Application, written from your approved Career Profile." | "Craft compelling outreach with intelligent assistance." |
| Exact | "Written from Career Profile version 1. Your approved version is now 2. Write again to use it." | "This text may be a bit out of date." |
| Calm | "The introduction wasn't written: Anthropic took too long. Try again in a few minutes." | "Timeout error! The request failed." |

Tone by context:

- **Success** (written, copied, name saved): a fact, in the fewest words. No praise, no toast, no "Done". The text appearing or the button changing is the feedback, and one announcement says it once.
- **Error and ended without a text**: cause first, then the next action, with Eve as the actor. The notice always says the earlier text is unchanged when one exists (`C-OM-30`). Never "you".
- **Blocked**: the cause line is complete on its own. The label introduces the model's sentence and says nothing about it. The deck never explains, softens or answers the sentence.
- **Pause**: a status, not a failure. It says Eve is paused or the ceiling holds, that nothing was written, and what to do next. It never points at a control by place.
- **Empty**: one short fact. The purpose line already says what the kind is for.
- **Destructive confirmation**: none in this epic. Write again replaces the text only when the new one passes, so nothing asks for confirmation.

## Glossary

| Term | Use | Avoid | Notes |
|---|---|---|---|
| Outreach | "Outreach" (section heading) | Messages, Contacts, Networking | The PRD term. Heading only |
| Referral request | "Referral request" (tab, `{Kind}`), "referral request" (`{kind}`) | referral message, referral ask | Written for an employee of the company |
| Introduction | "Introduction", "introduction" | intro message, pitch, cold email | Written for a hiring manager or decision maker |
| Application note | "Application note", "application note" | cover note, blurb | For a form field or an email application body. "Application" keeps its capital in the label; `{kind}` is lower case mid-sentence |
| text | "text", "your {kind}" | message, draft, copy (noun) | What Eve wrote. "Ready text" is a PRD term and never appears in the UI |
| Write, Write again | "Write", "Write again", "Writing…" | Generate, Regenerate, Retry, Create | One verb for the action. "Write again" replaces the text only if the new one passes |
| Career Profile | "Career Profile", "approved Career Profile" | resume, master CV, bio | `CONTEXT.md` capitals |
| fact | "fact", "facts" | data point, entry | The unit of the Career Profile |
| claim | "claim" | assertion, statement (in the UI) | A thing a sentence says about the Candidate. "Statement" is a PRD term and stays out of the UI |
| Eve's checks | "Eve's checks" | validator, guard, claim rules, filter | Matches the existing blocked-claim fallback. Never names a rule |
| name | "name", "their name", "the greeting" | Reader, recipient, contact | The only input |
| greeting | "greeting" | salutation, opener | Written by Eve's code, never the model |
| kept | "wasn't kept", "nothing was kept" | discarded, deleted, dropped | For a Run that wrote something and rejected it |
| written | "wasn't written" | generated, produced, failed to generate | For a Run that produced nothing |
| copied | "copied" | sent, shared | Copy touches only the clipboard |
| Anthropic | "Anthropic" | the AI, the model, the provider (in a notice) | The one name for the service, as in `C-DOC-20` |
| paused, cost ceiling | "Eve is paused", "paid automation is paused", "cost ceiling" | stopped, disabled, limit reached | Same words as the shell banners |
| Profile version | "Profile version {n}" (existing `applicationCopy.profileVersion`) | v{n}, revision | Reused, not re-keyed |

## Copy deck

Rows are one per slot, with one row per field for the records (`C-OM-4` to `C-OM-6`, `C-OM-44` to `C-OM-46`, `C-OM-51`). Keys are the Designer's. "Gherkin / AC" names the file that quotes the string verbatim, or the AC it satisfies.

| ID | Key | Component and state | Copy | Limit | Gherkin / AC | Intent |
|---|---|---|---|---|---|---|
| C-OM-1 | `outreach.heading` | Section h2, always | Outreach | 3 words (1 word, 8 chars) | AC 1.1 | Names the section and its region |
| C-OM-2 | `outreach.description` | Section description, always | Short texts for this Application, written from your approved Career Profile. You copy and send them yourself. Eve sends nothing. | 25 words (20 words, 128 chars) | Handoffs | The one-line trust statement: Eve writes, the Candidate sends |
| C-OM-3 | `outreach.linkNote` | Panel line, with a Ready text | This text has no links or sign-off. Add your own before sending it. | 15 words (13 words, 67 chars) | Handoffs | One fact and one next step. True for every text, including one with the "Hello," greeting |
| C-OM-4 | `outreach.referral.label` | Tab text and `{Kind}` | Referral request | 3 words (2 words, 16 chars) | outreach-section | Kind name |
| C-OM-4 | `outreach.referral.lower` | `{kind}` in sentences | referral request | 3 words | | Lower-case form, mid-sentence |
| C-OM-4 | `outreach.referral.purpose` | Panel purpose line | For an employee of the company. It asks if they would refer you, and is easy to decline. | 20 words (18 words, 88 chars) | AC 3 (Ask sentence) | Who it is for and what it asks. No pay, availability or eligibility topic |
| C-OM-4 | `outreach.referral.name` | Panel accessible name | Referral request for {application} | 20 words + `{application}` | AC 1.4 | Names the panel with the role and company. Accessible name only, never visible |
| C-OM-5 | `outreach.introduction.label` | Tab text and `{Kind}` | Introduction | 3 words (1 word, 12 chars) | outreach-section | Kind name |
| C-OM-5 | `outreach.introduction.lower` | `{kind}` in sentences | introduction | 3 words | | Lower-case form |
| C-OM-5 | `outreach.introduction.purpose` | Panel purpose line | For a hiring manager or decision maker. It says what you bring and asks for a short conversation. | 20 words (18 words, 97 chars) | AC 3 | Says what the text offers and asks. Makes no claim about the company |
| C-OM-5 | `outreach.introduction.name` | Panel accessible name | Introduction for {application} | 20 words + `{application}` | AC 1.4 | As above |
| C-OM-6 | `outreach.note.label` | Tab text and `{Kind}` | Application note | 3 words (2 words, 16 chars) | outreach-section | Kind name |
| C-OM-6 | `outreach.note.lower` | `{kind}` in sentences | application note | 3 words | | Lower-case form |
| C-OM-6 | `outreach.note.purpose` | Panel purpose line | For a form field, or the body of an email application. It says what you bring. | 20 words (16 words, 78 chars) | AC 9.1 | Reads the same for manual and automatic Applications. Names no submission state |
| C-OM-6 | `outreach.note.name` | Panel accessible name | Application note for {application} | 20 words + `{application}` | AC 1.4 | As above |
| C-OM-7 | `outreach.name.label` | Name form label | Their name | 3 words (2 words, 10 chars) | AC 5 | Label for the person's name. "Reader" stays out of the UI |
| C-OM-8 | `outreach.name.hint` | Name form hint, always visible | Optional. Used in the greeting. Eve never fills this in. | 12 words (10 words, 56 chars) | AC 5.1 | It is optional, it feeds the greeting, and Eve never supplies a name. No placeholder exists, so the hint carries this |
| C-OM-9 | `outreach.name.save` | Button | Save name | 2 words (2 words, 9 chars) | AC 5.4 | Saves the name |
| C-OM-10 | `outreach.name.saving` | Button, save pending | Saving… | 2 words (1 word, 7 chars) | none | `{Verb}ing…` pattern with a single ellipsis character, as in `C-AA-8` |
| C-OM-11 | `outreach.name.savedAnnounce` | Live region, name saved | Name saved. The greeting uses it. | 8 words (6 words, 33 chars) | AC 5.4 | Confirms the name and what it does. Always true when the saved name is not empty |
| C-OM-12 | `outreach.name.clearedAnnounce` | Live region, name cleared | Name cleared. | 6 words (2 words, 13 chars) | AC 5.4 | Says nothing about which greeting follows, so it is true for all three kinds |
| C-OM-13 | `outreach.write` | Button, no Ready text | Write | 1 word (5 chars) | outreach-section | Label only. The kind arrives as sr-only text |
| C-OM-14 | `outreach.writing` | Status line, Run in flight | Writing your {kind}. This usually takes under a minute. | 15 words (10 words, 65 chars) | AC 7.5, PRD section 11 | Binding code. PRD wording kept |
| C-OM-15 | `outreach.writeAgain` | Button, Ready text exists | Write again | 2 words (11 chars) | outreach-section, outreach-write-again | Rewrite. It replaces the text only if the new one passes |
| C-OM-16 | `outreach.writingButton` | Button, Run in flight | Writing… | 2 words (1 word, 8 chars) | AC 7.5 | Busy state of Write. Single ellipsis character |
| C-OM-17 | `outreach.empty` | Empty fill, not written | Nothing written yet. | 6 words (3 words, 20 chars) | outreach-section | One short fact. The purpose line above already says what the kind is for |
| C-OM-18 | `outreach.tab.writing` | Tab sr-only suffix, Run in flight | Writing | 3 words (1 word, 7 chars) | AC 7.7 | Read after the tab name, for example "Introduction, writing". Code adds the comma |
| C-OM-19 | `outreach.tab.notice` | Tab sr-only suffix, notice waiting | Needs a look | 3 words (3 words, 12 chars) | AC 7.7 | Covers a cause notice and a pause note. Does not say "failed", since a pause is not a failure |
| C-OM-20 | `outreach.cause.notApproved` | Notice, `not_approved` | The {kind} wasn't written: Anthropic isn't approved, so no career data was sent. | 30 words (14 words, 90 chars) | outreach-availability | Binding. Action link text: "Review and approve" to `/privacy#ai-provider`. "No career data was sent" is exact: no request left the server (AC 10.2) |
| C-OM-21 | `outreach.cause.notConfigured` | Notice, `not_configured` | The {kind} wasn't written: the Anthropic API key is missing on the server, so no career data was sent. Add it to the server's environment, then try again. | 30 words (29 words, 164 chars) | outreach-availability | Binding. No link. Says where the key goes, as `C-DOC-21` does |
| C-OM-22 | `outreach.cause.providerError` | Notice, `provider_error` | The {kind} wasn't written: Anthropic didn't answer. Try again in a few minutes. | 30 words (15 words, 89 chars) | outreach-write-again | Binding. Cause, then action |
| C-OM-23 | `outreach.cause.timedOut` | Notice, `timed_out` | The {kind} wasn't written: Anthropic took too long. Try again in a few minutes. | 30 words (15 words, 89 chars) | outreach-write-again | Binding |
| C-OM-24 | `outreach.cause.invalidOutput` | Notice, `invalid_output` | The {kind} wasn't written: Anthropic's reply wasn't in a form Eve could use, so nothing was kept. Write it again. | 30 words (21 words, 123 chars) | outreach-write-again | Binding. Avoids "a message" (glossary) and the a/an clash with "{kind}" |
| C-OM-25 | `outreach.cause.noProfile` | Notice, `no_career_profile` | The {kind} wasn't written: you don't have an approved Career Profile yet. | 30 words (13 words, 83 chars) | outreach-availability | Binding. Action link text: "Go to Career Profile" to `/profile` |
| C-OM-26 | `outreach.cause.blocked` | Notice cause line, `blocked`. Shown with or without a quote | The {kind} wasn't kept: it failed Eve's checks, so nothing was copied or sent. If a claim is true of you, add that fact to your Career Profile. A new run can differ. | 36 words (34 words, 175 chars) | AC 2.9, 11.1; outreach-kinds-and-budgets, outreach-write-again | Binding. Stands alone. True when a sentence is quoted, when none failed (a Referral request or Introduction with no Ask), and when only the Ask failed. Names no rule, fact id, term or count, never repeats the quote, and says nothing about where the quote sits. Write again is the action beside it. The budget is 36 words so "A new run can differ." stays (CURRENT.md, "Decisions after the copy deck") |
| C-OM-27 | `outreach.cause.overBudget` | Notice, `over_budget` | The {kind} wasn't kept: it came out longer than {max} characters, and Eve doesn't cut sentences short. Write it again. | 30 words (21 words, 126 chars) | outreach-kinds-and-budgets | Binding. `{max}` is 600, 800 or 500. Shows no sentence, ever (AC 4.4) |
| C-OM-28 | `outreach.cause.interrupted` | Notice, `interrupted` | The {kind} wasn't written: the server restarted while it was being written. Nothing was lost. | 30 words (16 words, 103 chars) | outreach-write-again | Binding |
| C-OM-29 | `outreach.cause.other` | Notice, any other or unknown cause, or a failed start | The {kind} wasn't written. Write it again. | 15 words (8 words, 52 chars) | AC 11.3 | Binding. True for every cause not listed, including a request that never started |
| C-OM-30 | `outreach.cause.earlierKept` | Notice, appended when a Ready text exists | Your earlier {kind} is unchanged. | 8 words (6 words, 43 chars) | AC 7.3 | Binding. Last line of any notice 20 to 29, after the quote when there is one. Not appended to a pause note |
| C-OM-31 | `outreach.pause.global` | Pause note, global pause | Eve is paused, so the {kind} wasn't written. Nothing was sent to anyone. Once automation is resumed, write it again. | 30 words (21 words, 126 chars) | outreach-pause-and-cost | Binding. True with or without the shell's Resume control on screen: it says Eve is paused and what to do once it is over, and points at no control or place. Not stored. Names no failure |
| C-OM-32 | `outreach.pause.cost` | Pause note, cost pause | Paid automation is paused for this month's cost ceiling, so the {kind} wasn't written. Nothing was sent to anyone. | 30 words (20 words, 124 chars) | outreach-pause-and-cost | Binding. Link text: "Review cost ceiling" to `/pause-and-cost#cost`. True without any control on screen. Not stored |
| C-OM-33 | `outreach.stale` | Line under the meta, newer approved version exists | Written from Career Profile version {n}. Your approved version is now {m}. Write again to use it. | 25 words (17 words, 97 chars) | outreach-write-again | Binding. Names both versions. Text stays copyable |
| C-OM-34 | `outreach.copyFailed` | Inline alert, clipboard refused | Couldn't copy. Select the text and copy it yourself. | 15 words (9 words, 52 chars) | outreach-copy-and-email | Binding. The text is selected for the Candidate. "Copied" is never shown |
| C-OM-35 | `outreach.copiedAnnounce` | Live region, copy succeeded | {Kind} copied. | 4 words (3 words, 22 chars) | outreach-copy-and-email | Binding. Also the announcement. Nothing about sending |
| C-OM-36 | `outreach.linkTooLong` | Line beside Copy, `mailto:` over the safe length | This is too long to open in an email app. Copy it instead. | 15 words (13 words, 58 chars) | outreach-copy-and-email | Binding. The fallback is Copy |
| C-OM-37 | `outreach.name.refused` | Field error, name refused | Use letters, spaces, hyphens, apostrophes and full stops, up to 40 characters. | 20 words (12 words, 78 chars) | outreach-reader-name | Binding. Says what a name may hold and the limit, never what was wrong with it |
| C-OM-38 | `outreach.conflict` | none | (no string) | none | AC 7.6 | Silent by design. A second request for a Kind already writing shows the writing state (`C-OM-14`) and no error. Frontend renders nothing for this code |
| C-OM-39 | `outreach.meta.count` | Meta, Ready text exists | {n} of {max} characters | 5 words (4 words, 21 chars) | outreach-section ("420 of <budget> characters") | Count against the kind's budget. Numbers only, never coloured. This is the count, not the quote label (see `C-OM-53`) |
| C-OM-40 | `outreach.meta.written` | Meta, Ready text exists | Written {date} | 3 words (2 words plus the date) | outreach-section | WAT date in `<time>`, "10 Nov 2026" form. Omit the line when the date is missing |
| C-OM-41 | `outreach.copy` | Button, Ready text exists | Copy | 1 word (4 chars) | outreach-copy-and-email | Structural, not reworded |
| C-OM-42 | `outreach.copied` | Button, 2 seconds after a copy | Copied | 1 word (6 chars) | AC 6.2 | Confirmation inside the button. No toast |
| C-OM-43 | `outreach.openInEmail` | Link, Ready text exists, link not too long | Open in email | 3 words (13 chars) | outreach-copy-and-email | Structural, not reworded |
| C-OM-44 | `outreach.subject.referral.both` | `mailto:` subject, Referral request, role and company | Referral request for {role} at {company} | 120 chars filled (25 fixed, so role plus company at most 95) | AC 6.3, 9.6 | Code fills it. Says what the text is, claims no thread or application |
| C-OM-44 | `outreach.subject.referral.noRole` | as above, role missing or over 120 characters | Referral request for a role at {company} | 120 chars filled (31 fixed, company at most 89) | AC 9.6 | Never shortens a title. Falls back one step |
| C-OM-44 | `outreach.subject.referral.noCompany` | as above, company missing | Referral request for {role} | 120 chars filled (21 fixed, role at most 99) | AC 9.6 | |
| C-OM-44 | `outreach.subject.referral.neither` | as above, both missing | Referral request | 120 chars filled (16 chars, no slot) | AC 9.6 | No empty slot, no "null" |
| C-OM-45 | `outreach.subject.introduction.both` | `mailto:` subject, Introduction, role and company | Interested in {role} at {company} | 120 chars filled (18 fixed, role plus company at most 102) | AC 6.3, 9.6 | "Interested in" is allowed by AC 3 ("May say the Candidate is interested in or applying for the role") |
| C-OM-45 | `outreach.subject.introduction.noRole` | as above, role missing or over 120 characters | Interested in a role at {company} | 120 chars filled (24 fixed, company at most 96) | AC 9.6 | |
| C-OM-45 | `outreach.subject.introduction.noCompany` | as above, company missing | Interested in {role} | 120 chars filled (14 fixed, role at most 106) | AC 9.6 | |
| C-OM-45 | `outreach.subject.introduction.neither` | as above, both missing | A short introduction | 120 chars filled (20 chars, no slot) | AC 9.6 | Claims nothing about the Candidate's title |
| C-OM-46 | `outreach.subject.note.both` | `mailto:` subject, Application note, role and company | Applying for {role} at {company} | 120 chars filled (17 fixed, role plus company at most 103) | AC 6.3, 9.6 | "Applying for" is allowed by AC 3. Present tense: it never says an Application was submitted |
| C-OM-46 | `outreach.subject.note.noRole` | as above, role missing or over 120 characters | Applying for a role at {company} | 120 chars filled (23 fixed, company at most 97) | AC 9.6 | |
| C-OM-46 | `outreach.subject.note.noCompany` | as above, company missing | Applying for {role} | 120 chars filled (13 fixed, role at most 107) | AC 9.6 | |
| C-OM-46 | `outreach.subject.note.neither` | as above, both missing | Applying for a role | 120 chars filled (19 chars, no slot) | AC 9.6 | |
| C-OM-47 | `outreach.name.unsaved` | Name form hint, input differs from saved | Name not saved. Save it before you copy or email a text. | 12 words (12 words, 56 chars) | G3 | Names the one action. Written with "a text" so it is also true when no text exists yet and Copy is absent |
| C-OM-48 | `outreach.name.saveFailed` | Field error, save request failed | The name wasn't saved. Try again. | 10 words (6 words, 33 chars) | AC 5.4 | Distinct from `C-OM-37`: the request failed, the name was not refused |
| C-OM-49 | `outreach.writtenAnnounce` | Live region, Run succeeded | Your {kind} is ready to copy. | 8 words (7 words, 39 chars) | AC 7.1 | One announcement per success. Says nothing about dropped sentences (AC 2.11) |
| C-OM-50 | `outreach.text.label` | Read-only text block accessible name | Text of the {kind} | 6 words (5 words, 28 chars) | AC 1.5 | "Read only" is announced by the control itself |
| C-OM-51 | `outreach.greeting.hi` | Greeting line, name typed | Hi {name}, | 3 words (3 words plus the name, at most 44 chars with a 40-character name) | outreach-reader-name, outreach-kinds-and-budgets (verbatim) | Plain and short, in the Candidate's voice. Code adds one blank line after it. The name is used exactly as typed (AC 5.3) |
| C-OM-51 | `outreach.greeting.hello` | Greeting line, name blank, Referral request or Introduction | Hello, | 1 word (6 chars) | outreach-reader-name (verbatim) | Neutral. Code adds one blank line after it |
| C-OM-51 | `outreach.greeting.none` | Application note with a blank name | (empty string) | 0 chars | outreach-reader-name | No greeting line and no blank line. The text begins with its first sentence |
| C-OM-52 | `outreach.tabs.label` | Tablist accessible name | Kind of text | 4 words (3 words, 12 chars) | AC 1.1 | Names the three kinds as a group |
| C-OM-53 | `outreach.cause.blockedQuoteLabel` | Notice label, `blocked` with a stored sentence only | The first sentence that failed Eve's checks: | 8 words (7 words, 44 chars) | AC 11.4, 11.5 (the PRD drafts this as `C-OM-39`, read it as `C-OM-53`) | A label only. Absent, with no empty label, when no sentence is stored or the cause is not `blocked`. It is also the quote's accessible name. See the note below |

### Greeting forms (`C-OM-51`)

| Form | When | String | Reason |
|---|---|---|---|
| `outreach.greeting.hi` | The Candidate typed a name, any kind | `Hi {name},` | Matches the Gherkin line "Hi Amara Okafor," exactly. Warm without gush |
| `outreach.greeting.hello` | Name blank, Referral request or Introduction | `Hello,` | Matches the Gherkin line "Hello,". Needs no name and claims no acquaintance |
| `outreach.greeting.none` | Name blank, Application note | (empty string) | A form field or email body needs no greeting (AC 3 table) |

None holds an exclamation mark, an emoji, "Dear", "Hope you're well" or any phrase that implies the Candidate knows the person. Longest greeting line is "Hi " plus 40 characters plus "," (44), and with the blank line (2 line breaks) it is 46, inside the 50 characters every budget reserves (AC 4).

### Subject records (`C-OM-44` to `C-OM-46`)

Code builds the subject from role and company exactly as shown on the Application. Rules the deck relies on, all from design spec section 3:

- The filled subject is at most 120 characters. If the full form would be longer, the code falls back one step in this order: no role, then no company, then neither. A role title over 120 characters counts as no role. Code never shortens a title.
- No "Re:" or "Fwd:", no placeholder, bracket, emoji, hashtag, link, or mention of Eve, and no claim that an Application was submitted.
- The subject is never shown on the page. Copy copies the body only.

| Kind | Role and company | No role | No company | Neither |
|---|---|---|---|---|
| Referral request (`C-OM-44`) | Referral request for {role} at {company} | Referral request for a role at {company} | Referral request for {role} | Referral request |
| Introduction (`C-OM-45`) | Interested in {role} at {company} | Interested in a role at {company} | Interested in {role} | A short introduction |
| Application note (`C-OM-46`) | Applying for {role} at {company} | Applying for a role at {company} | Applying for {role} | Applying for a role |

### The quoted sentence (`C-OM-26` and `C-OM-53`)

The sentence in a blocked notice is model text. It is never copywriter text, never a slot in this deck, and never reworded, corrected, shortened, wrapped in quotation marks or explained by any string here. Eve's code renders it as stored, as plain text. The deck owns only the cause line and the label.

- `C-OM-26` is the whole notice when no sentence failed. It makes no reference to a quote, so it is true either way.
- `C-OM-53` is the label above the quote. It says what the line is and nothing about it: no rule, fact id, term, count or reason. The colon is part of the string, so code adds none. It has no `{kind}`, so it is true for all three kinds.
- Reading order is cause line, label, quote, `C-OM-30`. Only the cause line and `C-OM-30` are announced (design spec section 12).

## Launch copy

**Not in scope.**

## Accessibility text

| Element | Text | Notes |
|---|---|---|
| Section | `C-OM-1`, "Outreach" | Names the region |
| Kind picker | `C-OM-52`, "Kind of text" | Accessible name of the tablist |
| Tab | `.label` of the kind, then `C-OM-18` or `C-OM-19` | For example "Introduction, writing" or "Referral request, needs a look". The status icon is `aria-hidden` and code adds the comma |
| Panel | `.name` of the kind | For example "Referral request for Frontend Engineer at Reddit" |
| Reader name input | `C-OM-7`, "Their name". Described by `C-OM-8`, then `C-OM-47`, then the error | The hint is always visible. No placeholder |
| Save name | `C-OM-9`, or `C-OM-10` while pending | Visible label first |
| Write | `C-OM-13` plus sr-only ", {kind}". Busy: `C-OM-16` plus ", {kind}" | For example "Write, application note". Code adds the suffix, it is not a slot |
| Write again | `C-OM-15` plus sr-only ", {kind}" | For example "Write again, introduction" |
| Copy | `C-OM-41` plus sr-only ", {kind}". After a copy, `C-OM-42` | The live region says `C-OM-35` once. The button's own name change is not relied on |
| Open in email | `C-OM-43` plus sr-only ", {kind}" | While the name is unsaved it is `aria-disabled` and described by `C-OM-47` |
| Text block | `C-OM-50`, "Text of the referral request" | A read-only text area |
| Writing line | `C-OM-14` | `role=status` |
| Pause note | `C-OM-31` or `C-OM-32` | `role=status`, not an alert. The link text is "Review cost ceiling" for `C-OM-32` |
| Notice | Cause line, then `C-OM-53`, then the quote, then `C-OM-30` | Static. The live region speaks the cause line and `C-OM-30`, never the label or the quote |
| Quoted sentence | Accessible name is `C-OM-53`, "The first sentence that failed Eve's checks:" | A block quote named by its label. Plain text, no link, no focus stop |
| Live region | `C-OM-11`, `C-OM-12`, `C-OM-35`, `C-OM-49` and the cause lines | One message per event |
| Field errors | `C-OM-37`, `C-OM-48` | `role=alert`, beside the field, never a toast |
| Copy failed | `C-OM-34` | `role=alert`. Focus moves into the text block |
| Icons | none | Every icon is `aria-hidden`. No icon is the only carrier of meaning |

## Conflicts

**BLOCKER[gherkin]: None.** Every string the Gherkin quotes is used verbatim: "Hi {name},", "Hello,", "Write", "Write again", "Copy", "Open in email", "Profile version {n}", "{n} of {budget} characters", "Review and approve" and "Go to Career Profile". The Gherkin cites `C-OM-14`, `C-OM-20` to `C-OM-36` by key, so no scenario text changes.

**BLOCKER[designer]: None.** Every slot fits its budget. Four notes for the Designer and PM, none of which stops the build:

1. **`C-OM-53` wording differs from the PRD (decision for PM).** The PRD drafts the label as "The first sentence with no fact behind it:". This deck writes "The first sentence that failed Eve's checks:". The PRD's wording is not true for every case AC 7.10 stores. The first failed sentence can be an Ask sentence, which cites no fact by design, or a sentence that failed a row of the AC 3 table (a link, a pay figure, a relationship phrase). None of those is "a sentence with no fact behind it". The new label is true for all of them, names no rule, and echoes the cause line. If the PM keeps the PRD wording, only this one string changes. It stays eight words or fewer and one line at 375px.
2. **`C-OM-26` and its word budget (resolved).** The v1 row dropped the PRD's "A new run can give a different result." to stay inside 30 words. The Orchestrator allowed 36 words and restored the line as "A new run can differ." (CURRENT.md, "Decisions after the copy deck"); the row above is the approved 34-word form. The full blocked notice is then at most 44 words of copy plus the quote.
3. **`C-OM-32` and the estimate case (PM).** AC 10.4 shows `C-OM-32` both when the cost pause is on and when the estimate would cross the month's ceiling. "Paid automation is paused for this month's cost ceiling" is exact for the first. For the second it is true in effect (Eve pauses before the ceiling is crossed) but early in wording. If the PM wants a separate line for "would cross the ceiling", it needs a new slot.
4. **`C-OM-47` is written for both states (Designer).** It says "a text" so it is also true when no Ready text exists and Copy is absent. The Designer may show it only while a text exists, with no change to the string.

### TL;DR for downstream agents

The deck is `epics/active/EPIC-0014-outreach-messages/copy-deck.md`. The keys are authoritative: Frontend and QA reference `C-OM-*` and the deck keys, not the prose. `C-OM-38` renders no string. `C-OM-26` stands on its own and never mentions the quote. `C-OM-53` is the label above the quote and the quote itself is stored model text that Frontend renders as plain text and never as a string from this deck. `{kind}`, `{Kind}`, `{max}`, `{n}`, `{m}`, `{date}`, `{application}`, `{name}`, `{role}` and `{company}` are filled by code. Code adds the ", {kind}" suffix on button names, the comma in tab status names, the blank line after a greeting, and the subject fallback order. `C-OM-53` is pending a PM decision (conflict note 1). Nothing is pending a Gherkin decision. QA can assert every row as written.

## TL;DR

- **Slots**: 53 IDs (`C-OM-1` to `C-OM-53`) in 73 rows, because the three kind records, three subject records and the greeting record have one row per field. 52 render a string. `C-OM-38` is marked as rendering none.
- **Greeting forms (`C-OM-51`)**: `Hi {name},` when a name is typed. `Hello,` when it is blank for a Referral request or Introduction. An empty string, with no line and no blank line, for an Application note with a blank name. The first two match the Gherkin exactly. The longest greeting is 46 characters with its blank line, inside the 50 reserved.
- **Subject forms (`C-OM-44` to `C-OM-46`)**: each has four forms (role and company, no role, no company, neither). Referral request: "Referral request for {role} at {company}". Introduction: "Interested in {role} at {company}". Application note: "Applying for {role} at {company}". All are at most 120 characters filled, with fixed parts of 13 to 31 characters. None uses "Re:", "Fwd:" or a past-tense application.
- **Blocked notice**: `C-OM-26` is true with or without a quoted sentence and has no "below". `C-OM-53` is the label only. The deck states that the sentence is model text and never copy.
- **Pause lines**: `C-OM-31` and `C-OM-32` point at no control or place, so they are true when the shell's Resume control is not on screen.
- **Honesty**: no string claims a send, a referral, a relationship or delivery. "Sent" appears only in negations. `C-OM-20` and `C-OM-21` say "no career data was sent", which is exact.
- **PM needs to decide**: `C-OM-53` wording. The PRD's "no fact behind it" is not true for an Ask sentence or a banned-row sentence, so the deck uses "failed Eve's checks". Also whether the estimate-would-cross case needs its own slot (`C-OM-32`).
- **Designer needs to decide**: whether `C-OM-47` shows only when a text exists (decided yes, `CURRENT.md`); confirm the link text "Review cost ceiling" for `C-OM-32` (confirmed). `C-OM-26`'s 36-word budget is settled and "A new run can differ." is back in the string.
- **Frontend and QA**: all character and word limits are in the table. `{kind}` measured at its longest. Subject fallback order and the sr-only ", {kind}" suffix are code, not slots.
- **Blockers**: none for Gherkin or Designer. This deck also has a voice guide (five rules) and a Never list of 15 rows at the top.
