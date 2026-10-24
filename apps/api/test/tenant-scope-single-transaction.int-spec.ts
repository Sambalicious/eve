import { randomUUID } from "node:crypto"

import { type Kysely, sql as kyselySql } from "kysely"
import { afterAll, beforeAll, describe, expect, it } from "vitest"

import { createDatabase } from "../src/db/create-database.js"
import type { Database } from "../src/db/schema.js"
import { TenantDatabase } from "../src/db/tenant-database.js"
import { type TestDatabase, startMigratedDatabase } from "./support/postgres.js"
import { insertSecondCandidate } from "./support/second-candidate.js"

/**
 * EPIC-0002 A2 run a2c: a Candidate scope is one transaction from open to
 * commit, and every statement inside it runs in that transaction, one at a
 * time. Ada is the Operator (the owner Candidate); Kofi is a second Candidate.
 */
let database: TestDatabase
let runtime: Kysely<Database>
let tenant: TenantDatabase
let ada: string
let kofi: string

const ADA_KEY = "k-a2c-ada"
const KOFI_KEY = "k-a2c-kofi"

const answer = (candidateId: string, key: string) => ({
  id: randomUUID(), candidate_id: candidateId, answer_key: key, answer_group: "custom" as const, topic: null, skill: null, question: "q", value: "SECRET-" + key, created_at: new Date(), updated_at: new Date(),
})

beforeAll(async () => {
  database = await startMigratedDatabase()
  runtime = createDatabase(database.url)
  tenant = new TenantDatabase(runtime)
  ada = database.operatorId
  kofi = await insertSecondCandidate(database.db, "kofi.a2c@example.test")
  await database.db.insertInto("approved_answer").values([answer(ada, ADA_KEY), answer(kofi, KOFI_KEY)]).execute()
})

afterAll(async () => {
  await runtime?.destroy()
  await database?.stop()
})

describe("run a2c invariant 1: scoped statements use the extended query protocol", () => {
  it("Postgres itself refuses two statements in one scoped call, so the first never commits the scope", async () => {
    // Built with Kysely's own sql, past TenantDatabase's text check, to prove the protocol alone holds.
    const attempt = tenant.forCandidate(kofi, (tx) => kyselySql`select 1; commit`.execute(tx))
    await expect(attempt).rejects.toThrow(/cannot insert multiple commands into a prepared statement/)
  })

  it("after the scope closes its connection goes back unmarked: unscoped work on the pool keeps the simple protocol", async () => {
    await tenant.forCandidate(kofi, (tx) => tx.selectFrom("approved_answer").select("id").execute())
    // Two statements are accepted only by the simple protocol; pg returns one result per statement.
    await expect(kyselySql`select 1; select 2`.execute(runtime)).resolves.toBeDefined()
  })
})
