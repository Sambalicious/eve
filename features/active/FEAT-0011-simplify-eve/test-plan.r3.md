# EPIC-0011 QA gate (step 6a), r3: second gate on the repaired candidate

Gate session: QA gate (the same gate session as r1, independent of the builders and of the QA test author). No product code or test file was edited in this round. Branch `epic-0011/qa-gate2` is the candidate plus this report only.

Candidate: `epic-0011/simplify-eve` at **`8ff51401`** (`8ff51401e8b0b65b4c012f79692ec11d3498150b`). It contains FE repair waves 2 and 3, the Flash copy fixes, Backend AC-4.6 (`db33ddcf`), the QA author's re-baseline and gap tests (test-plan.r2.md, superseded-scenarios.md), ADRs 0014/0015, and design-review r1/r2 (PASS).

Verdict: **NOT VERIFIED.** Everything passes except one required check: the API unit suite's snapshot-change guard fails on commit `db33ddcf`. That is the only blocker. Every r1 finding is closed except B-01 (pre-existing, status only) and two owner confirmations that do not block the gate.

## Execution evidence (full run, 21:08 to 21:25 UTC, 2026-11-08)

Worktree `job-assistant-worktrees/epic-0011-qagate`, checked out at `8ff51401` with a clean tree, Node v24.22.1, pnpm 10.14.0, Docker 29.9.2 (Postgres 17 containers started by the harnesses). Logs: session scratchpad `logs/r3/`.

| Check | Command | Exit | Result |
|---|---|---|---|
| Install | `pnpm install --frozen-lockfile` | 0 | |
| Contracts build | `pnpm --filter @eve/contracts build` | 0 | pass |
| Typecheck | `pnpm typecheck` (5 packages) | 0 | pass |
| Lint | `pnpm lint` (5 packages) | 0 | pass |
| API unit | `pnpm --filter @eve/api test:unit` | **1** | 134 files, 5769 pass / **1 fail**: `test/__golden__/snapshot-guard.spec.ts` "every commit on this branch that changed a snapshot keeps the rule" (B-02). The new ST:202 spec `qa-epic-0011-st202-summary-words.spec.ts` passes |
| API integration | `pnpm --filter @eve/api test:int` | 0 | 172 files, 4870/4870 (includes `qa-epic-0011-*` and the updated email suites) |
| Web unit | `pnpm --filter @eve/web test` | 0 | 168 files, 3272/3272 |
| Web build | `pnpm --filter @eve/web build` (prerender, public-output) | 0 | pass |
| Bundle budget | `pnpm --filter @eve/web check:budget` | 0 | all pass (below) |
| e2e unit and copy audit | `pnpm --filter @eve/e2e test` | 0 | 24/24, copy audit included |
| e2e | `E2E_WEB_PORT=5301 pnpm --filter @eve/e2e e2e` | 0 | **624 passed, 0 failed, 8 skipped** (12.5 min). All 121 EPIC-0011 journeys pass, including the gap file |

The 8 skips are 5 `wizard-step3.b1` (skipped on main as well) and 3 superseded scenarios marked `test.skip` with a reason (E8-27, E8-28, HP-15; superseded-scenarios.md S-01 to S-03). No test was retried or edited to get green.

## check:budget

| Check | Measured | Limit |
|---|---|---|
| Dashboard chunk drift | 3,880 B (+90 B over the 3,790 B baseline) | 512 B: **pass** (was 7,514 B on cc8fe5ff; main is 4,291 B) |
| Entry static closure | 184,903 B | 250,993 B |
| Landing route | 39,799 B | 51,200 B |
| Request-access chunk | 4,661 B | 15,360 B |
| First load of `/` | 375,975 B | 409,600 B |

Lazy-loading the Advanced Home content brought the chunk under main's own size. The script was not edited.

## Earlier findings: status on 8ff51401

