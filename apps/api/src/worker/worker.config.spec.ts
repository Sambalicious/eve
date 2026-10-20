import { describe, expect, it } from "vitest"

import { parseWorkerConfig } from "./worker.config.js"

const BASE = { DATABASE_URL: "postgres://u:p@db:5432/x" }

describe("parseWorkerConfig browser settings (ADR 0008)", () => {
  it("leaves the browser off by default", () => {
    expect(parseWorkerConfig(BASE).browser).toBeNull()
  })

  it.each(["0", "false", "", "no"])("SUBMISSION_BROWSER_ENABLED=%j keeps it off", (value) => {
    expect(parseWorkerConfig({ ...BASE, SUBMISSION_BROWSER_ENABLED: value }).browser).toBeNull()
  })

  it("enables it only with SUBMISSION_BROWSER_ENABLED=1, with the compose defaults", () => {
    expect(parseWorkerConfig({ ...BASE, SUBMISSION_BROWSER_ENABLED: "1" }).browser).toEqual({
      mcpUrl: "http://browser:8931/mcp",
      uploadDir: "/data/uploads",
      uploadDirInBrowser: "/home/node/uploads",
      allowlistFile: "/data/egress/allowlist.txt",
      reviewedHostsFile: null,
    })
  })

  it.each([[undefined], ["0"], [""], ["true"]])("SUBMISSION_FORM_AGENT_ENABLED=%j leaves the form agent off (repair wave 3)", (value) => {
    expect(parseWorkerConfig({ ...BASE, ...(value === undefined ? {} : { SUBMISSION_FORM_AGENT_ENABLED: value }) }).formAgentEnabled).toBe(false)
  })

  it("SUBMISSION_FORM_AGENT_ENABLED=1 turns the form agent on", () => {
    expect(parseWorkerConfig({ ...BASE, SUBMISSION_FORM_AGENT_ENABLED: "1" }).formAgentEnabled).toBe(true)
  })

  it("refuses a browser URL other than an http URL", () => {
    expect(() => parseWorkerConfig({ ...BASE, SUBMISSION_BROWSER_ENABLED: "1", SUBMISSION_BROWSER_MCP_URL: "file:///etc/passwd" })).toThrow(/SUBMISSION_BROWSER_MCP_URL/)
  })

  it.each(["", "  "])("treats ANTHROPIC_API_KEY=%j as unset (F-QA5-02)", (value) => {
    expect(parseWorkerConfig({ ...BASE, ANTHROPIC_API_KEY: value }).anthropic.apiKeyConfigured).toBe(false)
  })
})
