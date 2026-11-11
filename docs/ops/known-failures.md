# Known failures

Red tests this repository already knows about, so a gate does not re-derive them on every run and a
new red cannot hide among them.

```sh
# produce a report (any project, any files)
pnpm --filter @eve/api exec vitest run --project integration test/row-level-security.int-spec.ts \
  --reporter=json --outputFile=/tmp/vitest.json
# compare it
pnpm agents:known-failures --report /tmp/vitest.json
```

`agents:known-failures` fails when a failure is **not** listed, when a listed row now **passes**, and
when the report itself is unusable (no `testResults`, a suite that failed to load, `success: false`).
Names are vitest's `fullName`, which is the suite title and the test title joined by one space. Copy
them from a real report; do not retype them from the test file.

## Known failures

| test | reason | owner |
|---|---|---|
| the registry covers every authenticated route (A2; data-isolation.feature:282, :290, :813) each authenticated route in Nest's route table has exactly one case, and every case names a mapped route | three `/v1/leads` routes are absent from the registry; they also have no isolation test of their own | separate `lead` change (not yet opened) |
| the registry covers every authenticated route (A2; data-isolation.feature:282, :290, :813) every route is in the public list or the registry, never both | same | separate `lead` change (not yet opened) |
| RLS catalog (architecture r2, catalog test) every table with a candidate_id column forces RLS and has <table>_candidate; only the mixed table also has <table>_shared | migration 0038 adds `lead`, which is missing from the test lists | separate `lead` change (not yet opened) |
| RLS catalog (architecture r2, catalog test) every Candidate table's policy keys on the transaction's Candidate binding and eve.candidate_id | same | separate `lead` change (not yet opened) |
| RLS catalog (architecture r2, catalog test) every application table is classified, so a new table cannot skip the decision | same | separate `lead` change (not yet opened) |
| RLS catalog (architecture r2, catalog test) shared and identity tables have no RLS (they hold no Candidate data or are read by auth only) | same | separate `lead` change (not yet opened) |
| migration 0033-simplify-eve UPG:18, :24, :36 seeds the Operator on with no note and every other active Candidate off with the note due; UPG:11 changes no other table | fails identically on `origin/main` | separate `lead` change (not yet opened) |
