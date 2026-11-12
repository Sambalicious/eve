# EPIC-0001 slice 8d PRD addendum: Job Postings follow-ups

Addendum to `prd-slice-08-postings-paging-filter.md` (sha256 `b0b6918da857fc7c8b8e25ab268a136eebe4f4cfe77769fad59694f919da85df`, "the slice 8 PRD"). It adds criteria for slice 8d and changes the slice 8 PRD only through the revision list below. Terms follow `CONTEXT.md`. Binding scope: `.runs/slice-08d/scope.md` (Candidate, 2026-10-21 19:03Z). Base: `origin/main` 121802c. AC IDs use the form `8d.<n>`.

Sources: QA F-QA8-03 (`slice-08b/reports/qa-report.md`, `qa-report.r1.md`), Security SEC-801 and SEC-803 (`security-review.md`), code review CR8-01 to CR8-07 (`code-review.md`), design review r1 notes (`design-review.r1.md`) and the DR8-01 recheck (`recheck-DR8-01.md`).

(r1) Revision r1, repair wave 1 of run epic-0001-slice-08d-b. It applies the Candidate's overnight decisions N1, N2, N4 and N5 (`.runs/slice-08d-b/decisions-overnight-2026-10-21.md`) and the findings CR8D-02, CR8D-03, CR8D-04 (`.runs/slice-08d-b/reports/code-review.md`) and SEC-8D-02 (`.runs/slice-08d-b/reports/security-review.md`). Every changed paragraph, row or item is marked "(r1)". Nothing else changed.

### Problem statement

Slice 8 shipped and is live. Its reviews left nine small items. One changes what the Candidate sees: five titles in the role family tables never reach the classifier through discovery, because the older software-word check in the pre-filter skips them first ("Head of Infrastructure", "Site Reliability Specialist", "Infrastructure Specialist", "Cloud Infrastructure Specialist", "DÉVELOPPEUR MOBILE"). Non-English developer titles in general are skipped the same way, although the keyword search already folds accents so that "developpeur" finds them. The rest are hardening and housekeeping. A cursor signed with the server's key but holding an impossible timestamp returns 500 instead of 400. The api's database pool has no statement timeout. A keyword made only of invisible characters acts as a "has a title" filter. Three reader-order scenarios are proved only by QA's scripts, not by repo tests. Migration 0011 imports live code. There is a dead export, and the family panel's Close button needs one extra Shift+Tab to close. None is urgent; together they close slice 8's review trail before EPIC-0002 builds on this page.

### Goals

- The five F-QA8-03 titles, and developer titles in French, Spanish, Portuguese and German, reach evaluation for new postings, with no AI call in the pre-filter.
- No input to `GET /v1/job-postings` produces a 500, including a validly signed cursor.
- One runaway query cannot hold an api database connection for more than 5 seconds.
- An invisible-character keyword behaves exactly like no keyword, on the server and in the page URL.
- CI fails if the submission or sample queue order stops matching the Ranked tab.

### Non-goals

- New role families, classifier changes, ranking tier changes, or Role Preference changes. The classifier and `TIER` stay byte-for-byte as in 121802c.
- Re-running the pre-filter on stored postings. A stored posting skipped as `not_software_role` stays skipped (8S.5 still holds).
- Languages beyond French, Spanish, Portuguese and German, non-Latin scripts, and any AI or translation step in the pre-filter.
- A stored or cached rank (SEC-803's optional part). Statement timeouts for the migration owner role, the provisioning admin, or pg-boss's own pools.
- Saved preferences, and every EPIC-0002 file.
- The first-run view's two filled buttons and the "link(s)" pseudo-plural (design notes outside this page's scope).

### Future backlog

**More languages in the pre-filter**
- What it is: Italian ("sviluppatore"), Dutch ("ontwikkelaar"), Polish ("programista") and other developer words.
- Why it was deferred: no evidence yet that the starter boards post in these languages; each word list needs its own business-role exclusions.
- Why it's worth picking up: a wrong skip hides a real job on the Skipped tab.
- Rough prerequisite: Skipped-tab counts of `not_software_role` titles by language.

