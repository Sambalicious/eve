# EPIC-0002 owner decision D20 (2026-10-23)

Answers r5 Open question 11 ("How do Job criteria and the r4 saved role preferences fit together?"). Binding. Clears `BLOCKER[product-manager]` in `r5-addendum.md`.

**D20.** Job criteria fold into Job Preferences: one record, one version, one save, shown in wizard step 3.

Not decided by D20, left to the PM in r6 and confirmed with the owner:

- Whether the saved title keyword (D15, `keyword_mismatch`) and the technology lists (`technology_mismatch`) both stay.
- The evaluation order and which tab `technology_mismatch` appears on (D17).
- One re-decision behaviour for a combined save. Today a criteria save re-decides stored postings at once, and a keyword or family change resets rows to waiting.
- Whether a combined save drops queued Applications that no longer pass.
- Migration of the `job_criteria` row and its `version` / `criteria_version` stamps into `job_preferences`, and retirement of `/v1/candidate-settings/job-criteria`.

Slice impact: B carries the fold (the r5 addendum calls it "a column copy plus one version stamp"). A0, A1, A2 and C are unaffected. Until B merges, `job_criteria` stays its own per-Candidate table with its built endpoint.
