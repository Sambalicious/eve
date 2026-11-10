# EPIC-0009 API contract handoff: Blocked claim detail

Task: `contract`. Author: Backend Engineer, API-contract mode. Base: worktree `epic-0009-blocked-claim` at `origin/main` `3d36603b` (OD-3). Contract version: **v1.30.0** (renumber at merge per D19 if another bump lands first).

Inputs (sha256, first 12):
- `owner-decisions.md` `e2952ce329af` (OD-1 to OD-5, binding);
- `prd.r2.md` `ab9a7b901b24`;
- `architecture.r2.md` `7d828f15fdb3` (binding except where an OD amends it, see "Amendments" below);
- `design-spec.r2.md` `01e87e582517`;
- `gherkin/blocked-claim-detail.r1.feature` `c05ce921afda` (72 scenarios);
- `packages/contracts/src/documents.ts` at `3d36603b` `09687b10c42a`.

No product code, test, migration or contract file was changed by this pass, and no test was run.

This document is self-contained. Backend implementation, Frontend, DevOps, Security and QA build against it without reading the architecture.

## What changes, in one paragraph

`applicationSummarySchema` gains three optional, nullable fields: `blockedClaimCause`, `blockedClaimTerms` and `blockedClaimMoreTerms`. Together they say why a blocked paragraph was blocked and which words or numbers were flagged, as written in the paragraph. They reach every response that embeds the summary: the detail, the list, the create response, the submissions list and the samples list. The api leaves a key out when its value is null, so the keys appear only on Applications blocked by the new api, and the two terms keys appear only for the three terms causes. The cause is a bounded string on the wire, not an enum, so a newer api's cause never breaks an older web. One behaviour is fixed: `POST /v1/applications/{id}/documents/generate` on a `documents_blocked` Application now returns its documented `202` instead of a `500` (OD-2). No endpoint, request field, status code, error code, error message or auth rule is added or changed.

## Amendments to architecture.r2 applied here (binding)

| # | Architecture r2 says | This contract says | Authority |
|---|---|---|---|
| A-1 | D1 step 5, D6, R2-10: a term over 120 UTF-16 units is left out **and not counted**. | Left out **and counted** in `blockedClaimMoreTerms`. | OD-4. design-spec.r2 R2-5 and Gherkin `@ac-1.6` (line 210) already agree. |
| A-2 | D2 ends both switches with `assertNever`, which throws at run time on an unknown value. `BlockedClaim.cause` is non-null. | `describeBlock` never throws. A `(reason, hardFail)` pair outside the D2 table (for example a synthetic `hardFail: "future_code"`) gives `cause: null, terms: null, moreTerms: null`. The block is still written with `blocked_document` and `blocked_claim`. `BlockedClaim.cause` is `BlockedClaimCause \| null`. Keep `assertNever` for the compile-time check, but `describeBlock` catches it, or `blockedClaimCause` returns null from its `default` branches. | OD-5 ("the mapper must still be total"; "the Gherkin's `future_code` case stands as the only fallback-from-an-unknown-cause test"). Gherkin `@ac-10.10` (line 910). |
| A-3 | D5 lists "the submission detail at `submission.ts:227`". | That line is `sampleRowSchema` (`GET /v1/samples`). There is no submission-detail schema that embeds the summary. | Code fact at `3d36603b`. |
| A-4 | PRD 10.10 example: `unsupported_claim` + `hardFail: "names_target"` stores no cause. | Stores `names_target` with no terms. Pinned by a backend unit test of the pure mapper, not by a Gherkin scenario. | OD-5 (architecture R2-6 wins). Resolves Gherkin note N1. |

---

## Base URL

Unchanged. Local api: `http://127.0.0.1:3000`, reached through the Vite dev proxy. Production: the dashboard's own origin. Every path is under `/v1`.

## Authentication

Unchanged (global `AuthGuard`; session cookie on every route; `x-csrf-token` on `POST`). There is no role check. Row access is by FORCE RLS policy `application_candidate` on `application`. The three new columns sit on that table, so the existing policy and grants cover them. No policy, grant or guard changes.

| Failure | Status | `code` | `message` |
|---|---|---|---|
| No session cookie | 401 | `unauthenticated` | `Sign in to continue.` |
| Cookie but no live session | 401 | `session_expired` | `Your session ended. Sign in with Google again to continue where you left off.` |
| `POST` without a valid CSRF token | 403 | `csrf_invalid` | `The request is missing a valid CSRF token.` |

## Common response envelope

None. A success body is the resource itself. Every route below keeps `cache-control: no-store`.

## Error format

Unchanged: `{ error: { code: ApiErrorCode, message: string } }` (`apiErrorResponseSchema`, strict). `message` is the fixed text for `code` and never echoes input, a claim or a term. This epic adds no `ApiErrorCode`.

---

## Contract change: `packages/contracts/src/documents.ts`

### New exports (above `applicationSummarySchema`)

```ts
/**
 * v1.30.0 (EPIC-0009 D2, OD-1): why a blocked paragraph was blocked. The seven stored causes.
 * `fallback` is not a value: the web shows it for a null, absent or unrecognised cause.
 * Used for api typing and for narrowing in the web. Never used as the wire type (see `blockedClaimCause`).
 */
export const BLOCKED_CLAIM_CAUSES = [
  "unsupported_terms",
  "number_order",
  "no_fact",
  "contact_detail",
  "names_target",
  "unknown_fact",
  "not_confirmed",
] as const
export const blockedClaimCauseSchema = z.enum(BLOCKED_CLAIM_CAUSES)
export type BlockedClaimCause = z.infer<typeof blockedClaimCauseSchema>
/** v1.30.0 (EPIC-0009 D2a): the causes that carry `blockedClaimTerms` and `blockedClaimMoreTerms`. */
export const BLOCKED_CLAIM_TERMS_CAUSES = ["unsupported_terms", "number_order", "no_fact"] as const satisfies readonly BlockedClaimCause[]
/** v1.30.0 (EPIC-0009 D6): at most this many terms are stored and sent; the rest are counted. */
export const BLOCKED_CLAIM_TERMS_LIMIT = 20
/** v1.30.0 (EPIC-0009 D6, OD-4): longest term in UTF-16 code units (`.length`); a longer one is left out and counted. */
export const BLOCKED_CLAIM_TERM_MAX = 120
```

### `applicationSummarySchema` additions

Insert these after `blockedClaim`. The schema stays `.strict()`.

```ts
    /**
     * v1.30.0 (EPIC-0009 D5): why the paragraph in `blockedClaim` was blocked. Today one of
     * BLOCKED_CLAIM_CAUSES. A client must treat any other string as unknown and show the fallback.
     * Absent or null: not blocked, blocked before v1.30.0, or the details were deleted. The api
     * leaves the key out when null.
     */
    blockedClaimCause: z.string().regex(/^[a-z][a-z_]{0,39}$/).nullable().optional(),
    /**
     * v1.30.0 (EPIC-0009 D1, D2a): the flagged words or numbers, exactly as written in the paragraph,
     * in paragraph order, de-duplicated case-insensitively. Sent only with a terms cause
     * (BLOCKED_CLAIM_TERMS_CAUSES). It may be empty. The api leaves the key out when null.
     */
    blockedClaimTerms: z.array(z.string().min(1).max(BLOCKED_CLAIM_TERM_MAX)).max(BLOCKED_CLAIM_TERMS_LIMIT).nullable().optional(),
    /**
     * v1.30.0 (EPIC-0009 D6, OD-4): flagged terms found in the paragraph but not listed, either past the
     * first 20 or longer than 120 units. Present exactly when `blockedClaimTerms` is present. The api
     * leaves the key out when null.
     */
    blockedClaimMoreTerms: z.int().min(0).nullable().optional(),
```

