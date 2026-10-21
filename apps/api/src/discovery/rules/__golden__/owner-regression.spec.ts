import { readFileSync, writeFileSync } from "node:fs"
import { fileURLToPath } from "node:url"

import { describe, expect, it } from "vitest"

import { OWNER_POSTINGS } from "./owner-postings.js"
import { OWNER_SNAPSHOT_FILE, buildOwnerSnapshot } from "./owner-regression.js"

const SNAPSHOT = fileURLToPath(new URL(OWNER_SNAPSHOT_FILE, import.meta.url))

describe("owner Eligibility golden (EPIC-0002 A0)", () => {
  it("covers at least 30 postings and every outcome", () => {
    const snapshot = JSON.parse(buildOwnerSnapshot()) as { postings: { status: string; roleFamily: string; unverifiedLabels: string[] }[] }
    expect(OWNER_POSTINGS.length).toBeGreaterThanOrEqual(30)
    expect(new Set(snapshot.postings.map((p) => p.status))).toEqual(new Set(["ranked", "excluded", "skipped"]))
    expect(new Set(snapshot.postings.map((p) => p.roleFamily)).size).toBeGreaterThanOrEqual(7)
    expect(snapshot.postings.some((p) => p.unverifiedLabels.length > 0)).toBe(true)
  })

  it("is byte-equal to the committed snapshot", () => {
    const current = buildOwnerSnapshot()
    if (process.env.UPDATE_GOLDEN === "1") writeFileSync(SNAPSHOT, current)
    expect(current).toBe(readFileSync(SNAPSHOT, "utf8"))
  })
})