| ID | Finding (test-plan.r1.md) | Status | Evidence |
|---|---|---|---|
| F-01 | NAV:89 account menu lacks Data and privacy | **Closed** | e2e NAV:88 passes |
| F-02 | ADV:141 a non-Operator with Advanced on gets "Couldn't load this page" | **Closed in product.** The Gherkin wording is still pending the owner | ADV:141 is now two tests, both passing. The Operator sees the page content. The non-Operator sees one "not available on your account yet" note and no load error. advanced-switch.r1.feature:141 still says "the Blocked page content is shown" for bisi, so the owner should restate it to match (OVERNIGHT-PLAN "F-02 wording ... needs owner ruling") |
| F-03 | Three unused retired strings | **Closed** | copy audit 24/24 |
| F-04 | check:budget dashboard drift | **Closed** | 3,880 B, pass |
| TD-RW1 / Q-03 | 111 old feeds journeys | **Closed for the gate** | 108 rewritten and passing, 3 skipped as superseded with replacements (superseded-scenarios.md). The owner kept the one-step confirm. Gherkin owner confirmation of S-02 (restate as an API rule or drop) and of the rewritten wording is still open; it is documentation, not a gate failure |
| Gap NAV:129 | Needs you disappears after the last item is resolved | **Closed** | e2e gaps NAV:129 |
| Gap BRD:273 | Board signed out | **Closed** | e2e gaps BRD:273 |
| Gap ST:65 | Rule labels unchanged | **Closed** | e2e gaps ST:65 |
| Gap ST:202 | Daily summary uses the new posting words | **Closed** | API unit `qa-epic-0011-st202-summary-words.spec.ts` passes; the email now renders "Not a match" and "N not a match" |
| Gap ONB:144 | All items Done still dismissible | **Closed** | e2e gaps ONB:144 |
| Gap UPG:60 | Non-Operator future automation item | **Not automatable (accepted)** | No route can put a non-Operator into blocked or uncertain. The Needs-you derivation is covered by NAV:98 x3, NAV:122 (Operator) and the web unit test |
| B-01 | Candidate without singleton rows 500s on detail | **Open, pre-existing (status only)** | `visibility.ts` is unchanged and nothing seeds `job_criteria`, `candidate_setting` or `candidate_contact` for a new Candidate. No "no result for Candidate" errors were logged in this e2e run, because the current journeys do not open detail for such a user. The behaviour is unchanged from r1 |

## New finding

`BLOCKER[backend-engineer]: B-02 snapshot-change guard fails on db33ddcf (required check, API unit)`
- Owner: Backend. Classification: product-side process defect. The test is the existing EPIC-0002 A0 item 6 guard and is not QA-authored.
- Expected (`apps/api/test/__golden__/snapshot-guard.ts`): a commit that changes a golden snapshot changes nothing else and says why in its message.
- Actual: `db33ddcf` "EPIC-0011 BE: daily summary email says Not a match for ruled-out postings (AC-4.6, ST:202)" changes `apps/api/src/stack-posts/__golden__/stack-posts.snap.json` together with 13 other files. Verdict: `snapshot_change_not_alone`.
- The snapshot change itself is correct and expected. It only swaps "Skipped" for "Not a match", "Nothing was skipped." for "No jobs were ruled out.", and "0 skipped" for "0 not a match" in three preheaders, which matches AC-4.6.
- Repro: `pnpm --filter @eve/api exec vitest run --project unit test/__golden__/snapshot-guard.spec.ts` at `8ff51401`, exit 1. The same check passed on cc8fe5ff (5768/5768).
- Required correction: split the commit. Put the snapshot alone in its own commit, with a message like "Re-capture Stack posts snapshot: daily summary says Not a match (AC-4.6)", and the code and spec changes in another. The guard reads branch history (`git log --no-merges`), so a follow-up commit does not clear it; `db33ddcf` has to be rewritten on the unmerged branch, or the owner records an exception. CI will hit the same failure.
- Route: Backend fix, or an owner decision on rewriting history. After the fix, rerun API unit; nothing else needs rerunning if only commit structure changes. If file content changes, rerun the email suites (unit and int).

## Gherkin coverage (8ff51401)

Status key as in r1: **E2E** = real-stack Playwright passed in this run. **API** = real-service integration passed. **Unit** = mocked FE component test passed (not real-stack evidence). **Exist** = existing suite rerun and passing. **Manual** = needs a named human. **Not automatable** = no route reaches the state.

