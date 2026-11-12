# EPIC-F2 Mobile toast placement: design spec r1

Supersedes `design-spec.md`. Scope stays one app-wide component, `apps/web/src/shared/ui/toast.tsx`, with no per-form or copy changes. Placement at 768px and up does not change.

## What changed since r0

QA (`.runs/f2/reports/qa-c1.md`, `finding-f2-overlap.md`) measured candidate `3ca1b57` at 375x812. With the Job criteria Save button scrolled to the bottom, the top toast (y 64–138) covers the Work authorization Save button (y 96–136). The Settings Save buttons are 676px apart in the document, which is less than one screen. Any fixed band of the screen will cover some Save button at some scroll position. The r0 check "no toast overlaps any Save button" cannot be met by placement alone.

r0 also had a gap of its own: a fixed top band covers the pressed button when that button is scrolled to the top of the screen. r0 accepted this as a residual, but the user's intent rules it out.

The user's intent, now the requirement: **a toast never covers the Save button that was just pressed, or that button's inline error.**

## Decision: (b) opposite half, plus (d) narrowed check

Below 768px, each new toast is placed on the half of the content area opposite the control that triggered it. If the pressed control's centre is in the lower half, the toast goes top-centre, under the header. If it is in the upper half, the toast goes bottom-centre, above the home indicator. Pressing a submit button closes any toasts already showing, so a stale "Saved." can never sit over the next attempt's error. The acceptance check is narrowed to (d): the pressed button and its inline error stay uncovered. A Save button in another section may be covered briefly.

Why, from DESIGN.md:

- DESIGN.md:3 asks for a calm, exact and trustworthy Operate tool. The control the Candidate is acting on, and the error about it, are the facts that must stay visible. A brief cover over another section's button hides nothing the Candidate is using, and the toast does not take focus.
- DESIGN.md:3 also says the Candidate should "find everything without noticing the design". Placing the toast relative to the pressed control keeps it close to the action without covering it, which is less noticeable than moving the user's work out of view.
- `designer.md` (Status and feedback) makes a toast the pattern for a low-risk acknowledgement that is already visible in the record. "Saved." fits that rule. Replacing it with inline text, option (c), would break the app-wide pattern on mobile only and change about 25 toast call sites (`qa-c1.md`, Regression).
- "Exact" (DESIGN.md:3): a "Saved." toast from the last attempt that is still showing next to a new failure contradicts it. Closing toasts on a new submit removes the contradiction.

Rejected:

| Option | Why not |
|---|---|
| (a) Compact one-line toast at the top | Still a fixed band. It covers the pressed button whenever that button is scrolled to the top. At 375x667 the sections sit closer, so more buttons fall in the band. Clamping error text to one line hides recovery copy. |
| (c) Inline confirmation instead of a toast on mobile | Changes the feedback pattern on mobile only and touches every form that toasts. Too large for a placement fix and out of step with `designer.md`. Kept as a possible per-feature redesign. |
| (d) alone, with a fixed top band | Fails the intent when the pressed button is scrolled to the top of the screen: the top-position examples below would fail. |

## Behaviour below 768px

1. **Trigger.** In a capture-phase `click` listener on `document`, record the last activated control: `event.target.closest('button, [role="button"], a')`. A keyboard Enter or Space, and implicit form submission by pressing Enter in a field, both fire `click` on the button, so one listener covers pointer and keyboard.
2. **Position, decided once per toast.** When `ToastList` first renders a toast id, read the trigger's `getBoundingClientRect()`. Use the trigger only if it is still connected and was activated within the last 10s. Otherwise the toast goes to the top. Then:
   - `contentTop` = sticky header bottom (`--header-height` + `env(safe-area-inset-top)`).
   - `contentBottom` = `visualViewport.height` (fall back to `innerHeight`) − `env(safe-area-inset-bottom)`.
   - `mid = (contentTop + contentBottom) / 2`.
   - If the trigger's centre y ≥ `mid`, the toast goes to the top. If it is below `mid`, the toast goes to the bottom.

   Store the result in a map keyed by toast id. A toast never moves after it appears.
