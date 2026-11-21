# FEAT-0017 API contract handoff: Job added skills

r1: SEC-001 amends A-11; supersedes api-contract.md.

Task: `contract`. Author: Backend Engineer, contract mode (advisor tier, `claude-opus-5-5`). Branch `feat-0017/job-added-skills`, HEAD `3d59af73` (shared checkout). Contract version: **v1.32.0** (renumber at merge if another bump lands first).

Inputs (sha256, first 12):
- `run-brief.md` `e626d5ddc867` (OD-1 to OD-19, binding over everything below);
- `architecture.md` `ca49c04e5750` (binding except where an amendment below says otherwise);
- `prd.r1.md` `142083fa4555`;
- `design-spec.r1.md` `cc8592169b55`;
- `gherkin/` (7 files, 323 scenarios);
- `packages/contracts/src/` at HEAD (`documents.ts`, `override.ts`, `submission.ts`, `errors.ts`, `career-profile.ts`, `discovery.ts`, `index.ts`).

No product code, test, migration or contract file was changed by this pass, and no test was run.

This document is self-contained. Backend implementation, Frontend, DevOps, Security and QA build against it without reading the architecture.

## What changes, in one paragraph

A new contract file `added-facts.ts` defines the **Added facts view** (`AddedFactsView`) and four write routes under `/v1/applications/{id}/added-facts`: add one or more facts (ticks or a sentence), edit or upgrade one fact, remove one fact, and confirm-and-queue a lifted Application ("Submit with your added skills"). A read route returns the same view, and `ApplicationDetail` embeds it as `addedFacts` so the page needs one fetch. Every write carries `expectedVersion`, the Application's added-facts counter; a mismatch is `409 added_facts_conflict`. `TailoredDocument` gains `addedFactsUsed` (the added facts that document cited, as they were at generation). The blocked-claim causes gain `skill_only_in_bullet` and `added_fact_hedge`. Queue drop details gain `documents_stale` and `added_facts_unconfirmed`. Eight error codes are added. Everything is behind `ADDED_FACTS_ENABLED`: with it off, the new routes answer `404 not_found`, the new response keys are absent, and the existing routes behave as at v1.31.0 except for the stale check that r1 keeps (A-11): with the flag off, `queue`, `sample`, `sample/approve`, `requeueAtsHeld` and the submit-time check still refuse a document whose `added_facts_version` differs from the Application's counter while its `cited` list is non-empty.

## Amendments to architecture.md applied here (binding)

| # | Architecture says | This contract says | Authority |
|---|---|---|---|
| A-1 | Flag off: endpoints answer `feature_not_available`. | That code does not exist (`feature_not_yet_available` is a 409 with a different meaning). Flag off: every new route answers **`404 not_found`**, checked in an `onRequest` hook before body parsing (the `outreach-path-gate.ts` pattern), so a malformed body cannot reveal the route. | Orchestrator brief; no-existence-oracle rule. **BLOCKER[architect]** (confirm; default applied). |
| A-2 | Limits: "10 one-liners, 40 total". | **10 one-liners and 40 skill-only**, counted separately (at most 50 facts). | OD-11 ("skill-only ticks… safety ceiling 40"); design `C-AF-52`; gherkin tick `:324`, `:330`. OD binds over architecture. |
| A-3 | Frozen set: `submission_state` null, `queued`, `blocked` or `not_submitted` is editable. | `blocked` **after the submit click** (`submit_clicked_at` not null) is Frozen (`frozenReason: "submitted"`). `blocked` before the click stays Editable. | OD-19 accepts the Spec Writer's AC 4.3 reading; gherkin lifecycle `:155` row 5. |
| A-4 | `submit_claimed` and `submitting` are listed as Frozen. | They are **busy** (`busyReason: "submitting"`), not Frozen: `editable` is false either way, only the reason and the error code differ. A submit that ends `uncertain` or `confirmed` then reports Frozen. | PRD 4.4 ("generating or submitting… the page says to wait"); gherkin lifecycle `:211`. Not covered by OD-19. **BLOCKER[architect]** (default applied). |
| A-5 | One code `added_facts_frozen` for every non-editable state. | A second code **`added_facts_busy`** (409) for `busyReason` not null. | Design `error.busy` vs `error.frozen` (`C-AF-59`), `C-AF-35`. **BLOCKER[architect]** (default applied). |
| A-6 | "Every mutation nulls the confirmation." | `added_facts_confirmed_version` and `added_facts_confirmed_at` are **kept** on mutation. A confirmation counts only when `added_facts_confirmed_version = added_facts_version`, which is what every gate already compares, so gating is unchanged. Keeping the old value is how the view reports `voided` (`C-AF-68`), including after a regeneration. Details deletion still nulls both. | Design blueprint 6 "voided" state; brief "confirmation states (required, confirmed, voided, stale)". **BLOCKER[architect]** (confirm; default applied). |
| A-7 | `role_label text` snapshot "title, employer, period". | The wire carries the role as `{ title, employer, period }` so the web can build "{title} at {employer}" (`C-AF-24`) without parsing. Store the snapshot as `role_snapshot jsonb not null` for one-liners (`{title, employer, period}`), in place of `role_label`; the check constraint uses it the same way. | Design `C-AF-24`, `C-AF-46` role options "{title} at {employer}". **BLOCKER[architect]** (column shape; default applied). |
| A-8 | `added_fact_hedge` maps to cause `unsupported_terms`, term shown. | It maps to its **own** cause `added_fact_hedge`, with no terms. Otherwise the blocked alert would offer "Add a fact about familiar with" (the action is keyed on `unsupported_terms`). The cause check is widened to nine values in 0042. | Design blueprint 4. **BLOCKER[architect]** (confirm; default applied), **BLOCKER[copywriter]** (cause cards). |
| A-9 | Field codes include `unknown_term`. | Not used. A `term` that is not a live gap term is `term_not_a_gap` in every case. A new field code `invalid_characters` covers the control, bidi and default-ignorable rule the architecture lists without a code. | Architecture text rules; one code per Candidate-visible message. **BLOCKER[architect]** (default applied). |
| A-10 | `postingGaps[]` "per tickable alternative". | `postingGaps` is `{ available, terms }`: `available` false when there is no ATS result (OD-14, AC 1.5), so the web can pick `C-AF-21` over `C-AF-20`. | Design `C-AF-20`, `C-AF-21`. **BLOCKER[architect]** (default applied). |
| A-11 | Confirm and the lift basis need the flag implicitly. | Pinned (r1, SEC-001): with the flag off, the lift basis and the confirmation requirement are off, and generation records `added_facts_version = 0` and an empty `cited` snapshot. The stale check is NOT removed: `queue()`, `sample`, `sample/approve`, `requeueAtsHeld` and the submit-time check (`dropDetail`) still refuse documents whose `added_facts_version` differs from the Application's counter AND whose resume or cover-letter `cited` list is non-empty (union of both), with drop detail / error `documents_stale`. With the flag on, the full counter check applies (any counter mismatch is stale). Regenerating with the flag off records counter 0 and empty `cited`, so it passes. AC 10.1 holds because `cited` is always empty if the flag was never on. | Architecture deploy and rollback section; flag-off rollback is not total (stale check kept); SEC-001. |

Settled by owner decisions and applied (not amendments): OD-16 sample marker "Added skills used" from `addedFactsCited` (no "strong only with added facts" flag); OD-17 the confirm tap is the queue tap; OD-18 added-fact text only in the Confirmed Submission email; OD-19 PRD 6.2's "skills fact cannot later be cited by a bullet" clause dropped, one-word skill-only term backs a multi-word requirement that contains it, one-liner cover by stem-overlap.

---

## Base URL

Unchanged. Local api `http://127.0.0.1:3000` through the Vite dev proxy; production is the dashboard's own origin. Every path is under `/v1`.

## Authentication and authorization

Unchanged mechanism: global `AuthGuard`, session cookie on every route, `x-csrf-token` on every non-GET method (`POST`, `PATCH`, `DELETE`; `auth.guard.ts` `SAFE_METHODS`). There is one role, the Candidate, and every route acts only on the session Candidate's own Application.

- Row access: FORCE RLS. New table `application_added_fact` gets the `_candidate` policy (copied from 0040). Every statement also names `candidate_id`.
- An Application id or fact id that is unknown, malformed, another Candidate's, or (for a fact id) on another Application of the same Candidate answers `404 not_found`. Nothing distinguishes these.
- No Operator path. No public route. `Public routes changed: no`.

| Who | `GET …/added-facts` | `POST`, `PATCH`, `DELETE …/added-facts…` | `POST …/added-facts/confirm` |
|---|---|---|---|
| Unauthenticated | 401 | 401 | 401 |
| Candidate, own Application, flag on | 200 | Allowed while Editable (409 otherwise) | Allowed when lifted, fresh and Editable |
| Candidate, another Candidate's Application | 404 | 404 | 404 |
| Anyone, flag off | 404 (after 401/403) | 404 (after 401/403) | 404 (after 401/403) |

| Failure | Status | `code` | `message` |
|---|---|---|---|
| No session cookie | 401 | `unauthenticated` | `Sign in to continue.` |
| Cookie but no live session | 401 | `session_expired` | `Your session ended. Sign in with Google again to continue where you left off.` |
| Non-GET without a valid CSRF token | 403 | `csrf_invalid` | `The request is missing a valid CSRF token.` |

## Order of checks (first failure wins; all five new routes)

| # | Check | Failure |
|---|---|---|
| 1 | Session | 401 `unauthenticated` or `session_expired` |
| 2 | CSRF (non-GET) | 403 `csrf_invalid` |
| 3 | `ADDED_FACTS_ENABLED` is `1` | 404 `not_found` |
| 4 | Path: `:id` (and `:factId`) are UUIDs | 404 `not_found` |
| 5 | Application exists for this Candidate (read, no lock) | 404 `not_found` |
| 6 | Body or query: content type, size, JSON, strict schema | 415 `unsupported_media_type`, 413 `payload_too_large`, 400 `bad_request` |
| 7 | Handler opens a transaction and locks the Application row `FOR UPDATE`. Application gone (deleted meanwhile) | 404 `not_found` |
| 8 | Frozen (`frozenReason` not null) | 409 `added_facts_frozen` |
| 9 | Busy (`busyReason` not null) | 409 `added_facts_busy` |
| 10 | `expectedVersion` equals `added_facts_version` | 409 `added_facts_conflict` |
| 11 | `PATCH`/`DELETE`: `:factId` is a fact of this Application | 404 `not_found` |
| 12 | Field rules (every item, every field; all problems reported at once) | 422 `added_facts_invalid` with `fieldErrors` |
| 13 | Limits, counted under the lock after applying the request | 422 `added_facts_limit` with `fieldErrors` |
| 14 | Write, `added_facts_version + 1`, match audit, queue drop | 200 |

Steps 3 to 5 run in an `onRequest` hook before any body parser (`outreach-path-gate.ts` pattern), so no 400, 413 or 415 can come before a 404. The hook is a transport check; step 7 is the authority. `GET` stops after step 5 and returns the view. `confirm` replaces steps 10 to 13 with its own list (see that endpoint). Field rules (12) read no other Candidate's data, so their order relative to the version check leaks nothing.

## Common response envelope

None. A success body is the resource itself. Every new route sends `cache-control: no-store`.

## Error format

Unchanged envelope `apiErrorResponseSchema` (strict). `message` is fixed text for the `code` and never echoes a submitted value, a term or a fact text. **The web never renders `message` for these codes**: it maps `code` (and `fieldErrors[].problem`) to the copy deck's `C-AF-*` slots. The messages below are therefore final now and independent of the copy deck.

| `code` | HTTP | `message` (exact) | Routes |
|---|---|---|---|
| `not_found` | 404 | `Not found.` | all (flag off, unknown or foreign id, unknown fact) |
| `bad_request` | 400 | `The request is not valid.` | writes (schema) |
| `added_facts_frozen` | 409 | `This Application was sent or closed, so its added facts can't change. Nothing changed.` | POST, PATCH, DELETE, confirm |
| `added_facts_busy` | 409 | `Eve is writing or submitting this Application's documents. Wait until that finishes, then try again. Nothing changed.` | POST, PATCH, DELETE, confirm |
| `added_facts_conflict` | 409 | `The added facts changed in another tab or request. Reload the list and try again. Nothing changed.` | POST, PATCH, DELETE, confirm |
| `added_facts_invalid` | 422 | `Check the highlighted fields. Nothing was saved.` | POST, PATCH |
| `added_facts_limit` | 422 | `That would pass the limit of added facts for this Application. Nothing was saved.` | POST, PATCH |
| `added_facts_not_lifted` | 409 | `This Application's Match isn't strong with your added facts, so there's nothing to confirm. Nothing changed.` | confirm |
| `added_facts_confirmation_required` | 409 | `Confirm "Submit with your added skills" on the Application page first. Nothing changed.` | `POST /v1/applications/{id}/queue` |
| `documents_stale` | 409 | `Your added facts changed after these documents were written. Generate them again first. Nothing changed.` | confirm, `…/queue`, `…/sample`, `…/sample/approve` |
| `application_state_conflict` | 409 | `This Application can't do that in its current state.` (existing) | confirm (no documents, or a state `queue()` refuses) |
| `manual_application_only` | 409 | existing text | confirm |
| `automation_incomplete_not_requeueable` | 409 | existing text | confirm |

No `Retry-After`, no `currentVersion` (it is positive-only and the counter starts at 0): after any 409 the web refetches `GET …/added-facts`.

### Field errors (`added_facts_invalid`, `added_facts_limit`)

A new member of the `fieldErrors` union. The required `source` literal makes it distinguishable from the four existing strict members (none of which accepts a `source` key).

