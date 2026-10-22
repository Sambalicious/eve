# EPIC-F2 Mobile toast: design spec r2 (motion timing)

Extends `design-spec.r1.md`; r1 stays authoritative for placement, supersede rules, geometry and screen-reader behaviour. r2 resolves r1's Open question: the toast's 500ms enter and exit exceed DESIGN.md's motion rule (DESIGN.md:51, ease-out `cubic-bezier(0.25, 1, 0.5, 1)`, 150 to 220ms). Run g3, branch `fix/toast-motion-duration`. The only file that changes is `apps/web/src/shared/ui/toast.tsx`, plus its tests and the sweep script.

## Current state (origin/main, measured from `toast.tsx`)

| Layer | Where | Now | DESIGN.md |
|---|---|---|---|
| Root transform (enter, exit, swipe exit, reflow) | `Toast`, line 66 | 500ms `cubic-bezier(0.22,1,0.36,1)` | over range, off-curve |
| Root opacity (limited, reduced-motion fade) | `Toast`, line 66 | 500ms, `ease` (no curve given) | over range, off-curve |
| Root height (stack collapse and expand) | `Toast`, line 66 | 150ms, `ease` | in range, off-curve |
| Content opacity (behind/expanded fade) | `ToastContent`, line 93 | 250ms `cubic-bezier(0.22,1,0.36,1)` | over range, off-curve |
| Orphan exit fade (CR-03) | `ToastList`, line 272 | opacity 150ms, `ease`, `!important` | in range, off-curve |
| Reduced motion | `Toast`, line 68 | opacity 150ms, Tailwind default curve | in range, off-curve |
| During a swipe drag | Base UI inline style | `transition: none` | correct |

## Decision

One curve everywhere: DESIGN.md's `cubic-bezier(0.25, 1, 0.5, 1)` (written `E` below). Enter and reflow take 200ms. Every exit takes 150ms. The system is responding, not the Candidate deciding, so the exit is snappier than the enter (emil-design-eng: make exit faster than enter). Both stay inside 150 to 220ms. Mobile and desktop use identical values: the motion is the same component on both, and only the direction sign differs (r1).

Purpose (animate, step 2): spatial consistency. The toast leaves the way it came, which makes swipe-to-dismiss obvious. Frequency tier: occasional, so standard motion applies. Tool: the existing CSS transitions; they retarget when toasts arrive quickly, which keyframes would not.

## Timing table

"Desktop" means 768px and up (bottom-right). "Mobile" means below 768px, top or bottom half. Values are the same in both columns by design and are listed per cell so the tests can cite them.

| Motion | Trigger | Property | Mobile (top and bottom) | Desktop | Reduced motion (all widths) |
|---|---|---|---|---|---|
| Enter | toast mounts (`data-starting-style` removed) | transform: from `translateY(±150%)` to rest | 200ms `E` | 200ms `E` | no transform; opacity 0 → 1, 150ms `E` |
| Exit | timeout, close button, rule 3 supersede, rule 4 submit | transform: to `translateY(±150%)` | 150ms `E` | 150ms `E` | no transform; opacity 1 → 0, 150ms `E` |
| Swipe drag | pointer down and move | none (follows finger) | `transition: none` (Base UI) | same | same (swipe still follows the finger, r1) |
| Swipe dismiss | release past threshold | transform: from finger position to +150% in swipe direction | 150ms `E` | 150ms `E` | no slide past the finger; opacity 1 → 0, 150ms `E` |
| Swipe cancel | release before threshold | transform: back to rest | 200ms `E` | 200ms `E` | opacity only; transform snaps (150ms opacity, no change visible) |
| Stack reflow | a toast is added or removed, or the stack expands on hover/focus | transform (index, peek, scale) | 200ms `E` | 200ms `E` | no transform transition; positions snap |
| Stack reflow | same | height (frontmost height ↔ own height) | 150ms `E` | 150ms `E` | snaps |
| Stack reflow | toast moves behind or to the front | content opacity (`data-behind` ↔ `data-expanded`) | 200ms `E` | 200ms `E` | 150ms `E` |
| Over the limit | 4th toast (`data-limited`) | opacity → 0 | 200ms `E` | 200ms `E` | 150ms `E` |
| Orphan exit | exiting toast on the other half after the viewport flips (CR-03) | opacity → 0, `transform: none` | 150ms `E` | n/a (desktop never flips) | 150ms `E` |

Enter distance stays `--enter-distance: 150%`; under reduced motion it stays `0px`.

## Exact classes

