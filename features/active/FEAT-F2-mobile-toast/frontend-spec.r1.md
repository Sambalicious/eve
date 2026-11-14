# EPIC-F2 Mobile toast placement: frontend spec r1

Supersedes `frontend-spec.md`. Mode: bug repair against `design-spec.r1.md` (commit `f32b9f8`), after QA failed candidate `3ca1b57` (`.runs/f2/reports/qa-c1.md`). Author: Frontend Engineer, unattended run F2, round 2. Independent QA and code review are still required.

## Candidate

Branch `fix/mobile-toast-over-save`, base `f32b9f8`.

| Commit | Unit |
|---|---|
| `a1a68a5` | Placement module, `toast.tsx` wiring, unit tests |
| `abab286` | Rerunnable geometry sweep and the `sweep:toast` package script |

| File | sha256 |
|---|---|
| `apps/web/src/shared/lib/toast-placement.ts` (new) | `d44d6fed2a5b991067185a0c608ca98dd368b45f7ce9ae77cf0f3814739f04bd` |
| `apps/web/src/shared/lib/toast-placement.test.ts` (new) | `fe2838bd65e503e6e3a0c590fc03811a53d07ee3ffe92dc2d98137abb3653650` |
| `apps/web/src/shared/ui/toast.tsx` | `3ff7e25d1bfe93006d18b42b217dc7828cdb62517e746a350d3f206cfb93a8eb` |
| `apps/web/src/shared/ui/toast.test.tsx` | `3a622c48064b123d54cc0f4a0ac38dcfb6fa2ecdf51ac0420c0b538009970682` |
| `apps/web/scripts/toast-geometry-sweep.mjs` (new) | `47f4bd3bdb61d1e5e01fa27e6ddf2e155f7cd79765d82f8b65d03ddb0ac5aaaa` |
| `apps/web/package.json` | `e6915a2301a163d04a62b11519dc70a5ea901e7745ebba725b0801051d843a86` |
| `design-spec.r1.md` (input) | `0bf5edb7356427c70256dc41697a5dd8aa1929452a9e685b5d1b2980e60ac34b` |

## What was built

**`shared/lib/toast-placement.ts`** holds the placement decision as plain functions, with no React. This lets it be unit-tested directly.

- `decideToastPosition({ isMobile, trigger, now, band })` applies rule 2. From 768px it always returns `bottom`. Below 768px it returns `top` when there is no trigger, the trigger is disconnected, or it is older than `TRIGGER_MAX_AGE_MS` (10 000ms, inclusive). Otherwise `mid = (band.top + band.bottom) / 2`: a trigger centre `≥ mid` gives `top`, anything else gives `bottom`.
- `measureContentBand(doc, win)` resolves `calc(var(--header-height, 3.5rem) + env(safe-area-inset-top, 0px))` and `env(safe-area-inset-bottom, 0px)` with a hidden fixed probe element. It uses `visualViewport.height`, falling back to `innerHeight`. When styles do not resolve to px (jsdom), it falls back to a 56px header and no bottom inset.
- `createToastPlacement()` installs a capture-phase `click` listener on `document` (rule 1). It records `target.closest('button, [role="button"], a')` and ignores presses inside the toast viewport, so pressing a toast's own close button does not re-aim placement. `positionFor(id, isMobile)` decides once per toast id below 768px and then keeps the answer. `retain(ids)` drops decisions for toasts that are gone. `install(onSubmitPress)` calls `onSubmitPress` for a `button[type=submit]` with a form, in the capture phase, so it runs before the form's `submit` (rule 4).

**`shared/ui/toast.tsx`**:

- `ToastPlacementProvider` sits inside the Base UI provider. It creates one placement instance and installs it with `() => close()` below 768px only, so rule 4 does not run on desktop.
- `usePlacedToasts` gives each toast its position. The viewport takes the position of the newest toast that is not exiting.
- `ToastList` sets `data-position` and `swipeDirection` per toast: top `["up","right"]`, bottom `["down","right"]`. It closes any live toast whose position differs from the viewport's (rule 3).
- Viewport classes switch on `data-position` below `md`:
  - top: `max-md:data-[position=top]:top-[calc(var(--header-height,3.5rem)+env(safe-area-inset-top,0px)+0.5rem)] max-md:data-[position=top]:bottom-auto`
  - bottom: `max-md:data-[position=bottom]:top-auto max-md:data-[position=bottom]:bottom-[max(1rem,calc(env(safe-area-inset-bottom,0px)+0.5rem))]`
  - `md:` classes and the safe-area horizontal gutters are unchanged.
- The `Toast` root classes are unchanged from `a1b7772`. The sign-variable top and bottom variants and reduced motion already covered both positions.