3. **One position at a time.** The viewport takes the position of the newest toast. If a new toast's position differs from the toasts already showing, close the older ones; they are superseded.
4. **Supersede on submit.** A click on a `button[type="submit"]` closes all visible toasts (`toast.close()`) before the request starts. The new outcome brings its own toast: success or error toasts are placed by rule 2, and an inline error shows with no toast over it.
5. **Height bound.** The no-cover guarantee holds while the toast stack is no taller than `mid − contentTop − 24px`. That is 354px at 375x812 and 281px at 375x667. The existing stack limit of 3, with 12px peek, and the longest current copy (the C-ERR-2 error at 74px) give at most about 98px. Do not clamp text.

## Exact classes and props

| Part | Top (below 768px) | Bottom (below 768px, new) | 768px and up (unchanged) |
|---|---|---|---|
| Viewport `data-position` | `top` | `bottom` | `bottom`, whatever the trigger |
| Viewport vertical | `top-[calc(var(--header-height,3.5rem)+env(safe-area-inset-top,0px)+0.5rem)] bottom-auto` | `top-auto bottom-[max(1rem,calc(env(safe-area-inset-bottom,0px)+0.5rem))]` | `md:top-auto md:bottom-4` |
| Viewport horizontal | `left-[max(1rem,env(safe-area-inset-left,0px))] right-[max(1rem,env(safe-area-inset-right,0px))] mx-auto w-auto max-w-sm` | same | `md:right-4 md:left-auto md:mx-0 md:w-full` |
| `Toast` `data-position` | `top` | `bottom` | `bottom` |
| `swipeDirection` | `["up", "right"]` | `["down", "right"]` | `["down", "right"]` |
| Anchor, stack, enter and exit | the candidate's top variant (`origin-top`, stacks downward, `--enter-sign` negative) | the candidate's bottom variant (`origin-bottom`, stacks upward, enters from below) | as is |
| Reduced motion | opacity only, 150ms or less, no translate | same | same |

Keep the candidate's sign-variable classes. Viewport classes switch on `data-[position=top]` and `data-[position=bottom]`, scoped below `md`. Unchanged: `z-50`, the live region (`role="region"`, `aria-live="polite"`), `role="alert"` for high-priority toasts, timeouts, content, icons and the close button. The 500ms non-reduced transition is still above DESIGN.md's 150–220ms; see Open question.

## Acceptance checks

Run them against the Settings page with a coarse pointer, after the layout has settled (wait for network idle, then 1.5s). "Pressed button" means the Save button that was activated. "Its inline error" means every `[data-slot="alert"]` and `[data-slot="field-error"]` inside the same `<form>`. Rects come from `getBoundingClientRect()`, measured 800ms after activation. Frontend commits the sweep as a rerunnable script (QA finding T-1), and QA reruns it.

Scroll positions:
- **top**: `scrollIntoView({ block: "start" })`. `scroll-padding-top` already puts the button about 16px under the header.
- **middle**: `block: "center"`.
- **bottom**: `block: "end"`.

When the page cannot scroll far enough, the browser clamps the position. Record the actual y and judge the case as measured; never skip it.

