# Known failures

Red tests this repository already knows about, so a gate does not re-derive them on every run and a
new red cannot hide among them.

```sh
pnpm test:file --filter @eve/api --file test/row-level-security.int-spec.ts
pnpm agents:known-failures --report apps/api/node_modules/.tmp/test-results.json
```

`agents:known-failures` fails when a failure is **not** listed, and when a listed row now **passes**
(the row is stale). Delete rows the day their cause is fixed.

## Known failures

| test                                                                                             | reason                                                 | owner                  |
| ------------------------------------------------------------------------------------------------ | ------------------------------------------------------ | ---------------------- |
| RLS catalog: every application table is classified, so a new table cannot skip the decision      | migration 0038 adds `lead`, absent from the test lists | separate `lead` change |
| RLS catalog: every table with a candidate_id column forces RLS and has <table>_candidate         | same                                                   | separate `lead` change |
| RLS catalog: every Candidate table's policy keys on the transaction's Candidate binding          | same                                                   | separate `lead` change |
| RLS catalog: shared and identity tables have no RLS                                              | same                                                   | separate `lead` change |
| the registry covers every authenticated route: each authenticated route has exactly one case     | three `/v1/leads` routes missing from the registry     | separate `lead` change |
| the registry covers every authenticated route: every route is in the public list or the registry | same                                                   | separate `lead` change |
| simplify-eve-migration: UPG:18, :24, :36 seeds the Operator on with no note                      | fails identically on origin/main                       | separate `lead` change |
