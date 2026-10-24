import { describe, expect, it } from "vitest"

import { refusedStatementReason } from "./scoped-statement.js"

/** Run a2c invariant 2: the text check TenantDatabase runs on every scoped statement before it is sent. */
describe("refusedStatementReason: transaction control and multiple statements are refused", () => {
  it.each([
    "begin", "BEGIN WORK", "start transaction", "Start Transaction isolation level serializable", "commit", "COMMIT PREPARED 'x'", "end", "end transaction",
    "rollback", "rollback to savepoint s", "ROLLBACK PREPARED 'x'", "abort", "savepoint s1", "release savepoint s1", "release s1", "prepare transaction 'x'",
    "set transaction isolation level read committed", "set session characteristics as transaction read only", "set session authorization default",
    "set local session authorization default", "reset all", "reset eve.candidate_id", "RESET session authorization",
    "  \n\t commit", "/* lead */ commit", "-- lead\ncommit", "/* outer /* inner */ still comment */ rollback",
  ])("refuses %j", (text) => {
    expect(refusedStatementReason(text)).toBe("transaction_control")
  })

  it.each([
    "select 1; commit", "select 1;select 2", "update t set a = 1; select 1", "select ';' as a; commit", "select 1 /* ; */ ; select 2",
    "select $$;$$; select 2", "select $tag$ $$ ; $tag$; select 2", "select E'\\';'; select 2", "select \"a;\"; select 2",
  ])("refuses more than one statement in %j", (text) => {
    expect(refusedStatementReason(text)).toBe("multiple_statements")
  })

  it.each([
    "select 1", "select 1;", "select 1 ;  \n", "select 1; -- trailing comment", "select ';' as semi", "select 'it''s; fine'", "select E'a\\'; b'",
    "select $$ commit; $$", "select $q$ a ; b $q$", "select $1::int", "select \"commit\" from t", "select 1 /* ; commit */",
    "insert into approved_answer (value) values ('begin; commit')", "set local statement_timeout = 5000", "set local lock_timeout = 1000",
    "with x as (select 1) select * from x", "select set_config('eve.candidate_id', $1, true), public.bind_candidate($2::uuid)",
    "update application set state = 'begin'", "delete from t where note = 'reset'", "select 1 as release", "select pg_advisory_xact_lock(hashtext($1))",
  ])("accepts %j", (text) => {
    expect(refusedStatementReason(text)).toBeUndefined()
  })

  it("an unterminated quote or comment is refused rather than guessed at", () => {
    expect(refusedStatementReason("select 'abc")).toBe("unparsable")
    expect(refusedStatementReason("select 1 /* open")).toBe("unparsable")
    expect(refusedStatementReason("select $$ open")).toBe("unparsable")
  })
})
