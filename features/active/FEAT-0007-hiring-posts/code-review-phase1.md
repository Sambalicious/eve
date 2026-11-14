# EPIC-0007 Phase 1: Independent code review (step 8)

Reviewer: a fresh, independent session. I wrote none of the candidate code, tests or specs. I ran no gate before this one. I did not edit, stage, commit or push anything in the candidate.

## Findings

No blocking findings in the reviewed scope. Five advisory findings follow. None of them needs a fix before Phase 1 is verified.

### CR-P1-01 (Low, advisory): the changed AC-5.8 backfill claim for an invitee has no direct test (QA O-1)

- **Where:** `apps/api/src/discovery/discovery.repository.ts:202-206`, `claimNotChecked` at `:716`.
- **Trigger:** an invitee re-pastes a link they already hold as `not_checked`, and that paste backfills a posted date that makes the row visible.
- **Behaviour now:** the row is claimed straight to `waiting_to_be_checked`, and `evaluate` is `false`. Before P1-B-01, the row was claimed to `checking` with `evaluate: true`. `pasteLink` then started the evaluator, and `deferIfNotAllowed` (`:402`) moved the row back to waiting before any reservation was made.
- **Impact:** the end state is the same, with no AI call and no spend. The one visible change is the paste response for this case. It now reads `waiting_to_be_checked` instead of a transient `checking`, which is what D13 asks for. I found no other consumer of `StoredForCandidate.state`: `grep` shows only the declaration and `storeOnce`. Discovery runs are Operator-scoped, so this branch is reachable only through an invitee paste.
- **Evidence:** the existing backfill tests cover only the Operator claim and an invitee row that stays hidden (`ingestion-and-evaluation.epic-0006.int-spec.ts:664, :675`). None of the 7 cases in `paste-evaluation-allowed.int-spec.ts` (`:113-187`) uses a backfill.
- **Fix:** add one integration case. Seed an undated `not_checked` row for the invitee, re-paste with a dated stub, and assert a 200 response with `created: false`, status `waiting_to_be_checked`, no job, and no `ai_call` or `spend_entry`.
- **Owner:** backend-engineer or qa, in a later wave. Confidence: high that the behaviour is correct; the gap is in the evidence only.

### CR-P1-02 (Low, advisory): the email "Hiring search links" title is a plain paragraph, not strong

- **Where:** `apps/api/src/notification/email-content.ts:328` (`{ kind: "p", text: HIRING_COPY.linksTitle }`).
- **Spec:** `design-spec.r1.md` B5 line 532 says "p, strong" for `C-HP-EMAIL-LINKS-TITLE`. The `Block` union (`email-content.ts:31-40`) has no strong paragraph, and the built EPIC-0005 titles in the same section, such as "New Stack posts: n", are plain `p` blocks too. The text is exact. Only the weight differs, and it matches how the section is already built.
- **Owner:** Designer decides whether to accept the plain weight; otherwise backend-engineer adds a strong `p` variant. Not a Phase 1 blocker.

### CR-P1-03 (Info): the builder deviates from the contract's "terms are never escaped" in a way that only matters for unreachable input

- **Where:** `packages/contracts/src/stack-search-links.ts`, `unquoted()` and the `Object.hasOwn` guard.
- **What:** the builder strips `"` from every term and drops a term left blank. The contract (`api-contract.md` "Query construction") says terms are never escaped. `JOB_CRITERIA_ENTRY_PATTERN` already forbids `"`, and entries are trimmed (`job-criteria.ts:43`), so valid inputs produce output byte-identical to the contract. The deviation implements threat model SEC-E7-04 / P1-2 and is tested at `stack-search-links.spec.ts:294-317`. The phrase table is also frozen, which the contract does not require.
- **Action:** none for code. The next contract revision should record the SEC-E7-04 rule, so that the document matches the code.

### CR-P1-04 (Info): the merge dropped the explicit `headingProps` id from Add a job link