| Field | Wire type | Bound | Absent or null means |
|---|---|---|---|
| `blockedClaimCause` | `string`, `/^[a-z][a-z_]{0,39}$/` (1 to 40 chars, lower case and `_`, starting with a letter) | Any matching string parses. Not an enum. | Fallback |
| `blockedClaimTerms` | `string[]` | At most 20 elements, each 1 to 120 UTF-16 units | No list |
| `blockedClaimMoreTerms` | integer | `>= 0`, no upper bound | 0 |

Rules, binding on producer and consumer:

1. **The api leaves each key out when its value is null.** It never sends `null`. The contract still accepts `null` (AC 6.4), and the web treats `null` and absent the same.
2. **The api never sends a value outside these bounds.** `describeBlock` makes sure of this when it writes (20 cap, 120 rule, no empty string), and the contract test pins it. The bounds matter because the web parses strictly: one out-of-bound term would fail the whole `GET /v1/applications` response for that Candidate. Postgres enforces only the 20 cap and no null element (`application_blocked_claim_terms_bound`), so the 120 rule and the no-empty-string rule live in code. Recommended, not required: `summaryOf` checks the stored terms against the field schema, and if the check fails it leaves out both terms keys and keeps the cause.
3. **No cross-field refine on the wire.** "Terms only with a terms cause" is the producer's guarantee (D2a L1 to L3) and the consumer's rule (L4). A response with `blockedClaimCause: "not_confirmed"` and `blockedClaimTerms: ["led"]` is valid by the contract. The web must show no list for it.
4. **`.strict()` rejects unknown keys, not unknown values.** `blockedClaimCause: "some_future_kind"` parses.
5. **The web never renders the raw cause string.** It only uses it to pick a copy slot.

### The seven stored causes

| Cause | Validator paths (`checkLine` at `3d36603b`) | Terms keys sent | Copy slot |
|---|---|---|---|
| `unsupported_terms` | P4 `unsourced_quote`, P5 `completion_word`, P6 `gap`, P7 `role_noun`, P8 `borrowed_name`, P9 `posting_term`, P10 `support_inflation`, P15 `claim_word` | Yes (list may be empty) | `application.blocked.reason.unsupportedTerms` |
| `number_order` | P13 `unsupported_claim` + `hardFail: "number"` | Yes | `application.blocked.reason.numberOrder` |
| `no_fact` | P14 `reason: "no_fact"` | Yes | `application.blocked.reason.noFact` |
| `contact_detail` | P1 | No (keys absent) | `application.blocked.reason.contactDetail` |
| `names_target` | P3, and the unreachable `unsupported_claim` + `hardFail: "names_target"` (OD-5) | No | `application.blocked.reason.namesTarget` |
| `unknown_fact` | P2 | No | `application.blocked.reason.unknownFact` |
| `not_confirmed` | P11 and P12 (`unsupported_claim` with no `hardFail`). P12's scope verbs are discarded. | No | `application.blocked.reason.notConfirmed` |

**Fallback** (`application.blocked.reason.fallback`, no list, no overflow line) is shown when `blockedClaimCause` is:
- **absent or null**: blocked before v1.30.0, blocked by an older api image, an unmapped pair (A-2), or not blocked;
- **any string not in `BLOCKED_CLAIM_CAUSES`**: a newer api. The web narrows with `blockedClaimCauseSchema.safeParse(...)`, and a failure becomes `null`. The response must still parse, the page must not throw, and other rows in the same list are unaffected.

`fallback` is never stored and never sent. Postgres refuses `'fallback'` (`application_blocked_claim_cause_check`).

### How terms and the count are produced (for QA and the Frontend's expectations)

The api only computes these for the three terms causes. Every value comes from `locateTerms`, which takes the validator's failing values and finds them as written in `blockedClaim`:
1. Locate each failing value: by token span from `claim-check.writtenClaims`, otherwise by a whole-word, case-insensitive literal match. A value that cannot be found is dropped and is not counted (AC 1.4).
2. Sort by position, then de-duplicate case-insensitively, keeping the first spelling.
3. Leave out every term over 120 units. **Each one adds 1 to the count** (OD-4).
4. Keep the first 20 of the rest. Each further term adds 1 to the count.

So `blockedClaimMoreTerms` = (located terms over 120 units) + max(0, remaining located terms − 20). Every listed term occurs in `blockedClaim`, compared case-insensitively (AC 1.2).

### When the api sends the keys (`summaryOf` read rule)

`summaryOf` (`apps/api/src/documents/documents.service.ts:588`) sends:
- `blockedClaimCause` only when `row.blocked_claim_cause !== null && row.state === "documents_blocked" && row.details_deleted_at === null`;
- `blockedClaimTerms` and `blockedClaimMoreTerms` under the same condition, and only when the column is non-null. By `application_blocked_claim_terms_kind`, that means only for a terms cause.

Otherwise it leaves the key out, using a conditional spread, not `key: null`. `blockedDocument` and `blockedClaim` are unchanged (always sent, nullable).

---

## Where the fields appear: schemas and call sites

### Schemas that carry the fields (no edit needed beyond `applicationSummarySchema`)

| Schema | File | Route | How |
|---|---|---|---|
| `applicationSummarySchema` | `packages/contracts/src/documents.ts:78` | `POST /v1/applications/{id}/documents/generate` (202 body) | The schema itself |
| `applicationDetailSchema` | `documents.ts:137` | `GET /v1/applications/{id}` | `.extend` of the summary |
| `createApplicationResponseSchema` | `documents.ts:160` | `POST /v1/applications` | `application: applicationSummarySchema` |
| `applicationListItemSchema` / `applicationsResponseSchema` | `packages/contracts/src/application-board.ts:19,35` | `GET /v1/applications` (and `?retention=`) | `.extend` of the summary |
| `submissionListRowSchema` / `submissionListResponseSchema` | `packages/contracts/src/submission.ts:208,210` | `GET /v1/submissions?view=…` | `application: applicationSummarySchema` |
| `sampleRowSchema` / `samplesResponseSchema` | `packages/contracts/src/submission.ts:225,236` | `GET /v1/samples?state=…` | `application: applicationSummarySchema` |

`documentsListRowSchema` (`GET /v1/documents`) does **not** embed the summary and does not change. The daily summary, notifications, worker and email do not read the columns.

### Call sites that must change

**Contracts (`packages/contracts`)**
1. `src/documents.ts`: the new exports and the three fields above. They are re-exported through the existing barrel (`index.ts:9`, `export * from "./documents.js"`).
2. `src/application-board.ts:15-18`: the doc comment says "`ApplicationSummary` itself is unchanged, so the detail, create, submissions and sample routes keep their v1.27.0 shapes". That is now stale. Change it to say v1.30.0 adds the three optional blocked-claim fields to every route that embeds the summary.
3. New spec `src/blocked-claim.spec.ts` (see "Contract tests").
4. EPIC-0001 `api-contract.md`: add the changelog row in "Changelog row to append" and the field rows under the `ApplicationSummary` shape.

