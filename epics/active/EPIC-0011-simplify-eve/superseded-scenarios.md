# EPIC-0011 superseded scenarios (owner / Gherkin review)

Owner decision (QA gate r1, Q-03): keep the one-step confirm. Repair wave 1 (`f3997e6c`) replaced each Set up alerts section's "Record permitted use" panel with one "Confirm you may use these feeds" step. Its "I confirm" button opens the date-and-basis dialog and records every list that is still unconfirmed (the same two PUT requests as before, sent together). The API still records each list separately, and the API suites for both lists pass.

Owner decision (2026-11-08): remove the superseded scenarios. The three older e2e scenarios were `test.skip` until now. Their specs and their Gherkin scenarios are deleted, each replaced by a comment that points here. Replacements stay in place (E8-27r, E8-29, HP-15r). Removing them changes no pass count, because they were skipped.

| ID | Spec and test | Old behaviour | Why it cannot run | Replacement |
|---|---|---|---|---|
| S-01 | `stack-feeds-per-user.epic8.spec.ts` E8-27 (own-record:401 to :442, AC 6.2) | The user records only her Stack posts permitted use through the UI; the Hiring list stays unrecorded and Hiring registration is still 409. | One "I confirm" records both lists, so recording only Stack posts through the UI cannot happen. | E8-27r in the same file: her Stack posts record alone is seeded; Hiring stays unconfirmed, its form is absent, and registration is still 409 with no request. E8-29 covers the four seeded combinations. |
| S-02 | `stack-feeds-per-user.epic8.spec.ts` E8-28 (own-record:401 to :442, AC 6.2) | The user records only her Hiring permitted use through the UI; her Stack posts record stays empty. | The same confirm records the Stack posts list too. | None through the UI. E8-29 row [false, true] seeds Hiring alone and asserts Stack posts stays unconfirmed. For the Gherkin owner: restate "never records the other list" as an API rule, or drop it. |
| S-03 | `hiring-posts.phase3.spec.ts` HP-15 (HP:357 to :424, AC 7.5) | With only the Other role family targeted, the no-feeds empty state's "Go to hiring queries" link lands on the links section's "No role family to search for". | The empty state (find.hiring.empty) now has one action, "Set up alerts"; the "Go to hiring queries" link is gone. | HP-15r in the same file: the Hiring search links section shows its own "No role family to search for" and its action. |

## Scenarios rewritten, not skipped, whose behaviour changed

For the Gherkin owner to confirm the new wording, since the older feature files still describe the old behaviour (EPIC-0007 `hiring-alert-feeds.feature` :314 to :421, `hiring-posts.feature` :357 to :424, EPIC-0008 `own-record`, `registration-gate`, `copy-and-unchanged`):

- HAF-01, E8-01, E8-13 to E8-15, E8-17: the "You haven't recorded permitted use" panel (title, body, "Record permitted use") became the shared confirm step plus a one-line hint in the section ("No ... alert feeds yet. Confirm above to add feeds.").
- HAF-05: after a save, focus lands on the Alert feeds' Feed URL field (the first form), not the Hiring section's.
- HAF-06 and E8-06 ("each records and updates their own, neither changes the other"): still true per person. The old "records one list without the other" half is not reachable through the UI (see S-01, S-02).
- HP-10 to HP-14, HP-17, HP-18, E8-22, HH9-07: the three Hiring posts empty states ("start after you record permitted use", "No Hiring Alert feeds yet", plus its link) and the Posts from your field equivalents became one state with the action "Set up alerts", whether the list is unconfirmed or has no feeds. "Waiting" (feeds but no posts) is unchanged.
- HV-01 to HV-13, HH9-18, HH9-19 (earlier commit): the Stack posts / Hiring view frame is one Find jobs page.
