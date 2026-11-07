# Bug brief: SEC-R-02, pasted postings stuck in `checking` after an api restart

Source: `security-review.r1.md:49`. Severity: Medium, accepted with the remaining gap below.

## Observed

A pasted link or pasted description is evaluated inside the api process after the paste response
(`DiscoveryService.startEvaluation`, no worker job). If the api restarts mid-evaluation, nothing resumes it.
`candidate_posting.status` stays `checking` forever; a re-paste of the same link is refused with
`posting_still_checking` (409), and Check again ignored `checking` rows.

## Expected

A row stuck in `checking` for more than 15 minutes with no evaluation running is recovered: counted in
`recheckableCount`, claimed by Check again, and re-queued by the scheduled 08:00 run.

## Authority

EPIC-0006 `prd.r4.md` AC-7.11 to AC-7.17, `architecture-stuck-checking.md`,
`gherkin/stuck-checking-recovery.feature` (branch `feat/stuck-checking-recovery`, never merged until now).

## Fix

- Revived the r4 design: `candidate_posting.checking_since` (migration `0032-stuck-checking`, renumbered from 0026),
  `stuckSql` in `apps/api/src/discovery/stuck.ts`, Check again claiming stuck rows, `requeueStuck` in the scheduled run
  (P19 for hidden rows).
- Every move into `checking` sets `checking_since`, including the EPIC-0010 paths added on main
  (`pasted-description-store.ts` insert and replace).
- Tests: `apps/api/test/stuck-checking-pasted.int-spec.ts` (pasted description recovered by Check again and by the
  scheduled run, evaluated end to end; pasted link visible/hidden per P19; re-paste no longer 409 after recovery;
  an invitee's private pasted row untouched).

## Remaining gap (accepted)

Recovery is by Check again or the daily 08:00 run, not at boot. Worst case about 24 hours if the Candidate never
presses Check again. The scheduled run recovers only the Operator today (`evaluationAllowed` is Operator-only,
D13); EPIC-0002 slice D must recover every Candidate (AC-7.14). The 15-minute threshold is unchanged.