- **Where:** merge `7d99d2d`, `apps/web/src/features/paste-job-link/ui/add-job-link.tsx`. `origin/main` passed `headingProps={{ id: \`${id}-heading\` }}`; the resolved file does not.
- **Impact:** none. `Section` generates a heading id and sets `aria-labelledby` itself (`shared/ui/section.tsx:34-41`), and no code references the old id. The status line's id moved from `-existing` to `-result`, which is internal.
- The resolution keeps EPIC-0006 B7 behaviour for `add`, with the same outcome handling as `origin/main` `add-job-link.tsx:45-58`. The toast rule now lives in `use-paste-job-link.ts:33`, and the line is identical to `origin/main`. Check this job gains B7, as D10 and r3 CTJ:92/:112 require.

### CR-P1-05 (Info): the Hiring view frame tests now need more Tab stops

- **Where:** `apps/web/src/app/__tests__/hiring-view.test.tsx:227-229`. The loop that reaches the paste field grew from 5 to 15 Tab stops.
- **Assessment:** this follows from the Phase 1 controls added in front of the field. The exact Tab order is asserted separately in E2E HV1-13 and in the web keyboard test. Links and comboboxes were added to the accessible-name check, which makes it stricter. This is not a weakened assertion.

## Verdict and scope

**Verdict: PASS** (approve). The independent review is complete for the recorded candidate and scope. I verified the required evidence: the QA gate r1 passed, the Designer review approved Phase 1, and my own spot checks are below. No blocking finding remains. This verdict grants no merge or deploy permission. Security candidate review is still a separate required gate.

- Repository: `job-assistant`, worktree `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0007-p1`, branch `feat/epic-0007-phase1`.
- Head: `412ee140d7b30622f98060c099a18bcafad3c95c`.
- Comparison 1, the Phase 1 delta: `git diff 7d99d2d..412ee14`. The base is the merge commit, as requested. 62 files, +5648 −278. Diff SHA-256 prefix `d4a53c462193b6ee`.
- Comparison 2, the merge `7d99d2d`, parents `40771bf` (Phase 2, reviewed separately) and `6ce2123` (`origin/main`, EPIC-0006). I reviewed its conflict resolution with `git show --cc`; combined diff SHA-256 prefix `8e4c92244a5c3851`. I checked the paste-job-link feature, the test helper and the new `check-this-job-hidden.test.tsx` in full. The other 230 merge files are `origin/main` content brought in unchanged. I did not re-review them; EPIC-0006 has its own review.
- `origin/main` = `6ce2123`, an ancestor of HEAD.
- Working tree: clean before and after review (`git status --porcelain` printed 0 lines).
- Timestamp: 2026-10-25T14:40Z.
- Exclusions: Phase 3 (not built), and the EPIC-0006 content of the merge beyond the conflict area. No binary or generated files changed in the Phase 1 delta.

## Standards and spec coverage

Authority, with SHA-256 prefixes:

| Source | Hash |
|---|---|
| `api-contract.md` (Phase 1) | 91d1ba932051 |
| `owner-decisions.md` (D1 to D14) | 30280bf1b750 |
| `prd.r1.md` | 171286b21dc0 |
| `architecture.r1.md` | 20df1e937c85 |
| `design-spec.r1.md` | fda4468900bf |
| `copy-deck.r1.md` | 26887941fd78 |

Also read: Gherkin r3 (hashes in `qa-gate.r1.md`), `design-review-phase1.md`, `follow-ups.md`, the EPIC-0006 design spec B7 (`origin/main`), and the candidate's `AGENTS.md`.

### Builder (`packages/contracts/src/stack-search-links.ts`)