**Stored global rank**
- What it is: store or materialise each ranked posting's position instead of computing `row_number()` per request.
- Why it was deferred: about 30 ms at 24,000 ranked rows (SEC-803); one Candidate is nowhere near that.
- Why it's worth picking up: EPIC-0002 tenancy multiplies rows and requests.
- Rough prerequisite: EPIC-0002 tenant-scoped ranks (SEC-805).

**Non-English titles in the classifier**
- What it is: let "Développeur Backend" style words decide `backend`, and "Softwareentwickler" land somewhere other than `other`.
- Why it was deferred: scope rules out classifier changes; today these titles get a family only when they contain an English family word ("mobile", "backend", "frontend").
- Why it's worth picking up: the family filter would cover them.
- Rough prerequisite: this slice's pre-filter pass-through, and sample titles.

### Target users

The Candidate from `prd.r4.md`: a senior frontend engineer and hands-on technical lead in Nigeria, reviewing Job Postings on a laptop or phone, applying to remote roles that are sometimes posted in French, Spanish, Portuguese or German.

### User stories

1. As the Candidate, I want infrastructure, reliability and non-English developer titles evaluated, so that a real engineering job is not skipped for its wording.
2. As the Candidate, I want the postings page never to fail with a server error, whatever is in the link.
3. As the Candidate, I want one slow database query not to stall the dashboard for everyone else.
4. As the Candidate, I want a pasted invisible character in the search to change nothing.
5. As the Candidate, I want the family panel to close the moment I Shift+Tab out of it.
6. As a maintainer, I want the queue-order guarantees and migration 0011's effect pinned by repo tests and code, so that a later change cannot break them silently.

### Acceptance criteria

**8d.1 to 8d.6. Pre-filter pass-through (F-QA8-03)**

- [ ] 8d.1 The pre-filter's software-word list gains these whole words or phrases, matched after `foldForKeywords` (so case and accents do not matter):
  - English phrases: "site reliability", "head of infrastructure", "infrastructure specialist";
  - French: "developpeur", "developpeuse", "programmeur", "programmeuse", "ingenieur logiciel", "ingenieure logiciel", "ingenieur developpement", "ingenieure developpement";
  - Spanish: "desarrollador", "desarrolladora", "programador", "programadora", "ingeniero de software", "ingeniera de software";
  - Portuguese: "desenvolvedor", "desenvolvedora", "programador", "programadora", "engenheiro de software", "engenheira de software";
  - German: "entwickler", "entwicklerin", "softwareentwickler", "softwareentwicklerin", "webentwickler", "webentwicklerin", "anwendungsentwickler", "anwendungsentwicklerin", "programmierer", "programmiererin", "softwareingenieur", "softwareingenieurin".
  Whole word means a `\b` boundary on both sides after folding, as for the existing words. "Frontend-Entwickler" passes because the hyphen is a boundary.
