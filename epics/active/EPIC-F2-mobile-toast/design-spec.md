# EPIC-F2 Mobile toast placement: design spec

Scope: one app-wide change to the toast viewport. No copy changes and no per-form changes. Desktop (768px and up) keeps its placement. **Superseded 2026-11-10 for the desktop half: the app toaster moved to top right, so only the below-768px rule remains in force (EPIC-0013 D4).**

## Problem

At 375px, the "Saved." toast covers the "Save changes" button it acknowledges. It stays there for its full duration and can cover the next save's error alert (EPIC-0004 `design-review.md:32`, evidence `R/14-settings-saved-toast-375.png` and `R/15-settings-server-dup-375.png`). The finding was deferred as app-wide in `design-review.r1.md:76` and `design-review.r2.md:88`.

The review calls this a Sonner toast, but the app does not use Sonner. `apps/web/package.json:15` depends on `@base-ui/react`, and no `sonner` import exists under `apps/web/src`. That means the fix uses Base UI viewport classes and the `Toast.Root` `swipeDirection` prop. Sonner's `offset` and `mobileOffset` props do not exist here.

Evidence:

| Fact | Location |
|---|---|
| One app-wide `<Toaster>` wraps the router | `apps/web/src/app/app.tsx:21` |
| Viewport is fixed to the bottom at every width: `fixed inset-x-4 bottom-4 … max-w-sm`, moving to the right at `sm` | `apps/web/src/shared/ui/toast.tsx:30` |
| Toasts anchor at `bottom-0`, `origin-bottom`, stack upward, and enter and exit with `translateY(150%)` | `apps/web/src/shared/ui/toast.tsx:43-57` |
| Transitions run for 500ms with no reduced-motion handling. DESIGN.md allows 150 to 220ms and requires reduced motion to be honoured | `toast.tsx:45`, `DESIGN.md:48-57` |
| Close button grows to 40px on coarse pointers, so a toast is about 72px tall | `toast.tsx:119`, `apps/web/src/shared/ui/button.tsx:32` |
| `toast.add` for success (role `status`) and error (`priority: "high"`) | `apps/web/src/shared/lib/action-failed.ts:9-21` |
| Settings forms that show "Saved." or an error toast: Work authorization, Job criteria (full-width Save below `sm`), Contact details | `pages/settings/ui/settings-page.tsx:38-40`; Save buttons at `edit-candidate-settings/ui/work-authorization-form.tsx:78`, `edit-job-criteria/ui/job-criteria-form.tsx:273`, `edit-contact-details/ui/contact-details-form.tsx:176` |
| Settings Save buttons sit in the page flow. They are not sticky. The user scrolls them into the thumb zone at the bottom of the screen, where the toast sits | same files |
| Sticky header is `--header-height` (3.5rem), padded by `env(safe-area-inset-top)` below 768px. `viewport-fit=cover` is set | `components/app-shell/ui/site-header.tsx:7`, `app/styles/index.css:218-223`, `apps/web/index.html:6` |
| The shared mobile breakpoint is 768px | `apps/web/src/shared/lib/use-mobile.ts:3` |

## Decision

Below 768px, show toasts at the top of the screen, centred, just under the sticky header and clear of the safe area. They stack downward and swipe up or right to dismiss. Under reduced motion, toasts fade with no slide at every width. At 768px and up, placement stays the same.

Why top placement: Settings Save buttons are in-flow and the user taps them near the bottom of the screen. The top of the content area is the part of the screen the user is least likely to be using at that moment, and the sticky header stays uncovered. iOS and Android system banners use the same convention.

### Alternatives rejected

| Alternative | Why rejected |
|---|---|
| Larger bottom offset that clears the action area | The Save buttons are not sticky, so no fixed bottom offset clears them. Each scroll position puts a different Save button under the toast. |
| Inline "Saved" status next to each button | Changes three forms and the app-wide feedback pattern. It belongs in a per-feature redesign, not a placement fix. |
| Shorter toast duration | The button is still covered for part of the time, and a short duration hurts screen reader and slow readers. |
| Top placement at every width | Changes desktop with no reported problem there. |
| Breakpoint at `sm` (640px) | Out of step with `useIsMobile` and the header safe-area rule, which both switch at 768px. |

## Exact props and classes per breakpoint

`apps/web/src/shared/ui/toast.tsx` is the only file that changes. In `ToastList`, read `useIsMobile()` (768px) and pass the result to each `Toast` as `data-position` plus `swipeDirection`. The viewport uses the CSS `md` breakpoint, which is the same 768px.

