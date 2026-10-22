# EPIC-F2 Mobile toast: frontend spec r3 (motion timing)

Run g3, branch `fix/toast-motion-duration`, from origin/main `71a100d`. Implements `design-spec.r2.md` (commit `bb3800d`). Mode: bounded bug repair. Author: Frontend Engineer (g3). This report does not stand in for independent QA or code review.

Cost reporting: `reporting_only`. Estimate unavailable: no shared whole-feature estimate was handed in. Actual cost unavailable: no attributable token or price telemetry.

## Technology choices

No changes. The existing stack stays: React 19, Base UI toast, Tailwind v4 classes, Vitest with jsdom and React Testing Library, and the playwright-core sweep against the committed stub.

## API contract gaps

None identified. No network behaviour changes.

## Screen-to-endpoint mapping

Not affected. The sweep uses only the stub's existing `PUT /v1/candidate-settings/job-criteria` (ok) and its 404 for the work authorization PUT (error toast).

## Implementation and tests

| File | Change |
|---|---|
| `apps/web/src/shared/ui/toast.tsx` | Applies the spec's "Exact classes" table. Root: `transform 200ms E, opacity 200ms E, height 150ms E`. New `data-ending-style:[transition-duration:150ms]`. Reduced motion adds `motion-reduce:ease-[E]`. Content: `duration-200 ease-[E] motion-reduce:duration-150`. Orphan: `[transition:opacity_150ms_E]!`. Here `E` = `cubic-bezier(0.25,1,0.5,1)`. |
| `apps/web/src/shared/ui/toast.test.tsx` | New `describe.each` "Toast motion timing (r2)" for 375 top, 375 bottom and 1280 bottom, with 7 tests each (21 in total): resting, exiting clone, reduced motion (resting and exiting), orphan with and without reduced motion, content fade, and content fade under reduced motion. The existing control test also checks `maxMs <= 220`. `computedTransition` now returns per-layer `durations`, repeating a short duration list per CSS. The `DISMISS_WINDOW_MS` comment now says 150ms exit; the 700ms value stays. |
| `apps/web/scripts/toast-geometry-sweep.mjs` | Adds 15 `M` cases (listed below). The 3 `R` cases now require exactly 150ms (was `<= 150`) and easing `E`. A page-side recorder reads `el.getAnimations()` CSSTransitions and falls back to the computed longhands. A `MutationObserver` captures insert, `data-ending-style`, `data-orphaned`, `data-swipe-direction` and node removal with `performance.now()`. Output rows are sorted by group (P, E, N, S, D, A, R, M). `SETTLE_MS`, `MEASURE_MS` and the existing swipe 900ms wait are unchanged. |

How the tests deviate from the spec text, with the reason for each:

- Orphan opacity: jsdom serialises Tailwind v4's `opacity: 0%` as `0%`, where a browser computes `0`. The test normalises it with `computedOpacity()` before asserting `0`. The sweep reads the real browser value.
- The spec's "Toast content" Outline puts the 200ms and the reduced-motion 150ms checks in one scenario. The test splits them into two cases because each needs its own render with a different `matchMedia`.
- M enter: under the spec, opacity is checked "if running". In Chromium the root opacity does not transition on enter, because opacity starts and ends at 1. The sweep checks the computed opacity layer instead (200ms, `E`) and does not fail when no opacity animation runs.
- The M enter, resting and exit rows for one width share one toast in one browser context, 3 rows per context.
- M swipe drag and swipe dismiss are measured inside the existing `swipeCase` (S01, S02), as the spec says. The S rows' pass criteria are unchanged.

## Verification evidence

Candidate: branch `fix/toast-motion-duration`. The final runs used a working tree with the same content as `e32d501`; the last edit was committed after the runs with no further change. SHA-256 at verification:
`toast.tsx` bc981468…cc3bb, `toast.test.tsx` 6c6183bd…cfa0d4, `toast-geometry-sweep.mjs` 22f6005d…08023.
Environment: macOS, Node with pnpm 10.14.0, playwright-core 1.64.1 (pinned devDependency), Chromium 156.0.8078.4, committed stub, no env overrides. Load during the runs was 20 to 42; no timeouts occurred. Logs are in `/Users/sambalicious/Desktop/codes/job-assistant/.runs/g/`.

| Check | Command (dir `apps/web` unless noted) | Candidate | Time (UTC) | Exit | Result | Log |
|---|---|---|---|---|---|---|
| Sweep baseline | `pnpm --filter @eve/web sweep:toast` (worktree root) | origin/main code | 11:47 | 0 | 38 passed, 0 failed | `g3-sweep-baseline.log` |
| Unit red | `pnpm exec vitest run src/shared/ui/toast.test.tsx` | new tests, old `toast.tsx` | 11:55 | 1 | 15 failed, 32 passed of 47. Failures: `[500,500,150]` resting and exit, content `[250]`, control `500 > 220` | `g3-red.log` |
| Unit green | same | `76f063c` | 12:00 | 0 | 47 passed | — |
| Sweep, control | sweep, with origin/main `toast.tsx` restored temporarily | new sweep, old component | 12:13 | 1 (pnpm) | 37 passed, 16 failed: R01-03 (easing `cubic-bezier(0.4,0,0.2,1)`), M02, M04-M15 (500ms or wrong curve). M01 and M03 (drag, `0s`) pass, as expected. | `g3-sweep-control.log` |
| Sweep, final | `pnpm --filter @eve/web sweep:toast` (worktree root) | `e32d501` content | 12:20 | 0 | 53 passed, 0 failed | `g3-sweep-final.log` |
| Web tests | `pnpm test` | same | 12:23 | 0 | 67 files, 1146 tests passed | — |
| Typecheck | `pnpm typecheck` (`tsc -b`) | same | 12:25 | 0 | clean | — |
| Lint | `pnpm lint --force` (worktree root) | same | 12:26 | 0 | 3/3 tasks, 0 cached | — |