**Api (`apps/api/src`)**
1. `db/migrations/0039-blocked-claim-cause.ts` (new), `db/migrations/index.ts` (`migrationsFor`), `db/schema-markers.ts` (`SCHEMA_MARKERS`), and `db/schema.ts` `ApplicationTable` (+3 columns, `:425` region). Move `qa-migration-numbers.spec.ts` to end at 0039.
2. `documents/blocked-claim.ts` (new): `blockedClaimCause`, `locateTerms`, `describeBlock`, `TERMS_CAUSES`, all pure. `describeBlock` never throws (A-2).
3. `documents/claim-check.ts`: `tokenise` → private `claimSpans`, plus the new export `writtenClaims`. Tokens stay byte-identical. `document-claims.ts` is **not** edited.
4. `documents/documents.service.ts:437`: `markBlocked(id, profile.version, kind, validation.claim, now())` becomes `markBlocked(id, profile.version, kind, describeBlock(validation), now())`.
5. `documents/documents.service.ts:588` `summaryOf`: the read rule above. This one function builds the summary for every route: `createApplication` (`:119`), `listItems` (`:140`), `detail` (`:163`), `startGeneration` (`:210`, `:220`), `submission/submission-state.service.ts:130` and `submission/sample.service.ts:79`. Those six callers need **no** edit.
6. `documents/documents.repository.ts`:
   - `markBlocked` (`:415-433`): its signature becomes `(id, version, kind, block: BlockedClaim, at)`. The one UPDATE also sets `blocked_claim_cause`, `blocked_claim_terms` and `blocked_claim_more_terms`.
   - `startGenerating` (`:348-363`): the `.set` clears `blocked_document`, `blocked_claim` and the three new columns (OD-2, D4).
   - `recordDocuments` (`:477`): the `.set` also nulls the three new columns.
   - `markFailed`, `markPaused` and `resetInterrupted`: no change (D3).
   - `createIfRanked`'s INSERT (`:246`): no change, because the new columns default to NULL.
7. `records/details-deletion.ts:68` `deleteDetailsLocked`: also null the three new columns next to `blocked_claim`.

**Web (`apps/web/src`)**
1. `entities/application/api/application-repository.ts:84` `toApplication`: narrow and gate, as below. `toListApplication`, `toDetail` and both `submission-repository.ts` mappers (`:66`, `:72`) go through `toApplication`, so they need no edit of their own.
2. `entities/application/model/application.ts:90` `Application.blocked`: add `cause`, `terms` and `moreTerms`.
3. The `C-DOC-3` alert component, copy slots and tests, per design-spec.r2. The existing assertions in `app/__tests__/application-detail.test.tsx:203-232` quote the retired C-DOC-3 sentence and must be rewritten.
4. MSW: the fixtures and the fake edits in "Frontend MSW fixtures".

Reference mapping for `toApplication` (architecture D2a layer 4):

```ts
import { blockedClaimCauseSchema, BLOCKED_CLAIM_TERMS_CAUSES, type BlockedClaimCause } from "@eve/contracts"
const TERMS_CAUSES: ReadonlySet<BlockedClaimCause> = new Set(BLOCKED_CLAIM_TERMS_CAUSES)

const parsed = blockedClaimCauseSchema.safeParse(body.blockedClaimCause)
const cause = parsed.success ? parsed.data : null            // absent, null or unknown → null (fallback)
const termsKind = cause !== null && TERMS_CAUSES.has(cause)
blocked: body.state === "documents_blocked" && body.blockedDocument
  ? {
      document: body.blockedDocument,
      claim: body.blockedClaim,
      cause,
      terms: termsKind ? [...(body.blockedClaimTerms ?? [])] : [],
      moreTerms: termsKind ? (body.blockedClaimMoreTerms ?? 0) : 0,
    }
  : null
```

The alert renders the term label and list only when `termsKind && terms.length > 0`, and the overflow line only when `termsKind && moreTerms > 0`. The overflow line can render with an empty list (OD-4).

---

## Endpoints

No endpoint is added. Request bodies, paths, status codes, errors and auth are unchanged. Only the response bodies below change, and only by the three optional keys.

### `GET /v1/applications/{id}`

- **Auth:** session. Not found, malformed id or another Candidate's id: `404 not_found`.
- **200:** `ApplicationDetail`, with the three keys under the read rule.
- **Errors (unchanged):** `404 not_found`, `401 unauthenticated`, `401 session_expired`.

### `GET /v1/applications` (and `?retention=due|waiting`)

- **200:** `{ applications: ApplicationListItem[] }`. Each item carries the keys under the same rule. At most about 2.4 kB extra per blocked row of a terms cause.
- **Errors (unchanged):** `401`.

### `POST /v1/applications`

- **Request (unchanged):** `{ jobPostingId, acknowledgement? }`.
- **201 / 200:** `{ created, application: ApplicationSummary }`. A new Application is `prepared` and has no keys. `created: false` returns the existing Application, which may be blocked and so carry the keys.
- **Errors (unchanged):** `409 application_not_eligible`, `posting_hidden`, `override_not_allowed`, `override_acknowledgement_missing`, `override_decision_changed`, `override_application_state`, `404 not_found`, `400 bad_request`, `401`, `403 csrf_invalid`.

### `POST /v1/applications/{id}/documents/generate` (behaviour fix, OD-2)

- **Request:** no body, `x-csrf-token`.
- **202:** `ApplicationSummary` in `generating`, with `blockedDocument: null`, `blockedClaim: null` and **none of the three keys**. That holds when the start happened, including from `documents_blocked`. When a generation is already running, the 202 body is the current summary, also `generating` (AC 11.7).
- **Fix:** from `documents_blocked` this used to raise `23514` (`application_blocked_pair`) and answer `500 internal_error`. It now answers the documented `202`.
- **Errors (unchanged):** `409 contact_details_missing`, `409 application_state_conflict` (details deleted), `404 not_found`, `401`, `403 csrf_invalid`. A start that is refused leaves the block fields as they were (AC 11.3, 11.6). That includes the submission-state and sample-state conditions, which return the current summary as they do today.

### `GET /v1/submissions?view=…` and `GET /v1/samples?state=…`

Unchanged apart from the `application` object carrying the keys under the same rule. A `documents_blocked` Application rarely appears here: it can, for example, while held below the ATS minimum. The web parses it through `toApplication`, so the narrowing is the same.

---

## Examples

All values are synthetic except where a Gherkin line is cited. Ids pass `z.uuid()`. The paragraph strings are verbatim from the Gherkin.

Shared constants used below:
- `REDDIT_PARAGRAPH` = `I work well in remote teams. I acted as the main frontend partner to product, backend and testing teams and cut implementation rework by 50%. At another company, I cut production crashes by 25%.` (Gherkin line 166)
- `ZETA_LINE` = `I Zetaaword Zetabword Zetacword Zetadword Zetaeword Zetafword Zetagword Zetahword Zetaiword Zetajword Zetakword Zetalword Zetamword Zetanword Zetaoword Zetapword Zetaqword Zetarword Zetasword Zetatword Zetauword Zetavword Zetawword Zetaxword Zetayword Zetazword daily.`

### E1. The Reddit case: `unsupported_terms`, term `remote`, count 0

