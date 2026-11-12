# EPIC-0006 overnight decisions (2026-10-23 night)

Product owner: Samuel (session answers, 2026-10-23 23:38–23:50 UTC).

## Request

1. Remove roles that are not similar to what the Candidate wants. For example, a
   senior software engineer should not see "Hotline Paralegal" or "Marketing
   Operations Specialist" on the board.
2. Label job postings older than 1 month. Do not show postings older than 2 months.
   Every job posting must have a date posted.

## Evidence gathered before asking

- The live DB has 2,222 postings: 1,135 skipped `not_software_role`, 158 skipped
  `unsupported_application_system`, 929 `evaluation_failed`, and 0 ranked.
- Skipped rows appear on the "All" and "Skipped and excluded" tabs
  (`apps/api/src/discovery/job-postings-query.ts:97-99`). That is where the
  paralegal and marketing rows appear.
- The pre-filter passes "Solutions Architect" and "TAM Architect" titles; most of
  the 929 failures are of that kind.
- No source date is parsed; only `discovered_at` exists (`schema.ts:264`).
- All 929 `evaluation_failed` rows have `evaluation_failure = not_configured`. The
  worker container gets no `ANTHROPIC_API_KEY` (`docker-compose.yml:108-130`),
  but the api does (`:73`). There is no retry path (QA-08 in the EPIC-0004 test plan).

## Decisions

| # | Question | Answer |
|---|---|---|
| D1 | How to remove irrelevant roles | Hide them and keep a tombstone. Off-target postings never appear on any board tab; the minimal row stays so discovery does not re-store it. |
| D2 | Which families count as similar | IC software engineering (software, frontend, backend, fullstack, platform, mobile, product engineer); Staff, Principal and Lead engineer; Engineering manager. Exclude Solutions or sales architects, TAMs, DevOps/SRE and Data/ML unless the Candidate selects them. The Candidate must be able to set this themselves. |
| D3 | Where the Candidate sets it | Settings > Job criteria (EPIC-0004) now. EPIC-0002 onboarding reuses the same setting later. The defaults are D2's families. |
| D4 | Seniority | Hide intern, junior, graduate and entry-level titles. Keep mid and unmarked titles. |
| D5 | Existing rows | Re-filter existing rows with the tightened rules, in a migration or one-off job. |
| D6 | Posted date source | Parse each source's posted or published date. |
| D7 | Posting with no date | Hide undated postings. |
| D8 | Existing rows without a date | Backfill on the next discovery read. A row its source no longer lists stays undated, so D7 hides it. |
| D9 | Older than 2 months | Hide from every tab and from evaluation; never delete. Rows linked to an Application are kept and stay visible from that Application. |
| D10 | Older than 1 month | Show an age label on board rows and cards. |
| D11 | Evaluation failures | Triage and fix tonight: add the key to the worker in compose, and add a retry path for `evaluation_failed` postings. Full gates apply. |
| D12 | Live AI spend tonight | None. The product owner restarts the worker and triggers re-evaluation in the morning. |

## Granted authority (tonight)

- Open PRs when a run reaches VERIFIED.
- Merge origin/main and apply mechanical fixes, such as renumbering clashing migrations.
- Start a corrected run with the same scope if a run is blocked or out of repair waves.
- Resume or restart workers after provider or connection crashes.
- Apply the re-filter migration to the local `eve-postgres-1` database after the
  gates pass. Rows are hidden, not deleted. Never run `docker compose down -v`.

Reserved for the product owner: merging to main, deploying, live keys, real money
(including live re-evaluation; see D12), and restarting the local eve worker with the key.

## Role selection

Enabled defaults: PM, Gherkin, Architect, Designer, Copywriter (new labels, settings
copy and empty states), Backend contract and implementation, Frontend, DevOps
(compose change), Security threat model and review, QA authoring and gate, and fresh
independent review. SEO is skipped because no public route changes (`/postings` and
settings are authenticated). Growth, Data Analyst, Pentester and Release Manager are
disabled. No model tiering.