```ts
export const addedFactFieldSchema = z.enum(["term", "text", "roleSectionId", "affirmed", "items"])
export const addedFactProblemSchema = z.enum([
  "affirmation_required", // affirmed missing or false (AC 3.2)
  "empty", // text empty after trim
  "too_long", // text over 300 code points after trim
  "invalid_characters", // control, bidi-control or default-ignorable code point
  "contact_detail", // email, phone or URL (containsContactDetail, with the Candidate's header)
  "aspiration_text", // ASPIRATION_PHRASES hit (AC 3.3)
  "term_not_named", // one-liner tied to a term does not name it (AC 2.3, OD-13)
  "term_not_a_gap", // term not in the live gap list, or no ATS result (AC 1.2, 1.5)
  "duplicate", // text equals an existing added fact or another item in this request, case-insensitive after trim (AC 1.9, 2.5)
  "role_required", // one-liner without roleSectionId
  "role_unknown", // roleSectionId is not an experience section of the version in use
  "no_experience_role", // the version in use has no experience section, or there is no approved version (AC 2.4, 6.8)
  "one_liner_limit", // more than 10 one-liners after the request (added_facts_limit only)
  "skill_only_limit", // more than 40 skill-only facts after the request (added_facts_limit only)
])
export const addedFactFieldErrorSchema = z
  .object({
    source: z.literal("added_facts"),
    field: addedFactFieldSchema,
    /** 1-based position in `items` (POST); null for PATCH and for the limit problems. */
    position: z.int().positive().nullable(),
    problem: addedFactProblemSchema,
  })
  .strict()
```

Rules:
- `added_facts_invalid` carries one or more field errors, every problem in every item, at most one problem per (position, field), in the priority order of the list above. `added_facts_limit` carries exactly one, `field: "items"`, `position: null`, problem `one_liner_limit` or `skill_only_limit` (one-liner first when both).
- Field errors never echo values. `term_not_named` gives no term; the web knows which term the form was for.
- Validation is **all or nothing**: a request with any field error or limit stores nothing (gherkin tick `:123`, `:337`).
- Copy mapping (Copywriter final): `empty` `C-AF-50`; `term_not_a_gap` `C-AF-51`; `skill_only_limit` `C-AF-52`; `aspiration_text` `C-AF-53`; `term_not_named` `C-AF-54`; `one_liner_limit` `C-AF-55`; `too_long` `C-AF-56`; `contact_detail` `error.contact`; `duplicate` `error.duplicate`; `role_required` and `role_unknown` `error.role`; `affirmation_required` `error.affirm`; `no_experience_role` `C-AF-43`; `invalid_characters` needs a slot (BLOCKER[copywriter]); `added_facts_frozen` `error.frozen`; `added_facts_busy` `error.busy`; `not_found` on a fact `error.gone`; `added_facts_conflict` `C-AF-57`; network and 5xx `C-AF-58`.

`errors.ts`: the envelope's `fieldErrors` union gains `addedFactFieldErrorSchema`; its doc comment gains "v1.32.0: also on `added_facts_invalid` and `added_facts_limit`, with the `addedFactFieldErrorSchema` shape".

---

## Data shapes (`packages/contracts/src/added-facts.ts`, new)

```ts
import { z } from "zod"

/** v1.32.0 (FEAT-0017): Application-scoped added facts. All routes 404 unless ADDED_FACTS_ENABLED=1. */
export const applicationAddedFactsPath = (id: string) => `/v1/applications/${id}/added-facts`
export const applicationAddedFactPath = (id: string, factId: string) => `/v1/applications/${id}/added-facts/${factId}`
export const applicationAddedFactsConfirmPath = (id: string) => `/v1/applications/${id}/added-facts/confirm`

export const ADDED_FACT_LIMITS = { oneLiner: 10, skillOnly: 40, textMax: 300, perRequest: 40 } as const
/** Accepted on the wire so a long paste is refused as `too_long` (422) with the form kept, not as a 400. */
export const ADDED_FACT_TEXT_WIRE_MAX = 5000
export const ADDED_FACT_TERM_WIRE_MAX = 200

export const addedFactKindSchema = z.enum(["skill_only", "one_liner"])
export type AddedFactKind = z.infer<typeof addedFactKindSchema>

/** A role as the Candidate sees it: an `experience` section of a Career Profile version. */
export const addedFactRoleSchema = z
  .object({ title: z.string(), employer: z.string().nullable(), period: z.string().nullable() })
  .strict()

/** One dropdown option: an experience section of the Career Profile version in use, in profile order. */
export const addedFactRoleOptionSchema = addedFactRoleSchema.extend({ sectionId: z.string().min(1) }).strict()

export const addedFactSchema = z
  .object({
    /** The row UUID. Stable across a skill-only to one-liner upgrade. Never an `added:s:`/`added:o:` string. */
    id: z.uuid(),
    kind: addedFactKindSchema,
    /** Skill-only: the gap term as the posting words it. One-liner: the sentence, trimmed. Plain text; render escaped. */
    text: z.string().min(1).max(ADDED_FACT_LIMITS.textMax * 2),
    /** The gap term this fact answers; null for free entry. Kept when a skill-only fact is upgraded. */
    term: z.string().min(1).nullable(),
    /** Null for skill-only. For a one-liner: the role snapshot taken when it was picked. */
    role: addedFactRoleSchema
      .extend({
        sectionId: z.string().min(1),
        /** False when that section is not an experience section of the version in use: not citable, "pick another role". */
        inProfileVersion: z.boolean(),
      })
      .strict()
      .nullable(),
    saveToProfile: z.boolean(),
    /**
     * Where the draft copy is now, derived at read from `profile_draft_version`:
     * `draft` while that version is the draft; `approved` once it was approved (also when later replaced).
     * Null: not saved to the profile (box not ticked, or the save outcome was not `saved_to_draft`, or the draft was discarded).
     */
    profile: z.object({ status: z.enum(["draft", "approved"]), version: z.int().positive() }).strict().nullable(),
    /** True when the current resume or cover letter cites this fact (current documents only). */
    usedInDocuments: z.boolean(),
    affirmedAt: z.iso.datetime({ offset: true }),
    createdAt: z.iso.datetime({ offset: true }),
    updatedAt: z.iso.datetime({ offset: true }),
  })
  .strict()
  .refine((f) => (f.kind === "skill_only" ? f.role === null && f.term !== null : f.role !== null), {
    message: "skill_only has a term and no role; one_liner has a role",
  })
export type AddedFact = z.infer<typeof addedFactSchema>

/** An added fact as a document cited it, frozen at generation (PRD 5.10). Text is as it was then. */
export const addedFactUsedSchema = z
  .object({
    id: z.uuid(),
    kind: addedFactKindSchema,
    text: z.string().min(1),
    role: addedFactRoleSchema.nullable(),
  })
  .strict()
export type AddedFactUsed = z.infer<typeof addedFactUsedSchema>

const matchNumbersSchema = z
  .object({
    covered: z.int().nonnegative(),
    total: z.int().nonnegative(),
    unmetMandatory: z.int().nonnegative(),
    verdict: z.enum(["strong", "weak"]),
  })
  .strict()

export const applicationMatchSchema = z
  .object({
    careerProfileVersion: z.int().positive(),
    /** The Candidate's current minimum core Match, whole percent. */
    thresholdPercent: z.int().min(1).max(100),
    /** "Match with your Career Profile: {covered}/{total}". Same function as `withAdded`, with no added facts. */
    posting: matchNumbersSchema,
    /** "With the facts you added: {covered}/{total}". Equals `posting` when no fact covers anything. */
    withAdded: matchNumbersSchema,
    /**
     * True only when: the posting is skipped for `weak_core_match` or `uncovered_mandatory_prerequisite`
     * with no violated rule, `withAdded.verdict` is strong, the technology criterion still ranks it, and the
     * Application is not manual-only. Never true for a ranked posting.
     */
    lifted: z.boolean(),
    /** Requirements covered by an added fact and not by the profile, in posting order. */
    covers: z.array(
      z
        .object({
          group: z.enum(["core", "mandatory"]),
          requirement: z.string(),
          factId: z.uuid(),
          /** `skill_only` shows the `C-AF-82` marker. */
          kind: addedFactKindSchema,
        })
        .strict(),
    ),
  })
  .strict()
export type ApplicationMatch = z.infer<typeof applicationMatchSchema>

export const addedFactsFrozenReasonSchema = z.enum([
  "submitted", // submission confirmed, or blocked after the submit click
  "uncertain", // Uncertain Submission (re-opens on "not submitted")
  "manual", // marked manually completed
  "sample_approved", // Activation Gate sample approved, before or after its job ran
  "declined", // same-company review declined
  "details_deleted", // minimal record
])
export const addedFactsBusyReasonSchema = z.enum(["generating", "submitting"])

export const addedFactsConfirmationSchema = z
  .object({
    /**
     * not_required: `match.lifted` is false (or no match).
     * needs_documents: lifted, but there are no current documents (state not `documents_ready`).
     * stale: lifted, documents exist, `documentsStale` is true. Button aria-disabled, `C-AF-67`.
     * required: lifted, documents fresh, not confirmed for this set (or confirmed but taken out of the queue).
     * confirmed: lifted, confirmed for the current counter, and `submission.state` is `queued` or later.
     */
    state: z.enum(["not_required", "needs_documents", "stale", "required", "confirmed"]),
    /** True when an earlier confirmation exists for an older counter and state is not `confirmed` (`C-AF-68`). */
    voided: z.boolean(),
    /** Set only with state `confirmed`. */
    confirmedAt: z.iso.datetime({ offset: true }).nullable(),
  })
  .strict()

export const addedFactsViewSchema = z
  .object({
    /** The Application's added-facts counter. Send it back as `expectedVersion`. Starts at 0. */
    version: z.int().nonnegative(),
    /** Exactly `frozenReason === null && busyReason === null`. The web never derives it. */
    editable: z.boolean(),
    frozenReason: addedFactsFrozenReasonSchema.nullable(),
    busyReason: addedFactsBusyReasonSchema.nullable(),
    /** The Career Profile version whose roles are offered: the documents' version if any, else the approved one. Null: none approved. */
    profileVersion: z.int().positive().nullable(),
    /** Experience sections of `profileVersion`, in profile order. Empty: one-liners unavailable (`C-AF-43`). */
    roles: z.array(addedFactRoleOptionSchema),
    /** Newest first by `createdAt`. */
    facts: z.array(addedFactSchema).max(ADDED_FACT_LIMITS.oneLiner + ADDED_FACT_LIMITS.skillOnly),
    counts: z.object({ oneLiner: z.int().nonnegative(), skillOnly: z.int().nonnegative() }).strict(),
    limits: z
      .object({
        oneLiner: z.literal(ADDED_FACT_LIMITS.oneLiner),
        skillOnly: z.literal(ADDED_FACT_LIMITS.skillOnly),
        textMax: z.literal(ADDED_FACT_LIMITS.textMax),
      })
      .strict(),
    /**
     * Tickable terms: the current resume's stored `ats.gaps`, minus terms an added fact already closes, in stored order.
     * `available` false: no current resume ATS result (no documents, or a posting with no keywords). `C-AF-21`.
     */
    postingGaps: z.object({ available: z.boolean(), terms: z.array(z.string().min(1)) }).strict(),
    /** Current documents exist and were generated against a different counter. Always false with no documents. */
    documentsStale: z.boolean(),
    /** Union of the added facts the current resume and cover letter cite, as at generation, de-duplicated by id. Drives "Added skills used" (`C-AF-85`) and `C-AF-89`. */
    addedFactsCited: z.array(addedFactUsedSchema),
    /** Null: no approved Career Profile, no stored posting Match, or details deleted. */
    match: applicationMatchSchema.nullable(),
    confirmation: addedFactsConfirmationSchema,
  })
  .strict()
  .refine((v) => v.editable === (v.frozenReason === null && v.busyReason === null), { message: "editable mirrors the reasons" })
export type AddedFactsView = z.infer<typeof addedFactsViewSchema>

// ---- Requests ----

const affirmed = z.boolean().optional() // missing or false is 422 affirmation_required, never 400

export const addSkillOnlyItemSchema = z
  .object({
    kind: z.literal("skill_only"),
    /** Matched case-insensitively after trim against `postingGaps.terms`; stored as the posting words it. */
    term: z.string().max(ADDED_FACT_TERM_WIRE_MAX),
    affirmed,
    saveToProfile: z.boolean().optional().default(false),
  })
  .strict()

export const addOneLinerItemSchema = z
  .object({
    kind: z.literal("one_liner"),
    text: z.string().max(ADDED_FACT_TEXT_WIRE_MAX),
    roleSectionId: z.string().max(200).nullable().optional(),
    /** A live gap term this sentence answers; absent or null for free entry (also from the blocked alert). */
    term: z.string().max(ADDED_FACT_TERM_WIRE_MAX).nullable().optional(),
    affirmed,
    saveToProfile: z.boolean().optional().default(false),
  })
  .strict()

export const addAddedFactsRequestSchema = z
  .object({
    expectedVersion: z.int().nonnegative(),
    items: z.array(z.discriminatedUnion("kind", [addSkillOnlyItemSchema, addOneLinerItemSchema])).min(1).max(ADDED_FACT_LIMITS.perRequest),
  })
  .strict()
export type AddAddedFactsRequest = z.input<typeof addAddedFactsRequestSchema>

/** Edit a one-liner, or upgrade a skill-only fact to a one-liner. Both fields always sent. */
export const editAddedFactRequestSchema = z
  .object({
    expectedVersion: z.int().nonnegative(),
    text: z.string().max(ADDED_FACT_TEXT_WIRE_MAX),
    roleSectionId: z.string().max(200).nullable(),
  })
  .strict()
export type EditAddedFactRequest = z.infer<typeof editAddedFactRequestSchema>

/** DELETE query. */
/** Strict digits only: empty, `1e1`, `" 3 "` or `-0` are 400, never a coerced 0. */
export const removeAddedFactQuerySchema = z
  .object({ expectedVersion: z.string().regex(/^(0|[1-9]\d{0,9})$/).transform(Number) })
  .strict()

export const confirmAddedFactsRequestSchema = z.object({ expectedVersion: z.int().nonnegative() }).strict()

// ---- Responses ----

export const profileSaveOutcomeSchema = z.enum([
  "not_requested", // saveToProfile false
  "saved_to_draft", // appended; draftVersion set
  "already_there", // same text (case-insensitive, trimmed) already in the draft or approved version (C-AF-30)
  "draft_full", // a CAREER_PROFILE_LIMITS limit; Application fact kept (C-AF-29)
  "draft_unavailable", // a resume is being drafted; Application fact kept (C-AF-29 wording "this job only")
  "failed", // unexpected error writing the draft; draft unchanged, Application fact kept (C-AF-58 on the row)
])
export const addAddedFactsResponseSchema = z
  .object({
    view: addedFactsViewSchema,
    /** One entry per request item, same order. */
    profileSave: z.array(
      z
        .object({
          position: z.int().positive(),
          factId: z.uuid(),
          outcome: profileSaveOutcomeSchema,
          draftVersion: z.int().positive().nullable(),
        })
        .strict(),
    ),
  })
  .strict()
export type AddAddedFactsResponse = z.infer<typeof addAddedFactsResponseSchema>
```