- **Group size:** `HIRING_SEARCH_GROUP_SIZE = 4` (D4). `STACK_SEARCH_GROUP_SIZE` stays 8.
- **Clause order:** hiring, role, technology chunk, hints, with empty clauses left out (contract step 4). The LinkedIn expression joins clauses with `" AND "`; the Google expression joins them with `" "`. The Alerts query is `site:linkedin.com/posts ` plus the Google expression. No terms give exactly one any-technology group, and `other` gives `[]`.
- **Encoding:** `encodeURIComponent`, plus `'` as `%27` (Decision C-1). Parameter order matches the contract. There is one Google link and no exclusion terms. The worked example is asserted byte for byte at `spec.ts:123`.
- **`buildStackSearchGroups` is unchanged:** the diff removes no line from the file, and no golden snapshot changed.
- **Helpers and phrases:** `hiringHintTerms`, `hiringFamilies` and `resolveHiringFamily` match the contract. `resolveHiringFamily` compares by equality, which covers SEC P1-5; `__proto__` and similar values are tested. The phrase table equals PRD AC 2.1.
- **Outbound guard:** the ESLint guard matches the contract.

### Route (`GET /v1/stack-posts/hiring-search-inputs`)

- The response schema is strict, with at most 3 terms. The route is session-only, sends `no-store`, and has no parameters.
- It runs one `CandidateTx` filtered by `candidate_id` and parses non-strictly. A missing row gives `[]` silently; a malformed row gives `[]` and logs `hiring.preferences_parse_failed` with no values.
- It writes nothing and is not gated by the verification or by either pause.
- The route is in the cross-Candidate registry, and the test proves that B gets `[]` while A has hints.

### Daily summary

- The summary reads `target_role_families` in the same `CandidateTx`, under `SUMMARY_READ_TIMEOUTS`. An absent row gives `DEFAULT_JOB_CRITERIA`, and unknown stored keys are ignored.
- It takes the first family by `hiringFamilies` (D6) and sets `hasOtherFamilies` when more than one family has phrases. The part is built whether or not the verification exists (AC 4.1).
- Rendering follows B5: after the Stack search links, the intro names the family with the EPIC-0006 label. The labels match the web `roleFamilyLabel` exactly. Each group gets a LinkedIn and a Google link with no query string, followed by `C-HP-EMAIL-OTHER`. The no-family case gives `C-HP-EMAIL-NOFAMILY` and its link.
- Labels and hrefs are escaped in the HTML renderer. There is no new email kind.

### Web

- **Section vs design spec:** `HiringSearchLinksSection` matches H2, H3 and B1. The hint note comes first and its link focuses Check this job. The family select is shown only for more than one family; otherwise a static line. The facts list follows, then the groups with `C-SP-GROUP-N` only when there are 2 or more. Links open in a new tab with SR names. The Alerts toggle opens the copy block.
- **Section states:** no-family shows `QuietEmpty` only and sends no hint request. Loading and error states are separate.
- **AC 1.4 rule:** `CheckThisJobSection hintShown={links.state.kind === "ready"}` shows `C-HP-CHECK-HELP` only while `C-HP-HINT` renders, and SOLO in every other state. Web tests cover the swap (`hiring-search-links.test.tsx:637-748`), and the Designer confirmed it visually.
- **`?family=`:** stored in the URL with history replace and never sent to the API.
- **Stack posts view:** pixel-identical to Phase 2, per the Designer review.

### P1-B-01 (`f822dfd`)

- **Scope:** `storeOnce` applies `evaluationAllowed` only when the starting state would be `checking`.
- **Paths unchanged:** hidden rows (`not_checked`), pre-filter skips and unsupported-system skips keep their states, and the Operator path is unchanged.
- **Cost pause:** unchanged. The Operator is answered `checking`, then the row waits. The invitee waits at once.
- **Defence in depth:** `deferIfNotAllowed` and the worker guard are kept.
- **D12:** respected. Each row belongs to one Candidate, nobody validates another Candidate's links, and nothing leaks between them (CTJ:269, :284).
- **D13:** met. The invitee's response and row are both `waiting_to_be_checked`.

### Tests