Source: Gherkin `@ac-1.5` (line 165), [F] verified: `unsupported_claim` / `claim_word` / `["remote"]`.

Request: `GET /v1/applications/90090000-0000-4000-8000-000000000001` (session cookie). Response `200`:

```json
{
  "id": "90090000-0000-4000-8000-000000000001",
  "jobPostingId": "10000000-0000-4000-8000-000000000901",
  "company": "Reddit",
  "roleTitle": "Frontend Engineer, Ads",
  "requisitionId": "R-9001",
  "applicationUrl": "https://boards.greenhouse.io/reddit/jobs/9001",
  "pastedDescription": false,
  "manualOnly": false,
  "state": "documents_blocked",
  "careerProfileVersion": 1,
  "blockedDocument": "cover_letter",
  "blockedClaim": "I work well in remote teams. I acted as the main frontend partner to product, backend and testing teams and cut implementation rework by 50%. At another company, I cut production crashes by 25%.",
  "blockedClaimCause": "unsupported_terms",
  "blockedClaimTerms": ["remote"],
  "blockedClaimMoreTerms": 0,
  "failure": null,
  "coverLetterStatus": "not_submitted",
  "createdAt": "2026-11-10T09:00:00.000Z",
  "updatedAt": "2026-11-10T09:04:12.000Z",
  "detailsDeletedAt": null,
  "expiresOn": "2027-11-10",
  "override": null,
  "documents": [],
  "posting": { "status": "ranked", "hidden": false },
  "latestDrop": null
}
```

Web result: `blocked = { document: "cover_letter", claim: REDDIT_PARAGRAPH, cause: "unsupported_terms", terms: ["remote"], moreTerms: 0 }`. The alert shows `reason.unsupportedTerms` ({document} "cover letter"), the label `terms.label.one`, the one item "remote", no overflow line, then the claim.

### E2. A 26-term case: 20 listed, 6 counted

Source: extends Gherkin `@ac-1.6` (line 191, rows "21" and "23") to 26 distinct words. This is **not** a [V] run. Backend pins it in the `locateTerms` unit test. Validator values: `"zetaaword"` … `"zetazword"` (26); `"i"` is exempt and `"daily"` is not flagged, as in the Gherkin rows.

Request: `GET /v1/applications/90090000-0000-4000-8000-000000000002`. Response `200` (only the fields that differ from E1 are shown; the rest of the detail has the same shape):

```json
{
  "id": "90090000-0000-4000-8000-000000000002",
  "state": "documents_blocked",
  "careerProfileVersion": 1,
  "blockedDocument": "resume",
  "blockedClaim": "I Zetaaword Zetabword Zetacword Zetadword Zetaeword Zetafword Zetagword Zetahword Zetaiword Zetajword Zetakword Zetalword Zetamword Zetanword Zetaoword Zetapword Zetaqword Zetarword Zetasword Zetatword Zetauword Zetavword Zetawword Zetaxword Zetayword Zetazword daily.",
  "blockedClaimCause": "unsupported_terms",
  "blockedClaimTerms": [
    "Zetaaword", "Zetabword", "Zetacword", "Zetadword", "Zetaeword",
    "Zetafword", "Zetagword", "Zetahword", "Zetaiword", "Zetajword",
    "Zetakword", "Zetalword", "Zetamword", "Zetanword", "Zetaoword",
    "Zetapword", "Zetaqword", "Zetarword", "Zetasword", "Zetatword"
  ],
  "blockedClaimMoreTerms": 6,
  "documents": []
}
```

Web result: 20 items, from "Zetaaword" to "Zetatword", label `terms.label.other`, and the overflow line `terms.overflow.other` with {count} 6.

### E3. A `not_confirmed` case (create response, existing Application)

Source: Gherkin `@ac-9.2` (line 798), path P11. The validator returns `unsupported_claim` with no `hardFail` and no values. Terms are NULL in the DB and absent on the wire.

Request: `POST /v1/applications` with `x-csrf-token` and body `{ "jobPostingId": "10000000-0000-4000-8000-000000000903" }`. Response `200`, because the requisition already has an Application:

```json
{
  "created": false,
  "application": {
    "id": "90090000-0000-4000-8000-000000000003",
    "jobPostingId": "10000000-0000-4000-8000-000000000903",
    "company": "Reddit",
    "roleTitle": "Frontend Engineer, Ads",
    "requisitionId": "R-9003",
    "applicationUrl": "https://boards.greenhouse.io/reddit/jobs/9003",
    "pastedDescription": false,
    "manualOnly": false,
    "state": "documents_blocked",
    "careerProfileVersion": 1,
    "blockedDocument": "cover_letter",
    "blockedClaim": "I mentored 6 junior developers through the year.",
    "blockedClaimCause": "not_confirmed",
    "failure": null,
    "coverLetterStatus": "not_submitted",
    "createdAt": "2026-11-10T09:00:00.000Z",
    "updatedAt": "2026-11-10T09:06:40.000Z",
    "detailsDeletedAt": null,
    "expiresOn": "2027-11-10",
    "override": null
  }
}
```

Web result: `cause: "not_confirmed", terms: [], moreTerms: 0`. The alert shows `reason.notConfirmed`, the claim, and no list or overflow line.

### E4. An old row with none of the fields, then Generate again

Source: Gherkin `@ac-6.1` (line 427) and `@ac-11.4` (line 980). The row was blocked before this release, so its cause is NULL.

Request: `GET /v1/applications/90090000-0000-4000-8000-000000000004`. Response `200`: E1 with `id` `…0004`, the same `blockedDocument` and `blockedClaim`, and **no** `blockedClaimCause`, `blockedClaimTerms` or `blockedClaimMoreTerms` key.

```json
{
  "id": "90090000-0000-4000-8000-000000000004",
  "state": "documents_blocked",
  "blockedDocument": "cover_letter",
  "blockedClaim": "I work well in remote teams. I acted as the main frontend partner to product, backend and testing teams and cut implementation rework by 50%. At another company, I cut production crashes by 25%.",
  "failure": null,
  "documents": []
}
```

Web result: `cause: null`. The alert shows `reason.fallback`, the claim, and no list.

Then `POST /v1/applications/90090000-0000-4000-8000-000000000004/documents/generate` (`x-csrf-token`, no body). Response **`202`** (it was `500` before this release):

```json
{
  "id": "90090000-0000-4000-8000-000000000004",
  "jobPostingId": "10000000-0000-4000-8000-000000000904",
  "company": "Reddit",
  "roleTitle": "Frontend Engineer, Ads",
  "requisitionId": "R-9004",
  "applicationUrl": "https://boards.greenhouse.io/reddit/jobs/9004",
  "pastedDescription": false,
  "manualOnly": false,
  "state": "generating",
  "careerProfileVersion": 1,
  "blockedDocument": null,
  "blockedClaim": null,
  "failure": null,
  "coverLetterStatus": "not_submitted",
  "createdAt": "2026-11-01T08:00:00.000Z",
  "updatedAt": "2026-11-10T09:10:00.000Z",
  "detailsDeletedAt": null,
  "expiresOn": "2027-11-01",
  "override": null
}
```

### E5. An unknown cause from a newer api (list response)

Source: Gherkin `@ac-10.10` (line 919). Valid by the contract; this api never sends it.

