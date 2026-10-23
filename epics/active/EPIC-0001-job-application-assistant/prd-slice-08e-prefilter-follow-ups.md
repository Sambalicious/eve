# EPIC-0001 slice 8e PRD addendum: pre-filter follow-ups

Addendum to `prd-slice-08d-postings-follow-ups.md` r1 (sha256 `44f6807d95630e145a9b17c25a598941a881505fba01afed1f75a21955c59593`, "the 8d PRD"). It adds criteria for slice 8e and changes the 8d PRD only through the edit list below. Terms follow `CONTEXT.md`. Binding scope: `.runs/slice-08e/scope.md` (Candidate, 2026-10-22 16:20Z and 16:37Z). Base: `origin/main` eb6fe90. AC IDs use the form `8e.<n>`.

Sources:
- QA3-OBS-01 in `.runs/slice-08d-b/reports/recheck-CR8D-02.md`.
- SEC-8D-06 and SEC-8D-07 in `.runs/slice-08d-b/reports/security-review.r1.md`. Probe: `.runs/slice-08d-b/security2/probe-prefilter.mjs`.

### Problem statement

Slice 8d is live and its pre-filter left two small gaps, both in the deterministic title check that runs before any AI cost.

The first gap fails closed. French inclusive titles such as "Ingénieur(e) logiciel", "Ingénieur·e logiciel" and "Ingénieur-e logiciel" are skipped as `not_software_role`, while "Ingénieure logiciel" passes. The cause is the 8d.1 phrase `ingenieure? logiciel`: it needs a space right after "ingenieur" or "ingenieure", and the bracket, middle dot or hyphen breaks it. A real software job lands on the Skipped tab.

The second gap fails open. The business-development check turns punctuation into spaces, but some separators are not punctuation in Unicode. Symbols (`+ ~ | = ∕`) and the apostrophe-like letters U+02B9, U+02C8, U+A78C and U+02CB still split "Développeur" from "commercial" or "d'affaires". "Développeur+commercial" then matches a developer word and costs one AI evaluation, capped by the spend ceiling and daily caps.

Neither gap is urgent. Both are mechanical fixes with no new words.

### Goals

- Inclusive French "Ingénieur(e)", "Ingénieur·e" and "Ingénieur-e" logiciel or développement titles reach evaluation for new postings, like "Ingénieur logiciel".
- Every business-development title that SEC-8D-06 lists as a separator variant is skipped before AI evaluation.
- No title that passes today is skipped after the change, other than those business-development variants. E-commerce developer titles keep passing.
- The shared fold, the stored `title_folded`, the classifier and every other skip list stay byte-for-byte as in eb6fe90, so no backfill is needed.

### Non-goals

- New words in any list. "commerce", "Business" and "Cial" are not added to the business-development list (Candidate decision, `scope.md` item 2). Nor are singular "d'affaire", "negocios" without "de", or "nuevos negocios". These titles keep their eb6fe90 result.
- Re-running the pre-filter on stored postings. A posting stored as `skipped / not_software_role` stays skipped (8S.5, 8d.5).
- Classifier, ranking tier, Role Preference, UI, copy or API contract changes.
- Other inclusive forms that already pass ("Programmeur(se)", "Ingeniero/a de software", "Entwickler*in"). They are already covered and get no new rule.

### Future backlog

**Business-development wording the list lacks**
- What it is: skip "Développeur commerce", "Développeur Business", "Développeur Cial", "Développeur d'affaire", "Desarrollador, negocios" and "Desarrollador de nuevos negocios".
- Why it was deferred: the Candidate chose no word additions. "commerce" and "business" sit next to e-commerce and business-application developer titles, so a new word risks a false skip, and a false skip hides a job.
- Why it's worth picking up: each such title costs one AI evaluation and may show as a false Match.
- Rough prerequisite: Skipped-tab and evaluation counts showing these titles actually arrive from the boards.

**One shared separator-free form for every phrase list**
- What it is: run all multi-word phrase checks (software, non-software, engineer titles) on the separator-free form, not only the business-development and inclusive-Ingénieur checks.
- Why it was deferred: it changes results for existing rows in ways no review asked for, and needs its own flip analysis.
- Why it's worth picking up: one rule instead of three, and no more separator gaps.
- Rough prerequisite: a corpus of real titles from the boards.

### Target users

