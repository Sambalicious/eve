# g1 Frontend spec: Settings Save buttons keep focus while saving (decision O4)

Author: Frontend Engineer, run g1. Branch `fix/save-focus-while-saving`, from origin/main `71a100d`.
Mode: bug repair, scope approved by the user as decision O4. Independent QA and code review still required.

## TL;DR

- The Work authorization and Contact details Save buttons used native `disabled` while saving. Browsers move focus from a disabled button to `<body>`, so keyboard and screen-reader users lost their place.
- Both buttons now match Job criteria: `disabled={isSaving}` plus `focusableWhenDisabled` (Base UI). Base UI then renders `aria-disabled="true"` instead of native `disabled`, keeps the button in the tab order, and blocks activation.
- Both submit handlers now return early while a save is pending (`if (isSaving) return`), as Job criteria does. Without native `disabled`, Enter in a text field would otherwise submit the form a second time.
- New test file `apps/web/src/app/__tests__/settings-save-focus.test.tsx`, 6 cases. Without the fix, 2 fail (Work authorization and Contact focus cases). Without only the submit guard, 2 fail (Work authorization and Contact double-activation cases). With the fix, 6 pass.
- Full web suite: 68 files, 1131 tests pass. Typecheck and `pnpm lint --force` pass.

## How Job criteria keeps focus (the reference)

`apps/web/src/features/edit-job-criteria/ui/job-criteria-form.tsx`:

- line 273: `<Button type="submit" aria-busy={isSaving} disabled={isSaving} focusableWhenDisabled>`
- line 138: `submit` returns early when `isSaving`.

`Button` (`apps/web/src/shared/ui/button.tsx`) wraps `@base-ui/react/button`. With `focusableWhenDisabled`, Base UI swaps the native attribute for `aria-disabled` and ignores clicks and key activation while disabled.

## Changes

| File | Change |
|---|---|
| `apps/web/src/features/edit-candidate-settings/ui/work-authorization-form.tsx` | Save gets `focusableWhenDisabled`; `submit` returns early while saving |
| `apps/web/src/features/edit-contact-details/ui/contact-details-form.tsx` | Same |
| `apps/web/src/app/__tests__/settings-save-focus.test.tsx` | New: 6 cases, below |

No copy, layout, API, or token changes. The "Saving…" label and spinner are unchanged.

## Tests (written first)

Each case runs for Location and work authorization, Job criteria (regression of the reference) and Contact details. The PUT is held by an MSW handler until the test releases it.

1. **Focus stays on Save during and after saving.** Focus Save, press Enter. While pending: the same element is still focused, has no native `disabled`, has `aria-disabled="true"` and `aria-busy="true"`. After the save: "Saved." toast, Save is focused, and has neither `aria-disabled="true"` nor `aria-busy="true"`.
   The native-`disabled` assertion is there because jsdom keeps focus on a natively disabled button, unlike browsers; asserting only `toHaveFocus()` would pass on the bug.
2. **A pending Save cannot be activated again.** Click Save, then while pending: click it, press Enter and Space on it, and press Enter in a text field of the same form. Exactly one PUT is sent, before and after release.

   The last step fires a direct `submit` event on the form. Base UI already blocks clicks, Enter and Space on the button, and in jsdom it also blocks implicit submission from a field, so only the direct submit proves the `isSaving` guard.

Mutation check: with the `isSaving` guard removed from both forms, case 2 fails for Work authorization and Contact details (2 sent PUTs); restored, all 6 pass.

## Verification evidence

Candidate: `795deeabc94a233ac4405487ffb7a85df1bb9364` (commits `b85df27`, `e885cd0`, `795deea`). Worktree clean at each run. Machine load 4 to 45 during runs.

| Check | Command (dir) | Timestamp (UTC) | Exit | Result | Log |
|---|---|---|---|---|---|
| Red, fix stashed (on `b85df27`) | `pnpm exec vitest run src/app/__tests__/settings-save-focus.test.tsx` (apps/web) | ~11:44 | 1 | 2 failed, 4 passed: Work authorization and Contact focus cases (`aria-disabled` null) | /tmp/g1-red2.log |
| Mutation, guard removed | same | ~11:50 | 1 | 2 failed, 4 passed: Work authorization and Contact double-activation cases | /tmp/g1-mut.log |
| Green, targeted | same | ~11:50 | 0 | 6 passed | /tmp/g1-green.log |
| Web suite, loaded | `pnpm --filter @eve/web test` (worktree root) | 11:51:18 to 11:54:21 | 1 | 105 failed, 1026 passed; 89 errors are "Test timed out in 5000ms" across 16 unrelated files, load average 45. The other failures followed timed-out tests | /tmp/g1-test3.log |
| Web suite, rerun after load fell | same | 11:58:53 to 11:59:18 | 0 | 68 files, 1131 tests passed (load 8.6) | /tmp/g1-test4.log |
| Typecheck | `pnpm typecheck` (worktree root) | ~11:54 | 0 | 4 of 4 turbo tasks successful | /tmp/g1-tc3.log |
| Lint | `pnpm lint --force` (worktree root) | ~11:54 | 0 | 3 of 3 turbo tasks successful | /tmp/g1-lint3.log |

An earlier typecheck on `b85df27` failed (TS2345, `unknown` response type in the new test); `e885cd0` fixes it. The web suite also passed on `b85df27` (1131 tests).

Not run: Playwright/real-browser check of focus. jsdom does not drop focus from disabled buttons, so the browser symptom is covered only by the `aria-disabled`/no-native-`disabled` assertion. Independent QA should confirm in a browser with keyboard only.

## Other forms with the same pattern (not changed)

Settings has three Save buttons (Work authorization, Job criteria, Contact details); all now keep focus. Monthly cost on Settings has no Save; its "Raise ceiling" opens the shared Raise ceiling dialog, listed below. None of the forms below share the Settings form components, so they are out of scope:

| File | Button | Screen |
|---|---|---|
| `features/manage-approved-answer/ui/approved-answer-sheet.tsx:250` | Save | Answers (sheet) |
| `features/edit-salary-policy/ui/salary-cards.tsx:324` | Save answer | Answers |
| `features/edit-career-profile/ui/career-profile-editor.tsx:72` | Save | Profile |
| `features/record-outcome/ui/outcome-dialog.tsx:81` | Submit | Applications (dialog) |
| `features/manage-job-source/ui/mark-verified-dialog.tsx:95` | Submit | Job sources (dialog) |
| `features/raise-cost-ceiling/ui/raise-ceiling-dialog.tsx:154` | Continue (Cancel also disabled) | Settings Monthly cost and the automation banner (dialog) |
| `shared/ui/reason-dialog.tsx:112` | Submit | Shared; used by blocked-card and sample-action-bar |
| `features/paste-job-link/ui/add-job-link.tsx:93` | `InputGroupButton` submit | Postings |

Already focus-safe: `pages/sign-in/ui/google-sign-in.tsx` and `edit-job-criteria/ui/criteria-list-field.tsx`.

## Known risks and gaps

- The guard is proven only through a synthetic `submit` event; no real browser path that bypasses Base UI's blocking was found.
- A focusable disabled Save is reachable by Tab while pending. That is intended (O4) and matches Job criteria.
- The forms listed above keep losing focus while pending until a separate decision covers them.

## Blockers

None.

## Cost reporting

Mode `reporting_only`. Estimate unavailable: no shared whole-feature estimate was passed to this run. Actual cost unavailable: no attributable telemetry in this worktree.
