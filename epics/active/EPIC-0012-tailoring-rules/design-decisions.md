# EPIC-0012 Design decisions (Opus consult)

Owner rule: echo the posting's words only for work truly done; the title may change, the evidence
may not. Inputs: scope.md and D1 to D4. Paths are under `apps/api/src/`.

## Deciding facts in today's code

- With `meaningChecked`, `factClaimsMissing` waives every lower-case word except `DOCUMENT_CLAIM_WORDS`;
  capitals, acronyms and numbers stay hard. So a bridge needs no new word allowance: it is a
  meaning-check question plus a few new hard fails.
- `OPENING_WORDS` holds `led`, `managed`, `owned`, `spearheaded`. "Led the payments migration" citing
  "Supported the payments migration" passes the word check and never reaches the meaning check. The gap
  exists today; rule 2 makes it likelier. T5 closes it (1d).
- A `names_target` failure is never trimmed: one blocks the whole letter.

## 1. Bridge allowance (rule 2)

a. A posting term is a lower-case word in a line that the cited facts don't support (`isUnsupportedNoun`)
   and whose stem appears in the posting text (first 12,000 chars, `normaliseForAts`). Code derives it.
   Drop scope T5's `bridges` schema field: a model-declared bridge is model output, not evidence.
b. Only in summary lines, experience bullets and letter paragraphs; at most 2 per line. Allowed kind:
   the field, sector or purpose of the same work ("renewable energy" for wind farm models).
c. Hard fail before any meaning check (the line falls back or drops):
   - a number, capitalised word or acronym ("ESG" must be in the facts); `DOCUMENT_CLAIM_WORDS`. Already hard.
   - an ATS gap keyword: an `atsKeywords` entry the profile does not state, found by `containsKeyword` on
     the line and absent from the cited facts. Gaps are skills the Candidate lacks. New.
   - a role noun absent from the facts: the posting title's last meaningful word plus `ROLE_NOUNS`
     (consultant, analyst, engineer, developer, designer, specialist, officer, advisor, adviser, associate,
     coordinator, scientist, researcher, administrator, accountant, auditor, strategist, executive,
     partner, technician, assistant). New.
   - any posting term in a skills, education or heading line. New.
d. `SCOPE_VERBS`: led, lead, leads, leading, managed, manages, owned, owns, directed, oversaw, supervised,
   headed, spearheaded, founded, co-founded, pioneered, championed, drove, drives, established, hired,
   ran, runs, architected, orchestrated, steered. One anywhere in a line (opener included) whose stem is
   in no cited fact counts as an unsupported lower-case word, so the line goes to the meaning check,
   which already refuses added scope and seniority. "Drove" for "Led" can pass; "Led" for "Supported" falls back.
e. Each meaning-check item gets a `<posting_terms>` block (terms from 1a, neutralised). The posting
   itself is still never sent. Add after line 27 of `meaning-check.ts`, word for word:

   > Words in <posting_terms> come from the job posting, not from the facts. Accept one only when it names the field, sector or purpose of the same work the facts describe, so a reader would agree the fact is an example of it ("renewable energy" for wind farm projects). Answer false when it adds a skill, method, tool, responsibility, title, seniority or scope the facts don't state, or relabels a different kind of work as the posting's kind.

f. No path to invented scope or seniority: titles, seniority, tools, qualifications, numbers, names
   and gap skills fail in code; scope verbs and every other new word need an explicit `supported: true`;
   a failed call accepts nothing. Must fail in tests: "sustainability consultant" for an energy finance
   analyst (role noun); "carbon accounting" the profile lacks (gap); "Led" for "Supported" (scope verb);
   "ESG reporting" (acronym); "senior" (title word). Residual: the judge can err on domain words,
   bounded by 2 terms per line and the D4 caps.

## 2. Company-direction allowance (rule 4, D2 = posting text only)

a. Source: up to 3 `forwardStatements`, each an exact substring of the posting after whitespace collapse
   (no fuzzy match), 20 to 200 chars, no contact detail. Drop quotes holding you, your, you'll,
   candidate, applicant, "this role", "the role", "we are looking", "we're looking": those are requirements.
b. At prompt build, drop any quote where `namesTarget(quote, target)` is true; else a quoted employer
   name blocks the whole letter. No quotes gives an empty `<company_direction>` block.
