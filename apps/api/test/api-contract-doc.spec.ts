import { readFileSync } from "node:fs"
import { fileURLToPath } from "node:url"

import { HttpStatus } from "@nestjs/common"
import { apiErrorCodeSchema } from "@job-assistant/contracts"
import { describe, expect, it } from "vitest"

import { API_ERROR_MESSAGES, ApiException } from "../src/http/api-exception.js"

const CONTRACT = fileURLToPath(
  new URL("../../../epics/active/EPIC-0001-job-application-assistant/api-contract.md", import.meta.url)
)

/** Rows of the "Error format" table: | `code` | HTTP | `message` | When | */
function documentedErrors(): Map<string, { status: number; message: string }> {
  const rows = new Map<string, { status: number; message: string }>()
  for (const line of readFileSync(CONTRACT, "utf8").split("\n")) {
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