| Part | Below 768px (new) | 768px and up (unchanged) |
|---|---|---|
| Viewport position | `top-[calc(var(--header-height,3.5rem)+env(safe-area-inset-top,0px)+0.5rem)] bottom-auto`. The fallback is needed because the portal renders outside the AppShell element that sets `--header-height` | `md:top-auto md:bottom-4` |
| Viewport horizontal | `left-[max(1rem,env(safe-area-inset-left,0px))] right-[max(1rem,env(safe-area-inset-right,0px))] mx-auto w-auto max-w-sm` | `md:right-4 md:left-auto md:mx-0 md:w-full`. Today these are `sm:` classes; moving them to `md:` keeps 768px and up identical |
| `Toast` `data-position` | `"top"` | `"bottom"` |
| `Toast` `swipeDirection` | `["up", "right"]` | `["down", "right"]` (Base UI default) |
| Anchor | `data-[position=top]:top-0 data-[position=top]:bottom-auto data-[position=top]:origin-top` | `bottom-0 origin-bottom` |
| Collapsed stack transform | Same formula with the signs flipped so toasts behind peek downward: `translateY(calc(var(--toast-swipe-movement-y) + var(--toast-index)*var(--peek) + var(--shrink)*var(--height)))` | as is |
| Expanded `--offset-y` | `calc(var(--toast-offset-y) + var(--toast-index)*var(--gap) + var(--toast-swipe-movement-y))` | as is |
| Enter (`data-starting-style`) and non-swipe exit | `translateY(-150%)` | `translateY(150%)` |
| Hover gap bridge (`after:`) | `after:top-auto after:bottom-full` | `after:top-full` |
| Reduced motion, all widths | `motion-reduce:transition-opacity motion-reduce:duration-150`. Under `motion-reduce`, starting and ending styles use `opacity-0` with no `translate`. Swipe still follows the finger | Same rule. This is the only change at 768px and up, and DESIGN.md:57 requires it |

Unchanged: `z-50`, `max-w-sm`, toast content, icons, the close button, the Base UI live region (`role="region"`, `aria-live="polite"`), `role="alert"` for high-priority toasts, timeouts, and the limit of 3 toasts.

Residual risk: when the user scrolls a Save button to the top edge of the screen just before tapping it, the top toast can still cover it. The toast lasts for its timeout and can be swiped away, so this is accepted. The button keeps focus, so keyboard users are not affected.

## Acceptance criteria

```gherkin
Feature: Mobile toast placement

  Background:
    Given a signed-in Candidate on /settings with seeded settings

  Scenario Outline: Saved toast never covers a Save button at 375px
    Given the viewport is 375x812 with a coarse pointer
    And the "<section>" "Save changes" button is scrolled to the <position> of the viewport
    When the Candidate changes a field in "<section>" and taps "Save changes"
    Then the "Saved." toast is visible
    And the toast's bounding box does not intersect any visible "Save changes" button
    And the toast's top edge is at or below the sticky header's bottom edge plus 8px
    And the toast does not cover the sticky header
    Examples:
      | section            | position |
      | Work authorization | bottom   |
      | Work authorization | middle   |
      | Job criteria       | bottom   |
      | Job criteria       | middle   |
      | Contact details    | bottom   |
      | Contact details    | middle   |

  Scenario: Error toast after a saved toast does not cover the error alert or Save at 375px
    Given the viewport is 375x812
    When a save succeeds and the next save fails with a server field error
    Then no toast intersects the "Save changes" button or the inline save alert

  Scenario: Safe area is respected
    Given the viewport is 375x812 with safe-area-inset-top 47px emulated
    When a toast is shown
    Then its top edge is at least 56px + 47px + 8px from the top of the viewport

  Scenario: Mobile toast dismisses by swiping up
    Given the viewport is 375x812
    When the Candidate swipes the toast upward
    Then the toast is dismissed

  Scenario Outline: Desktop placement is unchanged
    Given the viewport is <width>x900
    When a toast is shown
    Then the toast is anchored 16px from the bottom and 16px from the right edge, at most 384px wide
    And a screenshot matches the pre-change baseline R/05-settings-saved-toast-1280.png within tolerance
    Examples:
      | width |
      | 768   |
      | 1280  |

  Scenario Outline: Screen readers still announce toasts
    Given the viewport is <width>
    When the "Saved." toast is shown
    Then "Saved." is inside the region with aria-live="polite"
    And an error toast is rendered with role="alert"
    And focus stays on the "Save changes" button
    Examples:
      | width |
      | 375   |
      | 1280  |

  Scenario: Reduced motion
    Given prefers-reduced-motion is "reduce"
    When a toast enters or exits at 375px or 1280px
    Then it changes opacity only, over 150ms or less, with no translate
```

QA check: on a real iPhone or a simulator with a notch, open Settings and save each section. The toast appears below the header and the notch and covers no Save button. Device emulation cannot show safe areas, so this check needs a real device or simulator.

## TL;DR

- Problem: the app-wide toast is fixed at the bottom (`toast.tsx:30`) and covers the in-flow Settings "Save changes" buttons at 375px (EPIC-0004 `design-review.md:32`). The library is Base UI Toast, not Sonner.
- Decision: below 768px, show toasts top-centre under the sticky header, offset by `--header-height` (3.5rem fallback), `safe-area-inset-top`, and 0.5rem. They stack downward and swipe up or right to dismiss. Placement at 768px and up is unchanged.
- One file changes: `apps/web/src/shared/ui/toast.tsx`. It uses viewport `md:` classes, plus `useIsMobile()` to set `data-position` and `swipeDirection` on each toast.
- Reduced motion at every width: opacity fade of 150ms or less, no slide. Live region and alert roles are untouched.
- Accepted residual: a Save button scrolled to the very top can still sit under the toast. The toast is transient and can be swiped away.
