# Security review r1: EPIC-0004 Settings, Job criteria

**Candidate:** branch `epic-0004/job-criteria`, commit `8566b9d773e3907987c5e238e1987b742b988383` (candidate 8). Reviewed diff: `git diff $(git merge-base HEAD origin/main) HEAD`, merge base `ec13181`. The diff's sha256 is `06ab13682cc99ec0f09fe69694ea5dd394072366063a5e7dbba205ef5d5ff5d5`, the same as `.runs/epic-0004/candidate-8.patch`. Every finding below refers to this commit.
**Reviewer:** security-1, independent and read-only. I am not an author of this candidate. I changed no product code. Probes live only under `.runs/epic-0004/sec-probes/` (git-ignored). They import the candidate's source by relative path and add nothing to the repo.
**Supersedes:** `security-review.md` (candidate 4). Where they conflict, this file wins.
**Inputs:** the code at `8566b9d`; backend-spec.r4.md; devops-config.r3.md; prd.r3.md (AC 4.9, 4.10, 5.11); `origin/main` (`ec13181`) for the previous image.

**Checks run on this candidate:**
- Unit tests (`apps/api`, vitest `--project unit`): `technology-extraction.spec.ts`, `src/job-criteria/*`, `rules/job-criteria.spec.ts`, `posting-cursor.spec.ts`, `posting-verdict.spec.ts`. 4 files, **234 passed**.
- Probes (vitest, `.runs/epic-0004/sec-probes/*.probe.ts`):
  - `sec001`, `edge`, `split`: 64 partial-word, Unicode and separator cases against `verifyTechnologies`.
  - `perf`, `budget`, `scale`, `big`, `ten`, `quad`, `redos`: CPU cost. Posting lengths 30k to 4M characters, 1 to 40 items, quotes of 1 to 600 characters.
  - `names`: SEC-004, SEC-005 and malformed items.
  - `preexist`: baseline cost of `String.includes`.
- Read, not executed: integration tests (Testcontainers), `job-criteria.int-spec.ts:549-600` (SEC-008), and DevOps's scratch-Postgres rollback run. No live HTTP and no pentest. The integration and migration evidence must come from QA on this candidate.

### Threat model

| Actor | Attack vector | Potential impact | Likelihood |
|---|---|---|---|
| Hostile job-board employer (posting author) | Prompt injection or crafted wording, so the model returns a technology with a short or partial quote that passes verification | False ranking against the Candidate's stack. The posting reaches Ranked, then samples, Applications and automatic submissions. | Low (SEC-001 fixed, see below) |
| Hostile posting author | A very long, repetitive posting (board reads allow up to 10 MB, `board-http.ts:18`), plus model output of 40 long repetitive quotes | Worker event loop blocked for seconds to tens of seconds per evaluation (SEC-009) | Low |
| Authenticated Candidate session misuse or cross-site attacker | Tampered `cursor`, `families` or `keyword` on `GET /v1/job-postings`; forged PUT job-criteria | SQL injection, another tab's order, criteria tampering | Low (HMAC cursor, bound parameters, CSRF guard) |
| Posting author (UI spoofing) | Bidi or invisible characters in technology quotes or names rendered on the detail page | Misleading text on the detail page | Low (SEC-005 fixed) |
| Operator during an incident | Rollback to slice 8 main after 0012 | Old web fails on `technology_mismatch`; stale or wrong decisions | Low (r3 runbook re-decides, fail-closed) |

### Vulnerability findings

