# EPIC-0009 Frontend implementation brief: Blocked claim detail

Author: Frontend Engineer, design sub-agent (OD-6: this is a brief, not code). Reader: the orchestrator, who writes the product code from it and has not read the design spec.
Worktree: `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0009-blocked-claim`, branch `epic-0009/blocked-claim-detail`, base `origin/main` `3d36603b`. Web package: `@eve/web` (`apps/web`). Contract package: `@eve/contracts`.

Inputs read: `api-contract.md`, `architecture.r2.md`, `owner-decisions.md` (OD-1 to OD-6 override the architecture), `prd.r2.md`, `copy-deck.md`, `design-spec.r2.md`, `gherkin/blocked-claim-detail.r1.feature`, plus the web code named below.

Do not run `pnpm install` (dependencies are installed). Do not edit anything under `packages/contracts` (the backend task owns it; `documents.ts` and `blocked-claim.spec.ts` are already on disk). All paths below are relative to `apps/web/src` unless they start with `packages/` or `epics/`.

---

## 0. Work order and what the user sees

The only visible change is inside the existing `C-DOC-3` alert on `/applications/:applicationId`. There is no new route, page, link, action or dialog. Order of work (each step ends green before the next):

| # | Step | Section |
|---|---|---|
| 0 | Build the contract `dist` (it does not exist yet) | 7.1 |
| 1 | `entities/application/model/blocked-claim.ts` (new) | 2.1 |
| 2 | `application.ts`, `application-repository.ts`, entity `index.ts` | 2.2 to 2.4 |
| 3 | `copy.ts` | 1 |
| 4 | `document-blocked-alert.tsx` and the page call | 3, 4 |
| 5 | Fixtures and the two fake edits | 5 |
| 6 | Tests | 6 |
| 7 | Rewrite the two old assertions, then run everything | 7 |

**Rules that bind every file below (security, from the contract):**
- `claim` and every term are untrusted model output. Render them only as React text children. Never `dangerouslySetInnerHTML`, Markdown, a URL, `href`, `className`, `style`, `title`, `aria-label`, `id`, or a `RegExp` built from them. Each term goes inside `<bdi>`.
- The raw `blockedClaimCause` string is never rendered, logged or stored in component state. It is narrowed once in the entity, and only the narrowed value (or `null`) travels on.
- Terms and the count are honoured only for `unsupported_terms`, `number_order` and `no_fact` (architecture D2a layer 4). Both the mapper and the component check this. Cause decides first, then the counts.
- Names `blockedClaimCause`, `blockedClaimTerms`, `blockedClaimMoreTerms`, `BlockedClaimCause`, `BLOCKED_CLAIM_*` may appear only in: `packages/contracts`, `entities/application`, `components/application-record`, `pages/application-detail`, `shared/testing`, and test files. Do not import them from any other slice (a QA guard test fails otherwise).

---

## 1. Software copy (`entities/application/model/copy.ts`)

### 1.1 What changes

In `applicationCopy` (currently lines 19 to 25) replace the whole `blocked` object. Delete `blocked.text` and `blocked.claim` (the `Claim: "…"` format and the retired sentence). `applicationCopy.blocked.title` keeps the value `"Document blocked"`.

Add two imports at the top of the file (the file has `verbatimModuleSyntax`, so use `type` where needed):

```ts
import { BLOCKED_REASON_SLOT, type BlockedClaimCause, type BlockedReasonSlot } from "./blocked-claim"
```

### 1.2 Module-level helpers (above `export const applicationCopy`)

```ts
/** `{document}` in the blocked copy. Lower case, mid-sentence (same two words C-DOC-15 uses). */
const blockedDocumentWord = (document: DocumentKind): string => (document === "resume" ? "resume" : "cover letter")

/**
 * Fills `{document}` and `{count}`. A replacer FUNCTION, not a replacement string, so a `$` in a value is never special.
 * A placeholder with no value is left as written (a missing value shows up in tests, not as "undefined").
 */
const fillBlocked = (template: string, values: { document?: string; count?: string }): string =>
  template.replace(/\{(document|count)\}/g, (match, key: "document" | "count") => values[key] ?? match)

/** English plural form for the label and overflow pairs: 1 is `one`, everything else (0, 2, 21) is `other`. */
const pluralForm = (n: number): "one" | "other" => (n === 1 ? "one" : "other")

type PluralForms = Record<"one" | "other", string>
```

### 1.3 Tables (also module level, above `applicationCopy`)

These are the strings, exactly as in `copy-deck.md`. Straight apostrophes, no em dashes.

```ts
/** copy-deck rows 2 to 9. One slot per stored cause, plus `fallback`. `{document}` appears exactly once in each. */
const BLOCKED_REASON = {
  unsupportedTerms: "Part of the {document} claims more than the facts it cites can back up, so the Application didn't go ahead.",
  numberOrder: "Part of the {document} has numbers that don't all come from one cited fact, in that fact's order, so the Application didn't go ahead.",
  noFact: "Part of the {document} cited no Career Profile fact, so nothing backs up what it says. The Application didn't go ahead.",
  contactDetail: "Part of the {document} included contact details, and Eve adds those only in its header. The Application didn't go ahead.",
  namesTarget: "Part of the {document} named the employer or the role, and Eve writes those names itself. The Application didn't go ahead.",
  unknownFact: "Part of the {document} cited a fact that wasn't among the approved facts Eve wrote from. The Application didn't go ahead.",
  notConfirmed: "Eve couldn't confirm the meaning of this part of the {document}, so the Application didn't go ahead. A new run can give a different result.",
  fallback: "The {document} didn't pass one of Eve's checks, so the Application didn't go ahead. This page can't say which one.",
} satisfies Record<BlockedReasonSlot, string>

/** copy-deck rows 10, 11: identical on purpose (no noun in the label changes with the count). */
const BLOCKED_TERMS_LABEL = { one: "Flagged by Eve", other: "Flagged by Eve" } satisfies PluralForms
/** copy-deck rows 12, 13: `number_order` only. */
const BLOCKED_NUMBERS_LABEL = { one: "Number Eve checked", other: "Numbers Eve checked" } satisfies PluralForms
/** copy-deck rows 14, 15. `{count}` is the only placeholder. No reason is given for the drop (cap or length). */
const BLOCKED_OVERFLOW = { one: "{count} flagged item isn't shown.", other: "{count} flagged items aren't shown." } satisfies PluralForms
```

Why this makes a missing key a compile error:
- `BlockedReasonSlot` is derived in `blocked-claim.ts` from `BLOCKED_REASON_SLOT` (section 2.1), which is a `Record<BlockedClaimCause, …>`. A cause added to the contract breaks that map first (missing key). A slot with no sentence breaks `satisfies Record<BlockedReasonSlot, string>` here. A sentence with no slot breaks it too (excess property).
- Manual check after writing: delete one line from `BLOCKED_REASON`, run `pnpm --filter @eve/web typecheck`, see the error, put it back.

