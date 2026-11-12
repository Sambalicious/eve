# G2 Gherkin spec delta: O3 rows and SEC-011 detail read (Revised r9)

Run g2, branch `docs/epic-0004-gherkin-gaps`, from `origin/main` `71a100d`. Docs only. No product code or tests changed.

Sources: `prd.r3.md` AC 3.1, 3.2, 4.4, 5.11; decision O3 in `.runs/epic-0004/DECISIONS.md` (confirmed); `api-contract.r2.md` fieldErrors table; `security-review.r1.md` SEC-011; `code-review.md` CR-02; `backend-spec.r5.md`; `frontend-spec.r4.md`.

## Changes

### `gherkin/job-criteria-settings.feature`

- Header: `# Revised r9` line and an O3 note.
- "List entries with disallowed characters are refused": five rows added, all in Technologies: `"."`, `"-"`, `" - "`, `"_"`, `"./-"`. The step shows C-JC-ERR-CHARS ("Use only letters, digits, spaces and these symbols: . + # - / _"). The entry cells now carry their own quotes, because Gherkin trims spaces in a bare cell and `" - "` would otherwise become `"-"`. The six existing rows keep their values.
- New outline "The API refuses an entry with no letter or digit left after normalisation": the same five entries, refused as `bad_request` with the field-level problem `entry_disallowed_characters` at position 1, and stored criteria unchanged. The existing disallowed-characters scenario covers the UI only (the API refusal for `"Rust!"` sits in "The API enforces the list limits"), so the API half of the O3 rule gets its own outline instead of mixing UI and API steps in one scenario.
- TL;DR: 49 scenarios (47 automated, 2 @manual), 17 outlines.

### `gherkin/technology-extraction.feature`

- Header: `# Revised r9` line.
- New scenario "The posting detail page ignores a malformed stored technology entry and still loads" (`@sad @ac-4.4 @ac-5.11`). It sits with the other detail-page scenarios (AC 4.4). The stored entries match the existing int test: name 42, no name, null, a bare string, a non-string quote, and one valid "React". The page loads and lists only "React", marked "In your criteria".
- TL;DR: 35 scenarios (33 automated, 2 @manual).

Note: AC 5.11 names re-decision only. The scenario applies its rule to the detail read, as SEC-011 and CR-02 recommend and as `backend-spec.r5.md` implemented (`9348ee6`). No PRD change is needed for the scenario to hold, but the PM may want AC 5.11 to name the detail read in a later revision.

## Coverage mapping

Tests found by searching `apps/web`, `apps/api` and `packages/contracts`. I read them; I did not run them (docs-only run).

### O3, UI (C-JC-ERR-CHARS)

| Row | Existing test | Level |
|---|---|---|
| `"."` | `apps/web/src/features/edit-job-criteria/model/criteria-form.test.ts:40` (`checkNewEntry` returns `{ ok: false, error: ERR.chars }`) | Unit |
| `"-"` | same, `criteria-form.test.ts:40` | Unit |
| `" - "` | same, `criteria-form.test.ts:40` | Unit |
| `"_"` | same, `criteria-form.test.ts:40` | Unit |
| `"./-"` | same, `criteria-form.test.ts:40` | Unit |

Gap: no component test renders Settings and adds one of these five. `apps/web/src/app/__tests__/job-criteria-settings.test.tsx:401-410` covers only the six original rows ("Rust!" and the rest). The step "is not added to the list" is therefore asserted only through `checkNewEntry`, not in the rendered form. Also related: `criteria-form.test.ts:129` maps a server `entry_disallowed_characters` to C-JC-ERR-CHARS on the chip.

### O3, API (`entry_disallowed_characters`)

| Row | Existing test | Level |
|---|---|---|
| `"."` (technologies) | `apps/api/test/job-criteria.int-spec.ts:265`: 400 `bad_request`, `{ field: "technologies", position: 1, problem: "entry_disallowed_characters" }`, stored row unchanged | Integration, real API |
| `"-"` (frameworks) | No API integration test. `packages/contracts/src/job-criteria.spec.ts:127-134` maps frameworks `"-"` at position 2 to `entry_disallowed_characters` through `jobCriteriaFieldErrors`, the mapping the controller runs (`job-criteria.controller.ts:26`). `job-criteria.spec.ts:40` refuses it in the schema | Contract unit |
| `" - "` (frameworks) | `apps/api/test/job-criteria.int-spec.ts:266`: 400, `{ field: "frameworks", position: 1, problem: "entry_disallowed_characters" }`, stored row unchanged | Integration, real API |
| `"_"` (technologies) | No API integration test. `job-criteria.spec.ts:127-134` maps technologies `"_"` at position 1 to `entry_disallowed_characters`; `job-criteria.spec.ts:40` refuses it in the schema | Contract unit |
| `"./-"` (technologies) | No test asserts it at the API or contract level. `job-criteria.spec.ts:40` has `"."`, `"-"`, `"_"`, `"..."`, `" - "`, `"._-"` and `". -_"`, but not `"./-"` (the only row with `/`). The web unit test is the only test with `"./-"` | None at API |

### SEC-011 detail read

| Scenario | Existing test | Level |
|---|---|---|
| The posting detail page ignores a malformed stored technology entry and still loads | `apps/api/test/job-criteria.int-spec.ts:754-760` ("the detail skips malformed stored technology entries instead of failing (CR-02, SEC-011, AC 5.11)"): saves frameworks "React", writes the six entries into `job_posting.technologies`, then `detail(id)` expects 200 (`int-spec.ts:163`) and exactly `[{ name: "React", quote: "We use React.", inCriteria: true }]` | Integration, real API |

Gap: no web test renders the detail page from such a response. That is acceptable, because the API already filters the entries (`wellFormedTechnologies`, `apps/api/src/discovery/discovery.repository.ts:457`) and the web only sees well-formed ones. No unit test covers `wellFormedTechnologies` directly; the int test is its only coverage.

## Suggested follow-ups (not done here, no scope added)

- Add `"-"`, `"_"` and `"./-"` rows to the `job-criteria.int-spec.ts:258-267` table so every API row has a real-API test.
- Add the five O3 rows to the `job-criteria-settings.test.tsx:401` component table.

## TL;DR

Five O3 rows added to the UI disallowed-characters outline, plus one API outline with the same rows, and one SEC-011 detail-read scenario. All five UI rows are asserted by `criteria-form.test.ts:40` (unit only, no component test). At the API, `"."` and `" - "` have real-API int tests; `"-"` and `"_"` have only contract-level mapping tests; `"./-"` has no API or contract test. The SEC-011 scenario is asserted by `job-criteria.int-spec.ts:754`.