Unchanged: `z-50`, `max-w-sm`, the live region, `role="alert"` for high priority, timeouts, the limit of 3, content and the close button. The 500ms non-reduced transition stays (spec, "Open question").

### Deviation from the spec's file scope

The spec says `toast.tsx` is the only file that changes. I put the decision logic in a new `shared/lib/toast-placement.ts`, because the brief asks for unit tests of the placement decision, and a pure module tests that without React or layout. `toast.tsx` remains the only component that changes, and no feature or form file changes. The geometry sweep script and its package script are additions the brief asked for. Shown here so the Designer and the reviewer can see it. It is not a behaviour change.

## Placement decision unit tests (`toast-placement.test.ts`, 21)

| Rule | Cases |
|---|---|
| Rule 2, desktop | Always bottom from 768px, with or without a trigger |
| Rule 2, halves | Lower half gives top; exactly at mid gives top; upper half (433.5, 88) gives bottom; mid follows the header and bottom insets (notched band 103–778) |
| Rule 2, default | No trigger gives top; 10 000ms is still used and 10 001ms falls back to top; a disconnected trigger gives top |
| Band | jsdom fallback 56/innerHeight; resolved probe 103px/34px with a visual viewport of 500 gives 103–466; the probe is removed |
| Rule 1 | Placement is opposite the last pressed control; a click on a child records the button; presses inside the toast viewport are ignored; a non-control click records nothing |
| Decide once | A later press or layout change does not move an existing toast; the desktop answer is not cached for mobile; `retain` forgets removed ids |
| Rule 4 | A submit press is reported before `submit` fires; plain and toast-internal buttons are not reported; nothing is reported after uninstall |

`toast.test.tsx` changed only where r1 behaviour required it. The five existing 375px cases now pin the Save button in the lower half (`placeButton(…, 796)`), because a top toast now depends on the trigger. The viewport token assertions moved to the `max-md:data-[position=top]:` variants. Every 1280px, reduced-motion and screen-reader case is untouched. QA owns those (findings T-2 and T-3). New cases:

- Upper-half Save gives a bottom toast and a bottom viewport, with the bottom classes; a bottom toast dismisses on swipe down.
- A toast with no press goes to the top.
- Rule 4 at 375px: a submit press closes the visible toast and focus stays on the pressed button. At 1280px it leaves the toast alone.
- Rule 3: a newer bottom toast closes the older top one, and the viewport moves to the bottom.

Red/green (logs in `.runs/epic-0004/f2/`):
- `toast-placement.test.ts` without the module: exit 1, import unresolved (`r1-red-placement.log`). One test-only fix followed (jsdom has no `visualViewport` to spy on, so the test passes a fake window). Then exit 0, 21/21 (`r1-green-placement.log`).
- The new `toast.test.tsx` run against r0's `toast.tsx` (`3ca1b57`): exit 1, 5 failed and 17 passed. The failures were the r1 cases: bottom placement, bottom swipe, rule 4 close and rule 3 supersede, plus the viewport token case (`r1-red-toast.log`). Against r1: 43/43 across both files.

## Geometry sweep

`pnpm --filter @eve/web sweep:toast` runs `apps/web/scripts/toast-geometry-sweep.mjs`. It finds two free ports and starts the EPIC-0004 stub (`<main checkout>/.runs/epic-0004/stub/server.mjs`, or `TOAST_SWEEP_STUB`) and Vite against it. It then runs every design-spec.r1 acceptance case in headless Chromium, prints one table row per case, and stops both processes on exit, failure or Ctrl-C. It exits 1 if any case fails and 2 if setup fails.

Playwright is not a repo dependency, and I added none, to keep the lockfile unchanged. The script loads `playwright-core` from `PLAYWRIGHT_CORE_PATH`, then from normal resolution, then from the newest copy in the npx cache. Its Chromium must be installed. This run used playwright-core 1.64.1 (Chromium 1248).

Method, per the spec: emulated touch (`hasTouch`), network idle plus 1.5s settle, `scrollIntoView({ block: start | center | end, behavior: "instant" })`, activation by `tap()` or by focus plus Enter, measured 800ms after the toast appears. A case fails when its check fails. Overlap with any other control is printed in an info column and never fails a case (the "Other sections' buttons may be covered" scenario).