Request: `GET /v1/applications`. Response `200` (summary fields shortened to the ones that matter):

```json
{
  "applications": [
    {
      "id": "90090000-0000-4000-8000-000000000005",
      "company": "Reddit",
      "roleTitle": "Frontend Engineer, Ads",
      "state": "documents_blocked",
      "blockedDocument": "cover_letter",
      "blockedClaim": "I built Zorvex dashboards.",
      "blockedClaimCause": "some_future_kind",
      "blockedClaimTerms": ["Zorvex"],
      "blockedClaimMoreTerms": 2,
      "submissionState": null,
      "submissionKind": null,
      "sampleState": null,
      "latestOutcome": null,
      "requestForAction": false
    },
    {
      "id": "90090000-0000-4000-8000-000000000006",
      "company": "Verdant Energy",
      "roleTitle": "Sustainability Consultant",
      "state": "documents_ready",
      "blockedDocument": null,
      "blockedClaim": null,
      "submissionState": null,
      "submissionKind": null,
      "sampleState": null,
      "latestOutcome": null,
      "requestForAction": false
    }
  ]
}
```

Web result: both rows parse and both are listed. The Reddit detail shows `reason.fallback` and the claim. It shows **no** list and **no** overflow line, even though terms and a count were sent, because L4 zeroes them for a null cause.

### Contract-only shapes (the api never sends these; tests use them)

| Shape | Must | Gherkin |
|---|---|---|
| The three keys present with value `null` | Parse; web = fallback, no list | `@ac-6.4` row "set to null" (line 452) |
| `not_confirmed` / `contact_detail` / `names_target` / `unknown_fact` with `blockedClaimTerms: ["led","Zorvex"]`, `blockedClaimMoreTerms: 3` | Parse; web shows the kind's reason, no list, no overflow | `@ac-1.11` (line 287) |
| `unsupported_terms`, `blockedClaimTerms: []`, `blockedClaimMoreTerms: 1` (the one term was over 120, OD-4) | Parse; reason, overflow line alone, claim | `@ac-1.6` (line 210) row 121 |
| `blockedClaimTerms` with 21 items, an empty string, or a 121-unit string | **Fail** to parse | Contract test |
| `blockedClaimMoreTerms: -1` or `1.5` | **Fail** | Contract test |
| `blockedClaimCause: "Unsupported"`, `""`, `"a-b"`, or 41 characters | **Fail** (regex) | Contract test |
| An unknown key such as `blockedClaimHardFail` | **Fail** (`.strict()`) | Contract test |

---

## Frontend MSW fixtures

The frontend builds against these. They mirror E1 to E5 exactly, and every body still goes through the fake's `respond(schema, …)`, which parses it with the contract schema.

### New file `apps/web/src/shared/testing/blocked-claim-fixtures.ts`

```ts
import type { ApplicationDetail } from "@eve/contracts"

import { readyApplication } from "./documents-api"

export const REDDIT_PARAGRAPH =
  "I work well in remote teams. I acted as the main frontend partner to product, backend and testing teams and cut implementation rework by 50%. At another company, I cut production crashes by 25%."
const ZETA = "abcdefghijklmnopqrstuvwxyz".split("").map((c) => `Zeta${c}word`)
export const ZETA_LINE = `I ${ZETA.join(" ")} daily.`

const reddit = { company: "Reddit", roleTitle: "Frontend Engineer, Ads", requisitionId: "R-9001", applicationUrl: "https://boards.greenhouse.io/reddit/jobs/9001" }
const blocked = (o: Partial<ApplicationDetail>): ApplicationDetail =>
  readyApplication({ ...reddit, state: "documents_blocked", careerProfileVersion: 1, documents: [], ...o })

/** E1: the owner's reproduction (Gherkin @ac-1.5). */
export const blockedReddit = (o: Partial<ApplicationDetail> = {}) =>
  blocked({ blockedDocument: "cover_letter", blockedClaim: REDDIT_PARAGRAPH, blockedClaimCause: "unsupported_terms", blockedClaimTerms: ["remote"], blockedClaimMoreTerms: 0, ...o })

/** E2: 26 located terms, 20 listed, 6 counted. */
export const blockedAtCap = (o: Partial<ApplicationDetail> = {}) =>
  blocked({ blockedDocument: "resume", blockedClaim: ZETA_LINE, blockedClaimCause: "unsupported_terms", blockedClaimTerms: ZETA.slice(0, 20), blockedClaimMoreTerms: 6, ...o })

/** E3: not_confirmed. The terms keys are absent, as the api sends them. */
export const blockedNotConfirmed = (o: Partial<ApplicationDetail> = {}) =>
  blocked({ blockedDocument: "cover_letter", blockedClaim: "I mentored 6 junior developers through the year.", blockedClaimCause: "not_confirmed", ...o })

/** E4: blocked before v1.30.0. None of the three keys. */
export const blockedBeforeRelease = (o: Partial<ApplicationDetail> = {}) =>
  blocked({ blockedDocument: "cover_letter", blockedClaim: REDDIT_PARAGRAPH, ...o })

/** E4 variant for @ac-6.4: the keys present as null (contract-valid; the api never sends it). */
export const blockedBeforeReleaseNulls = (o: Partial<ApplicationDetail> = {}) =>
  blockedBeforeRelease({ blockedClaimCause: null, blockedClaimTerms: null, blockedClaimMoreTerms: null, ...o })

/** E5: a cause this build does not know (newer api). */
export const blockedFutureCause = (o: Partial<ApplicationDetail> = {}) =>
  blocked({ blockedDocument: "cover_letter", blockedClaim: "I built Zorvex dashboards.", blockedClaimCause: "some_future_kind", blockedClaimTerms: ["Zorvex"], blockedClaimMoreTerms: 2, ...o })

/** L4 payload (@ac-1.11): a no-terms cause carrying terms. Valid by the contract; must render no list. */
export const blockedNoTermsKindWithTerms = (cause: "contact_detail" | "names_target" | "unknown_fact" | "not_confirmed") =>
  blocked({ blockedDocument: "cover_letter", blockedClaim: REDDIT_PARAGRAPH, blockedClaimCause: cause, blockedClaimTerms: ["led", "Zorvex"], blockedClaimMoreTerms: 3 })

/** OD-4: the only located term was over 120 units. Empty list, count 1. */
export const blockedOverLength = (o: Partial<ApplicationDetail> = {}) =>
  blocked({ blockedDocument: "resume", blockedClaim: 'I said "…" to the group.', blockedClaimCause: "unsupported_terms", blockedClaimTerms: [], blockedClaimMoreTerms: 1, ...o })
```

Each builder gets a fresh id from `readyApplication`. Pass `{ id }` to pin one.

### The two existing fixtures in `apps/web/src/shared/testing/documents-api.ts`

1. **`readyApplication` (`:108-131`).** Do not add default values for the three keys. A ready Application from the api has none of them, and a default `null` would test a shape the api never sends. The keys enter only through `overrides`, which already types them once the contract changes, as the builders above do. Add one line to its doc comment: "Blocked fixtures add `blockedClaimCause`, `blockedClaimTerms` and `blockedClaimMoreTerms` via overrides (see blocked-claim-fixtures.ts)."
2. **The generate handler (`:289`).** Today it runs `Object.assign(app, { state: "generating", documents: [], blockedDocument: null, blockedClaim: null, failure: null })`. `Object.assign` does not remove keys, so a blocked fixture would keep its cause and terms into `generating`, and then into `documents_ready` through `nextGeneration` (`:173`, which spreads `app`). The real api clears all five block fields in `startGenerating`. Add `blockedClaimCause: undefined, blockedClaimTerms: undefined, blockedClaimMoreTerms: undefined`. Use `undefined`, not `null`, so the JSON body leaves the keys out as the api does. `nextGeneration` (`:173`) then needs no edit.