| Part | Replace | With |
|---|---|---|
| `Toast` base transition (line 66) | `[transition:transform_500ms_cubic-bezier(0.22,1,0.36,1),opacity_500ms,height_150ms]` | `[transition:transform_200ms_cubic-bezier(0.25,1,0.5,1),opacity_200ms_cubic-bezier(0.25,1,0.5,1),height_150ms_cubic-bezier(0.25,1,0.5,1)]` |
| `Toast` exit (new class, same string) | — | `data-ending-style:[transition-duration:150ms]` (one value, applies to all three layers) |
| `Toast` reduced motion (line 68) | `motion-reduce:transition-opacity motion-reduce:duration-150` | `motion-reduce:transition-opacity motion-reduce:duration-150 motion-reduce:ease-[cubic-bezier(0.25,1,0.5,1)]`; keep `motion-reduce:[--enter-distance:0px]` and both `opacity-0` classes |
| `ToastContent` (line 93) | `transition-opacity duration-250 ease-[cubic-bezier(0.22,1,0.36,1)]` | `transition-opacity duration-200 ease-[cubic-bezier(0.25,1,0.5,1)] motion-reduce:duration-150` |
| Orphan (line 272) | `data-orphaned:[transition:opacity_150ms]!` | `data-orphaned:[transition:opacity_150ms_cubic-bezier(0.25,1,0.5,1)]!`; keep `[transform:none]!` and `opacity-0!` |
| Comment in `toast.test.tsx` near `DISMISS_WINDOW_MS` | "Longer than the toast's 500ms exit transition" | "Longer than the toast's 150ms exit transition"; the 700ms window itself stays |

No new token: `index.css` has no easing or duration variables, and adding one is out of scope for a one-file fix (animate rule 3 forbids a parallel system, and none exists yet).

## Acceptance checks

Computed values from a browser read seconds (`0.2s`); jsdom after `expandTransitionShorthand` keeps `200ms`. Both helpers already convert to ms. "Layers" are in declared order: transform, opacity, height.

### Unit tests (`apps/web/src/shared/ui/toast.test.tsx`, existing `applyTailwind` + `computedTransition`)

Run for each of the three existing cases: 375 top (saveY 796), 375 bottom (saveY 88), 1280 bottom.

```gherkin
Feature: Toast motion timing follows DESIGN.md

  Scenario Outline: Resting toast, motion allowed
    Given the "Saved." toast is shown at <width>px, <position>
    Then transition-property is exactly "transform, opacity, height"
    And transition-duration in ms is exactly [200, 200, 150]
    And maxMs is greater than 150 and at most 220
    And the class list contains "cubic-bezier(0.25,1,0.5,1)" and not "cubic-bezier(0.22,1,0.36,1)" and not "500ms"
    And --enter-distance is "150%"

  Scenario Outline: Exiting toast, motion allowed
    Given a clone of the shown toast with data-ending-style="" set, appended to the body
    Then transition-property is exactly "transform, opacity, height"
    And transition-duration in ms is exactly [150, 150, 150]

  Scenario Outline: Reduced motion, resting and exiting
    Given prefers-reduced-motion is "reduce"
    Then transition-property is exactly "opacity"
    And transition-duration is exactly 150ms, for the shown toast and for the data-ending-style clone
    And --enter-distance is "0px"

  Scenario Outline: Orphaned toast
    Given a clone of the shown toast with data-ending-style="" and data-orphaned="" set
    Then transition-property is exactly "opacity" and transition-duration is exactly 150ms
    And transform is "none" and opacity is "0"
    And the result is the same with and without reduced motion

  Scenario Outline: Toast content
    Given the shown toast's [data-slot="toast-content"]
    Then transition-property is "opacity" and transition-duration is 200ms
    And with reduced motion it is 150ms

    Examples:
      | width | position |
      | 375   | top      |
      | 375   | bottom   |
      | 1280  | bottom   |
```

The clone is needed because Base UI removes the toast after the exit and jsdom never fires `transitionend`. The existing control test ("without reduce: the same toast slides") keeps `maxMs > 150` and gains `maxMs <= 220`. All existing swipe tests pass unchanged with the 700ms window.

### Sweep (`apps/web/scripts/toast-geometry-sweep.mjs`, real Chromium)

Add a "Motion timing" scenario group, `M` ids, next to "Reduced motion". Read per-layer timing from `el.getAnimations()` (each `CSSTransition` has `transitionProperty`, `effect.getTiming().duration` and `.easing`); fall back to `getComputedStyle` `transition-duration` and `transition-timing-function`. Easing must read `cubic-bezier(0.25, 1, 0.5, 1)` on every layer.