The Candidate from `prd.r4.md`: a senior frontend engineer and hands-on technical lead in Nigeria, applying to remote roles that are sometimes posted in French, Spanish, Portuguese or German.

### User stories

1. As the Candidate, I want inclusive French engineer titles evaluated, so that a software job is not skipped because the employer wrote "Ingénieur(e)".
2. As the Candidate, I want business-development titles skipped whatever separator the employer used, so that my evaluation budget goes to software jobs.
3. As the Candidate, I want e-commerce developer titles to keep reaching evaluation, so that the stricter check does not hide real jobs.
4. As a maintainer, I want a failed lock wait to report the lock error, not the cleanup error, so that I can see why an attempt failed.

### Acceptance criteria

**8e.1 to 8e.3. Inclusive "Ingénieur(e)" titles pass (QA3-OBS-01)**

- [ ] 8e.1 A title passes the software-word check when its separator-free form (8e.4) contains the whole-word phrase "ingenieur", optionally followed by "e" or " e", then " logiciel" or " developpement". Examples: "Ingénieur(e) logiciel", "Ingénieur·e logiciel", "Ingénieur-e logiciel", "Ingénieur(e) développement". The other separators the form removes give the same result ("Ingénieur.e logiciel", "Ingénieur/e développement"). This check is added alongside the existing `SOFTWARE_TITLE` and `SOFTWARE_TITLE_8D` tests. Those two lists stay as they are and still run on the plain fold.
- [ ] 8e.2 The order in `isSoftwareTitle` is unchanged. The engineer-title list (8S.1), the business-development check (8d.2) and the HR rule (8S.2) still run first, and the existing non-software words still skip a title without "engineer" (8d.3). So "Ingénieur(e) développement commercial" and "Ingénieur·e commercial" stay skipped, and so does "Ingénieur(e) civil", which has no software phrase.
- [ ] 8e.3 "Ingénieur logiciel", "Ingénieure logiciel" and every other 8d.1 title give the same result as in eb6fe90.

**8e.4 to 8e.5. Separator variants of business-development titles are skipped (SEC-8D-06, mechanical part)**

- [ ] 8e.4 `businessDevelopmentForm` replaces the 8d.2 (r1) punctuation rule. In the copy of the folded title used by the business-development check, these characters become a space:
  - every character that is not a letter (`\p{L}`), a digit (`\p{N}`) or whitespace. This covers every `\p{P}` character, the backtick and the symbols `+ ~ | = ∕` (U+2215);
  - the apostrophe-like letters U+02B9 to U+02BF (including `ʹ` U+02B9 and `ʼ` U+02BC), U+02C8 to U+02CB (including `ˈ` U+02C8 and `ˋ` U+02CB), `Ꞌ` U+A78B and `ꞌ` U+A78C.

  Dotless `ı` (U+0131) still becomes `i`, and runs of spaces still collapse to one. The business-development phrase list `BUSINESS_DEVELOPMENT_TITLE` is unchanged.
- [ ] 8e.5 The separator-free form is used only by the business-development check (8d.2) and the inclusive-Ingénieur check (8e.1). `foldForKeywords`, `SOFTWARE_TITLE`, `SOFTWARE_TITLE_8D`, the non-software lists, the HR rule, the classifier and the stored `title_folded` are unchanged, so no backfill migration is needed (8d.19).

**8e.6. The title table**

