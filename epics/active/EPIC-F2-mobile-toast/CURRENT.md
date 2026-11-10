# EPIC-F2 current digest

Status: bug-repair epic, implemented on `fix/mobile-toast-over-save` (placement) and `fix/toast-motion-duration` (motion, run g3). Latest frontend-spec.r3 reports final sweep 53/53 and web tests 1146/1146, no blockers; routed to independent QA and fresh code review for commits `76f063c`, `d0a4b8e`, `e32d501` (their outcome: unknown). Newest file date: 2026-10-23 (all files share this mtime).

## Latest files

No PRD, architecture, api-contract, copy-deck, seo-plan, gherkin, test-plan or review files exist in this folder. Scope is one file, `apps/web/src/shared/ui/toast.tsx`.

| Artifact | Latest path | Lines | What it contains |
|---|---|---|---|
| design-spec: motion timing | design-spec.r2.md | 143 | Easing and durations for every toast layer, acceptance checks, must-not-change list |
| design-spec: placement, geometry, supersede, a11y | design-spec.r1.md | 181 | Still authoritative for placement per r2; supersedes design-spec.md (138, superseded) |
| frontend-spec: motion timing | frontend-spec.r3.md | 104 | Run g3 implementation, evidence, sweep results |
| frontend-spec: placement | frontend-spec.r2.md | 28 | Delta for review-c1 repair wave 1 (CR-01 to CR-06) on top of frontend-spec.r1.md (169, placement build and sweep). Superseded: frontend-spec.md (107) |

## Key decisions

- Below 768px each toast goes to the half of the content area opposite its trigger (top under the header, or bottom above the home indicator, with safe-area offsets); 768px and up was bottom-right; **superseded 2026-11-10: top right from 768px (EPIC-0013 D4)** (source: design-spec.r1.md#TL;DR)
- A toast never moves after it appears; a submit click closes older toasts (source: design-spec.r1.md#TL;DR)
- Requirement narrowed to: a toast never covers the pressed button or its inline error (source: design-spec.r1.md#TL;DR)
- Rejected: compact top band, inline-only on mobile, narrowed check alone with a fixed band (source: design-spec.r1.md#Decision: (b) opposite half, plus (d) narrowed check)
- Implementation: capture `click` listener, per-id position map, `data-position` top or bottom with matching swipe directions (source: design-spec.r1.md#TL;DR)
- Motion: one curve `cubic-bezier(0.25, 1, 0.5, 1)` from DESIGN.md:51 on every toast layer (source: design-spec.r2.md#Decision)
- Enter and reflow 200ms (height 150ms, content fade 200ms); every exit, swipe dismiss and orphan fade 150ms; swipe drag has no transition (source: design-spec.r2.md#TL;DR for downstream agents)
- Reduced motion: opacity only, exactly 150ms, same curve, `--enter-distance: 0px` (source: design-spec.r2.md#TL;DR for downstream agents)
- Unchanged by r2: placement, directions, 150% distance, swipe rules, stack geometry, timeouts, a11y (source: design-spec.r2.md#TL;DR for downstream agents)
- Review repair wave 1: sweep stub `toast-sweep-stub.mjs` added, `playwright-core` 1.64.1 devDependency added, exit-glitch fix (CR-03) (source: frontend-spec.r2.md#Changes)
- Verification: final sweep 53/53; control sweep against old component 16 failures; 21 new unit tests (source: frontend-spec.r3.md#TL;DR for downstream agents)
- Sonner's ~400ms toast recipe is overridden by DESIGN.md:51 (source: design-spec.r2.md#Open design questions)

## Contract / spec index

No api-contract exists. design-spec.r2.md (143 lines):
- 5 Current state (measured from toast.tsx); 17 Decision; 23 Timing table; 42 Exact classes
- 55 Acceptance checks; 59 Unit tests; 105 Sweep; 122 What must not change; 132 Open design questions; 137 TL;DR

design-spec.r1.md (181 lines):
- 5 What changed since r0; 13 Decision (b)+(d); 32 Behaviour below 768px; 46 Exact classes and props
- 60 Acceptance checks; 171 Open question; 175 TL;DR

frontend-spec.r3.md (104 lines): 7 Technology choices; 19 Implementation and tests; 35 Verification evidence; 67 Gherkin scenario coverage; 83 "Must not change" check; 87 Known risks; 94 Blockers and repair handoff; 102 TL;DR

## Open blockers / follow-ups

- No BLOCKER recorded in the latest files (frontend-spec.r3.md:94 says "None").
- Follow-up: a shared `--ease-out` / duration token in `index.css` for toast, dialogs and theme crossfade is a separate app-wide change (design-spec.r2.md:132).
- Manual check for QA: notched-device safe-area (frontend-spec.r1.md:155).
- Independent QA and fresh code review of the r3 commits: outcome unknown.

## How to read

Read this digest first, then open only the section needed using the line numbers above.
There is no API contract here; if one is ever added, it must still be passed WHOLE to Backend/Frontend implementers.