- [ ] 8d.2 A new non-software list skips business-development titles that use a developer word, checked before the software-word list, with `not_software_role`: "developpeur commercial", "developpeuse commerciale", "developpeur d'affaires", "developpeuse d'affaires" (apostrophe `'` or `’`, with or without it), "developpement commercial", "desarrollador de negocios", "desarrolladora de negocios", "desarrollador comercial", "desarrolladora comercial", "desarrollador de ventas", "desarrolladora de ventas", "desenvolvedor de negocios", "desenvolvedora de negocios", "desenvolvedor comercial", "desenvolvedora comercial", "desenvolvedor de vendas", "desenvolvedora de vendas".
  - (r1) The list also covers "d affaires" with a space (N5, CR8D-03): "Développeur d affaires" and "Développeuse d affaires" are skipped.
  - (r1) The singular "de negocio" is covered as well as "de negocios", for both Spanish and Portuguese ("Desarrollador de negocio", "Desenvolvedor de negócio").
  - (r1) Punctuation (CR8D-02, SEC-8D-02). The business-development check runs on its own normalised copy of the folded title. In that copy every punctuation character (Unicode `\p{P}`) becomes a space, and so do the backtick (U+0060) and the modifier apostrophe `ʼ` (U+02BC), which are not `\p{P}`. Dotless `ı` (U+0131) becomes `i`. Runs of spaces collapse to one. This covers hyphens and dashes, every apostrophe variant (`'` `’` `ʼ` `‘` `′` `` ` ``) and the brackets and middle dot of inclusive forms.
  - (r1) An optional inclusive suffix may follow the developer word: "euse", "se" or "e" in French, "a" in Spanish and Portuguese. So "Développeur·euse d'affaires", "Développeur(se) commercial(e)", "Développeur(e) d'affaires" and "Desarrollador(a) de negocios" are skipped.
  - (r1) The normalised copy is used only for this check. The shared `foldForKeywords`, the software-word check, the other skip lists, the classifier and the stored `title_folded` are unchanged, so no backfill is needed (8d.19).
- [ ] 8d.3 Every other pre-filter rule is unchanged: the slice 8 engineer-title list (8S.1), the HR rule (8S.2), the existing non-software words, and "unknown titles pass". In particular a non-English title that also contains an existing non-software word without "engineer" ("Développeur marketing") is still skipped.
- [ ] 8d.4 These titles give the result shown. It is a test table at the pre-filter level, and the five F-QA8-03 rows also run through discovery on a fake board, ending with the family shown:

  | Title | Pre-filter | Family after evaluation |
  |---|---|---|
  | Head of Infrastructure | passes | `devops_platform` |
  | Site Reliability Specialist | passes | `devops_platform` |
  | Infrastructure Specialist | passes | `devops_platform` |
  | Cloud Infrastructure Specialist | passes | `devops_platform` |
  | DÉVELOPPEUR MOBILE | passes | `mobile` |
  | Développeuse React | passes | |
  | Développeur·euse Full Stack | passes | |
  | Ingénieure développement logiciel | passes | |
  | Desarrollador Frontend Senior | passes | |
  | Desarrolladora Backend | passes | |
  | Ingeniero de Software Senior | passes | |
  | Desenvolvedora Mobile | passes | |
  | Engenheira de Software | passes | |
  | Softwareentwickler (m/w/d) | passes | |
  | Frontend-Entwickler | passes | |
  | Anwendungsentwickler (m/w/d) | passes | |
  | Programmierer | passes | |
  | (r1) Développeur(se) Frontend | passes | |
  | (r1) Développeur-euse Backend | passes | |
  | (r1) Desarrollador/a Full Stack | passes | |
  | (r1) Développeur e-commerce | passes | |
  | Développeur commercial | skipped | |
  | Développeuse commerciale | skipped | |
  | Développeur d'affaires | skipped | |
  | Ingénieur développement commercial | skipped | |
  | Desarrollador de Negocios | skipped | |
  | Desarrolladora de ventas | skipped | |
  | Desenvolvedor de Negócios | skipped | |
  | Développeur marketing | skipped | |
  | Head of Infrastructure Sales | skipped | |
  | Infrastructure Project Manager | skipped | |
  | IT Infrastructure Manager | skipped | |
  | Data Center Technician | skipped | |
  | Ingénieur civil | skipped | |
  | Produktentwickler | skipped | |
  | Sales Engineer | skipped | |
  | (r1) Développeur d affaires | skipped | |
  | (r1) Développeuse d affaires | skipped | |
  | (r1) Développeur daffaires | skipped | |
  | (r1) Développeur d’affaires | skipped | |
  | (r1) Développeur dʼaffaires | skipped | |
  | (r1) Développeur d‘affaires | skipped | |
  | (r1) Développeur d′affaires | skipped | |
  | (r1) Développeur d`affaires | skipped | |
  | (r1) Développeur-commercial | skipped | |
  | (r1) Développeur·euse d'affaires | skipped | |
  | (r1) Développeur(se) commercial(e) | skipped | |
  | (r1) Développeur(e) d'affaires | skipped | |
  | (r1) Desarrollador de negocio | skipped | |
  | (r1) Desenvolvedor de negócio | skipped | |
  | (r1) Desarrollador comercıal | skipped | |
  | (r1) Desarrollador(a) de negocios | skipped | |

  The family column is filled only for the five F-QA8-03 rows; the classifier is unchanged, so the others get whatever 121802c gives them (for example "Softwareentwickler" is `other`). PM checked the pre-filter column against a copy of `pre-filters.ts` with 8d.1 and 8d.2 applied (`.runs/slice-08d/logs/pm/pf.mjs`, output `pf.out`; the slice 8 8S.3 and 8S.4 rows still give their slice 8 result, `pf-slice8.out`).

  (r1) The r1 rows cover N5 and every slipping title in SEC-8D-02 and CR8D-02. "Desarrollador comercıal" uses the dotless `ı`. The four new pass rows show that inclusive forms and "e-commerce" do not turn a software title into a skip. PM re-checked the whole table against the r1 rule (`.runs/slice-08d/logs/pm/pf.r1.mjs`, output `pf.r1.out`: all 52 rows match). The slice 8 8S.3 and 8S.4 rows still give their slice 8 result. The r1 rule also gives the same result as the r0 rule on all 976 title cells in the slice's Gherkin files, so no row passes in r0 and skips in r1 (`flipcheck.mjs`, `flipcheck.out`). The r0 script and outputs are kept as `pf.r0.mjs`, `pf.r0.out` and `pf-slice8.r0.out`.
- [ ] 8d.5 The change applies only to postings stored after it, from discovery and pasted links, as 8S.5. A posting stored before it as `skipped / not_software_role` keeps that status and reason, and a later discovery run that finds it again does not re-check it.
- [ ] 8d.6 A title that newly passes costs exactly one evaluation, as any passing title. The pre-filter itself makes no AI call and no network request.

**8d.7 to 8d.8. Out-of-range cursor (SEC-801, CR8-04)**

- [ ] 8d.7 A cursor whose MAC is valid but whose timestamp field (`micros`, both the newest and ranked key forms) lies outside 0001-01-01T00:00:00Z to 9999-12-31T23:59:59.999999Z (-62135596800000000 to 253402300799999999 microseconds) is `400 bad_request` with the existing generic bad-cursor message. The codec rejects it before any SQL runs.
- [ ] 8d.8 A unit test builds MAC-valid cursors with the test key for `9223372036854775807`, `9999999999999999999`, `-9223372036854775808`, each bound plus and minus one, and checks 400 outside, success inside. An integration test sends one out-of-range cursor over HTTP and gets 400, never 500.

**8d.9 to 8d.12. Statement timeout (SEC-803)**

- [ ] 8d.9 The timeout is a per-process connection setting on the Kysely pool (`createDatabase`), not an `ALTER ROLE` and not a migration. The api process sets `statement_timeout` to 5,000 ms. The worker process sets it to 60,000 ms.
- [ ] 8d.10 The migrate step (`migrate-and-grant`, owner role) and role provisioning (admin) set no statement timeout, so a long migration or backfill is never cut off.
- [ ] 8d.11 A test shows that on the api's pool `show statement_timeout` returns `5s`, and `select pg_sleep(6)` fails with SQLSTATE `57014` while the next query on the same pool succeeds. A test shows the worker pool returns `1min` and the migrate pool returns `0`.
- [ ] 8d.12 A query cancelled by the timeout in a request returns the existing generic error envelope and is logged by code (`57014`), never with the SQL text or parameters. The api keeps serving later requests.

**8d.13 to 8d.15. Invisible-character keyword (CR8-01)**

- [ ] 8d.13 A keyword that is empty after `foldForKeywords` is no keyword (8F.4). This covers every character the fold removes: `\p{Default_Ignorable_Code_Point}` (U+00AD, U+034F, U+180E, U+200B to U+200F, U+202A to U+202E, U+2060 to U+2064, U+FEFF, variation selectors and the rest of that property) and combining marks (`\p{M}`, for example U+0301 alone). Control characters stay a 400, as v1.12.1.
- [ ] 8d.14 Server: `keyword=%E2%80%8B`, `keyword=%C2%AD`, `keyword=%E2%81%A0%E2%80%8B` and `keyword=%CC%81` each return status 200 with the same rows, `totalCount` and order as the same request without `keyword`, untitled postings included. A cursor issued without a keyword is accepted with one of these keywords, and the reverse. The rule lives in one shared function in `packages/contracts` used by both the API schema and the web, so the two cannot disagree.
- [ ] 8d.15 Web: `/postings?tab=ranked&keyword=%E2%80%8B` shows the unfiltered Ranked view. The filter is not active: no "matching postings" count wording, no rank hint, no Clear filters, and the request carries no `keyword`. Typing only invisible characters into the search field changes nothing in the URL.

**8d.16 to 8d.17. Reader-order repo tests (CR8-02)**

- [ ] 8d.16 An in-repo integration test (testcontainers Postgres) seeds at least 12 eligible strong-Match postings across at least four role families, both origins and tied coverage, and asserts that `SubmissionService.runDaily` (with submission recorded, not executed) attempts postings in exactly the Ranked tab order from `GET /v1/job-postings?tab=ranked` (paged with `limit` 5), and that `SampleService.prepare` picks the Ranked top 5 under its one-per-company rule.
- [ ] 8d.17 The same test runs two more variants: list requests with assorted tabs, families, keywords and cursors between submissions (PF-57), and the order after `reclassifyOtherPostings` relabels `other` rows (RF-22). It also covers RF-11: a `backend`, `mobile` and `devops_platform` posting each sit in the same place in all three readers. Breaking `TIER` for one reader makes the test fail.

**8d.18. Migration 0011 (CR8-03)**

- [ ] 8d.18 Migration 0011 is frozen. It carries its own copies of the slice 8 fold and of the slice 8 classifier steps it needs, and imports neither `foldForKeywords` nor `classifyRoleFamily`. A unit test asserts the frozen copies agree with the live functions in 121802c over the RF and PRE title corpora plus 500 generated titles, so the freeze changes no result today. The existing 0011 integration tests pass unchanged. Applied installations are not affected: Kysely records 0011 by name and does not re-run it.
- [ ] 8d.19 A comment at `foldForKeywords` states the backfill rule: any change to the fold ships a migration that recomputes `job_posting.title_folded` for every titled row, because the list query compares the stored fold with a keyword folded at request time. The same rule is one line in `api-contract.md` next to the keyword parameter.

**8d.20 to 8d.21. Housekeeping (CR8-05, CR8-07)**

- [ ] 8d.20 `tierOf` is removed from `rules/ranking.ts`. `rg tierOf` over the repo returns nothing. `TIER` and its SQL generator are unchanged.
- [ ] 8d.21 The stale sentence ("Today `postings-url.ts` checks only the length") is only in the slice 8b handoff under `.runs/`, which is not part of the repo; `api-contract.md` is already correct. Slice 8d's own API contract handoff describes current behaviour, and neither it nor `api-contract.md` says that `postings-url.ts` checks only the keyword length.

**8d.22 to 8d.24. Family panel and page notices (design notes)**

- [ ] 8d.22 With the family panel open, Shift+Tab from Close closes the panel on that press and puts focus on the "Role family" button (design spec r2 behaviour table). Tested at 375 and 1280 px with keyboard only, and in a unit test.
- [ ] 8d.23 The desktop (fine pointer) Close size of 28 × 28 px is confirmed as the intended size, not a defect: it is the design spec r2 target ("Close 28px"), above WCAG 2.5.8's 24 px. On coarse pointers it stays 40 × 40. No change.
- [ ] 8d.24 The waiting-to-be-checked notice on the Ranked tab uses `role="status"`, not `role="alert"`. Its copy, link and behaviour are unchanged (8W.13). Other `Alert` uses keep `role="alert"`.
- [ ] 8d.25 (r1) Required (Candidate decision N4, CR8D-04). The `LoadErrorAlert` action no longer extends past the alert's bottom border on coarse pointers at 375 px. Because `shared/ui/alert.tsx` is shared, every page that uses `LoadErrorAlert` is rechecked at 375 px coarse and 1280 px.

**8d.26. Docs**

- [ ] 8d.26 The slice ships this addendum, revised Gherkin for PRE and RF (below), and an updated `api-contract.md` (cursor bound, invisible-character keyword, statement timeout, fold backfill rule), committed with the code in the slice worktree.

### Revision list for the slice 8 PRD

Apply these to `prd-slice-08-postings-paging-filter.md` as a new revision, or record them as superseded by this addendum. Every other criterion in it stands.

1. 8S.3: replace with "Every other pre-filter behaviour is unchanged (the software-word check, the existing non-software words, and "unknown titles pass"), except the software-word additions and the business-development skip list in slice 8d (8d.1, 8d.2)."
2. 8S.4: add the 8d.4 rows, pre-filter column only, to the table.
3. 8S.6: add "The same holds for the slice 8d business-development list (8d.2)."
4. 8F.4: append "A keyword that is empty after `foldForKeywords` (only zero-width, format or combining characters) is no keyword (8d.13)."
5. 8P.10: append "This includes a cursor with a valid MAC whose timestamp lies outside year 0001 to 9999 (8d.7)."
6. 8R.6: no row changes. Add under the table: "The table describes the classifier. Since slice 8d, the 'Head of Infrastructure' row and every RF title also reach the classifier through discovery (8d.4)."
7. Assumptions: replace "Backend states the cost in the contract and may cache or store rank if a test shows otherwise" with "Backend states the cost in the contract. Since slice 8d the api's statement timeout is 5 s (8d.9); a stored rank is backlog."
8. D8-13: append "Slice 8d lets infrastructure and reliability specialist titles and French, Spanish, Portuguese and German developer titles through, and skips business-development titles in those languages (D8d-1, D8d-2)."

### Gherkin revisions (owner: gherkin)

- `pre-filter-titles.feature`: add the 8d.4 table as a Scenario Outline at pre-filter level, a scenario that a stored skipped "DÉVELOPPEUR MOBILE" stays skipped when found again (8d.5), and a scenario that a business-development title makes no AI call. Change the 8S.3 outline header comment to cite 8d.3.
- `role-family-classification.feature`: in the 8S.3 outline, add "Head of Infrastructure", "Site Reliability Specialist", "Infrastructure Specialist", "Cloud Infrastructure Specialist" and "DÉVELOPPEUR MOBILE" as `passes`. Add one scenario: these five titles found on a fake employer board end ranked with the family in 8d.4. Leave the RF-01 to RF-03 outlines as they are.
- `postings-paging-and-filter.feature`: add the invisible-keyword cases (8d.14) and the out-of-range cursor case (8d.7).
- `postings-page-filter.feature`: add 8d.15, 8d.22 and 8d.24.
- (r1) `pre-filter-titles.feature`: add the r1 rows of the 8d.4 table to the 8d.4 outline (PRE-12 and PRE-14), both the 16 new skip rows and the 4 new pass rows.
- (r1) `postings-page-filter.feature`: drop `@optional` from WEB-51 (8d.25 is required).
- New or extended scenarios for 8d.9 to 8d.12 and 8d.16 to 8d.20 may be technical (`@technical`) since they have no Candidate-visible behaviour beyond "no 500".

### Decisions

- D8d-1 Languages: French, Spanish, Portuguese, German. They are the Latin-script languages remote and European boards most often use for engineering posts, and the keyword search already folds their accents. Words are fixed lists matched after the existing fold, so the pre-filter stays deterministic and makes no AI call. A wrong pass costs one evaluation; a wrong skip hides a job on the Skipped tab. That asymmetry (D8-13) favours a generous developer list with a narrow business exclusion.
- D8d-2 French "développeur commercial / d'affaires" and its Spanish and Portuguese equivalents mean business development, not software. They are the one common false pass the developer words would create, so they get their own skip list. German "Produktentwickler" (physical product development) is not matched because only the listed whole words count. (r1) Employers write these titles with hyphens, varied apostrophes, inclusive forms and the singular "negocio". So the skip list matches on a punctuation-free copy of the title rather than on exact spellings. That copy is local to this check: changing the shared fold would force a `title_folded` backfill (8d.19) and change keyword matching for no gain. A false skip here would hide a software job. The check stays narrow and does not add a new skip word; the only additions are punctuation handling, the space form, inclusive suffixes and "negocio". The four r1 pass rows in 8d.4 pin that.
- D8d-3 English additions are phrases, not single words. "Infrastructure" alone would let "IT Infrastructure Manager" and "Infrastructure Project Manager" through; "specialist" alone would let anything through. "Site reliability" is specific enough to stand alone. "Head of Infrastructure" passes as the F-QA8-03 row requires, and "Head of Infrastructure Sales" is still caught by the existing "sales" word.
- D8d-4 Statement timeout as a connection setting in `createDatabase`, per process, not on the runtime role. The api and the worker share one runtime role, and the worker legitimately runs longer statements (discovery batches, retention purges), so a role-level value would force one number on both. A migration cannot set it either: the owner role has no `CREATEROLE`. Values: api 5 s (the slowest measured list query is about 50 ms at 60,000 postings, so 5 s is two orders of magnitude of headroom and still bounds a stuck request); worker 60 s; migrate and provisioning none. pg-boss's own pools keep their defaults: its queries are short and pg-boss manages them.
- D8d-5 Invisible keyword: the test is "folds to empty", not a hand-picked character set. The stored `title_folded` and the request keyword use the same fold, so whatever the fold drops cannot match anything, and the spec should not list characters the code already defines. The rule sits in `packages/contracts` so the API and the page URL agree.
- D8d-6 Cursor timestamp bound: year 0001 to 9999. Wide enough for any real `discovered_at`, inside both Postgres `timestamptz` and JavaScript `Date`, and simple to state.
- D8d-7 Migration 0011 is frozen, and the fold backfill rule is documented. They solve two different problems. Freezing makes 0011 give the same result on any installation that applies it later (for example a restored pre-slice-8 backup), whatever later slices do to the classifier or fold; that is what 8M.1 promises. The backfill rule covers runtime drift between stored `title_folded` and request-time keyword folding, which freezing 0011 cannot fix. Migration 0008's live import (`normaliseApplicationUrl`) is left alone: it is outside this slice.
- D8d-8 Close stays 28 px on fine pointers. It meets the design spec and WCAG 2.5.8; the recheck measured exactly that. Shift+Tab is fixed in code rather than by relaxing the spec, because the spec's behaviour is what keyboard users expect from a non-modal panel.
- D8d-9 The waiting notice gets `role="status"` in this slice: it is one prop on a component inside the postings page. (r1) The 1 px alert overflow fix (8d.25) is required: the Candidate included it (N4). Because the fix is in a shared component, every page that uses it is rechecked.
- D8d-10 (r1) No Italian or Dutch developer words in this slice. French, Spanish, Portuguese and German only (Candidate decision N1). This was open question 1.
- D8d-11 (r1) A query the 5 s statement timeout cancels on the api returns the existing generic 500 `internal_error` envelope, not `503 service_unavailable` (Candidate decision N2, 8d.12). This was open question 2.

### Assumptions

- No Candidate-visible copy changes. Designer and Copywriter only confirm that; SEO has nothing to change.
- The live installation already applied 0011, so freezing it changes nothing there.
- The worker's longest single statement today is well under 60 s on the Candidate's data (about 900 postings). Backend confirms by reading the worker's queries and states it in the contract.

### Open questions

(r1) None. The Candidate decided both earlier questions on 2026-10-21. Italian and Dutch are not added (N1, D8d-10); they stay in the Future backlog. A statement-timeout cancellation keeps the generic 500 (N2, D8d-11).

### Blockers

None.

### TL;DR for downstream agents

Slice 8d closes slice 8's review items without touching the classifier, tiers or copy. The pre-filter's software-word list gains three English phrases ("site reliability", "head of infrastructure", "infrastructure specialist") and fixed French, Spanish, Portuguese and German developer words, and a new list skips business-development titles in those languages; new postings only, still deterministic with no AI call, test table in 8d.4. (r1) That skip list matches on a copy of the folded title with punctuation turned into spaces. It covers hyphens, every apostrophe variant, the "d affaires" space form, inclusive suffixes and singular "negocio". The shared fold is unchanged. A validly signed cursor with a timestamp outside year 0001 to 9999 is a 400. The api's Kysely pool gets `statement_timeout` 5 s and the worker's 60 s, set per process in `createDatabase`; migrate and provisioning get none. A keyword that folds to empty (zero-width, format or combining characters only) is no keyword on the server and in the page URL, through one shared contracts function. Repo tests pin submission and sample queue order to the Ranked order (PF-57, RF-11, RF-22). Migration 0011 gets frozen copies of its fold and classifier, and `foldForKeywords` documents the `title_folded` backfill rule. `tierOf` goes. On the page, Shift+Tab from Close closes the family panel at once, Close stays 28 px on desktop, and the waiting notice becomes `role="status"`. (r1) The 1 px alert overflow fix is required (N4). No Italian or Dutch words (N1). A timeout cancellation keeps the generic 500 (N2).