| Area | Assessment |
|---|---|
| `shared-prefilter.int-spec.ts:149-157` | A legitimate D13 update. Wanjiru is an invitee (`second-candidate.ts:14`). The AC 5.17 subject (no second pre-filter) is kept, and the new expectation is an exact `toEqual`. The Operator path in the same file still proves "goes on to evaluation". |
| Retired HV-09 and HV-10, rewritten HV:97 and CTJ:29 | They match Gherkin r3, which removed the Phase-2-alone rows. CTJ:29 now proves SOLO through the reachable no-family state and adds a negative assertion. |
| Other r3-driven assertion changes | Checked against `qa-gate.r1.md` §A. None is weakened. |

### Remaining checks

- **Contract version:** `v1.19.0` doc comments in `stack-search-links.ts` and `stack-posts.ts`. `origin/main`'s highest is `v1.18.0` (EPIC-0006), and no EPIC-0002 `v1.18.0` collision exists on main, so the contract rule "next minor at merge" holds.
- **No Phase 3 leakage:** the added lines contain no hiring-feeds or hiring-posts path, table, migration, `in_other_list` or limit. Phase 3 strings appear only in negative assertions (headings absent).

Partial-conformance gaps: none for Phase 1.

## Verification

Evidence I ran myself, on candidate `412ee14` with a clean tree:

| Command | Exit | Result |
|---|---|---|
| `pnpm --filter @eve/contracts test` | 0 | 15 files, 824/824 passed |
| `pnpm --filter @eve/contracts lint` | 0 | Clean; the outbound guard config loads |
| `npx vitest run --project unit src/stack-posts/hiring-hints.spec.ts src/notification/email-hiring-links.spec.ts src/stack-posts/stack-posts-separation.spec.ts` (apps/api) | 0 | 3 files, 45/45 passed |

Evidence I accepted from the QA gate r1, same SHA `412ee14`, independent QA session (`qa-gate.r1.md`). I inspected its method and logs summary but did not rerun these:

- Typecheck and lint pass for every package.
- api: 6453 passed, plus 1 load timeout that passes alone. This includes `paste-evaluation-allowed` (7), `shared-prefilter` (7), `qa-check-this-job-paste` (11), `qa-daily-summary-hiring` (17) and `qa-hiring-search-inputs` (24).
- web: 2449/2449 on 1 worker.
- E2E: 179/179 with retries 0.

Not run by me: the api integration suites, the web suite and E2E. The host is under heavy shared load, and those suites already have fresh exact-SHA evidence. No CI run exists for this SHA (FU-3, CR-06). No axe audit was run.

Drift check: HEAD is still `412ee14`, the tree is clean, and the spec hashes are unchanged since I first read them.

## Risks and handoff

- **CR-P1-01 / O-1:** add the invitee backfill integration case in a later wave (backend-engineer or qa).
- **CR-P1-02:** the Designer decides whether to accept the plain email title weight.
- **CR-P1-03:** the next contract revision should record the SEC-E7-04 quote stripping.
- **Release path for waiting rows:** when EPIC-0002 slice D changes `evaluationAllowed`, invitee waiting rows need a release path. This is pre-existing and owned by EPIC-0002.
- **Next steps:** Security candidate review is still required. Green results depend on reruns on a loaded host, so a quiet-host or CI run is still advisable (FU-3). Release Manager is not enabled, so this report is verification, not release approval.

## TL;DR

**PASS (approve)** for EPIC-0007 Phase 1 at `412ee14` (delta `7d99d2d..412ee14`, plus the merge resolution in `7d99d2d`).

- The builder matches the contract: groups of 4, clauses in contract order, `'` encoded as `%27`, and `buildStackSearchGroups` byte-unchanged.
- The route and the summary are Candidate-isolated, read-only and ungated.
- The web section follows the design spec and the AC 1.4 help rule.
- P1-B-01 is correctly scoped: hidden, skipped, Operator and cost-pause paths are unchanged.
- The merge keeps EPIC-0006 B7 in both forms.
- Contract version: `v1.19.0`. No Phase 3 code leaked in.
- No blockers. Advisories: an untested invitee backfill branch (O-1), the email title weight, and a contract-document lag on quote stripping.

Next authorized step: the Security candidate review. This verdict is not merge or deploy approval.