### Server rules behind the shapes

**Editable, Frozen, busy** (`addedFactsEditable`, evaluated under the row lock; first match wins):

| Row | `frozenReason` | `busyReason` |
|---|---|---|
| `details_deleted_at` not null | `details_deleted` | null |
| `manual_completed_at` not null or `submission_state = 'manual'` | `manual` | null |
| `submission_state = 'confirmed'` | `submitted` | null |
| `submission_state = 'uncertain'` | `uncertain` | null |
| `submission_state = 'blocked'` and `submit_clicked_at` not null | `submitted` | null |
| `submission_state = 'declined'` | `declined` | null |
| `sample_state = 'approved'` | `sample_approved` | null |
| `submission_state` in (`submit_claimed`, `submitting`) | null | `submitting` |
| `state = 'generating'` | null | `generating` |
| otherwise (`submission_state` null, `queued`, `not_submitted`, or `blocked` before the click; `sample_state` null, `awaiting_review` or `rejected`) | null | null |

`markNotSubmitted` (uncertain to `queued` or `not_submitted`) re-opens editing with no extra code. Nothing re-opens `confirmed` or `manual`.

**Skill-only add.** `term` must match a live gap term (case-insensitive after trim); stored `text` and `term` are the gap's own wording. A term already added, or twice in one request, is `duplicate`. No ATS result: `term_not_a_gap`. The live gap list is filtered before it is shown or matched (SEC-R01, reverses the r1 line "no text rules"; threat-model control 5): a term is dropped when it is longer than 200 code points after trim, holds an `invalid_characters` code point, or `containsAddedFactContactDetail` holds for it. A dropped term is absent from `postingGaps.terms` and ticking it is `term_not_a_gap`.

**One-liner add and edit.** In order per field: `text` `empty`, `too_long` (code points after trim), `invalid_characters`, `contact_detail`, `aspiration_text` (whole words, case-insensitive, after the `foldWords` fold; list below), `term_not_named` (only when `term` is set: `keywordNamed(text, term)`), `duplicate` (against every other added fact of this Application, both kinds, and earlier items). `roleSectionId`: `no_experience_role` when `roles` is empty (checked first, whatever id is sent), else `role_required` when absent or null, else `role_unknown`. `term` (POST only): `term_not_a_gap` unless it is a live gap term.

`ASPIRATION_PHRASES`: `learning`, `want to learn`, `wants to learn`, `will learn`, `going to learn`, `plan to`, `planning to`, `hope to`, `looking to`, `aspire`, `aspiring`, `interested in`, `familiar with`, `familiarity with`, `exposure to`, `currently studying`. "learned" and "studied" pass. "Built a learning platform" is **refused** (whole word `learning`; OD-19 leaves AC 3.3 to architecture).

**PATCH semantics.**
- On a `skill_only` fact: upgrade. `term` stays, `kind` becomes `one_liner`, the text must name the term, `affirmedAt` and `createdAt` stay, counts move one from skill-only to one-liner (limit check `one_liner_limit`). `saveToProfile` and the profile marker stay as they were; PATCH never writes the profile draft.
- On a `one_liner`: edit text and role under the same rules; a fact with a `term` must still name it. `affirmedAt` stays.
- Text (trimmed) and role equal to the stored ones: **200, nothing written, counter unchanged** (lifecycle `:93`).
- There is no way to turn a one-liner back into skill-only or to edit a skill-only fact's text. `saveToProfile` is not a PATCH field (400 if sent).

**Remove.** Deletes the row, either kind; a removed fact with a `term` returns the term to `postingGaps.terms` if it is still in the stored gaps. Never touches the Career Profile.

**Every successful write that changes a row** (same transaction): `added_facts_version + 1`; `added_facts_match` audit recomputed; when `submission_state = 'queued'`, the Application is taken out of the queue (`submission_state` null) with `submission_event` `queued_posting_dropped` detail `documents_stale`. The confirmation columns are kept (A-6). No AI call, no generation start.

**Save to profile** runs after the fact's transaction commits, in the same HTTP request, under the Career Profile version lock, only for items with `saveToProfile: true`. Skill-only goes to a `skills` section titled `Skills from applications`; one-liner to an `other` section titled `Added from applications`; `sourceQuote: null`; created if absent. Nothing is approved. Its outcome never changes the HTTP status: the facts are stored, the response is 200.

**Live gap list.** `postingGaps.terms` = current resume's stored `ats.gaps` minus each term for which an added fact closes it (skill-only `text` equal, case-insensitive; or one-liner text that names it by `containsKeyword`). Computed on read, no AI.

**Application Match.** Pure, live on every read (architecture "Application Match recompute"). Skill-only covers a core or mandatory item only when `keywordNamed(item.text, fact.text)`; a one-word term backs a multi-word requirement that contains it (OD-19). One-liner covers by its term or by the stem-overlap rule. `nice_to_have` never counts. An item covered by the profile is not listed in `covers` (counted once). A one-liner with `role.inProfileVersion: false` covers nothing.

**`documentsStale`** = current resume row exists and `tailored_document.added_facts_version <> application.added_facts_version`.

---

## Endpoints

### `GET /v1/applications/{id}/added-facts`

- **Auth:** Candidate session. No CSRF.
- **Query:** none.
- **200:** `AddedFactsView`.
- **Errors:** 401, 404 (flag off, malformed, unknown or foreign id).
- **Notes:** a minimal record (details deleted) answers 200 with `frozenReason: "details_deleted"`, `facts: []`, `match: null`, `postingGaps: { available: false, terms: [] }`, `addedFactsCited: []`. Read only; the same view is embedded in `GET /v1/applications/{id}` as `addedFacts`.

### `POST /v1/applications/{id}/added-facts`

- **Auth:** Candidate session, CSRF.
- **Body:** `addAddedFactsRequestSchema`: `expectedVersion` (int ≥ 0), `items` (1 to 40) of `skill_only {term, affirmed, saveToProfile?}` or `one_liner {text, roleSectionId, term?, affirmed, saveToProfile?}`. Unknown keys anywhere are 400 (a skill-only item with `text` or `roleSectionId` is 400, gherkin tick `:111`, `:117`). `affirmed` missing or false is **422** `affirmation_required` on that item, not 400.
- **200:** `AddAddedFactsResponse` (`view` after the write, `profileSave` per item).
- **Errors:** 401, 403, 404, 400, 409 `added_facts_frozen` / `added_facts_busy` / `added_facts_conflict`, 422 `added_facts_invalid` / `added_facts_limit`.
- **Side effects:** counter +1 once per request (not per item); queue drop if queued; profile draft writes.
- **Idempotency:** none by key. A double submit carries the same `expectedVersion`; the second gets 409 `added_facts_conflict` and stores nothing (gherkin tick `:404`, `:409`, lifecycle `:243`, `:251`). The web keeps the button `aria-disabled` while pending.

### `PATCH /v1/applications/{id}/added-facts/{factId}`

- **Auth:** Candidate session, CSRF.
- **Body:** `editAddedFactRequestSchema`: `expectedVersion`, `text`, `roleSectionId` (nullable; null is 422 `role_required`).
- **200:** `AddedFactsView`.
- **Errors:** 401, 403, 404 (incl. `factId` not on this Application, after the version check), 400, 409 frozen / busy / conflict, 422 invalid (`position: null`) / limit (`one_liner_limit` on an upgrade that would make 11).
- **Idempotency:** a no-op edit is 200 with the counter unchanged; a repeat of a changing edit with the old `expectedVersion` is 409.

### `DELETE /v1/applications/{id}/added-facts/{factId}?expectedVersion={n}`

- **Auth:** Candidate session, CSRF. No body.
- **Query:** `expectedVersion` (non-negative integer; missing or malformed is 400).
- **200:** `AddedFactsView`.
- **Errors:** 401, 403, 404, 400, 409 frozen / busy / conflict.
- **Idempotency:** removing a fact that is already gone answers 409 `added_facts_conflict` (the counter moved) or 404 `not_found` (current counter, fact absent). Either way nothing changes; the web refetches and treats an absent fact as removed (lifecycle `:46`, tick `:266`).

### `POST /v1/applications/{id}/added-facts/confirm`

"Submit with your added skills" (OD-7, OD-17): records the confirmation and queues the Application, in one transaction, by calling the same code as `queue()`.

- **Auth:** Candidate session, CSRF.
- **Body:** `{ expectedVersion }`.
- **Checks after the row lock** (first failure wins): Frozen 409 `added_facts_frozen`; busy 409 `added_facts_busy`; version 409 `added_facts_conflict`; manual-only 409 `manual_application_only`; live `match.lifted` false 409 `added_facts_not_lifted`; no current documents or `state <> 'documents_ready'` 409 `application_state_conflict`; `documentsStale` 409 `documents_stale`; already confirmed at this counter and `submission_state = 'queued'`: **200, no write** (gherkin match `:286`); then every refusal `queue()` makes today (`automation_incomplete_not_requeueable`, `application_state_conflict`, `sample_state` not null).
- **Write:** `added_facts_confirmed_version = added_facts_version`, `added_facts_confirmed_at = now`, `added_facts_match` audit, then `submission_state = 'queued'`, `submission_kind = 'automatic'` exactly as `queue()`.
- **200:** `Submission` (existing `submissionSchema`). The web then refetches `GET /v1/applications/{id}` for the view.
- **Notes:** does not bypass the Activation Gate, pauses or the daily cap (claim and cap logic unchanged). The Override record is not rewritten.

### Changed existing routes (flag on, except the `documents_stale` check, which r1 keeps with the flag off)

| Route | Change |
|---|---|
| `GET /v1/applications/{id}` | Body gains `addedFacts: AddedFactsView`. `documents[]` entries gain `addedFactsUsed`. |
| `POST /v1/applications/{id}/queue` | New refusals after the existing ones: `documents_stale` (409) when stale; `added_facts_confirmation_required` (409) when `match.lifted` and the confirmation does not equal the counter. |
| `POST /v1/applications/{id}/sample` | New refusal `documents_stale` (409). |
| `POST /v1/applications/{id}/sample/approve` | New refusal `documents_stale` (409). The review screen shows `C-AF-88` from `submission.sample.state === "awaiting_review" && addedFacts.documentsStale`. |
| `POST /v1/applications/{id}/documents/generate` | No contract change. Generation reads the effective added facts and records the counter and snapshot; 202 as today. |
| Submit-time locked check (worker) | Drops a queued Application with detail `documents_stale` or `added_facts_unconfirmed`; a confirmed lift is a submittable basis for a `not_ranked` or `override_mismatch` result. `latestDrop.reason` maps both new details to `not_submittable`. |

With the flag off only the `documents_stale` refusals above apply (A-11 r1): a document is stale when its `added_facts_version` differs from the Application's counter and its resume or cover-letter `cited` list is non-empty. The `added_facts_confirmation_required` refusal, the confirmation gate and the lift basis do not apply, and `requeueAtsHeld` and the submit-time check drop such a document with detail `documents_stale`.

---

## Changes to existing contract files

### `documents.ts`

```ts
import { addedFactUsedSchema, addedFactsViewSchema } from "./added-facts.js"

// tailoredDocumentSchema: add (schema stays .strict())
    /** v1.32.0 (FEAT-0017, PRD 5.10): added facts this document cited, as at generation. Sent (possibly empty) when ADDED_FACTS_ENABLED=1; absent otherwise. */
    addedFactsUsed: z.array(addedFactUsedSchema).optional(),

// applicationDetailSchema .extend: add
    /** v1.32.0 (FEAT-0017): the Added facts view. Present when ADDED_FACTS_ENABLED=1, absent otherwise. */
    addedFacts: addedFactsViewSchema.optional(),

// BLOCKED_CLAIM_CAUSES: append (nine values)
  "skill_only_in_bullet", // v1.32.0: a skill-only added fact cited outside a Skills line or a skill-only letter paragraph; no terms
  "added_fact_hedge", // v1.32.0: a line hedged an added fact ("familiar with", "learning"); no terms
```

`BLOCKED_CLAIM_TERMS_CAUSES` is unchanged (the two new causes carry no terms). `documentsListRowSchema` omits `previewText` only, so its `resume` and `coverLetter` may carry `addedFactsUsed`; the api sends it there too. `applicationSummarySchema` is unchanged. The blocked alert's "Add a fact about {term}" (`C-AF-44`/`C-AF-45`) needs no new field: show it when `blockedClaimCause === "unsupported_terms"` and `addedFacts?.editable === true`; the term is `blockedClaimTerms[0]`, and with an empty or absent list use `C-AF-45`.

### `override.ts`

```ts
export const queuedPostingDroppedDetailSchema = z.enum(["closed", "hidden", "override_mismatch", "not_ranked", "documents_stale", "added_facts_unconfirmed"])
```

