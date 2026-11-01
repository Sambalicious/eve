import { sql } from "kysely"
import { afterAll, beforeAll, describe, expect, it } from "vitest"

import { ATS_SKILLS_MARKER } from "../src/db/migrations/0028-ats-skills.js"
import { SCHEMA_MARKERS } from "../src/db/migrations/schema-markers.js"
import { type TestDatabase, startMigratedDatabase } from "./support/postgres.js"

/** Migration 0028: `job_posting.ats_skills`, a nullable JSON array, and its marker. */
let database: TestDatabase

beforeAll(async () => {
  database = await startMigratedDatabase()
})

afterAll(async () => {
  await database?.stop()
})

describe("migration 0028: ATS skills", () => {
  it("is the last migration, records its marker, and the marker is required at boot", async () => {
    expect(ATS_SKILLS_MARKER).toBe("0028-ats-skills")
    expect(SCHEMA_MARKERS.at(-1)).toBe(ATS_SKILLS_MARKER)
    const marker = await sql<{ name: string }>`select name from migration_marker where name = ${ATS_SKILLS_MARKER}`.execute(database.db)
    expect(marker.rows).toHaveLength(1)
  })

  it("adds a nullable ats_skills column that accepts only a JSON array", async () => {
    const column = await sql<{ is_nullable: string; data_type: string }>`select is_nullable, data_type from information_schema.columns where table_name = 'job_posting' and column_name = 'ats_skills'`.execute(database.db)
    expect(column.rows).toEqual([{ is_nullable: "YES", data_type: "jsonb" }])
    const check = await sql<{ def: string }>`select pg_get_constraintdef(oid) as def from pg_constraint where conname = 'job_posting_ats_skills_check'`.execute(database.db)
    expect(check.rows[0]?.def).toMatch(/jsonb_typeof\(ats_skills\) = 'array'/)
  })
})