Outside that file, the details-deletion fake in `apps/web/src/shared/testing/controls-api.ts:189` must also clear the three keys (and `blockedClaim`) in its `applicationDetailSchema.parse({ ...app, … })`. The api's `deleteDetailsLocked` nulls them, and `summaryOf` never sends a cause for a row whose details were deleted (AC 8.4).

---

## Storage the contract depends on (summary for DevOps and Security)

Migration `0039-blocked-claim-cause` (frozen, pure SQL, one transaction, DDL only, `recordSchemaMarker`). It adds nullable columns with no default and no backfill:

| Column | Type | Constraint |
|---|---|---|
| `blocked_claim_cause` | `text` | `application_blocked_claim_cause_check`: one of the 7 values |
| `blocked_claim_terms` | `text[]` | `application_blocked_claim_terms_bound`: at most 20, no null element |
| `blocked_claim_more_terms` | `integer` | `application_blocked_claim_more_terms_check`: `>= 0` |

Constraints across columns:
- `application_blocked_claim_terms_pair`: terms and count are both null or both set.
- `application_blocked_claim_terms_kind`: terms are set exactly for the three terms causes. It uses `coalesce(… , false)`, so a row with terms and no cause is refused.
- `application_blocked_claim_cause_blocked`: a cause only when `blocked_document is not null`.

`application_blocked_pair` (0005) is **unchanged**. Existing rows stay as they are, with a NULL cause, and show the fallback.

---

## Deploy order (required, architecture D5)

The web parses strictly, and a web bundle from before this epic rejects any response that carries one of the new keys. So:

1. **Publish the web bundle** that knows the three optional keys and has the 7 reason slots plus the fallback. Confirm it is live. QUESTION[devops] (non-blocking, carried over from the architecture): confirm where the web bundle is published and that it is live before step 3.
2. **`docker compose up migrate`** (applies 0039). An old api keeps working on the new schema, because boot refuses only a *missing* marker.
3. **`docker compose up -d api worker`**. Compose starts the api only after `migrate` completes. The worker does not read the columns.

Release note: "Reload open Eve tabs." A tab still on the old bundle fails to parse any Application newly blocked by the new api until it is reloaded. Because the api leaves null keys out, rows blocked before the release are unaffected.

Optional earlier hotfix (D4): the first backend commit is the Generate-again fix in its **two-column form**, clearing only `blocked_document` and `blocked_claim`. It does not depend on 0039, so it can ship alone before the epic. It is valid **only until the epic's api writes its first cause** (see Rollback).

No new env var, secret, service, port, volume, cron or outbound host.

## Rollback

Rollback is by image only: **the api first, then the web**. There is no `down` migration in production, and 0039 stays.

- An older api image boots on the 0039 schema, because the extra marker is ignored. It ignores the columns. Its `markBlocked` writes no cause, so new blocks show the fallback.
- An older image's `deleteDetailsLocked` still works. It keeps `blocked_document`, and the cause is coupled to `blocked_document`, not to `blocked_claim`.
- Rolling back to a **pre-epic** image brings back the Generate-again defect (`500`) for every blocked row.
- **Warning (architecture R2-9): the two-column hotfix image stops working once a cause is stored.** It clears `blocked_document` but not `blocked_claim_cause`. On every row the epic's api blocked, that UPDATE breaks `application_blocked_claim_cause_blocked` (`23514`), and Generate again answers `500` on exactly those rows. **After the epic has blocked any row, the rollback target is the epic's previous good image, never the hotfix image.**
- Roll the web back after the api. An older web against a rolled-back api is fine, because the older api never sends the keys. An older web against the epic's api is **not** fine (see the deploy order).
- A stale cause next to a newer paragraph cannot happen: every writer that sets or leaves `documents_blocked` writes or clears all five fields in one UPDATE, and the constraints refuse anything else.

---

## Security notes

- **No new endpoint, status code, error code, auth rule, RLS policy or grant.** The data is new: model-written terms, at the same sensitivity as `blocked_claim`, under the same RLS, deletion and expiry path.
- **Terms and the claim are untrusted model output.** They are stored raw and rendered only as React text nodes, each term in `<bdi>`. They are never put in `dangerouslySetInnerHTML`, Markdown, a URL, a class, a style, a `title` or an `aria-label`, and no `RegExp` is built from them. An accessible name that needs a term uses `aria-labelledby`. Gherkin `@ac-8.6` (line 653) includes a `<script>` paragraph and a Markdown-link paragraph.
- **The cause is never rendered as text.** It only selects a copy slot. The regex keeps it to 40 characters of `[a-z_]`.
- **Bounds:** 20 × 120 = 2,400 UTF-16 units per row at most. `locateTerms` is roughly linear in a line of at most 600 characters, with no model-derived `RegExp`, so there is no ReDoS surface.
- **Never logged or sent anywhere else.** No logger call, event field, metric, email, daily summary or analytics carries the cause, the terms or the count. `documents.hard_fail` stays counts only. A QA guard test restricts where the names appear:
  - column names only under `apps/api/src/db/`, `apps/api/src/documents/`, `apps/api/src/records/details-deletion.ts` and the 0039 file;
  - contract names only under `packages/contracts`, `apps/web/src/entities/application`, `components/application-record` and `pages/application-detail`.
  - **That allow-list must also include `apps/web/src/shared/testing/`** (the MSW fixtures above) **and test directories (`apps/api/test/`, `apps/web/src/app/__tests__/`)**, or the guard fails on the fixtures this contract requires.
- **Row access:** another Candidate's id is `404 not_found`, and an unauthenticated request is `401`. Neither response contains a term (Gherkin `@ac-8.5`, line 632).

## Contract tests (new `packages/contracts/src/blocked-claim.spec.ts`)

1. `blockedClaimCauseSchema.options` equals the 7 values, in the order of `BLOCKED_CLAIM_CAUSES`. `BLOCKED_CLAIM_TERMS_CAUSES` equals the 3 values.
2. `applicationSummarySchema` accepts: no keys; all three `null`; E1; E2; E3; E5's cause `"some_future_kind"`; the L4 payload; `[]` with a count of 1.
3. It rejects every "Fail" row in "Contract-only shapes", and still rejects an unknown key.
4. `applicationDetailSchema`, `applicationListItemSchema`, `createApplicationResponseSchema`, `submissionListRowSchema` and `sampleRowSchema` each accept E1's three keys on their embedded summary.
5. The existing specs (`override.spec.ts`, `pasted-description.spec.ts`, `retention.spec.ts`, `simplify-eve.spec.ts`) pass with no edit, because the keys are optional.

## Changelog row to append (EPIC-0001 `api-contract.md`)

