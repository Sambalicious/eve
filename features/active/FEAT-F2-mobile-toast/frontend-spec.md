# EPIC-F2 Mobile toast placement: frontend spec

Mode: bug repair against the approved `design-spec.md` (commit `ee925ec`). Author: Frontend Engineer, unattended run F2. Independent QA and code review are still required.

Candidate: branch `fix/mobile-toast-over-save`, implementation commit `a1b7772` on base `ee925ec`.

| File | sha256 at a1b7772 |
|---|---|
| `apps/web/src/shared/ui/toast.tsx` | `9efa1453c01dd1aaf659bb5b8714ffc9730676123857d5e4daabcd0e3f3ac8d0` |
| `apps/web/src/shared/ui/toast.test.tsx` | `5fec845388161a580e9505dee2d6cb5a3d50e4f9457f3b8a869c8f057c3196db` |
| `epics/active/EPIC-F2-mobile-toast/design-spec.md` (input) | `524b1676a0261f1b8747ab0b5a1e55440dfedd9100fffe1b112fd8fd94f074cc` |

## What was built

Only `apps/web/src/shared/ui/toast.tsx` changed, plus a new test file next to it. No copy changes, no per-form changes, no API calls.

- `ToastList` reads `useIsMobile()` (768px) and passes each `Toast` `data-position="top"` and `swipeDirection={["up","right"]}` below 768px, or `data-position="bottom"` and `["down","right"]` from 768px.
- `ToastViewport` below `md`: `top-[calc(var(--header-height,3.5rem)+env(safe-area-inset-top,0px)+0.5rem)] bottom-auto`, horizontal gutters `left/right-[max(1rem,env(safe-area-inset-*,0px))]`, plus `mx-auto w-auto max-w-sm`. From `md`: `md:top-auto md:bottom-4 md:right-4 md:left-auto md:mx-0 md:w-full`. The old `sm:` classes moved to `md:`, as the spec says.
- `Toast` with `data-position=top`: `top-0 bottom-auto origin-top`, and the hover bridge moves to `after:top-auto after:bottom-full`.
- Stack and enter direction: the spec gives the top-position transforms as the bottom formulas with signs flipped. I wrote this as three CSS variables, `--stack-sign` (-1 bottom, 1 top), `--enter-sign` (1 bottom, -1 top) and `--enter-distance` (150%). With `--stack-sign:-1` the formulas are algebraically the same as the previous bottom ones: `--offset-y = -(toast-offset-y + index*gap) + swipe-y`, collapsed `translateY(swipe-y - index*peek - shrink*height)`. With `+1` they are exactly the spec's top formulas. Enter and non-swipe exit are `translateY(calc(var(--enter-sign)*var(--enter-distance)))`, which gives 150% at the bottom and -150% at the top. This avoids duplicating the twelve swipe-exit rules per position. Values match the spec; only the authoring form differs.
- Reduced motion, all widths: `motion-reduce:transition-opacity motion-reduce:duration-150 motion-reduce:[--enter-distance:0px]`, plus `opacity-0` on starting and ending styles. Enter and exit translate by 0. A swipe exit still moves by the finger's own displacement, as the spec allows.
- Unchanged: `z-50`, `max-w-sm`, content, icons, close button, the Base UI live region (`role="region"`, `aria-live="polite"`, label "Notifications"), `role="alert"` for high-priority toasts, timeouts, and the limit.

The non-reduced 500ms transition is kept. The spec does not change it.

## Checks-to-tests map

Tier U = Vitest + RTL in jsdom, `apps/web/src/shared/ui/toast.test.tsx`. Tier B = Playwright MCP, Chromium, Vite dev server :4812 proxied to the EPIC-0004 stub on :4811. jsdom has no layout and no media queries, so U tests check the behaviour `useIsMobile` drives (data-position and swipe dismissal) and the spec's class tokens. B checks real boxes.