| Spec scenario | Sweep ids | Checks |
|---|---|---|
| Toast stays clear of the pressed Save button (20 examples) | P01–P20 | exactly 1 live toast; no intersection with the pressed button; position opposite (centre vs mid); top ≥ header + 8 or bottom ≤ vh − 16; x 16 to vw − 16 (±1) |
| Saved, then an inline error (6) | E01–E06 | "Saved." exiting immediately after the second press (before the response); no toast over the pressed button or any `[data-slot=alert]`/`[data-slot=field-error]` in its form; at least 1 error rect rendered |
| Other sections' buttons may be covered | info column | recorded, not judged |
| No recent trigger goes to the top | N01 | upper-half press, stub answers after 10.5s, toast is top |
| Swipe dismiss, bottom down and top up | S01, S02 | real mouse drag of 120px; 0 live toasts after |
| Desktop unchanged (768/1280 × upper/lower) | D01–D04 | bottom; right and bottom gaps 16 (±1); width 384 (±1) |
| Screen readers (375, 1280) | A01, A02 | `aria-live=polite` region contains "Saved."; focus stays on Job criteria Save after rule 4 closes the old toast; the error toast renders `role=alert` |
| Reduced motion (375 top, 375 bottom, 1280) | R01–R03 | computed `transition-property: opacity`, ≤150ms, `--enter-distance: 0px`, expected position |

Sweep validation: the same script run against r0 `toast.tsx` exited 1 with 19 of 38 failing (`r1-sweep-against-r0.log`). It reproduces QA's failure classes: the pressed button is covered when scrolled to the top (P01, P04, P10, P13, P16, P20), a stale "Saved." stays live on the next press (E01–E06), and there is no bottom placement (S01, R02).

### Sweep result on candidate `abab286` (08:26–08:28Z, exit 0)

```
id  | result | scenario                | case                              | measured / failure
P01 | PASS   | Clear of pressed Save   | 375x812 Work auth top tap         | btn 72-112 mid 434 → bottom 722-796
P02 | PASS   | Clear of pressed Save   | 375x812 Work auth middle tap      | btn 355-395 mid 434 → bottom 722-796
P03 | PASS   | Clear of pressed Save   | 375x812 Work auth bottom tap      | btn 355-395 mid 434 → bottom 722-796
P04 | PASS   | Clear of pressed Save   | 375x812 Job criteria top tap      | btn 72-112 mid 434 → bottom 722-796
P05 | PASS   | Clear of pressed Save   | 375x812 Job criteria middle tap   | btn 422-462 mid 434 → top 64-138
P06 | PASS   | Clear of pressed Save   | 375x812 Job criteria bottom tap   | btn 772-812 mid 434 → top 64-138
P07 | PASS   | Clear of pressed Save   | 375x812 Contact top tap           | btn 223-263 mid 434 → bottom 722-796
P08 | PASS   | Clear of pressed Save   | 375x812 Contact middle tap        | btn 422-462 mid 434 → top 64-138
P09 | PASS   | Clear of pressed Save   | 375x812 Contact bottom tap        | btn 772-812 mid 434 → top 64-138
P10 | PASS   | Clear of pressed Save   | 375x667 Work auth top tap         | btn 72-112 mid 362 → bottom 577-651
P11 | PASS   | Clear of pressed Save   | 375x667 Work auth middle tap      | btn 350-390 mid 362 → top 64-138
P12 | PASS   | Clear of pressed Save   | 375x667 Work auth bottom tap      | btn 355-395 mid 362 → top 64-138
P13 | PASS   | Clear of pressed Save   | 375x667 Job criteria top tap      | btn 72-112 mid 362 → bottom 577-651
P14 | PASS   | Clear of pressed Save   | 375x667 Job criteria middle tap   | btn 350-390 mid 362 → top 64-138
P15 | PASS   | Clear of pressed Save   | 375x667 Job criteria bottom tap   | btn 627-667 mid 362 → top 64-138
P16 | PASS   | Clear of pressed Save   | 375x667 Contact top tap           | btn 78-118 mid 362 → bottom 577-651
P17 | PASS   | Clear of pressed Save   | 375x667 Contact middle tap        | btn 350-390 mid 362 → top 64-138
P18 | PASS   | Clear of pressed Save   | 375x667 Contact bottom tap        | btn 627-667 mid 362 → top 64-138
P19 | PASS   | Clear of pressed Save   | 375x812 Job criteria bottom Enter | btn 772-812 mid 434 → top 64-138
P20 | PASS   | Clear of pressed Save   | 375x667 Job criteria top Enter    | btn 72-112 mid 362 → bottom 577-651
E01–E06 | PASS | Saved then error      | 375x812 and 375x667 × top/middle/bottom | closed on press; 0 toasts after error; 1 error rect clear
N01 | PASS   | No recent trigger → top | 375x812 answer after 10.5 s       | upper-half press 10.5 s earlier → top
S01 | PASS   | Swipe dismiss           | 375x812 bottom toast, swipe down  | bottom toast dismissed
S02 | PASS   | Swipe dismiss           | 375x812 top toast, swipe up       | top toast dismissed
D01–D04 | PASS | Desktop unchanged     | 768/1280 × upper/lower half       | bottom, gaps 16/16, width 384
A01–A02 | PASS | Screen readers        | 375px, 1280px                     | polite region has Saved.; role=alert; focus kept after rule 4
R01–R03 | PASS | Reduced motion        | 375 top, 375 bottom, 1280 bottom  | opacity 150ms, translate 0

38 passed, 0 failed, 38 cases
```