| v1.30.0 | 2026-11-10 | EPIC-0009 blocked claim detail. `ApplicationSummary` (and so the detail, list item, create response, submission rows and sample rows) gains optional, nullable `blockedClaimCause` (a bounded string, today one of `unsupported_terms`, `number_order`, `no_fact`, `contact_detail`, `names_target`, `unknown_fact`, `not_confirmed`; clients treat any other value as unknown), `blockedClaimTerms` (at most 20 strings of 1 to 120 units, as written, only for the first three causes) and `blockedClaimMoreTerms` (integer ≥ 0, sent with the terms). The api leaves null keys out. New exports `BLOCKED_CLAIM_CAUSES`, `blockedClaimCauseSchema`, `BLOCKED_CLAIM_TERMS_CAUSES`, `BLOCKED_CLAIM_TERMS_LIMIT`, `BLOCKED_CLAIM_TERM_MAX`. `POST /v1/applications/{id}/documents/generate` from `documents_blocked` returns its documented `202` (it was a `500`). Migration 0039. Web deploys first. No new route, field on a request, status code or error code. |

---

## Gherkin responsibility map

File `gherkin/blocked-claim-detail.r1.feature` at `c05ce921afda`: 72 scenarios (outlines counted once). **Backend 31, Frontend 13, Both 27, Owner (manual) 1.**
- "Both" means the backend owns the stored values and the response body, and the frontend owns what the page does with them.
- "Backend" scenarios that mention the alert are covered by the stored cause and terms plus the frontend's slot-mapping tests (`@ac-8.7`).
- IDs are the line of the `Scenario` keyword.

| ID | Tags | Scenario | Owner | Handling |
|---|---|---|---|---|
| `:90` | happy ac-1.1 | Unsupported word blocks the cover letter; alert shows reason, term, paragraph | Both | api int: P15 block, E1-shaped body with `["Zorvex"]`, 0. Web: alert with label.one |
| `:102` | happy ac-1.2 | Terms shown as written, never internal form | Backend | `locateTerms` unit test per row; AC 1.2 property |
| `:122` | happy ac-1.3 | De-duplicated, first-appearance order | Both | Locator unit test; web renders the list in wire order |
| `:136` | boundary ac-1.4 | Only value unlocatable: reason + line, no list | Both | api stores `'{}'`/0 and sends `[]`/0; web shows no list for an empty array |
| `:157` | boundary ac-1.4 | Unlocatable value dropped, rest shown | Backend | Synthetic `describeBlock` unit test |
| `:165` | happy ac-1.5 | Owner's Reddit reproduction blocks on "remote" | Backend | api int with real headings (N6); E1 |
| `:178` | boundary ac-1.5 ac-7.1 | What the meaning check changes for the Reddit paragraph | Backend | Validator-level test, no validator edit |
| `:191` | boundary ac-1.6 | Up to 20 listed, rest counted | Both | Locator cap test (E2 adds 26); web overflow plural forms |
| `:210` | boundary ac-1.6 ac-10.12 | 120 listed; 121 left out but counted (OD-4) | Both | Locator: `[]` + 1. Web: overflow line alone |
| `:228` | happy ac-1.7 | Terms identifiable without colour, read in order | Frontend | Component and a11y test (list role, `aria-labelledby`, forced colours) |
| `:238` | happy ac-1.8 | `no_fact` shows terms as written | Both | api int P14; web label.other |
| `:253` | happy ac-1.9 | `unsupported_terms` message true for what the judge cannot lend | Both | api stores the kind and terms per row; web uses `reason.unsupportedTerms` |
| `:271` | sad ac-1.10 | Term-list labels are neutral | Frontend | Copy test plus design review |
| `:287` | boundary ac-1.11 | Only three terms kinds show a list, whatever the response holds | Frontend | `blockedNoTermsKindWithTerms`, `blockedBeforeRelease`, `blockedFutureCause` fixtures; L4 |
| `:309` | sad ac-2.1 | Number-order block recorded as `number_order` | Backend | api int P13 |
| `:317` | sad ac-2.2 | Number-order alert: own message, numbers as written | Both | Locator (dedupe `"2","2"`); web numbers.label one/other |
| `:333` | sad ac-2.3 | PRD's number-order example is P13 | Backend | Mapper and locator unit test |
| `:345` | sad ac-3.1 | Contact details → `contact_detail`, no list | Both | api: terms NULL, keys absent. Web: no list |
| `:362` | sad ac-3.2 | Contact-detail message is about contact details | Frontend | Copy review |
| `:374` | sad ac-4.1 | Naming employer or role → `names_target`, no list | Both | api int P3; web no list |
| `:391` | sad ac-4.2 | Target-name message identical for employer or role | Frontend | Copy and render test (no company or role props) |
| `:404` | sad ac-5.1 | Draft fact → `unknown_fact`, no list | Both | api int P2; web no list |
| `:416` | sad ac-5.2 | Unknown-fact message wording | Frontend | Copy review |
| `:427` | boundary ac-6.1 | Pre-release row with paragraph: fallback + paragraph | Both | api: seeded NULL-cause row → keys absent (E4). Web: fallback |
| `:436` | boundary ac-6.2 | Pre-release row, no paragraph: fallback alone | Frontend | `blockedBeforeRelease({ blockedClaim: null, blockedDocument: "resume" })` |
| `:444` | boundary ac-6.3 | Migration leaves pre-release rows unchanged | Backend | 0039 migration int test (no backfill) |
| `:452` | boundary ac-6.4 | Absent and null treated the same | Both | Contract spec (null accepted); web `blockedBeforeRelease` / `…Nulls` |
| `:466` | boundary ac-6.5 | Web and api from either side work in deploy order | Both | Web against E4 (old api shape) and E1 (new); DevOps deploy order |
| `:480` | boundary ac-6.6 | Old rows from any path render the fallback | Both | api: NULL cause → keys absent. Web: fallback per seeded claim |
| `:501` | happy ac-7.1 ac-7.4 ac-7.6 | Path census P1 to P15 | Backend | `blocked-claim.spec.ts` census plus the return-site count |
| `:529` | happy ac-7.2 | Check order unchanged on multiple failures | Backend | Validator-level test |
| `:543` | happy ac-7.2 | Word lists and thresholds byte-identical | Backend | Diff guard: `document-claims.ts` untouched, `claim-check.ts` refactor only |
| `:549` | happy ac-7.3 | Existing validator suites pass unedited | Backend | Existing suites |
| `:556` | sad ac-7.5 | Stops at first failing paragraph, no file, no download | Backend | api int; the existing web "no download" test stays |
| `:564` | sad ac-7.5 | Unjudged-only letter after failed judge → provider error | Backend | api int: `documents_failed`, no cause |
| `:572` | happy ac-7.7 | Shared checkLine functions unchanged; hard-fail log counts only | Backend | Fixture equality; log assertion |
| `:583` | happy ac-8.1 | New block replaces paragraph, kind, terms, count | Both | api int: A→B, terms keys absent. Web: no "Zorvex" |
| `:594` | boundary ac-8.1 | Storage refuses terms for a no-terms kind | Backend | Repository int: `23514` `application_blocked_claim_terms_kind` |
| `:601` | happy ac-8.2 | After Generate again, no old reason or terms in any later state | Both | api int (3 outcomes); web: generate handler clears keys (fixture edit 2) |
| `:616` | happy ac-8.3 | New fields separate from submission-block fields | Backend | Repository int; name check |
| `:624` | happy ac-8.4 | Details deletion clears kind, terms, count | Backend | `deleteDetailsLocked` int; detail has no keys. The web fake is in `controls-api.ts:189` |
| `:632` | permission ac-8.5 | Only the owner reads kind and terms | Backend | Cross-Candidate 404, 401, RLS query |
| `:645` | permission ac-8.5 | Kept out of logs, emails, summary, analytics | Backend | Log capture and summary build; name-guard test |
| `:653` | sad ac-8.6 | Model output shown as plain text | Both | api stores raw (P4 for `<…>`, N5). Web: text nodes and `<bdi>`, no elements |
| `:671` | happy ac-8.7 | Each kind uses its copy slots | Frontend | Render test per cause, with the fixtures |
| `:691` | happy ac-8.7 | C-DOC-7 badge unchanged | Frontend | Existing badge test |
| `:699` | sad ac-8.8 ac-5.3 | EPIC-0001 unsourced-claim examples: kind and terms | Backend | Mapper and locator test with real headings |
| `:722` | boundary ac-8.9 | Stored kind accepts exactly 7 values and null | Backend | Repository int per value; `fallback` refused |
| `:742` | boundary ac-8.10 | No row outside `documents_blocked` carries a kind or terms | Backend | api int plus `application_blocked_claim_cause_blocked` refusal |
| `:752` | manual ac-8.11 | Each message checked against its truth rules | Frontend | Design review plus render test per path fixture |
| `:782` | sad ac-9.1 | P11 and P12 → `not_confirmed` | Backend | Census rows; terms NULL |
| `:798` | sad ac-9.2 | Not-confirmed alert: message + paragraph | Both | api int P11 (E3 shape); web `reason.notConfirmed` |
| `:808` | sad ac-9.3 | Not-confirmed never shows a list, even with scope verbs | Both | api: P12 terms NULL, keys absent. Web: no list |
| `:820` | sad ac-9.4 | Not-confirmed message forbidden phrases | Frontend | Copy test |
| `:828` | sad ac-9.5 | Four not-confirmed cases | Backend | Validator plus mapper test |
| `:841` | sad ac-9.6 | Not-confirmed: no extra action, no promise | Frontend | Render test (no control inside the alert) plus review |
| `:856` | happy ac-10.1 ac-10.9 ac-1.1 | Every folded rule → one message, list where found | Both | Mapper and locator per path; web one slot |
| `:883` | boundary ac-10.11 | Gap keyword shown only when found as written | Both | Locator literal match; web list or no list |
| `:899` | boundary ac-10.12 | Quotation shown as one item, not split | Both | Locator keeps the span whole; web renders one `<li>` |
| `:910` | sad ac-10.10 | Unknown hard-fail stores no kind, shows fallback | Both | **A-2**: `describeBlock` returns a null cause, block still written. Web: fallback |
| `:919` | sad ac-10.10 | Web shows fallback for an unknown kind value | Both | Contract spec accepts `"some_future_kind"`; web `blockedFutureCause` in list and detail (E5) |
| `:934` | happy ac-11.1 | Generate again from blocked starts a generation | Both | api: 202 (was 500). Web: generating state |
| `:942` | happy ac-11.2 | The generation after Generate again ends like any other | Backend | api int, 4 outcomes |
| `:957` | boundary ac-11.3 | Block fields cleared in the same UPDATE | Backend | Repository int: one `.set` |
| `:964` | boundary ac-11.3 | A refused start changes nothing | Both | api: deleted details / no contact name. Web: network failure keeps the alert |
| `:980` | happy ac-11.4 | Pre-fix blocked row recovers with no repair | Backend | api int: seeded NULL-cause row → 202 → ready (E4) |
| `:989` | manual ac-11.4 | Owner acceptance on the local stack | Owner (manual) | The owner presses Generate again on their own Application; no agent starts it |
| `:997` | boundary ac-11.5 | `application_blocked_pair` unchanged, still rejects | Backend | Repository int |
| `:1009` | boundary ac-11.5 | Every other writer satisfies the constraint | Backend | Existing writer tests; no migration touches the pair |
| `:1015` | sad ac-11.6 | Existing start conditions still apply | Backend | api int per condition |
| `:1029` | sad ac-11.7 | Second start returns the current summary | Backend | api int: one generation |
| `:1036` | happy ac-11.8 | Generate again control unchanged; generating state, no alert | Frontend | Web test against E1 then the 202 shape from E4 (real-api shape, not only the fake) |

