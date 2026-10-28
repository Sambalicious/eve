# EPIC-0007 follow-ups (outside this epic's scope)

## FU-1 (pre-existing bug, from QA-A-01): expired-session redirect sometimes drops `reason=expired`

- **Where:** `apps/web/src/app/router/require-session.tsx`, `apps/web/src/entities/session/lib/sign-in-path.ts`, with the api's expired-session handling.
- **What happens:** a page load sends two requests with an expired session. The api answers the first with `session_expired` and deletes the session, so the second gets `unauthenticated`. The second redirect replaces the first and drops `reason=expired`, so the sign-in page sometimes doesn't show "your session ended" (C-AUTH-2).
- **Evidence:** reproduces on `origin/main` `c01f56b` in 5 of 20 runs, and on the EPIC-0007 Phase 2 candidate in 2 of 15 runs. The trace is in `.runs/epic-0007-p2/reports/qa-tests.md` (Repair wave 1).
- **Owner:** frontend-engineer, after triage. It isn't caused by EPIC-0007, and the EPIC-0007 scenario `hiring-view.feature:120` doesn't assert the reason.

## FU-2 (pre-existing, from QA-G-01): a Candidate without a `job_criteria` row gets a 500 when pasting a link

- `discovery.repository.ts` throws `NoResultError`. No real user can reach this until EPIC-0002 invites ship, because onboarding creates the row. Owner: backend-engineer (EPIC-0002 slice C).

## FU-3 (environment, QA-G-03)

- The full-repo `pnpm turbo run typecheck lint test` times out when the host is loaded: load average 5 to 41, with 10 to 17 other Postgres containers running. Run one task at a time, it passes. The fix is to run the declared regression in CI or on a quiet host. Owner: devops.

## Done in EPIC-0008 (v1.22.0, owner decision OWN-1, 2026-10-28)

- **Hiring pause note for invitees.** Since EPIC-0002 A2, `GET /v1/controls` is behind the `spend` feature and answers `409` for invitees until slice D, so an invitee's Hiring Alert feeds pause note never showed. `GET /v1/stack-posts/hiring-feeds` (and the `PUT …/hiring-feeds/verification` response, which shares `hiringAlertFeedsResponseSchema`) now carries `globalPaused: boolean`, the same `control_state.global_paused` value `/v1/controls` returns, read in the Candidate's own scope. Pause flag only, no spend data. The Hiring pause note reads it instead of `/v1/controls`. Contract: EPIC-0008 `api-contract.md` r2.

## From the Phase 2 gates (candidate 40771bf, all Low or Info, none blocking)

- **SEC-P2-01 (QA/e2e):** in `E2E_BASE_URL` mode, refuse a non-local `E2E_DATABASE_ADMIN_URL` unless an explicit opt-in is set.
- **SEC-P2-02:** confirm the `pnpm-lock.yaml` peer change for the web eslint packages is a pnpm side effect, or regenerate the lockfile. Same item as CR-05.
- **SEC-P2-03 (QA):** commit the Security probe tests from `security-review.md` (loopback, metadata and redirect hosts make no outbound request; a hostile `applyUrl` produces no link; hostile titles render as text).
- **CR-01 / CR-02 (Designer, then frontend):** after a `posting_declined` refusal, the Blocked card keeps Approve and Decline until the list refreshes, while the Blocked count has already dropped.
- **CR-03 (frontend):** the `keepLists` predicate should compare against an exported list key, not a hard-coded `queryKey[1]`.
- **CR-06 (devops, with FU-3):** add an e2e turbo task and a CI job.
- **Designer note:** fix the SOLO help line counts in `design-spec.r1.md`. The build shows 4 lines at 375px and 3 at 1280px.

## From the Phase 1 gates (candidate 412ee14, all Low or Info, none blocking)

- **SEC-P1-01 (backend):** the contracts lint rule misses `globalThis.fetch`, `window.fetch` and similar. Add `no-restricted-properties` for `globalThis`, `window` and `self`.
- **SEC-P1-02 (backend):** the builder strips only `"`. Also strip control characters and line or paragraph separators. Track this with the EPIC-0002 B1 schema work.
- **CR-P1-01 / O-1 (backend or QA):** add one integration test for the invitee backfill branch that P1-B-01 changed.
- **CR-P1-02 (Designer):** the email title "Hiring search links" is a plain paragraph, but the spec asks for strong.
- **CR-P1-03 (backend, contract revision):** record the `"` stripping rule in `api-contract.md`.
- **O-2 (devops):** the web suite times out in parallel on a shared host. Use fewer workers or a CI runner. Same item as FU-3.

## From the Phase 3 gates (candidate 186ae68, all Low or Info, none blocking)

- **SEC-P3-01 (backend or frontend):** `canonicalUrl` is a plain string in the contract but is used as an `href`. Tighten the type or check the prefix before rendering. This is SEC-E7-05, still open.
- **SEC-P3-02 (backend and devops):** add a log line or alert when a scheduled read runs longer than 6 hours, and record the run-time limit in a DevOps note.
- **SEC-P3-03 (backend and copywriter):** there's no way to clear a recorded permitted-use check, and the Privacy page doesn't say the basis text is kept until the account is deleted. This is SEC-E7-06, accepted.
- **CR-P3-01 (backend, with Security's agreement):** the EPIC-0005 write routes accept non-JSON bodies, but the Hiring routes don't.
- **CR-P3-02 (backend):** the email renderer types the summary's Hiring fields as optional, but the reader always provides them. Make the types required.
- **CR-P3-03 to 05 (Info):** the future-date check runs twice; the web refetches after a verification save even though it already set the cache; there's a stray blank line in `write-failure.ts`.
- **D15 follow-up epic:** move EPIC-0005 Stack posts Alert feeds to a separate permitted-use record per user (D12).

## Low security findings from the threat model (SEC-E7-01 to 05)

These are listed in `threat-model.md`. None blocks Phase 2.