| ID | Severity | Component | Description | Recommended fix |
|---|---|---|---|---|
| SEC-001 | Resolved | `apps/api/src/discovery/technology-extraction.ts:81-85, 109-125, 181-197` | **Verified fixed.** A quote anchors only where no word character (`\p{L}\p{N}`) of the quote touches one in the posting (lines 117-118). The name is then checked against the posting's own whole tokens at that place, not against the model's fragment (lines 120-123). Probes on `8566b9d` (`sec001`, `edge`, `split`): every partial-word case is dropped. That includes `{Java,"java"}` on "JavaScript", "Java8", "java-script", "java_script", "java.script", "javaScript", fullwidth "Ｊａｖａｓｃｒｉｐｔ", "ja\u200Bvascript", "javá", "java\u0301script", "Kotlin/JavaScript" and "Java&Script". Also dropped: `{React,"react"}` on "Preact" and on "React-Native" or "react native" (masked); `{Go,"go"}` on "good", "ago" and "go-to-market"; `{Rust,"rust"}` on "trust"; `{C,"c"}` on "C#" and "C++"; `{SQL,"sql"}` on "PostgreSQL"; `{Java,"ava"}` on "java". The tokens that still pass are whole words: "go/no-go" gives Go through the `/` split (line 185), "Let's go!" and "Go lang" give Go, "c'est" gives C. That is mention, not use, and no quote check can tell English homographs from technology names. It is accepted PRD scope, see SEC-012. | None. |
| SEC-004 | Resolved | `technology-extraction.ts:10, 79` | **Verified fixed.** A quote over 600 UTF-16 units drops its item alone. Probe: a 601-character quote is dropped; a 600-character quote is kept. Names are capped at 60 (line 78). | None. |
| SEC-005 | Resolved | `technology-extraction.ts:17, 80` | **Verified fixed.** A quote containing U+202A to U+202E, U+2066 to U+2069, U+200E, U+200F or U+061C drops its item alone, before verification (AC 4.10). A bidi character in the **name** also drops the item, because `normaliseTechnologyName` keeps it and the posting's tokens do not (probe `names`). Zero-width characters such as U+200B can still be stored in a quote (probe: kept). They cannot reorder text, and React renders both fields as text nodes (`technologies-panel.tsx:102, 114`), so this is acceptable. | None. Optional: strip `\p{Default_Ignorable_Code_Point}` from the stored quote. |
| SEC-008 | Resolved (save path) | `apps/api/src/job-criteria/job-criteria.repository.ts:70-72`; `redecide.ts:44, 64-67` | **Verified fixed for the save.** The SQL keeps only `jsonb_typeof(e)='object'` with a string `name`. `wellFormedNames` filters again in TypeScript. An array holding only malformed entries is still technology data that mentions nothing (AC 5.11). Integration tests exist (`job-criteria.int-spec.ts:549-600`: missing, null and number names, mixed entries, other postings unaffected, criterion off). I read them but did not run them. Residual read-path issue: SEC-011. | None. |
| SEC-009 | Low | `technology-extraction.ts:113-118` (boundary-rejected scan), `:61` (whole posting text), `:189-195` (n-gram loop) | **NON-BLOCKING.** The `anchoredSpans` rewrite bounds the work per **examined** occurrence, but two costs remain unbounded or above the team's own 500 ms budget. (1) Occurrences rejected by the boundary check do not count toward `MAX_OCCURRENCES`, and each one restarts `indexOf` at `at + 1`. For a word-character quote inside a long run of word characters, the cost is O(posting length × quote length) per item. Verification runs on the **whole** stored `posting_text`, not the 30,000 characters the model saw (`posting-extraction.ts:19, 63`), and board reads allow up to 10 MB. Measured with 40 items of 600 × "a" on a run of "a": 30k characters 231 ms, 210k 1.6 s, 1M 7.9 s, 2M 18.2 s, 4M 33.5 s. With 10 items: 4M takes 19.0 s. The baseline `includes` of the same quote costs 6 ms (probe `preexist`). (2) Within the prompt limit, 40 boundary-valid repetitive quotes ("a a a …", 600 characters) on a 30k-character posting of "a " cost 2.7 s. That is 64 occurrences × about 300 tokens × 12 n-gram sizes of `normaliseTechnologyName` per item, independent of posting length. Dot runs (`"a" + "."×298 + "a"`) cost about 1 s. **No ReDoS:** `TOKEN_SPLIT`, `SEPARATOR`, `WORD_CHAR`, `BIDI_CONTROL` and the trim regex `^[.\-_]+|[.\-_]+$` are linear-time. The trim pattern costs about 0.6 ms on a 1,200-character run and is never catastrophic. Impact: one evaluation blocks the worker's event loop. The heartbeat max age is 30 s (`worker-heartbeat.ts:12`), and Compose only marks the worker unhealthy; it does not restart it (`docker-compose.yml:137-142`). The evaluation does not throw, so pg-boss does not retry it. Exploiting this needs a multi-megabyte posting **and** model output that cooperates, through injection, with 40 repetitive long quotes. Single tenant, no data impact. | Verify against what the model read: `normaliseForQuote(postingText.slice(0, POSTING_TEXT_LIMIT))`. Add a per-item cap on raw `indexOf` hits, including boundary-rejected ones (for example 4,096), and a per-call budget on n-gram comparisons (for example 50,000), after which the item is dropped. Extend the cost test with a 600-character word-run quote and a 600-character spaced-token quote at 30k characters, plus a 2M-character posting, all under 500 ms. |
| SEC-010 | Info | Slice 8 merge: `apps/api/src/discovery/job-postings-query.ts:89-115`, `posting-cursor.ts:82-103`, `discovery.service.ts:128-151`, `discovery.repository.ts:358-370` | **NON-BLOCKING, no defect.** SQL: `families` is validated against the role-family enum (contracts `discovery.ts:225`) and bound as parameters. `keyword` is bound into `strpos`, so it has no wildcard semantics. Cursor keys are bound with `::int`, `::bigint` and `::uuid` casts. `sql.lit` is used only for code constants (TIER, skipped statuses, timeouts). The new columns `m.threshold` and `technologies is null` add no input. Cursor: HMAC-SHA-256 under an HKDF-derived key, compared with `timingSafeEqual`. The payload is checked with a strict Zod schema (ranges for tier, counts and micros; uuid). The binding hash covers tab, families and folded keyword, and the key kind must match the tab, so a tampered or cross-tab cursor is a 400 (`discovery.service.ts:133-138`). `criteriaEmptyState` is a single boolean computed from two global counts (`discovery.repository.ts:359-370`). It ignores tab, filter and cursor, appears only on the authenticated route (no `@Public()`), and reveals no more than `totalCount` already does. If `googleClientSecret` is absent, the codec uses a random per-process key (`posting-cursor.ts:66-69`), so cursors fail with 400 across restarts or replicas. That is a usability edge, not a security one. | None. |
| SEC-011 | Low | `apps/api/src/discovery/discovery.service.ts:175-176`; `discovery.repository.ts:346-349` | **NON-BLOCKING.** The SEC-008 hardening covers the save but not the detail read. `GET /v1/job-postings/:id` maps stored entries through `normaliseTechnologyName(technology.name)`, and that throws a TypeError for a non-string name (probe: `normaliseTechnologyName(5)` throws). A malformed stored entry would therefore make that one posting's detail page return 500. Only code writes the column, always from verified strings, so this needs prior DB corruption. | Filter the stored array with the same shape check before mapping, or reuse `wellFormedNames`-style filtering in `findTechnologies`. |
| SEC-012 | Info | `technology-extraction.ts:185`; PRD AC 4.2 | **NON-BLOCKING, accepted scope.** Whole-word homographs still verify: "go/no-go", "Let's go", "c'est", "Next JS" giving Next. A posting can always write the literal word, so the check proves a whole-word mention, not use. This matches prior SEC-001's stated residual and PRD scope. | None for v1. Optional later: a stop list for one- and two-letter names (C, R, Go) that requires a second token, or a minimum quote length, as `source-quote.ts:2` does. |
| SEC-013 | Info | `devops-config.r3.md` "Rollback procedure (r3)" (lines 234-301) | **NON-BLOCKING. I confirm the re-decide approach and reject my earlier blanket `set status='ranked'` suggestion.** The SQL re-decides each `technology_mismatch` row with the previous image's rule: integer basis points, `covered*10000 >= round(match_threshold*10000)*total`, the same as `origin/main` `rules/match.ts:58-64`, against `evaluation_setting.match_threshold`, which 0012 never changes (`0012-job-criteria.ts:18, 93`). It restricts to `total_count > 0`, writes evidence and status in one statement, fails closed if any `technology_mismatch` remains, and deletes the `'0012-job-criteria'` marker in the same transaction. The blanket update would have ranked postings that the old rule calls weak whenever the Candidate had lowered the percent. Residual 1: the runbook re-decides only `technology_mismatch` rows. Ranked rows decided under a lowered percent (for example 6/10 at 60%) stay ranked while rolled back, and stay eligible for samples and automatic submission (`sample.repository.ts:73-76`, `submission.service.ts:160`). That reflects the Candidate's own last choice, and the runbook already advises pausing automatic submission, so it is acceptable. Residual 2: the `coalesce(…, 7000)` fallback never applies in practice, because 0004 seeds the singleton (`0004-discovery.ts:31`). 0012 renumbering: `origin/main` ends at `0011-postings-paging-filter`; the branch adds `0012-job-criteria` last in the static map (`migrations/index.ts`), so there is no name collision. SQL in 0012 interpolates only `percent`, a bound integer the database returned. | Optional: one runbook sentence noting that ranked and `weak_core_match` rows keep the current percent's decision until the old code re-evaluates them. |
| SEC-002 | Low | `submission-state.service.ts:145-151`, `submission.service.ts:160` | NON-BLOCKING, unchanged from candidate 4. Sample approval excludes only `excluded`. By design per AC 5.8 (D3). | Unchanged. |
| SEC-003 | Low | `documents/documents.service.ts:78-81` | NON-BLOCKING, unchanged. A TOCTOU between the status read and `createOnce`. Bounded by downstream status checks. | Unchanged. |
| SEC-006 | Low | `job-criteria/job-criteria.controller.ts:23` | NON-BLOCKING, unchanged. The PUT has no rate limit. It requires session and CSRF; single user. | Unchanged. |
| SEC-007 | Resolved | `devops-config.r3.md` | Runbook corrected, verified by DevOps on scratch Postgres. Reviewed under SEC-013. | None. |