The control log's last line reads `exit=0` because it records the exit code of `echo` after pnpm. The pnpm run itself failed (`ERR_PNPM_RECURSIVE_RUN_FIRST_FAIL`).

### Final sweep, motion rows (all 53 pass; P01-P20, E01-E06, N01, S01-S02, D01-D04 and A01-A02 match the baseline)

| id | case | measured |
|---|---|---|
| R01-R03 | 375 top, 375 bottom, 1280 | opacity 150ms `E`, translate 0 |
| M01 / M03 | swipe drag, bottom / top | after the 4th move: `transition: none`, `0s` |
| M02 / M04 | swipe dismiss, bottom / top | direction down / up; 0.15s on each layer, `E`; node removed within 250ms |
| M05 / M08 / M11 | enter 375 top / 375 bottom / 1280 | frame 1: transform 200ms running, `E`; opacity 200, height 150 computed |
| M06 / M09 / M12 | resting | `0.2s, 0.2s, 0.15s`, `E` on each layer |
| M07 / M10 / M13 | exit (close button) | 0.15s on each layer; removed +196 / +196 / +163ms |
| M14 | orphan 375x812, top → bottom | opacity 0.15s `E`, transform none; removed +160ms after orphaning |
| M15 | reflow 1280x900, two toasts 300ms apart | older toast: transform 200ms running `E`, height 150 `E`; content opacity 200ms running `E` |

## Gherkin scenario coverage (design-spec.r2 "Acceptance checks")

| Scenario | Test | Result |
|---|---|---|
| Resting toast, motion allowed (×3) | `toast.test.tsx` "resting, motion allowed…"; sweep M06/M09/M12 | pass |
| Exiting toast, motion allowed (×3) | "exiting, motion allowed…"; sweep M07/M10/M13, M02/M04 | pass |
| Reduced motion, resting and exiting (×3) | "reduced motion, resting and exiting…"; sweep R01-R03 | pass |
| Orphaned toast, with and without reduced motion (×3) | "orphaned (reduced motion false/true)…"; sweep M14 | pass |
| Toast content 200 / 150 reduced (×3) | "content fade…" ×2; sweep M15 (content) | pass |
| Control, motion allowed, `150 < maxMs <= 220` | existing "without reduce: the same toast slides" | pass |
| r1 behaviour unchanged | all pre-existing unit tests (26) and sweep P/E/N/S/D/A | pass |

## API state coverage

Not applicable. The change is presentational, and the toast has no data-fetching states.

## "Must not change" check

The diff to `toast.tsx` touches only transition classes: 4 class strings edited, 1 class and 1 comment added. Untouched: the `--enter-sign`, `--stack-sign` and `--enter-distance: 150%` classes, the swipe directions, stack geometry, z-index, the hover gap pseudo-element, the reduced-motion `--enter-distance: 0px` and both `opacity-0` classes, the orphan `[transform:none]!` and `opacity-0!`, timeouts, copy, icons and a11y. No `index.css` token was added. `SETTLE_MS` (1500), `MEASURE_MS` (800) and `DISMISS_WINDOW_MS` (700) are unchanged.

## Known risks and trade-offs

- The single `data-ending-style:[transition-duration:150ms]` also shortens `data-limited` exits and the reduced-motion exit. Both are 150ms in the spec, so this matches.
- jsdom checks compiled Tailwind through the existing `applyTailwind` helper, not real layout. The sweep is the browser-level check.
- The M timing assertions (removal within 250ms) depend on machine load. They passed at load 20 to 42. On a slower machine they could fail without a product bug; check `uptime` before treating such a failure as real.
- A swipe-cancel (release before the threshold) sweep case is not in the spec's sweep table, so none was added. Its 200ms comes from the same base transition that M06 checks.

## Blockers and repair handoff

None. Route to independent QA and a fresh code reviewer (`.agents/skills/code-review/SKILL.md`) for commits `76f063c`, `d0a4b8e` and `e32d501`.

## Development setup

From the worktree root: `pnpm install --frozen-lockfile`, then `pnpm --filter @eve/contracts build`. Run `pnpm --filter @eve/web test` and `pnpm --filter @eve/web sweep:toast`. If the sweep cannot find Chromium, run `pnpm --filter @eve/web exec playwright-core install chromium` once.

## TL;DR for downstream agents

`toast.tsx` now uses DESIGN.md's `cubic-bezier(0.25,1,0.5,1)` on every layer. Enter and reflow take 200ms (height 150ms), every exit takes 150ms, and the content fade takes 200ms. Reduced motion is opacity-only at exactly 150ms on the same curve. 21 new unit tests assert the computed per-layer durations; the spec's Outline has 5 scenarios, and the test splits the content-fade scenario in two and runs the orphan case twice. The sweep gains 15 M cases and stricter R cases. Results: final sweep 53/53; control sweep against the old component 16 failures; web tests 1146/1146; typecheck and lint clean. Commits: `76f063c` (component and tests), `d0a4b8e` and `e32d501` (sweep). All r1 placement, swipe, stack and a11y behaviour is unchanged per the sweep baseline comparison. Needs independent QA and code review.