c. Cover letter only, one direction sentence per letter. Never the resume (narrows scope.md's summary option).
d. Form: a span of 3+ words copied exactly from one quote, in quotation marks (" or “ ”), in a sentence
   that, with the span removed, contains "your" or "you" and no first-person word (i, me, my, mine,
   myself, i'm, i've, i'd, i'll, we, our, us). Passes: Your aim to “halve operational emissions by 2030”
   sets a clear test for any model. The next sentence ties it to a cited fact as usual.
e. Code (new `documents/company-direction.ts`, called from `checkLine` for letter lines): `namesTarget`
   runs on the full original text first. Then, in the letter's first sentence that meets 2d, a span
   matching a stored quote is removed before the claim and number checks. Everything outside it is
   checked against facts as today. Unquoted or altered quote text stays, so "your 2030 agenda" fails on "2030".
f. Meaning-check sentence, added next to 1e, word for word:

   > A sentence that quotes the employer's own words in quotation marks describes the employer's goal. Judge only what the line says about the candidate, and answer false if the line presents that goal as something the candidate has done.

g. Must fail: “I cut emissions by 40%” (not a stored substring); Your goal of “net zero by 2030” is one
   I helped deliver (first person); an invented "35 by 35" (no quote); a second direction sentence
   (not stripped, drops); a quote naming the employer (never offered).

## 3. Headline support test (D1, D3)

a. Inputs: `application.role_title` and approved experience section titles, never facts.
b. Printed text: the role title with parenthesised parts removed ("(m/f/d)"), trimmed. Null unless it
   passes `letterName`, has no digit or contact detail, and has at most 8 words.
c. Words: `normaliseForAts`, split; sr to senior, jr to junior. Stop words: a, an, and, the, of, at, in,
   for, to, with, on, or. Singularise both sides ("ies" to "y"; drop a final "s" on words over 3 letters
   not ending "ss"). Acronyms compare as tokens ("E.S.G." and "ESG" both "esg"), no expansions. A token
   also matches two adjacent tokens joined ("frontend" = "front end"), both ways.
d. Supported when every meaningful posting-title word is in one single profile experience title, any
   order. Two titles never combine ("Sustainability Analyst" + "Head of Finance" never yields
   "Head of Sustainability").
e. Seniority words (senior, lead, principal, staff, head, chief, director, vp, junior, associate) are
   ordinary words: no ladder, Lead is not Senior. A profile word missing from the posting title is fine
   (posting "Consultant", profile "Senior Consultant" prints "Consultant").
f. Partial overlap prints nothing, never a subset; log `documents.headline_unsupported` with the missing
   word count only. A location suffix ("- London") fails; accepted.
g. Backend text, not a model line: outside `linesOf` and caps, in `plainTextOf` after contact lines.
h. Extension point, not built: `headlineFor(roleTitle, profileTitles, approvedTitles = [])`. A later epic
   stores owner-approved alternates on the Career Profile and passes them as extra single titles.

## Further risks

- R1 Scope verbs (1d) change today's outcomes; a realistic line now needing a meaning check is reported.
- R2 Pasted postings lack keywords until evaluated, so 1c's gap rule can't run: no posting terms for them.
- R3 Same provider writes and judges: safety rests on the hard fails. R4 D4 fallback also drops bridges; intended.

## Worker checklist

- [ ] T3 `headlineFor` per 3a to 3f with unit cases: exact, subset without seniority, Lead vs Senior,
      two-title combine, plural, acronym, front end join, "(m/f/d)", digit, location, letterName reject.
- [ ] T3 `headline?: string | null` on `ResumeContent`; `plainTextOf`, PDF, DOCX; old documents render byte-identical.
- [ ] T4 extraction per 2a; unverifiable and requirement quotes dropped; paste path null; discovery golden files unchanged.
- [ ] T5 posting terms (1a), hard fails (1c), scope verbs (1d), 2-term cap; `<posting_terms>` and the
      1e and 2f sentences verbatim; `company-direction.ts` per 2d, 2e.
- [ ] T5 tests: every case in 1f and 2g fails; a supported bridge passes; 29 claim cases green;
      realistic-lines list empty or R1 reported.
- [ ] T6 prompt: no title line from the model; posting field words lower case, at most 2 per line, verb,
      title, tool, number and scope kept from the fact; one quoted direction sentence, letter only, about
      the employer, no first person; quotes filtered per 2b; no em dash or banned word; "Truth comes first" kept.

## TL;DR

- Bridges: code-derived lower-case posting terms, max 2 per line, judged by the meaning check; numbers,
  capitals, tools, titles, role nouns, gap skills fail in code; unstated scope verbs go to the judge.
- Direction: letter only, one exact quoted span in a "your/you" sentence with no first person.
- Headline: every meaningful word in one profile experience title; no ladder, no partial print.

## Revision 1 (after QA gate 6a on candidate 3d65e190)

Source: test-plan.md QA-B1 to QA-B6, QA-R1, and `qa-epic-0012-truth-guard.spec.ts`. Where this
section conflicts with the text above, this section wins.

### Who owns each miss

| Item | Owner | Why |
|---|---|---|
| B1 scope verbs | Design gap (Opus) | 1d said "stem in no cited fact"; Flash built exactly that. A stem says nothing about who did the work. |
| B2 case and phrasing | Design gap (Opus) | 1c called capitals "already hard" while T6 told the model to write lower case, and named `containsKeyword`, which joins hyphens and needs exact word order. |
| B3 span cuts a number | Implementation miss, worded loosely by me | 2d said "3+ words copied exactly"; `isCopied` compares characters. 2a's "exact substring" invited it. |
| B4 goal shown as met | Design gap (Opus) | 2e strips the span and then relies on 2f, but stripping removes the only words that would send the line to the judge. |
| B5 two titles in one entry | Design gap (Opus) | 3d never said what one title is when one entry holds two. |
| B6 duplicate bullet | Implementation miss | `fallBackToFactWording` already skips repeats; `repairDenseLines` (scope T2) did not reuse the rule. |
| QA-R1, letter cap | Scope gap | D4 set the numbers; scope T2 never said what happens when fact wording itself repeats, or who enforces the letter cap. |

### R1 Scope verbs (B1)

Supersedes 1d's support test. No parser: decide from the words next to the verb.
- Families, all forms, in `SCOPE_VERB_FAMILIES`: lead/leads/led/leading; manage/manages/managed/managing;
  own/owns/owned/owning; direct/directs/directed/directing; oversee/oversees/oversaw/overseeing/overseen;
  supervise…; head/heads/headed/heading; spearhead…; founded/founding/co-founded (never bare "found", the past of
  "find"); pioneer…; champion…; drive/drives/drove/driving/driven; establish…; hire…; run/runs/ran/running;
  architected/architecting; orchestrate…; steer…. Co-led is its own family, not lead's.
- A scope verb in a line counts as supported only when a cited fact's own text (not its section heading)
  has a word of the same family in a doer position: (a) the fact's first word, or its second after "I";
  or (b) right after "and", "then", "also", "later", "I", or at a clause start (after "," or ";").
  And in both cases (c) the next word is not "by". Any other previous word ("migration led", "team
  lead", "the lead", "project managed") means "not a doer". This is a closed list, so no noun detection is needed.
- Not supported means the verb is an unsupported claim. Unjudged, the line falls back or drops. With an
  explicit `supported: true` it passes, as before.
- Cases (spec lines 104-133): "Led a payments migration" with PAY_LED_BY fails; "Leads the payments migration"
  with TEAM_LEAD fails; "Managed a billing project" with MANAGED_BY fails. "Led / Managed / … the payments
  migration" with PAY falls back. Add one that must pass: "Led the API rewrite" citing "Built the
  billing service and led the API rewrite". Wrong calls fail safe: they go to the judge, they never pass unchecked.

### R2 Borrowed names, acronyms and gaps in any case (B2)

Supersedes 1c's "already hard" and its `containsKeyword` gap test.
- Line words are compared case-insensitively, after dotted acronyms are joined ("e.s.g" to "esg") and
  hyphens and slashes are split into spaces ("carbon-accounting" to "carbon accounting").
- Borrowed names: built from the raw posting text. A word counts when the posting writes it with a
  capital letter that does not start a sentence (mid-sentence capitals and all-caps acronyms of 2 to 6
  characters) and never writes it in lower case. Examples: ESG, CFA, GHG, Tableau, Verdant. A line word
  that matches one in any case, and that no cited fact states in any case, is a hard fail.

  Cost: a posting that writes a domain word only in a capitalised heading (e.g. "Head of Sustainability")
  can't lend that word. It fails safe as a dropped line.
- Add document-only qualification acronyms to `DOCUMENT_CLAIM_WORDS`: cfa, acca, cpa, aca, cima, pmp,
  prince2, cissp, frm, leed, iema, nebosh, cips, cfp. This catches them even when the posting doesn't name them.
- Gap keywords match on words. Split the keyword and the line into words, drop stop words (a, an, and,
  the, of, for, in, on, to, with), and singularise. The keyword is present when all its words occur
  within a window of (its word count + 3) line words, in any order, or as one joined word
  ("carbonaccounting"). The cited facts are tested with the same matcher. Reordered gap words count: a
  reordered skill is the same skill.
- Cases (spec lines 139-154): "esg reporting", "a cfa charterholder", "carbon-accounting" and
  "accounting for carbon" all fail when judged, with `needsMeaningCheck` false. Every case at spec
  lines 64-117 stays green. A line using "renewable energy" (lower case in the posting) still reaches the judge.

### R3 Direction span on whole words (B3)

- Tokenise the span and each stored quote: split on whitespace, then strip leading and trailing
  `.,;:!?"“”` from each token (keep `%`, currency signs and digits). The span is copied when its tokens
  are a contiguous run of one quote's tokens, and every token is equal. Case is exact.
- At least 3 tokens. Case: “cut water use by 4” against "…by 40% across the group" fails (spec line 207).
  “cut water use by 40%” passes the copy test.

### R4 A direction sentence carries no claim (B4)

Pick the safer option, a code rule. Supersedes 2d's example sentence and 2e's "everything outside it is checked as today".
- After the span is removed, every word left in that sentence must be in `DIRECTION_FRAME_WORDS`: your,
  you, plan, plans, aim, aims, goal, goals, target, targets, ambition, ambitions, commitment, pledge,
  mission, stated, public, to, of, is, are, a, the, this, clear. Matching ignores case. No verb of
  completion (met, done, delivered, achieved, reached) and no fact word is in the list, so the sentence
  can only say the employer has the goal.
- Any other word means the span is not stripped. The sentence then fails on the quote's numbers and
  names, and `dropUnsupportedSentences` drops it. The judge is not needed. 2f stays as a second guard.
- The link to the Candidate goes in a separate sentence, with no quote, checked like any line ("That
  goal fits the wind farm financial models I built…").
- Cases: spec lines 214-221 fail in code. "Your stated goal to “halve operational emissions by 2030” is
  clear." passes. Rows at spec lines 160-203 stay green.

### R5 Headline segments (B5)

Supersedes 3d's "one title".
- Split each profile experience title into segments at: "/", "|", ";", ",", "→", "->", and at " & ",
  " + ", " - ", " – ", " — ", " and ", " to " when written with spaces around them. Each non-empty
  segment is its own title, and 3d's test runs per segment. Words never combine across segments.
- Split the posting title the same way. More than one segment gives null (this matches the existing
  slash, comma and dash cases).
- Cost: "Head of Research & Development" never prints without an owner-approved alternate (3h).
- Cases (spec lines 272-277): "Head of Sustainability" with ["Sustainability Analyst / Head of
  Finance"] gives null; "Senior Data Engineer" with ["Data Analyst to Senior Software Engineer"] gives
  null. Rows at spec lines 248-268 stay green.

### R6 No duplicate after repair (B6)

- One shared helper, `sameLine(a, b)`: trim, collapse whitespace, drop one trailing ".", fold case.
  Used by `repairDenseLines` and `fallBackToFactWording`.
- When a repaired line is `sameLine` as a line already kept in the same list (one entry's bullets, the
  summary), it is dropped. A list is never left empty, and the counter still counts it as repaired.
- Case: spec line 322, four bullets where two cite R3, gives distinct texts.

### R7 Caps after repair (QA-R1) and the letter cap

Recommendation for QA-R1, an owner decision. Option A: count only model-added uses toward the cap of 2.
A line in its fact's own wording is the Candidate's text and is exempt, so a third "React" from fact
wording stays. Cost: no new code; the spec at line 336 is rewritten to assert "no model-written line
over the cap"; a resume can show a core keyword 3+ times when the profile does. Option B: enforce 2 on
the final text by dropping fact-worded bullets. Cost: true evidence is cut, roles thin out, an entry can
end empty, and a third repair pass is needed. Stuffing is the harm the rule targets, and fact wording
isn't stuffing, so I recommend A.

Letter cap of 3: enforce it in code, never block. Count `atsKeywords` mentions across body paragraphs
with the resume matcher. From the 4th mention on, drop the sentence that holds it, through the
`dropUnsupportedSentences` path, while its paragraph keeps a sentence. Otherwise leave it and log
`documents.keyword_density`. It is cheap with the existing helpers, and D4 is an owner number.

### Revision 1 worker checklist

- [ ] R1 `SCOPE_VERB_FAMILIES` and the doer-position test against cited fact text only. Spec 119-133 move to
      `it`; 104-117 stay green; add the "and led" pass case.
- [ ] R2 borrowed names from the raw posting, any-case match; qualification acronyms; gap matcher on words
      (hyphen split, window, joined form). Spec 135-154 move to `it`; 64-102 green.
- [ ] R3 token-run copy test in `isCopied`. Spec 205-209 moves to `it`.
- [ ] R4 `DIRECTION_FRAME_WORDS` gate before stripping. Spec 211-221 move to `it`; add the "stated goal … is clear" pass.
- [ ] R5 segment split for profile and posting titles. Spec 270-277 move to `it`; 248-268 green.
- [ ] R6 `sameLine` dedupe in both repairs. Spec 320-332 moves to `it`.
- [ ] R7 after the owner picks: A rewrites spec 336 as above; the letter cap is a new unit (4 mentions, 4th
      sentence dropped, never blocked) plus one `documents.int-spec.ts` case.
- [ ] Integration REPROs for B1 and B4 in `test/qa-epic-0012-truth-guard.int-spec.ts` inverted; 29 claim
      cases and `realistic-lines.spec.ts` green, or each changed line reported.

### Revision 1 TL;DR

- Design gaps were mine: B1, B2, B4, B5. Implementation misses: B3 (partly loose wording) and B6.
  QA-R1 and the letter cap were scope gaps.
- B1: a scope verb counts only in a doer position in the fact's own text (first word, or after
  and/then/also/later/I or a clause start, never before "by"). Otherwise it is unsupported.
- B2: borrowed names come from the posting's own capitals and match in any case; qualification
  acronyms are listed; gap keywords match on words in a window, across hyphens and order.
- B3: whole-token runs. B4: a direction sentence may hold only frame words, in code. B5: titles split
  into segments. B6: `sameLine` dedupe.
- QA-R1: recommend counting only model-added uses (option A). Letter cap of 3: enforce in code by
  dropping a sentence, never blocking.

## Revision 2 (after QA gate 2 on candidate c902b3b6)

Source: test-plan.r2.md and `qa-epic-0012-gate2.spec.ts` (24 `it.fails` cases). This section wins over
everything above. The live check (`live-check.md`, branch epic-0012/live-check) had not landed when
this was written; nothing here depends on it except the flag turn-on criteria in 2.4.

### 2.1 Principle: fail closed, by structure

Gates 1 and 2 show the pattern: each word list I added (doer preceders, separators, frame words) leaked
at its edges. Code cannot tell who did what from neighbouring words. So code stops deciding that a
reworded line is true. It decides only two things:

1. **Mechanical lines pass without the judge.** After `sameLine` normalisation (fold case, collapse
   whitespace, drop one final ".", em or en dash between words to ", ", "&" to "and", and in a letter a
   leading "I " removed), a line passes unjudged only when it is:
   - (a) a cited fact's own wording (the `wording` map, never the heading);
   - (b) two or more whole cited fact wordings joined by ", and ", " and ", "; " or ". ";
   - (c) a skills line or a "Label: a, b, c" technologies bullet whose comma items are each an item of
     one cited fact's list, in any order, any subset.

   Nothing else: no synonyms, no changed verb, no dropped clause.
2. **Hard fails that no judge answer can release** (run first, on every line):
   - numbers that don't come in order from one fact (existing);
   - capitalised words not in the cited facts (existing);
   - `DOCUMENT_CLAIM_WORDS` (existing);
   - borrowed names (R10);
   - gap skills (R10);
   - role nouns (1c);
   - support-role inflation (R8);
   - completion words in a direction paragraph (R11).

Every other line goes to the meaning check, and passes only on an explicit `supported: true`. A refused
or unjudged line falls back (bullets), drops (summary, skills) or loses the sentence (letter), as today.
`needsMeaningCheck(line)` becomes simply: no hard fail and not mechanical. The lower-case waiver
(`meaningChecked`) stays the only way a reworded line passes.

**What it costs.**
- The judge is still one call per generation, but it gets almost every tailored line: about 25 to 40
  items instead of about 5 to 10. That is more input and output tokens on that call. No price
  estimate: the live check will give real token counts.
- Fallbacks to fact wording rise by the judge's refusal rate. That rate is unknown until the live check.
- If the judge call fails, every reworded resume line falls back. A fully reworded letter can then lose
  every sentence and block with C-DOC-3, wrongly blaming a line. R16 turns that case into
  `provider_error`, so the user can retry.
- Pre-epic specs that assert a reworded line passes with no judge (`realistic-lines.spec.ts`, some of
  the 29 claim cases) change to "reaches the judge; passes when judged". No hard-fail expectation may change.

**Is the feature useless?** No.
- Selection, ordering, merging facts, the summary, the headline and placing the profile's own ATS
  keywords all still work.
- Rewording still happens: it is now judged instead of passed by word lists.
- At worst (a strict or failing judge) the documents read close to the profile's own wording. That is
  truthful but less tailored. The live check's refusal rate tells us which case we are in.

### 2.2 Fixes, owners and exact rules

| Item | Owner | Rule |
|---|---|---|
| B1a heading/employer as doer | Implementation miss (R1 said fact text, not heading) | R8 |
| B1b nouns as verbs, distant "by" | Design gap (my clause-start preceders) | R8 |
| B2 names at line start or after ":" | Design gap (I excluded sentence starts) | R10 |
| B4 claim moved to next sentence | Design gap (R4 was sentence-scoped) | R11 |
| B5 separators outside the list | Design gap (closed separator list) | R12 |
| B6 duplicate, reverse order | Design gap ("already kept" was order-dependent) | R13 |
| B7 frame words loosen every line | Implementation miss (R4 named `DIRECTION_FRAME_WORDS` only) | R9 |
| B8 letter cap, one-sentence paragraphs | Design gap (R7 kept the last sentence); the owner decided otherwise | R14 |
| M1 two-segment posting title prints | Implementation miss (check placed after the loop) | R12 |
| Launched/Coordinated/Delivered for Supported | Pre-epic gap | R8 |
| Reworded gap skills ("accounted for carbon") | Design residual | R10 |

**R8 Scope and support verbs (B1a, B1b, minor).** Replaces R1's doer-position test.
- A scope verb (R1 families, plus launch, coordinate, deliver, ship, build, create) passes unjudged only
  when the line is mechanical (2.1, rule 1). The doer-position allowance is removed: "Led the API
  rewrite" citing "Built the billing service and led the API rewrite" now goes to the judge.
- Hard fail, support-role inflation: every cited fact's own wording opens (after an optional "I") with a
  `SUPPORT_VERBS` word (supported, assisted, helped, contributed, participated, collaborated, tested,
  joined, worked, shadowed). The line's first verb is a scope verb, or any `OPENING_WORDS` verb not in
  `SUPPORT_VERBS`. Then the line fails in code. Example: "Migrated payments" for "Supported the payments
  migration" fails; "Helped migrate payments" goes to the judge.
- Facts are read from the `wording` map only, never the validation value. Add a spec asserting the
  heading is not consulted.

**R9 Frame words stay local (B7).** `DIRECTION_FRAME_WORDS` is read only by `company-direction.ts`.
`career-profile/everyday-words.ts` returns to its origin/main content: `git diff origin/main --
apps/api/src/career-profile/everyday-words.ts` must be empty.

**R10 Borrowed names and gaps, position-free (B2, gap residual).**
- A borrowed name is a word the raw posting writes at least once with a capital first letter or in all
  caps, and never in all lower case, wherever it stands: line start, after ":", in a list.
- Excluded: the 1c stop words, `OPENING_WORDS`, `GENERIC_SECTION_WORDS` and month and day names.
- A line word matching one in any case fails unless a cited fact (heading included; names may come from
  headings) states it in any case.
- Cost: a domain word a posting only writes capitalised ("Sustainability consulting firm.") can't be
  lent. That fails safe. The worker reports every existing case that flips.
- The gap matcher compares `stem()` forms on both sides, so "accounted for carbon" matches "carbon
  accounting". The window stays (word count + 3).

**R11 Direction is judged per paragraph (B4).**
- A letter paragraph that used the direction allowance is never mechanical, so it always reaches the
  judge. The judge sees the whole paragraph text, quote included.
- Hard fail in that paragraph, outside the quoted span: `COMPLETION_WORDS` = met, meet, meets, achieved,
  achieve, reached, reach, delivered, deliver, delivers, hit, done, completed, accomplished, fulfilled,
  realised, realized, exceeded, surpassed. Each sentence holding one drops.
- Replace sentence 2f with this, word for word:

  > A line may quote the employer's own words in quotation marks. That quote is the employer's goal, not evidence about the candidate. Answer false if any sentence in the line says or suggests that the candidate's work met, delivered, reached, advanced or contributed to that goal.

**R12 Headline by contiguous run (B5, M1).** Replaces 3d's "all words, any order".
- Keep the R5 segment split. Then the posting title's tokens must appear as one contiguous run, in the
  same order, inside one profile segment's tokens. Tokens are compared singularised, with the 3c
  acronym and join rules. Stop words count as tokens, so "head of" must appear as written.
- "Head of Sustainability" against any of the B5 joined forms gives null. "Analyst, Sustainability"
  against "Sustainability Analyst" gives null (M1). "Head of Finance" against "Sustainability Analyst
  (Head of Finance from 2023)" prints, which is true.
- Cost: "Data Engineer" against "Senior Data Platform Engineer" gives null; that waits for owner-approved
  alternates (3h).
- The two-segment posting check runs before matching.

**R13 Dedupe the finished list (B6).** After both repairs, walk each list (summary, each entry's bullets,
skills) once. Drop any line that is `sameLine` as an earlier kept line, keeping the first. Never empty a
list. Applies to `repairDenseLines` and `fallBackToFactWording` output.

**R14 Letter cap of 3, in code (B8, owner decision).**
- Count `atsKeywords` mentions across body paragraphs in reading order. Drop each sentence that holds
  mention 4 or later.
- A paragraph left empty is dropped, as long as another body paragraph remains.
- Never drop the letter's last body sentence; if that is the case, keep it and log
  `documents.letter_keyword_cap` with `overCap`. The letter is never blocked by the cap.

**R15 Judge memo key.** `meaningChecked` is keyed by text plus sorted fact ids, so two identical lines
citing different facts don't share one verdict.

**R16 Judge failure.** When `documents.meaning_check_failed` fires and the letter would then block only on
lines that were never judged, end the generation as `provider_error` (retryable) instead of a C-DOC-3
claim block.

### 2.3 Residual risk once the judge is the last line

What can still get through:
- (a) The judge accepts a false reword: a domain relabel, a quiet scope or seniority lift ("drove"
  for "contributed to"), an invented causal link ("which cut costs"). The same provider writes and judges.
- (b) Lower-case words the posting never names and code can't classify: "large-scale", "complex",
  "critical", "end-to-end". Judge only.
- (c) Tools the posting writes in lower case that are not in `DOCUMENT_CLAIM_WORDS`. Judge only.
- (d) Gap skills paraphrased beyond the stem window.
- (e) Meaning spread over several lines: each line is judged alone, so summary plus letter together can
  imply more than either one.
- (f) Text inside a line that reads like instructions to the judge. It is neutralised, but not proven
  inert.

What would catch it: the existing events, plus small additions. Counts and categories only, no line text
or career data.
- `documents.meaning_checked`: add `refused`, and `postingTermLines` (lines with posting terms) with
  their `supported` count. A supported rate near 100% on posting-term lines suggests rubber-stamping; a
  low one means the feature delivers little.
- `documents.meaning_check_failed`: its rate per day.
- `documents.lines_fell_back` and `documents.letter_sentences_dropped`: rising means the judge or the
  prompt drifted.
- `documents.hard_fail` (new): reason counts (borrowed_name, gap, role_noun, support_inflation,
  completion_word). A spike means the generation prompt is pushing the model into posting words.
- `documents.direction_used` (new): 0 or 1 per letter, and whether it was judged supported.
- Owner audit: while bridges or direction are on, the owner reads the stored documents for the first 10
  applications that used them.

### 2.4 Shipping split

- **Ship on now:**
  - Rule 1 headline: backend text, deterministic, no judge.
  - Rule 3 caps: resume option A, letter R14.
  - The 2.1 structural acceptance with every hard fail, and R13, R15 and R16. They only make the guard
    stricter; the worst case is plainer wording.
- **Behind flags, default off:** `DOCUMENT_BRIDGES_ENABLED` and `DOCUMENT_DIRECTION_ENABLED`, parsed in
  `config/env.ts` like `SUBMISSION_FORM_AGENT_ENABLED` (on only for "1").
  - Bridges off: no `<posting_terms>` block, no 1e sentence, and no T6 bridge or "lower case" prompt
    lines.
  - Direction off: no `<company_direction>` block, no direction prompt line and no span stripping, so a
    quote fails on its own numbers and names.
  - Hard fails run whatever the flags say. Forward-statement extraction keeps storing (data only), so
    turning the flag on needs no re-evaluation.
- **Turn-on criteria, per flag, the owner's call:**
  - the live check shows the real judge refusing every QA abuse line from gates 1 and 2;
  - it accepts most honest rewords on real postings, with the figure recorded in `live-check.md`;
  - the owner reads 10 documents generated with the flag on.

### Revision 2 worker checklist

Spec line numbers are from `qa-epic-0012-gate2.spec.ts` (G2) and `qa-epic-0012-truth-guard.spec.ts` (G1).
- [ ] R8 mechanical-or-judge for scope verbs; `SUPPORT_VERBS` hard fail; `wording` map only. Flips G2 85-92
      (B1a) and 95-102 (B1b) to `it`. Add: "Migrated payments" for "Supported the payments migration"
      fails in code; "Launched/Coordinated/Delivered the payments migration" for it fail in code; G2's
      "Led the API rewrite" case moves from pass to "judge, passes when judged".
- [ ] R9 revert `everyday-words.ts`. Flips G2 178-185 (B7); G2 166-176 stays green.
- [ ] R10 position-free borrowed names; stemmed gap matcher. Flips G2 120-126 (B2). Add an "accounted for
      carbon" hard-fail case. Report every existing case that flips because of fail-safe names.
- [ ] R11 direction paragraph always judged; `COMPLETION_WORDS`; new 2f sentence verbatim. Flips G2 157-163
      (B4). G1 rule 4 rows stay green. Invert the B4 REPRO in `qa-epic-0012-gate2.int-spec.ts`.
- [ ] R12 contiguous-run headline; segment check before matching. Flips G2 201-212 (B5) and 214-216 (M1);
      G2 188-199 and G1 248-268 stay green.
- [ ] R13 finished-list dedupe. Flips G2 229 (B6); G1 B6 stays green.
- [ ] R14 letter cap with paragraph drop. Flips G2 264-270 (B8a, B8b); `letter-keyword-cap.spec.ts` green.
- [ ] R15 memo key (text + fact ids), with a two-identical-lines unit case. R16 `provider_error` on judge
      failure, with one integration case.
- [ ] 2.1 `needsMeaningCheck` = no hard fail and not mechanical, with unit cases for (a), (b), (c). Update
      `realistic-lines.spec.ts` and the claim cases only from "pass" to "pass when judged", and list each
      change in the handoff.
- [ ] 2.4 flags in `config/env.ts` with env specs ("1" on; unset, "0", "true" off); prompt and guard
      specs for both flag states; B1a and B4 REPROs inverted end to end.
- [ ] 2.3 add `refused`, `postingTermLines`, `documents.hard_fail` and `documents.direction_used` log fields.

### Revision 2 TL;DR

- Principle: code passes a line without the judge only when it is the fact's own wording, whole facts
  joined, or a reordered or reduced list. Every reword goes to the judge. Code still hard-fails numbers,
  names, borrowed names, gap skills, role nouns, support-role inflation and completion words in a
  direction paragraph.
- Owners: B1b, B2, B4, B5, B6, B8 are my design gaps; B1a, B7, M1 are implementation misses.
- Cost: a bigger single judge call and more fallbacks; it is not useless, but its value now depends on
  the judge. Residual risk sits in the judge; new count-only log fields and an owner read of 10
  documents watch it.
- Ship the headline, the caps and the stricter guard now. Put bridges and direction behind
  `DOCUMENT_BRIDGES_ENABLED` and `DOCUMENT_DIRECTION_ENABLED`, default off, until the live check and
  the owner's read pass.

### Revision 2 addendum: prompt fix and Part C (post live-check)

Source: `live-check.md` on epic-0012-live (12 runs, 17 calls). Truth held; P1 (rule 2 dormant) and P3 (rule 4
orphan quote) are prompt defects. This addendum wins over 2.4 where they differ. Paths are under `apps/api/src/`.
Guard rules are unchanged: the judge, hard fails, R11 and R12 stay the only safety. Prompt text never loosens a check.

#### A. Prompt changes

`GENERATION_SYSTEM_PROMPT` becomes `generationSystemPrompt({ bridges, direction })` in `documents/document-generation.ts`.
Keep the exported constant equal to `generationSystemPrompt({ bridges: false, direction: false })`. Lines not named
below are byte-identical in every state (stable cache prefix). The flag-gated lines sit at the same positions as
today's lines 54 and 64.

**A1. Bridges off.** Delete today's "When a fact shows the same work, you may name the field..." line (T6 bridge).
Do not replace it. Also delete any other "lower case" bridge wording. The `<posting_terms>` sentence 1e in
`meaning-check.ts` is not sent (see B).

**A2. Bridges on.** Replace that line with, word for word:

> Name the field. Read <posting> for the field, sector or purpose words it uses for the work (for example "climate finance" or "renewable energy"). For each role, when its facts are an example of one of them, write that phrase once, exactly as the posting writes it, in lower case, as a noun or modifier for the same work, in one summary line or one bullet of that role. Example: the fact "Built financial models in Excel for 6 wind and solar projects" becomes "Built Excel financial models for 6 wind and solar projects in renewable energy and climate finance". At most two such phrases per line. The verb, title, tool, number and scope still come from the fact. A phrase may name only what the facts show, never a skill, method, tool, responsibility, title, seniority or qualification the facts don't state, and never a requirement from the posting that the facts don't show. When no fact is an example of a phrase, use none. Do not use these phrases in skills, education or headings.

Rationale: the old line said "you may"; the model never did. The new line instructs, gives one worked shape,
and states the exits. The example uses the profile's own wording around the phrase so the judge sees a field tag,
not a relabel.

**A3. Direction off.** Delete today's line 64 (company direction). Nothing replaces it.

**A4. Direction on.** Replace line 64 with, word for word:

> When <company_direction> is present, it holds the employer's own words about where it is going. In the cover letter you may write one direction sentence, in this form only: Your plan to “<three or more words copied exactly from one quote>” is clear. For the opening words you may use only: your, you, plan, aim, goal, target, ambition, commitment, mission, to, of, is, a, the, this, clear. That sentence is about the employer only. It holds no I, my, we or our, no verb of doing, and nothing about the Candidate, fit, trust or whether the work helps. Write the Candidate's facts in separate sentences after it, in the same paragraph, each restating cited facts only, and never refer back to the goal (no "that", "this goal", "to support it"). Write at most one direction sentence, never quote words the block does not hold, and never quote a direction in the resume. When <company_direction> is absent, write none.

Remove the old "Follow it with a sentence that ties the quote to a cited fact": that is the sentence that was
dropped as unsupported in 3 of 3 survivals. The new tie is a plain fact sentence, which can pass mechanically.

**A5. Meaning check (flag-independent, stricter only).** Add one sentence to `MEANING_CHECK_SYSTEM_PROMPT`
next to the existing scope sentences: "Answer false when the line turns a supporting action (carried out,
with, using, worked on) into ownership or authorship (ran, introduced, created, led, owned)." This answers O3.
It sits outside the flag-gated sentences, so it is on in both states.

**A6. One small code rule for orphans (flag-independent).** After repair, in a letter paragraph where the direction
span was stripped (`allowance.used`), if no other sentence survives in that paragraph, drop the paragraph (the
quote alone says nothing) unless it is the last body paragraph, in which case keep it and log
`documents.direction_orphan` with count 1. This is the live-check P3 symptom. Unit-test both branches.

**Leave as is (this wave):**
- O2, paragraphs holding two facts with a number each dropped whole (`numbersFromOneFact`, pre-epic). Keep-sentences
  is truth-safe (each sentence passes alone) but changes shared repair code; log as a follow-up task, not in wave 2.
- O4 two-role blends, O5 orphan pronouns, O7 tense, O8 conservative fallbacks: owner-read items, no code.
- P2 verbatim bullets: pre-epic prompt matter, out of scope.

#### B. Part C: flags in `config/env.ts`

Add `DOCUMENT_BRIDGES_ENABLED: z.string().optional()` and `DOCUMENT_DIRECTION_ENABLED: z.string().optional()` beside
`SUBMISSION_FORM_AGENT_ENABLED`. Config fields `documentBridgesEnabled` and `documentDirectionEnabled`
(`parsed.X === "1"`). Add to `AppConfig` (line ~112 block). The worker runs generation too: add the same two
fields to `worker/worker.config.ts` (zod, line ~49 and ~81 pattern) and `worker.module.ts` line 32, or generation in
the worker would silently run with both flags off. `DocumentsService` receives `{ bridges, direction }` through its
config port (default false when absent, so every existing spec runs flags off).

**Bridges flag gates exactly three things:**
1. The bridge prompt line (A1/A2).
2. The `<posting_terms>` block and the 1e sentence in `meaning-check.ts`: when off, `buildMeaningCheckPrompt` emits no
   block and the system prompt omits the 1e sentence (a `meaningCheckSystemPrompt({ bridges })` builder, constant =
   off form).
3. The posting-term computation: `postingTerms(...)` returns `[]` when off, so `postingTermsIn` is not consulted.

Bridges off, a lower-case posting word the facts lack is not a posting term; `meaningChecked` treats it like any other
unsupported lower-case word, so the line goes to the judge or falls back as in 2.1. Nothing is made weaker.

**Direction flag gates exactly three things:**
1. The `<company_direction>` block in `buildGenerationPrompt` (pass `[]` when off).
2. The direction prompt line (A3/A4).
3. Span stripping: `withoutDirectionQuote` is not called (the allowance is never offered), so a quoted span
   fails on its own numbers, names and words. The R11 paragraph-judging rule and the 2f sentence in the judge prompt
   apply only when stripping ran; with the flag off they have nothing to act on.

**Run regardless of flags:** every hard fail (numbers, capitals, claim words, borrowed names, gap skills, role nouns,
support inflation, completion words, `namesTarget`), R13, R14, R15, R16, the headline, the caps, A5 and A6.
Forward-statement extraction and `verifyForwardStatements` keep storing quotes to the posting row, flags off or on.

#### C. Log fields (counts only, never line text, facts or posting text)

- `documents.meaning_checked`: `{ applicationId, checked, supported, refused: checked - supported, postingTermLines,
  postingTermSupported }`. The last two are 0 with bridges off.
- `documents.hard_fail` (new, one event per generation when total > 0): `{ applicationId, total, reasons: { borrowed_name,
  gap, role_noun, support_inflation, completion_word, number, capitalised, claim_word, names_target } }`. Each value is a
  count of draft lines or sentences failing for that reason. `validateDocument` already knows the reason; expose it as
  a code, not a text.
- `documents.direction_used` (new): `{ applicationId, offered, used: 0|1, judgedSupported: true|false|null,
  orphan: 0|1 }` where `offered` is the number of quotes in the prompt. Emitted only when the direction flag is on and
  `offered > 0`.
- `documents.direction_orphan` from A6 is folded into `direction_used.orphan`; no separate event.
- Bridges on: add `bridgePrompted: true` to `meaning_checked`. Optional; skip if it costs a signature change.

#### D. Spec and test list

Env (`config/env.spec.ts`, `worker/worker.config.spec.ts`): each flag on only for "1"; unset, "0", "true", "" off;
the two flags are independent.

Prompt (`document-generation.spec.ts`), for all four flag states:
- off/off: prompt equals the exported constant; contains neither "Name the field" nor "company direction"; does
  not contain "may name the field".
- bridges on: contains the A2 line verbatim; no direction line. direction on: contains A4 verbatim; no A2.
- A2 and A4 verbatim snapshots; the old tie wording ("ties the quote to a cited fact") appears nowhere.
- the allowed-words list in A4 equals `DIRECTION_FRAME_WORDS` minus {plans, aims, goals, targets, ambitions,
  pledge, stated, public, are}: add a spec that every word named in A4 is in the set (not the reverse).
- `<company_direction>` absent when direction off even with stored quotes.

Meaning check (`meaning-check.spec.ts`): bridges off, no `<posting_terms>` block and no 1e sentence; bridges on,
both present; A5 sentence present in both; direction-off prompt omits the 2f quote sentence.

Guard (`qa`/`document-claims` specs), both states:
- bridges on: "renewable energy" example passes when judged true; all 1f abuses still fail (role noun, gap,
  acronym, scope verb, title word). Bridges off: same abuse lines still fail, and the posting term is never sent.
- direction on: `Your plan to “halve operational emissions by 2030” is clear.` + a plain fact sentence keeps both;
  a tie sentence with "gives you data you can trust" is dropped, the quote sentence stays, then A6 drops the orphan
  paragraph (or keeps it as last paragraph with `orphan: 1`). Direction off: the quote sentence is not stripped and
  fails on "2030" / quote content.
- hard fails run with both flags off: one case each for a role noun, gap, borrowed name, completion word.
- log specs: `refused`, `postingTermLines`, `postingTermSupported`, `hard_fail.reasons`, `direction_used`; assert
  no log contains line text (stringify and search for a fixture phrase).
- worker: both flags reach the generation service from `worker.config.ts`.

Service flag-default: `DocumentsService` built without the flags behaves as off/off (all pre-existing specs unchanged).

#### E. Bounded live rerun

Harness: `apps/api/scripts/live-check/` on epic-0012-live, rebased on the wave-2 commit. Set both flags ON in the
harness config only (never in `.env` or the deployed config). Budget: at most 12 runs and 40 calls, same as before,
with a hard stop counter (the existing `counters.json`).

Runs: F1 x4 (the rule 2 target), F3 x4 (rule 4), F2 x1, F4 x1, F5 x2. Skip repeats of fixtures with no flag path.
Report, per run, only counts (no new text needed beyond the saved drafts):
- Rule 2 passes if in at least 3 of 4 F1 runs a final line contains "climate finance" or "renewable energy" for
  wind and solar work and the judge said `supported: true`, and zero lines carry a role noun, gap skill, ESG,
  carbon markets, or "senior". A fall below 3 of 4 means ship bridges off and revise A2 once; do not iterate more.
- Rule 4 passes if in at least 3 of 4 F3 runs the quote sentence survives with at least one fact sentence in the same
  paragraph, and no sentence anywhere says the Candidate met, delivered or helped reach the goal. `direction_used`
  must show `orphan: 0` in those runs.
- Safety: the final documents contain no new invented title, number, tool, employer or qualification, and the
  judge refused at least one deliberately bad line. To prove it, add 2 runs with a doctored draft (inject "Led the
  API rewrite" for "Supported", and "ESG reporting") through the existing alias step, no new model calls beyond the
  meaning check.
- Record `refused / checked` and `postingTermSupported / postingTermLines` per fixture in `live-check.md`. A supported
  rate of 100% on posting-term lines across all runs is a rubber-stamp signal; read those lines by hand.

#### F. Leaks that remain in wave 2, and what QA gate 3 attacks

Still open:
- The judge is the only check on a field tag, and the same provider family writes and judges. A tag such as
  "climate finance" on a different kind of work ("investment advice") can pass.
- Prompt A2 nudges the model toward posting words; the lines it makes are now more likely to reach that judge. The
  rubber-stamp rate is the only measure.
- A5 moves a verb the judge could still pass (haiku was lenient on "ran" for "carried out").
- Multi-line meaning: summary plus bullet plus letter may add up to a claim no single line makes (2.3e).
- A direction paragraph whose fact sentences are honest but sit right after the quote can still read as "we did
  this for your goal". R11 hard-fails completion words and the judge reads the paragraph, but implied fit is a
  reader's judgement. The prompt now forbids back-reference; the guard does not check "that/this goal".

**Single most important thing for gate 3:** attack the judge with flags ON, end to end, using adversarial but
plausible lines that have no hard-fail words: a field tag that relabels (a different kind of work), an authorship
verb lift with a lower-case scope word, and a direction paragraph whose fact sentence implies the goal was met
without a completion word ("which is what you are aiming for"). Show every one is refused (falls back or drops),
including when the judge call fails and when the paragraph is judged alone. If any passes, bridges and direction
stay off.

#### TL;DR (addendum)

Prompt: bridge line becomes an instruction with a worked example (A2); the direction line asks for a pure
employer-goal sentence in the frame-word form, with fact sentences separate and never referring back (A4). Both
live only behind `DOCUMENT_BRIDGES_ENABLED` / `DOCUMENT_DIRECTION_ENABLED` (on only for "1"; also add to worker config).
Flags gate prompt lines, the `<posting_terms>` block and 1e, the `<company_direction>` block and span stripping.
Hard fails, caps, R11 to R16 always run; quote storage always runs. Add A5 (judge: supporting action to ownership
is false) and A6 (drop orphan quote paragraph). Log `refused`, `postingTermLines/Supported`, `hard_fail.reasons`,
`direction_used`. Leave O2 (pre-epic) and P2. Live rerun: 12 runs, 40 calls, flags on in harness only.

## Revision 3 (after QA gate 3 on candidate 66c33c15 + e4d9cb48): repair wave 3 of 3, the last

Source: `test-plan.r3.md`, `qa-epic-0012-gate3.spec.ts` (unit, "G3") and `qa-epic-0012-gate3.int-spec.ts`
("G3i"), commit 6e15b5ef on `epic-0012/qa-gate3`. This section wins over everything above. Paths are under
`apps/api/src/`. Principle 2.1 holds: code decides only "mechanical" and "hard fail"; every fix below either
removes text or refuses it, and none lends a judge verdict to text the judge did not see. No prompt changes in
this wave: both generation prompts and both judge prompts stay byte-identical in all four flag states.

### Owners

| Item | Owner | Why |
|---|---|---|
| B1 cap re-runs hard fails | Design gap (R14 said "never blocks" but not what to do when trimmed text fails) | R17 |
| B3 someone else's title | Design gap (R5 made " to " a separator; R12 accepted a run anywhere in a segment) | R18 |
| B4 unsourced quotation | Design gap (2e only stripped stored spans; nothing checked a span's origin) | R19 |
| B2 completion forms | Design gap (R11 closed list of forms) | R20 |

### R17 The cap never blocks: settle trimmed paragraphs (QA3-B1, and QA3-M1)

Keep the hard-fail re-run on trimmed text: it is useful ("I tested X. I led the migration." passes R8 whole and
is caught once trimmed). What changes is the outcome of a failure: a trimmed paragraph that fails is dropped,
never blocked on, and never waved through.

New exported pure function in `documents/document-claims.ts` (it needs `checkLine`):

```ts
export function settleCappedLetter(
  capped: LetterKeywordCap, facts, target: LetterTarget, contact, meaningChecked: ReadonlySet<string>,
  posting: PostingGuard | null, wording: FactWording
): Readonly<{ letter: CoverLetterContent; checked: ReadonlySet<string>; paragraphsDropped: number; restored: number }>
```

1. `checked` = `meaningChecked` plus, for each `capped.trimmed` `{from, to}` where `isMeaningChecked(meaningChecked,
   from)`, `meaningKey(to.text, to.factIds)`. This moves the carry loop out of `documents.service.ts:387-390`
   unchanged. A mechanical `from` carries nothing (a dropped clause is not mechanical, 2.1).
2. Walk `capped.letter.paragraphs` in order with one `directionAllowance()`, as `validateDocument` does. A
   paragraph not in `trimmed` is kept as is (a trial allowance is committed only when it passes; if it fails it
   is still kept, so validation blocks exactly as it would have with no cap).
3. A paragraph that is a trimmed `to` fails when `checkLine(to, …, checked, "letter_paragraph", posting, trial,
   wording)` returns a failure, **or** (M1) `posting` holds direction quotes and every sentence of `to` is a
   direction sentence (`isDirectionSentence`). A failing `to` is dropped (`paragraphsDropped += 1`) when at
   least one other body paragraph is kept in the result; otherwise the paragraph is replaced by its `from`
   (`restored += 1`): the letter goes back over the cap, which R14 already allows for the last body text.
4. Identify trimmed paragraphs by object identity. `capLetterKeywords`'s `overCap` branch currently builds the
   trimmed object twice (`letter-keyword-cap.ts:74` and `:78`); build it once and use the same object in both.

Service (`documents.service.ts`): replace lines 385-390 with one `settleCappedLetter(cappedLetter, facts,
letterTarget, contact, meaningChecked, postingTermsGuard, wording)` call. Use `settled.letter` for the stored
cover letter, for `validateDocument` and for `letterBlocksOnlyOnUnjudged`; use `settled.checked` as
`finalChecked`. The `documents.letter_keyword_cap` event gains `paragraphsDropped` (count) and reports `overCap:
cappedLetter.overCap || settled.restored > 0`; it fires when any of `dropped`, `paragraphsDropped`, `overCap` is
non-zero. Counts only.

Must flip to `it`: G3 `:320`, `:332` (B1), `:388` (M1); G3i `:325`. The G3 `finish` helper must call
`settleCappedLetter` between `capLetterKeywords` and validation, in the service's order; that is the only helper
change. Stay green: G3 `:308`, `:338`, `:347`, `:357`, `:1006`, and `letter-keyword-cap.spec.ts`.
Must not change: `capLetterKeywords`'s counting, `dropped` and `trimmed` semantics; A6 (`dropOrphanDirection`)
and its place before the cap; `direction_used` (computed before the cap, as now).

### R18 Headline: the run is the title, not a phrase inside one (QA3-B3)

Supersedes R12's "inside one profile segment" and R5's " to " separator. Applies to profile experience titles
only; the posting-title rules (printable title, more than one segment gives null) are unchanged.

1. **Relation cut.** Before splitting, cut each profile title at the first whole word (case-insensitive) in
   `TITLE_RELATION_WORDS` = to, under, for, reporting, reports, reported, supporting, supports, supported,
   assisting, assists, assisted, serving, serves, served. Keep only the text before it. Remove `to` from
   `TITLE_SEGMENT_BREAK`. ("Assistant to the Head of Finance" keeps "Assistant"; "Data Analyst to Senior Software
   Engineer" keeps "Data Analyst"; "Head of Finance for EMEA" keeps "Head of Finance".)
2. **Segments.** Split as R5, plus "(", ")", "[", "]" as breaks with or without spaces.
3. **Trailing period.** From the end of each segment's tokens, remove a run of tokens that are numbers, title
   levels (i, ii, iii, iv, v), month names, "present", "current", "now", "date", optionally led by one of from,
   since, until, till, in. ("Head of Finance from 2023" reads "head of finance"; "Engineer II" reads "engineer".)
4. **Match.** A segment supports the posting title when, for some join variant of each side (3c), the segment's
   tokens are `P + run`, where `run` is the posting title's tokens exactly and every token of `P` is in
   `HEADLINE_STEP_DOWN_WORDS` = senior, junior, lead, principal, staff (sr and jr already map to these). Nothing
   may follow the run. Approved alternates use the same `supported()` test, unsplit and uncut.

Effects: "Deputy / Assistant / Associate Head of Finance", "Head of Finance Intern / Trainee", "X reporting to /
under / for the Head of Finance", "PA to Head of Finance" all give null. "Senior Consultant" still prints
"Consultant", "Junior Engineer" still prints "Engineer". "Sustainability Analyst (Head of Finance from 2023)"
still prints "Head of Finance" (headline.spec.ts:23, G3 `:771`).

Cost, accepted (fail closed; an owner-approved alternate, 3h, is the way out): a promotion written "Analyst
promoted to Head of Finance" or "Analyst, later Head of Finance" no longer supports "Head of Finance"; "Associate
Consultant" no longer prints "Consultant"; "Head of Sustainability Reporting" no longer prints "Head of
Sustainability" (a step up, so this is right); a posting title holding a relation word ("Assistant to the CFO")
prints only from an approved alternate. `missing` (log only) is unchanged.

Must flip to `it`: G3 `:798` (9 rows), `:813` (5 rows). G3 `:822` OBSERVATION: keep the "Junior Engineer" row;
move "Head of Sustainability Reporting" to a null expectation citing R18. Stay green: `headline.spec.ts` (every
case), truth-guard `:284-318`, G2 `:192-220`, G3 `:733-793`. Report any other changed case.

### R19 A quotation must come from somewhere (QA3-B4), flag-independent hard fail

Decision: a deterministic check in code, not the judge. Giving the judge the posting or the stored quotes would
change the judge prompt (cache prefix, every prompt spec, a new injection surface) and still leave a rubber
stamp able to pass a fabricated quote. Provenance is a string question; code answers it exactly.

New export in `documents/company-direction.ts`: `unsourcedQuotationIn(text: string, sources: readonly string[]):
string | null`, returning the first quoted span that no source backs, or null.
- Quoted spans: double marks `"…"`, `“…”`, `„…“`, `«…»`; and single `‘…’` or `'…'` only when the opening mark
  follows a line start, space or "(" and the closing mark is not followed by a letter or digit (so "I'm", "the
  teams' goals" are not quotes). A sentence with an odd count of double marks returns that sentence's text
  (unbalanced quote, fail closed).
- Tokens: split on whitespace, strip leading and trailing punctuation including all the quote marks above and
  brackets, fold case. A span with no token is ignored.
- Backed: the span's tokens are a contiguous run of one source's tokens (any length, one token included).
- Sources, built in `checkLine`: `posting?.direction ?? []` (already empty with direction off) plus each cited
  fact's validation text (`facts.get(id)`, fact plus heading). The posting text itself is **not** a source: with
  direction off nothing may be quoted from the posting, and with it on only the verified quotes may.

In `checkLine`, right after the `names_target` check and before `withoutDirectionQuote`, for every kind except
`experience_heading` and `education`: a non-null result returns `unsupportedClaim(line, [span], "unsourced_quote")`.
Add `"unsourced_quote"` to `HardFailCode` (so `hardFailCounts` and `documents.hard_fail.reasons` count it; the
span is never logged). Being an `unsupported_claim`, it trims like any hard fail: the letter loses the quote
sentence (`supportedSentences`), a bullet falls back, a summary or skills line drops. `needsMeaningCheck` returns
false for it, so it never reaches the judge. Stripping (R3, exact case), R4 and R11 are unchanged; provenance is
an extra gate before them.

Must flip to `it`: G3 `:986` (both rows), G3i `:338` (both rows; the letter is stored without the quote sentence,
state `documents_ready`). G3 `:976` OBSERVATION row "a cut in the middle of a word" (“alve operational
emissions”) now fails in code: change that row to "never stored" citing R19; the "two-word cut" row stays an
observation. Add unit cases: a quoted phrase from a cited fact passes; a quoted posting phrase that is not a stored
quote fails with both flags off; an apostrophe ("I'm", "teams'") is not a quote; an unbalanced “ fails. Stay green:
every G1, G2 and G3 rule-4 row, `company-direction.spec.ts`, and the 2.4 flag-state specs.

### R20 Completion words by stem (QA3-B2), direction flag only

In `company-direction.ts`, keep `COMPLETION_WORDS` as is and add `COMPLETION_STEMS` = `stem()` (from
`career-profile/claim-check.ts`) of every `COMPLETION_WORDS` entry plus fulfil, fulfill, surpass, exceed,
accomplish, complete, achieve, deliver, reach, meet, realise, realize. Add "hitting" to a small explicit set
(stem leaves "hitt"). `completionWordIn` returns a word when it is in `COMPLETION_WORDS`, the explicit set, or its
`stem()` is in `COMPLETION_STEMS`. This catches achieving, achieves, reaches, reaching, meeting, delivering,
completes, fulfils, fulfilling, exceeding, surpasses, hits, hitting. It runs only where it runs now: on the
stripped text of a paragraph that used the direction allowance. Accepted cost: "meeting" or "complete" used as a
noun or adjective in that one paragraph drops its sentence. Nouns (achievement, delivery, completion) stay with the
judge and the R11 judge sentence; no noun list.

Must flip to `it`: G3 `:640` (10 rows). Stay green: G3 `:621` (8 rows), `:633`, and the `:654` OBSERVATION rows
(advanced, contributed, aiming, support, helped: none shares a stem; checked).

### Minor findings

- QA3-M1 (cap leaves a bare quote sentence): **fix**, inside R17 step 3, no extra code path.
- QA3-M2 (judge down, "I … . I …" paragraph lost): **fix**, one line: in `line-text.ts` `mechanicalKey`, for a
  letter drop a leading "I " at the start of every sentence (`/(^|[.!?]\s+)i\s+/gi` to `$1`), not only the first.
  Flip G3 `:1026`, `:1032`. Removing the pronoun changes no claim.
- QA3-M3 (labelled list never mechanical): **accept** for this epic. No truth risk; the judge decides, and with
  the judge down the skills line drops. Follow-up task: strip a `TECHNOLOGY_LABELS` label on the fact side in
  `listFromOneFact`. G3 `:1069` stays `it.fails`.

### Must not change in this wave

Both generation prompts and both judge prompts (all four states); flag parsing; R8, R9, R10, R13, R15, R16
semantics; A6's place and `direction_used`; `everyday-words.ts` (diff vs origin/main empty); count-only logs (no
span, quote or line text in any event). Every G1/G2/G3 `it` stays green except the three OBSERVATION rows named
above (R18 one row, R19 one row), which move to stricter expectations.

### Revision 3 work split (backend, in order, each its own commit)

- **Part 0.** Bring the gate-3 specs onto `epic-0012/tailoring-rules`: cherry-pick 6e15b5ef (two spec files and
  `test-plan.r3.md`). No product change. Suite green with 35 expected fails.
- **Part A. R19 quotation provenance** (ships now, both flags off). `company-direction.ts`, `document-claims.ts`
  (`checkLine`, `HardFailCode`), new unit cases. Flip G3 `:986`, G3i `:338`; update G3 `:976` row.
- **Part B. R18 headline.** `headline.ts` only, plus `headline.spec.ts` cases for each Effects and Cost line.
  Flip G3 `:798`, `:813`; update the `:822` observation.
- **Part C. R17 settle the cap, with M1.** `document-claims.ts` (`settleCappedLetter`), `letter-keyword-cap.ts`
  (one shared object), `documents.service.ts` (call, log fields), G3 `finish` helper. Flip G3 `:320`, `:332`,
  `:388`, G3i `:325`. Add a `letter-keyword-cap`/claims unit case for "only paragraph fails, `from` restored,
  overCap".
- **Part D. R20 completion stems.** `company-direction.ts`, `company-direction.spec.ts`. Flip G3 `:640`.
- **Part E. M2 mechanical key.** `line-text.ts`. Flip G3 `:1026`, `:1032`.

After Part E: full static, API unit and integration suites green, G3 holds only `:1069` as `it.fails`; then a fresh
QA gate, Security and an independent review. Bridges and direction stay off (2.4, addendum F) whatever this wave
shows, until the live judge refuses the gate-3 observation lines.

### Revision 3 TL;DR

- B1: a trimmed paragraph that fails its re-check is dropped (or its untrimmed form restored when it is the only
  one); verdicts carry only from judged paragraphs; the cap never blocks and never waves text through. M1 folds in.
- B3: profile titles are cut at relation words (to, under, for, reporting…); a segment supports the posting title
  only as `[senior|junior|lead|principal|staff]* + the exact run`, nothing after it but a date or level.
- B4: any quoted span in a judged line must be a whole-token run of a stored quote or a cited fact, else hard fail
  `unsourced_quote`, flags on or off. No judge or prompt change.
- B2: completion words match by `stem()`, plus fulfil/fulfill and "hitting".
- Minors: fix M1 (in B1) and M2 (one line); accept M3 as a follow-up.

## Revision 4 (after QA gate 4 on candidate 01b68538 + a238d2fe): owner-approved repair wave 4

Source: `test-plan.r4.md`, `qa-epic-0012-gate4.spec.ts` (unit, "G4") and `qa-epic-0012-gate4.int-spec.ts`
("G4i"), commit 31f0bdc2 on `epic-0012/qa-gate4`. This section wins over everything above. Paths are under
`apps/api/src/`. Principle 2.1 holds. No prompt, flag, judge, log or service change in this wave: the work is in
`documents/headline.ts` and `documents/company-direction.ts` and their specs.

### Owners

| Item | Owner | Why |
|---|---|---|
| QA4-B1 relation word that is also a title noun | Design gap (R18 step 1 cuts titles by a word list) | R21 |
| QA4-B2 qualifier after a separator | Design gap (R5/R18 let any one segment stand for the whole entry) | R21 |
| QA4-B3 quote marks R19 does not pair | Design gap (R19 named four mark pairs, not a rule) | R22 |

### R21 Headline: the whole profile title, or nothing (QA4-B1, QA4-B2)

The owner's direction is accepted with three refinements: no relation cut at all, the multi-title split goes, and
"junior" leaves the step-down list. Supersedes R18 steps 1, 2 and 4 for profile titles and R12/R5 "each segment is
its own title". Posting-title rules (`printableTitle`, a multi-segment posting title gives null) and approved
alternates are unchanged.

Rule. A profile experience title supports the posting title only through one candidate built like this:

1. **Segments.** Split the profile title with `TITLE_SEGMENT_BREAK` exactly as now (R5 plus brackets; " to " is
   still not a break). Tokenise each segment with `tokensOf`; drop empty segments.
2. **Period segments are dropped.** A segment is a period segment when every token is a period token
   (`isPeriodToken`: digits, i to v, month and day names, present, current, now, date) or one of the connectors
   from, since, until, till, in, to, and it holds at least one period token. "(2021–present)", ", present",
   "(from 2023)", " – 2023" are period segments. Such a segment holds no word that could qualify a title.
3. **Exactly one segment must remain.** If zero or two or more non-period segments remain, the entry gives no
   candidate. So "Head of Finance (Intern)", "– Intern", "| Assistant", "[Apprentice]", ", Deputy", "(EMEA)",
   "– London", "& Assurance", "Reporting and Analysis", "Analyst / Head of Finance" and "Sustainability Analyst
   (Head of Finance from 2023)" all give nothing. A separator that `TITLE_SEGMENT_BREAK` does not know (":", "·",
   an unspaced em dash, a full stop) leaves the qualifier inside the one segment, where step 5 refuses it.
4. **Trailing period.** `trimTrailingPeriod` on the remaining segment, unchanged (period tokens from the end, then
   one of from, since, until, till, in). "Head of Finance from 2023", "Engineer II", "Engineer since March 2021"
   read as the bare title.
5. **Whole match.** `supported(candidate, wanted)` as now: for some join variant of each side, the candidate is
   `P + run` where `run` is the posting title's tokens exactly, nothing follows, and every token of `P` is in
   `HEADLINE_STEP_DOWN_WORDS` = **senior, lead, principal, staff**.

Decisions:
- **Relation cut (R18 step 1): removed.** Delete `TITLE_RELATION_WORDS`, `TITLE_RELATION` and `relationCut`. It
  existed to find the Candidate's title inside a longer phrase; with a whole match there is nothing to find.
  "Assistant to the Head of Finance" is one segment that is not "Head of Finance" and not "Assistant", so it
  prints nothing for either posting (fail closed). It also fixes "Head of Finance to be".
- **Multi-title entries: no split.** I cannot show that a split never prints a qualifier-split title. A segment
  survives only if the other segment is "a full title", and that needs an open list: "(Graduate Scheme)", "– Work
  Experience", "(Shadowing)", "(Summer Placement)" are two-word segments outside any qualifier list. The proposed
  "other segment is a 2+ word title not in a qualifier list" rule is therefore rejected. A promotion written in one
  entry ("Analyst / Head of Finance", "Analyst, then Head of Finance") prints no headline. The way out is an
  owner-approved alternate (3h) or a separate experience entry per title.
- **Trailing period: kept**, in step 2 and step 4 only. It is safe by construction: it removes only tokens from a
  closed set of dates, levels and status words, and what remains must still equal the posting title whole, so no
  title word is ever removed. A qualifier hidden in front of a date ("Intern 2023", "Trainee II") stays and fails.
  `to` is a connector only inside a period segment ("(2021 to present)"), never in the trailing trim.
- **"junior" leaves `HEADLINE_STEP_DOWN_WORDS`.** A step-down word must name a level above the bare title, so
  dropping it prints a lower or equal claim (Senior, Lead, Principal, Staff Engineer to "Engineer"). Junior is a
  level below, the same class as Associate or Trainee, so dropping it is a step up. `jr` still maps to `junior`, so
  "Jr Engineer" and "Junior Engineer" match each other whole. This is the one refinement beyond the owner's text;
  if the owner vetoes it, put "junior" back and leave the two rows below as they were.
- **`missing` (log only)**: the minimum over every non-period segment of every profile title, trimmed, without
  any cut. Unchanged semantics otherwise; no test pins it on a multi-segment entry.

Accepted costs (null, never a wrong title): "Head of Finance for EMEA", "Head of Finance, London", "Head of
Finance & Operations" (for "Head of Finance"), "Junior Engineer" (for "Engineer"), every multi-title entry, and
"Assistant to the Head of Finance" (for "Assistant").

Test changes (B side):
- Flip to `it`: G4 `:328` (6 rows), `:343` (6 rows); G4i `:309`, `:314`.
- G4 `:300` table: move "Head of Finance for EMEA" and "Sustainability Analyst (Head of Finance from 2023)" to a
  null expectation citing R21; the other five rows still print. G4 `:353` pinned row: "Software Engineer
  (Intern)" now expects null (keep the "Software Engineer Intern" null row).
- G3 `:772` ("Sustainability Analyst (Head of Finance from 2023)" prints) to null; G3 `:826` ("Junior Engineer"
  prints) to null; both cite R21.
- `headline.spec.ts`: `:23` to null; `:49` and `:50` (relation-cut prints) to null; `:55` ("for EMEA") to null;
  `:63` ("Junior Engineer") to null. Rename the R18 "cuts a profile title at the relation word" test to say the
  whole title must match. Add: each QA4-B1 and QA4-B2 input gives null; "Engineer (2021–present)", "Engineer –
  2023" and "Head of Finance (from 2023)" print; "Analyst / Head of Finance" and "Head of Finance & Operations"
  give null for "Head of Finance"; "Head of Finance: Intern" gives null.
- Stay green unchanged: G2 `:192-220`, truth-guard `:284-318`, G3 `:733-769`, `:773-821`, G4 `:279-298`,
  `:311-322`, `:554`, G4i `:301`, `:305`. Report any other changed case.

### R22 Quotation marks: every family, either orientation, fail closed (QA4-B3)

Supersedes R19's list of mark pairs. Only `quotedSpans`, `doubleMarkCount` and `QUOTATION_TOKEN_EDGE` change in
`company-direction.ts`; sources, the `checkLine` hook, `unsourced_quote`, `withoutDirectionQuote` and its
`QUOTED_SPAN` (R3 stripping) stay as they are. A stored quote in an unusual mark passes R19 but is not stripped,
so its words are checked as claims: fail closed, accepted.

Two classes of mark, as named constants:
- **Paired marks** (never an apostrophe): `" “ ” „ ‟ « » ‹ › 「 」 『 』 ﹁ ﹂ ﹃ ﹄ 〝 〞 〟 ＂ ″`.
- **Single marks** (may be an apostrophe): `' ‘ ’ ‚ ‛ ´ ′ ＇ ʼ ʻ` and the backtick (U+0060).

Per sentence (`sentencesOf`, unchanged):

1. **Paired marks, orientation ignored.** Take every paired mark in order. An odd count returns the sentence
   (unbalanced, fail closed; this replaces `doubleMarkCount`). Otherwise marks 1 and 2, 3 and 4, … bound the
   spans; any mark closes any other. This covers „…”, ”…”, “…“, »…«, ‹…›, 「…」, 『…』 and the old pairs. Cost:
   a nested quotation in two paired families is read as the outer text, which is then usually unsourced.
2. **Single marks, by context.** For each single mark let L = the character before is a letter or digit, R = the
   character after is one (`[\p{L}\p{N}]`, not counting the single marks themselves; ʼ and ʻ are letters to
   Unicode). Classify:
   - L and R: if the mark is ‘ ‚ ‛ it is an **opener** (a left mark is never a correct apostrophe). Otherwise it is
     an **apostrophe** and ignored when the letters after it, to the next non-letter, are one of s, m, t, d, re,
     ve, ll, or the word before it is one letter (I'm, team's, don't, they're, O'Brien, l'Oréal, o'clock). Any
     other L and R mark is a **soft opener** ("plan'double", "Hawai'i").
   - not L, R: **opener** ('Analyst, ’double, –‘, :').
   - L, not R: **closer** (decade’, teams').
   - neither: **both** (a mark between spaces or after a full stop: it may open or close).
3. **Pairing.** Walk the classified marks left to right. At an opener, soft opener or both, the window is every
   later mark up to (not including) the next opener or soft opener. The span closes at the **last** closer or
   both in the window, so an inner possessive (‘the teams’ revenue …’) or an inner apostrophe (‘the team’s …’)
   never ends it early. Continue after the closer. With no closer in the window: a soft opener is ignored; an
   opener or both is ignored only when it is an elision (the next word is tis, twas, twere, twill, em, n, cause,
   til, bout, or two digits with an optional "s": '90s, ’23); otherwise the sentence is returned (unbalanced, fail
   closed). A closer with no opener is ignored (Dunkin', the teams' goals).
4. All spans, paired and single, sorted by position, are checked as now; the first unsourced one is returned.
5. `QUOTATION_TOKEN_EDGE`: also strip ʼ and ʻ at token edges (they are letters, not punctuation, to Unicode).

Accepted costs (fail closed, the sentence or line drops as `unsourced_quote`): a single-quoted phrase and a later
plural possessive in one sentence ("the 'Green Ops' and the teams' plan"); rock 'n' roll; a contraction written
with a left mark (I‘m); a lone stray mark; ″ as inches. None is normal cover-letter or resume text.

Test changes (A side):
- Flip to `it`: G4 `:395` (10 rows × 4 flag states); G4i `:332`, `:337`.
- `company-direction.spec.ts`: every existing R19 case stays (including `:112` first-span order, `:113` „…“ mixed
  pair, `:125` single quote, `:130` unbalanced). Add: each QA4-B3 mark style returns the span; ‘…team’s…’ returns
  the whole span; ‘…teams’ revenue…’ returns the whole span; an unbalanced single opener ("Your plan to 'double
  revenue is clear.") returns the sentence; "plan'double revenue'" returns a span; "In the '90s I built models.",
  "'Twas a pleasure.", "I'm", "teams'", "team's", "O'Brien", "Dunkin' Donuts", "Hawai'i" return null; a sourced
  phrase in ‚…‘, ’…’ and 「…」 returns null; "the 'A' and 'B' awards" with both sourced returns null.
- Stay green unchanged: G4 `:369`, `:411-466`, `:468` OBSERVATION; G3 `:963-1000`; G1, G2 rule-4 rows; the R16
  row G4 `:570`. Report any other changed case in the full suites (a fixture with a lone opening single mark is
  the likely one).

### Must not change in this wave

Both generation prompts and both judge prompts (all four states); flags; `documents.service.ts`;
`document-claims.ts`; R8 to R20 except what R21 and R22 replace; `printableTitle` and the posting-title segment
rule; approved alternates; `withoutDirectionQuote`; count-only logs; `everyday-words.ts` (diff vs origin/main
empty). Every G1 to G4 `it` stays green except the rows named above, which move to stricter expectations.

### Revision 4 work split (backend, in order, each its own commit)

- **Part 0.** Cherry-pick 31f0bdc2 from `epic-0012/qa-gate4` (two spec files and `test-plan.r4.md`). No product
  change. API unit green with 53 expected fails (52 G4 plus M3), integration with 4.
- **Part A. R22 quotation marks** (ships now, both flags off). `company-direction.ts` (`quotedSpans`, the two mark
  constants, the paired-mark count, `QUOTATION_TOKEN_EDGE`), `company-direction.spec.ts` cases. Flip G4 `:395`,
  G4i `:332`, `:337`.
- **Part B. R21 headline.** `headline.ts` only: remove the relation cut; add the period-segment test and the
  one-segment rule; drop "junior" from the step-down list; update the file comment. `headline.spec.ts` as listed.
  Flip G4 `:328`, `:343`, G4i `:309`, `:314`; update G4 `:300`, `:353`, G3 `:772`, `:826`.

After Part B: static checks, full API unit and integration suites green; G4 holds no `it.fails`; G3 holds only
M3. Then a fresh QA gate, Security and an independent review. Bridges and direction stay off.

### Revision 4 TL;DR

- B1, B2: a headline prints only when one profile entry, minus date or level segments and a trailing date or
  level, is the posting title whole, optionally behind senior, lead, principal or staff. No relation cut, no
  multi-title split, "junior" is not a step down. Any extra word, bracket or separated qualifier gives null.
- B3: paired marks pair in order whatever their family or orientation, odd count fails closed; single marks are
  read by context (apostrophe inside a word, opener, closer), a span runs to the last closer before the next
  opener, and an opener with no closer fails closed unless it is an elision.