Confirmed controls (no finding):

- **Gates use `status = 'ranked'` (re-confirmed on `8566b9d`).**
  - Application creation: `documents.service.ts:80` (`posting.status !== "ranked"`).
  - Sample candidacy: `sample.repository.ts:73` (`job_posting.status = 'ranked'`), combined with `match_evidence.verdict = 'strong'` at line 76.
  - Automatic submission: `submission.service.ts:160` drops a queued posting that is no longer ranked. The only change on the branch is a comment.
  - Web Prepare button: `posting-detail-page.tsx:120`.
  - No server read of `verdict` without `status`. A `technology_mismatch` posting with verdict `strong` reaches no gate.
- **AuthN, AuthZ, CSRF:** unchanged since candidate 4. No `@Public()` on `JobCriteriaController` or the `v1/job-postings` controller (`discovery.controller.ts:53-63`). The global `AuthGuard` enforces session and CSRF.
- **SQL on the save path:** bound parameters only (`job-criteria.repository.ts:68-96`). The SEC-008 filter is a constant SQL predicate.
- **Locks:** criteria lock first in both the save (`job-criteria.repository.ts:53`, `FOR UPDATE`) and the evaluator (`discovery.repository.ts:288`, `FOR SHARE`), with lock and statement timeouts. Unchanged.
- **Logging and error shape:** unchanged since candidate 4. `fieldErrors` attach only to `bad_request` (`api-exception.filter.ts:35`) and carry no values.
- **Secrets:** a pattern scan of the branch diff found no credential-like literal. There are no new dependencies (no `package.json` or lockfile change in the diff).