| Design-spec check | Test | Tier | Result |
|---|---|---|---|
| 375: toast is top-positioned | `Toast placement at 375px › marks each toast as top-positioned` | U | pass |
| 375: viewport under header + safe area, centred in safe gutters, `bottom-4` gone | `… › places the viewport under the sticky header and safe area…` | U | pass |
| 375: top anchor, origin-top, hover bridge, signs flipped | `… › anchors top-positioned toasts to the top and enters from above` | U | pass |
| 375: swipe up dismisses | `… › dismisses when swiped up` | U | pass |
| 375: swipe up dismisses (real pointer) | mouse drag 120px up, toast count 1 → 0 | B | pass |
| 375: swipe down does not dismiss | `… › does not dismiss when swiped down` | U | pass |
| 1280: bottom-positioned | `Toast placement at 1280px › marks each toast as bottom-positioned` | U | pass |
| 1280: 16px bottom-right, ≤384px, from md | `… › keeps the viewport 16px from the bottom-right…` (classes) | U | pass |
| 1280: same as above, measured | toast box left 880, right 1264, bottom 884, width 384 in a 1280x900 viewport | B | pass |
| 1280: bottom anchor, enter from below | `… › keeps toasts anchored to the bottom and entering from below` | U | pass |
| 1280: swipe down dismisses, swipe up does not | `… › dismisses when swiped down`, `… › does not dismiss when swiped up` | U | pass |
| Reduced motion 375 and 1280: opacity only, 150ms, no translate | `Reduced motion at 375px/1280px › fades over 150ms…` | U | pass |
| Reduced motion, computed | `transition: opacity 0.15s` at 375 and 1280, `--enter-distance: 0px` | B | pass |
| Live region: "Saved." inside `aria-live="polite"` region, focus stays on Save (375, 1280) | `Screen reader announcements at %ipx › puts 'Saved.' inside…` | U | pass (also passed before the change) |
| Error toast has `role="alert"`, focus stays (375, 1280) | `… › announces a high-priority error toast with role=alert` | U | pass (also passed before the change) |
| Live region in the browser | viewport `role=region`, `aria-live=polite`, label "Notifications"; focus on "Save changes" after save | B | pass |
| 375: Saved toast does not intersect any visible Save button, at bottom and middle, 3 sections | bounding-box sweep below | B | pass, 6 of 6 |
| 375: toast top ≥ header bottom + 8px | header bottom 56, toast top 64 in all 6 cases | B | pass |
| 375: saved then failed save: no toast over Save or the inline alert | Job criteria, `put=ok` then `put=500` | B | pass (`saveHit:false`, `alertHit:false`) |
| Safe area 47px | not run: Chromium device emulation cannot set `env(safe-area-inset-top)` | — | unrun, needs real device or simulator (spec QA check) |
| Desktop pixel baseline `R/05-settings-saved-toast-1280.png` | not compared; screenshot saved for QA | — | unrun |

### Bounding-box sweep (Tier B)

Method: for each viewport, section and position, load `/settings`, `scrollIntoView({block})` the section's Save button (`end` = bottom, `center` = middle), click it, wait 700ms for the enter transition, then intersect each `[data-slot=toast]` rect with every visible `button` rect outside the toast.

The stub implements only `PUT /v1/candidate-settings/job-criteria`. Work authorization and Contact details saves get a stub 404, so they show the error toast ("Couldn't save … Try again.", 74px tall) instead of "Saved." (62px). Placement is the same, and the taller toast is the worse case.

| Viewport | Section | Position | Toast | Toast box (top–bottom, left–right) | Header bottom | Save overlap | Other button overlap |
|---|---|---|---|---|---|---|---|
| 375x812 | Work authorization | bottom | error | 64–138, 16–359 | 56 | none | none |
| 375x812 | Work authorization | middle | error | 64–138, 16–359 | 56 | none | none |
| 375x812 | Job criteria | bottom | Saved. | 64–126, 16–359 | 56 | none | none |
| 375x812 | Job criteria | middle | Saved. | 64–126, 16–359 | 56 | none | none |
| 375x812 | Contact details | bottom | error | 64–138, 16–359 | 56 | none | Add to Frameworks, Remove React, Remove Next.js (Job criteria controls scrolled under the header area) |
| 375x812 | Contact details | middle | error | 64–138, 16–359 | 56 | none | same three |
| 1280x900 | all 3 | bottom and middle | Saved. / error | 810 or 822–884, 880–1264 | 56–64 | none | Contact details only: "Remove line 2" (desktop placement, unchanged by this change) |

