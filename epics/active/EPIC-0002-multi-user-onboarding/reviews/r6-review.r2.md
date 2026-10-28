# EPIC-0002 r6 Gherkin: round-2 review fixes

## TL;DR
All three round-2 findings are fixed. I edited only `gherkin/*.feature` and `gherkin/SUMMARY.md` in the plan-r6 worktree and made no commits. The r6 total is now 1291 scenarios (+6 added).

## Findings
- F-R6-12 fixed: in `job-preferences.feature` ("A save re-decides stored postings for keyword and families but not for Eligibility fields"), the second posting is renamed "Betway React Engineer". A new step says it passes the keyword because its title contains "React". It stays ranked with industry "met", which matches R6-3 and r4 AC 4.23.
- F-R6-13 fixed: `job-criteria-in-preferences.feature` has a new section, "No-record versioning contract", with 6 scenarios. Each is tagged `@r6 @ac-R6-14 @slice-B2 @slice-C`. The tags follow PRD R6-AC14 [B2, C] and architecture.r6 line 105, which lists the no-record contract under "B2 changes". The scenarios: a read with no record returns 200, version null and 70/[]/[], and writes nothing; a first PUT with baseVersion null creates v1; a non-null baseVersion with no record gets 409; a null baseVersion with a record gets 409; an omitted baseVersion gets 400; two racing first saves create one v1 and get one 409, and nothing else is written.
- F-R6-16 fixed: SUMMARY.md, under "r6 changes", now says the 91 r4 `@slice-B` scenarios run in B1. The 91 are 86 in `job-postings-per-candidate.feature` plus 1 each in 5 other files. The rule comes from the architecture.r6 slice rows: B1 is "r4 row B minus job_criteria" and B2 is the fold only. A script found no `@slice-B` scenario that uses criteria fields.

## Check output
```
r6 scenarios: 109
AC counts: {1: 6, 2: 6, 3: 3, 4: 4, 5: 8, 6: 4, 7: 5, 8: 7, 9: 2, 10: 24, 11: 2, 12: 3, 13: 11, 14: 11, 15: 5, 16: 3, 17: 1, 18: 2}
missing ACs: [] unknown: []
r6 scenarios without slice tag: []
new-file slice tags: {'@slice-B2': 64, '@slice-B1': 26, '@slice-E': 9, '@slice-C': 16, '@slice-G': 1}
```
SUMMARY counts are updated: total 1291, +99 added, and the new file now has 96 scenarios (B1 26, B2 64, C 16, E 9, G 1).

## Blockers
None.