### 1.4 The `blocked` object inside `applicationCopy`

```ts
  /** C-DOC-3 (EPIC-0009). Keys mirror copy-deck.md: application.blocked.<key>. */
  blocked: {
    title: "Document blocked",
    reason: BLOCKED_REASON,
    terms: { label: BLOCKED_TERMS_LABEL, overflow: BLOCKED_OVERFLOW },
    numbers: { label: BLOCKED_NUMBERS_LABEL },
    claim: { label: "The part that was blocked" },
    /** The sentence for a cause (`null` = absent, null or unknown on the wire = fallback), with `{document}` filled. */
    reasonText: (cause: BlockedClaimCause | null, document: DocumentKind): string =>
      fillBlocked(BLOCKED_REASON[cause === null ? "fallback" : BLOCKED_REASON_SLOT[cause]], { document: blockedDocumentWord(document) }),
    /** The list label: the numbers form for `number_order`, the neutral terms form otherwise. `count` = how many are listed. */
    listLabel: (cause: BlockedClaimCause | null, count: number): string =>
      (cause === "number_order" ? BLOCKED_NUMBERS_LABEL : BLOCKED_TERMS_LABEL)[pluralForm(count)],
    /** The overflow line with `{count}` filled. Call it only when count > 0. */
    overflowText: (count: number): string => fillBlocked(BLOCKED_OVERFLOW[pluralForm(count)], { count: String(count) }),
  },
```

Key table (these 16 are the authoritative keys; code references them, never the prose):

| Deck key | Code path |
|---|---|
| `title` | `applicationCopy.blocked.title` |
| `reason.unsupportedTerms` … `reason.fallback` (8) | `applicationCopy.blocked.reason.<key>`; call sites use `reasonText(cause, document)` |
| `terms.label.one`, `.other` | `applicationCopy.blocked.terms.label.one` / `.other`; call sites use `listLabel` |
| `numbers.label.one`, `.other` | `applicationCopy.blocked.numbers.label.one` / `.other`; via `listLabel` |
| `terms.overflow.one`, `.other` | `applicationCopy.blocked.terms.overflow.one` / `.other`; via `overflowText` |
| `claim.label` | `applicationCopy.blocked.claim.label` |

`reasonText` reads `BLOCKED_REASON_SLOT[cause]` and the map returns a slot string. If `BLOCKED_REASON_SLOT` has no entry for a runtime value (it cannot: `cause` is already narrowed), TypeScript guarantees this at compile time.

No other copy changes. `C-DOC-7` badge, `C-DOC-13` ("Generate again", "Starting…"), `C-DOC-14` and `C-ERR-2` are untouched.

---

## 2. Entity: model, mapper, types

### 2.1 New file `entities/application/model/blocked-claim.ts`

```ts
import { BLOCKED_CLAIM_TERMS_CAUSES, blockedClaimCauseSchema, type BlockedClaimCause } from "@eve/contracts"

export type { BlockedClaimCause }

/** The causes that may carry terms and a count (contract BLOCKED_CLAIM_TERMS_CAUSES). */
export type BlockedTermsCause = (typeof BLOCKED_CLAIM_TERMS_CAUSES)[number]

/**
 * Cause to copy slot. `Record<BlockedClaimCause, …>` is the compile-time guard: a cause added to the contract does not
 * compile until it has a slot here (and then a sentence in copy.ts, which is `satisfies Record<BlockedReasonSlot, string>`).
 */
export const BLOCKED_REASON_SLOT = {
  unsupported_terms: "unsupportedTerms",
  number_order: "numberOrder",
  no_fact: "noFact",
  contact_detail: "contactDetail",
  names_target: "namesTarget",
  unknown_fact: "unknownFact",
  not_confirmed: "notConfirmed",
} as const satisfies Record<BlockedClaimCause, string>

/** The eight copy slots: one per stored cause, plus the fallback for null, absent or unknown. */
export type BlockedReasonSlot = (typeof BLOCKED_REASON_SLOT)[BlockedClaimCause] | "fallback"

const TERMS_CAUSES: ReadonlySet<BlockedClaimCause | null> = new Set(BLOCKED_CLAIM_TERMS_CAUSES)

/**
 * Layer 4 of the four-layer rule: terms and the count belong to these three causes only.
 * `null` (fallback) is never a terms cause.
 */
export function isBlockedTermsCause(cause: BlockedClaimCause | null): cause is BlockedTermsCause {
  return TERMS_CAUSES.has(cause)
}

/**
 * The wire cause is a bounded string, not an enum. Absent, null or any string this build does not know becomes `null`,
 * which shows the fallback. Never throws, and the raw string goes no further than this function.
 */
export function narrowBlockedCause(raw: unknown): BlockedClaimCause | null {
  const parsed = blockedClaimCauseSchema.safeParse(raw)
  return parsed.success ? parsed.data : null
}
```

Notes for the implementer:
- `as const satisfies …` needs TypeScript 4.9 or newer (the repo already uses `satisfies` in `copy.ts`).
- `BLOCKED_CLAIM_TERMS_CAUSES` is declared `as const satisfies readonly BlockedClaimCause[]`, so `new Set(BLOCKED_CLAIM_TERMS_CAUSES)` types as `Set<"unsupported_terms" | "number_order" | "no_fact">`. If TypeScript refuses the assignment to `ReadonlySet<BlockedClaimCause | null>` write `new Set<BlockedClaimCause | null>(BLOCKED_CLAIM_TERMS_CAUSES)`.
- This file imports `@eve/contracts` at runtime, like `model/submission.ts` already does. No react-query, no `@/shared/api`.

### 2.2 `entities/application/model/application.ts` (line 90)

Add an import near the top: `import type { BlockedClaimCause } from "./blocked-claim"`.

Replace the `blocked` member of `Application`:

```ts
  /** Set only in `documents_blocked` with a blocked document (C-DOC-3). */
  readonly blocked: {
    readonly document: DocumentKind
    readonly claim: string | null
    /** v1.30.0: narrowed. `null` = the fallback (absent, null or unknown on the wire). Never the raw wire string. */
    readonly cause: BlockedClaimCause | null
    /** The flagged words or numbers as written, in wire order. `[]` unless `cause` is a terms cause (layer 4). */
    readonly terms: readonly string[]
    /** Located terms not listed (past 20, or over 120 units). `0` unless `cause` is a terms cause (layer 4). */
    readonly moreTerms: number
  } | null
```

No other type in the file changes. `ApplicationDetail extends Application` picks it up.

### 2.3 `entities/application/api/application-repository.ts` (line 96)

Add to the imports from `"../model/…"`:

```ts
import { isBlockedTermsCause, narrowBlockedCause } from "../model/blocked-claim"
```

In `toApplication` replace the line

```ts
blocked: body.state === "documents_blocked" && body.blockedDocument ? { document: body.blockedDocument, claim: body.blockedClaim } : null,
```

