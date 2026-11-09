# EPIC-0012 Tailoring rules: scope

Scoped by Sonnet, read-only pass over origin/main 484ad6ad. Paths are relative to
`apps/api/src/` unless they start with `apps/`. Wording follows the unslop skill.

Roles: Opus advises on truth-guard semantics, Sonnet scopes and reviews, a scoped
worker (DeepSeek) builds T1 to T7, gates stay on the default model. No opt-in role,
no SEO (no public route), no Copywriter (no new strings). Cost: Estimate unavailable.

## (a) Where generation lives

One model call writes both documents.

- `documents/documents.service.ts:255-372` `generate(id)`. Loads Application,
  approved Career Profile, posting, contact header. Drops contact facts
  (`withoutContactFacts`, `documents/document-generation.ts:76`), swaps fact ids
  for aliases `F1..Fn` (`:105`), calls the gateway (`:277-290`, purpose
  `tailored_documents`, tier `documents`, effort medium).
- Prompt: `GENERATION_SYSTEM_PROMPT`, `document-generation.ts:48-68`. User message:
  `buildGenerationPrompt`, `:137-153`, four blocks: `<career_profile>`, `<emphasis>`
  (three regex themes, `:83`), `<ats_keywords>` (posting keywords the profile states,
  built at `documents.service.ts:270-276`), `<posting>` (role, company, first 12,000
  chars).
- Schema: `generatedDocumentsSchema`, `document-generation.ts:37-45`. Each item is
  `{text 1..600, factIds <=8}`. Resume = summary (<=4), experience[<=10]
  {heading, bullets<=10}, skills (<=10), education (<=6). Letter = paragraphs 1..6.
  Stored shapes: `documents/document-model.ts:29-97`.
- Inputs: `application.role_title`, `company`, `posting_text`, `technologies`,
  `ats_skills` (`documents/documents.repository.ts:109`). The Match record is not
  passed. The ATS score is computed after all checks (`documents.service.ts:312`).
- There is no resume title field. The header is the candidate name
  (`documents/render.ts:66`, `:198`). Role headings (title, employer, dates) are
  copied from the profile by `withRoleHeadings` (`document-generation.ts:179`); model
  heading text is not printed then (`document-model.ts:125`). The letter greeting and
  opening are backend templates that name the posting's role and employer (`:228-245`).

## (b) The truth guard

Flow in `generate`: meaning check, resume fallback, letter sentence drop, then a
whole-document block.

- `documents/document-claims.ts:172-191` `checkLine`. Reasons: `contact_detail`,
  `unknown_fact`, `names_target`, `unsupported_claim`, `no_fact`. Support text for a
  line = cited facts plus their section heading (`factsOf`, `documents.service.ts:456`).
- `career-profile/claim-check.ts`: claims are numbers, dates, every capitalised word
  (except `OPENING_WORDS`, `:95`), `TITLE_WORDS` (`:176`) and a lower-case tech and
  qualification list (`DOCUMENT_CLAIM_WORDS`, `:187`). Each must appear in the cited
  facts. Numbers must come in order from one fact (`document-claims.ts:205`).
- Lower-case-only misses go to a second model call that must answer `supported: true`
  (`documents/meaning-check.ts`, called at `documents.service.ts:215`).
- Repairs: a failing resume bullet falls back to its fact's wording; failing summary or
  skills lines are dropped (`document-claims.ts:64-116`); a failing letter paragraph
  keeps its passing sentences (`:138-159`). What still fails blocks: `markBlocked` stores
  document kind and line (`documents.service.ts:319-323`). The web card is C-DOC-3,
  `apps/web/src/entities/application/model/copy.ts:20-25`.
- `names_target` (`document-claims.ts:232`): a letter body line containing the whole
  posting role title or employer is blocked, no exemption.

What it does to the new behaviour:

| New behaviour | Today |
|---|---|
| Posting title as resume title | No slot. Typed into a summary line, its capitalised words (`Sustainability`, `Consultant`) must be in the cited facts or their heading, else dropped. A changed role heading cannot print. |
| Experience reworded to adjacent roles | A new domain word, title word or proper noun not in the cited facts fails. Lower-case-only wording goes to the meaning check, which is told to refuse a changed "skill, responsibility, scope". Energy finance told as sustainability work is borderline, likely refused. |
| Role title in letter body | Blocked by `names_target`. |
| More keywords | Allowed only for keywords the profile states. No cap. Prompt says "use every one at least once" (`:65`). |
| "2030 agenda" style line | The year and programme name are claims in no fact. Fails, dropped. |

So the guard rejects rules 1, 2 and 4 as written. Rule 3 mostly works already.

## (c) Keywords and title today

- Evaluation extracts `technologies` and `keySkills` (hard skills only, 1 to 4 words,
  verbatim quote each), plus responsibilities and prerequisites
  (`discovery/posting-extraction.ts:40-72`, verified in
  `discovery/technology-extraction.ts`). Stored as `job_posting.technologies` and
  `ats_skills` (`db/migrations/0028-ats-skills.ts`).