`latestDropReasonOf` is unchanged (anything but `closed` is `not_submittable`).

### `errors.ts`

Append to `apiErrorCodeSchema` under `// v1.32.0: FEAT-0017 added facts`: `added_facts_frozen`, `added_facts_busy`, `added_facts_conflict`, `added_facts_invalid`, `added_facts_limit`, `added_facts_not_lifted`, `added_facts_confirmation_required`, `documents_stale`. Add `addedFactFieldErrorSchema` to the `fieldErrors` union. Export `ADDED_FACTS_ERROR_MESSAGES` (the eight messages in the error table, byte for byte) `satisfies Partial<Record<ApiErrorCode, string>>`; the api spreads it into its message map and the MSW handlers import it. Status map in `api-exception.ts`: 409 for all but `added_facts_invalid` and `added_facts_limit` (422).

### `index.ts`

`export * from "./added-facts.js"`.

---

## Flag behaviour (`ADDED_FACTS_ENABLED`)

| | Flag off (default) | Flag on (`=1`) |
|---|---|---|
| Five new routes | 404 `not_found` after 401/403 | As specified |
| `ApplicationDetail.addedFacts` | Absent | Present |
| `TailoredDocument.addedFactsUsed` | Absent | Present (possibly `[]`) |
| Generation | Reads no added facts; prompt byte-identical to v1.31.0; records counter 0 and `{available:[],cited:[]}` | As architecture |
| `queue`, `sample`, `sample/approve`, `requeueAtsHeld`, submit-time check | `documents_stale` still refused/dropped when the counter differs and `cited` is non-empty (A-11 r1); no confirmation check, no lift basis | New refusals, full counter stale check, and lift basis |
| Stored rows | Kept; not read by generation, but the counter and `cited` list still decide the stale check (A-11 r1) | Live |

Rollback is the flag first. Rows survive a flag flip both ways; the stale check still runs with the flag off (A-11 r1).

## Concurrency and idempotency summary

- One monotonic counter per Application, `added_facts_version`, starting at 0; every changing write increments it once, under `SELECT … FOR UPDATE` on the Application row. `expectedVersion` must equal it, else 409 `added_facts_conflict`. Limits and duplicates are counted under the same lock, so two racing adds can never pass a limit (the loser gets 409, not 422).
- Generation holds the Application in `generating` (busy, 409 `added_facts_busy` for writes) and records the counter it read; `recordDocuments` compares it again and marks the generation `interrupted` on a mismatch.
- A write racing the submit claim: the claim and the write lock the same row; a write after the claim gets `added_facts_busy`; a write before it drops the Application from the queue.
- Confirm replay after a change fails the version check; a confirm for another Application cannot apply (row-scoped).

---

## Examples (MSW-ready)

All examples use Application `a1b2c3d4-0000-4000-8000-000000000001`. Fact ids: Figma `f0000000-0000-4000-8000-000000000001`, CI/CD `f0000000-0000-4000-8000-000000000002`. Role section `sec-exp-1`.

### E1. `GET …/added-facts`: Editable, two facts, documents stale, lifted, confirmation required

```json
{
  "version": 2,
  "editable": true,
  "frozenReason": null,
  "busyReason": null,
  "profileVersion": 4,
  "roles": [
    { "sectionId": "sec-exp-1", "title": "Frontend Engineer", "employer": "Acme Ltd", "period": "2021 to 2023" },
    { "sectionId": "sec-exp-2", "title": "Senior Engineer", "employer": "Brightwave Ltd", "period": "2023 to present" }
  ],
  "facts": [
    {
      "id": "f0000000-0000-4000-8000-000000000002",
      "kind": "one_liner",
      "text": "Set up GitHub Actions CI/CD pipelines at Acme",
      "term": "CI/CD pipelines",
      "role": { "sectionId": "sec-exp-1", "title": "Frontend Engineer", "employer": "Acme Ltd", "period": "2021 to 2023", "inProfileVersion": true },
      "saveToProfile": true,
      "profile": { "status": "draft", "version": 5 },
      "usedInDocuments": false,
      "affirmedAt": "2026-11-21T09:00:00.000Z",
      "createdAt": "2026-11-21T09:00:00.000Z",
      "updatedAt": "2026-11-21T09:05:00.000Z"
    },
    {
      "id": "f0000000-0000-4000-8000-000000000001",
      "kind": "skill_only",
      "text": "Figma",
      "term": "Figma",
      "role": null,
      "saveToProfile": false,
      "profile": null,
      "usedInDocuments": true,
      "affirmedAt": "2026-11-21T08:58:00.000Z",
      "createdAt": "2026-11-21T08:58:00.000Z",
      "updatedAt": "2026-11-21T08:58:00.000Z"
    }
  ],
  "counts": { "oneLiner": 1, "skillOnly": 1 },
  "limits": { "oneLiner": 10, "skillOnly": 40, "textMax": 300 },
  "postingGaps": { "available": true, "terms": ["design systems", "component library", "error boundaries"] },
  "documentsStale": true,
  "addedFactsCited": [{ "id": "f0000000-0000-4000-8000-000000000001", "kind": "skill_only", "text": "Figma", "role": null }],
  "match": {
    "careerProfileVersion": 4,
    "thresholdPercent": 70,
    "posting": { "covered": 5, "total": 9, "unmetMandatory": 0, "verdict": "weak" },
    "withAdded": { "covered": 7, "total": 9, "unmetMandatory": 0, "verdict": "strong" },
    "lifted": true,
    "covers": [
      { "group": "core", "requirement": "Build and maintain our Figma-based design handoff", "factId": "f0000000-0000-4000-8000-000000000001", "kind": "skill_only" },
      { "group": "core", "requirement": "Own CI/CD pipelines for the web app", "factId": "f0000000-0000-4000-8000-000000000002", "kind": "one_liner" }
    ]
  },
  "confirmation": { "state": "stale", "voided": true, "confirmedAt": null }
}
```

### E2. Same Application after Generate again (fresh documents, ready to confirm)

E1 with `"documentsStale": false`, both facts `"usedInDocuments": true`, `addedFactsCited` holding both facts (the one-liner with `"role": { "title": "Frontend Engineer", "employer": "Acme Ltd", "period": "2021 to 2023" }`), and `"confirmation": { "state": "required", "voided": true, "confirmedAt": null }`.

### E3. `POST …/added-facts/confirm` `{ "expectedVersion": 2 }` → 200 `Submission`

```json
{
  "state": "queued", "kind": "automatic", "attemptNumber": 1, "submittedAt": null, "submittedWatDay": null,
  "evidence": null, "captchaAfterSubmit": false, "blockedReason": null, "blockedSubReason": null, "blockedDetail": null,
  "blockedQuestion": null, "blockedAt": null, "queuedForWatDay": null, "sample": null, "declinedReason": null,
  "declinedAt": null, "markedNotSubmittedAt": null, "manualCompletedAt": null,
  "override": { "createdAt": "2026-11-20T10:00:00.000Z", "status": "skipped", "skipReason": "weak_core_match", "skipDetail": null, "violatedRules": [], "applies": true, "notAppliesReason": null }
}
```

The view afterwards: `"confirmation": { "state": "confirmed", "voided": false, "confirmedAt": "2026-11-21T10:00:00.000Z" }`.

### E4. `POST …/added-facts` tick two terms → 200