with `blocked: toBlocked(body),` and add this function directly below `toApplication` (same file, not exported):

```ts
/** C-DOC-3 data. Layer 4: terms and the count survive only for a terms cause; everything else is zeroed. */
function toBlocked(body: ApplicationSummary): Application["blocked"] {
  if (body.state !== "documents_blocked" || !body.blockedDocument) return null
  const cause = narrowBlockedCause(body.blockedClaimCause)
  const termsKind = isBlockedTermsCause(cause)
  return {
    document: body.blockedDocument,
    claim: body.blockedClaim,
    cause,
    terms: termsKind ? [...(body.blockedClaimTerms ?? [])] : [],
    moreTerms: termsKind ? (body.blockedClaimMoreTerms ?? 0) : 0,
  }
}
```

Behaviour table (this is what the mapper test pins, section 6.2):

| Wire | `cause` | `terms` | `moreTerms` |
|---|---|---|---|
| no keys / all three `null` | `null` | `[]` | `0` |
| `"some_future_kind"` + terms + count | `null` | `[]` | `0` (L4 zeroes them) |
| `"not_confirmed"` (or `contact_detail`, `names_target`, `unknown_fact`) + terms + count | that cause | `[]` | `0` |
| terms cause, terms keys absent | that cause | `[]` | `0` |
| terms cause, `[]` and `1` | that cause | `[]` | `1` |
| terms cause, 20 terms and `6` | that cause | the 20, copied | `6` |
| state not `documents_blocked`, or `blockedDocument` null | (whole `blocked` is `null`) | | |

`toListApplication`, `toDetail` and both mappers in `submission-repository.ts` go through `toApplication`, so none needs an edit. The copy (`[...]`) means the entity never aliases the response array.

### 2.4 `entities/application/index.ts`

Add after the existing `./model/application` export block:

```ts
export type { BlockedClaimCause, BlockedReasonSlot } from "./model/blocked-claim"
export { isBlockedTermsCause } from "./model/blocked-claim"
```

`narrowBlockedCause` and `BLOCKED_REASON_SLOT` stay internal (tests import them relatively from inside the slice). Components get what they need from the index only, as the lint boundary requires.

---

## 3. `DocumentBlockedAlert`

File: `components/application-record/ui/document-blocked-alert.tsx` (rewrite). `components/application-record/index.ts` already exports it; no change there.

### 3.1 Props

```ts
export interface DocumentBlockedAlertProps {
  document: DocumentKind
  /** The blocked text. `null` or empty: no claim label, no quote. Plain text only. */
  claim: string | null
  /** Narrowed by the entity. `null` renders the fallback sentence. */
  cause: BlockedClaimCause | null
  /** As returned (wire order). Only honoured for a terms cause. Not sorted, de-duplicated, capped or re-counted here. */
  terms: readonly string[]
  /** Located terms not listed. Only honoured for a terms cause. */
  moreTerms: number
}
```

All five are required (a page that forgets one is a compile error). No company or role prop (R2-2). No `className` prop.

### 3.2 Imports

```ts
import { CircleX } from "lucide-react"
import { useId } from "react"

import { applicationCopy, isBlockedTermsCause, type BlockedClaimCause, type DocumentKind } from "@/entities/application"
import { Alert, AlertDescription, AlertTitle } from "@/shared/ui/alert"
import { cn } from "cn"
```

Allowed by the lint boundaries: entities through the slice `index.ts`, `shared` anywhere. Do not import `@tanstack/react-query` or `@/shared/api` here (rule `no-restricted-imports` on non-page `.tsx`). The file must export only the component and the props type (`react-refresh/only-export-components`).

### 3.3 Derived values

```ts
const labelId = useId()
const termsKind = isBlockedTermsCause(cause)          // layer 4, again here: cause decides first
const showList = termsKind && terms.length > 0
const showOverflow = termsKind && moreTerms > 0       // independent of showList (an empty list can still overflow, OD-4)
```

### 3.4 Render tree (exact, in this order; DOM order equals visual order)

```tsx
<Alert variant="destructive">
  <CircleX aria-hidden="true" />
  <AlertTitle>{applicationCopy.blocked.title}</AlertTitle>
  <AlertDescription className="flex min-w-0 max-w-[72ch] flex-col gap-3 text-pretty [overflow-wrap:anywhere] [&_p:not(:last-child)]:mb-0">
    <p>{applicationCopy.blocked.reasonText(cause, document)}</p>

    {(showList || showOverflow) && (
      <div className="flex flex-col gap-1.5">
        {showList && (
          <>
            <p id={labelId} className="text-[13px] font-medium">{applicationCopy.blocked.listLabel(cause, terms.length)}</p>
            <ul role="list" aria-labelledby={labelId} className="flex list-none flex-wrap gap-1.5">
              {terms.map((term, index) => (
                <li
                  key={`${index}:${term}`}
                  className={cn(
                    "max-w-full border border-border px-2 py-0.5 text-[13px] font-medium text-foreground [overflow-wrap:anywhere]",
                    term.length > 32 ? "rounded-[10px]" : "rounded-full"
                  )}
                >
                  <bdi>{term}</bdi>
                </li>
              ))}
            </ul>
          </>
        )}
        {showOverflow && <p>{applicationCopy.blocked.overflowText(moreTerms)}</p>}
      </div>
    )}

    {claim && (
      <div className="flex flex-col gap-1.5">
        <p className="text-[13px] font-medium">{applicationCopy.blocked.claim.label}</p>
        <blockquote className="border-l-2 border-primary/30 pl-3 text-sm leading-normal whitespace-pre-line text-foreground [overflow-wrap:anywhere]">
          {claim}
        </blockquote>
      </div>
    )}
  </AlertDescription>
</Alert>
```

Rules this tree implements (each one is tested in section 6):
1. **Order:** icon, title, reason, then (label, list, overflow) when present, then (claim label, quote) when present. Cause first, then count: the `termsKind` check wraps everything about terms.
2. **Which causes show a list:** `unsupported_terms`, `number_order`, `no_fact`, and only when `terms.length > 0`. All other causes and `null` never show a label, list or overflow line, whatever `terms` and `moreTerms` hold.
3. **Overflow line:** `<p>` after the `<ul>` (never inside it) when a terms cause has `moreTerms > 0`. With an empty list it stands alone under the reason, with no label and no empty `<ul>`. Plural: `.one` only when `moreTerms === 1`, `.other` otherwise. Do not state a reason for the drop and do not clamp or format the number.
4. **List label:** `listLabel(cause, terms.length)`: numbers form only for `number_order`; `.one` only when exactly one term is listed.
5. **Terms:** one `<li>` per term, text inside `<bdi>`, order as given, no `title`, no `aria-label`, no `tabIndex`, no `role="button"`, no hover or cursor classes. The `<ul>` is named by the visible label through `aria-labelledby` (so a screen reader says "Flagged by Eve, list, 3 items"). `role="list"` is explicit because Safari drops list semantics under `list-style: none`.
6. **Claim:** shown whenever a non-empty string is stored, for every cause including the fallback. Label `claim.label` above a `<blockquote>` with the claim as the only child. No quote marks, no italics, never clamped. `whitespace-pre-line` keeps line breaks in plain text.
7. **No interactive element** anywhere inside the alert. "Generate again" stays outside it, in the page, unchanged.
8. **Alert primitive is unchanged** (`role="alert"` kept; design open question 1 defaults to keep).
9. **`C-DOC-7` badge:** untouched (see the discrepancy note in 7.3).