- [ ] 8e.6 These titles give the result shown, at the pre-filter level. "eb6fe90" is today's result. The test asserts the "8e" column. Rows marked "changes" are the only ones whose result changes.

  | # | Title | eb6fe90 | 8e | Why |
  |---|---|---|---|---|
  | T01 | Ingénieur(e) logiciel | skipped | passes | changes: 8e.1 |
  | T02 | Ingénieur·e logiciel | skipped | passes | changes: 8e.1 |
  | T03 | Ingénieur-e logiciel | skipped | passes | changes: 8e.1 |
  | T04 | Ingénieur(e) développement | skipped | passes | changes: 8e.1 |
  | T05 | Ingénieur·e développement logiciel | skipped | passes | changes: 8e.1 |
  | T06 | Ingénieur-e développement | skipped | passes | changes: 8e.1 |
  | T07 | INGÉNIEUR(E) LOGICIEL SENIOR | skipped | passes | changes: 8e.1, case and accents |
  | T08 | Ingénieur.e logiciel | skipped | passes | changes: 8e.1, other separator |
  | T09 | Ingénieur/e développement | skipped | passes | changes: 8e.1, other separator |
  | T10 | Ingénieur logiciel | passes | passes | 8e.3 control |
  | T11 | Ingénieure logiciel | passes | passes | 8e.3 control |
  | T12 | Ingénieure développement logiciel | passes | passes | 8e.3 control |
  | T13 | Ingénieur(e) civil | skipped | skipped | 8e.2: no software phrase |
  | T14 | Ingénieur·e commercial | skipped | skipped | 8e.2: no software phrase |
  | T15 | Ingénieur(e) développement commercial | skipped | skipped | 8e.2: business development first |
  | T16 | Ingénieur-e développement commercial | skipped | skipped | 8e.2: business development first |
  | T17 | Ingénieur développement commercial | skipped | skipped | 8d.4 row, unchanged |
  | T18 | Développeur+commercial | passes | skipped | changes: 8e.4, symbol |
  | T19 | Développeur~commercial | passes | skipped | changes: 8e.4, symbol |
  | T20 | Développeur\|commercial | passes | skipped | changes: 8e.4, symbol |
  | T21 | Développeur=commercial | passes | skipped | changes: 8e.4, symbol |
  | T22 | Développeur∕euse d'affaires (U+2215) | passes | skipped | changes: 8e.4, symbol |
  | T23 | Desarrollador+comercial | passes | skipped | changes: 8e.4, symbol |
  | T24 | Desenvolvedor\|de vendas | passes | skipped | changes: 8e.4, symbol |
  | T25 | Développeur dʹaffaires (U+02B9) | passes | skipped | changes: 8e.4, apostrophe-like |
  | T26 | Développeur dˈaffaires (U+02C8) | passes | skipped | changes: 8e.4, apostrophe-like |
  | T27 | Développeur dꞌaffaires (U+A78C) | passes | skipped | changes: 8e.4, apostrophe-like |
  | T28 | Développeur dˋaffaires (U+02CB) | passes | skipped | changes: 8e.4, apostrophe-like |
  | T29 | Développeuse dꞋaffaires (U+A78B) | passes | skipped | changes: 8e.4, apostrophe-like |
  | T30 | Développeur d'affaires | skipped | skipped | 8d.4 row, unchanged |
  | T31 | Développeur dʼaffaires (U+02BC) | skipped | skipped | 8d.4 row, unchanged |
  | T32 | Développeur-commercial | skipped | skipped | 8d.4 row, unchanged |
  | T33 | Développeur e-commerce | passes | passes | e-commerce stays software |
  | T34 | Développeur E-Commerce | passes | passes | e-commerce stays software |
  | T35 | Développeur e commerce | passes | passes | e-commerce stays software |
  | T36 | Développeur Commercetools | passes | passes | e-commerce stays software |
  | T37 | Développeur(se) e-commerce | passes | passes | e-commerce stays software |
  | T38 | Desarrollador comercio electrónico | passes | passes | e-commerce stays software |
  | T39 | Développeur e+commerce | passes | passes | e-commerce stays software |
  | T40 | Développeur commerce | passes | passes | no word additions |
  | T41 | Développeur Business | passes | passes | no word additions |
  | T42 | Business Developer | passes | passes | no word additions |
  | T43 | Développeur Cial | passes | passes | no word additions |
  | T44 | Développeur d'affaire | passes | passes | no word additions |
  | T45 | Desarrollador, negocios | passes | passes | no word additions |
  | T46 | Desarrollador de nuevos negocios | passes | passes | no word additions |
  | T47 | Business Development Manager | skipped | skipped | no software word, as today |
  | T48 | Développeur C++ | passes | passes | symbols in a software title |
  | T49 | Développeur C# / .NET | passes | passes | symbols in a software title |
  | T50 | Développeur+React | passes | passes | symbols in a software title |

  The "(U+…)" notes are for the reader and are not part of the title. A test spells those characters with escapes. T40 to T46 pin the Candidate decision: they pass today and still pass.

  PM checked both columns against two scratch copies of `pre-filters.ts` at eb6fe90 (sha256 `772bf70f…79c6`), one unchanged and one with 8e.1 and 8e.4 applied. Files are in `.runs/slice-08e/logs/pm/`: `pre-filters.base.ts`, `pre-filters.8e.ts`, the verbatim fold copy `fold.ts`, the script `check.mts` and its output `check.out`. All 50 rows match.
  - Flip check: every title cell and quoted step string in the 22 Gherkin files gives the same result in both copies. That is 1,907 distinct strings, 0 differ, so no existing PRE, RF or other row flips.
  - The slice 8d PM corpus (`.runs/slice-08d/logs/pm/corpus.txt`, 976 cells): 0 differ (`extra.out`).
  - SEC-8D-06 probe titles (`extra.mts`, `extra.out`):
    - all 45 separator and punctuation `skip_*` titles are skipped in 8e;
    - the 6 wording-only titles keep their eb6fe90 result;
    - all 17 `pass_*` software controls still pass.