### navigation.r1.feature
| Line | Scenario | Status | Evidence |
|---|---|---|---|
| 24 | Advanced off: six items | E2E | NAV:24, M1 = 6 |
| 33 | Advanced on: six plus the group | E2E | NAV:33, M1 = 6 + 5 |
| 42 | Group items open their pages | E2E | NAV:33 |
| 55 | Pause and cost | E2E | find-upgrade "Pause and cost shows…" |
| 62 | Default items open their pages | E2E | NAV:98 default items |
| 77 | Documents, Job Sources, Stack posts, Existing applications leave the nav | E2E | NAV:77 x2 |
| 89 | Data and privacy in the account menu and Settings | E2E | NAV:88 |
| 98 | Needs you with Advanced off | E2E | NAV:98 x3. Same-company held row: Unit |
| 114 | Needs you counts every kind and links to each page | E2E | NAV:122 |
| 122 | Needs you absent | E2E | NAV:122 |
| 129 | Needs you disappears once resolved | E2E | gaps NAV:129 |
| 139, 147, 155 | First paint, held read, failed read | E2E | NAV:139/147/155 |
| 168 | Signed out sees no nav | E2E | NAV:177 signed out |
| 177 | Needs you opens the real page | E2E | NAV:98 x3 |

### advanced-switch.r1.feature
| Line | Scenario | Status | Evidence |
|---|---|---|---|
| 17, 24 | Section; off for a new account | E2E, API | ADV:17, ADV:86; C2 |
| 30 | Controls hidden with the switch off | E2E | ADV:32 |
| 48 | Discovery never hidden | E2E | FJ:12, ADV:48 |
| 61, 67 | Turn on and off | E2E | ADV:61 |
| 73 | Visibility only | API | C2 table digests |
| 79, 86, 93, 101 | Lock and unlock rules | E2E, API | ADV:194, ADV:86; C2 lock tests |
| 106, 113, 119 | 409 advanced_locked, 200, idempotent | API | C2 |
| 125 | Hidden routes with note (5) | E2E | ADV:125 x5 |
| 141 | Turn on Advanced from a hidden route | E2E | ADV:141 Operator and non-Operator. The non-Operator variant follows the F-02 safe default; the Gherkin wording is pending the owner |
| 148 | Email link to Blocked with Advanced off | E2E | ADV:148 |
| 154, 160, 168 | Per user on the server; only the session Candidate; 401/403 | E2E, API | ADV:154; C2 |
| 173 | Failed save keeps the old state | E2E | ADV:162 |
| 180 | Needs you with the switch off | E2E | NAV:98 |
| 194 | Automation with Advanced on as before | E2E, API, Exist | ADV:194, UPG:92; api int |

### status-words.r1.feature
| Line | Scenario | Status | Evidence |
|---|---|---|---|
| 15 | Posting state to one word | E2E, Unit | M5; B1-P suites; FE tests |
| 38 | Waiting reason line | Unit, E2E partial | FD:AC-1.6a; FD:137, CTJ-24 |
| 43 | Only five posting words | Static, E2E | copy audit; M5 |
| 48 | Couldn't check offers Check again | Unit | FD:AC-1.2 |
| 53 | Reason line keeps detail, no Skipped/Excluded | Unit, Static | posting tests; copy audit |
| 59 | Manual Application badge removed | Unit | Jobs help line |
| 65 | Rule result labels unchanged | E2E | gaps ST:65 |
| 72 to 134 | Board word, sub-states, flags, Override line, employer request, newest Outcome | E2E, Unit | BRD:53 x12; board unit |
| 139 | Advanced off: never Sending or Needs you | E2E | BRD:27 Advanced off |
| 154 | No API rename | Static | contract diff additive only (r1, unchanged since) |
| 159 | Only enum change is offer | API | C1 |
| 166 | Tabs renamed | E2E | B1-P suites ("Not a match" tab), B1-P02 |
| 171 to 194 | Not a match tab, hidden count, paging, queries, empty | Exist, E2E | B1-P suites |
| 202 | Daily summary uses the new words | API (unit) | `qa-epic-0011-st202-summary-words.spec.ts` |
| 209 | Other email wording unchanged | Exist | notification and summary suites, updated only for AC-4.6 lines |
| 214 | Copy audit lists every status string | Static | copy audit 24/24 |
| 220 | Word counts | E2E | M5, M6 |