The 375 non-Save overlaps are the residual the spec accepts: controls of the previous section sit in the top band while the user acts lower down. The toast is transient, swipeable and does not take focus. The 1280 overlap comes from the unchanged desktop placement. Both are reported here for the Designer and are not blockers under the spec.

Evidence (gitignored, `.runs/epic-0004/f2/`): `375-job-criteria-saved.png`, `375-saved-then-error.png`, `1280-job-criteria-saved.png`, `red-1.log`, `green-1.log`, `web-test.log`, `rerun-failed-candidate.log`, `web-test-2.log`, `web-typecheck.log`, `lint.log`.

## Results

TDD red: `npx vitest run src/shared/ui/toast.test.tsx` (in `apps/web`, before implementing) exited 1 with 10 failed and 6 passed. The six that passed were the four screen-reader tests and the two existing bottom behaviours. They guard against regressions and were green before the change. Log: `red-1.log`. One early red came from a test bug (`toBeConnected` is not a jest-dom matcher) and was fixed before implementing. After that I renamed the expected class tokens to the sign-variable form before writing any implementation.

Green: the same command exited 0, 16 of 16 passed (`green-1.log`).

Full suite, first run at 07:15Z under host load average 44–48 on 14 cores (another project's vitest and prettier): exited 1, 129 failed and 946 passed. 104 failures were "Test timed out in 5000ms" and the rest followed from them, across 19 app-level files. Kept in `web-test.log`. I reran those 19 files with `--maxWorkers=3` and they exited 0, 580 of 580 passed (`rerun-failed-candidate.log`). I take the first run as a load artefact, not a regression. The final command runs are pasted in the handoff reply and summarised below.

| Command (from worktree root) | Timestamp (UTC) | Exit | Observed |
|---|---|---|---|
| `pnpm --filter @eve/web test` | 07:27–07:28 | 0 | 65 files, 1075 of 1075 passed |
| `pnpm --filter @eve/web typecheck` | 07:15 | 0 | `tsc -b` clean |
| `pnpm lint --force` | 07:15 | 0 | 3 of 3 tasks, 0 cached |

Setup note: the fresh worktree needed `pnpm --filter @eve/contracts build` before the web tests could resolve `@eve/contracts`. That writes only `packages/contracts/dist`, which is gitignored.

## Known risks and trade-offs

- Placement per breakpoint is tested in jsdom through class tokens because jsdom does not evaluate CSS. The Playwright sweep covers real geometry. A future Tailwind upgrade that renames variants would break the U tests without breaking behaviour.
- `data-position` follows `useIsMobile()` while the viewport follows the CSS `md` breakpoint. Both use 768px. A toast already showing when the window crosses 768px re-renders with the new position.
- The safe-area offset and the desktop pixel baseline are unverified (see the map). They need QA on a notched device and a baseline diff.
- The non-reduced transition stays at 500ms, above DESIGN.md's 150–220ms. The spec leaves it unchanged; the Designer may want a follow-up.

## Blockers and repair handoff

None. The two unrun checks (safe-area device check, desktop pixel baseline) go to independent QA as the spec's QA check. They are not author blockers.

## Cost

Mode `reporting_only`. Estimate unavailable: no shared whole-feature estimate was passed to this role. Actual cost unavailable: no token or price telemetry is available to this role.

## TL;DR

Below 768px, toasts now show top-centre under the sticky header (`top = header-height + safe-area-inset-top + 8px`), stack downward, and swipe up or right to dismiss. At 768px and up, placement is unchanged at bottom-right, 16px in, at most 384px wide. Under reduced motion they fade in 150ms with no slide at every width. Live region and alert roles are unchanged. Candidate `a1b7772`, one product file. 16 new unit tests pass. Web test suite 1075/1075, typecheck and lint pass. At 375 and 1280 the toast covered no Settings "Save changes" button in 12 measured placements or in saved-then-error. QA still needs the notched-device safe-area check and the desktop baseline diff.