### Authentication and authorization review

- **Sessions:** unchanged. Server-side session row and cookie, with a 14-day idle expiry.
- **Credentials:** none added.
- **Authorization decisions:** the global guard covers GET and PUT job-criteria and GET job-postings. The integrity-relevant decision is which postings are ranked. Every write runs through `decideJobCriteria` under the criteria lock, and every downstream gate reads `status`. The model-extracted input to that decision is now anchored at word boundaries (SEC-001 fixed).
- **Elevated flows:** migration and rollback run as the owner role, and the runtime role keeps DML-only grants. The rollback SQL runs as the owner with api and worker stopped (SEC-013).

### Secrets and credentials review

The epic and the slice 8 merge introduce no secrets. The cursor MAC key is derived with HKDF from the existing `googleClientSecret`, under a dedicated label (`posting-cursor.ts:62-69`). That is acceptable: no key reuse for another purpose, and the secret never appears in a cursor. Before committing this file I scanned it for secret patterns. It contains no credentials.

### Dependency and supply chain risks

No new runtime or dev dependencies on the branch. Nothing to flag.

### Data handling and privacy

Unchanged from candidate 4: the minimum percent, up to 40 technology names (career preferences, low sensitivity), and verified technology names and quotes from public postings. Only the authenticated Candidate can read them. They are never sent to the model. `criteriaEmptyState` is one boolean. Nothing here would be especially harmful to leak.

