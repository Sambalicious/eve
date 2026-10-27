import { readFileSync } from "node:fs"
import { fileURLToPath } from "node:url"

import { HttpStatus } from "@nestjs/common"
import { apiErrorCodeSchema } from "@eve/contracts"
import { describe, expect, it } from "vitest"

import { API_ERROR_MESSAGES, ApiException } from "../src/http/api-exception.js"

const CONTRACT = fileURLToPath(
  new URL("../../../epics/active/EPIC-0001-job-application-assistant/api-contract.md", import.meta.url)
)
/** v1.18.0: EPIC-0006's handoff documents the codes it adds (`posting_hidden`) in the same table format. */
const EPIC_0006_CONTRACT = fileURLToPath(new URL("../../../epics/active/EPIC-0006-role-relevance-filter/api-contract.r1.md", import.meta.url))

/** Rows of the "Error format" tables: | `code` | HTTP | `message` | When | */
function documentedErrors(): Map<string, { status: number; message: string }> {
  const rows = new Map<string, { status: number; message: string }>()
  for (const line of [readFileSync(CONTRACT, "utf8"), readFileSync(EPIC_0006_CONTRACT, "utf8")].join("\n").split("\n")) {
    const match = /^\| `([a-z_]+)` \| (\d{3}) \| `([^`]*)` \|/.exec(line)
    if (match) rows.set(match[1]!, { status: Number(match[2]), message: match[3]! })
  }
  return rows
}

// The handoff document is what the Frontend Engineer reads; it must match the code.
describe("api-contract.md error table", () => {
  const documented = documentedErrors()

  it("documents every ApiErrorCode and nothing else", () => {
    expect([...documented.keys()].sort()).toEqual([...apiErrorCodeSchema.options].sort())
  })

  it.each(apiErrorCodeSchema.options)("%s has the documented status and exact message", (code) => {
    const exception = new ApiException(code)
    expect(documented.get(code)).toEqual({ status: exception.getStatus(), message: API_ERROR_MESSAGES[code] })
    expect(Object.values(HttpStatus)).toContain(exception.getStatus())
  })
})

// Run a2e (F-CR-03): EPIC-0006 took v1.18.0 on main. Run a2i (F-CR-06, D19): EPIC-0007 took v1.19.0 and
// v1.20.0, so EPIC-0002 A2's additions are v1.21.0.
describe("api-contract.md EPIC-0002 A2 version", () => {
  const contract = readFileSync(CONTRACT, "utf8")

  it("labels A2's GET /v1/me and feature_not_yet_available v1.21.0, v1.18.0 EPIC-0006 and v1.19.0/v1.20.0 EPIC-0007", () => {
    expect(contract).toMatch(/^Owner: Backend Engineer\. Version `v1\.21\.0` \(EPIC-0002 A2/m)
    expect(contract).toMatch(/^### EPIC-0002 A2: who am I, and routes before conversion \(v1\.21\.0\)$/m)
    expect(contract).toMatch(/^\| `feature_not_yet_available` \| 409 \| [^|]+\| v1\.21\.0 \(EPIC-0002 A2\)/m)
    expect(contract).toMatch(/^\| v1\.18\.0 \| [0-9-]+ \| EPIC-0006 role relevance/m)
    expect(contract).toMatch(/^\| v1\.19\.0 \| [0-9-]+ \| EPIC-0007 Phase 1 /m)
    expect(contract).toMatch(/^\| v1\.20\.0 \| [0-9-]+ \| EPIC-0007 Phase 3 /m)
    expect(contract).toMatch(/^\| v1\.21\.0 \| [0-9-]+ \| EPIC-0002 A2 /m)
    expect(contract).not.toMatch(/^\| v1\.(18|19|20)\.0 \| [0-9-]+ \| EPIC-0002/m)
    expect(contract).not.toMatch(/v1\.(18|19|20)\.0 \(EPIC-0002 A2/)
  })
})

// Slice 8d (PF-80, 8d.19, 8d.21, 8d.26): the contract states the 8d rules and no stale keyword sentence.
describe("api-contract.md slice 8d content", () => {
  const contract = readFileSync(CONTRACT, "utf8")
  const fold = readFileSync(fileURLToPath(new URL("../../../packages/contracts/src/keyword-fold.ts", import.meta.url)), "utf8")

  it("states the cursor bound, the invisible keyword rule, both statement timeouts and the fold backfill rule", () => {
    expect(contract).toMatch(/outside 1970-01-01T00:00:00Z to 2200-01-01T00:00:00Z \(both inclusive\) is `400`/)
    expect(contract).toMatch(/empty after `foldForKeywords`[^|]*is no keyword/)
    expect(contract).toMatch(/`keywordFoldsToEmpty`/)
    expect(contract).toMatch(/api's database pool sets `statement_timeout` to 5 s, the worker's to 60 s/)
    expect(contract).toMatch(/any change to `foldForKeywords` ships a migration that recomputes `title_folded` for every titled row/)
  })

  it("the fold's source comment states the backfill rule", () => {
    expect(fold).toMatch(/any change to this function ships a migration that\s+\*?\s*recomputes `job_posting\.title_folded` for every titled row/)
  })

  it("never says the web's postings URL parser checks only the keyword length", () => {
    expect(contract).not.toMatch(/postings-url\.ts[^.\n]*only[^.\n]*length/i)
    expect(contract).not.toMatch(/checks only the (keyword )?length/i)
  })
})