### applications-board.r1.feature
| Line | Scenario | Status | Evidence |
|---|---|---|---|
| 17, 22, 27, 41, 47 | Columns, List view, column rules, safety rule, empty | E2E | board "columns" |
| 53 | Placement | E2E, API | x12; C4 |
| 76, 85 | I applied; cancel | E2E | BRD:76, BRD:85 |
| 92, 100, 114, 121, 128, 141, 148 | manual-complete guard split | API | C3 |
| 155, 168, 175, 189 | Outcomes incl. offer, unknown type, Closed records rejection | API, E2E | C1; BRD:155/189 |
| 180, 208 | Moving back edits the placing Outcome | E2E | BRD:180/208 |
| 202 | List-only board fields | API | C4 |
| 215, 222, 228, 232 | No back to Draft, keyboard, drag optional, automatic cards fixed | E2E | board moves |
| 244 | Actions stay on Blocked and Uncertain pages | Unit | AC-6.7 |
| 249, 255 | Card to detail to documents; /documents resolves | E2E | BRD:249; UPG:122 |
| 260, 267 | Failed move rolls back; stale card refreshes | E2E | BRD:148, BRD:218 |
| 273 | Signed out | E2E | gaps BRD:273 |

### upgrade-and-compat.r1.feature
| Line | Scenario | Status | Evidence |
|---|---|---|---|
| 12, 19, 25, 37, 43, 48 | Migration 0033 data and seeding | API | migration 0033 suite |
| 54 | Non-Operator cannot use automation | Exist | converted-feature-guard |
| 60 | Non-Operator future item gets Needs you | Not automatable | see the findings table |
| 66 | Non-Operator turns Advanced on, locked | API | C2 |
| 75, 81, 86 | Simpler note | E2E | UPG:60/81, UPG:86 |
| 97, 121 | Automation unchanged | E2E, API | UPG:92/116 |
| 104 | Existing automation suites pass | Exist | api int 4870/4870. Only the AC-4.6 email expectations changed |
| 127 | 15 routes resolve | E2E | UPG:122 x15 |
| 150, 162, 167 | Email links, unknown route, signed-out return | E2E | UPG:150, :145, :167 |

### paste-front-door.feature
| Line | Scenario | Status | Evidence |
|---|---|---|---|
| 16 | Paste control leads Home | E2E | FD:16 |
| 22, 30, 37, 43, 49 | Result, prepare, Checking, Couldn't check, Not a match prepare | Unit | FD:AC-1.2/1.3. The stack has no AI provider |
| 59 | Non-overridable exclusions | Exist | qa-apply-anyway suites |
| 72, 79, 85 | Recent applications, empty, Improve your results | Unit, E2E | FD:AC-1.4; ONB:84 |
| 91, 104 | Automation cards by Advanced | Unit, E2E | ADV:32/48 |
| 110, 125, 132 | Pause banner | Unit | FD:AC-1.6 |
| 137 | Non-Operator pasted job waits | E2E | FD:137 |
| 147 | API refuses prepare: no failing control | Unit | FD:AC-1.6a |
| 154 | Without consent or profile, one link | Unit | FD:AC-1.7 |
| 166 | Signed out | E2E | FD:166 |

### onboarding.feature
| Line | Scenario | Status | Evidence |
|---|---|---|---|
| 12 | Lands on Upload | E2E | ONB:12 x2 |
| 19 | Confirmation after drafting | Unit | ONB:AC-2.1 |
| 24, 33 | Operator consent; no AI call before approval | E2E | ONB:24 |
| 40, 46 | Non-Operator consent; no 403 control | E2E, Unit | ONB:40 |
| 52, 60 | Use this profile; never implicit | Unit, Exist | ONB:AC-2.3 |
| 67, 73 | Drafting fails; upload validation | Exist | career-profile and upload api suites |
| 84, 96, 101 | Improve your results | E2E | ONB:84 |
| 114 | Done or Not done per item | Unit, E2E partial | ONB:144 asserts all Done |
| 133 | Dismiss stays dismissed | E2E | ONB:133 |
| 139 | Dismissal contract flagged | API | C2 dismiss |
| 144 | Every item done still dismissible | E2E | gaps ONB:144 |
| 150, 157 | Checklist with Advanced on and off | E2E | ONB:150/157 |
| 163, 169 | Never sees Upload again; redirect | E2E | ONB:163/169 |
| 175 | No invite cannot sign in | Exist | auth suites |

