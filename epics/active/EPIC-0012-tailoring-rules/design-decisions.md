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
