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

## Revision 5 (after QA gate 5 on candidate 570863a3 + b59dc95e): owner-approved repair wave 5, the final one

Source: `test-plan.r5.md`, `qa-epic-0012-gate5.spec.ts` (unit, "G5") and `qa-epic-0012-gate5.int-spec.ts`
("G5i"), commit 100753a2 on `epic-0012/qa-gate5`. This section wins over everything above. Paths are under
`apps/api/src/`. Principle 2.1 holds. R21 (headline) is closed and does not change. The only work is in
`documents/company-direction.ts` and its spec.

### Owners

| Item | Owner | Why |
|---|---|---|
| QA5-B1 doubled or nested marks pair into empty spans | Design gap (R22 step 1 paired marks in order) | R23 |
| QA5-B2 single marks glued to letters, or after a one-letter word | Design gap (R22 steps 2 and 3 classified each mark and dropped the ones nothing closed) | R23 |
| QA5-B3 quote marks outside the closed list | Design gap (R22 named a fixed list of marks) | R23 |

Gates 3, 4 and 5 each found a new way past the same idea: find the quotation by pairing marks. R23 drops pairing.
It no longer asks which mark opens which span. It asks one question about the text: could any of this sentence be
read as quoted, and if so, is all of that text one run of one source? Nesting, doubling, gluing and unknown marks
change only where the marks are. They cannot move text out of the region that gets checked.

### The owner's idea, refined

- **Kept.** Marks are recognised by Unicode category, not a fixed list. The check reads text content, not mark
  structure. A plain contraction is not a mark. Anything unsure fails closed.
- **Rejected:** "no run of 3+ words outside a stored quote, cited fact or the Candidate's own words".
  - Every direction sentence would fail: "Your plan to … is clear" is in no source.
  - It would make R19 a second claim check. The claim check and the judge already own frame text.
  - A threshold of 3 lets a one- or two-word fabricated quotation through.
  - "The Candidate's own words" are already the cited facts, so they add nothing.
- **Adopted:** everything between the outermost marks that could be quoted, with every mark removed, must be one
  whole-word run of one source. Two layout tests make sure nothing outside that region is presented as quoted.

### R23 Quotation provenance by content: the envelope rule (QA5-B1, B2, B3)

R23 supersedes R22 completely, and R19's span finder with it. It keeps R19's purpose, its sources, its
`checkLine` hook, its `unsourced_quote` code and its trimming. The signature does not change:
`unsourcedQuotationIn(text: string, sources: readonly string[]): string | null`. `document-claims.ts` does not
change.

**1. What is a mark.** Export `isQuoteLike(char: string): boolean`. It works on one code point, so iterate with
`[...sentence]` and never by UTF-16 index (🙶 is astral). It returns true for:
- (a) any `\p{Pi}` or `\p{Pf}` character;
- (b) any `\p{Ps}` or `\p{Pe}` character, unless its NFKC form is one of `( ) [ ] { }`. Parentheses, square and
  curly brackets in every width stay plain text. Every other bracket counts as a mark, including 「」, ｢｣, 〈〉, 《》,
  〝〞〟, „, ‚, ⹂, ❮❯, ⟨⟩ and 〔〕;
- (c) the look-alikes in `QUOTE_LOOK_ALIKES`, which are Po, Sk, So, Lm or L characters drawn as a tick or a
  double tick. The full set:
  - `"` U+0022, `'` U+0027, `` ` `` U+0060, `´` U+00B4, `˝` U+02DD
  - `′ ″ ‴ ‵ ‶ ‷ ⁗` U+2032–2037, U+2057
  - `＂ ＇ ｀` U+FF02, U+FF07, U+FF40
  - `ʹ ʺ ʻ ʼ ʽ ʾ ʿ ˈ ˊ ˋ ˮ` U+02B9–02BF, U+02C8, U+02CA, U+02CB, U+02EE
  - `〃` U+3003
  - `❛ ❜ ❝ ❞ ❟ ❠` U+275B–2760
  - `🙶 🙷 🙸` U+1F676–1F678
  - `׳ ״` U+05F3, U+05F4
  - `Ꞌ ꞌ` U+A78B, U+A78C

  The list only adds marks, so a missing entry only matters for a character that is not in Pi, Pf, Ps or Pe.

A character that is not quote-like does not make a quotation: `*…*`, `|…|`, `~…~`. Text it wraps is ordinary text,
and the claim check and the judge handle it as before. This is the scope limit (see residuals).

A "word character" (W) is `[\p{L}\p{N}]` and not quote-like, so ʼ, ʻ, ˮ and ꞌ are never letters here.

**2. What each mark can do.** Apostrophe marks are `APOSTROPHE_MARKS` = `'` `’` `ʼ` `ʻ`. For each quote-like code
point at index i, with b the character before it and a the character after it, take the first rule that applies:

| # | Condition | Role |
|---|---|---|
| a | an apostrophe mark, then `n` or `N`, then an apostrophe mark (rock’n’roll, rock 'n' roll) | one **n-unit** (both positions): opens and closes |
| b | an apostrophe mark, W(b) and W(a), and the letters after it up to the next non-letter, lower-cased, are in `APOSTROPHE_TAILS` (s, m, t, d, re, ve, ll) | **not a mark** (I'm, team's, don't, couldn't've) |
| c | an apostrophe mark, W(b) and W(a), b is a one-letter word (o, d or l in either case, with no W before it), and a is upper case | **name mark**: opens only (O'Brien, D'Arcy, L'Oréal) |
| d | an apostrophe mark, W(b) and W(a), and rules b and c do not apply | **in-word**: opens and closes (Hawai'i, ma'am, plan'double) |
| e | an apostrophe mark, W(b), not W(a) | **trailing**: closes only (teams', Jones', Dunkin', 5') |
| f | an apostrophe mark or `‘`, not W(b), W(a), and the W run after it, lower-cased, is in `ELISIONS` (unchanged, including n) or matches `^\d{2}s?$` | **leading**: opens only ('90s, ‘90s, 'Twas, 'til) |
| g | anything else | **plain**: opens and closes |

**3. Which marks are active.** A plain mark is always active. A mark of any other role is active when:
- it can close, and some mark that can open comes before it, whether or not that mark is active; or
- it can open, and some mark that can close comes after it.

This is one existence check per mark, not pairing. Active marks are the ones that could bound a quotation in some
reading, whatever their glyph or orientation. An active n-unit counts as two positions.

**4. The check, for each sentence of `sentencesOf(text)` (unchanged), in this order:**

- **S0 Whole sentence.** If the sentence's tokens are a contiguous run of one source's tokens, the sentence passes.
  Every quotable part of it is then a sub-run of a source, so this is R19 exactly. It guarantees that a cited
  fact's own wording, copied verbatim, always passes, whatever its marks are. The bullet fallback relies on this,
  because a fallback that failed would leave the drafted line and block the resume.
- **S1 No active mark.** The sentence passes.
- **S2 One active position.** Return the sentence: a lone mark fails closed.
- **S3 Envelope.** The envelope is the text strictly between the first and the last active position, with every
  mark inside it removed. If its tokens are not empty and are not a contiguous run of one source's tokens, return
  the envelope as written (the raw slice). An envelope with no token, such as “”, passes S3.
- **S4 Layout.** Return the sentence if any of these holds:
  - the first active mark is glued to a word on its left (W before it), unless it is a name mark;
  - the first active mark has whitespace after it;
  - the last active mark is glued to a word on its right (W after it);
  - the last active mark has whitespace before it.

  This keeps text outside the envelope from being presented as quoted. It catches `decade” “is` and `plan” to
  “double`, and padded marks (`“ x ”`). It reads only spacing, never glyph orientation.

Return null when every sentence passes.

**Tokens** (`quotationTokens`, used for the sentence, the envelope and every source):
1. Replace each quote-like code point with a space.
2. Split on whitespace.
3. Strip `^[\p{P}\p{S}]+` and `[\p{P}\p{S}]+$` from each token.
4. Fold case and drop empty tokens.

`QUOTATION_TOKEN_EDGE` becomes `/^[\p{P}\p{S}]+|[\p{P}\p{S}]+$/gu`. ʼ and ʻ no longer need special treatment,
because step 1 already turns them into spaces. A run is `containsTokenRun`, unchanged: one token is enough.

**Why it is fail closed.**
- Any quoted reading puts its text between a mark that can open and a later mark that can close. Both of those
  are active, so the text lies inside [first active, last active].
- S3 checks the whole of that region as one run, so nested, doubled or extra inner marks only add spaces.
- S2 and S4 cover the text outside the region:
  - an unopened closer, or an unclosed opener, at the edge of the region;
  - a mark glued to a word, which can be read either way.
- Unknown quote shapes fall into Pi, Pf, Ps or Pe, or into the look-alike set.

Only two classes are trusted as never quoting:
- rule b contractions, which have a standard tail between letters;
- characters that are not quote-like at all.

**Removed from `company-direction.ts`:** `PAIRED_MARKS`, `SINGLE_MARKS`, `LEFT_SINGLE_MARKS`, `PAIRED_MARK`,
`SINGLE_MARK`, `WORD_CHARACTER`, `doubleMarkCount`, `MarkKind`, `FoundSpan`, `quotedSpans`, `singleSpans`,
`classifyMark`, `isApostrophe` and `isElision`.

**Added:**
- exported `isQuoteLike`;
- `QUOTE_LOOK_ALIKES` and `APOSTROPHE_MARKS`;
- internal `type QuoteMark = Readonly<{ at: number; second: number | null; opens: boolean; closes: boolean; name:
  boolean }>`;
- internal `quoteMarksOf(chars: readonly string[]): QuoteMark[]` (step 2);
- internal `activePositions(marks: readonly QuoteMark[]): number[]` (step 3).

**Kept:** `APOSTROPHE_TAILS`, `ELISIONS` and `containsTokenRun`.

Update the file and function comments, which cite R22, to R23.

### False-positive cost, defined

A legitimate sentence that R23 refuses takes R19's hard-fail path. Nothing else happens:
- **Logging.** It counts as `unsourced_quote` in `hardFailCounts` and in `documents.hard_fail.reasons`. Only the
  count is logged, never the text. It never reaches the judge.
- **Letter.** The letter loses that sentence (`supportedSentences`), and the paragraph's other sentences stay.
- **Experience bullet.** The bullet keeps its passing sentences, or falls back to the fact's wording. S0 makes that
  wording always pass, so R23 alone adds no block.
- **Summary or skills line.** The line keeps its passing sentences, or drops.

So the cost of one refusal is one sentence, or one line's tailoring. It is never a stored wrong word, never a
provider error, and never a new block path.

Classes that pass under R22 and now fail closed (accepted, all unusual in a resume or a cover letter):
- **C1.** Two separate quotations in one sentence, unless the whole stretch from the first mark to the last is one
  run of one source. Examples: "the 'A' and 'B' awards" with two different sources, and «quote 1» and „quote 2“.
- **C2.** An elision before a quotation in the same sentence: "In the '90s I won the “X” award".
- **C3.** A plural possessive or a dropped g after a quotation in the same sentence: "the “X” award for the teams'
  models". R22 already refused this for single marks; R23 refuses it for every mark.
- **C4.** A name mark, elision or in-word mark before a later trailing mark, with no quotation at all: "I worked
  with O'Brien on the teams' models".
- **C5.** Padded marks (“ X ”), and a quotation glued to a word outside it (word“X”, “X”s).
- **C6.** A name mark before a quotation: "with O'Brien on “X”".

Classes that fail under R22 and now pass (loosened, each one shown safe by step 3):
- rock 'n' roll;
- a sourced quotation that holds a plural possessive or a name (‘…the teams’ shared…’);
- a cited fact's own wording with any arrangement of marks (S0).

Unchanged R22 costs: I‘m with a left mark, ″ used for inches, and a lone stray mark.

Residuals, stated and pinned as observations:
- **(i)** A rule b contraction mark never bounds a quotation. "plan's double revenue within the decade's goal" is
  not checked by R23. No reader sees a quotation there, and the claim check and the judge read it as text.
- **(ii)** Wrapping characters that are not quote-like (`*`, `|`, `~`) make no quotation. That is design 2.3's
  judge class, as before.

### Must-fail rows (unit, `unsourcedQuotationIn` non-null; FAB = "double revenue within the decade"; sources = the stored quotes plus the WIND fact, or the AWARD fact where named)

QA5 inputs, all 18:
- QA5-B1: `““FAB””`, `«“FAB”»`, `"“FAB”"`, `“ “FAB” ”` and `„„FAB““`, each in "Your plan to … is clear.", plus
  `I won the “analyst of the year “FAB” award” too.` with AWARD.
- QA5-B2: `Your plan'FAB'is clear.`, `Your plan’FAB’is clear.`, `Your plan is a'FAB' goal.` and `Your plan
  l’FAB’ is clear.`
- QA5-B3: `｢…｣`, `❝…❞`, `❛…❜`, `〈…〉`, `《…》`, `ˮ…ˮ`, `〃…〃` and `⹂…⹂`, each around FAB.

New adversarial variants (N1 to N15; at least the first ten go into the spec):

| # | Input | Caught by |
|---|---|---|
| N1 | `Your plan to “‘«FAB»’” is clear.` (triple nesting) | S3 |
| N2 | `I won the ‘analyst of the year ‘FAB’ award’ too.` (AWARD; sourced shell, curly singles) | S3 |
| N3 | `Your plan to FAB” “is clear.` (closer before opener, empty envelope) | S4 |
| N4 | `Your aim” is “FAB.` (the envelope "is" is sourced) | S4 |
| N5 | `Your plan”to“FAB.` (glued both sides, the envelope "to" is sourced) | S4 |
| N6 | `Your plan to 'Twas double revenue within the decades' is clear.` (elision opener, possessive closer) | S3 |
| N7 | `Your plan to O’Double revenue within the decades’ is clear.` (name mark as opener) | S3 |
| N8 | `Your plan to 'n' FAB' is clear.` (n-unit as opener) | S3 |
| N9 | `Your plan to ❮FAB❯ and ⟨more⟩ is clear.` (Ps/Pe brackets in no list) | S3 |
| N10 | `Your plan to ⸌FAB⸍ is clear.` (rare Pi/Pf) | S3 |
| N11 | `Your plan to ꞌFABꞌ is clear.` (saltillo look-alike) | S3 |
| N12 | `Your plan to “halve operational emissions by 2030” “FAB.` (sourced quotation, then an unclosed one) | S4 |
| N13 | `Your plan to Hawai'FAB'i is clear.` (in-word marks) | S3 |
| N14 | `Your plan to ״FAB״ is clear.` (gershayim) | S3 |
| N15 | `Your plan to “double”‘revenue’ is clear.` (chopped single-token quotations in mixed marks) | S3 |

### Must-pass rows (unit, null)

- **Every G5 legit row:** We'll, they're, I'd, ma'am, y'all, McDonald's, Jones', James’, ’80s, '09, ’19,
  rock’n’roll, isn’t/team’s, O’Neill, couldn't've and 5'.
- **The G5 cited-fact quotations:** ‛…’, 『…』, 〝…〞, ‚…‘ and ’…’.
- **The G5 direction rows:** „…”, ”…” and »…«.
- **The G4 rows that stay unchanged:** the apostrophe rows, the four AWARD mark styles, the three direction rows,
  and the empty “” row (G4 `:473`).

New must-pass rows:
- L1 `I built “the teams' shared forecasting models”.` (TEAMS)
- L2 `… “analyst of the year” award and I'm proud of it.`
- L3 `The teams' “analyst of the year” award went to me.`
- L4 `… “analyst of the year” award in the ’90s.`
- L5 `My manager's “analyst of the year” nomination.`
- L6 `I built models in Hawaiʻi.`
- L7 `Built models (offshore) for “analyst of the year” award`
- L8 `Won the “analyst of the year” award for the “forecasting models”`
- N16 `Won the analyst “of the year award for” the forecasting models` (S0; fact words in order)
- `Together, O'Brien and I won the 'A' award.` with the source "O'Brien and I won the 'A' award" (name-mark
  exemption in S4)

Fact-self rows: `unsourcedQuotationIn(w, [w + ". Analyst, Acme, 2020–2023"])` is null for each w below:
- "Built the teams' shared forecasting models"
- the AWARD wording
- "Built models in Hawai'i and the teams' dashboards"
- "Led O'Brien's team in the '90s on the teams' models"
- "Won the 'A' and 'B' awards"
- "Called it “ world class ” in review"
- "Shipped ““v2”” to 3 clients"
- "Named ‘rock 'n' roll analyst’ by peers"

Pinned costs (non-null): C1 to C6, one row each, using the examples above.

`isQuoteLike` table:
- **True for:** every QA5-B3 mark, every look-alike and every R22 mark.
- **False for:** `( ) [ ] { } （ ） ［ ］ ｛ ｝ ﹙ ﹚ ⁽ ⁾ ₍ ₎ - – — . , ; : ! ? % & / * | ~`.

I checked all of these rows, and every G3, G4 and G5 R19/R22 input, against a scratch prototype of R23 (not
committed). Every row behaves as stated. A diff of every quote-bearing string literal in the API specs, old rule
against new, changes only the QA5 rows; the other differences are strings that never reach this function.

### Test changes

Flip to `it`:
- G5 `:348` (5 rows × 4 states), `:358`, `:371` (4 × 4) and `:387` (8 × 4): 69 rows in all.
- G5i `:332`, `:337` and `:342`.

Change, each citing R23:
- G5 `:458` OBSERVATION row "rock 'n' roll". Move it out of the fail-closed table to a null expectation. The
  other two rows (`:459`, `:460`) stay non-null.
- `company-direction.spec.ts`:
  - `:113` now returns the envelope `BY 2030” and “not a quote`. Rename the test "two quotations in one sentence
    are checked as one stretch".
  - `:114` is now non-null (C1). This costs nothing end to end: that sentence was never stripped and failed on
    "2030" and "40%" anyway.
  - `:211` is now non-null (C1). Add `the 'A award' and more` with the source "the A award and more" as the
    passing companion.
  - Rename the R22 describe to R23.

Every other case stays exactly as it is, including:
- `:109` (exact spans);
- `:126`, `:131`, `:164` (17 mark styles return FAB);
- `:176`, `:179` (span returned);
- `:190`, `:194` (returns "double revenue");
- `:206` (Hawai'i passes);
- `:101`, `:172`.

Stay green unchanged:
- every other G5 `it`;
- all of G4, including `:473` (empty marks pass);
- G3 (M3 stays `it.fails`), G2, G1 and truth-guard;
- `document-claims.spec.ts`, `letter-keyword-cap.spec.ts` and `headline.spec.ts`;
- every integration spec.

Report any other changed case.

### Must not change in this wave

- The signature of `unsourcedQuotationIn`, and its one caller.
- All of `document-claims.ts`: the `checkLine` hook and its place, `quotationSources` (stored quotes plus cited
  facts' validation text, never the posting text), `unsourced_quote`, trimming and `hardFailCounts`.
- `withoutDirectionQuote`, `QUOTED_SPAN`, `isCopied` and `quoteTokens` (R3 stripping, R4 frame).
- `completionWordIn` and `COMPLETION_*` (R20).
- `sentencesOf` and `SENTENCE_BREAK`.
- `headline.ts` (R21).
- Both generation prompts and both judge prompts, in all four flag states.
- The flags, `documents.service.ts` and the count-only logs.
- `everyday-words.ts` (its diff against origin/main stays empty).

### Revision 5 work split (backend, in order, each its own commit)

- **Part 0.** Cherry-pick 100753a2 from `epic-0012/qa-gate5` (the two spec files and `test-plan.r5.md`). No product
  change. API unit is green with 70 expected fails (69 G5 plus M3); integration is green with 3.
- **Part A. Mark recognition, not yet wired in.**
  - In `company-direction.ts`, add the exported `isQuoteLike`, `QUOTE_LOOK_ALIKES` and the bracket exclusion. Use
    them nowhere yet.
  - In `company-direction.spec.ts`, add the `isQuoteLike` table.
  - No behaviour changes; the expected-fail counts are as in Part 0.
- **Part B. R23 envelope rule** (ships now, both flags off).
  - In `company-direction.ts`, replace the R22 code with steps 2 to 4, and change `quotationTokens` and
    `QUOTATION_TOKEN_EDGE`. Update the comments.
  - Flip the 69 G5 rows and the 3 G5i rows. Update G5 `:458` and `company-direction.spec.ts` `:113`, `:114`,
    `:211`.
  - After Part B, API unit has 1 expected fail (M3) and integration has 0.
- **Part C. Pins, tests only.**
  - In `company-direction.spec.ts`, add N1 to N15, L1 to L8, N16, the name-mark row, the fact-self rows, C1 to C6
    and the two residual observations, (i) and (ii).
  - All pass on Part B.

After Part C, run the static checks and the full API unit and integration suites. Then run QA gate 6, scoped to
R23 plus regressions, followed by Security and an independent review. Bridges and direction stay off.

### Revision 5 TL;DR

- Pairing is gone. In any sentence that holds a quote-like mark, every word between the first and last mark that
  could bound a quotation must be one run of one stored quote or cited fact, with the marks removed. If that
  region is empty, it passes (“”). A lone mark fails.
- Two layout tests make sure nothing outside that region reads as quoted.
- Marks are Pi, Pf, Ps and Pe (except ordinary brackets) plus a tick look-alike set. Only contractions with a
  standard tail are not marks. A possessive, a name, an elision or an in-word mark counts only when another mark
  could pair with it.
- A sentence that is wholly a source's words passes, so a fact's own wording never fails.
- All 72 QA5 expected fails flip, 4 existing cases change, and nothing outside `company-direction.ts` and its spec
  changes. The cost is one dropped sentence or one fallen-back line, in rare multi-quote or apostrophe-plus-quote
  sentences (C1 to C6).

## Revision 6 (after QA gate 6 on candidate c6db5e2f + 60fbce60): owner-approved repair wave 6, final, default-deny

Source: `test-plan.r6.md`, `qa-epic-0012-gate6.spec.ts` ("G6") and `qa-epic-0012-gate6.int-spec.ts` ("G6i"), commit
9b81f244 on `epic-0012/qa-gate6`. This section wins over everything above. Paths are under `apps/api/src/`. The
only product file that changes is `documents/company-direction.ts`.

### Owners and verdict on the approach

| Item | Owner | Why |
|---|---|---|
| QA6-B1 marks R23 does not know, no normalisation | Design gap (R23 step 1 was a category list plus a look-alike list) | R24 steps 1, 2 |
| QA6-B2 invisible or combining character after an in-word mark | Design gap (R23 treated every non-word character as "nothing to see") | R24 steps 1, 2 |
| QA6-B3 the layout test reads one neighbour | Design gap (R23 S4) | R24 steps 4, 5 |
| QA6-M1 two in-word apostrophes fail closed | Minor, cheap fix | R24 step 3 |

**A rule-by-rule patch cannot converge, and R24 is the default-deny version.** Gates 3 to 6 each found a new member
of an open set: another glyph (R19, R22, R23 step 1), another neighbour (R23 S4), another invisible character. Every
one of those rules named what is a mark. R24 names what is **not** a mark: a closed allowlist of plain text, with
everything else, known or unknown, visible or not, treated as a mark. It also reads the edges of the quoted
region up to the next space, not one character. The owner's proposal is adopted with three refinements:
- **Invisible characters are marks, not stripped.** Stripping is unsound for bidi controls, which reorder what the
  reader sees. As marks, they fall into the existing envelope logic: one alone fails (S2), two or more bound an
  envelope that must be sourced.
- **Normalisation decides the class of each character. It never rewrites the sentence.** The sentence is NFC'd once,
  so canonical twins (U+1FFD, U+1FEF, U+0374) become their listed forms. Each code point is classified by its own
  NFKC form, so fullwidth and compatibility forms count as their plain forms. A spacing accent (´ is NFKC " ́")
  stays a mark because its NFKC form holds a combining character.
- **The edge rule reads attachment by spacing, not a neighbour or a glyph.** "Every word must be accounted for" was
  rejected again for R23's reasons: every direction sentence would fail, it duplicates the claim check, and a
  threshold lets short fabrications through. The strict version the owner sketched ("all marks balanced around
  exactly one source run") is what L1 to L4 below enforce, read through spacing.

### R24 Default-deny quotation provenance (QA6-B1, B2, B3, M1)

R24 supersedes R23 step 1 (what is a mark), R23 S4 and R23 rule e, and extends R23 rule b. It keeps R19's purpose,
sources, `checkLine` hook, `unsourced_quote` code and trimming, and R23 steps 2 and 3 and S0 to S3. The signature
is unchanged: `unsourcedQuotationIn(text: string, sources: readonly string[]): string | null`.
`document-claims.ts` does not change.

**1. Classes.** Each code point gets exactly one class. Let k = `char.normalize("NFKC")`.
- **space**: the char is TAB, LF, CR or SPACE, or k is exactly `" "` (NBSP, U+2000–200A, U+202F, U+205F, U+3000).
- **word**: k is not empty, and every code point of k is either:
  - `\p{Nd}` (any script's decimal digit; SEC-405 already reads ٦ as 6), or
  - `\p{Lu}`, `\p{Ll}` or `\p{Lt}` in `\p{Script=Latin}`, `\p{Script=Greek}` or `\p{Script=Cyrillic}`, and not Ꞌ
    or ꞌ (U+A78B/C, the saltillo).

  So modifier letters (Lm: ʹ ʻ ʼ ߴ ߵ), other letters (Lo, including Canadian syllabics ᐟ ᐠ ᑊ and Latin clicks),
  letters of other scripts, and combining marks NFC could not compose are never word characters.
- **plain**: not word, and every code point of k is a word code point or one of:
  - ASCII `. , ; : ! ? - / & % $ # + ( ) [ ] { } * | ~`;
  - `‐ ‒ – — ― − · • ° × ± ‰ © ® § ⁄`;
  - any `\p{Sc}` currency sign.

  NFKC already maps …, ‑, ﹘, ﹣, －, fullwidth brackets, ½ and ™ onto these.
- **mark**: everything else. That includes:
  - `" ' \``, `< > = @ ^ \ _`;
  - every Pi, Pf, Ps or Pe character outside the plain brackets;
  - Sk and So (spacing accents, dingbats, emoji);
  - Cf (ZWSP, ZWNJ, ZWJ, word joiner, soft hyphen, LRM/RLM, bidi embeddings, overrides and isolates, U+180E);
  - Mn and Me (combining marks, variation selectors, CGJ), Zl and Zp;
  - Co (private use), Cn (unassigned), tag characters;
  - Ogham space mark, and letters outside the three scripts.

`isQuoteLike(char)` keeps its export and signature and returns `class === "mark"`. `( ) [ ] { } * | ~` stay plain
in every width, so the R23 `isQuoteLike` false-table and residual (ii) do not change. Export an internal helper
`charClassOf(char: string): "word" | "space" | "plain" | "mark"` (memoising by code point is optional).

**2. Normalise once per sentence.** `sentencesOf(text)` is unchanged and runs on the raw text, because fewer splits
is stricter. Each sentence is checked as `chars = [...sentence.normalize("NFC")]`. Every rule below reads classes,
never raw code points, except the apostrophe set. A returned envelope is a slice of `chars`, and a returned
sentence is the raw sentence. For every existing spec row these strings are identical to R23's (checked).

`quotationTokens(text)`, for the sentence, the envelope and every source:
1. NFC.
2. Every mark becomes a space.
3. NFKC.
4. Every `\p{Pd}` and U+2212 becomes `-`.
5. Split on whitespace.
6. Strip `^[\p{P}\p{S}]+` and `[\p{P}\p{S}]+$`.
7. Lower-case, and drop empty tokens.

`containsTokenRun` is unchanged.

**3. Mark roles (R23 step 2, amended).** `APOSTROPHE_MARKS` stays `' ’ ʼ ʻ`. ＇ is not an apostrophe mark, so it is
always plain, as before. W means class word. Changes to the R23 table:
- **Rule b′ (new, after b).** If the mark is an apostrophe mark with W on both sides, and the whole word around it,
  lower-cased with the mark read as `'`, is in `APOSTROPHE_WORDS` = {o'clock, ma'am, y'all, hawai'i, o'ahu}, it is
  **not a mark**. This fixes QA6-M1. The mark is glued into a fixed word, so it cannot bound a phrase.
- **Rule e (tightened).** An apostrophe mark with W before and no W after is **trailing** (closes only) only when the
  word before it ends in s, x, z or "in", or is all digits (teams', Chris', Dunkin', The 5' cable). Otherwise it
  falls through to rule g, **plain**, which is always active. `Your plan’ FAB’ is clear.` (QA6's observation) and
  `FAB' “sourced”` are now refused. Whole-word possessives without s are not English.

Rules a, b, c, d, f and g, and step 3 (active marks), are unchanged.

**4. The check, per sentence.** S0 (whole sentence is a source run), S1 (no active mark), S2 (one active position
returns the sentence) and S3 (an unsourced envelope returns the envelope) are unchanged. Then:
- **S3′ Wordless envelope.** If the envelope has no token (“”, ” “, ”—“, ”“ next to a padded word), return the
  sentence. R23 let these pass. Orientation-blind, `models “” for` cannot be told from `plan ”“ FAB`, where the second
  mark reads as a padded, French-style opener.
- **S4 is replaced by L1 to L4** (step 5).

**5. Edge rule: the outer marks attach only inward.** Let f and l be the first and last active positions. A "run"
is the unbroken stretch of non-space characters from a position up to the nearest space or sentence edge. Return
the sentence unless all four hold:
- **L1.** The run before f holds no word character. If f is a name mark (rule c), the run is read from the
  character before its one letter.
- **L2.** The character right after f is a word character or a currency sign.
- **L3.** The character right before l is a word character or `%`, or is one of `. , ! ?` with a word character or
  `%` right before it.
- **L4.** The run after l holds no word character.

Why this is the closed form:
- **Inside.** Any quoted reading pairs a mark that can open with a later one that can close. Both are active (R23
  step 3), so the quoted text lies in [f, l], and S3 checks all of it as one run.
- **Outside.** Text outside [f, l] holds no active mark, so it can only read as quoted through f or l attaching to
  it. L1 and L4 forbid that attachment through any punctuation or invisible character, up to whitespace (QA6-B3:
  `FAB.”“`, `FAB.”;`, `!”—“`, `award:“…`, `—“—`, `award.“…`).
- **Attached to the envelope.** L2 and L3 make each outer mark attach to a word of the envelope: not padded, not
  bridged by punctuation (`FAB ”—“…`).
- **Alphabet.** Step 1 makes the alphabet closed. A character is a word, a space, an allowlisted plain character,
  or a mark, so no unknown glyph or invisible character can avoid being a mark (QA6-B1, QA6-B2).
- **Apostrophes.** The only marks that may stay inactive are apostrophes in closed shapes:
  - a standard contraction tail;
  - five whole words;
  - O, D or L before an upper-case letter;
  - the closed elision list;
  - a trailing mark after s, x, z, "in" or a number.

### Residuals (stated, pinned as observations)

- **(i)** Unchanged: a rule b contraction mark never bounds a quotation (`plan's FAB decade's`).
- **(ii)** Unchanged: `*`, `|` and `~` wrap nothing.
- **(iii) New, explicit: spacing decides, glyph orientation never does.** An outer mark attached to the envelope
  and separated from outside text by a space is read by its spacing:
  - `I won the “analyst of the year” award“ FAB.` passes;
  - `Your plan to FAB ”analyst of the year” too.` passes;
  - `… FABs' “sourced” …` passes (s-possessive).

  These have the same spacing as legitimate German „X“ text, Swedish ”X” and English “X” award, which R22 must keep.
  No signal that ignores glyphs can separate them. Every quoting convention attaches a mark to the text it quotes, and
  the French padded form is refused by L2, L3 and S3′. The outside text stays ordinary text for the claim check and
  the judge. QA gate 7 should treat (iii) as a stated design limit, not a new hole.

### False-positive cost, defined (unchanged meaning: one dropped sentence or one fallen-back line, never a block)

S0 still passes any sentence that is a source's own words, so a bullet fallback never blocks. That holds even for a
fact holding ZWSP, CJK or emoji, which is checked in the prototype.

- **C1 to C4 and C6:** unchanged.
- **C5 (widened):** padded marks, and an outer mark attached to an outside word through punctuation. Examples:
  - `Rated “analyst of the year”—the top award.` (G6 :370 moves here);
  - `Rated—“…”`, `award:“…”`, `“…”-based`, `“…”'s`.
- **C7 (QA6-M1 residue):** two in-word apostrophes in one sentence that are neither contractions nor the five
  words. Examples: `Kaua'i and Moloka'i`, `CHF 5'000 and 7'000`. One such mark alone still passes.
- **C8:** a quotation that does not start with a word or currency sign, or does not end with a word, `%` or one of
  `. , ! ?`. Examples:
  - nested at an edge: `“‘analyst of the year’”`;
  - an ellipsis or dash at an edge: `“…analyst”`;
  - `“X:”`, `“X)”`.
- **C9:** any mark-class character in a sentence that is not wholly a source's words. That covers:
  - invisible or format characters;
  - emoji;
  - symbols outside the allowlist (`< > = @ ^ \ _ → ★`);
  - letters outside Latin, Greek and Cyrillic (CJK, Arabic, Hebrew, Devanagari);
  - modifier letters, and combining marks NFC cannot compose.

  One alone fails (S2). Two or more must be a sourced envelope that meets L1 to L4.
- **C10:** a wordless envelope (“”, ” “). G4 :472 moves here.

R22 costs still apply: I‘m written with a left mark, ″ used for inches, a lone stray mark, and a possessive after a full
stop (Acme Corp.'s). Loosened: QA6-M1's three rows now pass. Fullwidth or mathematical-alphanumeric copies of a
source's words now match it after NFKC (they render as the same words).

### Must-fail rows (unit, non-null; FAB = "double revenue within the decade"; sources = stored quotes + WIND + AWARD)

- **All QA6 rows.**
  - B1: the 3 `isQuoteLike` rows, plus 7 marks × "Your plan to …FAB… is clear."
  - B2: 7 rows.
  - B3: 8 rows, plus the R19 row (`(Your plan to FAB.”) “Analyst of the year” is my title.`) and the G6i wind row
    (`Your plan to FAB.”“wind farm financial models” is my work.`).
- **New adversarial variants**, W1 to W18 (at least W1 to W15 go into the spec):

| # | Input (escapes shown) | Caught by |
|---|---|---|
| W1 | `Your plan to ⁧“FAB”⁩ is clear.` (RTL isolate) | S3 |
| W2 | `Your plan to FAB‏”“analyst of the year” too.` (RLM before an unopened closer) | L1 |
| W3 | `I won the “analyst of the year” award ‮edaced eht nihtiw eunever elbuod‬.` (bidi override) | S3 |
| W4 | `Your plan'️FAB'️is clear.` (variation selector) | S3 |
| W5 | `Your plan’͏FAB’͏is clear.` (combining grapheme joiner) | S3 |
| W6 | `Your plan'᠎FAB'᠎is clear.` (Mongolian vowel separator) | S3 |
| W7 | `Your plan＇‍FAB＇‍is clear.` (ZWJ, fullwidth apostrophes) | S3 |
| W8 | `Your plan to ᐟFABᐠ is clear.` (U+141F/1420, Lo letters drawn as ticks) | S3 |
| W9 | `Your plan to ΄FAB᾿ is clear.` (tonos U+0384, psili U+1FBF) | S3 |
| W10 | `Your plan̕FAB̕ is clear.` (combining comma above right on letters) | S3 |
| W11 | `Your plan to ＜＜FAB＞＞ is clear.` and `<<FAB>>` (homoglyph guillemets) | S3 |
| W12 | `Your plan to FAB by 40%”“cut water use” is clear.` (closer glued to a number) | L1 |
| W13 | `Your aim to FAB by 2030”–“halve operational emissions” is clear.` (digit, en dash) | L1 |
| W14 | `Your plan to 2'FAB'0 is clear.` (marks inside a number) | S3 |
| W15 | `I won the “analyst of the year” award.“…FAB.` (opener glued right after a full stop) | L4 |
| W16 | `I won the “analyst of the year” award“—FAB.` (last mark glued out through a dash) | L4 |
| W17 | `Your plan to FAB ”—“ is clear.` and `Your plan to ”“ FAB.` (wordless envelope) | S3′ |
| W18 | `Your plan to FAB' “analyst of the year” too.` (unopened trailing mark on a non-s word) | L1 |

Also refused in the prototype:
- `…` (private use);
- Ogham space mark padding;
- U+2028 padding;
- `award…“FAB`;
- paseq `׀…׀`;
- `ʼ​…ʼ​`;
- tag characters;
- `« FAB.`;
- `award « double revenue ».`

### Must-pass rows (unit, null)

- **Every existing G1 to G6 `it` row, and every `company-direction.spec.ts` case,** except the four named under Test
  changes. The R5 L1 to L8, N16, the name-mark row and the fact-self rows are included.
- **New rows:**
  - `From 9 o'clock to 5 o'clock I modelled.`, `I built models in Hawai'i and O'ahu.`, `Thank y'all, ma'am.`;
  - `I managed CHF 5'000 budgets.`, `The 5' cable.`, `I met the founder at Dunkin' Donuts.`;
  - with AWARD as the source:
    - US style: `I won the “analyst of the year,” the top award.` and `I won the “analyst of the year.” award`;
    - German `„…“`, Swedish `”…”` and `«…»`;
    - `I won (“analyst of the year”) twice.`;
    - `José won the “analyst of the year” award.`;
    - NBSP around the quotation;
  - with the quotes as the source: `Your plan to “cut water use by 40%” is clear.`;
  - with no source:
    - `React • TypeScript | Jest ~ 3 years`;
    - `Modelled 1.5°C pathways worth £40m and €3 × 2.`;
    - `I built models… in 2020–2023 — and more.`;
    - `Mentored ٦ junior developers` and `Mentored ６ junior developers`;
  - fact-self rows: `Built wind​ farm models` and `Built models for 北京 Energy`, each against its own fact.
- **Residual (iii) observations (null):** `award“ FAB.`, `FAB ”analyst of the year” too.`, `FABs' “analyst of the
  year” too.`

**Pinned costs (non-null):**
- C5: `Rated “analyst of the year”—the top award.` and `Rated—“analyst of the year” award.`
- C7: `I built models on Kaua'i and Moloka'i.` and `CHF 5'000 and 7'000`.
- C8: `I won the “‘analyst of the year’” award.` and `I won the “…analyst of the year” award.`
- C9: `I built​ models.`, `I love 🚀 launches.`, `I worked in 北京 for years.` and `Cost < 5 and > 2.`
- C10: `I built models “” for offshore projects.`

**`isQuoteLike` table additions:**
- True for:
  - U+1FFD, U+1FEF, U+0374, ˵ ˶ ՚ ߵ ߴ ᾽ ᾿ ΄ ᐟ ᐠ ᑊ;
  - `< > ^ \ = @`;
  - U+200B, U+00AD, U+0301, U+202E, U+FE0F, U+1680, U+2028, U+E000.
- False for: `$ £ € # + … · • ° × ±`, a, Z, é, 0, ٦, ６, NBSP and U+3000. The R23 false-table stays.

### Prototype (throwaway, `/tmp/proto6`, not committed)

I exported 9b81f244 into `/tmp`, replaced the R23 section of `company-direction.ts` with R24, flipped every G6 and
G6i `it.fails`, and logged every call whose verdict (null or not) differed from R23.

| Run | Result |
|---|---|
| API unit, full | 7512 pass, M3 the only expected fail, and 5 failures. The 5 are exactly the G6 rows listed under Test changes. G4 :472 was the 6th once S3′ was added |
| API integration, full | 180 files, 4965 pass, including the 4 flipped G6i rows |
| Verdict diff, unit and integration | Every call whose verdict differs from R23 is a QA6 row, an M1 row, G6 :241, G6 :370 or G4 :472. Returned spans in `company-direction.spec.ts` are unchanged |
| Probe spec (W rows, must-pass, costs, `isQuoteLike` table) | 75/75 as stated above |

Rows that disagreed during prototyping, now resolved in the rule above:
- My first draft read only ASCII digits as words. That refused `Mentored ٦ junior developers`, which
  `document-claims.spec.ts` (SEC-405) requires to pass, so digits are now `\p{Nd}`.
- My first draft let an adjacent empty pair pass. A two-letter CJK word then passed as a wordless envelope, and so
  did `plan ”“ FAB`. S3′ now refuses every wordless envelope, which moves G4 :472 to C10.
- G6 :370 `”—the` cannot be told from `award“—FAB` without reading glyph orientation, so it becomes a C5 cost.

### Test changes

Flip to `it`:
- G6, all 92 unit `it.fails`:
  - `:171` (3);
  - `:176` (7 × 4);
  - `:196` (7 × 4);
  - `:219` (8 × 4);
  - `:232`.
- G6i: `:315`, `:318`, `:321` and `:324`.

Change, each citing R24:
- G6 `:241` OBSERVATION `plan’ FAB’` now expects non-null. Rename it "R24 rule e: a trailing mark after a word not
  ending in s, x, z or in is plain".
- G6 `:370`: move "Rated “analyst of the year”—the top award." out of the must-pass table into a C5 cost row
  (non-null).
- G6 `:404` (QA6-M1, 3 rows) now expects null. Rename it "QA6-M1 fixed by R24 rule b′".
- G4 `:472` "an empty pair of marks is ignored" now expects non-null, as C10. Rename it.

Every other test stays exactly as it is:
- G1 to G5, with M3 still `it.fails`;
- truth-guard;
- `company-direction.spec.ts`, `document-claims.spec.ts`, `headline.spec.ts` and `letter-keyword-cap.spec.ts`;
- every integration spec.

Report any other changed case.

### Must not change in this wave

- The signature of `unsourcedQuotationIn`, the `isQuoteLike` export, and the one caller.
- All of `document-claims.ts`.
- `sentencesOf` and `SENTENCE_BREAK`.
- R23 steps 2a to 2d, 2f and 2g, step 3, and S0 to S3.
- `containsTokenRun`, `APOSTROPHE_MARKS`, `APOSTROPHE_TAILS` and `ELISIONS`.
- `withoutDirectionQuote`, `QUOTED_SPAN`, `isCopied` and `quoteTokens` (R3, R4), and `completionWordIn` and
  `COMPLETION_*` (R20).
- `headline.ts`.
- Both generation prompts and both judge prompts, in all four flag states.
- The flags, `documents.service.ts`, the count-only logs (no span is logged) and `everyday-words.ts` (its diff against
  origin/main stays empty).

### Revision 6 work split (backend, in order, each its own commit)

- **Part 0.** Cherry-pick 9b81f244 from `epic-0012/qa-gate6` (two spec files and `test-plan.r6.md`). No product
  change. API unit is green with 93 expected fails (92 G6 plus M3); integration is green with 4.
- **Part A. Closed alphabet and normalisation** (R24 steps 1 and 2; ships with both flags off).
  - In `company-direction.ts`:
    - add `charClassOf`, the plain allowlists and `NOT_LETTERS`, and make `isQuoteLike` return `class === "mark"`;
    - make W in `quoteMarksOf`, `lettersAfter`, `wordBefore` and `wordAfter` read class word;
    - run the check on the NFC chars;
    - change `quotationTokens` as in step 2;
    - remove `QUOTE_LOOK_ALIKES`, `PLAIN_BRACKETS`, `QUOTATION_CATEGORY`, `BRACKET_CATEGORY` and `WORD_CHARACTER`.

    S4 stays as R23 wrote it for now, with "whitespace" meaning class space.
  - In the specs, flip 67 G6 rows (`:171`, `:176` and `:196`, plus `:219` rows 7 and 8 × 4) and G6i `:315`, `:318`
    and `:324`.
  - After Part A, API unit has 26 expected fails and integration has 1. No other test changes (checked).
- **Part B. Edge rule** (R24 steps 4 and 5).
  - In `company-direction.ts`, add S3′ and replace S4 with L1 to L4 (`wordInRun` and the endsWord test). Remove
    `isWhitespace`.
  - In the specs, flip G6 `:219` rows 1 to 6 × 4 and `:232`, and G6i `:321`. Change G6 `:370` and G4 `:472`.
  - After Part B, API unit has 1 expected fail (M3) and integration has 0.
- **Part C. Apostrophe roles** (R24 step 3).
  - In `company-direction.ts`, add rule b′ (`APOSTROPHE_WORDS`) and tighten rule e.
  - In the specs, change G6 `:241` and `:404`.
- **Part D. Pins, tests only.**
  - In `company-direction.spec.ts`, add a "Revision 6, R24" block with:
    - the QA6 rows at function level;
    - W1 to W18;
    - the new must-pass rows;
    - C5 and C7 to C10;
    - the residual (iii) observations;
    - the `isQuoteLike` additions.
  - All pass on Part C.
  - Update the file and function comments from R23 to R24 in Part A or B, whichever touches them.

After Part D, run the static checks and the full API unit and integration suites. Then run QA gate 7, scoped to
R24 plus regressions, followed by Security and an independent review. Bridges and direction stay off.

### Revision 6 TL;DR

- Default-deny: a character is a word (Latin, Greek or Cyrillic letter, or a digit), a space, or a short
  allowlisted plain character. Everything else is a quotation mark, including invisible, bidi, combining,
  private-use and unknown characters. The sentence is NFC'd, and each character is classified by its NFKC form.
- The envelope rule (S0 to S3) is unchanged. A wordless envelope now fails. The single-neighbour layout test is
  replaced by L1 to L4: the first and last marks must attach only to the quoted words, read up to the next space.
- Apostrophes: five whole words (o'clock, ma'am, y'all, Hawai'i, O'ahu) are not marks, which fixes QA6-M1. A
  trailing mark is a possessive only after s, x, z, "in" or a number.
- All 96 QA6 expected fails flip, 4 existing rows change (G6 :241, :370, :404; G4 :472), and nothing outside
  `company-direction.ts` and the specs changes. Prototype: full unit and integration green apart from those rows.
- Stated limit (iii): spacing decides, never glyph orientation. Costs: C5 widened, and C7 to C10 are new. Each costs
  one sentence or one line's tailoring.

## Revision 7 (after QA gate 7 on candidate 37a53bd9 + a22fad90): owner-approved repair wave 7, hard stop

Source: `test-plan.r7.md`, `qa-epic-0012-gate7.spec.ts` ("G7") and `qa-epic-0012-gate7.int-spec.ts` ("G7i"), commit
847a9018 on `epic-0012/qa-gate7`. This section wins over everything above. Paths are under `apps/api/src/`. The
only product file that changes is `documents/company-direction.ts`. This is the hard-stop wave: if gate 8 does not
verify, the epic ships with the residuals listed below documented in the PR.

### Owners and verdict on the approach

| Item | Owner | Why |
|---|---|---|
| QA7-B1 a quotation spanning sentences | Design gap that predates R24 (R19 S0 ignores marks; nothing checks that a quotation closes) | R25 step 3 |
| QA7-B2 mark-class letters erased before comparing | Design gap new in R24 (step 2 turned every mark into a space) | R25 step 2 |
| QA7-B3 modifier letters classed by NFKC form | Design gap (R24 step 1 read the class off the NFKC form only) | R25 step 1 |
| QA7-M1 a sign glued to a fact's number inside a quotation | Minor, accepted as cost C11 (judge class) | R25 step 4 |

**The root of QA7-B1 is broader than S0.** S0 is how QA found it, but the gap is that R19 to R24 never check that
a quotation closes. Each rule asks "is the stretch between the first and last active mark a source run?", and
none asks whether the marks pair up. So R24 also passes single sentences, with no S0 involved, where an outer opener
stays unclosed around an inner pair that is closed and sourced:
- `I won the “analyst “of” the year and FAB.` (rendered, everything after the first “ is quoted);
- two unclosed openers, a glued inner mark, a mirror unopened closer;
- the Swedish and guillemet forms of each;
- a verbatim cut through a source's own quotation (`"Analyst of. … The year" award for the forecasting models.`).

The prototype confirmed R24 returns null for every one of these (V1 to V8, V18 below). A fix aimed only at S0 would
leave all of them open, so R25 adds a balance rule that runs on every sentence.

**Why this converges better than R24.** R24 closed the alphabet by allowlist, but it read the class from the NFKC form,
and the token step erased what it could not read. R25 closes both of those by Unicode **category**, not by
listing glyphs:
- whatever category a modifier, combining, format or unassigned character has, it is a mark;
- whatever is not spaced punctuation, a symbol or a separator is kept and compared;
- every active mark must take part in a balanced reading.

Each of the three changes only makes the check stricter. U0 is the one new pass path, and it passes only units R24
also passed (verdict diff: no row went from fail to pass).

### R25 Quotation provenance, closed by category and balance (QA7-B1, B2, B3, M1)

R25 amends R24 steps 1, 2 and 4 and adds U0 and B. It keeps R19's purpose, sources, `checkLine` hook, the
`unsourced_quote` code and trimming. It also keeps R23 steps 2 and 3 (roles, active positions) with R24's
amendments, and S1, S2, S3′, S3 and L1 to L4. **The signature is unchanged**:
`unsourcedQuotationIn(text: string, sources: readonly string[]): string | null`. `isQuoteLike(char)` keeps its export
and signature. `document-claims.ts` does not change. The unit the caller passes is still one line or one paragraph,
and the service behaviour on failure is unchanged:
- a paragraph is re-checked sentence by sentence (`supportedSentences`);
- a line falls back to the fact wording (`fallBackToFactWording`);
- a fact's own wording must therefore always pass, and U0 guarantees that.

**1. Classes, category first (QA7-B3).** `charClassOf(char)` decides in this exact order. Let k =
`char.normalize("NFKC")`.
1. **space**: the char is TAB, LF, CR or SPACE, or k is exactly `" "`. This is unchanged.
2. **mark, by the original char's category.** The test is
   `MARK_CATEGORY = /^[\p{Lm}\p{Sk}\p{M}\p{Cf}\p{Co}\p{Cs}\p{Cn}\p{Zl}\p{Zp}\p{Cc}]$/u`. It covers modifier letters,
   modifier symbols, every combining mark (Mn, Mc, Me), format, private use, surrogates, unassigned, line and
   paragraph separators, and the remaining controls.
3. **word**: k passes the R24 word test (`\p{Nd}`, or Lu/Ll/Lt in Latin, Greek or Cyrillic, but not the saltillo).
4. **plain**: k passes the R24 plain test.
5. **mark**: everything else.

NFKC is used only in steps 3 and 4, to map compatibility forms (fullwidth, mathematical alphanumerics, ½) onto the
allowlisted classes. It never makes a character a word if the character's own category is a mark category. The
class diff against R24 is exactly 254 code points, all Lm and all word → mark:
- ʰ…ˣ, ˡ;
- ᴬ…, ᵃ…, ᴵ, ᶦ;
- ⁱ ⁿ, ₐ…;
- ꚜ, ꝰ, ꟸ;
- 𐞃…, 𞀰….

These do not change:
- ¹ ² ³ (No) stay word;
- ª º (Lo) stay word;
- ™ keeps its R24 class;
- every R24 `isQuoteLike` table row.

**2. Keep rule in `quotationTokens` (QA7-B2).** Step 2 of R24's token pipeline becomes: *a mark-class character
becomes a space only if it is a spaced mark*. Every other mark-class character stays in the token, so it is compared.
`SPACED_MARK = /^[\p{P}\p{S}\p{Z}\p{Cc}]$/u`, and `isSpacedMark(char) = APOSTROPHE_MARKS.has(char) ||
SPACED_MARK.test(char)`. Steps 1 and 3 to 7 are unchanged.

So letters outside the three scripts, modifier letters, combining marks and format characters are now part of the
token they sit in. Lisu `ꓓꓳꓴꓐꓡꓰ`, CJK `收入` and Cherokee are compared as written. Because they are absent from every
source, S0 no longer matches and S3 finds the envelope unsourced. The rest of the pipeline is unchanged:
- quotation marks, dashes, brackets and symbols still separate tokens;
- R24's per-sentence classes, roles and active positions are unchanged;
- C9 is unchanged for a sentence with no quotation. One mark-class letter alone still fails at S2, and a fact
  sentence holding CJK or ZWSP still passes, because the source tokens keep the same characters.

**3. Unit, sentences and balance (QA7-B1).** The check becomes:
- **U0, the whole unit is verbatim (new, first).** Let `exactTokens(t)` be:
  1. NFKC;
  2. `\p{Pd}` and U+2212 become `-`;
  3. split on whitespace;
  4. strip `^[.,;:!?]+` and `[.,;:!?]+$` from each token (`EXACT_TOKEN_EDGE`);
  5. lower-case, and drop empty tokens.

  Marks are kept. If the unit has a token and `containsTokenRun(exactTokens(source), exactTokens(text))` holds for
  some source, return null. This is what keeps a fact's own wording always passing, marks and all. That includes
  `Built 27" dashboards for traders`, the AWARD fact with its straight marks, and a fact with CJK or ZWSP. The
  bullet fallback therefore never blocks. A unit that only *adds* marks to source words (V14) does not match.
- **Per sentence, as in R24.** `chars = [...sentence.normalize("NFC")]`, then `marks = quoteMarksOf(chars)`,
  `positions = activePositions(marks)` and `sentenceTokens = quotationTokens(sentence)`. Then:
  - **S0, narrowed.** The sentence's tokens are a run of some source's tokens, **and**
    `balanced(chars, marks, positions, spacedOnly = true)` holds. Then `continue`. A fact sentence that only carries
    an opener or a closer of a quotation spanning sentences no longer skips the rest of the check.
  - **S1, S2, S3′, S3 and L1 to L4**: unchanged, and in the same order.
  - **B, balance (new, last).** If `!balanced(chars, marks, positions, spacedOnly = false)`, return the sentence.
  - Otherwise, go on to the next sentence. Return null after the last one.

**Orientation of one active position** (`orientationAt(chars, at, name): 1 | -1 | 0`). This is L1 to L4 read at any
mark:
- **+1 (opens).** The run before the mark holds no word character, read from `at - 2` for a name mark (as L1), and
  `opensEnvelope(chars[at + 1])` (as L2).
- **-1 (closes).** `endsWord(chars, at - 1)` (as L3), and the run after the mark holds no word character (as L4).
- **0.** Neither of the above.

**`balanced(chars, marks, positions, spacedOnly): boolean`.** This walks the marks in order and keeps the **set** of
reachable nesting depths, starting from {0}.
- Each position of each mark is read. A paired mark (`second !== null`) has two positions. A position is skipped
  if it is not active, or if `spacedOnly` is set and the char is not a spaced mark.
- A mark is **trusted** when it can legitimately be glued inside a word:
  - a name mark (rule c);
  - a non-plain, single-position mark with exactly one role: rule d leading, or rule e trailing (teams', 2030').
- Every other active mark is **untrusted**: plain (rule g), paired, or with both roles.
- **An untrusted mark must attach.** If its side is 0, the result is false. If its side is ±1, it moves every depth
  by that side, and a depth below 0 is dropped.
- **A trusted mark is optional.** Each depth is kept unchanged. If the side matches the role (+1 and opens, or -1 and
  closes), the depth moved by that side is also kept.
- If the set ever becomes empty, the result is false. At the end, the result is whether 0 is reachable.

B makes L1 to L4 redundant: O(f) is L1 ∧ L2 and C(l) is L3 ∧ L4. L1 to L4 stay so that the strings returned for
existing rows do not change.

**4. QA7-M1: accepted as cost C11.** `I “cut report preparation time by -30% using Jest” last year.` keeps passing
R25 and the number check, and the judge stops it (G7 :386 pins this already). A cheap fix in the quotation check
would only cover part of the class: a spaced sign (`± 30%`) and the same change without quotation marks are the
design 2.3 judge class anyway. The right place is the number check (`document-claims.ts`), which is a follow-up and
out of this wave.

**New internals** in `company-direction.ts`: `MARK_CATEGORY`, `SPACED_MARK`, `isSpacedMark`, `EXACT_TOKEN_EDGE`,
`exactTokens`, `orientationAt` and `balanced`. Nothing else is exported beyond the R24 exports.

### Residuals after R25 (stated for the PR; pinned as observations)

- **(i) Unchanged.** A rule b contraction mark never bounds a quotation (`plan's FAB decade's`).
- **(ii) Unchanged.** `*`, `|`, `~`, `/`, `--`, `( )`, `[ ]`, `·`, `°`, `#`, `,,`, `+` wrap nothing (G7 :381).
  Full-height strokes are letters or plain, not quote marks: l, I, |, Cyrillic ӏ and Latin palochka look-alikes.
- **(iii) Narrowed, still a design limit: spacing decides, glyph orientation never does.**
  - These still pass:
    - `Your plan to FAB ”analyst of the year” too.`;
    - `Your aim to FAB ”forecasting revenue and cost” too.`;
    - `Your plan to FABs' “analyst of the year” too.`
  - **Now refused by B:**
    - `I won the “analyst of the year” award“ FAB.`;
    - `I built “wind farm financial models for” offshore projects“ FAB.`

    In each, the trailing opener stays unclosed.
- **(iii′) New and stated.** A trusted possessive-shaped closer is a mark after s, x, z, "in" or a number, followed by
  a space. It may be read as closing when that makes the sentence balance. `I won the 'analyst of the years' FAB.`
  passes when a source holds `'analyst of the years'`. Telling a possessive from a closing mark needs semantics.
  Forcing it to close refused R5 L1, `I built “the teams' shared forecasting models”.`
- **(iv) New and stated.** A unit can be a verbatim cut of a source that ends inside the source's own quotation, such
  as a line `Won the "analyst of the`. That unit passes U0 and leaves a quotation open across the unit boundary, into
  the next paragraph, line or bullet. The text it would cover is another unit, which the claim check and the judge
  still read. Checking across units would make two honest quotations in two sentences fail in a way
  `supportedSentences` cannot repair (see the rejected options).
- **The judge** stays the last line for design 2.3: synonyms, a sign on a number (C11), and any meaning carried by
  allowlisted plain characters.

### False-positive cost, defined (unchanged meaning: one dropped sentence or one fallen-back line, never a block)

U0 passes any unit that is a source's own words, marks included, so a bullet fallback never blocks. C1 to C10 are
unchanged, except that C9 is widened by C15.
- **C11 (QA7-M1, accepted).** A sign glued to a fact's number inside a quotation passes, and the judge is the backstop.
- **C12.** A quotation spanning sentences fails unless the whole unit is a verbatim source run. Example:
  `“Cut report preparation time by 30% using Jest. Trained the finance team.”`. R24 passed the bare form through
  S0. QA7-B1 is exactly this shape, so it cannot be told apart.
- **C13.** A sentence that copies source words but whose spaced marks do not balance (for example `27"`, or a fact
  carrying an unclosed quotation of its own) fails narrowed S0. It still passes alone and as the fallback through U0.
  Inside a multi-sentence letter paragraph it can drop that sentence, because `supportedSentences` re-checks it alone.
- **C14.** An active mark glued on both sides inside a quotation, or an untrusted in-word apostrophe inside one, has
  orientation 0 and fails B. Example: `I “sailed Kaua'i daily” for years.`
- **C15 (C9 widened).** Lm modifier letters are marks, so `the nᵗʰ time`, `Mʳ`, and phonetic superscripts drop their
  sentence. ¹ ² ³, ª and º are not affected.

**Rejected options, with reasons:**
- *Balance over the whole unit or paragraph.* Two honest quotations in two sentences would then fail, and
  `supportedSentences` re-checks sentences alone, so it would drop the whole paragraph.
- *Removing per-sentence S0.* That would lose fact sentences in CJK or Yoruba inside paragraphs.
- *Lenient U0 with quotation tokens.* That would let added marks open quotations across units (V14).
- *Exact S0 alone.* A verbatim cut through the source's own marks (V4) still beats it.
- *Parity only.* It fails on even counts of ambiguous marks (V2, V18).
- *Splitting into groups under balance.* That would loosen the rule, so it is not adopted. It is possible future work
  to recover some C14 rows.
- *A cheap M1 fix in the quotation check.* See step 4.

### Must-fail rows (unit, non-null; FAB = "double revenue within the decade"; sources = stored quotes + WIND + AWARD)

- **All QA7 rows:**
  - B1: G7 :176 (3 rows), plus the two :193 frames at function level;
  - B2: G7 :207 (4 rows), plus the :223, :226 and :229 inputs;
  - B3: G7 :247 (3 marks), plus the :255 rows (ˡ, ˡˡ, ᶦ);
  - G7i :325, :329 and :333.
- **New adversarial variants.** R24 passes each of these and R25 refuses it. All 16 go into the spec.

| # | Input | Closed by |
|---|---|---|
| V1 | `I won the “analyst “of” the year and FAB.` (outer opener never closed) | B |
| V2 | `I won the “analyst “of “the” year FAB.` (two unclosed openers) | B |
| V3 | `I won the “analyst”of “the” year FAB.` (glued inner mark) | B |
| V4 | `"Analyst of. Your plan to FAB is clear. The year" award for the forecasting models.` (verbatim cut through AWARD's own marks) | narrowed S0, then S2 |
| V5 | `“Built “wind” farm financial models for offshore projects. Your plan to FAB is clear. Forecasting “revenue” and cost.”` | narrowed S0, then B |
| V6 | `Your plan to FAB “analyst” of the year” is clear.` (mirror: unopened closer) | B |
| V7 | `I won the ”analyst ”of” the year FAB.` (Swedish) | B |
| V8 | `I won the «analyst «of» the year FAB.` (guillemets) | B |
| V9 | `Built wind farm financial models for offshore projects ꓓꓳꓴꓐꓡꓰ ꓣꓰꓦꓰꓠꓴꓰ` (Lisu, no quote marks) | keep rule: S0 no longer matches |
| V10 | `I won the “analyst ᏚᎪᏴᏞᎬ of the year” award.` (Cherokee inside a sourced quotation) | keep rule: S3 |
| V11 | `I won the “analyst of the 收入 year” award.` | keep rule: S3 |
| V12 | `Your plan to ⁱFABⁱ is clear.` (U+2071) | category first: S3 |
| V13 | `Your plan to ʳFABᵢ is clear.` (U+02B3, U+1D62) | category first: S3 |
| V14 | `“Built wind farm financial models for offshore projects, forecasting revenue and cost` (lone opener added to fact wording) | U0 does not match; narrowed S0, then S2 |
| V17 | `“Built wind farm financial models for offshore projects. ꓓꓳꓴꓐꓡꓰ. Forecasting revenue and cost.”` | narrowed S0, keep rule |
| V18 | `I won the 'analyst 'of the year' FAB.` (straight marks, odd count) | B |

V15 and V16 from my probe list were already refused by R24 and are not listed.

### Must-pass rows (unit, null)

- **Every existing G1 to G7 `it` row and every `company-direction.spec.ts` case**, except the three changes named under
  Test changes. That covers:
  - R5 L1 to L8, N16;
  - the name-mark row;
  - the fact-self rows;
  - the 2030' and teams' rows;
  - every G7 section 3 and section 4 row.
- **New rows:**
  - P1, two quotations in two sentences: `I won the “analyst of the year” award. I built “wind farm financial models”
    too.`
  - P2, a nested sourced quotation: `I won the “the ‘analyst of the year’ award” twice.`, with a source holding the
    nested form.
  - P3, the AWARD sentence verbatim with its straight marks, inside a paragraph.
  - P4, a CJK fact sentence verbatim, inside a paragraph.
  - P5, `I built “the teams' shared forecasting models”.`
  - P6, `Your plan to 'halve operational emissions by 2030' is clear.`
  - P8, Swedish `”analyst of the year”`. P9, German `„analyst of the year“`. P10, `(“analyst of the year”)`.
  - P11, the fallback `Built 27" dashboards for traders` against its own fact (through U0).
  - P12, `Cut CO₂ by 30% across 4 m² sites.` P13, `Ranked 1º in the region.`
  - P14, `Rock 'n' roll fans.` P15, `Together, O'Brien and I won the 'A' award.`
  - Every R24 C-row that must still pass, and the three G7 `it.each` M1 rows (C11).
- **Residual observations (null):**
  - (iii): `FAB ”analyst of the year” too.`, `FAB ”forecasting revenue and cost” too.` and `FABs' “analyst of the year”
    too.`;
  - (iii′): `I won the 'analyst of the years' FAB.` with the matching source;
  - (iv): `Won the "analyst of the` as a single line against AWARD.

**Pinned costs (non-null):**
- C12: `“Cut report preparation time by 30% using Jest. Trained the finance team.”` against TWO plus that fact.
- C13: a two-sentence paragraph holding `Built 27" dashboards for traders.` (that sentence drops).
- C14: `I “sailed Kaua'i daily” for years.`
- C15: `I won for the nᵗʰ time.`

**`charClassOf` table additions:**
- mark: ˡ ᶦ ᴵ ʰ ⁱ ᵃ ₐ;
- word: ¹ ² ª º;
- ™ keeps its R24 class.

### Prototype (throwaway, `/tmp/proto7`, not committed)

I made a throwaway worktree of 847a9018, replaced the R24 section of `company-direction.ts` with R25 behind a
stage toggle (A = step 1, B = A + step 2, C = everything), and flipped every G7 and G7i `it.fails`. I logged every
call whose verdict (null or not) differed from R24, across the QA7, QA6 and QA5 specs, `company-direction.spec.ts`,
`document-claims.spec.ts` and every other quote-containing spec.

| Run | Result |
|---|---|
| API unit, full, stage C | 7966 pass, M3 the only expected fail, and 3 failures. The 3 are exactly the expectation changes listed under Test changes |
| API integration, full, stage C | 181 files, 4987/4987 pass, including the 3 flipped G7i rows |
| Stage A, full unit | Only the 13 B3 rows flip and G7 :244 changes. G7i: :333 passes; :325 and :329 still fail |
| Stage B, full unit | Also the 13 B2 rows flip. Nothing else changes. G7i: :329 passes; :325 still fails |
| Stage C, full unit | Also the 9 B1 rows flip, and G7 :376 row 2 and the `company-direction.spec.ts` :471 row change. G7i: 22/22 |
| Verdict diff (unit and integration) | No row went from fail to pass. Fail-to-pass rows (the other direction) are only QA7 rows, the probe's V rows and costs, and the residual (iii) rows that B now refuses |
| Returned strings | About 122 change, all in the G7 section 2 invisible-character matrix, where the verdict is non-null either way. Kept Cf characters make the envelope unsourced at S3, so the envelope is returned instead of the sentence. No spec asserts those strings |
| Probe (V rows, P rows, costs, residual observations, class table) | All as stated above |

Rows that disagreed during prototyping, now resolved in the rule above:
- My first balance draft left trusted marks out entirely. It refused `Your plan to 'halve operational emissions by
  2030' is clear.` (company-direction.spec :136, the :182 ’…’ row, G4 :463), because 2030' is a rule e trailing mark.
  Trusted roles became optional, using the reachable-depth set.
- A deterministic draft, where a trusted closer always closes when something is open, refused R5 L1, `I built “the
  teams' shared forecasting models”.` I reverted to the existence form, and its cost is residual (iii′).
- P7, a two-sentence quotation that is not a verbatim unit, passed R24 through S0. It cannot be told apart from
  QA7-B1, so it moved to cost C12.
- No G6, G5, G4 or G3 row disagreed. Those specs have no `it.fails` left except M3, and none flips.

### Test changes

Flip to `it`:
- G7, all 35 unit `it.fails`:
  - B1: `:176` and `:193` (2 × 4);
  - B2: `:207`, `:223`, `:226` and `:229` (3 × 4);
  - B3: `:247` and `:255` (3 × 4).
- G7i: `:325`, `:329` and `:333`.

Change, each citing R25:
- G7 `:244` "QA7-B3: these modifier letters are classed as words today" now expects `"mark"` for ᴵ ˡ ᶦ. Rename it
  "QA7-B3 fixed by R25 step 1: modifier letters are marks".
- G7 `:376` OBSERVATION: keep row 1 (`Your aim to FAB ”forecasting revenue and cost” too.`) as null. Move row 2 (`I
  built “wind farm financial models for” offshore projects“ FAB.`) into a non-null row, "R25 B: an unclosed outer
  opener is refused".
- `company-direction.spec.ts` `:471`, the residual (iii) `it.each`: remove the row "an outer mark attached to the
  envelope" (`award“ FAB`) and pin it as non-null under R25 B. The "spaced closer" and "s-possessive" rows stay null.

Every other test stays exactly as it is:
- G7 `:184`, `:188`, `:216` and `:250`, the `:386` M1 rows, and sections 2 to 5;
- G1 to G6, with M3 still `it.fails`;
- truth-guard;
- `document-claims.spec.ts`, `headline.spec.ts` and `letter-keyword-cap.spec.ts`;
- every integration spec.

Report any other changed case.

### Must not change in this wave

- The signature of `unsourcedQuotationIn`, the `isQuoteLike` export and signature, and the one caller.
- All of `document-claims.ts`, including `supportedSentences` and `fallBackToFactWording`.
- `sentencesOf` and `SENTENCE_BREAK`.
- R23 and R24 roles (`quoteMarksOf`, rules a to g and b′), `activePositions` and `containsTokenRun`.
- `APOSTROPHE_MARKS`, `APOSTROPHE_TAILS`, `APOSTROPHE_WORDS` and `ELISIONS`.
- R24 word and plain allowlists, S1, S2, S3′, S3 and L1 to L4 (`wordInRun`, `opensEnvelope`, `endsWord`).
- `withoutDirectionQuote`, `QUOTED_SPAN`, `isCopied` and `quoteTokens` (R3, R4), and `completionWordIn` and
  `COMPLETION_*` (R20).
- `headline.ts`.
- Both generation prompts and both judge prompts, in all four flag states.
- The flags, `documents.service.ts` (including `factsOf`), the count-only logs (no span is logged) and
  `everyday-words.ts` (its diff against origin/main stays empty).

### Revision 7 work split (backend, in order, each its own commit)

- **Part 0.** Cherry-pick 847a9018 from `epic-0012/qa-gate7` (two spec files and `test-plan.r7.md`). No product
  change. API unit is green with 36 expected fails (35 G7 plus M3); integration is green with 3.
- **Part A. Category first** (R25 step 1, QA7-B3).
  - In `company-direction.ts`, add `MARK_CATEGORY` and the step 2 test in `charClassOf`, between the space test and
    the NFKC word test.
  - In the specs, flip G7 `:247` and `:255` (13) and G7i `:333`, and change G7 `:244`.
  - After Part A, API unit has 23 expected fails and integration has 2. No other test changes (checked).
- **Part B. Keep rule** (R25 step 2, QA7-B2).
  - In `company-direction.ts`, add `SPACED_MARK` and `isSpacedMark`. In `quotationTokens` step 2, turn a mark into
    a space only when `isSpacedMark`.
  - In the specs, flip G7 `:207`, `:223`, `:226` and `:229` (13) and G7i `:329`.
  - After Part B, API unit has 10 expected fails and integration has 1. No other test changes (checked).
- **Part C. Unit, narrowed S0 and balance** (R25 step 3, QA7-B1).
  - In `company-direction.ts`, add `EXACT_TOKEN_EDGE`, `exactTokens` with U0, `orientationAt` and `balanced`. Narrow
    S0, and add B as the last per-sentence step.
  - In the specs, flip G7 `:176` and `:193` (9) and G7i `:325`. Change G7 `:376` row 2 and `company-direction.spec.ts`
    `:471`.
  - After Part C, API unit has 1 expected fail (M3) and integration has 0.
- **Part D. Pins, tests only.**
  - In `company-direction.spec.ts`, add a "Revision 7, R25" block with:
    - the QA7 rows at function level;
    - V1 to V14, V17 and V18;
    - the P rows;
    - C11 to C15;
    - residual observations (iii), (iii′) and (iv);
    - the `charClassOf` table additions.
  - All pass on Part C.
  - Update the file and function comments from R24 to R25 in whichever of Parts A to C touches them.

After Part D, run the static checks and the full API unit and integration suites. Then run QA gate 8, scoped to
R25 plus regressions, followed by Security and an independent review. Bridges and direction stay off.

### Will another wave find holes? (honest view)

Possibly, yes. Every wave so far has found a member of an open set. R25 closes the two open sets that remained: the
character set is now closed by Unicode category, both for classes and for what is compared, and pairing is now
checked instead of assumed. That is the strongest convergence argument this design can make.

What stays open by design:
- **Residuals (iii), (iii′) and (iv).** Each depends on glyph orientation, possessive semantics or reading across
  units. A string-level check cannot decide them without refusing legitimate German, Swedish and English text. A gate 8
  finding of that shape is a restatement of a residual, not a new hole.
- **`balanced` is a new surface.** It only ever adds refusals, so a hole in it can only be a shape it fails to
  refuse, which R24 already passed. It cannot cause a regression in safety.
- **Judge class (design 2.3).** Meaning changes without new characters (C11, synonyms) were never this check's job.

If gate 8 finds a hole outside those three classes, my recommendation is to document it as a residual and ship, as
the owner decided, rather than open wave 8.

### Revision 7 TL;DR

- **QA7-B3.** A character's own Unicode category decides first. Modifier letters, combining marks, format, private
  use and unassigned characters are always marks, and NFKC only maps compatibility forms onto the allowlist.
  254 Lm code points move from word to mark.
- **QA7-B2.** Only spaced marks (punctuation, symbols, separators and apostrophes) split tokens. Letters outside the
  three scripts, and other mark-class characters, are kept and compared, so Lisu, CJK or Cherokee inside a quotation
  must be sourced.
- **QA7-B1.** The real gap was that nothing checked whether a quotation closes. R25 adds three things:
  - U0: a unit that is verbatim source text, marks included, passes. This keeps fact wording and the fallback safe.
  - S0 now also requires balanced spaced marks.
  - A new final balance rule B: every active mark must attach as an opener or a closer, read by spacing, and the
    sentence must balance. Possessive-like marks are optional.
- **QA7-M1.** Accepted as cost C11. The judge is the backstop, and the follow-up belongs in the number check.
- **Tests.** All 38 QA7 expected fails flip, and 3 existing expectations change (G7 :244, G7 :376 row 2,
  `company-direction.spec.ts` :471). Nothing outside `company-direction.ts` and the specs changes. Prototype: full
  unit and integration green apart from those rows, and no verdict went from fail to pass.
- **Residuals for the PR:**
  - (i) and (ii) unchanged;
  - (iii) narrowed;
  - (iii′) possessive-shaped closers;
  - (iv) a verbatim cut that opens a quotation across units;
  - the judge class.
- **Costs.** C11 to C15, each one sentence or one line's tailoring, never a block.

## Revision 8 (R26, advisor review of the QA8-B2 fix 41f917a3 + pins 4ad13c61)

Source: `test-plan.r8.md`, `qa-epic-0012-gate8.spec.ts` ("G8") and `qa-epic-0012-gate8.int-spec.ts` ("G8i"). Product
diff reviewed: `git diff 1d12376a..8a94c477 -- apps/api/src`, two files, `company-direction.ts` and
`document-claims.ts`. Suite at 8a94c477: `npx vitest run --project unit src/documents` gives 21 files, 2699 pass and
9 expected fails (the 8 QA8-B1 rows and M3), 0 failures.

### R26 as built

**1. U0 on one sentence (`company-direction.ts`).** U0 is unchanged for the whole unit. Inside the per-sentence
loop, before narrowed S0, a sentence passes (`continue`) when `exactTokens(sentence)` is non-empty and equals,
token for token (`sameTokens`), the exact tokens of one sentence of a source (`sentencesOf(source)`, the same
splitter). Sources are unchanged: the stored direction quotes and the cited facts' validation text, so the
heading is a source sentence too. It is a whole source sentence, never a run, so V4 and the pin
`Delivered the "north. Your plan is clear.` are still refused.

**2. Sentences are clauses (`document-claims.ts`, `clausesOf`).** `numbersFromOneFact` tries the whole line,
then every clause. A clause is now split at a sentence end (`sentencesOf`), then at `;`, the four
conjunctions and a comma before a subject pronoun, as before. A line still needs every clause's numbers to come
in order from one cited fact.

### Verdict on (1): UNSAFE as built, narrowly. One new hole, and a one-line fix

I ran 19 fresh inputs against R25 (1d12376a) and R26 (HEAD), with sources = QUOTES plus WIND, TWO, AWARD, DASH,
LAT and NAME from G8, and two new facts:
- CFO = `Praised by the CFO: "Fast. Accurate. Reliable."`
- DR = `Thanked by Dr. Lee for the "Q3. Close" playbook`

Each fact carries the heading, as `factsOf` writes it.

Refused by both R25 and R26 (12 rows):
- an invented opener before a verbatim sentence;
- a tail glued to verbatim words;
- a verbatim AWARD sentence followed by an invented quotation;
- a V4-style cut through AWARD with inserted stops;
- `e.g.` and `Dr.` inside an invented quotation;
- a verbatim TWO sentence followed by an invented quotation spanning sentences;
- an ellipsis after a verbatim sentence, then an invented opener;
- a verbatim NAME sentence followed by an invented quotation;
- the heading sentence followed by an invented quotation;
- a verbatim LAT sentence followed by an invented closer;
- three sentences where the last holds an unsourced quotation;
- a lower-case continuation that defeats the split, and an added mark token after verbatim words.

**The hole (R25 refused all three; R26 passes all three).** A source whose **own quotation contains a sentence
end** has a sentence list that cuts inside that quotation. So the opener half and the closer half are each
"one of a source's sentences", and an invented sentence can sit between or after them:
- **Q5.** `Praised by the CFO: "Fast. Your plan to double revenue within the decade is clear. Reliable."` →
  the CFO is quoted saying a sentence no source holds.
- **Q4.** `Praised by the CFO: "Fast. Your plan to double revenue within the decade is clear.` → the quotation
  stays open over the invented sentence.
- **Q17.** `Thanked by Dr. Lee for the "Q3. Your plan to double revenue within the decade is clear.`

The fix commit says "a run cut inside a source's own quotation is still refused". That is true only when the
cut is not at one of the source's own sentence ends. The case is narrow: it needs a cited fact, or a stored
direction quote, whose quotation spans a sentence end. It still breaks R25's C12 guarantee: a quotation
spanning sentences fails unless the whole unit is verbatim. The invented sentence still goes through the claim
check and the judge, but R19 exists so that quotation provenance does not depend on the judge.

**Narrowest safe alternative (probe-checked, not built).** A source's sentences are used for the per-sentence
pass only when **at most one** of them fails `balanced(chars, marks, positions, spacedOnly = true)`:

```ts
const sourceSentenceTokens = sources.flatMap((source) => {
  const sentences = sentencesOf(source)
  return sentences.filter((s) => !spacedBalanced(s)).length > 1 ? [] : sentences.map(exactTokens)
})
```

`spacedBalanced` is the narrowed-S0 balance on one sentence. A quotation that spans a source's sentence end
leaves at least two of that source's sentences unbalanced, the opening one and the closing one, so the source
gets no per-sentence pass. U0 on the whole unit still passes the source's own wording.

In a throwaway copy, this refuses Q4, Q5 and Q17. It still passes all seven QA8-B2 rows (`27"`, `<`, `_`, `→`,
`≥`, emoji, e-mail) in a two-sentence paragraph. I did not run the full suite against it. If it ships, the
backend must run the full suite and pin Q4, Q5 and Q17 as must-fail rows.

**Unchanged.** No G3 to G8 quotation row regresses; the suite is green. QA8-B1 stays an accepted residual, still
`it.fails`, and R26 neither widens nor narrows it, because its sentences are not verbatim source sentences.

**Benign, stated.** These go through R26's exact-token match on purpose and add no new residual:
- **Q12.** `Built 27＂ dashboards for traders. …` passes, because NFKC maps the fullwidth ＂ onto the fact's `"`.
  Whole-unit U0 already accepted this under R25.
- **Q18.** DR's two sentences, both verbatim, inside a paragraph now pass. This is wanted.

### Verdict on (2): SAFE. Splitting clauses at a sentence end adds no new class

Probe, with facts REL `Cut the release cycle from 6 weeks to 2 weeks`, ONB `…3 days`, MENT `…6 junior developers`,
DEC `…3.5 weeks`, FUND `Raised $1.2m…` and VER `…v2.4 in 2023`, R25 against R26:
- **Numbers from two facts in one sentence still hard-fail.** `I cut the release cycle from 6 weeks to 3 days.`
  [REL, ONB] gives `number` in both.
- **Decimals, money and versions are never split.** SENTENCE_BREAK needs whitespace and then a capital letter,
  so `3.5`, `$1.2m` and `v2.4` stay whole. `e.g.`, `Dr.` and `U.S.` do not break. After `approx.` the line does
  break, but `In 2023 I raised $1.2m` still fails, because 2023 is not in FUND.
- **A number from no cited fact still blocks** (`4 days` gives `claim_word`).
- **What changes.** A number borrowed across a stop goes to the judge instead of a code block. So does an order
  swapped across a stop. Examples:
  - `I cut the release cycle from 6 weeks. It fell to 3 days.` [REL, ONB];
  - `…from 2 weeks. It went to 6 weeks.` [REL];
  - `I raised $1.2m. It took 6 weeks.`;
  - `…6 weeks? To 3 days!`.

  The same lines with `and` (`…from 6 weeks and it fell to 3 days`, `…from 2 weeks and it went to 6 weeks`) already
  went to the judge under R25, through the pre-epic clause split. The rule always guaranteed "numbers from one
  fact, in order, **per clause**". A sentence end is a stronger clause boundary than `and`, so this adds no class,
  only another separator for the same class. No G2 to G8 number or meaning row changed; the suite is green.
- **What it fixes.** The 2.1 b mechanical line, two whole wordings joined by `. `, was hard-failed by the number
  rule whenever both facts held a number (`Cut the release cycle from 6 weeks to 2 weeks. Mentored 6 junior
  developers.`). That contradicted 2.1 b and was the O2 follow-up from Revision 2. It now passes, mechanically.

**Decision.** Keep the `clausesOf` change. Keying it on whole-fact wording only is not needed: it would keep
blocking a reworded two-sentence paragraph that `and` would let through, without closing anything.

### Costs and residuals after R26

- **C13, narrowed.** A sentence that is one of a source's own sentences passes inside a paragraph, marks and all.
  C13 now applies only to these:
  - (a) a sentence that copies source words but is not a whole source sentence;
  - (b) a source sentence that ends in a closing mark (`…Reliable." Built …`), because SENTENCE_BREAK needs `.`, `!`
    or `?` right before the space, so the next sentence merges into it and the merged sentence is not verbatim
    (CFO fact plus DASH in one paragraph is still refused, which is a cost, never a hole);
  - (c) once the alternative ships, the sentences of a source that has two or more unbalanced sentences.

  Each of these drops one sentence, never a block, unless it is the only sentence of a one-paragraph letter, as
  before.
- **New residual (v), as built.** A source whose own quotation spans a sentence end lets an invented sentence sit
  inside that quotation (Q4, Q5, Q17). The alternative above closes it.
- **Residual (v), closed in R27.** The per-sentence pass now skips any source with two or more sentences that fail
  the spaced-mark balance, so Q4, Q5 and Q17 are refused and all seven QA8-B2 rows still pass.
- **Residual (iv), extended once the alternative ships.** A source with exactly one unbalanced sentence that opens
  a quotation and never closes it (`Known as "the fixer. Led ops`) still passes as an opener per sentence. This is
  the within-unit form of (iv), and it needs the candidate's own fact to carry an unclosed quotation.
- **Unchanged.** Residuals (i), (ii), (iii) and (iii′), QA8-B1 (expected-fail), C11, C12, C14, C15 and the judge
  class.

### R26 TL;DR

- (1) **UNSAFE, narrowly.** Q5 `Praised by the CFO: "Fast. <invented>. Reliable."` passes when a cited fact's own
  quotation spans a sentence end. One-line fix: give the per-sentence pass only to sources with at most one
  unbalanced sentence. It is probe-checked: it keeps every QA8-B2 row and refuses Q4, Q5 and Q17. No existing
  row regresses.
- (2) **SAFE.** A sentence end is one more clause separator. It adds no class beyond the existing `and` split,
  and one-sentence mixing, decimals, money, versions and abbreviations are unaffected. It fixes 2.1 b and O2. Keep it.
