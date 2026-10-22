# g5 backend spec delta: SEC-006 Job criteria save limit

Run g5, Backend Engineer, bug-repair mode. Branch `fix/sec-006-job-criteria-rate-limit` from `origin/main` `71a100d`. Authority: `security-review.md` SEC-006 (Low, non-blocking, "per-session throttle on the PUT") and the g5 brief, which sets 10 saves per minute per session, a 429 in the app's error envelope, and a `Retry-After` header.

## Investigation: existing throttling

- `apps/api/package.json` has no `@nestjs/throttler` and no other rate-limit package.
- A search of `apps/api/src` for `throttl`, `rate limit`, `ratelimit`, `retry-after`, `TOO_MANY` and `429` found only outbound job-board backoff (`discovery/sources/board-http.ts`, retries on a board's 429) and the unrelated `too_many_entries`/`too_many_pages` refusals. No inbound route is limited anywhere.

So there was no pattern to reuse. Per the brief, this adds a small in-process limiter and no dependency.

## Design

| Layer | Choice | Rationale |
|---|---|---|
| Algorithm | Sliding window log, 10 per 60 s | Exact count over any 60 s span. At 10 entries per key, the memory cost is trivial. |
| Scope | Per session, keyed by `hashToken(sessionId)` | The session table already stores this SHA-256 hash, so the limiter never holds a raw session ID. |
| Placement | Route guard `@UseGuards(JobCriteriaSaveLimitGuard)` on PUT only | Route guards run after the global `AuthGuard`, so 401 and 403 refusals are not counted. GET is not limited. |
| State | One `JobCriteriaSaveLimiter` singleton provider in the api process | The api runs as one process (architecture). A restart clears the counts. |
| Time | The injected `CLOCK` | Tests move the clock instead of sleeping. |
| Refusal | `ApiException.tooManyRequests(seconds)`; the filter sets the `retry-after` header | Same envelope as every other error. The body carries no extra key. |

Rules:

- Every authenticated attempt is counted, including one refused with `400` (validation runs in the handler, after the guard). A `429` is not recorded, so retrying while refused does not extend the wait.
- `Retry-After` is the number of seconds until the oldest counted attempt leaves the window, rounded up and clamped to 1 to 60.
- An entry recorded "in the future" (the clock moved back) is forgotten instead of locking the key out.
- Keys with nothing left in the window are swept at most once per window, so memory is bounded by the number of active sessions.

## API contract

Contract version `v1.15.0`. Handoff: `api-contract.r3.md` (sha256 `face3efaabcbc789…`). The EPIC-0001 `api-contract.md` error table and changelog gained matching rows.

**`PUT /v1/candidate-settings/job-criteria`**, a change to its error list only:

| Status | Code | Message (exact) | When |
|---|---|---|---|
| 429 | `too_many_requests` | `Too many requests. Wait a minute, then try again.` | More than 10 attempts in 60 s from this session. Header `Retry-After: <1..60>`. Nothing is stored or re-decided. |

Nothing else changes: no request, response or field shape. `apiErrorCodeSchema` gains `too_many_requests`, so any exhaustive map over `ApiErrorCode` must add it.

## Implementation and tests

| File | Change |
|---|---|
| `packages/contracts/src/errors.ts` | `too_many_requests` added to `apiErrorCodeSchema`. |
| `packages/contracts/src/schemas.spec.ts` | Envelope accepts the code and refuses an extra `retryAfterSeconds` key. |
| `apps/api/src/http/api-exception.ts` | 429 status, message, `retryAfterSeconds` field, `tooManyRequests()` factory. |
| `apps/api/src/http/api-exception.filter.ts` | Sets `retry-after` for `too_many_requests` only. |
| `apps/api/src/http/api-exception.filter.spec.ts` | Unit: 429, header and exact body; no header on other errors. |
| `apps/api/src/http/sliding-window-limiter.ts` (+ `.spec.ts`, 10 tests) | Generic limiter: limit, refusal not counted, Retry-After rounding, reset at exactly one window, sliding, key isolation, clock moving back, sweep, `reset()`, constructor validation. |
| `apps/api/src/job-criteria/job-criteria-save-limit.guard.ts` (+ `.spec.ts`, 6 tests) | Limiter provider (10/60 s) and guard: limit, reset, per-session isolation, hashed key, missing cookie. |
| `job-criteria.controller.ts`, `job-criteria.module.ts` | Guard on PUT; providers registered. |
| `apps/api/test/job-criteria-rate-limit.int-spec.ts` (8 tests) | Real api, Postgres and sessions. See the coverage table below. |
| `job-criteria.int-spec.ts`, `criteria-evaluation.int-spec.ts`, `submission.int-spec.ts` | `beforeEach` resets the limiter. These specs make many saves from one session at a fixed test clock across a whole file; no assertion changed. |

Integration boundaries: real Fastify app, real `AuthGuard` and session rows, real Postgres through Testcontainers. Only the clock is replaced, as in every other integration spec. No mocks.

Mutation check: with `@UseGuards` removed, the integration spec fails 6 of 8 tests (the two passing tests are the GET and 401/403 cases, which hold without a limit). The guard was restored before commit.

## Coverage

| Requirement | Test | Tier | Result |
|---|---|---|---|
| 10 saves allowed, 11th 429 with envelope and `Retry-After: 40`, nothing stored, posting not re-decided | int "allows 10 saves in a minute…" | integration | pass |
| Resets one minute after the first counted save (59.999 s still 429 with `Retry-After: 1`) | int "resets once the minute has passed…"; unit limiter and guard | int + unit | pass |
| Refusals not counted | int "a refused save does not count…"; unit | int + unit | pass |
| Per-session isolation | int "is per session…"; unit guard and limiter | int + unit | pass |
| 401/403 come first and are not counted | int "refusals for a missing session or CSRF token…" | integration | pass |
| 400 attempts counted | int "an invalid save counts…" | integration | pass |
| GET not limited; another PUT route not limited | int (2 tests) | integration | pass |
| Error table matches code | `test/api-contract-doc.spec.ts` (existing) | unit | pass |

## Web client finding (frontend out of scope)

- `toSaveFailure` (`apps/web/src/features/edit-job-criteria/model/use-save-job-criteria.ts:28`) routes any 4xx other than 401 and 409 that carries a message to C-JC-SAVE-ERR-API. A real 429 envelope therefore shows **"Too many requests. Wait a minute, then try again."** verbatim, with the input kept. A 429 without the envelope shows the generic C-JC-SAVE-ERR-NET line. I proved both with a throwaway test through the real `apiRequest` and `toSaveFailure` (deleted, not committed). So a 429 shows as the API-message alert, not as the generic C-JC-SAVE-ERR-NET line. This matches the copy deck's rule for 4xx (C-JC-SAVE-ERR-API). If the design wants the generic line instead, that is a Designer/Copywriter decision.
- Mutations are not retried (`query-client.ts` sets retry for queries only), and Save is disabled while a save is pending. Normal use cannot hit the limit.
- **Web typecheck breaks on this branch.** `apps/web/src/shared/testing/contract-handlers.ts` maps every `ApiErrorCode` with `satisfies Record<ApiErrorCode, …>` (lines 63 and 104), so `pnpm --filter web typecheck` (`tsc -b`) exits 2 with 4 errors. `pnpm lint --force` does not typecheck, so it still passes. A 2-line patch is at `.runs/g/g5/web-contract-handlers.patch` (sha256 `4c8d5f38ed767838…`). With it applied, web `tsc -b` exits 0. The brief puts frontend changes out of scope, so I did not commit the patch.

## Verification evidence

Candidate: `cbe17298a1020fa27ddd03a5b279731b5234640a` plus this spec commit (doc only). Working tree clean at run time. Directory: `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/g5`. macOS, Node ≥ 22.13, pnpm 10.14.0, Docker Testcontainers. 2026-10-22, about 13:26 to 13:31 local time; load 10 to 16.

| Check | Command | Exit | Result | Log |
|---|---|---|---|---|
| Contracts build | `pnpm --filter @eve/contracts build` | 0 | built | `/tmp/g5-c-build.log` |
| Contracts test | `pnpm --filter @eve/contracts test` | 0 | 8 files, 336 tests passed | `/tmp/g5-c-test.log` |
| API typecheck | `pnpm --filter @eve/api typecheck` | 0 | clean | `/tmp/g5-api-tsc.log` |
| API unit | `pnpm --filter @eve/api test:unit` | 0 | 55 files, 2678 tests passed | `/tmp/g5-api-unit.log` |
| API integration | `pnpm --filter @eve/api test:int` | 0 | 35 files, 1006 tests passed, 117 s | `/tmp/g5-api-int.log` |
| Lint | `pnpm lint --force` | 0 | 3 of 3 tasks | `/tmp/g5-lint.log` |
| Web typecheck (not requested) | `npx tsc -b` in `apps/web` | 2 | 4 errors, `contract-handlers.ts`; exit 0 with the patch | `/tmp/g5-webtsc-head.log` |

Earlier failing evidence: the first integration run failed one assertion because of my fixture, not the code. A 7 of 10 posting is already skipped at 75. I changed it to 8 of 10. Before the code existed, the contracts test and the contract-doc test failed as expected (red), then passed.

Author: g5 Backend Engineer. This is author evidence, not independent QA or code review.

## Known risks and trade-offs

- In-process state: a restart clears counts, and a second api replica would double the effective limit. That is acceptable for one process and one user. Use a shared store if the api ever scales out.
- Per session, not per user: a second sign-in gets a fresh 10. The goal is to bound accidental loops, not a hostile authenticated user, who already has full access.
- Counting 400 attempts means 10 invalid saves block a valid one for up to a minute. The UI validates client-side first, so this is unlikely in practice.
- The limit does not cap concurrency. 10 parallel saves still queue on the row lock, as before, and the 3 s lock timeout bounds them.

## Blockers

- BLOCKER[frontend-engineer]: g5-W1. Web `tsc -b` fails on this branch: `contract-handlers.ts` exhaustive maps need `too_many_requests: "Too many requests. Wait a minute, then try again."` and `too_many_requests: 429`. Patch: `.runs/g/g5/web-contract-handlers.patch`. Repro: `cd apps/web && npx tsc -b` (exit 2). Merge the two together, or apply the patch before this branch merges. Route via the controller.

## TL;DR

`PUT /v1/candidate-settings/job-criteria` now allows 10 attempts per 60 s per session. The guard is in-process, has no new dependency and is keyed by the hashed session ID. The next attempt gets `429 too_many_requests` with `Retry-After`, and nothing is saved. Contract `v1.15.0`: new error code, documented in EPIC-0001 `api-contract.md` and `api-contract.r3.md`. Contracts, api typecheck, unit, integration and lint all pass. The web shows a 429 as the API message, verbatim. Web typecheck needs a 2-line `contract-handlers.ts` patch, which is provided but not committed because frontend is out of scope.