### find-jobs.feature
| Line | Scenario | Status | Evidence |
|---|---|---|---|
| 12, 56 | Sections in order; Stack posts below Hiring posts | E2E | FJ:12, HV-07 |
| 18 | Search links | E2E | hiring-search-links |
| 23 | Set up alerts holds confirm, feeds, Job boards | E2E | FJ:35, rewritten HAF/E8 journeys |
| 30 | Wording plain | Manual | owner copy review (PROPOSAL strings) |
| 35 | Non-Operator sees no Job boards | E2E | FJ:35 |
| 40, 51 | Job Sources writes: refused for non-Operator, allowed for Operator | Exist | operator-only api suites |
| 61, 68, 74 | Permitted-use step before adding; refused without it; add after | E2E, API | rewritten HAF-04 to HAF-13, E8 journeys; stack-feed api suites |
| 80, 86, 92 | Employer-list gate; paste works; nothing deleted | Exist, API | discovery suites; migration digests |
| 97, 108, 114 | Old routes; non-Operator /sources; Jobs own item | E2E | FJ:97, FJ:108, FJ:114 |
| 119 | Hiring posts empty state | E2E | rewritten HP-10 to HP-14 |
| 125 | Section failure isolated | Unit | FJ:AC-5.1 |
| 132 | Signed out | E2E | FJ:132 |

### self-explaining-screens.feature
| Line | Scenario | Status | Evidence |
|---|---|---|---|
| 11 | One-sentence description per screen | E2E partial, Unit | headings in journeys |
| 28, 48, 62, 66 | Exactly one sentence; domain terms; Copywriter audit; vocabulary | Manual | Copywriter/owner (concept count not yet measured) |
| 33 | Empty states | Unit, E2E | BRD:47, HP empty states, FD unit |
| 72 | No automation concept on default screens | E2E | ADV:32 |
| 84 | Pause banner exception | Unit | FD:AC-1.6 |

Every PRD AC-1.x to AC-8.x maps to at least one scenario. No automated gap remains except UPG:60 (not automatable). Manual items: EXP:28/48/62/66, FJ:30, the concept-name metric, and the owner copy review.

## Metrics (this run)

6 nav items for a new user (target 6). Operator 6 + 5 (target at most 5 extra). 2 blocking setup steps (target 2). 0 checklist items on new-user screens. 3 screens to first prepared documents (2 automated plus Upload). Posting words 5, application words 5 (Advanced off). 0 automation values changed by the upgrade. 0 of 15 routes broken.

## Edge cases and risk areas (delta from r1)

- One "I confirm" sends two PUTs in sequence. If the second fails, one list is recorded and the step stays for the other. Unit-covered only.
- B-01 is unchanged: a Candidate provisioned without singleton rows still 500s on Application detail.
- Lazy-loaded Advanced Home: an Advanced-on user now loads a second chunk, so a failed chunk load on Home is a new failure path. The suites do not exercise it.
- Email wording is now asserted in many specs. The next copy change touches them all, plus the golden snapshot, which must go in its own commit (B-02).

## Regression safety net

`pnpm typecheck && pnpm lint`; `pnpm --filter @eve/api test:unit` (includes the snapshot guard and ST:202); `pnpm --filter @eve/api test:int`; `pnpm --filter @eve/web test`; `pnpm --filter @eve/web check:budget`; `pnpm --filter @eve/e2e test`; e2e `-g "NAV:24|NAV:88|NAV:98|ADV:141|ADV:194|UPG:122|UPG:150|BRD:53|FD:16|ONB:12|HAF-05|E8-06"`.

## Definition of done

Not met. B-02 is the only failing required check. After Backend splits `db33ddcf`, rerun API unit (the snapshot guard). If no file content changes, nothing else needs a rerun; otherwise rerun the email unit and int suites. QA verification is not merge or deployment authorization.

## TL;DR for downstream agents

QA gate r3 on `8ff51401`, full run. Contracts, typecheck, lint, API integration (4870), web unit (3272), web build, check:budget (Home chunk 3,880 B, +90 B over baseline, pass), the copy audit (24/24) and the whole e2e suite (624 passed, 0 failed, 8 skipped: 5 wizard plus 3 superseded) all pass. API unit fails 1 of 5770: the existing snapshot-change guard rejects commit `db33ddcf` (AC-4.6), because the Stack posts golden snapshot changed in the same commit as 13 other files. The content of the change is correct; only the commit structure breaks the rule. BLOCKER[backend-engineer] B-02: split that commit so the snapshot sits alone with a reason. Every r1 finding is closed: F-01, F-02 in product (Gherkin wording pending the owner), F-03, F-04, TD-RW1/Q-03 (gate), and the five gap scenarios including ST:202. UPG:60 is not automatable. B-01 (missing rows for invited users) is unchanged and pre-existing. Verdict: **NOT VERIFIED** until B-02 is fixed and API unit reruns green. Security candidate review and fresh code review can start in parallel only if the controller accepts that this one fix will not change product behaviour.
