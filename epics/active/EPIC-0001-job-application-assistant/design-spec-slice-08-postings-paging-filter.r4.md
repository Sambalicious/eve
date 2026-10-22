# EPIC-0001 slice 8 design addendum r4: Job Postings paging and Posting filter (slice 8d, repair wave 1)

(r4) Revision r4, a short delta on r3 (`design-spec-slice-08-postings-paging-filter.r3.md`, sha256 `c52e06e82b8cea4d819568f12074556f86b59569ee7191b171debb73119bc76c`). Written for run epic-0001-slice-08d-b, repair wave 1, attempt design-attempt-2. Input: PRD addendum r1 `prd-slice-08d-postings-follow-ups.md` (sha256 `44f6807d95630e145a9b17c25a598941a881505fba01afed1f75a21955c59593`), which replaces the r3 pin `56613cc6…`. Every r3 section not named below stands unchanged. r2 and copy deck r1 pins stay the same.

## Impact of PRD r1

| PRD r1 change | Design impact |
|---|---|
| Business-development skip matches punctuation and the space form (backend pre-filter, CR8D-02/03, SEC-8D-02) | None. It runs on the server only and adds no UI or copy |
| 8d.25 required (N4, CR8D-04) | The alert fix is now required. See below |
| N1: no Italian or Dutch words (D8d-10) | None |
| N2: a timeout cancellation keeps the generic 500 (D8d-11) | None to behaviour. r3 J8 already uses the existing 500 path. The conditional sentence about `503` is withdrawn (below) |

## Changes (r4)

1. **Responsive behavior, 8d.25 (r4)**: this item is **required**, not optional. Replace r3's "Optional 8d.25 (skip if not trivial)" with "Required 8d.25 (N4)". The problem statement, the one-class fix (`pointer-coarse:has-data-[slot=alert-action]:min-h-14` in `alertVariants` in `shared/ui/alert.tsx`), the reason for not centring `AlertAction`, and the recheck list of every view that renders `AlertAction` at 375 px coarse and 1280 px fine all stand. Remove r3's last bullet: the fix can no longer be deferred and marked "not done". If the class alone is not enough, Frontend makes the smallest further change in `shared/ui/alert.tsx` that keeps the button inside the border without centring it. Frontend records that change in its handoff, and design review checks it with the same recheck list.
2. **Screen and component inventory, Page load error row (r4)**: "Optional 8d.25 class fix" becomes "Required 8d.25 fix".
3. **Open design questions, Q6 (r4)**: "The 1 px `LoadErrorAlert` overflow is optional here" becomes "The 1 px `LoadErrorAlert` overflow is fixed in this slice (8d.25, required, N4)". The "link(s)" pseudo-plural and the two filled buttons stay deferred.
4. **UX flows, J8 (r4)**: delete the closing sentence "If PRD open question 2 later moves the response to `503`, this flow is unchanged…". N2 decided that the response stays the generic `500 internal_error` (D8d-11). Q8 (no "taking longer" message) stands.
5. **TL;DR, last bullet (r4)**: "Optional: one class in `alert.tsx`…" becomes "Required: one class in `alert.tsx` fixes the 1 px coarse-pointer overflow, with an all-pages recheck".
6. **Required Gherkin changes (r4)**: for the scenario the gherkin writer has already added as WEB-51 ("The load error's "Try again" sits inside the alert's border"):
   - drop `@optional`;
   - drop the section header's ", optional" and the two-line "Optional AC" comment above it.

   Steps and Examples are unchanged. This matches the PRD r1 Gherkin item. The r3 wording for WEB-16, WEB-47, WEB-48, the WEB-39 step and the timeout scenario stands.

Copy slots: none added or changed (56 total). No layout, token, motion or copy change.

## Blockers

None.