Request:
```json
{ "expectedVersion": 0, "items": [
  { "kind": "skill_only", "term": "figma", "affirmed": true, "saveToProfile": false },
  { "kind": "skill_only", "term": "CI/CD pipelines", "affirmed": true, "saveToProfile": true }
] }
```
Response (`view` abbreviated to the changed keys; MSW returns the full view):
```json
{
  "view": { "version": 1, "counts": { "oneLiner": 0, "skillOnly": 2 }, "postingGaps": { "available": true, "terms": ["design systems", "component library"] }, "documentsStale": true, "...": "rest of AddedFactsView" },
  "profileSave": [
    { "position": 1, "factId": "f0000000-0000-4000-8000-000000000001", "outcome": "not_requested", "draftVersion": null },
    { "position": 2, "factId": "f0000000-0000-4000-8000-000000000002", "outcome": "draft_full", "draftVersion": null }
  ]
}
```
The stored text of item 1 is `Figma` (the posting's wording).

### E5. 422 `added_facts_invalid` (one-liner with an aspiration phrase and no role)

```json
{ "error": { "code": "added_facts_invalid", "message": "Check the highlighted fields. Nothing was saved.", "fieldErrors": [
  { "source": "added_facts", "field": "text", "position": 1, "problem": "aspiration_text" },
  { "source": "added_facts", "field": "roleSectionId", "position": 1, "problem": "role_required" }
] } }
```

### E6. 422 `added_facts_limit`

```json
{ "error": { "code": "added_facts_limit", "message": "That would pass the limit of added facts for this Application. Nothing was saved.", "fieldErrors": [
  { "source": "added_facts", "field": "items", "position": null, "problem": "one_liner_limit" }
] } }
```

### E7. 409s

```json
{ "error": { "code": "added_facts_conflict", "message": "The added facts changed in another tab or request. Reload the list and try again. Nothing changed." } }
{ "error": { "code": "added_facts_busy", "message": "Eve is writing or submitting this Application's documents. Wait until that finishes, then try again. Nothing changed." } }
{ "error": { "code": "added_facts_frozen", "message": "This Application was sent or closed, so its added facts can't change. Nothing changed." } }
{ "error": { "code": "documents_stale", "message": "Your added facts changed after these documents were written. Generate them again first. Nothing changed." } }
{ "error": { "code": "added_facts_not_lifted", "message": "This Application's Match isn't strong with your added facts, so there's nothing to confirm. Nothing changed." } }
{ "error": { "code": "added_facts_confirmation_required", "message": "Confirm \"Submit with your added skills\" on the Application page first. Nothing changed." } }
```

### E8. Frozen view (Confirmed Submission)

```json
{
  "version": 3, "editable": false, "frozenReason": "submitted", "busyReason": null, "profileVersion": 4,
  "roles": [{ "sectionId": "sec-exp-1", "title": "Frontend Engineer", "employer": "Acme Ltd", "period": "2021 to 2023" }],
  "facts": ["… as E1, unchanged …"],
  "counts": { "oneLiner": 1, "skillOnly": 1 }, "limits": { "oneLiner": 10, "skillOnly": 40, "textMax": 300 },
  "postingGaps": { "available": true, "terms": ["design systems"] }, "documentsStale": false,
  "addedFactsCited": [{ "id": "f0000000-0000-4000-8000-000000000001", "kind": "skill_only", "text": "Figma", "role": null }],
  "match": null,
  "confirmation": { "state": "not_required", "voided": false, "confirmedAt": null }
}
```
(`match` may also be non-null for a frozen Application; the web hides the lift panel whenever `editable` is false.)

### E9. Busy, no ATS result, no role

`{ "version": 0, "editable": false, "frozenReason": null, "busyReason": "generating", "profileVersion": 4, "roles": [], "facts": [], "counts": { "oneLiner": 0, "skillOnly": 0 }, "limits": { "oneLiner": 10, "skillOnly": 40, "textMax": 300 }, "postingGaps": { "available": false, "terms": [] }, "documentsStale": false, "addedFactsCited": [], "match": null, "confirmation": { "state": "not_required", "voided": false, "confirmedAt": null } }`

### E10. `TailoredDocument` with `addedFactsUsed` (resume entry inside `ApplicationDetail.documents`)

```json
{ "kind": "resume", "careerProfileVersion": 4, "createdAt": "2026-11-21T09:30:00.000Z",
  "pdfUrl": "/v1/applications/a1b2c3d4-0000-4000-8000-000000000001/documents/resume.pdf",
  "docxUrl": "/v1/applications/a1b2c3d4-0000-4000-8000-000000000001/documents/resume.docx",
  "previewText": ["…"], "ats": { "score": 72, "total": 29, "matched": ["React", "Figma"], "missing": [], "gaps": ["design systems"] },
  "addedFactsUsed": [{ "id": "f0000000-0000-4000-8000-000000000001", "kind": "skill_only", "text": "Figma", "role": null }] }
```

### E11. Flag off

`GET /v1/applications/{id}/added-facts` → `404 { "error": { "code": "not_found", "message": "Not found." } }`; `GET /v1/applications/{id}` has no `addedFacts` key and documents have no `addedFactsUsed` key.

### Frontend MSW fixtures

New `apps/web/src/shared/testing/added-facts-fixtures.ts`: builders `addedFactsView(overrides)`, `skillOnlyFact(overrides)`, `oneLinerFact(overrides)`, and named states `editableEmpty`, `editableWithFacts` (E1), `freshLifted` (E2), `confirmed`, `voidedStale`, `frozenSubmitted` (E8), `busyGenerating` (E9), `noAtsResult`, `noRole`, `atLimit` (10 one-liners), `skillCeiling` (40 skill-only). Handlers for the five routes keep one in-memory view per Application, enforce `expectedVersion` and the limits with the same constants, and import `ADDED_FACTS_ERROR_MESSAGES`. The existing documents and generate fakes add `addedFacts` and `addedFactsUsed` only when a test opts in, so current tests see the flag-off shape.

---

## Storage the contract depends on (summary for DevOps and Security)

Migration `0042-added-facts`: table `application_added_fact` (forced RLS, `_candidate` policy, FK cascades, unique `(candidate_id, application_id, text_key)`, kind/role/term check with `role_snapshot` per A-7, `kind <> 'skill_only' or text = term`); `application.added_facts_version`, `added_facts_confirmed_version`, `added_facts_confirmed_at`, `added_facts_match`; `tailored_document.added_facts_version`, `added_facts`; cause check widened to nine values (A-8). `deleteDetailsLocked` deletes the rows and nulls the four application columns.

## Deploy order

1. Migration 0042 (additive; existing documents at version 0 against Applications at 0, nothing stale).
2. api and worker together, `ADDED_FACTS_ENABLED` unset.
3. web. With the flag off every new key is absent and every new key is optional, so web and api work in either order; the web must still ship before the flag is set.
4. Set `ADDED_FACTS_ENABLED=1`. Rollback: flag off first (A-11 r1: stale documents that cite added facts stay unsendable), then drop queued stale Applications, then images.

## Security notes

- Fact text and terms are untrusted, rendered as text nodes (escaped, in `<bdi>`), never in an attribute, `RegExp` or URL.
- The wire never carries `added:s:`/`added:o:` ids, another Application's facts, or a term-to-fact link from the prompt.
- Logs and events carry ids and counts only. Added-fact text appears in no log, no error message, no daily summary and no email except the Confirmed Submission email's list (OD-18).
- `roleSectionId` is resolved server side against the version in use; the client never supplies a label. `term` must be a live gap term.
- Per-request cap 40 items, wire caps 5000 and 200 characters, hard row caps under the lock; no route triggers AI work.

## Contract tests (new `packages/contracts/src/added-facts.spec.ts`, plus edits)

1. `addedFactsViewSchema` accepts E1, E2, E8, E9 and rejects: `editable: true` with a `frozenReason`; a skill-only fact with a role; a one-liner with `role: null`; an unknown key; `version: -1`.
2. `addAddedFactsRequestSchema` accepts E4 and a one-liner without `affirmed` (422 is the server's job); rejects a skill-only item with `text`, an empty `items`, 41 items, an unknown `kind`.
3. `editAddedFactRequestSchema` rejects `saveToProfile` and `kind`.
4. `apiErrorResponseSchema` accepts E5, E6 and E7, and still accepts every existing `fieldErrors` fixture in `job-criteria.spec.ts`, `stack-posts.spec.ts`, `preferences.spec.ts` and `pasted-description.spec.ts`.
5. `applicationDetailSchema` accepts a v1.31.0 detail with no `addedFacts` and one with E1; `tailoredDocumentSchema` accepts E10 and an entry without `addedFactsUsed`.
6. `queuedPostingDroppedDetailSchema` accepts the two new details; `latestDropReasonOf` maps both to `not_submittable`.
7. **Edit** `blocked-claim.spec.ts` test 1: `BLOCKED_CLAIM_CAUSES` now has nine values; `BLOCKED_CLAIM_TERMS_CAUSES` still three.
8. `ADDED_FACTS_ERROR_MESSAGES` has exactly the eight new codes and every key is in `apiErrorCodeSchema`.

## Changelog row to append (`features/active/FEAT-0001-job-application-assistant/api-contract.md`)

| v1.32.0 | 2026-11-21 | FEAT-0017 job added skills, behind `ADDED_FACTS_ENABLED` (off: new routes 404, new keys absent). New `added-facts.ts`: `GET`/`POST /v1/applications/{id}/added-facts`, `PATCH`/`DELETE …/added-facts/{factId}` (`expectedVersion` in body or query), `POST …/added-facts/confirm` (confirms and queues, returns `Submission`); `addedFactsViewSchema`, `addedFactSchema`, `addedFactUsedSchema`, `applicationMatchSchema`, request and response schemas, `ADDED_FACT_LIMITS` (10 one-liners, 40 skill-only, 300 characters). `ApplicationDetail.addedFacts` and `TailoredDocument.addedFactsUsed` (optional). Blocked causes gain `skill_only_in_bullet` and `added_fact_hedge` (no terms). Queue drop details gain `documents_stale`, `added_facts_unconfirmed`. New error codes `added_facts_frozen`, `added_facts_busy`, `added_facts_conflict`, `documents_stale`, `added_facts_not_lifted`, `added_facts_confirmation_required` (409), `added_facts_invalid`, `added_facts_limit` (422, with `addedFactFieldErrorSchema` `fieldErrors`); exhaustive maps over `ApiErrorCode` must add them. `POST …/queue`, `…/sample`, `…/sample/approve` gain `documents_stale`; `…/queue` gains `added_facts_confirmation_required`. Migration 0042. |

---

## Blockers and open items

- **BLOCKER[architect]** A-1: flag off answers `404 not_found` (no `feature_not_available` code exists). Default applied.
- **BLOCKER[architect]** A-6: confirmation columns kept on mutation (validity by equality) so `voided` survives a regeneration. Default applied; gating unchanged.
- **BLOCKER[architect]** A-7: `role_label text` becomes `role_snapshot jsonb {title, employer, period}`. Default applied.
- **BLOCKER[architect]** A-4: `submit_claimed` and `submitting` are busy (`added_facts_busy`), not Frozen. Default applied.
- **BLOCKER[architect]** A-5: new code `added_facts_busy` beside `added_facts_frozen`. Default applied.
- **BLOCKER[architect]** A-9: field code `unknown_term` dropped (folded into `term_not_a_gap`); new `invalid_characters`. Default applied.
- **BLOCKER[architect]** A-10: `postingGaps` is `{ available, terms }`, not a per-alternative array. Default applied.
- **BLOCKER[architect]** A-8: `added_fact_hedge` is its own blocked cause, not `unsupported_terms`, so the alert never offers "Add a fact about familiar with". Default applied (cause check nine values).
- **BLOCKER[copywriter]**: cause cards for `skill_only_in_bullet` and `added_fact_hedge` (until then the web shows the FEAT-0009 fallback, which is safe because the wire cause is a bounded string), a field message for `invalid_characters`, and row notes for `draft_unavailable` and `failed` profile-save outcomes (default: reuse `C-AF-29` and `C-AF-58`).
- No BLOCKER[product-manager]. Gherkin outcomes changed by owner decisions are marked in the map below (`Decided`).

---

## Spec responsibility map

322 scenarios found by `awk` over the 7 files at HEAD `3d59af73` (the README says 323; no `Example:` or `Scenario Template:` keyword is in use, so the README count is one high; QA recounts). Line is the `Scenario` line. Owner: **Backend** (api, worker, contracts), **Frontend** (web, MSW), **Both** (backend behaviour plus a web state). Handling names the contract part that carries it. Outlines run once per `Examples` row.

| ID `:line` | Tags | Scenario | Owner | Handling |
|---|---|---|---|---|
| career-profile-save:29 | happy ac-6.1 | The checkbox is shown unticked on a ticked term, a one-liner and free entry | Frontend | `saveToProfile`, `profileSave[].outcome`, `facts[].profile` |
| career-profile-save:34 | happy ac-6.1 | In a multi-tick save each ticked term has its own checkbox | Frontend | `saveToProfile`, `profileSave[].outcome`, `facts[].profile` |
| career-profile-save:40 | validation ac-6.1 | A fact saved without the checkbox leaves the draft unchanged | Both | `saveToProfile`, `profileSave[].outcome`, `facts[].profile` |
| career-profile-save:50 | happy ac-6.2 | A skill-only fact goes into a skills-kind section of the draft with no source quote | Backend | `saveToProfile`, `profileSave[].outcome`, `facts[].profile` |
| career-profile-save:56 | happy ac-6.2 | A one-liner goes into the section "Added from applications" of kind other | Both | `saveToProfile`, `profileSave[].outcome`, `facts[].profile` |
| career-profile-save:62 | happy ac-6.2 | Nothing is approved and the Career Profile in use does not change | Both | `saveToProfile`, `profileSave[].outcome`, `facts[].profile` |
| career-profile-save:68 | sad ac-6.2 | A skill fact in the draft still cannot be cited by a bullet once approved | Backend | **Decided** (OD-19): PRD 6.2 clause dropped; no test, scenario removed by QA |
| career-profile-save:74 | validation ac-6.2 | The draft copy is stored in the same request as the added fact | Backend | `saveToProfile`, `profileSave[].outcome`, `facts[].profile` |
| career-profile-save:80 | sad ac-6.2 | A failure creating the draft leaves nothing half-written | Backend | `saveToProfile`, `profileSave[].outcome`, `facts[].profile` |
| career-profile-save:92 | happy ac-6.3 | The fact is added to an existing draft and the other draft edits are kept | Backend | `saveToProfile`, `profileSave[].outcome`, `facts[].profile` |
| career-profile-save:99 | boundary ac-6.3 | The draft is full and the fact is stored on the Application only | Backend | `saveToProfile`, `profileSave[].outcome`, `facts[].profile` |
| career-profile-save:107 | boundary ac-6.3 | Each limit that the draft can hit gives the partial success | Backend | `saveToProfile`, `profileSave[].outcome`, `facts[].profile` |
| career-profile-save:120 | boundary ac-6.3 | One more fact than the draft can hold in a multi-tick save stores all on the Application and drafts those that fit | Backend | `saveToProfile`, `profileSave[].outcome`, `facts[].profile` |
| career-profile-save:128 | concurrent ac-6.3 | A save to the draft races a Candidate edit of the draft | Backend | `expectedVersion` under row lock; loser 409 `added_facts_conflict`, web refetches |
| career-profile-save:138 | duplicate ac-6.4 | The same text is already in the draft | Backend | `saveToProfile`, `profileSave[].outcome`, `facts[].profile` |
| career-profile-save:146 | duplicate ac-6.4 | The same text is already in the approved Career Profile | Both | `saveToProfile`, `profileSave[].outcome`, `facts[].profile` |
| career-profile-save:153 | duplicate ac-6.4 | The text match ignores case and surrounding spaces | Backend | `saveToProfile`, `profileSave[].outcome`, `facts[].profile` |
| career-profile-save:165 | duplicate ac-6.4 | Two Applications saving the same fact create one draft fact | Backend | `saveToProfile`, `profileSave[].outcome`, `facts[].profile` |
| career-profile-save:176 | sad ac-6.5 | Changing the draft fact never changes the Application's added fact, documents or Match | Backend | `saveToProfile`, `profileSave[].outcome`, `facts[].profile` |
| career-profile-save:189 | happy ac-6.5 | After approval new Applications use the profile fact and this one lists its own with a note | Frontend | `saveToProfile`, `profileSave[].outcome`, `facts[].profile` |
| career-profile-save:197 | empty ac-6.5 | Before approval the note is not shown | Frontend | `saveToProfile`, `profileSave[].outcome`, `facts[].profile` |
| career-profile-save:203 | sad ac-6.5 | The approved profile fact is not used by this Application unless it regenerates under a new version | Both | `saveToProfile`, `profileSave[].outcome`, `facts[].profile` |
| career-profile-save:214 | sad ac-6.6 | Un-ticking or removing leaves the draft and later versions alone | Backend | `saveToProfile`, `profileSave[].outcome`, `facts[].profile` |
| career-profile-save:225 | sad ac-6.6 | A later approved version keeps the fact after the Application removes it | Both | `saveToProfile`, `profileSave[].outcome`, `facts[].profile` |
| career-profile-save:231 | happy ac-6.6 | The page says so beside the remove action when the checkbox was ticked | Frontend | `saveToProfile`, `profileSave[].outcome`, `facts[].profile` |
| career-profile-save:237 | empty ac-6.6 | The line is not shown when the checkbox was not ticked | Frontend | `saveToProfile`, `profileSave[].outcome`, `facts[].profile` |
| career-profile-save:247 | happy ac-6.7 | The drafted fact shows as Candidate-written in the review | Both | `saveToProfile`, `profileSave[].outcome`, `facts[].profile` |
| career-profile-save:253 | sad ac-6.7 | The drafted fact is not citable by any document until approved | Backend | `saveToProfile`, `profileSave[].outcome`, `facts[].profile` |
| career-profile-save:259 | permission ac-6.7 | A request cannot approve the draft through the added-fact request | Backend | `saveToProfile`, `profileSave[].outcome`, `facts[].profile` |
| career-profile-save:269 | empty ac-6.8 | A draft is created when there is no approved version | Backend | `saveToProfile`, `profileSave[].outcome`, `facts[].profile` |
| career-profile-save:276 | sad ac-6.8 | Generation stays unavailable after the fact is added until a version is approved | Backend | `saveToProfile`, `profileSave[].outcome`, `facts[].profile` |
| career-profile-save:284 | empty ac-6.8 ac-2.4 | With no approved version no role exists for a one-liner | Both | `saveToProfile`, `profileSave[].outcome`, `facts[].profile` |
| documents-truth-guard:35 | happy ac-5.1 | The prompt holds approved facts and added facts with distinct ids | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:43 | happy ac-5.1 | Each added fact is labelled with its kind and a one-liner with its role | Frontend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:50 | happy ac-5.1 ac-3.4 | The prompt states the no-hedge rule and the placement rules | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:58 | empty ac-5.1 | With no added facts the prompt holds no added-facts block | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:63 | validation ac-5.1 ac-9.4 | Added-fact text is placed inside a delimited block labelled as Candidate-stated experience | Both | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:70 | validation ac-9.4 | Instruction-like added-fact text is stored, delimited, and cannot change the rules | Backend | Security: escaping, logs, email (OD-18), RLS 404 |
| documents-truth-guard:77 | validation ac-9.4 | A closing tag inside added-fact text cannot break out of the block | Backend | Security: escaping, logs, email (OD-18), RLS 404 |
| documents-truth-guard:84 | validation ac-9.4 | Added-fact text cannot change another Application or Eligibility | Backend | Security: escaping, logs, email (OD-18), RLS 404 |
| documents-truth-guard:90 | validation ac-9.4 | Added-fact text is rendered escaped on the page and in the email | Both | Security: escaping, logs, email (OD-18), RLS 404 |
| documents-truth-guard:96 | happy ac-9.3 | Added-fact text is sent for that Application only | Backend | Security: escaping, logs, email (OD-18), RLS 404 |
| documents-truth-guard:107 | happy ac-5.2 | A line citing an added fact of this Application is accepted as a citation | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:113 | validation ac-5.2 ac-10.5 | A citation outside the approved facts and this Application's added facts is blocked as unknown_fact | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:127 | validation ac-5.2 ac-10.5 | A line citing a removed added fact is blocked as unknown_fact | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:133 | validation ac-5.2 ac-10.5 | A line citing another Application's added fact is blocked even when the text would be true | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:139 | boundary ac-5.2 | The set a validation accepts is the approved version's facts plus this Application's added facts, no more | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:147 | sad ac-5.2 | A line that cites no fact is blocked, as today | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:156 | happy ac-5.3 ac-10.3 | A resume Skills line citing a skill-only fact passes the gap check for that term | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:162 | sad ac-5.3 ac-10.3 | The same term with no added fact is blocked as gap | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:167 | validation ac-5.3 ac-10.4 | A line of any other kind citing a skill-only fact, alone or with others, is blocked with the skill-only failure kind | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:183 | validation ac-5.3 ac-10.4 | A bullet citing a skill-only fact together with a one-liner is still blocked | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:189 | happy ac-5.3 ac-10.4 | A Skills line citing a skill-only fact together with a profile fact is accepted | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:195 | validation ac-5.3 | The skill-only block is deterministic and ignores the meaning check | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:202 | sad ac-5.3 | A document with one skill-only bullet violation is blocked by the existing blocked path | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:209 | sad ac-5.3 | A skill-only fact that was upgraded to a one-liner is no longer subject to the skill-only block | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:219 | happy ac-5.4 ac-10.4 | A cover letter line that names the skill passes | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:225 | validation ac-5.4 ac-10.4 | A cover letter line that credits the skill to something the facts do not state is blocked | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:240 | validation ac-5.4 | A mixed citation in one letter line must not credit a skill to an employer by association | Backend | **Decided** (OD-19, AC 5.4): hard fail, mixed letter citation crediting a skill to an employer |
| documents-truth-guard:247 | validation ac-5.4 ac-3.4 | A cover letter line may not describe a skill-only fact with hedge wording | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:257 | happy ac-5.5 ac-10.2 | A bullet citing only a one-liner passes when its claims are in the fact's text | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:263 | validation ac-5.5 ac-10.2 ac-5.8 | A bullet citing a one-liner is blocked when it adds a claim the fact does not hold | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:277 | happy ac-5.5 | A one-liner may be cited by the Skills line and in the cover letter | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:283 | happy ac-5.5 ac-10.6 | A bullet citing a one-liner prints under the role the Candidate picked | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:290 | validation ac-5.5 ac-10.6 | A bullet citing a one-liner that the model placed under another role is blocked or moved, never printed under the wrong role | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:296 | happy ac-5.5 | Two one-liners with the same role print under that one role | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:302 | sad ac-5.5 ac-10.6 | A sent Application keeps its Career Profile version and its role even when a later version drops the role | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:310 | sad ac-5.5 | A one-liner whose role is gone from the version in use cannot be cited | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:321 | happy ac-5.8 | An added fact has no source quote and is not subject to the source-quote check | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:328 | validation ac-5.8 | A line citing an added fact together with a profile fact may add nothing that neither contains | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:340 | sad ac-5.8 ac-10.7 | The meaning check and support-inflation checks apply to lines citing an added fact | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:351 | validation ac-5.9 | A posting keyword is citable only because the Candidate ticked or wrote it | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:357 | validation ac-5.9 | The gap check passes a line only when its cited facts state the keyword | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:363 | validation ac-5.9 | A line citing an added fact may not name the target company or role unless a cited fact states it | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:369 | validation ac-5.9 | A posting term the Candidate did not state is still blocked as posting_term when a bridge is off | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:379 | happy ac-10.1 | Existing guard specs and the realistic-lines spec pass unchanged | Backend | UI states from the view; error-code to C-AF mapping |
| documents-truth-guard:384 | validation ac-10.1 | A line citing only Career Profile facts is decided as before | Backend | UI states from the view; error-code to C-AF mapping |
| documents-truth-guard:398 | validation ac-10.1 | Adding a fact never makes an unrelated line pass | Backend | UI states from the view; error-code to C-AF mapping |
| documents-truth-guard:408 | validation ac-3.4 ac-10.7 | A generated line may not hedge an added fact | Backend | Field rules: `affirmation_required`, `aspiration_text`, `contact_detail`, `too_long`, `invalid_characters` |
| documents-truth-guard:421 | sad ac-3.4 | Hedge wording is allowed when a Career Profile fact already says it | Backend | Field rules: `affirmation_required`, `aspiration_text`, `contact_detail`, `too_long`, `invalid_characters` |
| documents-truth-guard:431 | happy ac-5.6 | Any change to the added-fact set shows the stale notice | Frontend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:447 | empty ac-5.6 | Documents generated with no added facts become stale when the first fact is added | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:453 | sad ac-5.6 | Documents are not stale when a change leaves the set equal | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:460 | sad ac-5.6 | A stale Application is not submittable by automatic submission | Backend | `/queue` and submit-time 409/drop `documents_stale` |
| documents-truth-guard:468 | happy ac-5.6 ac-5.7 | Regenerating clears the stale notice | Frontend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:475 | sad ac-5.7 | Eve never regenerates automatically on an added-fact change | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:482 | sad ac-5.7 | The documents that would be sent are always those whose recorded set equals the current set | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:488 | sad ac-5.7 | Regeneration while the AI cost ceiling is reached does not start and keeps the stale notice | Frontend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:496 | sad ac-5.7 | A regeneration that fails leaves the old documents stale | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:508 | happy ac-5.10 | A generated document records ids, kinds, texts and roles of the facts available and the ones it cited | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:515 | empty ac-5.10 | A document generated with no added facts records an empty set | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:520 | sad ac-5.10 | The record keeps the text as it was at generation after the fact is edited | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:526 | happy ac-5.11 | A removed fact cannot appear in documents generated afterwards | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:533 | sad ac-5.11 | A removed fact stays in the older documents' record and those documents are stale | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:540 | sad ac-5.12 | A blocked generation keeps the added facts and they do not unblock anything | Backend | Generation snapshot, `addedFactsUsed`, `addedFactsCited`, `documentsStale`, blocked causes |
| documents-truth-guard:551 | happy ac-9.5 | The email lists the added facts used as one short line list | Both | Security: escaping, logs, email (OD-18), RLS 404 |
| documents-truth-guard:558 | empty ac-9.5 | A Confirmed Submission that used no added fact shows no list | Both | Security: escaping, logs, email (OD-18), RLS 404 |
| documents-truth-guard:564 | sad ac-9.5 | Facts available but not cited are not listed as used | Both | Security: escaping, logs, email (OD-18), RLS 404 |
| documents-truth-guard:570 | validation ac-9.5 ac-9.4 | Added-fact text in the email is escaped | Backend | Security: escaping, logs, email (OD-18), RLS 404 |
| entry-points:23 | happy ac-2.2 | "Add a fact" stores a one-liner with no gap term | Backend | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| entry-points:29 | happy ac-2.2 | The free-entry form asks for text, role, Affirmation and the save-to-profile checkbox | Frontend | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| entry-points:34 | happy ac-2.2 | Free entry works in every state where the Application is Editable, with or without an ATS result | Frontend | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| entry-points:47 | sad ac-2.2 ac-4.4 | Free entry is refused while documents are generating or submitting | Backend | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| entry-points:60 | sad ac-2.2 ac-4.2 | Free entry is refused on a Frozen Application | Backend | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| entry-points:73 | validation ac-2.2 | A free-entry one-liner without text, role or Affirmation is refused field by field | Both | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| entry-points:79 | boundary ac-2.2 | A free-entry fact whose text names a gap term does not close that gap by itself being tied to it | Frontend | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| entry-points:86 | duplicate ac-2.2 | A double-tapped "Add a fact" stores one fact | Both | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| entry-points:95 | empty ac-2.4 | The one-liner form says a role is needed first and links to the Career Profile | Frontend | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| entry-points:103 | empty ac-2.4 | The "Add a sentence" action on a ticked term is unavailable with no role | Frontend | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| entry-points:111 | happy ac-2.4 | Skill-only ticks stay available with no experience role | Frontend | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| entry-points:118 | validation ac-2.4 ac-1.8 | The API refuses a one-liner when the version has no role, whatever role the request names | Backend | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| entry-points:125 | sad ac-2.4 | A role added to the draft but not yet approved does not enable one-liners | Backend | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| entry-points:136 | happy ac-2.7 | The alert for unsupported terms offers the action naming the term | Frontend | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| entry-points:142 | happy ac-2.7 | The action opens free entry with empty text and a helper line naming the term | Frontend | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| entry-points:149 | validation ac-2.7 ac-9.4 | The term is never inserted as the fact text | Frontend | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| entry-points:156 | sad ac-2.7 | The fact written from the alert is a normal one-liner with no gap term and is not required to name the term | Frontend | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| entry-points:162 | sad ac-2.7 ac-5.6 ac-5.7 | Adding from the alert does not regenerate and the page shows the stale notice | Frontend | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| entry-points:170 | permission ac-2.7 | The action is hidden for every other failure kind | Both | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| entry-points:183 | permission ac-2.7 ac-4.2 | The action is hidden for a Frozen Application | Both | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| entry-points:190 | sad ac-2.7 ac-5.12 | A blocked alert keeps the facts already added and they do not unblock anything | Both | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| entry-points:198 | sad ac-2.7 | The alert still names the term after a fact is added until the Candidate regenerates | Frontend | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| lifecycle:29 | happy ac-4.1 | Removing a fact takes one tap and no confirmation | Frontend | `editable`/`frozenReason`/`busyReason`; 409 `added_facts_frozen`/`added_facts_busy` |
| lifecycle:40 | happy ac-4.1 | A removed fact is undone only by adding it again | Both | `editable`/`frozenReason`/`busyReason`; 409 `added_facts_frozen`/`added_facts_busy` |
| lifecycle:46 | duplicate ac-4.1 | Removing an already removed fact is harmless | Both | `editable`/`frozenReason`/`busyReason`; 409 `added_facts_frozen`/`added_facts_busy` |
| lifecycle:53 | sad ac-4.1 | A removed gap-term fact returns its term to the gap list | Frontend | `editable`/`frozenReason`/`busyReason`; 409 `added_facts_frozen`/`added_facts_busy` |
| lifecycle:63 | happy ac-4.1 | Editing text and role stores both | Backend | `editable`/`frozenReason`/`busyReason`; 409 `added_facts_frozen`/`added_facts_busy` |
| lifecycle:69 | validation ac-4.1 | An edit follows the same rules as adding | Both | `editable`/`frozenReason`/`busyReason`; 409 `added_facts_frozen`/`added_facts_busy` |
| lifecycle:81 | validation ac-4.1 ac-2.3 | An edited one-liner tied to a gap term must still name the term | Both | `editable`/`frozenReason`/`busyReason`; 409 `added_facts_frozen`/`added_facts_busy` |
| lifecycle:88 | validation ac-4.1 ac-2.5 | Editing a one-liner into the text of another added fact is refused as already added | Backend | `editable`/`frozenReason`/`busyReason`; 409 `added_facts_frozen`/`added_facts_busy` |
| lifecycle:93 | boundary ac-4.1 | Saving an edit that changes nothing is accepted and is not a change of the added-fact set | Both | `editable`/`frozenReason`/`busyReason`; 409 `added_facts_frozen`/`added_facts_busy` |
| lifecycle:99 | sad ac-4.1 | Editing a skill-only fact's text is not offered | Both | `editable`/`frozenReason`/`busyReason`; 409 `added_facts_frozen`/`added_facts_busy` |
| lifecycle:105 | validation ac-4.1 ac-1.4 | A one-liner is never turned back into a skill-only fact | Both | `editable`/`frozenReason`/`busyReason`; 409 `added_facts_frozen`/`added_facts_busy` |
| lifecycle:111 | happy ac-4.1 | To go back to a tick the Candidate removes the one-liner and ticks the term again | Both | `editable`/`frozenReason`/`busyReason`; 409 `added_facts_frozen`/`added_facts_busy` |
| lifecycle:121 | sad ac-4.2 | Add, edit, tick, un-tick and remove are refused on a Frozen Application | Backend | `editable`/`frozenReason`/`busyReason`; 409 `added_facts_frozen`/`added_facts_busy` |
| lifecycle:137 | happy ac-4.2 | The page shows the facts read-only with a line saying the Application was sent | Frontend | `editable`/`frozenReason`/`busyReason`; 409 `added_facts_frozen`/`added_facts_busy` |
| lifecycle:145 | sad ac-4.2 ac-6.1 | The "also save to Career Profile" choice cannot be changed on a Frozen Application | Both | `editable`/`frozenReason`/`busyReason`; 409 `added_facts_frozen`/`added_facts_busy` |
| lifecycle:155 | happy ac-4.3 | Each way an Application is sent or closed freezes its facts | Both | `editable`/`frozenReason`/`busyReason`; 409 `added_facts_frozen`/`added_facts_busy` |
| lifecycle:169 | boundary ac-4.3 | An Application queued but not yet submitted is still Editable | Backend | `editable`/`frozenReason`/`busyReason`; 409 `added_facts_frozen`/`added_facts_busy` |
| lifecycle:176 | sad ac-4.3 | Marking an Uncertain Submission "not submitted" makes the Application Editable again | Backend | `editable`/`frozenReason`/`busyReason`; 409 `added_facts_frozen`/`added_facts_busy` |
| lifecycle:182 | sad ac-4.3 ac-5.6 | After "not submitted" the earlier sent documents stay recorded and a change makes the documents stale | Backend | `editable`/`frozenReason`/`busyReason`; 409 `added_facts_frozen`/`added_facts_busy` |
| lifecycle:190 | sad ac-4.3 | Marking "not submitted" returns the Application to the automatic queue only under the existing rule | Backend | `editable`/`frozenReason`/`busyReason`; 409 `added_facts_frozen`/`added_facts_busy` |
| lifecycle:196 | sad ac-4.3 | A Confirmed Submission is never unfrozen | Backend | `editable`/`frozenReason`/`busyReason`; 409 `added_facts_frozen`/`added_facts_busy` |
| lifecycle:201 | sad ac-4.3 | Un-marking manual completion is not an unfreeze path | Both | `editable`/`frozenReason`/`busyReason`; 409 `added_facts_frozen`/`added_facts_busy` |
| lifecycle:211 | sad ac-4.4 | A change while the Application is busy is refused and the page says to wait | Both | `editable`/`frozenReason`/`busyReason`; 409 `added_facts_frozen`/`added_facts_busy` |
| lifecycle:227 | sad ac-4.4 | Facts are editable again as soon as generation ends | Backend | `editable`/`frozenReason`/`busyReason`; 409 `added_facts_frozen`/`added_facts_busy` |
| lifecycle:233 | sad ac-4.4 | Generation does not start while a change is being saved | Backend | `editable`/`frozenReason`/`busyReason`; 409 `added_facts_frozen`/`added_facts_busy` |
| lifecycle:243 | concurrent ac-4.5 ac-1.7 | Two requests that would both add the tenth one-liner store only one | Backend | `expectedVersion` under row lock; loser 409 `added_facts_conflict`, web refetches |
| lifecycle:251 | concurrent ac-4.5 ac-1.7 | Two simultaneous multi-tick saves cannot pass the skill-only ceiling | Backend | `expectedVersion` under row lock; loser 409 `added_facts_conflict`, web refetches |
| lifecycle:258 | concurrent ac-4.5 | A remove and an edit of the same fact at the same time leave one consistent result | Backend | `expectedVersion` under row lock; loser 409 `added_facts_conflict`, web refetches |
| lifecycle:264 | concurrent ac-4.5 | The page reloads the list after a conflict | Both | `expectedVersion` under row lock; loser 409 `added_facts_conflict`, web refetches |
| lifecycle:272 | concurrent ac-4.5 ac-4.3 | A change that races the submit step either lands before the freeze or is refused | Backend | `expectedVersion` under row lock; loser 409 `added_facts_conflict`, web refetches |
| lifecycle:282 | permission ac-4.6 | Another Application of the same Candidate does not list them | Both | 404 `not_found` (RLS, no existence oracle) |
| lifecycle:288 | permission ac-4.6 | Another Application of the same posting does not list or use them | Both | 404 `not_found` (RLS, no existence oracle) |
| lifecycle:294 | permission ac-4.6 | Another Candidate cannot read or change them | Backend | 404 `not_found` (RLS, no existence oracle) |
| lifecycle:301 | permission ac-4.6 | An unauthenticated request cannot read or change them | Backend | `editable`/`frozenReason`/`busyReason`; 409 `added_facts_frozen`/`added_facts_busy` |
| lifecycle:306 | permission ac-4.6 | A fact id of one Application sent against another Application is refused | Backend | 404 `not_found` (RLS, no existence oracle) |
| lifecycle:313 | permission ac-4.6 ac-5.2 | Generating for a second Application never gives the model the first Application's facts | Backend | `editable`/`frozenReason`/`busyReason`; 409 `added_facts_frozen`/`added_facts_busy` |
| lifecycle:323 | happy ac-8.1 | The prompt of an Outreach Message holds Career Profile facts only | Both | Flag gate (404, keys absent), view on detail |
| lifecycle:330 | sad ac-8.1 | An Outreach statement that cites an added fact id is removed | Backend | Flag gate (404, keys absent), view on detail |
| lifecycle:337 | happy ac-8.1 | A fact saved to the Career Profile and then approved is usable by new messages | Frontend | Flag gate (404, keys absent), view on detail |
| lifecycle:343 | happy ac-8.2 | The note shows beside the Added facts block when it has facts and the Outreach block is shown | Both | Flag gate (404, keys absent), view on detail |
| lifecycle:348 | empty ac-8.2 | The note is not shown unless both conditions hold | Frontend | Flag gate (404, keys absent), view on detail |
| lifecycle:363 | happy ac-9.1 | Deleting an Application's detailed records deletes its added facts, Application Match and confirmation | Backend | Security: escaping, logs, email (OD-18), RLS 404 |
| lifecycle:370 | happy ac-9.1 | Every deletion path removes the facts | Both | Security: escaping, logs, email (OD-18), RLS 404 |
| lifecycle:383 | sad ac-9.1 | Deletion leaves the Career Profile draft and versions untouched | Backend | Security: escaping, logs, email (OD-18), RLS 404 |
| lifecycle:390 | boundary ac-9.1 | The 12-month expiry does not delete a record one day short of 12 months | Backend | Security: escaping, logs, email (OD-18), RLS 404 |
| lifecycle:396 | sad ac-9.1 | Deleted records cannot be read back through the API | Backend | Security: escaping, logs, email (OD-18), RLS 404 |
| lifecycle:402 | happy ac-9.2 | The documents' record of cited added facts is deleted with the documents | Backend | Security: escaping, logs, email (OD-18), RLS 404 |
| lifecycle:408 | sad ac-9.1 ac-9.2 | A failed deletion leaves no half-deleted state | Backend | Security: escaping, logs, email (OD-18), RLS 404 |
| lifecycle:418 | sad ac-9.3 | Without the provider approval no added-fact text is sent | Both | Security: escaping, logs, email (OD-18), RLS 404 |
| lifecycle:425 | happy ac-9.3 | Adding, editing or removing a fact sends nothing to the AI provider | Both | Security: escaping, logs, email (OD-18), RLS 404 |
| lifecycle:430 | validation ac-9.3 | Added-fact text is not logged or sent in email text or the daily summary | Backend | Security: escaping, logs, email (OD-18), RLS 404 |
| lifecycle:444 | validation ac-9.3 | A refused fact's text is not logged | Backend | Security: escaping, logs, email (OD-18), RLS 404 |
| match-and-queue:41 | happy ac-7.1 | Adding a fact leaves the Posting Match unchanged | Backend | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:47 | happy ac-7.1 | The Application Match is computed with no AI call | Backend | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:53 | empty ac-7.1 | With no added facts the Application Match equals the Posting Match | Backend | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:58 | happy ac-7.12 | Discovery, ranking and the Postings page keep using the Posting Match | Both | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:64 | validation ac-7.1 | The same covering rule decides what is backed | Both | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:69 | sad ac-7.1 | The Application Match uses the Career Profile in use, not a newer draft | Backend | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:79 | happy ac-7.2 | A one-liner backs a core responsibility when the covering rule says it does | Both | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:85 | happy ac-7.2 | A skill-only fact backs a responsibility whose own text names the skill | Both | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:92 | validation ac-7.2 | A skill-only fact never backs a responsibility that does not name it | Both | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:98 | validation ac-7.2 | A skill-only fact backs a mandatory requirement only when the requirement names the skill | Both | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:110 | happy ac-7.2 | A skill-only fact counts toward ATS keyword coverage always | Frontend | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:117 | empty ac-7.2 | A fact that matches nothing changes nothing | Backend | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:123 | boundary ac-7.2 | The stem matching is the one the gap check uses | Backend | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:129 | validation ac-7.2 | A skill-only fact that names a term as part of a longer word does not back an unrelated requirement | Both | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:136 | boundary ac-7.2 | A responsibility backed by both a profile fact and an added fact is counted once | Frontend | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:146 | happy ac-7.3 | Any change to the added facts recomputes the Application Match | Backend | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:159 | happy ac-7.3 | The stored Application Match records the Career Profile version and the added-fact set it used | Backend | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:164 | concurrent ac-7.3 | Two simultaneous changes leave an Application Match that equals the final set | Backend | `expectedVersion` under row lock; loser 409 `added_facts_conflict`, web refetches |
| match-and-queue:169 | sad ac-7.3 | A failed change leaves the earlier Application Match | Backend | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:179 | happy ac-7.4 | Both numbers and the coverage are shown | Frontend | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:187 | happy ac-7.4 | Skill-only coverage is marked as such | Frontend | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:193 | empty ac-7.4 | With no added facts the second number is not shown as different | Frontend | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:203 | sad ac-7.5 | A posting excluded by Eligibility stays excluded whatever the added facts say | Both | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:218 | sad ac-7.5 | A posting excluded for Match and for another reason is not lifted | Backend | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:224 | happy ac-7.5 | A posting skipped only for Match can be lifted | Backend | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:233 | happy ac-7.6 | The page shows what lifted it and the action | Frontend | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:240 | happy ac-7.6 | Until the tap the Application is not queued | Both | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:246 | happy ac-7.6 | After the tap and a non-stale document set it joins the queue under the usual rules | Both | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:253 | boundary ac-7.6 | The action appears only when the Application Match reaches the strong threshold | Backend | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:265 | sad ac-7.6 | The tap does not queue an Application whose documents are stale | Both | confirm 409 `documents_stale`; `confirmation.state: stale` |
| match-and-queue:272 | sad ac-7.6 | The tap does not bypass pauses or the daily cap | Frontend | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:286 | duplicate ac-7.6 | Tapping twice records one confirmation | Both | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:292 | permission ac-7.6 | A request that bypasses the page cannot queue without the confirmation | Both | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:298 | permission ac-7.6 | Another Candidate cannot confirm | Backend | 404 `not_found` (RLS, no existence oracle) |
| match-and-queue:304 | sad ac-7.6 | An Application whose Application Match is below threshold cannot be confirmed | Backend | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:310 | sad ac-7.6 | A Frozen Application cannot be confirmed | Both | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:320 | happy ac-7.7 | The confirmation records the added-fact set and the Application Match it covers | Backend | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:326 | validation ac-7.7 | Any change to the added-fact set voids the confirmation | Both | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:342 | happy ac-7.7 | The Candidate regenerates and confirms again | Both | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:349 | sad ac-7.7 | The queue never sends documents from a different set than the one confirmed | Backend | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:355 | concurrent ac-7.7 | A change races the submit step | Backend | `expectedVersion` under row lock; loser 409 `added_facts_conflict`, web refetches |
| match-and-queue:361 | empty ac-7.7 ac-7.12 | An Application strong on the Career Profile alone needs no confirmation | Both | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:367 | sad ac-7.7 | A weak Match made weaker by a later change loses its confirmation and is not queued | Backend | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:379 | happy ac-7.8 | An Override's stored decision is not rewritten when added facts make the Match strong | Backend | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:386 | sad ac-7.8 | An Override sent only on the earlier decision is invalidated when the posting's decision changes, as today | Both | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:393 | sad ac-7.8 | Weakening the Application Match later does not rewrite the Override's decision | Backend | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:400 | sad ac-7.8 | A confirmation and an Override on one Application are two records | Backend | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:410 | happy ac-7.9 | A sample whose documents cite added facts is marked and lists them | Both | **Decided** (OD-16): marker from `addedFactsCited` non-empty (`C-AF-85`) |
| match-and-queue:420 | happy ac-7.9 | A sample with added facts its documents do not cite is not marked | Both | **Decided** (OD-16): `addedFactsCited` empty, no marker |
| match-and-queue:427 | permission ac-7.9 | An Override is still never an Activation Gate sample, even when added facts lift it | Backend | **Decided** (OD-16): sample rules unchanged; holds by construction |
| match-and-queue:434 | sad ac-7.9 ac-5.6 | Changing the added facts of a chosen sample makes its documents stale and not approvable | Both | `approveSample` 409 `documents_stale`; web shows `C-AF-88` when `awaiting_review` and `documentsStale` |
| match-and-queue:441 | happy ac-7.9 | Approving a marked sample submits it immediately as any sample | Backend | **Decided** (OD-16): sample approve unchanged |
| match-and-queue:452 | happy ac-7.10 | The Application counts toward the daily cap once sent | Frontend | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:458 | boundary ac-7.10 | At the cap it waits for the next day | Both | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:464 | sad ac-7.10 | An Uncertain Submission does not count toward the cap, as for any Application | Both | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:473 | permission ac-7.11 | A second Application of the same posting keeps its own Match | Backend | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:479 | permission ac-7.11 | Another Application at the same company keeps its own Match | Backend | 404 `not_found` (RLS, no existence oracle) |
| match-and-queue:485 | sad ac-7.11 | A same-company review is unchanged by added facts | Both | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:495 | happy ac-7.12 | An Application strong on the Career Profile alone follows the existing path with no confirmation | Both | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| match-and-queue:501 | sad ac-7.12 | The Application Match of a deleted Application is not read by discovery | Backend | `match` (posting, withAdded, lifted, covers), `confirmation`, confirm route, queue refusals |
| one-liners:24 | happy ac-2.1 | A one-liner with text and a role is stored | Backend | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| one-liners:30 | happy ac-2.1 | The role dropdown lists the roles of the Career Profile version the Application uses | Frontend | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| one-liners:38 | validation ac-2.1 | A one-liner without a role is refused | Backend | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| one-liners:44 | validation ac-2.1 | A one-liner with a role that is not in the Application's Career Profile version is refused | Backend | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| one-liners:50 | validation ac-2.1 | A skill-only fact has no role and none is asked for | Both | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| one-liners:56 | boundary ac-2.1 ac-1.7 | The text length limits are 1 and 300 characters after trimming | Both | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| one-liners:69 | boundary ac-2.1 | Spaces around the text are not counted in the 300 characters | Frontend | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| one-liners:75 | validation ac-2.1 | Text of only spaces is refused as empty | Backend | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| one-liners:81 | boundary ac-2.1 | The 300 characters count what the Candidate sees, not bytes | Frontend | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| one-liners:90 | happy ac-2.3 | A sentence that names its term is accepted | Both | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| one-liners:95 | validation ac-2.3 | A sentence that does not name its term is refused with the fixed message | Both | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| one-liners:101 | happy ac-2.3 | The term is matched with the same stem matching the gap check uses | Backend | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| one-liners:112 | sad ac-2.3 | The sentence names a different gap term than the one it was written for | Both | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| one-liners:118 | happy ac-2.3 | A sentence may also name other gap terms and they count as covered | Frontend | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| one-liners:124 | validation ac-2.3 | A sentence that only names its term as a plan is refused for the plan, not as a missing term | Backend | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| one-liners:130 | validation ac-2.3 ac-1.8 | The API enforces the naming rule for a request that bypasses the form | Both | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| one-liners:135 | boundary ac-2.3 | A free-entry one-liner with no gap term is not subject to the naming rule | Both | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| one-liners:144 | validation ac-2.5 | A contact detail in a one-liner is refused with a field message | Both | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| one-liners:158 | boundary ac-2.5 | A technology name such as "Node.js" is not treated as a domain | Both | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| one-liners:163 | validation ac-2.5 | The contact detail check uses the same detector as the Career Profile | Both | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| one-liners:168 | duplicate ac-2.5 | A one-liner that duplicates another added fact's text is refused | Backend | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| one-liners:175 | duplicate ac-2.5 | The duplicate check ignores case and surrounding spaces | Both | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| one-liners:187 | duplicate ac-2.5 | A one-liner whose text equals a skill-only fact's text is refused as already added | Backend | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| one-liners:193 | validation ac-2.5 | A refused one-liner stores nothing and keeps what the Candidate typed | Backend | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| one-liners:203 | happy ac-2.6 | The helper text states what to write and gives one example | Both | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| one-liners:209 | empty ac-2.6 | The helper text is shown on an empty form and is not the field's value | Frontend | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| one-liners:219 | happy ac-3.1 | For a ticked gap term the tick row carries the Affirmation | Both | Field rules: `affirmation_required`, `aspiration_text`, `contact_detail`, `too_long`, `invalid_characters` |
| one-liners:225 | happy ac-3.1 | For a one-liner the Affirmation is a required checkbox, unticked by default | Frontend | Field rules: `affirmation_required`, `aspiration_text`, `contact_detail`, `too_long`, `invalid_characters` |
| one-liners:230 | validation ac-3.1 | A one-liner saved with the Affirmation unticked is refused | Backend | Field rules: `affirmation_required`, `aspiration_text`, `contact_detail`, `too_long`, `invalid_characters` |
| one-liners:236 | validation ac-3.2 ac-1.8 | The API refuses an added fact whose request does not carry the Affirmation | Backend | Field rules: `affirmation_required`, `aspiration_text`, `contact_detail`, `too_long`, `invalid_characters` |
| one-liners:248 | validation ac-3.2 | An Affirmation sent as false is refused like a missing one | Backend | Field rules: `affirmation_required`, `aspiration_text`, `contact_detail`, `too_long`, `invalid_characters` |
| one-liners:254 | happy ac-3.2 | The Affirmation state and its time are stored with the fact | Backend | Field rules: `affirmation_required`, `aspiration_text`, `contact_detail`, `too_long`, `invalid_characters` |
| one-liners:259 | happy ac-3.2 ac-4.1 | The Affirmation of an edited one-liner shows as already given | Frontend | Field rules: `affirmation_required`, `aspiration_text`, `contact_detail`, `too_long`, `invalid_characters` |
| one-liners:266 | sad ac-3.2 ac-4.1 | An edit that changes only the text keeps the original Affirmation time | Both | Field rules: `affirmation_required`, `aspiration_text`, `contact_detail`, `too_long`, `invalid_characters` |
| one-liners:276 | validation ac-3.3 | A one-liner with an aspiration phrase is refused with the fixed message | Both | Field rules: `affirmation_required`, `aspiration_text`, `contact_detail`, `too_long`, `invalid_characters` |
| one-liners:291 | validation ac-3.3 | The phrase check ignores case and works inside a longer sentence | Both | Field rules: `affirmation_required`, `aspiration_text`, `contact_detail`, `too_long`, `invalid_characters` |
| one-liners:302 | validation ac-3.3 ac-1.8 | The API runs the phrase check for a request that bypasses the form | Both | Field rules: `affirmation_required`, `aspiration_text`, `contact_detail`, `too_long`, `invalid_characters` |
| one-liners:307 | boundary ac-3.3 | A real-experience sentence that merely contains a similar word is not refused | Backend | **Decided** (OD-19, AC 3.3): refused, `aspiration_text`; whole word `learning` in `ASPIRATION_PHRASES` |
| one-liners:314 | happy ac-3.3 | The phrase check does not run on a skill-only fact | Both | Field rules: `affirmation_required`, `aspiration_text`, `contact_detail`, `too_long`, `invalid_characters` |
| one-liners:321 | validation ac-3.3 | The phrase check runs again on an edited one-liner | Both | Field rules: `affirmation_required`, `aspiration_text`, `contact_detail`, `too_long`, `invalid_characters` |
| one-liners:332 | validation ac-2.5 ac-9.4 | Markup in a one-liner is stored as plain text and shown escaped | Both | POST/PATCH one_liner; `roles`, role rules, `term_not_named`, `one_liner_limit` |
| tick:50 | happy ac-1.1 | The "Not in your profile" line lists each gap term as its own tickable item | Frontend | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:57 | happy ac-1.1 | The link to the Career Profile may remain as a secondary line | Frontend | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:62 | empty ac-1.1 | An Application whose documents have no gap terms shows no tickable items | Frontend | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:69 | sad ac-1.1 ac-4.2 | A Frozen Application shows its gap terms but no tick controls | Frontend | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:80 | happy ac-1.2 ac-3.1 | Ticking one term stores one skill-only fact with the term as its text | Backend | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:87 | happy ac-1.2 | Several terms ticked and saved in one action each become their own fact | Both | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:93 | happy ac-1.2 ac-1.3 | The fact text is the gap term as the posting words it, not as the Candidate would type it | Both | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:99 | validation ac-1.2 | Saving with nothing ticked stores nothing | Backend | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:105 | validation ac-1.2 | A term that is not a gap term of this Application cannot be ticked | Both | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:111 | validation ac-1.2 | A skill-only fact whose text differs from the gap term it answers is refused | Backend | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:117 | validation ac-1.2 | A skill-only fact that carries a sentence or a role is refused | Backend | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:123 | sad ac-1.2 | A multi-tick save in which one term is refused stores none of them | Backend | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:134 | happy ac-1.3 | A saved term moves from "Not in your profile" to "Added for this job" | Both | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:140 | happy ac-1.3 | The ATS keyword coverage counts the ticked term and no AI call is made | Frontend | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:147 | happy ac-1.3 ac-5.6 | The ATS score of the existing documents is shown as stale until regenerated | Frontend | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:153 | boundary ac-1.3 | Ticking every gap term leaves an empty "Not in your profile" list | Frontend | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:159 | sad ac-1.3 | The recompute is from the Career Profile in use plus added facts, not from a newer draft | Backend | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:166 | sad ac-1.3 | A gap term the approved Career Profile already states is not listed after the recompute | Frontend | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:177 | happy ac-1.4 | Adding a sentence and a role to a ticked term changes its kind and keeps one fact | Both | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:185 | happy ac-1.4 | The upgraded fact keeps its gap term and its creation time | Both | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:192 | validation ac-1.4 ac-2.1 | Saving a sentence without a role on a ticked term is refused and the fact stays skill-only | Backend | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:199 | sad ac-1.4 ac-4.2 | A sentence cannot be added to a skill-only fact of a Frozen Application | Both | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:211 | empty ac-1.5 | An Application with no documents yet has no gap list and offers free entry | Frontend | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:218 | empty ac-1.5 | A pasted posting whose keywords are not known has no gap list | Frontend | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:225 | sad ac-1.5 | The gap list is read from the Application's current ATS result | Frontend | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:232 | sad ac-1.5 | A tick request on an Application with no ATS result is refused | Backend | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:243 | happy ac-1.6 ac-4.1 | Un-ticking a saved skill-only term removes its fact and returns it to the gap list | Frontend | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:250 | sad ac-1.6 ac-4.2 | Un-ticking is refused on a Frozen Application | Backend | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:258 | sad ac-1.6 ac-4.4 | Un-ticking is refused while documents are generating | Backend | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:266 | duplicate ac-1.6 | Un-ticking a term that is already gone does nothing harmful | Both | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:274 | boundary ac-1.6 | Un-ticking a term whose fact was upgraded to a one-liner removes the one-liner | Both | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:285 | happy ac-1.7 | A twelve-term gap list can be ticked in full | Frontend | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:292 | boundary ac-1.7 | The tenth one-liner fact is accepted | Both | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:298 | boundary ac-1.7 | The eleventh one-liner fact is refused with a message naming the limit | Both | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:305 | boundary ac-1.7 | Skill-only facts do not count toward the 10 one-liner limit | Frontend | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:311 | boundary ac-1.7 | Upgrading a skill-only fact to a one-liner counts as the tenth, not the eleventh | Frontend | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:317 | boundary ac-1.7 | Upgrading a skill-only fact is refused when it would be the eleventh one-liner | Backend | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:324 | boundary ac-1.7 | The fortieth skill-only fact is accepted | Both | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:330 | boundary ac-1.7 | The forty-first skill-only fact is refused by the safety ceiling | Backend | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:337 | boundary ac-1.7 | A multi-tick save that would pass the ceiling stores none of its terms | Backend | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:348 | validation ac-1.8 ac-1.7 | A request that bypasses the web form cannot pass the one-liner limit | Both | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:355 | validation ac-1.8 ac-3.2 | A request that bypasses the web form cannot skip the Affirmation | Both | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:361 | validation ac-1.8 ac-2.1 | A request that bypasses the web form cannot add a one-liner without a role | Both | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:367 | happy ac-1.8 | The same controls work on mobile and desktop | Both | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:383 | duplicate ac-1.9 | Ticking a term that is already added is refused | Backend | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:390 | duplicate ac-1.9 | The duplicate check ignores case and surrounding spaces | Both | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:404 | duplicate ac-1.9 | A double-tapped save stores one fact | Both | POST skill_only items; `postingGaps`; field codes `term_not_a_gap`/`duplicate`/`skill_only_limit` |
| tick:409 | concurrent ac-1.9 ac-4.5 | Two simultaneous ticks of the same term store one fact | Backend | `expectedVersion` under row lock; loser 409 `added_facts_conflict`, web refetches |

Tally: Backend 164, Frontend 57, Both 101. A Backend row still needs the web to show its result where the scenario has a "Then the page shows"; the owner named is the one whose code makes the scenario pass or fail.

## Backend risks

- **Live Match on every read.** `application-match.ts` runs on each detail and view GET. It is pure and has no AI call, but it parses the stored posting Match each time. If profiling shows a cost, cache by `(application_id, added_facts_version, career_profile_version)`; the contract does not change.
- **Two writes in one request.** Saving to the profile runs after the fact's transaction commits. A crash between the two leaves the fact stored and the draft without it; the response never arrives and the next GET shows `profile: null`. Accepted (gherkin career-profile-save `:74` holds within the request).
- **Union with no discriminator.** `fieldErrors` relies on the `source` literal and strictness to tell members apart; a future member without `source` must stay strict.
- **Wording drift.** The skill-only `text` is the gap's own wording; if a regeneration rewrites `ats.gaps`, an older fact's term may fall out of the gap list. It stays stored and citable; it just no longer closes a live gap.

## TL;DR

- Contract **v1.32.0**, new `packages/contracts/src/added-facts.ts`, all behind `ADDED_FACTS_ENABLED` (off: five new routes 404 `not_found` from an `onRequest` hook, new keys absent, otherwise v1.31.0 behaviour except the `documents_stale` check r1 keeps, A-11).
- Routes: `GET`/`POST /v1/applications/{id}/added-facts` (batch of 1 to 40 ticks or one-liners, `profileSave` per item), `PATCH`/`DELETE …/added-facts/{factId}` (edit, or skill-only upgrade to one-liner; remove), `POST …/added-facts/confirm` (confirms and queues, returns `Submission`).
- `AddedFactsView` (also `ApplicationDetail.addedFacts`) carries `version`, `editable`, `frozenReason`, `busyReason`, `profileVersion` plus `roles {sectionId,title,employer,period}`, facts (kind, text, term, role, saveToProfile, profile `draft|approved` marker, usedInDocuments), `postingGaps {available,terms}`, `counts`/`limits` (10 one-liners, 40 skill-only, 300 chars), `documentsStale`, `addedFactsCited`, `match {posting, withAdded, lifted, covers[kind]}` and `confirmation {state: not_required|needs_documents|stale|required|confirmed, voided, confirmedAt}`. `TailoredDocument.addedFactsUsed` is optional. The blocked alert's "Add a fact about {term}" derives from `blockedClaimCause === "unsupported_terms"` and `addedFacts.editable`.
- Concurrency: `expectedVersion` equals the counter under a `FOR UPDATE` row lock; otherwise 409 `added_facts_conflict` and the web refetches. All-or-nothing validation; a no-op PATCH is 200 with the counter unchanged; a repeat confirm is idempotent.
- Errors: 8 new codes (`added_facts_frozen|busy|conflict|not_lifted|confirmation_required`, `documents_stale` 409; `added_facts_invalid|limit` 422 with `fieldErrors {source:"added_facts", field, position, problem}`). New blocked causes `skill_only_in_bullet` and `added_fact_hedge`; new drop details `documents_stale` and `added_facts_unconfirmed`.
- MSW examples E1 to E11, fixture builders, 8 contract tests, the changelog row text, and the deploy order (migration 0042, then api and worker with the flag off, then web, then the flag).
- Spec map: 322 scenarios (Backend 164, Frontend 57, Both 101); outcomes set by owner decisions are marked **Decided**.
- Blockers: **BLOCKER[architect]**, default applied in each case: A-1 (flag off answers 404), A-4 (submitting is busy, not Frozen), A-5 (`added_facts_busy`), A-6 (confirmation kept on mutation, for `voided`), A-7 (`role_snapshot jsonb`), A-8 (`added_fact_hedge` is its own cause), A-9 (`unknown_term` dropped, `invalid_characters` added), A-10 (`postingGaps {available, terms}`). **BLOCKER[copywriter]**: cards for the two new causes, plus copy for `invalid_characters` and for the `draft_unavailable` and `failed` save outcomes. No BLOCKER[product-manager].