The backend also owns one test outside the Gherkin: the mapper unit test `unsupported_claim` + `hardFail: "names_target"` → `names_target`, terms null (A-4, OD-5).

---

## Backend risks

1. **A-2 is easy to miss.** Architecture D2's `assertNever` throws at run time. If `describeBlock` lets it escape, the generation task's `.catch` turns the block into `markFailed("provider_error")`, and `@ac-10.10` (line 910) fails.
2. **An out-of-bound term breaks the whole list.** See rule 2 under the schema additions.
3. **The hotfix image as a rollback target** (R2-9). See Rollback.
4. **Real headings.** The Gherkin's [V] runs used each fact's own text. The service passes `text. heading` (`factsOf`, `documents.service.ts:572`). Backend int tests must confirm E1 and the census with real headings (N6).
5. **Resume summary repair (N3).** In the real flow, a failing `unsupported_claim` resume summary line is dropped by `fallBackToFactWording`. End-to-end fixtures use a one-paragraph cover letter, or resume lines that fail `no_fact`, `contact_detail` or `unknown_fact`.

## TL;DR for downstream agents

- **Version:** v1.30.0 (D19 renumbering at merge). The change is additive to `applicationSummarySchema`, which stays `.strict()`.
- **Fields:** `blockedClaimCause?: string | null` (`/^[a-z][a-z_]{0,39}$/`), `blockedClaimTerms?: string[] | null` (≤ 20 items, each 1 to 120 units), `blockedClaimMoreTerms?: int ≥ 0 | null`. The api leaves null keys out.
- **Causes:** `unsupported_terms`, `number_order`, `no_fact` (terms causes) and `contact_detail`, `names_target`, `unknown_fact`, `not_confirmed` (no terms keys). Null, absent or unknown means fallback, never a parse error.
- **Count (OD-4):** `moreTerms` = terms over 120 + terms past 20.
- **Call sites:** `documents.ts`, the `application-board.ts` comment, migration 0039 plus schema, markers and index, the new `blocked-claim.ts`, `claim-check.writtenClaims`, `markBlocked`/`startGenerating`/`recordDocuments`, `deleteDetailsLocked`, `summaryOf`, the service call at `:437`, web `toApplication` and `Application.blocked`.
- **Frontend:** narrow with `safeParse` and never render the raw cause. Show a list only for a terms cause with ≥ 1 term, and the overflow only when `moreTerms > 0` (even with an empty list). Use the `blocked-claim-fixtures.ts` builders. The generate fake must set the three keys to `undefined`; the deletion fake must clear them.
- **DevOps:** web → `migrate` (0039) → api and worker. Release note "reload open Eve tabs". Roll back by image, api then web, with no `down`. Never roll back to the two-column hotfix image once a cause is stored.
- **Security:** terms are untrusted model output: text nodes in `<bdi>`, no `RegExp`, never logged or emailed. RLS is unchanged, and there is no new endpoint, status code or auth rule. Widen the name-guard allow-list to `shared/testing` and the test directories.