- A per-posting keyword list already exists: `atsKeywords` (`ats/ats-score.ts:81`)
  merges both, drops the employer name, groups "X or Y" alternatives. `scoreAts` (`:109`)
  separates matched, missing (profile has it) and gaps (profile lacks it).
- Not extracted: soft skills, adjacent role names, company ambitions. Title is
  `application.role_title` (`career-profile/posting-name.ts:15`). Pasted postings have null
  keywords until evaluated (`discovery/pasted-description-store.ts:126`).

## (d) Source for talks and ambitions

Nothing exists.

- Posting text is the only company text the product holds. `employerBusiness` is a
  200-char field.
- Alert feeds and Stack posts (ADR 0012) carry job and stack posts, not executive statements.
- Model agents are tool-less (ADR 0006). The one agent with tools is the form agent
  (ADR 0008), in a browser container behind a Squid proxy that denies every host
  except the posting's application host and a reviewed list. CONTEXT.md and the
  owner's rule: the product never opens LinkedIn. No career data reaches a model until
  the owner approves a provider.
- So rule 4 as written is net new: an approved source, a fetch path through the
  proxy, storage, and proof that each quote came from it. That needs an ADR and is
  not built here.

## (e) Tests, fixtures, guards to update

No golden snapshot or eval fixture file covers documents. Coverage is unit specs and
integration specs with fake model output.

- `documents/document-generation.spec.ts`: prompt asserts at `:49-56`, `:140-146`,
  `:322`. Any prompt rewrite updates these.
- `document-claims.spec.ts` (29 cases), `realistic-lines.spec.ts` (list must stay empty),
  `render.spec.ts` (if a title line is added), all under `documents/`.
- Integration, `apps/api/test/`: `documents.int-spec.ts` (35 cases), `qa-epic-0010-documents`,
  `qa-epic-0010-safety`, `qa-migration-seed`, `multi-candidate-migration`. Check each for
  prompt or resume-shape assertions.
- Snapshot-guard (`apps/api/test/__golden__/snapshot-guard.ts:10-18`): six listed
  `.snap.json` files (rules, work questions, postings page, controls, criteria, Stack
  posts). None covers documents. Rule: a commit that modifies or deletes a snapshot
  changes nothing else and states a reason of at least 10 characters. This epic touches
  none. If a task would, stop and ask.

## Design: smallest change per rule

Principle: the profile stays the only source of claims. The posting lends wording and a
title label, never facts. Anything not a profile fact is marked so code can check it.

### Rule 1: resume title = posting title

New field, not a rewrite.

- Add `headline: string | null` to the resume. Backend sets it, not the model: the
  posting's `role_title`, only when supported; otherwise null and nothing prints.
- Supported = every meaningful word of the posting title appears in a profile role
  title or fact (use `claimWords`), or the owner has approved an alternate title (D1).
- Render one line under the name in `documents/render.ts` (PDF and DOCX) and add it to
  `plainTextOf` so the PDF text check passes.
- Role headings stay profile-copied. The owner's example works if "Sustainability
  Consultant" is the profile title.
- Letter: no change (opening names the role; `names_target` stays).

### Rule 2: reword experience to adjacent roles

- Prompt: describe a fact in the posting's domain words when the fact shows the same
  work. Add optional `bridges: [{term, factIds}]` per bullet (max 2).
- Code: each `term` must appear in the posting text (after `normaliseForAts`) and be an
  `atsKeywords` keyword or a word of the posting title; `factIds` must be known.
- Validation reuses `checkLine`. A bridge term is accepted as lower-case wording only
  after the meaning check says `supported: true`; one added sentence in the
  meaning-check prompt names the bridge and asks if it is a plain rewording of the same
  work. Numbers, employers, titles, tools and qualifications get no allowance.
  A capitalised title or employer is never lent by the posting.
- Where "same work" ends is the Opus point below.

### Rule 3: keywords sparingly

- Prompt: change "Use every one at least once" (`:65`) to once each, in a bullet or the
  skills line, at most twice, never as a bare list; letter at most 3 in total.
- Code: after generation, count `atsKeywords` occurrences in the resume
  (`containsKeyword`). More than 2 repeats of one keyword, or 4 keywords in one line,
  logs `documents.keyword_density` and falls back to fact wording for that line.
  Stuffing never blocks. ATS scoring is unchanged: the cap is on repeats, not coverage.

### Rule 4: forward-looking statements

The owner's source does not exist. Smallest options:

- A (default, in scope): use only the posting. Extract up to 3 verbatim
  `forwardStatements` quotes (time-bound or directional, "by 2030", "net zero"),
  verified like other quotes, stored in one new nullable jsonb column on `job_posting`,
  passed to generation as `<company_direction>`.
- B (owner-typed note per Application; needs API field and UI) or C (fetch talks; separate
  epic and ADR). Out unless chosen (D2).