- [ ] 8e.7 The pre-filter stays linear in the title length. A 200,000-character title made of separators (for example "Développeur " followed by 200,000 "+" and "commercial") is decided in under 1 second in a unit test. The PM measured 148 ms on the scratch copy.

**8e.8 to 8e.9. Scope of effect**

- [ ] 8e.8 The change applies only to postings stored after it, from discovery and pasted links, as 8S.5 and 8d.5. A posting stored before it keeps its status and skip reason, and a later discovery run that finds it again does not re-check it.
- [ ] 8e.9 The pre-filter makes no AI call and no network request. A title that newly passes (T01 to T09) costs one evaluation, like any passing title. A title that is newly skipped (T18 to T29) costs none.

**8e.10. Lock error kept (SEC-8D-07, optional)**

- [ ] 8e.10 Optional (`scope.md` item 3). In `BrowserMutex.withLock`, when `pg_advisory_lock` fails and the RESET after it fails too, the caller receives the original lock error, not the RESET error. The cleanup still runs: the session is still ended as CR8D-06 requires, so the lock is not held and the connection does not return to the pool without its timeout. When the lock succeeds and the RESET fails, the RESET error still reaches the caller, as today. A unit test with a fake connection covers all three cases: lock fails and RESET succeeds, lock fails and RESET fails, lock succeeds and RESET fails.

**8e.11. Docs**

- [ ] 8e.11 The slice ships this addendum and the revised `pre-filter-titles.feature` (edit list below), committed with the code. `api-contract.md`, the copy deck and the design spec do not change.

### Edits to the 8d PRD (8d.1, 8d.2, 8d.4)

Apply these to `prd-slice-08d-postings-follow-ups.md` as revision r2, or record them as superseded by this addendum. Every other criterion stands.

1. 8d.1: append "Inclusive forms of the two "ingenieur" phrases ("Ingénieur(e) logiciel", "Ingénieur·e logiciel", "Ingénieur-e logiciel", "Ingénieur(e) développement") also pass, checked on the separator-free form (8e.1)."
2. 8d.2 (r1), punctuation bullet: replace "every punctuation character (Unicode `\p{P}`) becomes a space, and so do the backtick (U+0060) and the modifier apostrophe `ʼ` (U+02BC), which are not `\p{P}`" with "every character that is not a letter, digit or whitespace becomes a space, and so do the apostrophe-like letters U+02B9 to U+02BF, U+02C8 to U+02CB, U+A78B and U+A78C (8e.4)."
3. 8d.2 (r1), last bullet: replace "The normalised copy is used only for this check" with "The normalised copy is used only for this check and the inclusive-Ingénieur check (8e.1)."
4. 8d.4: add rows T01 to T09 as `passes`, and T18 to T29 as `skipped`, family column empty.
5. 8d.4: add T13 to T16, T33 to T39 and T40 to T46 with their "8e" result as unchanged controls. "Développeur e-commerce" (T33) is already there.
6. D8d-2: append "Slice 8e widens the separator rule to symbols and apostrophe-like letters and adds no word (D8e-2)."

### Edits to the PRE tables in `pre-filter-titles.feature` (owner: gherkin)

Add the rows to the existing outlines, keep every ID, and add no new scenario unless 8e.10 needs one. Every new row stays inside the `# check-prefilter:on` block.

1. PRE-12 ("Slice 8d titles give the pre-filter result shown"):
   - a new Examples block "Passes (8e: inclusive Ingénieur forms)" with T01 to T06;
   - a new Examples block "Skipped (8e: symbols and apostrophe-like letters)" with T18 to T22 and T25 to T28.