### Security checklist

- [x] Session and CSRF enforced on job-criteria and job-postings routes
- [x] Strict input validation; list, entry and query-param limits; DB check constraints
- [x] Parameterised SQL in re-decision, the postings page, filters and cursor keys
- [x] Cursor integrity: HMAC with HKDF key, timing-safe compare, tab and filter binding
- [x] Lock order consistent; lock and statement timeouts; atomic save
- [x] Every Application, document and sample gate checks `status = 'ranked'`
- [x] Technology quotes anchored at word boundaries (SEC-001)
- [x] Technology quote capped at 600 characters (SEC-004); bidi quotes dropped (SEC-005)
- [x] Malformed stored entries ignored on save (SEC-008)
- [x] Rollback runbook re-decides `technology_mismatch` and fails closed (SEC-007, SEC-013)
- [x] No ReDoS-prone pattern in the verification path
- [ ] Verification cost bounded for long postings and long repetitive quotes (SEC-009, non-blocking)
- [ ] Detail read tolerates malformed stored entries (SEC-011, non-blocking)
- [ ] Integration tests (auth, CSRF, SEC-008, migration 0012, slice 8 combinations) executed on `8566b9d`. I did not run them; QA evidence must cover this.
- [x] TLS, secrets in env vars, backups, dependency scanning: unchanged by this epic
- [ ] Rate limiting on PUT: optional (SEC-006)

### Overall risk rating

**Low.** The one blocking issue from candidate 4 (SEC-001, partial-word quotes) is fixed and holds against 64 adversarial probes, including Unicode, separator and alias cases. SEC-004, SEC-005, SEC-007 and the save-path part of SEC-008 are fixed. The slice 8 merge keeps every query parameter bound, and the cursor is authenticated and bound to its tab and filter. `criteriaEmptyState` leaks nothing beyond one boolean to the authenticated owner. Every ranked gate still reads `status = 'ranked'`. The r3 rollback re-decide is correct and safer than the blanket update I proposed earlier. What remains is availability hardening: crafted multi-megabyte postings with cooperating model output can block the worker for tens of seconds (SEC-009). There is also a 500 on one detail page that requires prior DB corruption (SEC-011). Neither affects confidentiality or integrity, and neither is reachable without unusual preconditions.

### TL;DR for the engineering manager

The security posture is good, with no blockers. The technology check no longer accepts partial words, so "java" inside "JavaScript" or "go" inside "good" can no longer rank a posting. Long and bidi quotes are dropped, malformed stored data no longer breaks a save, and the merged Postings filters and paging are injection-safe and tamper-proof. The rollback plan correctly re-decides skipped-for-technology postings with the old rule. Two non-blocking follow-ups for the backend: (1) SEC-009: verify technology quotes against only the 30,000 characters the model saw, and cap raw match scanning, because a multi-megabyte posting can still stall the worker for 18 to 33 seconds; (2) SEC-011: make the detail page tolerate a malformed stored entry as the save already does. Recommendation: proceed to independent code review once QA confirms the integration and migration suites on `8566b9d`. Schedule SEC-009 and SEC-011 as hardening.

## Blockers

None.
