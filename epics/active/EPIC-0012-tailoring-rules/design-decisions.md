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