2. PRE-13 ("Every added software word or phrase lets the title through"):
   - in "French", add T07, T08 and T09;
   - in "Inclusive forms and near misses of the business-development list (r1)", add T34 to T37, T39, T41, T43, T44, T45, T46 and T50.
   - "Développeur e-commerce" (T33) is already in PRE-12 and "Développeur commerce" (T40) is already in this block; leave both where they are.
3. PRE-14 ("A business-development title with a developer word is skipped"):
   - a new Examples block "Separator variants (8e)" with T23, T24, T29, T15 and T16.
4. PRE-16 ("Existing non-software, HR and customer-facing engineer rules still skip"):
   - add "Ingénieur(e) civil" (T13) and "Ingénieur·e commercial" (T14) as skipped.
5. Header comment: add an r3 line citing this addendum's sha256, ACs 8e.1 to 8e.9, and that every value was checked against `.runs/slice-08e/logs/pm/pre-filters.8e.ts`.
6. Spell U+2215, U+02B9, U+02C8, U+02CB, U+A78B and U+A78C as the literal characters in the feature file. Name the code point in a trailing comment on the Examples block, so the PRE step parser reads the title unchanged.
7. If 8e.10 is built, add one `@technical @optional` scenario for it in the file that holds the CR8D-06 lease scenarios, or in a new technical file if none exists.

### Decisions

- D8e-1 Inclusive Ingénieur on the separator-free form. The fix reuses the business-development check's copy of the title rather than changing `SOFTWARE_TITLE_8D` or the shared fold. Changing the fold would force a `title_folded` backfill and change keyword search. Running the whole software list on the new form would change other rows (Future backlog). The new phrase is narrow: "ingenieur" plus an optional "e", then "logiciel" or "developpement". So it can only turn an Ingénieur title into a pass, and the business-development check still runs first.
- D8e-2 Separators by class, not by list. 8d.2 (r1) listed punctuation, and SEC-8D-06 then found symbols and modifier letters that slipped through. The new rule is "anything that is not a letter, digit or whitespace", plus the apostrophe-like letters, which are `\p{L}` and so need naming. That ends the hunt for one more separator. Digits stay because no phrase on the list contains one. Other letters stay because removing them could join words.
- D8e-3 No new words (Candidate, 2026-10-22). "commerce" and "business" sit next to e-commerce and business-application developer titles, and "Cial" is rare. A wrong pass costs one capped evaluation, while a wrong skip hides a job (D8-13). T40 to T46 pin today's result.
- D8e-4 SEC-8D-07 is optional and changes no behaviour except which error the caller sees. The cleanup (end the session when RESET fails) stays.

### Assumptions

- No Candidate-visible copy changes. The skip reason line stays "Skipped: not a software engineering role.".
- U+02BE and U+02BF (half rings) are in the apostrophe-like range. They are rare in job titles and only ever act as separators there.
- The live installation's stored skipped "Ingénieur(e) logiciel" postings, if any, stay skipped (8e.8).

### Open questions

None. The Candidate decided the wording question (no word additions) on 2026-10-22.

### Blockers

None.

### TL;DR for downstream agents

Slice 8e closes two pre-filter gaps from slice 8d, for new postings only, with no AI and no new words. (1) QA3-OBS-01: "Ingénieur(e) logiciel", "Ingénieur·e logiciel", "Ingénieur-e logiciel" and "Ingénieur(e) développement" now pass. A new narrow phrase `\bingenieur(?: ?e)? (?:logiciel|developpement)\b` is tested on the business-development check's separator-free copy of the title, after all skip checks (8e.1, 8e.2). (2) SEC-8D-06: that copy now turns every non-letter, non-digit, non-whitespace character into a space, plus the apostrophe-like letters U+02B9–U+02BF, U+02C8–U+02CB, U+A78B and U+A78C. So "Développeur+commercial" and "Développeur dʹaffaires" are skipped (8e.4). The shared fold, `title_folded`, the classifier and every word list stay as in eb6fe90, so no backfill. "Développeur commerce", "Développeur Business", "Cial" and the other wording gaps keep passing (Candidate decision), and e-commerce developer titles keep passing. The test table is 8e.6: 50 rows, all verified on a scratch copy, and 0 of 1,907 Gherkin strings flip. Optional 8e.10 (SEC-8D-07): a failed lock wait reports the lock error even when the RESET also fails. Gherkin adds rows to PRE-12, PRE-13, PRE-14 and PRE-16 per the edit list.