| Case | Setup | Pass when |
|---|---|---|
| M enter, 375 top / 375 bottom / 1280 bottom | Use the existing trigger setup (`scrollTo` bottom for top, top for bottom), capture the toast with a `MutationObserver` on insert, read its transitions in the next 2 frames | transform 200, opacity 200 (if running), easing `E` |
| M exit, same three | Click `[data-slot="toast-close"]`; observer catches `data-ending-style` and records `performance.now()` until the node is removed | computed durations `0.15s, 0.15s, 0.15s`; node removed within 150ms + 100ms of `data-ending-style` |
| M resting, same three | 800ms (`MEASURE_MS`) after the toast appears | `transition-duration` is `0.2s, 0.2s, 0.15s` |
| M swipe drag, 375 bottom and top | During `swipeCase`, after the 4th `mouse.move` | computed `transition-duration` is `0s` (inline `transition: none`) |
| M swipe dismiss, 375 bottom and top | After `mouse.up` in `swipeCase` | `data-swipe-direction` set, durations 0.15s, node removed within 250ms |
| M orphan, 375x812 | Job criteria Save at bottom → top toast; within 1s tap Work authorization Save scrolled to top (submit closes the top toast, new toast goes bottom) | observer sees `data-orphaned`; on that node `transition-property` `opacity`, duration `0.15s`, easing `E`, `transform` `none`; removed within 250ms |
| M reflow, 1280x900 | Show two toasts 300ms apart (Save twice with `putDelay` 0, or via the stub) | the older toast's transitions after the second insert: transform 200ms `E`, height 150ms `E`; its content opacity 200ms |
| R (existing), 375 top / 375 bottom / 1280 | unchanged setup, `reducedMotion: "reduce"` | as now, plus duration exactly 150 (was `<= 150`) and easing `E` |

The existing 18 placement, 2 keyboard, 6 saved-then-error, no-trigger, swipe, desktop and screen-reader cases must report the same pass results as on origin/main. Their 800ms measure wait and 900ms swipe wait stay; both already exceed the new 200ms and 150ms.

## What must not change

- Placement and behaviour from r1: opposite-half rule, the 10s trigger window, one position at a time, supersede on submit, the orphan approach (fade in place with `transform: none`), desktop bottom-right 16px in and 384px wide.
- Direction and distance: `--enter-sign`, `--stack-sign`, `--enter-distance: 150%`, swipe directions (`["up","right"]` top, `["down","right"]` bottom), Base UI swipe threshold, and `transition: none` while dragging.
- Stack geometry: limit 3, `--gap` 0.75rem, `--peek` 0.75rem, scale step 0.1, z-index order, the hover gap pseudo-element.
- Reduced motion stays opacity only with `--enter-distance: 0px`. The opacity fade is kept, not removed.
- Timeouts, copy, icons, close button, `role="region"` with `aria-live="polite"`, `role="alert"`, focus behaviour.
- Button press feedback and every other component's motion. No `index.css` token is added.
- Sweep constants `SETTLE_MS` (1500), `MEASURE_MS` (800), and the test `DISMISS_WINDOW_MS` (700).

## Open design questions

- The animate skill's toast recipe (Sonner) suggests about 400ms with `ease`. DESIGN.md:51 wins (designer.md, Precedence); recorded only for the product owner's awareness. No action.
- A shared `--ease-out` / duration token in `index.css` would let toast, dialogs and the theme crossfade cite one value. That is a separate, app-wide change.

## TL;DR for downstream agents

- One file, `toast.tsx`: every toast layer uses DESIGN.md's `cubic-bezier(0.25, 1, 0.5, 1)`.
- Enter and stack reflow: transform 200ms, opacity 200ms, height 150ms, content fade 200ms. Exit, swipe dismiss and orphan fade: 150ms. Swipe drag: no transition. Same on mobile and desktop.
- Reduced motion: opacity only, exactly 150ms, same curve, `--enter-distance: 0px`, on enter, exit, swipe dismiss and orphan.
- Checks: unit computed durations `[200,200,150]` resting, `[150,150,150]` exiting (clone with `data-ending-style`), 150 orphan and reduced; sweep reads `getAnimations()` for enter, exit, swipe, orphan and reflow and times node removal within 250ms.
- Unchanged: placement, directions, 150% distance, swipe rules, stack geometry, timeouts, a11y, test waits.
