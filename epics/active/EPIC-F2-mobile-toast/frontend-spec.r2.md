# EPIC-F2 frontend spec r2: delta for review-c1 (repair wave 1)

This file is a delta on `frontend-spec.r1.md`. Base `72a52ce`, head `f64cf64` on `fix/mobile-toast-over-save`.

## Changes

| Finding | Commit | Change |
|---|---|---|
| CR-01 | `499eb33` | Adds `apps/web/scripts/toast-sweep-stub.mjs` as the sweep's default stub: 127.0.0.1 only, synthetic data, no secrets. Its routes are the ones a logging proxy recorded during a full run of the r1 sweep: settings and app-shell GETs, `PUT …/job-criteria` (`ok`/`500` after `putDelay`), 404 for the other two settings PUTs and for any other route, and `GET /__stub?put=&putDelay=`. `TOAST_SWEEP_STUB` is still an override. The sweep no longer calls `git` or references `.runs/`. |
| CR-02 | `499eb33` | Adds `playwright-core` `1.64.1` (exact) to `@eve/web` devDependencies. The lockfile change is 10 added lines; I hand-trimmed unrelated peer re-resolution of `eslint-plugin-boundaries` that `pnpm add` had introduced. `pnpm install --frozen-lockfile` passes with the trimmed lockfile. The npx-cache scan is removed. The sweep loads the pinned package by normal module resolution, or from `PLAYWRIGHT_CORE_PATH` if set, with no silent fallback. It prints the version and directory it loaded, then the stub path and the Chromium version. The header documents the one-time `pnpm --filter @eve/web exec playwright-core install chromium`. I did not download anything: Chromium revision 1248 (156.0.8078.4) for 1.64.1 was already in `~/Library/Caches/ms-playwright`. |
| CR-03 | `e479f4f` | **The glitch is real.** I measured it with a per-frame rAF sampler at 375x812: "Saved." at the top (Job criteria pressed in the lower half), then within 500 ms Work authorization Save pressed in the upper half (404, so an error toast at the bottom). Before the fix, the exiting top toast was re-anchored into the bottom band and slid at opacity 1 through the new toast for 29 of 182 frames (about 450 ms, y 780→685). Under reduced motion it overlapped in 0 frames, because opacity-only exits already fade. Fix: an ending toast whose half differs from the viewport's gets `data-orphaned`, and loses its transform and fades in 150 ms. After the fix, it was visible for 7 frames (opacity 0.89→0.03, gone by about 200 ms) and did not move. The pressed button is in the other half, so it is never affected. |
| CR-04 | `f64cf64` | "leaves them alone at 1280px" now waits `waitPastDismissWindow()` before its negative asserts. |
| CR-05 | `f64cf64` | The toast test doc comment cites `design-spec.r1.md`, "Behaviour below 768px" and "Exact classes and props". |
| CR-06 | `f64cf64` | Adds a comment on `positionFor`: it runs at render time on purpose (decided before the first paint, so the toast never moves) and is idempotent (cached per id, pruned by `retain`). No code change. |

QA's corrections in `toast.test.tsx` are kept. The only lines changed there are the ones CR-04 and CR-05 name.

## Results (head `f64cf64`, clean worktree)

- Sweep, clean state: `env -u TOAST_SWEEP_STUB -u PLAYWRIGHT_CORE_PATH -u TOAST_SWEEP_HEADED -u PLAYWRIGHT_BROWSERS_PATH pnpm --filter @eve/web sweep:toast` gives **38/38**, exit 0. It loaded playwright-core 1.64.1 from `node_modules/.pnpm/playwright-core@1.64.1/…` and the committed stub. `grep '\.runs\|_npx\|homedir'` finds nothing in either script. A bad `PLAYWRIGHT_CORE_PATH` aborts with exit 2 and names the directory. No processes were left running.
- `pnpm --filter @eve/web test`: **1106/1106** on the third run. The first two runs, at load average 25–30 on 14 cores, had only 5 s timeouts in suites the change does not touch (run 1: 56, run 2: 1). The same tree passed 1106/1106 with `--maxWorkers=4`. Toast plus placement on their own: 47/47.
- `pnpm --filter @eve/web typecheck`: exit 0. `pnpm lint --force`: 3/3 tasks pass.
- Secret scan: gitleaks is not installed, so I grepped the staged diffs. The only hit is the stub's synthetic CSRF string, which is base64url of "toast-sweep-stub-csrf-not-secret".

## For downstream

- Security: one short re-check of the new stub (localhost bind, `putDelay` clamped to 0–30 s, no secrets) and of the new devDependency.
- QA: rerun the sweep from a clone with no overrides. The CR-03 probe is not part of the sweep; it was a temporary measurement outside the repo.