### 3.5 Page call (`pages/application-detail/ui/application-detail-page.tsx`, lines 257 to 262)

```tsx
{app.blocked && (
  <DocumentBlockedAlert
    document={app.blocked.document}
    claim={app.blocked.claim}
    cause={app.blocked.cause}
    terms={app.blocked.terms}
    moreTerms={app.blocked.moreTerms}
  />
)}
```

No other change in the page. `GenerateDocumentsButton isRetry` and the `FailureAlert` branch are as they are.

---

## 4. Layout (375px and 1280px)

No breakpoint, grid or page-layout change, and no new token, colour, component or CSS file. Everything is Tailwind v4 utilities that already exist in the codebase.

| Concern | How |
|---|---|
| Text column | `Alert` is a grid (`has-[>svg]:grid-cols-[auto_1fr]`): icon in column 1, title and description in column 2. At 375px (16px gutter) the text column is about 287px. |
| 72ch cap | One `max-w-[72ch]` on `AlertDescription`, which caps the reason, label, list, overflow line and quote together. At 1280px (content max 1120px) the alert spans the width and its text is capped at 72ch (about 600px at 14px). At 375px the cap does not bind. |
| Grid item can shrink | `min-w-0` on `AlertDescription` so a long unbroken term cannot widen the grid column. |
| Wrapping | `[overflow-wrap:anywhere]` on the description (inherited by the reason and overflow), repeated on each `<li>` and the `<blockquote>`. Pills have `max-w-full`. No horizontal scroll at 320 CSS px or 200% zoom. |
| Gaps | `gap-3` between reason, term block and claim block. `gap-1.5` (6px) between label and list, list and overflow line, claim label and quote, and between pills. |
| The existing `[&_p:not(:last-child)]:mb-4` from `AlertDescription` | Cancelled by the `[&_p:not(:last-child)]:mb-0` in the className (same variant, so `cn` keeps the later one). The old component did the same. Keep it, or the label `<p>` gets a 16px bottom margin. |
| Pills | `border border-border`, no fill, 13px, weight 500, `text-foreground` (a direct class beats the alert's inherited destructive text). Padding `px-2 py-0.5`. Radius: `rounded-full`, or `rounded-[10px]` when `term.length > 32` (plain length test, no measuring). |
| Colour | Reason, labels and overflow inherit `--destructive-text` from the alert. Pills and quote use `text-foreground`. The quote rule is `border-primary/30` (same as `profile-sections.tsx`). |
| Quote | `text-sm leading-normal` (14px / 1.5), `border-l-2 pl-3`. |
| Motion | None added. No transition on pills or the alert. |
| Generate again | Outside the alert, unchanged, `outline` variant. |

Render tree at both sizes is the same; only the wrap points differ. jsdom has no layout, so tests pin the classes (6.1 test 12), and the 375px / 1280px look is checked by eye in the dev server by the QA or Designer review, not by an automated test.

---

## 5. Fixtures and fakes (`shared/testing`)

### 5.1 New file `shared/testing/blocked-claim-fixtures.ts`

Copy the content verbatim from `api-contract.md`, section "Frontend MSW fixtures", "New file". It exports: `REDDIT_PARAGRAPH`, `ZETA_LINE`, `blockedReddit`, `blockedAtCap`, `blockedNotConfirmed`, `blockedBeforeRelease`, `blockedBeforeReleaseNulls`, `blockedFutureCause`, `blockedNoTermsKindWithTerms`, `blockedOverLength`. Notes:
- `ZETA` (the 26-word array) and the local `blocked` builder are intentionally **not** exported. `shared/testing/index.ts` already exports a `blocked` from `submission-api`; a second `blocked` would clash. Tests that need the 20 listed words read `blockedAtCap().blockedClaimTerms`.
- It imports `readyApplication` from `./documents-api` (one direction only; `documents-api.ts` must not import the fixtures).

### 5.2 `shared/testing/index.ts`

Append:

```ts
export {
  blockedAtCap,
  blockedBeforeRelease,
  blockedBeforeReleaseNulls,
  blockedFutureCause,
  blockedNoTermsKindWithTerms,
  blockedNotConfirmed,
  blockedOverLength,
  blockedReddit,
  REDDIT_PARAGRAPH,
  ZETA_LINE,
} from "./blocked-claim-fixtures"
```

### 5.3 `shared/testing/documents-api.ts`

1. **`readyApplication` (line ~108).** Add no default for the new keys (the real api sends none on a ready Application). Add one line to its doc comment: `Blocked fixtures add blockedClaimCause, blockedClaimTerms and blockedClaimMoreTerms via overrides (see blocked-claim-fixtures.ts).`
2. **Generate handler (line ~289).** Change the `Object.assign` to clear all five block fields. `undefined`, not `null`, so the JSON body leaves the keys out as the real api does:

```ts
Object.assign(app, {
  state: "generating",
  documents: [],
  blockedDocument: null,
  blockedClaim: null,
  blockedClaimCause: undefined,
  blockedClaimTerms: undefined,
  blockedClaimMoreTerms: undefined,
  failure: null,
})
```

   `nextGeneration` (line ~173) spreads `app` into the ready Application, so after this edit the ready Application carries no cause either. It needs no edit.
3. Nothing else in the file changes.

### 5.4 `shared/testing/controls-api.ts` (line 189, the delete-details fake)

The real `deleteDetailsLocked` nulls the claim and the three new columns; `summaryOf` then sends no cause for a row whose details were deleted. Add a module constant above `createControlsApi`:

```ts
/** What the api's deleteDetailsLocked clears (v1.30.0): the claim and, with it, the cause, terms and count. */
const CLEARED_BLOCK_DETAIL = { blockedClaim: null, blockedClaimCause: undefined, blockedClaimTerms: undefined, blockedClaimMoreTerms: undefined }
```

and change the line to:

```ts
Object.assign(
  app,
  applicationDetailSchema.parse({ ...app, roleTitle: null, documents: [], detailsDeletedAt: NOW, expiresOn: null, ...CLEARED_BLOCK_DETAIL }),
  CLEARED_BLOCK_DETAIL
)
```

The second `Object.assign` source is deliberate: if the schema's output omits an `undefined` key, the first source would not overwrite the stored value, and the stale cause would survive. Do not change `blockedDocument` (the api keeps it).

---

## 6. Tests

Conventions: Vitest + jsdom + Testing Library + `@testing-library/user-event`; `restoreMocks: true` is on. Each file below is new unless it says "edit". Lint boundary note: test files obey the same boundaries rule, so component and entity tests import entities through their index (or relatively inside the same slice) and `@/shared/testing` freely.

Expected output below is the exact text asserted. Use the literal strings (not `applicationCopy`) in at least the per-cause tables so a typo in `copy.ts` fails a test.

### 6.1 Component: `components/application-record/ui/document-blocked-alert.test.tsx`

Helper at the top:

```tsx
import { render, screen, within } from "@testing-library/react"
import { describe, expect, it } from "vitest"

import { DocumentBlockedAlert, type DocumentBlockedAlertProps } from "./document-blocked-alert"

const CLAIM = "I work well in remote teams."
const setup = (o: Partial<DocumentBlockedAlertProps> = {}) => {
  render(<DocumentBlockedAlert document="cover_letter" claim={CLAIM} cause="unsupported_terms" terms={[]} moreTerms={0} {...o} />)
  return screen.getByRole("alert")
}
const inOrder = (...els: Element[]) =>
  els.every((el, i) => i === 0 || (els[i - 1].compareDocumentPosition(el) & Node.DOCUMENT_POSITION_FOLLOWING) !== 0)
```

(The component is exported from the same folder via a relative import; `ui/index` is not needed.)

| # | Test | Setup | Expected |
|---|---|---|---|
| 1 | **One per cause** (`it.each`, 8 rows, `terms={[]} moreTerms={0}`) | rows below | the alert has the title `Document blocked`; the exact reason text is visible (`within(alert).getByText(text)`); the claim label `The part that was blocked` and the claim text are visible; there is no list (`within(alert).queryByRole("list")` is `null`) |
| 2 | **Layer 4 at the component** (`it.each` over `contact_detail`, `names_target`, `unknown_fact`, `not_confirmed`, `null`) | `terms={["led","Zorvex"]} moreTerms={3}` | the same reason text as test 1 for that row; `queryByRole("list")` is `null`; `queryByText("Flagged by Eve")` is `null`; `queryByText(/flagged item/)` is `null`; `alert` does not contain `"led"` outside the claim (the claim here is `CLAIM`, which has no `led`) |
| 3 | **Terms list, 1 term** | `cause="unsupported_terms"`, `terms={["remote"]}`, `moreTerms={0}` | `getByRole("list", { name: "Flagged by Eve" })` exists; exactly 1 `listitem` with text `remote`; that `listitem` contains a `bdi` element whose text is `remote`; `queryByText(/flagged item/)` is `null` |
| 4 | **Terms list, many** | `cause="no_fact"`, `terms={["Kubernetes","10","years"]}`, `moreTerms={0}` | list named `Flagged by Eve`; 3 `listitem`s in the order `Kubernetes`, `10`, `years` |
| 5 | **Numbers label, both forms** | `cause="number_order"`, `terms={["2","3"]}` then `terms={["2"]}` (two renders, `unmount()` between) | list named `Numbers Eve checked` for two, `Number Eve checked` for one |
| 6 | **Overflow plural forms** | `cause="unsupported_terms"`, `terms={["remote"]}` with `moreTerms` 1, 2 and 5 | `1 flagged item isn't shown.`, `2 flagged items aren't shown.`, `5 flagged items aren't shown.` |
| 7 | **Empty list with a count** (OD-4) | `cause="unsupported_terms"`, `terms={[]}`, `moreTerms={1}` | reason text present; `1 flagged item isn't shown.` present; `queryByRole("list")` is `null`; `queryByText("Flagged by Eve")` is `null`; claim present; `inOrder(reason, overflow, claimLabel, quote)` is true |
| 8 | **21 terms** (no client cap or re-count) | `cause="unsupported_terms"`, `terms` = 21 distinct strings (`Term1` … `Term21`), `moreTerms={4}` | `within(list).getAllByRole("listitem")` has length 21 in the given order; `4 flagged items aren't shown.` present after the list; no text like `21` or `20` is invented |
| 9 | **Angle brackets and Markdown render as text** | `claim='<script>alert(1)</script> I **led** teams. [x](javascript:alert(1))'`, `terms={['<img src=x onerror="alert(1)">', "[click](https://evil.example)"]}`, `cause="unsupported_terms"` | `alert.querySelector("img, script, a, strong, b, em")` is `null`; `within(list).getAllByRole("listitem")[0]` has `textContent` exactly `<img src=x onerror="alert(1)">`; `alert.querySelector("blockquote")!.textContent` equals the claim string exactly; `alert.querySelectorAll("bdi")` has length 2; `alert.querySelector("[title]")` is `null`; no element has an attribute containing `evil.example` or `onerror` (check `alert.innerHTML` does not contain `<img`) |
| 10 | **Reading order** | `cause="no_fact"`, `terms={["Kubernetes"]}`, `moreTerms={2}` | `inOrder(title, reason, listLabel, list, overflow, claimLabel, quote)` is true, where `title = getByText("Document blocked")`, `listLabel = getByText("Flagged by Eve")`, `quote = alert.querySelector("blockquote")` |
| 11 | **No claim** | `claim={null}` and `claim=""` (two renders) with `cause={null}` | title and fallback reason present; `queryByText("The part that was blocked")` is `null`; `alert.querySelector("blockquote")` is `null` |
| 12 | **Layout classes** | `terms={["short", "x".repeat(33), "y".repeat(32)]}`, `cause="unsupported_terms"` | description (`alert.querySelector('[data-slot="alert-description"]')`) has classes `max-w-[72ch]` and `min-w-0`; the `listitem` for `short` and for the 32-char term have class `rounded-full`; the 33-char term has `rounded-[10px]` and not `rounded-full`; each `listitem` has class `max-w-full` |
| 13 | **Nothing interactive** | any terms cause with terms | `within(alert).queryAllByRole("button")`, `queryAllByRole("link")` and `queryAllByRole("textbox")` are all empty; no `listitem` has a `tabindex` attribute |
| 14 | **Icon is decorative** | any | `alert.querySelector("svg")` has `aria-hidden="true"` |

Test 1 rows (`cause`, `document`, expected text). The first column of the expectation is the full sentence, no truncation:

| cause | document | text |
|---|---|---|
| `unsupported_terms` | `cover_letter` | `Part of the cover letter claims more than the facts it cites can back up, so the Application didn't go ahead.` |
| `number_order` | `resume` | `Part of the resume has numbers that don't all come from one cited fact, in that fact's order, so the Application didn't go ahead.` |
| `no_fact` | `resume` | `Part of the resume cited no Career Profile fact, so nothing backs up what it says. The Application didn't go ahead.` |
| `contact_detail` | `cover_letter` | `Part of the cover letter included contact details, and Eve adds those only in its header. The Application didn't go ahead.` |
| `names_target` | `cover_letter` | `Part of the cover letter named the employer or the role, and Eve writes those names itself. The Application didn't go ahead.` |
| `unknown_fact` | `resume` | `Part of the resume cited a fact that wasn't among the approved facts Eve wrote from. The Application didn't go ahead.` |
| `not_confirmed` | `cover_letter` | `Eve couldn't confirm the meaning of this part of the cover letter, so the Application didn't go ahead. A new run can give a different result.` |
| `null` (fallback) | `cover_letter` | `The cover letter didn't pass one of Eve's checks, so the Application didn't go ahead. This page can't say which one.` |

`getByText(text)` with a string matches the whole element text exactly after whitespace normalisation, which is what we want (the reason sits alone in its `<p>`).

### 6.2 Mapper: `entities/application/api/blocked-claim-mapper.test.ts`

Imports: `toApplication`, `fetchApplications` from `./application-repository`; `narrowBlockedCause` from `../model/blocked-claim`; fixtures and `readyApplication`, `createDocumentsApi`, `server` from `@/shared/testing`.

`it.each` table, each calls `toApplication(fixture).blocked` and asserts `toEqual` on the whole object:

| Fixture | Expected `blocked` |
|---|---|
| `blockedReddit()` | `{ document: "cover_letter", claim: REDDIT_PARAGRAPH, cause: "unsupported_terms", terms: ["remote"], moreTerms: 0 }` |
| `blockedNotConfirmed()` | `{ document: "cover_letter", claim: "I mentored 6 junior developers through the year.", cause: "not_confirmed", terms: [], moreTerms: 0 }` |
| `blockedBeforeRelease()` | `{ document: "cover_letter", claim: REDDIT_PARAGRAPH, cause: null, terms: [], moreTerms: 0 }` |
| `blockedBeforeReleaseNulls()` | same as the row above |
| `blockedFutureCause()` | `{ document: "cover_letter", claim: "I built Zorvex dashboards.", cause: null, terms: [], moreTerms: 0 }` |
| `blockedNoTermsKindWithTerms(c)` for `contact_detail`, `names_target`, `unknown_fact`, `not_confirmed` | `cause: c`, `terms: []`, `moreTerms: 0` |
| `blockedOverLength()` | `cause: "unsupported_terms"`, `terms: []`, `moreTerms: 1` |
| terms cause with terms keys absent: `readyApplication({ state: "documents_blocked", blockedDocument: "resume", blockedClaim: "x", blockedClaimCause: "no_fact" })` | `cause: "no_fact"`, `terms: []`, `moreTerms: 0` |

More cases, individual `it`s:
- `blockedAtCap()`: `terms` has length 20, first `Zetaaword`, last `Zetatword`, `moreTerms` 6, and `terms` is a copy (`not.toBe(fixture.blockedClaimTerms)`).
- `readyApplication({ blockedDocument: "resume", blockedClaim: "x", blockedClaimCause: "unsupported_terms" })` with the default `documents_ready` state: `blocked` is `null`.
- `blockedReddit({ blockedDocument: null })`: `blocked` is `null`.
- **Raw cause never leaks:** `JSON.stringify(toApplication(blockedFutureCause()))` does not contain `some_future_kind`.
- `narrowBlockedCause`: each of the seven valid strings returns itself; `undefined`, `null`, `""`, `"fallback"`, `"Unsupported_Terms"`, `"some_future_kind"`, `42` return `null`; it never throws.
- **List response (Gherkin `:919`):** `server.use(...createDocumentsApi({ applications: [blockedFutureCause(), readyApplication()] }).handlers)`; `await fetchApplications()` resolves with 2 Applications; the one with the future cause has `blocked` equal to the `blockedFutureCause` row above, the other has `blocked: null`. (If the request is rejected for a missing session, add `signedInSession` from `@/shared/testing` to `server.use`.)

### 6.3 Copy: `entities/application/model/blocked-copy.test.ts`

Imports `applicationCopy` from `./copy`, `BLOCKED_REASON_SLOT`, `BlockedReasonSlot`, `BlockedClaimCause` from `./blocked-claim`, `blockedClaimCauseSchema` from `@eve/contracts`.

1. **Mapping is total and one-to-one (runtime):** `Object.keys(BLOCKED_REASON_SLOT)` equals `blockedClaimCauseSchema.options`; the set of its values has size 7; every value is a key of `applicationCopy.blocked.reason`; `applicationCopy.blocked.reason` has exactly 8 keys (the 7 plus `fallback`).
2. **Type pin:** `expectTypeOf<BlockedReasonSlot>().toEqualTypeOf<"unsupportedTerms" | "numberOrder" | "noFact" | "contactDetail" | "namesTarget" | "unknownFact" | "notConfirmed" | "fallback">()` (import `expectTypeOf` from `vitest`). Adding a cause fails the typecheck until the slot, the sentence and this pin are updated.
3. **Placeholders:** each of the 8 reason strings contains `{document}` exactly once and no `{count}`; the two overflow strings contain `{count}` exactly once and no `{document}`; the labels and `claim.label` contain no `{`.
4. **Fill helpers:** `reasonText("not_confirmed", "resume")` is `Eve couldn't confirm the meaning of this part of the resume, so the Application didn't go ahead. A new run can give a different result.`; `reasonText(null, "cover_letter")` is the fallback sentence for a cover letter; no result contains `{`.
5. **Labels:** `listLabel("unsupported_terms", 1)` and `listLabel("no_fact", 3)` are both `Flagged by Eve`; `listLabel("number_order", 1)` is `Number Eve checked`; `listLabel("number_order", 2)` is `Numbers Eve checked`.
6. **Overflow:** `overflowText(1)` is `1 flagged item isn't shown.`; `overflowText(2)` and `overflowText(300)` are `2 flagged items aren't shown.` and `300 flagged items aren't shown.`.
7. **Banned words (copy-deck "Checks run on the strings", case-insensitive):**
   - `reason.notConfirmed` contains none of `missing`, `unsupported`, `not stated`, `career profile`, `add`, `rejected`, `refused`, `false`, `passed` (use a whole-word regex for `add`, `false`, `passed`; the others as substrings).
   - The four labels and the two overflow strings contain none of `no fact supports`, `missing`, `not in your career profile`, `not stated`, `unsupported`.
   - The overflow strings contain none of the whole words `and`, `plus`, `also`, `more`, `other`, `too`, `limit`, `couldn't`.
   - `contactDetail`, `namesTarget`, `unknownFact` and `notConfirmed` do not contain `Career Profile`.
   - No string in the whole `applicationCopy.blocked` object contains `—`, `try again`, `regenerate`, `will pass`, `Generate again`, `below`, `these words`, `AI `, `model`, `judge`, `validator`, `hardFail`, `unsupported_claim`.
8. Every reason string is at most 25 words and 150 characters (placeholders count as one word; "cover letter" and a three-digit count are allowed for in the limit).

### 6.4 Fixtures and fakes: `shared/testing/blocked-claim-fixtures.test.ts`

Imports `applicationDetailSchema`, `CSRF_HEADER`, `DELETE_DETAILS_PATH` from `@eve/contracts`; the fixtures; `createDocumentsApi`, `createControlsApi`, `server`, `TEST_CSRF_TOKEN` from `@/shared/testing` (relative imports are fine inside `shared/testing`). Add `afterEach(() => server.resetHandlers())`. Helper `call(path, init)` does `fetch(new URL(path, window.location.origin), …)` with headers `{ "content-type": "application/json", [CSRF_HEADER]: TEST_CSRF_TOKEN }`, as in `apply-anyway-fake.test.ts`.

1. **Every builder parses:** `it.each` over all nine builders (and `blockedNoTermsKindWithTerms` for its four causes) with `applicationDetailSchema.safeParse(fixture).success === true`. This pins the fixtures to the contract bounds.
2. **Shapes:** `blockedAtCap().blockedClaimTerms` has length 20 and `blockedAtCap().blockedClaim` ends with `daily.`; `blockedNotConfirmed()` has no own property `blockedClaimTerms` or `blockedClaimMoreTerms`; `blockedBeforeRelease()` has none of the three keys; `blockedBeforeReleaseNulls()` has all three as `null`; `blockedOverLength()` has `blockedClaimTerms` equal to `[]` and `blockedClaimMoreTerms` 1.
3. **Generate clears the block (OD-2 on the fake):** `const app = blockedReddit(); const api = createDocumentsApi({ applications: [app] }); server.use(...api.handlers)`; `POST /v1/applications/${app.id}/documents/generate` returns `202`; the JSON body has `state: "generating"`, `blockedDocument: null`, `blockedClaim: null` and **no** own key `blockedClaimCause`, `blockedClaimTerms` or `blockedClaimMoreTerms` (`Object.keys(body)` does not contain them). Then `GET /v1/applications/${app.id}` twice (the second call completes the fake generation): the second body has `state: "documents_ready"` and still no cause, terms or count key.
4. **Details deletion clears them:** `const documents = createDocumentsApi({ applications: [blockedReddit()] }); const controls = createControlsApi({ applications: documents.state.applications }); server.use(...documents.handlers, ...controls.handlers)`; `POST DELETE_DETAILS_PATH` with `{ applicationIds: [id] }` returns `{ deletedCount: 1 }`; then `GET /v1/applications/${id}` has `blockedClaim: null`, `detailsDeletedAt` set, and no cause, terms or count key.

### 6.5 Page: edit `app/__tests__/application-detail.test.tsx`

Add `HttpResponse` to the `msw` import and the fixtures to the `@/shared/testing` import (`blockedAtCap`, `blockedBeforeRelease`, `blockedFutureCause`, `blockedNoTermsKindWithTerms`, `blockedReddit`, `REDDIT_PARAGRAPH`).

**Rewrite the two old tests (lines ~203 to 232), see 7.2 for the exact new text.** Then add a new `describe("Application detail: blocked claim detail (EPIC-0009)")` after the old block:

| # | Test | Steps | Expected |
|---|---|---|---|
| a | **The owner's Reddit case** | `openDocuments(\`/applications/${app.id}\`, { applications: [blockedReddit()] })` | alert text includes `Part of the cover letter claims more than the facts it cites can back up, so the Application didn't go ahead.`; `getByRole("list", { name: "Flagged by Eve" })` has one `listitem` `remote`; `queryByText(/flagged item/)` is `null`; `alert.querySelector("blockquote")` text equals `REDDIT_PARAGRAPH`; `within(alert).queryByRole("button")` is `null`; `getByRole("button", { name: "Generate again" })` exists outside the alert; the header badge text is unchanged (`getByText("Draft")`, see 7.3) |
| b | **At the cap** | `blockedAtCap()` | 20 `listitem`s, first `Zetaaword`, last `Zetatword`; `6 flagged items aren't shown.` after the list; the blockquote text equals the `ZETA_LINE` |
| c | **`not_confirmed`** | `blockedNotConfirmed()` | reason `Eve couldn't confirm the meaning of this part of the cover letter, so …`; no list; no overflow; the claim `I mentored 6 junior developers through the year.` |
| d | **Term-free cause that carries terms** | `blockedNoTermsKindWithTerms("not_confirmed")` | the same as c for reason; no list; `queryByText(/flagged item/)` is `null` |
| e | **Pre-release row** | `blockedBeforeRelease()` | the fallback sentence for a cover letter; claim shown; no list |
| f | **Unknown cause from a newer api** | `blockedFutureCause()` | fallback sentence; no list; no overflow; `document.body` does not contain the text `some_future_kind`; the page did not crash (alert and "Generate again" present) |
| g | **Over-length term only** | `blockedOverLength()` | reason shown; `1 flagged item isn't shown.` shown; `queryByRole("list")` is `null` |
| h | **Model text is text** | `blockedReddit({ blockedClaim: '<img src=x onerror="alert(1)">', blockedClaimTerms: ['<img src=x onerror="alert(1)">'] })` | `within(alert).getByText('<img src=x onerror="alert(1)">', { selector: "li bdi" })` exists; `alert.querySelector("img")` is `null` |
| i | **Generate again from a blocked Application (OD-2)** | `blockedReddit()`, `fakeTimers: true`; click `Generate again` | `findByRole("status")` has text `Writing your resume and cover letter.`; `screen.queryByText("Document blocked")` is `null` (the alert is gone; the badge says `Draft`, not these words); `api.requests` equals `[{ method: "POST", path: "/v1/applications/<id>/documents/generate", body: null }]`; `api.state.applications[0].blockedClaimCause`, `.blockedClaimTerms` and `.blockedClaimMoreTerms` are all `undefined`; after `await advance(5000)` the alert is still gone and `Download PDF, Resume` is a link |
| j | **Generate again fails (Journey D)** | `server.use(http.post(\`/v1/applications/${app.id}/documents/generate\`, () => HttpResponse.error()))` after `openDocuments`; click `Generate again` | the existing C-ERR-2 toast appears (find it with `findToast`; the string is whatever `toastActionFailed("generate the documents")` renders in `shared/lib/action-failed.ts`, which the design spec gives as `Couldn't generate the documents. Nothing changed. Try again.`); the alert still shows the same reason, the list `remote`, and the claim; the button `Generate again` is enabled again; the alert was not re-created (no extra text inside it) |
| k | **Resume blocked, no download** (kept from the old test, with the new copy) | see 7.2 | `within(region).queryByRole("link", { name: /Download/ })` is `null`; `URL.createObjectURL` not called |

### 6.6 Test that must keep passing unedited
`app/__tests__/documents-list.test.tsx:59` (uses `blockedDocument` but not the alert), the badge tests, and all other `application-detail` tests.

---

## 7. Commands, what breaks, and the fixes

### 7.1 Order and exact commands (run from the repo root; never `pnpm install`)

```bash
# 1. The web resolves @eve/contracts through its dist, and dist does not exist in this worktree yet.
pnpm --filter @eve/contracts build

# 2. Optional: the contract spec that is already on disk (the backend task owns it)
pnpm --filter @eve/contracts exec vitest run src/blocked-claim.spec.ts

# 3. Typecheck the web (tsc -b)
pnpm --filter @eve/web typecheck

# 4. The tests this brief adds or edits
pnpm --filter @eve/web exec vitest run \
  src/components/application-record/ui/document-blocked-alert.test.tsx \
  src/entities/application/api/blocked-claim-mapper.test.ts \
  src/entities/application/model/blocked-copy.test.ts \
  src/shared/testing/blocked-claim-fixtures.test.ts \
  src/app/__tests__/application-detail.test.tsx

# 5. Lint the files touched
pnpm --filter @eve/web exec eslint \
  src/components/application-record src/entities/application src/shared/testing \
  src/pages/application-detail src/app/__tests__/application-detail.test.tsx

# 6. The wider web suite, once the above are green
pnpm --filter @eve/web test
```

Re-run step 1 after **any** change under `packages/contracts/src` (the backend task may edit `documents.ts` again). `turbo` runs `^build` before `typecheck`, `lint` and `test`, so `pnpm typecheck` / `pnpm test` from the root rebuild the contracts for you; the `--filter @eve/web exec …` commands above do not.

### 7.2 What breaks, and the fix

| Breaks | Why | Fix |
|---|---|---|
| Every web typecheck, lint and test before step 1 | `packages/contracts/dist` is missing. `blockedClaimCauseSchema` and the new fields are not resolvable | `pnpm --filter @eve/contracts build`, and again after every contract edit |
| `app/__tests__/application-detail.test.tsx`, test "shows Document blocked with the claim, and offers no download for the blocked resume" (~line 203) | It asserts the retired sentence `The resume included a claim with no matching Career Profile fact, …` and `Claim: "…"` | Rewrite: build the app with `blockedBeforeRelease({ blockedDocument: "resume", blockedClaim: "Led a team of 12 engineers at Brightwave Ltd" })` and `openDocuments(\`/applications/${app.id}\`, { applications: [app] })`. Assert: alert contains `Document blocked`; alert contains `The resume didn't pass one of Eve's checks, so the Application didn't go ahead. This page can't say which one.`; alert contains `The part that was blocked`; the blockquote text is `Led a team of 12 engineers at Brightwave Ltd`; alert does **not** contain `Claim:`. Keep the three "no download" assertions on the documents region as they are |
| Same file, test "a blocked cover letter names the cover letter and omits the claim line when there is none" (~line 224) | It asserts `The cover letter included a claim` and the absence of `Claim:` | Rewrite: `blockedBeforeRelease({ blockedClaim: null })`. Assert: alert contains `The cover letter didn't pass one of Eve's checks, so the Application didn't go ahead. This page can't say which one.`; alert does **not** contain `The part that was blocked`; `alert.querySelector("blockquote")` is `null`. Rename the test: "a blocked cover letter shows the fallback and no quote when no claim is stored" |
| Typecheck anywhere that builds an `Application` object literal | `Application.blocked` gained three required members | None found: only `toApplication` builds it. `entities/application/model/sample-settle.test.ts:13` has `blocked: null` on a **Submission**, not an Application. If another literal turns up, add `cause: null, terms: [], moreTerms: 0` |
| Lint `boundaries/dependencies` on a test | A test imports an entity from a deep path or a feature | Components and pages import `@/entities/application` (index) only. Mapper and copy tests sit inside the entity slice and import relatively |
| `react-refresh/only-export-components` warning on the alert file | Exporting a helper next to the component | Export only `DocumentBlockedAlert` and the props type |
| A second `blocked` export in `shared/testing/index.ts` | `submission-api` already exports `blocked` | The fixtures file keeps its `blocked` builder private (5.1) |
| QA name-guard test (architecture Security handoff) | New names appearing outside the allow-list | Stay inside the folders listed in section 0. `shared/testing` and test files are on the allow-list |
| Nothing in `documents-list.test.tsx`, `ApplicationStatusBadge` tests, `route-skeleton.test.tsx`, any submission test | They do not read `applicationCopy.blocked` or `Application.blocked` | No change |

### 7.3 Discrepancies and open items to know about (none blocks the work)

1. **Badge text.** The design spec calls the `C-DOC-7` badge "Document blocked" with a `FileX` icon. In the code at `3d36603b`, `entities/application/ui/application-status-badge.tsx` renders `CircleX` with the text **"Draft"** (`applicationCopy.badge.draft`) for `documents_blocked`. Both the design spec and the copy deck say the badge is **unchanged**, so: do not edit it, and the page tests assert `Draft` for the badge. The alert title `Document blocked` is therefore the only place those words appear; tests use `queryByText("Document blocked")` to detect the alert. Reported to the orchestrator for the Designer review; not a frontend defect to fix here.
2. **Retired C-DOC-3 sentence.** The copy deck, Gherkin and design spec all retire it; section 1 deletes it.
3. **Deploy order.** The web bundle ships before the api (the strict parser in an older bundle rejects the new keys). Nothing to code; the release note "Reload open Eve tabs" is DevOps's.
4. **Open design questions that do not block:** keep `role="alert"` on the whole alert (default); long-term radius is `rounded-[10px]` above 32 characters (default); the architecture's "not counted" wording is overruled by OD-4, and the web renders the count as sent either way.
5. **Gherkin placeholders** `<copy:blocked.terms.a11y_name>` is not needed (the list is named by its visible label through `aria-labelledby`).

### 7.4 Definition of done

- Typecheck, lint and the five test files in 7.1 step 4 are green; the wider `pnpm --filter @eve/web test` shows no new failures.
- Files changed or added (the only ones): `entities/application/model/blocked-claim.ts` (new), `entities/application/model/application.ts`, `entities/application/model/copy.ts`, `entities/application/api/application-repository.ts`, `entities/application/index.ts`, `components/application-record/ui/document-blocked-alert.tsx`, `pages/application-detail/ui/application-detail-page.tsx`, `shared/testing/blocked-claim-fixtures.ts` (new), `shared/testing/index.ts`, `shared/testing/documents-api.ts`, `shared/testing/controls-api.ts`, and five test files (`document-blocked-alert.test.tsx`, `blocked-claim-mapper.test.ts`, `blocked-copy.test.ts`, `blocked-claim-fixtures.test.ts`, the edited `application-detail.test.tsx`).
- No file outside `apps/web/src` is touched. No commit, push, merge or deploy.