```gherkin
Feature: Mobile toast never covers the pressed button or its error

  Scenario Outline: Toast stays clear of the pressed Save button
    Given the viewport is <size> with a coarse pointer
    And the "<section>" "Save changes" button is scrolled to the <position>
    When the Candidate activates that button by <input>
    Then exactly one toast is visible
    And the toast rect does not intersect the pressed button's rect
    And the toast is on the opposite half: data-position is "top" when the button centre y >= mid, else "bottom"
    And a top toast's top edge >= header bottom + 8px, and a bottom toast's bottom edge <= viewport height - 16px
    And the toast's left edge is 16px and its right edge is viewport width - 16px
    Examples:
      | size    | section            | position | input |
      | 375x812 | Work authorization | top      | tap   |
      | 375x812 | Work authorization | middle   | tap   |
      | 375x812 | Work authorization | bottom   | tap   |
      | 375x812 | Job criteria       | top      | tap   |
      | 375x812 | Job criteria       | middle   | tap   |
      | 375x812 | Job criteria       | bottom   | tap   |
      | 375x812 | Contact details    | top      | tap   |
      | 375x812 | Contact details    | middle   | tap   |
      | 375x812 | Contact details    | bottom   | tap   |
      | 375x667 | Work authorization | top      | tap   |
      | 375x667 | Work authorization | middle   | tap   |
      | 375x667 | Work authorization | bottom   | tap   |
      | 375x667 | Job criteria       | top      | tap   |
      | 375x667 | Job criteria       | middle   | tap   |
      | 375x667 | Job criteria       | bottom   | tap   |
      | 375x667 | Contact details    | top      | tap   |
      | 375x667 | Contact details    | middle   | tap   |
      | 375x667 | Contact details    | bottom   | tap   |
      | 375x812 | Job criteria       | bottom   | Enter |
      | 375x667 | Job criteria       | top      | Enter |

  Scenario Outline: Saved, then an inline error, never shows a toast over the error
    Given the viewport is <size>
    And the Job criteria "Save changes" button is scrolled to the <position>
    When a save succeeds and the toast "Saved." appears
    And the next save fails with a server error that shows the inline save alert
    Then the "Saved." toast closed when the second save was pressed
    And 800ms after the alert appears, no toast intersects the pressed button or any rect of its inline error
    Examples:
      | size    | position |
      | 375x812 | top      |
      | 375x812 | middle   |
      | 375x812 | bottom   |
      | 375x667 | top      |
      | 375x667 | middle   |
      | 375x667 | bottom   |

  Scenario: Other sections' buttons may be covered
    Given a toast is visible at 375px
    Then only the pressed button and its inline error are checked for overlap
    And an overlap with another section's control is recorded as information, not a failure

  Scenario: Toast with no recent trigger goes to the top
    Given the viewport is 375x812
    When a toast is added with no control activated in the last 10s
    Then data-position is "top"

  Scenario: Bottom toast dismisses by swiping down, top toast by swiping up
    Given the viewport is 375x812
    When the Candidate swipes a bottom toast downward, and a top toast upward
    Then each toast is dismissed

  Scenario Outline: Desktop placement is unchanged
    Given the viewport is <width>x900
    And the pressed Save button is in the <half> half of the viewport
    When a toast is shown
    Then data-position is "bottom"
    And viewport width - toast right edge = 16px, within 1px
    And viewport height - toast bottom edge = 16px, within 1px
    And the toast width is 384px, within 1px
    Examples:
      | width | half  |
      | 768   | upper |
      | 768   | lower |
      | 1280  | upper |
      | 1280  | lower |

  Scenario Outline: Screen readers still announce toasts
    Given the viewport is <width>
    When the "Saved." toast is shown
    Then "Saved." is inside the role="region" with aria-live="polite"
    And an error toast renders with role="alert"
    And focus stays on the pressed button, also after rule 4 closes an older toast
    Examples:
      | width |
      | 375   |
      | 1280  |

  Scenario: Reduced motion
    Given prefers-reduced-motion is "reduce"
    When a toast enters or exits at 375px (top and bottom) or 1280px
    Then the computed transition is opacity only, 150ms or less, with no translate
```

Manual check: on a notched iPhone or a notched simulator, save each Settings section with its button at the top and at the bottom of the screen. The toast must clear the notch, the home indicator and the pressed button. Device emulation cannot show safe-area insets.

## Open question

The toast's 500ms enter and exit is above DESIGN.md's 150–220ms. It is unchanged here to keep scope small. It is a candidate for a follow-up.

## TL;DR

- No fixed band can clear every Settings Save button at 375px, because the buttons are less than one screen apart. The requirement is narrowed to the user's intent: a toast never covers the pressed button or its inline error.
- Decision: (b) plus (d). Below 768px, each toast goes to the half of the content area opposite its trigger: top under the header, or bottom above the home indicator, with safe-area offsets. A toast never moves after it appears. A submit click closes older toasts.
- `toast.tsx` is the only file that changes: a capture `click` listener, a per-id position map, `data-position` top or bottom with matching swipe directions. 768px and up stays bottom-right, 16px in, 384px wide.
- Checks: 18 geometry cases (3 sections × top/middle/bottom × 375x812 and 375x667) plus 2 keyboard cases, 6 saved-then-error cases, and measured desktop placement at 768 and 1280. The screenshot baseline is dropped.
- Accepted: another section's control may sit under the toast briefly. Rejected: compact top band, inline-only on mobile, and the narrowed check alone with a fixed band.