The full table, including the info column, is in `.runs/epic-0004/f2/r1-sweep.log`. Notes:

- P02, P03 and P12: when the page cannot scroll the Work authorization button far enough, the browser clamps it (y 355 at 812, y 355 at 667). The spec says to judge such cases as measured. P03 measured 375 against mid 434 and goes to the bottom, which is correct. At 667, centre 375 against mid 362 goes to the top.
- E01–E06: the stub returns a 500 without a toast for job criteria (the form shows an inline alert), so 0 toasts remain after the error. The check that matters is that the old "Saved." closed on the press.
- Info only, not a failure: A01 and A02 report that the Work authorization Save loses focus while saving. That button is `disabled` while saving, without `focusableWhenDisabled`, so the browser drops focus on press, before any toast exists. This is pre-existing form behaviour, and the r0 code behaves the same. The Job criteria Save uses `focusableWhenDisabled` and keeps focus through rule 4. Raised below for the Designer as a separate a11y item, outside this scope.
- Not covered by the sweep: the notched-device safe-area check (manual, per the spec).

## Results

| Command (worktree root unless noted) | UTC | Load 1m | Exit | Observed | Log |
|---|---|---|---|---|---|
| `pnpm --filter @eve/web sweep:toast` (candidate) | 08:26:08–08:28:46 | ~16 | 0 | 38/38 passed | `r1-sweep.log` |
| same, with r0 `toast.tsx` swapped in temporarily | 08:22–08:25 | ~16 | 1 | 19 passed, 19 failed | `r1-sweep-against-r0.log` |
| `pnpm --filter @eve/web test` | 08:29:06–08:29:36 | 14.6 | 0 | 66 files, 1102/1102 passed | `r1-web-test.log` |
| `pnpm --filter @eve/web typecheck` | 08:29:36 | ~15 | 0 | `tsc -b` clean | `r1-typecheck.log` |
| `pnpm lint --force` | 08:29:40 | ~15 | 0 | 3/3 tasks, 0 cached | `r1-lint.log` |

The ESLint config lints `**/*.{ts,tsx}` only, so the `.mjs` sweep is not linted. `node --check` passes on it. After each sweep run, no stub or Vite process was left (`pgrep` empty).

## Known risks and trade-offs

- Placement reads the trigger's rect when the toast first renders, not at press time. For a slow save, a scroll between press and response decides by where the button is now. This is the spec's rule 2 ("When `ToastList` first renders a toast id, read the trigger's rect").
- Rule 4 closes every visible toast on any submit press below 768px, including toasts from unrelated earlier actions. This matches the spec.
- The sweep depends on a cached `playwright-core` and its Chromium, outside the lockfile. On a clean machine, set `PLAYWRIGHT_CORE_PATH` or install playwright-core globally. The sweep exits 2 with a clear message when it cannot find one.
- The no-cover guarantee assumes a stack height within the spec's bound (rule 5). The sweep only exercises single toasts.
- jsdom tests for the CSS-only parts still assert class tokens. Real geometry comes from the sweep.

## Blockers and repair handoff

None for this candidate.

Raised for the Designer, outside F2 scope: the Work authorization and Contact details Save buttons drop focus while saving (`disabled` without `focusableWhenDisabled`), unlike Job criteria. Screen-reader users lose their place. Evidence: sweep A01/A02 info column.

Manual, for QA: the notched-device safe-area check from the spec.

## Cost

Mode `reporting_only`. Estimate unavailable: no shared estimate was passed to this role. Actual cost unavailable: no telemetry is available to this role.

## TL;DR

Candidate `abab286` (code at `a1a68a5`). Below 768px each toast is placed once, opposite the half of the content area that holds the last pressed control. With no press in the last 10s it goes to the top. Top toasts swipe up or right, bottom toasts down or right. One position shows at a time. A submit press closes visible toasts before the form submits. Desktop is unchanged. The placement decision is a pure module with 21 unit tests, and `toast.test.tsx` gained 6 r1 cases. New rerunnable sweep `pnpm --filter @eve/web sweep:toast` covers all 38 design-spec.r1 cases: 38/38 pass on the candidate, while r0 fails 19. Web test suite 1102/1102, typecheck and lint pass. Pending: the manual notched-device check. Also noted for the Designer: Work authorization and Contact details Save buttons drop focus while saving, which predates F2 and is outside its scope.