- Model rule: may mirror `<company_direction>` language in the summary and one letter
  sentence, framed as the Candidate's fit; every statement about the Candidate still
  cites facts.
- Code: numbers and capitalised words that appear verbatim in a direction quote are
  accepted in a line only if the line also cites a profile fact. A year or programme
  not in any quote or fact still fails, so "35 by 35" cannot be invented.
- If the quote names the employer, the letter paraphrases (`names_target` stays).

### Out of scope

Fetching talks, press or LinkedIn. Changing role headings, employers, dates, numbers
or profile facts; inventing a role. Soft-skill extraction, Match rules, pay, hours,
activation gate, any golden snapshot.

## Owner decisions needed

- D1. "Title may be adjusted" when the profile has no such role. Proposed: the headline
  shows the posting title only when the profile supports it (title words found in the
  profile, or an owner-approved alternate-title list on the Career Profile). Else no
  headline prints and the letter opening still names the posting role. Showing an
  unsupported title weakens the truth guard and needs an explicit written decision.
- D2. Rule 4 source: A posting text only (default), B owner-typed note, or C fetch epic.
- D3. Headline on the letter too? Default no. D4. Caps: 2 uses per keyword in the resume,
  3 in the letter. D5. Soft skills: leave out (default) or follow-up.

## Opus consult (reason: truth-guard semantics)

1. Where the bridge allowance ends: lower-case domain terms from the posting, accepted
   only after the meaning check, never numbers, titles, employers, tools. Confirm this
   opens no path to invented scope, and approve the new meaning-check sentence.
2. The company-direction allowance and its verbatim-quote rule: an ambition is never a
   claim about the Candidate.
3. The headline support test (D1): word overlap versus an owner list.

Everything else goes to the worker.
## Tasks for the scoped worker

Each task: goal, files, acceptance. Do not touch `ats/`, `discovery/rules/`, any
`*.snap.json`, `snapshot-guard.ts`, the contracts package, or the web app unless stated.
Run format, lint, typecheck and affected unit tests before handoff. Design questions go
back to the orchestrator.

- T1 Keyword caps in prompt (rule 3). `documents/document-generation.ts` (`:65`),
  `document-generation.spec.ts`. Accept: spec asserts the new cap text; other prompt
  specs updated and green.
- T2 Keyword density (rule 3). New `documents/keyword-density.ts` + spec; wire into
  `generate` before scoring. Accept: unit cases for 0, 1, 3, 4 repeats and a 4-keyword
  line; a stuffed fake response is repaired, not blocked, in `documents.int-spec.ts`.
- T3 Headline (rule 1, after D1). `document-model.ts` (`headline?`, `plainTextOf`),
  `document-generation.ts` (`headlineFor`), `render.ts`, specs. Accept: supported title
  prints; unsupported prints nothing; PDF text and word-integrity checks pass; stored
  documents without `headline` render as before.
- T4 Posting forward statements (rule 4 A, after D2). `discovery/posting-extraction.ts`,
  quote verification, one migration in `db/migrations/`, `db/schema.ts`,
  `documents/documents.repository.ts`, `documents.service.ts`, `buildGenerationPrompt`
  (`<company_direction>`). Accept: unverifiable quote dropped; paste path stays null;
  block empty when none; discovery golden files byte-identical.
- T5 Bridge schema and checks (rule 2, after Opus sign-off). `document-generation.ts`,
  `document-claims.ts`, `meaning-check.ts` + specs. Accept: posting term with
  `supported: true` passes; with false falls back; a number, title, employer or tool
  borrowed from the posting always fails; `realistic-lines.spec.ts` list stays empty;
  the 29 claim cases pass.
- T6 Prompt text for rules 1, 2, 4 and unslop check. `document-generation.ts`. Accept:
  spec asserts the lines; no em dash or banned word; "Truth comes first" unchanged in
  meaning.
- T7 Integration. Tests only. Accept: `documents.int-spec.ts` and `qa-epic-0010-*`
  green; the blocked path still blocks an invented employer, number and title.

Order: T1, T2, T6 (rule 3) now; T3 after D1; T4 after D2; T5 after Opus; T7 last. Then QA, then Security and fresh review in parallel.

## TL;DR

- Generation is one call: `documents/documents.service.ts:255-372`, prompt and schema in
  `document-generation.ts`, guard in `document-claims.ts` and `claim-check.ts` plus a
  model meaning check.
- No resume title field exists; role headings come from the profile. The letter opening
  already names the posting's role.
- Today's guard blocks a new title in a line, new domain or title words, any programme
  name or year, and the posting title in a letter body. Rule 3 needs only a repeat cap.
- A keyword list per posting exists. Soft skills, adjacent roles, company ambitions do not.
- No source for executive talks exists; web access is fenced. Rule 4 ships from posting
  text unless the owner picks D2 B or C.
- Owner decisions D1 to D5. Opus consult: bridge allowance, direction allowance, headline test.
- No golden snapshot covers documents; none should change. T1, T2 and the rule 3 prompt
  part can start now.
